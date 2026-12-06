import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zakat_calculator/app.dart';
import 'package:zakat_calculator/core/store/app_store.dart';

void main() {
  testWidgets(
    'prices step is first and gated: nisab bar taps to it, Next blocks until the basis price is entered',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 6000);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({'onboarded': true});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [prefsProvider.overrideWithValue(prefs)],
          child: const ZakatApp(),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      // Intro: nisab bar says prices are needed, no estimate anywhere.
      expect(
        find.text("Enter today's gold or silver price to check the nisab"),
        findsOneWidget,
      );
      expect(find.textContaining('estimate'), findsNothing);

      // Tapping the nisab bar jumps to the prices step (the first input step).
      await tester.tap(find.text('Nisab'));
      await tester.pumpAndSettle();
      expect(find.text('Metal prices'), findsOneWidget);

      // Gate: Next is disabled with a clear reason while the basis price
      // (default basis: silver) is missing. Fields start empty.
      final field = find.widgetWithText(TextField, 'Gold price (24k)');
      expect(tester.widget<TextField>(field).controller!.text, '');
      expect(find.textContaining('Required:'), findsOneWidget);
      FilledButton next = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Next'),
      );
      expect(next.onPressed, isNull);

      // Entering only the gold price is not enough with the silver basis.
      await tester.enterText(field, '200');
      await tester.pumpAndSettle();
      next = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Next'),
      );
      expect(next.onPressed, isNull);

      // Entering the basis price opens the gate and the flow proceeds.
      await tester.enterText(
        find.widgetWithText(TextField, 'Silver price'),
        '2.5',
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Required:'), findsNothing);
      next = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Next'),
      );
      expect(next.onPressed, isNotNull);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Cash and bank'), findsOneWidget);

      // The rest of the wizard reaches the result with no further gate.
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('See full result'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Required:'), findsNothing);
    },
  );
}
