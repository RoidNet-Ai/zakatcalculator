import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import 'config/ad_config.dart';
import 'l10n/strings.dart';
import 'services/ad_service.dart';
import 'services/purchase_service.dart';

/// A clearly labelled native ad inside a list. The creative is rendered by
/// our own platform factory ([factoryId]): Android MediaView bound with
/// NativeAdView.setMediaView + mediaContent, iOS MediaView inside a
/// NativeAdView factory; never the plugin template and never an ImageView
/// for the main image/video asset (AdMob validator rule). Collapses to
/// nothing until an ad has loaded; Pro removes it.
class NativeAdCard extends StatefulWidget {
  const NativeAdCard({super.key});

  /// Registered in MainActivity (Android) and AppDelegate (iOS).
  static const String factoryId = 'zakatNativeAd';

  @override
  State<NativeAdCard> createState() => _NativeAdCardState();
}

class _NativeAdCardState extends State<NativeAdCard> {
  NativeAd? _ad;
  bool _loaded = false;
  bool _requested = false;
  int _retry = 2;
  int _attempts = 0;

  @override
  void initState() {
    super.initState();
    AdService.ready.addListener(_start);
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
    AdService.init();
  }

  Future<void> _start() async {
    if (!mounted || _requested || _ad != null) return;
    if (!AdService.canRequestAds) return;
    if (await AdService.isPremium() || !mounted) return;
    _requested = true;
    final ad = NativeAd(
      adUnitId: AdConfig.nativeUnitId,
      factoryId: NativeAdCard.factoryId,
      nativeAdOptions: NativeAdOptions(
        adChoicesPlacement: AdChoicesPlacement.topRightCorner,
      ),
      request: AdService.adRequest,
      listener: NativeAdListener(
        onAdLoaded: (_) {
          debugPrint('ZAKAT_ADS native loaded');
          _retry = 2;
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (a, e) {
          debugPrint('ZAKAT_ADS native failed (${e.code}/${e.domain}): ${e.message} ${e.responseInfo}');
          a.dispose();
          if (_ad == a) _ad = null;
          _requested = false;
          if (mounted) setState(() => _loaded = false);
          if (++_attempts >= 4) return;
          Future.delayed(Duration(seconds: _retry), _start);
          _retry = (_retry * 2).clamp(2, 64);
        },
      ),
    );
    _ad = ad;
    ad.load();
  }

  @override
  void dispose() {
    AdService.ready.removeListener(_start);
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!_loaded || ad == null) return const SizedBox.shrink();
    return ValueListenableBuilder<ProState>(
      valueListenable: PurchaseService.state,
      builder: (context, s, _) {
        if (s.noAds) return const SizedBox.shrink();
        final theme = Theme.of(context);
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: theme.colorScheme.outlineVariant),
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.t('adLabel'),
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(height: 280, child: AdWidget(ad: ad)),
              ],
            ),
          ),
        );
      },
    );
  }
}
