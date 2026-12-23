import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import 'hijri.dart';
import 'l10n/strings.dart';
import 'reminders.dart';
import 'store/app_store.dart';
import 'zakat/zakat_engine.dart';

/// Re-plans the local zakat reminders from the saved zakat date. Safe to call
/// often: it cancels the old ones first and does nothing when reminders are off.
Future<void> syncReminders(BuildContext context, AppState app) async {
  if (!app.reminders || app.hawlStart == null) {
    await ZakatReminders.cancel();
    return;
  }
  await ZakatReminders.schedule(
    zakatDate: nextHawlDate(app.hawlStart!, clock.now()),
    title: context.t('remTitle'),
    bodyWeek: context.t('remBodyWeek'),
    bodyDay: context.t('remBodyDay'),
    // Pre-Ramadan reminder: one week before the next 1 Ramadan.
    ramadanDate: clock.now().add(Duration(days: daysUntilRamadan(clock.now()))),
    bodyRamadan: context.t('remBodyRamadan'),
  );
}
