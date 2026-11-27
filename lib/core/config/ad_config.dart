import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

class AdConfig {
  // App IDs (also declared in AndroidManifest.xml and Info.plist).
  static const String admobAppIdAndroid =
      'ca-app-pub-1953373847953177~2817400171';
  static const String admobAppIdIos = 'ca-app-pub-1953373847953177~3938910153';

  static const String _bannerAndroid = 'ca-app-pub-1953373847953177/4569465548';
  static const String _interstitialAndroid =
      'ca-app-pub-1953373847953177/9191236839';
  static const String _bannerIos = 'ca-app-pub-1953373847953177/8563395924';
  static const String _interstitialIos =
      'ca-app-pub-1953373847953177/7251469206';

  // Google public test units.
  static const String _testBannerAndroid =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _testInterstitialAndroid =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testBannerIos = 'ca-app-pub-3940256099942544/2934735716';
  static const String _testInterstitialIos =
      'ca-app-pub-3940256099942544/4411468910';

  static bool get _android => Platform.isAndroid;

  static String get bannerUnitId => kReleaseMode
      ? (_android ? _bannerAndroid : _bannerIos)
      : (_android ? _testBannerAndroid : _testBannerIos);

  static String get interstitialUnitId => kReleaseMode
      ? (_android ? _interstitialAndroid : _interstitialIos)
      : (_android ? _testInterstitialAndroid : _testInterstitialIos);

  static const bool tagForChildDirectedTreatment = false;
  static const String maxAdContentRating = 'G';
}
