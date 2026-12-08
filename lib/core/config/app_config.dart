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
  static String get roidnetUrl =>
      'https://roidnet.com/?utm_source=$packageSuffix';
  static const String supportEmail = 'info@roidnet.com';
  static const String developerName = 'RoidNet';

  static const String appStoreId = '6839990702';
  static String get appStoreUrl => appStoreId.isEmpty
      ? playStoreUrl
      : 'https://apps.apple.com/app/id$appStoreId?utm_source=$packageSuffix';
  static String get playStoreUrl =>
      'https://play.google.com/store/apps/details?id=$packageName&utm_source=$packageSuffix';

  // Where users can look up current gold and silver prices.
  static String get goldPriceUrl =>
      'https://www.google.com/search?q=gold+price+per+gram&utm_source=$packageSuffix';
  static String get silverPriceUrl =>
      'https://www.google.com/search?q=silver+price+per+gram&utm_source=$packageSuffix';

  // Standard RoidNet settings/contact config (skills: roidnet-standards)
  static String get iqraUrl =>
      'https://roidnet.com/links/iqra.html?utm_source=$packageSuffix';
  static String get whatsappChannelUrl =>
      'https://roidnet.com/l/wa-channel/?utm_source=$packageSuffix';
  static const String whatsappNumber = '+963933025098';
  static const String contactPhone = '+963 933 025 098';
  static String getWhatsappUrl(String languageCode) {
    final isArabic = languageCode == 'ar';
    final appName = isArabic ? appNameAr : appNameEn;
    final message = isArabic
        ? 'السلام عليكم، أنا قادم من تطبيق ($appName) وأرغب في الاستفسار عن خدمات تطوير التطبيقات مخصصة.'
        : 'Hello, I am coming from ($appName) app and I want to inquire about custom app development services.';
    return 'https://wa.me/${whatsappNumber.replaceAll('+', '').replaceAll(' ', '')}?text=${Uri.encodeComponent(message)}';
  }
}
