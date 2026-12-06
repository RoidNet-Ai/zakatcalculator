import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zakat_calculator/app.dart';
import 'package:zakat_calculator/core/store/app_store.dart';

void main() {
  testWidgets('first run goes from splash to setup, then to the calculator', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [prefsProvider.overrideWithValue(prefs)],
        child: const ZakatApp(),
      ),
    );
    await tester.pump();
    expect(find.text('Zakat Calculator'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Calculate your zakat with confidence'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Get started'), 300);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('Zakat calculator'), findsOneWidget);
  });

  testWidgets('typing amounts updates the live zakat due', (tester) async {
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
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    // Prices step comes first and is gated on the nisab basis price.
    await tester.enterText(find.widgetWithText(TextField, 'Silver price'), '1');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Cash on hand'),
      '10000',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('250.00 USD'), findsWidgets);
    expect(find.text('Above nisab, zakat is due'), findsOneWidget);
  });
}
