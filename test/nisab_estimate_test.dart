import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zakat_calculator/app.dart';
import 'package:zakat_calculator/core/store/app_store.dart';

void main() {
  testWidgets(
    'nisab bar uses the built-in estimate, tap opens prices, entered price wins',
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

      // Intro shows the nisab with the built-in estimate, not a dead end.
      expect(find.textContaining('Built-in estimate'), findsOneWidget);

      // Tapping the nisab bar jumps to the prices step.
      await tester.tap(find.text('Nisab'));
      await tester.pumpAndSettle();
      expect(find.text('Metal prices'), findsOneWidget);

      // The gold price field is prefilled with the estimate (122.02 USD/g).
      final field = find.widgetWithText(TextField, 'Gold price (24k)');
      expect(field, findsOneWidget);
      expect(tester.widget<TextField>(field).controller!.text, '122.02');

      // Entering prices replaces the estimate (default nisab basis: silver).
      await tester.enterText(field, '200');
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Silver price'),
        '2.5',
      );
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();
      }
      expect(find.textContaining('Built-in estimate'), findsNothing);
      expect(find.textContaining('USD /'), findsOneWidget);

      // The flow reaches the result without any price gate.
      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('See full result'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Built-in estimate'), findsNothing);
      expect(find.textContaining('built-in estimate'), findsNothing);
    },
  );
}
