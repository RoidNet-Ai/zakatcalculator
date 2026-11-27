import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zakat_calculator/core/l10n/strings.dart';
import 'package:zakat_calculator/core/theme/app_theme.dart';
import 'package:zakat_calculator/features/paywall/paywall_page.dart';

void main() {
  for (final l in ['en', 'ar', 'ur', 'bn', 'tr']) {
    testWidgets('paywall lays out without overflow ($l)', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        RepaintBoundary(
          child: MaterialApp(
            locale: Locale(l),
            supportedLocales: [for (final c in supportedLangCodes) Locale(c)],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: AppTheme.build(Brightness.light),
            builder: (c, child) => Theme(
              data: AppTheme.forLang(Theme.of(c), c.lang),
              child: child!,
            ),
            home: const PaywallPage(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      if (l == 'en') {
        final ro = tester.renderObject(
          find.byType(RepaintBoundary).first,
        ) as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final img = await ro.toImage(pixelRatio: 1);
          final d = await img.toByteData(format: ui.ImageByteFormat.png);
          File('/tmp/paywall_en.png').writeAsBytesSync(d!.buffer.asUint8List());
        });
      }
    });
  }
}
