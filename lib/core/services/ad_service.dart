import 'dart:async';

import 'dart:io' show Platform;

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/ad_config.dart';
import '../config/app_config.dart';
import '../config/iap_config.dart';
import 'purchase_service.dart';

/// AdMob with UMP consent. Ads start only after the consent flow finishes.
/// All five formats: banner, interstitial, app-open (return from
/// background, never cold launch), native (own MediaView factory) and
/// rewarded (genuine reward, user asks first). Premium users see no ads.
/// Log tag ZAKAT_ADS records loaded/shown per format for release proof.
class AdService {
  AdService._();

  static bool _initialized = false;
  static bool _trackingDenied = false;
  static bool _canRequest = false;
  static Future<void>? _initFuture;
  static InterstitialAd? _interstitial;
  static RewardedAd? _rewarded;
  static AppOpenAd? _appOpen;
  static DateTime? _appOpenLoadedAt;
  static bool _loading = false;
  static bool _rewardedLoading = false;
  static bool _appOpenLoading = false;
  static bool _fullScreenShowing = false;
  static DateTime? _lastFullScreenDismissed;
  static bool _wasBackgrounded = false;
  static DateTime? _lastAppOpenShown;
  static _LifecycleObserver? _observer;
  static int _retry = 0;
  // Set in init(): a lazy static would only initialise on first read
  // (the resume check itself), making the first-minute guard permanent.
  static DateTime _launch = DateTime.now();
  static const _backoff = [
    Duration(seconds: 30),
    Duration(seconds: 60),
    Duration(minutes: 5),
    Duration(minutes: 5),
    Duration(minutes: 5),
  ];
  static DateTime? _lastShown;
  static final ValueNotifier<bool> ready = ValueNotifier(false);

  /// Set by widget and screenshot tests: no plugin calls, no ads.
  static bool disabled = false;

  static bool get canRequestAds =>
      !disabled && AppConfig.adsEnabled && _initialized && _canRequest;

  static Future<bool> isPremium() async {
    if (PurchaseService.state.value.noAds) return true;
    final p = await SharedPreferences.getInstance();
    return p.getBool(IAPConfig.premiumStatusKey) ?? false;
  }

  static Future<void> init() {
    if (disabled || !AppConfig.adsEnabled) return Future.value();
    return _initFuture ??= _doInit();
  }

