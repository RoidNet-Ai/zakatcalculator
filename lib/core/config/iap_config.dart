/// In-app purchases through RevenueCat. Nothing is created in the stores or in
/// RevenueCat by this code: product ids, entitlements and offerings are set up
/// later in the dashboards and read at runtime.
///
/// API keys are public SDK keys passed at build time:
///   --dart-define=RC_ANDROID_KEY=goog_xxx --dart-define=RC_IOS_KEY=appl_xxx
/// With no key the app runs normally and shows no purchase prompts that could
/// not work.
class IAPConfig {
  static const String rcAndroidKey = String.fromEnvironment('RC_ANDROID_KEY');
  static const String rcIosKey = String.fromEnvironment('RC_IOS_KEY');

  // Store product ids: com.roidnet.<app>.<product>
  static const String removeAdsId = 'com.roidnet.zakatcalculator.remove_ads';
  static const String proLifetimeId =
      'com.roidnet.zakatcalculator.pro_lifetime';
  static const String proMonthlyId = 'com.roidnet.zakatcalculator.pro_monthly';
  static const String proYearlyId = 'com.roidnet.zakatcalculator.pro_yearly';

  /// Real discount products shown in the welcome offering when the first
  /// paywall is closed (owner rule: discount on first close, every time).
  static const String proMonthlyDiscountId =
      'com.roidnet.zakatcalculator.pro_monthly_discount';
  static const String proYearlyDiscountId =
      'com.roidnet.zakatcalculator.pro_yearly_discount';
  static const String proLifetimeDiscountId =
      'com.roidnet.zakatcalculator.pro_lifetime_discount';

  /// RevenueCat entitlements: `pro` unlocks everything, `remove_ads` only ads.
  static const String entitlementPro = 'pro';
  static const String entitlementRemoveAds = 'remove_ads';

  /// Discount offering shown immediately when the first paywall is closed,
  /// built in RevenueCat with the discounted product ids above.
  static const String welcomeOfferingId = 'welcome';

  /// Free users keep this many saved calculations visible.
  static const int freeHistoryLimit = 3;

  /// Mirrors of the entitlements, so the UI and AdService can read them offline.
  static const String premiumStatusKey = 'is_premium'; // ads off
  static const String proStatusKey = 'is_pro'; // full Pro
}
