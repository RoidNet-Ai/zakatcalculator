import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Local-only zakat date reminders. No server, no account, no data leaves the
/// phone. Each failure is swallowed: a reminder must never crash the app.
class ZakatReminders {
  ZakatReminders._();

  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static const _weekId = 4101;
  static const _dayId = 4102;
  static const _ramadanId = 4103;

  static Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _ready = true;
  }

  /// Asks for the notification permission (Android 13+). Returns true if granted.
  static Future<bool> requestPermission() async {
    try {
      await _init();
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.requestNotificationsPermission() ?? false;
    } catch (e) {
      debugPrint('reminder permission: $e');
      return false;
    }
  }

  static Future<void> cancel() async {
    try {
      await _init();
      await _plugin.cancel(id: _weekId);
      await _plugin.cancel(id: _dayId);
      await _plugin.cancel(id: _ramadanId);
    } catch (e) {
      debugPrint('reminder cancel: $e');
    }
  }

  /// Schedules a notice 7 days before and on the zakat date, at 9:00 local.
  static Future<void> schedule({
    required DateTime zakatDate,
    required String title,
    required String bodyWeek,
    required String bodyDay,
    DateTime? ramadanDate,
    String? bodyRamadan,
  }) async {
    try {
      await _init();
      await _plugin.cancel(id: _weekId);
      await _plugin.cancel(id: _dayId);
      await _plugin.cancel(id: _ramadanId);
      final now = clock.now();
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'zakat_dates',
          'Zakat date',
          channelDescription: 'Reminders before your zakat date',
          importance: Importance.defaultImportance,
        ),
      );
      Future<void> one(int id, DateTime at, String body) async {
        if (!at.isAfter(now)) return;
        await _plugin.zonedSchedule(
          id: id,
          scheduledDate: tz.TZDateTime.from(at, tz.UTC),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: title,
          body: body,
        );
      }

      final day = DateTime(zakatDate.year, zakatDate.month, zakatDate.day, 9);
      await one(_weekId, day.subtract(const Duration(days: 7)), bodyWeek);
      await one(_dayId, day, bodyDay);
      if (ramadanDate != null && bodyRamadan != null) {
        final r = DateTime(
          ramadanDate.year,
          ramadanDate.month,
          ramadanDate.day,
          9,
        );
        await one(_ramadanId, r.subtract(const Duration(days: 7)), bodyRamadan);
      }
    } catch (e) {
      debugPrint('reminder schedule: $e');
    }
  }
}