  static Future<void> _doInit() async {
    _launch = DateTime.now();
    try {
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(
          ageRestrictedTreatment: AdConfig.tagForChildDirectedTreatment
              ? AgeRestrictedTreatment.child
              : AgeRestrictedTreatment.unspecified,
          maxAdContentRating: MaxAdContentRating.pg,
        ),
      );
      final done = Completer<void>();
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () async {
          await ConsentForm.loadAndShowConsentFormIfRequired((_) {
            if (!done.isCompleted) done.complete();
          });
        },
        (error) {
          debugPrint('UMP: ${error.message}');
          if (!done.isCompleted) done.complete();
        },
      );
      await done.future.timeout(const Duration(seconds: 20), onTimeout: () {});
      _canRequest = await ConsentInformation.instance.canRequestAds();
      if (_canRequest) {
        await _askTracking();
        await MobileAds.instance.initialize();
        _initialized = true;
        ready.value = true;
        if (!await isPremium()) {
          _loadInterstitial();
          _loadRewarded();
          _loadAppOpen();
          _observer ??= _LifecycleObserver();
        }
      }
    } catch (e) {
      debugPrint('AdService init: $e');
    }
  }

  /// iOS App Tracking Transparency prompt, shown before ads start. When the
  /// user denies, ads are requested as non-personalized.
  static Future<void> _askTracking() async {
    if (kIsWeb || !Platform.isIOS) return;
    try {
      var s = await AppTrackingTransparency.trackingAuthorizationStatus;
      if (s == TrackingStatus.notDetermined) {
        // The system ignores the prompt if the app is not active yet.
        await Future<void>.delayed(const Duration(milliseconds: 1200));
        s = await AppTrackingTransparency.requestTrackingAuthorization();
      }
      _trackingDenied =
          s == TrackingStatus.denied || s == TrackingStatus.restricted;
    } catch (e) {
      debugPrint('ATT: $e');
      _trackingDenied = true;
    }
  }

  /// Ad request used by every format: non-personalized when tracking is denied.
  static AdRequest get adRequest =>
      AdRequest(nonPersonalizedAds: _trackingDenied);

  /// Settings link so users can change their privacy choices.
  static Future<bool> privacyOptionsRequired() async {
    if (disabled) return false;
    if (!AppConfig.adsEnabled) return false;
    return await ConsentInformation.instance
            .getPrivacyOptionsRequirementStatus() ==
        PrivacyOptionsRequirementStatus.required;
  }

  static void showPrivacyOptions() {
    ConsentForm.showPrivacyOptionsForm((e) {
      if (e != null) debugPrint('UMP options: ${e.message}');
    });
  }

  static void _loadInterstitial() {
    if (!canRequestAds || _loading || _interstitial != null) return;
    _loading = true;
    InterstitialAd.load(
      adUnitId: AdConfig.interstitialUnitId,
      request: adRequest,
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitial = ad;
          _loading = false;
          _retry = 0;
          debugPrint('ZAKAT_ADS interstitial loaded');
        },
        onAdFailedToLoad: (e) {
          _loading = false;
          debugPrint('Interstitial failed (${e.code}): ${e.message}');
          if (_retry < _backoff.length) {
            Future.delayed(_backoff[_retry++], _loadInterstitial);
          }
        },
      ),
    );
  }

  /// Shows an interstitial at a natural break, at most once every 3 minutes.
  static Future<void> maybeShowInterstitial() async {
    if (!canRequestAds || await isPremium()) return;
    final ad = _interstitial;
    final last = _lastShown;
    if (ad == null) {
      _loadInterstitial();
      return;
    }
    if (last != null &&
        DateTime.now().difference(last) < const Duration(minutes: 3)) {
      return;
    }
    // Quiet for the first minute after launch.
    if (DateTime.now().difference(_launch) < const Duration(minutes: 1)) return;
    _interstitial = null;
    _fullScreenShowing = true;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) =>
          debugPrint('ZAKAT_ADS interstitial shown'),
      onAdDismissedFullScreenContent: (a) {
        _fullScreenShowing = false;
        _lastFullScreenDismissed = DateTime.now();
        a.dispose();
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (a, e) {
        _fullScreenShowing = false;
        debugPrint('Interstitial show failed (${e.code}): ${e.message}');
        a.dispose();
        _loadInterstitial();
      },
    );
    _lastShown = DateTime.now();
    await ad.show();
  }
  // ---- Rewarded: genuine reward, only when the user taps to watch. ----
  static void _loadRewarded() {
    if (!canRequestAds || _rewardedLoading || _rewarded != null) return;
    _rewardedLoading = true;
    RewardedAd.load(
      adUnitId: AdConfig.rewardedUnitId,
      request: adRequest,
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewarded = ad;
          _rewardedLoading = false;
          debugPrint('ZAKAT_ADS rewarded loaded');
        },
        onAdFailedToLoad: (e) {
          _rewardedLoading = false;
          debugPrint('Rewarded failed (${e.code}): ${e.message}');
          Future.delayed(const Duration(seconds: 30), _loadRewarded);
        },
      ),
    );
  }

  /// Shows the rewarded ad. [onReward] runs only when the user earns it.
  /// Returns false when no ad is ready (caller shows a simple message).
  static Future<bool> showRewarded(void Function() onReward) async {
    if (!canRequestAds || await isPremium() || _fullScreenShowing) {
      return false;
    }
    final ad = _rewarded;
    if (ad == null) {
      _loadRewarded();
      return false;
    }
    _rewarded = null;
    _fullScreenShowing = true;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) =>
          debugPrint('ZAKAT_ADS rewarded shown'),
      onAdDismissedFullScreenContent: (a) {
        _fullScreenShowing = false;
        _lastFullScreenDismissed = DateTime.now();
        a.dispose();
        _loadRewarded();
      },
      onAdFailedToShowFullScreenContent: (a, e) {
        _fullScreenShowing = false;
        debugPrint('Rewarded show failed (${e.code}): ${e.message}');
        a.dispose();
        _loadRewarded();
      },
    );
    await ad.show(
      onUserEarnedReward: (_, _) {
        debugPrint('ZAKAT_ADS rewarded earned');
        onReward();
      },
    );
    return true;
  }

  // ---- App-open: return from background only, capped, 4h expiry. ----
  static void _loadAppOpen() {
    if (!canRequestAds || _appOpenLoading || _appOpen != null) return;
    _appOpenLoading = true;
    AppOpenAd.load(
      adUnitId: AdConfig.appOpenUnitId,
      request: adRequest,
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _appOpen = ad;
          _appOpenLoadedAt = DateTime.now();
          _appOpenLoading = false;
          debugPrint('ZAKAT_ADS appopen loaded');
        },
        onAdFailedToLoad: (e) {
          _appOpenLoading = false;
          debugPrint('AppOpen failed (${e.code}): ${e.message}');
          Future.delayed(const Duration(seconds: 60), _loadAppOpen);
        },
      ),
    );
  }

  static Future<void> _maybeShowAppOpen() async {
    debugPrint('ZAKAT_ADS appopen resume check');
    if (!canRequestAds || _fullScreenShowing || await isPremium()) {
      debugPrint('ZAKAT_ADS appopen skipped: not ready/premium/fullscreen');
      return;
    }
    // Never right after another fullscreen ad (policy), never in the
    // first minute, at most once every 4 hours.
    final dismissed = _lastFullScreenDismissed;
    if (dismissed != null &&
        DateTime.now().difference(dismissed) < const Duration(seconds: 30)) {
      debugPrint('ZAKAT_ADS appopen skipped: fullscreen cooldown');
      return;
    }
    if (DateTime.now().difference(_launch) < const Duration(minutes: 1)) {
      debugPrint('ZAKAT_ADS appopen skipped: first minute');
      return;
    }
    final last = _lastAppOpenShown;
    if (last != null &&
        DateTime.now().difference(last) < const Duration(hours: 4)) {
      return;
    }
    final ad = _appOpen;
    final loadedAt = _appOpenLoadedAt;
    if (ad == null || loadedAt == null) {
      debugPrint('ZAKAT_ADS appopen skipped: no ad loaded');
      _loadAppOpen();
      return;
    }
    if (DateTime.now().difference(loadedAt) > const Duration(hours: 4)) {
      ad.dispose();
      _appOpen = null;
      _loadAppOpen();
      return;
    }
    _appOpen = null;
    _fullScreenShowing = true;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) =>
          debugPrint('ZAKAT_ADS appopen shown'),
      onAdDismissedFullScreenContent: (a) {
        _fullScreenShowing = false;
        _lastFullScreenDismissed = DateTime.now();
        a.dispose();
        _loadAppOpen();
      },
      onAdFailedToShowFullScreenContent: (a, e) {
        _fullScreenShowing = false;
        debugPrint('AppOpen show failed (${e.code}): ${e.message}');
        a.dispose();
        _loadAppOpen();
      },
    );
    _lastAppOpenShown = DateTime.now();
    debugPrint('ZAKAT_ADS appopen showing');
    // Let the activity finish resuming before presenting.
    await Future<void>.delayed(const Duration(milliseconds: 600));
    await ad.show();
  }
}

/// Shows the app-open ad when the app returns from the background.
/// Cold launch never shows it: only a real background -> resume cycle.
class _LifecycleObserver with WidgetsBindingObserver {
  _LifecycleObserver() {
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('ZAKAT_ADS lifecycle $state');
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      AdService._wasBackgrounded = true;
    } else if (state == AppLifecycleState.resumed &&
        AdService._wasBackgrounded) {
      AdService._wasBackgrounded = false;
      AdService._maybeShowAppOpen();
    }
  }
}
