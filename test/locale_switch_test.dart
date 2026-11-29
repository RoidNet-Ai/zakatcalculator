import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zakat_calculator/app.dart';
import 'package:zakat_calculator/core/l10n/strings.dart';
import 'package:zakat_calculator/core/store/app_store.dart';

/// Regression test for the stale const-page bug: route builders must not
/// return const pages, so content rebuilds after a language switch.
void main() {
  testWidgets('locale switch rebuilds visible pages', (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarded': true,
      'langCode': 'en',
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [prefsProvider.overrideWithValue(prefs)],
        child: const ZakatApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text(enStrings['calcTitle']!), findsOneWidget);
    // Open Settings and switch language to Arabic.
    await tester.tap(find.text(enStrings['navSettings']!));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(langNativeNames['ar']!).last);
    await tester.pumpAndSettle();
    // Back to the calculator: content must be Arabic, not stale English.
    await tester.tap(find.text(arStrings['navCalc']!));
    await tester.pumpAndSettle();
    expect(find.text(arStrings['calcTitle']!), findsOneWidget);
    expect(find.text(enStrings['calcTitle']!), findsNothing);
  });
}
