import 'dart:io' show Platform;

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../config/iap_config.dart';

class ProState {
  const ProState({this.pro = false, this.noAds = false});
  final bool pro; // everything unlocked
  final bool noAds; // ads off (pro implies it)
  @override
  bool operator ==(Object other) =>
      other is ProState && other.pro == pro && other.noAds == noAds;
  @override
  int get hashCode => Object.hash(pro, noAds);
}

enum PurchaseOutcome { success, cancelled, failed, unavailable }

/// RevenueCat wrapper. Offerings are fetched dynamically, so prices and
/// product ids can change in the dashboard without an app update.
class PurchaseService {
  PurchaseService._();

  static final ValueNotifier<ProState> state = ValueNotifier(const ProState());
  static bool disabled = false; // tests
  static bool _configured = false;

  /// True when a SDK key is present and purchases can work.
  static bool get available => !disabled && AppConfig.iapEnabled && _configured;

  /// Pro features open only for Pro owners (cached entitlement included).
  /// Fail-closed: if RevenueCat init fails, paid content stays locked.
  /// The only exception is a build with no SDK key at all, where nothing
  /// is buyable, so nobody is locked out of something unbuyable.
  static bool get _noKey =>
      (Platform.isIOS ? IAPConfig.rcIosKey : IAPConfig.rcAndroidKey).isEmpty;
  static bool get proUnlocked => state.value.pro || _noKey;

  /// Rewarded-ad unlock: all saved calculations open until this time.
  static final ValueNotifier<DateTime?> historyRewardUntil =
      ValueNotifier(null);
  static const String _rewardKey = 'history_reward_until';

  static bool get historyUnlocked =>
      proUnlocked ||
      (historyRewardUntil.value != null &&
          historyRewardUntil.value!.isAfter(clock.now()));

  static Future<void> grantHistoryReward() async {
    final until = clock.now().add(const Duration(hours: 24));
    historyRewardUntil.value = until;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_rewardKey, until.millisecondsSinceEpoch);
  }

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    state.value = ProState(
      pro: prefs.getBool(IAPConfig.proStatusKey) ?? false,
      noAds: prefs.getBool(IAPConfig.premiumStatusKey) ?? false,
    );
    final rewardMs = prefs.getInt(_rewardKey);
    if (rewardMs != null) {
      historyRewardUntil.value =
          DateTime.fromMillisecondsSinceEpoch(rewardMs);
    }
    if (disabled || !AppConfig.iapEnabled) return;
    final key = Platform.isIOS ? IAPConfig.rcIosKey : IAPConfig.rcAndroidKey;
    if (key.isEmpty) return;
    try {
      await Purchases.configure(PurchasesConfiguration(key));
      _configured = true;
      Purchases.addCustomerInfoUpdateListener(_apply);
      _apply(await Purchases.getCustomerInfo());
    } catch (e) {
      debugPrint('Purchases init: $e');
    }
  }

  static Future<void> _apply(CustomerInfo info) async {
    final active = info.entitlements.active;
    // Entitlement "pro" now holds only subscriptions and lifetime; the checks
    // below stay strict so only those products unlock
    // Pro features.
    final entitled = active.containsKey(IAPConfig.entitlementPro);
    // Subscriptions count only while active; lifetime stays forever. Existing
    // remove_ads and pro_lifetime owners keep working as before.
    final subActive = info.activeSubscriptions.any(
      (id) => id == IAPConfig.proMonthlyId || id == IAPConfig.proYearlyId,
    );
    final lifetime =
        info.allPurchasedProductIdentifiers.contains(
          IAPConfig.proLifetimeId,
        ) ||
        info.allPurchasedProductIdentifiers.contains(
          IAPConfig.proLifetimeDiscountId,
        );
    final pro = entitled && (subActive || lifetime);
    // "remove_ads" holds the ads-only purchase; Pro implies no ads. The product
    // check keeps older remove_ads buyers ad-free even before RevenueCat moves
    // them to the new entitlement.
    final noAds =
        pro ||
        active.containsKey(IAPConfig.entitlementRemoveAds) ||
        info.allPurchasedProductIdentifiers.contains(IAPConfig.removeAdsId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(IAPConfig.proStatusKey, pro);
    await prefs.setBool(IAPConfig.premiumStatusKey, noAds);
    state.value = ProState(pro: pro, noAds: noAds);
  }

  static Future<Offerings?> offerings() async {
    if (!available) return null;
    try {
      return await Purchases.getOfferings();
    } catch (e) {
      debugPrint('Offerings: $e');
      return null;
    }
  }

  static Future<PurchaseOutcome> buy(Package p) async {
    if (!available) return PurchaseOutcome.unavailable;
    try {
      final r = await Purchases.purchase(PurchaseParams.package(p));
      await _apply(r.customerInfo);
      return PurchaseOutcome.success;
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      return code == PurchasesErrorCode.purchaseCancelledError
          ? PurchaseOutcome.cancelled
          : PurchaseOutcome.failed;
    } catch (_) {
      return PurchaseOutcome.failed;
    }
  }

  /// Returns true when something was restored.
  static Future<bool?> restore() async {
    if (!available) return null;
    try {
      final before = state.value;
      await _apply(await Purchases.restorePurchases());
      return state.value != before || state.value.noAds;
    } catch (_) {
      return null;
    }
  }
}
