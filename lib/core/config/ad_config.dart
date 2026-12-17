import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// AdMob units for all five formats. Production IDs are Muhammad's units
/// for this app; Google test units are used in debug and in the release
/// emulator proof build (--dart-define=ADS_TEST_MODE=true), never in a
/// store build.
class AdConfig {
  // App IDs (also declared in AndroidManifest.xml and Info.plist).
  static const String admobAppIdAndroid =
      'ca-app-pub-1953373847953177~2817400171';
  static const String admobAppIdIos = 'ca-app-pub-1953373847953177~3938910153';

  static const String _bannerAndroid = 'ca-app-pub-1953373847953177/4569465548';
  static const String _interstitialAndroid =
      'ca-app-pub-1953373847953177/9191236839';
  static const String _rewardedAndroid =
      'ca-app-pub-1953373847953177/6087220487';
  static const String _nativeAndroid = 'ca-app-pub-1953373847953177/7497726265';
  static const String _appOpenAndroid =
      'ca-app-pub-1953373847953177/4871562929';
  static const String _bannerIos = 'ca-app-pub-1953373847953177/8563395924';
  static const String _interstitialIos =
      'ca-app-pub-1953373847953177/7251469206';
  static const String _rewardedIos = 'ca-app-pub-1953373847953177/8619236246';
  static const String _nativeIos = 'ca-app-pub-1953373847953177/5484585257';
  static const String _appOpenIos = 'ca-app-pub-1953373847953177/5937232582';

  // Google public test units.
  static const String _testBannerAndroid =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _testInterstitialAndroid =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testRewardedAndroid =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _testNativeAndroid =
      'ca-app-pub-3940256099942544/2247696110';
  static const String _testAppOpenAndroid =
      'ca-app-pub-3940256099942544/9257395921';
  static const String _testBannerIos = 'ca-app-pub-3940256099942544/2934735716';
  static const String _testInterstitialIos =
      'ca-app-pub-3940256099942544/4411468910';
  static const String _testRewardedIos =
      'ca-app-pub-3940256099942544/1712485313';
  static const String _testNativeIos = 'ca-app-pub-3940256099942544/3986624511';
  static const String _testAppOpenIos =
      'ca-app-pub-3940256099942544/5575463023';

  /// Release-build emulator proof only; store builds never set this.
  static const bool testMode = bool.fromEnvironment('ADS_TEST_MODE');

  static bool get _android => Platform.isAndroid;
  static bool get _test => !kReleaseMode || testMode;

  static String get bannerUnitId => _test
      ? (_android ? _testBannerAndroid : _testBannerIos)
      : (_android ? _bannerAndroid : _bannerIos);

  static String get interstitialUnitId => _test
      ? (_android ? _testInterstitialAndroid : _testInterstitialIos)
      : (_android ? _interstitialAndroid : _interstitialIos);

  static String get rewardedUnitId => _test
      ? (_android ? _testRewardedAndroid : _testRewardedIos)
      : (_android ? _rewardedAndroid : _rewardedIos);

  static String get nativeUnitId => _test
      ? (_android ? _testNativeAndroid : _testNativeIos)
      : (_android ? _nativeAndroid : _nativeIos);

  static String get appOpenUnitId => _test
      ? (_android ? _testAppOpenAndroid : _testAppOpenIos)
      : (_android ? _appOpenAndroid : _appOpenIos);

  static const bool tagForChildDirectedTreatment = false;
  // PG (not G): G starved native fill in release proof; PG stays
  // family-safe for this religious app.
  static const String maxAdContentRating = 'PG';
}
