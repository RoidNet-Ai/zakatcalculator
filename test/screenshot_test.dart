@Tags(['screenshots'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zakat_calculator/app.dart';
import 'package:zakat_calculator/core/l10n/strings.dart';
import 'package:zakat_calculator/core/store/app_store.dart';

/// Store screenshots. Run locally with:
///   flutter test --tags screenshots --update-goldens test/screenshot_test.dart
/// Output lands in test/goldens/ (excluded from CI).

Future<void> _loadIcons() async {
  final icons = await File('test/fonts/MaterialIcons-Regular.otf')
      .readAsBytes();
  final loader = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(icons)));
  await loader.load();
  final almarai = FontLoader('Almarai');
  for (final w in ['Light', 'Regular', 'Bold', 'ExtraBold']) {
    final f = File('assets/fonts/almarai/Almarai-$w.ttf').readAsBytes();
    almarai.addFont(f.then(ByteData.sublistView));
  }
  await almarai.load();
}

Map<String, Object> _seed({required bool ar}) {
  final now = DateTime.now();
  final input = {
    'a': {
      'cash': ar ? 18000 : 4800,
      'bank': ar ? 92000 : 25400,
      'investments': ar ? 40000 : 11000,
      'receivables': ar ? 6000 : 1500,
      'debts': ar ? 9000 : 2400,
    },
    'gi': [
      {'g': 60, 'k': 21, 'p': true},
      {'g': 25, 'k': 24, 'p': false},
    ],
    'sg': 200,
    'gp': ar ? 356 : 95,
    'sp': ar ? 4.1 : 1.1,
    'b': 'silver',
    'cj': true,
  };
  return {
    'onboarded': true,
    'langCode': ar ? 'ar' : 'en',
    'currency': ar ? 'SAR' : 'USD',
    'themeCode': 'light',
    'input': jsonEncode(input),
    'hawlStart': now
        .add(const Duration(days: 41))
        .subtract(const Duration(days: 365))
        .toIso8601String(),
    'payments': [
      jsonEncode({
        'amount': ar ? 1500.0 : 400.0,
        'date': now.subtract(const Duration(days: 20)).toIso8601String(),
        'note': ar ? 'أسرة محتاجة' : 'Local family',
      }),
      jsonEncode({
        'amount': ar ? 1000.0 : 250.0,
        'date': now.subtract(const Duration(days: 55)).toIso8601String(),
        'note': ar ? 'جمعية خيرية' : 'Food bank',
      }),
    ],
    'history': [
      jsonEncode({
        'date': now.subtract(const Duration(days: 21)).toIso8601String(),
        'currency': ar ? 'SAR' : 'USD',
        'net': ar ? 187000.0 : 51800.0,
        'nisab': ar ? 2510.0 : 673.6,
        'due': ar ? 4675.0 : 1295.0,
      }),
    ],
  };
}

Future<void> _pump(WidgetTester tester, {required bool ar}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(_seed(ar: ar));
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [prefsProvider.overrideWithValue(prefs)],
      child: const ZakatApp(),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1800));
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void _go(WidgetTester tester, String path) {
  final ctx = tester.element(find.byType(RepaintBoundary).first);
  GoRouter.of(ctx).go(path);
}

Future<void> _shot(WidgetTester tester, String path, String name) async {
  _go(tester, path);
  await _settle(tester);
  await _save(tester, name);
}

Future<void> _save(WidgetTester tester, String name) async {
  final ro = tester.renderObject(
    find.byType(RepaintBoundary).first,
  ) as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 3.0);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    final f = File('test/goldens/$name.png')..createSync(recursive: true);
    f.writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadIcons);
  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('dev.fluttercommunity.plus/package_info'),
            (call) async => <String, dynamic>{
                  'appName': 'Zakat Calculator',
                  'packageName': 'com.roidnet.zakatcalculator',
                  'version': '1.0.0',
                  'buildNumber': '1',
                });
  });

  for (final ar in [false, true]) {
    final l = ar ? 'ar' : 'en';
    testWidgets('screens $l', (tester) async {
      await _pump(tester, ar: ar);
      await _shot(tester, '/home', '${l}_calc');
      await _shot(tester, '/result', '${l}_result');
      await _shot(tester, '/tracker', '${l}_tracker');
      await _shot(tester, '/tools', '${l}_tools');
      await _shot(tester, '/distribution', '${l}_dist');
      _go(tester, '/settings');
      await _settle(tester);
      await tester.drag(find.byType(ListView).first, const Offset(0, -200));
      await _settle(tester);
      await _save(tester, '${l}_settings');
      _go(tester, '/learn');
      await _settle(tester);
      final m = ar ? arStrings : enStrings;
      for (final k in ['learn2t', 'learn3t']) {
        await tester.tap(find.text(m[k]!));
        await _settle(tester);
      }
      await _save(tester, '${l}_learn');
      _go(tester, '/home');
      await _settle(tester);
      await tester.drag(find.byType(ListView).first, const Offset(0, -560));
      await _settle(tester);
      await _save(tester, '${l}_calc2');
      _go(tester, '/fitr');
      await _settle(tester);
      await tester.enterText(find.byType(TextField).last, '2.5');
      await _settle(tester);
      await _save(tester, '${l}_fitr');
      _go(tester, '/result');
      await _settle(tester);
      await tester.drag(find.byType(ListView).first, const Offset(0, -420));
      await _settle(tester);
      await _save(tester, '${l}_result2');
      _go(tester, '/tracker');
      await _settle(tester);
      await tester.drag(find.byType(ListView).first, const Offset(0, -330));
      await _settle(tester);
      await _save(tester, '${l}_tracker2');
    });
  }
}
