import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/services/ad_service.dart';
import 'core/services/firebase_service.dart';
import 'core/services/purchase_service.dart';
import 'core/store/app_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseService.init();
  final prefs = await SharedPreferences.getInstance();
  final opens = (prefs.getInt('open_count') ?? 0) + 1;
  await prefs.setInt('open_count', opens);
  await PurchaseService.init(); // cached entitlement first, then RevenueCat
  // Pro users never see ads: skip the ads SDK and the consent flow entirely.
  if (!PurchaseService.state.value.noAds) unawaited(AdService.init());
  runApp(
    ProviderScope(
      overrides: [prefsProvider.overrideWithValue(prefs)],
      child: const ZakatApp(),
    ),
  );
}
