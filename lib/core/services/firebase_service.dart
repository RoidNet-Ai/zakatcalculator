import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';

/// Firebase start-up: Crashlytics only.
///
/// No Firebase Analytics: it links AppTrackingTransparency/IDFA
/// (GoogleAppMeasurementIdentitySupport), which made Apple mark 1.0.1
/// Invalid Binary (90683 missing NSUserTrackingUsageDescription) under
/// the fleet no-tracking rule. If Firebase cannot start
/// (offline first run, missing config), the app keeps working without it.
class FirebaseService {
  FirebaseService._();
  static bool ready = false;

  static Future<void> init() async {
    if (!AppConfig.firebaseEnabled || kIsWeb) return;
    try {
      await Firebase.initializeApp();
      ready = true;
      FlutterError.onError = (details) {
        FlutterError.presentError(details);
        FirebaseCrashlytics.instance.recordFlutterFatalError(details);
      };
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
        !kDebugMode,
      );
    } catch (e) {
      debugPrint('Firebase init: $e');
    }
  }

  /// Analytics events are intentionally not collected (no-tracking rule).
  /// Kept as a no-op so call sites stay unchanged.
  static void event(String name, [Map<String, Object>? params]) {}
}
