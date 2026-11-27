/// Unified app configuration. All app-specific metadata and external links
/// live here; nothing is hardcoded elsewhere (RoidNet standards).
class AppConfig {
  static const String appNameEn = 'Zakat Calculator: Nisab & Gold';
  static const String appNameAr = 'حاسبة الزكاة: المال والذهب';
  static const String packageName = 'com.roidnet.zakatcalculator';

  static String get packageSuffix =>
      packageName.replaceFirst('com.roidnet.', '');

  // Feature flags (hooks ready; no live third-party keys in this build).
  static const bool supportsHuawei = false;
  static const bool isReligiousApp = true;
  static const bool firebaseEnabled = true; // project roidnet-ai
  static const String feedbackCollection = 'feedback';
  static const String configCollection = 'config';
  static const String appControlDoc = 'app_control';
  static const bool adsEnabled =
      true; // AdMob: banner + interstitial, UMP consent
  static const bool iapEnabled = true; // RevenueCat; inert without an SDK key

  static String get privacyPolicyUrl =>
      'https://roidnet.com/links/app-privacy.html?utm_source=$packageSuffix';
  static String get termsOfUseUrl =>
      'https://roidnet.com/links/app-terms.html?utm_source=$packageSuffix';
  static String get ourAppsUrl =>
      'https://roidnet.com/links/apps.html?utm_source=$packageSuffix';

  // Branding & contacts
  static const String roidnetUrl = 'https://roidnet.com/';
  static const String supportEmail = 'info@roidnet.com';
  static const String developerName = 'RoidNet';

  static const String appStoreId = '';
  static String get appStoreUrl => 'https://apps.apple.com/app/id$appStoreId';
  static String get playStoreUrl =>
      'https://play.google.com/store/apps/details?id=$packageName';

  // Where users can look up current gold and silver prices.
  static const String goldPriceUrl =
      'https://www.google.com/search?q=gold+price+per+gram';
  static const String silverPriceUrl =
      'https://www.google.com/search?q=silver+price+per+gram';
}
