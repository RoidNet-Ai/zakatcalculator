@Tags(['screenshots'])
library;

import 'dart:convert';

import 'package:zakat_calculator/core/services/ad_service.dart';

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

import 'package:clock/clock.dart';

/// The instant every frame is drawn at: the day the set was shot. These screens
/// print dates and countdowns, so a capture taken on the wall clock asserts that
/// day - a countdown moves a day per day and the frame goes red with no commit
/// to blame. The harness pins the clock here; lib/ reads it through clock.now().
final DateTime kShotAt = DateTime.utc(2026, 12, 21, 9, 30);

/// A capture test with the clock frozen at [kShotAt] for the whole body, so
/// every date on every frame comes from the pin and not from the runner.
void shotTest(String description, Future<void> Function(WidgetTester tester) body,
    {dynamic skip, Timeout? timeout, List<String>? tags}) {
  testWidgets(description,
      (tester) => withClock(Clock.fixed(kShotAt), () => body(tester)),
      skip: skip, timeout: timeout, tags: tags);
}

/// Store screenshots. Run locally with:
///   flutter test --tags screenshots --update-goldens test/screenshot_test.dart
/// Output lands in test/captures/ (excluded from CI).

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
  final amiri = FontLoader('Amiri');
  for (final w in ['Regular', 'Bold']) {
    amiri.addFont(
      File('assets/fonts/amiri/Amiri-$w.ttf')
          .readAsBytes()
          .then(ByteData.sublistView),
    );
  }
  await amiri.load();
  final cairo = FontLoader('Cairo');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    cairo.addFont(
      File('assets/fonts/cairo/Cairo-$w.ttf')
          .readAsBytes()
          .then(ByteData.sublistView),
    );
  }
  await cairo.load();
  for (final fam in ['NotoSans', 'NotoSansBengali']) {
    final l = FontLoader(fam);
    for (final w in ['Regular', 'Bold']) {
      l.addFont(
        File('assets/fonts/noto/$fam-$w.ttf')
            .readAsBytes()
            .then(ByteData.sublistView),
      );
    }
    await l.load();
  }
}

class _L {
  const _L(this.cur, this.rate, this.n1, this.n2);
  final String cur;
  final double rate; // multiple of the USD seed
  final String n1;
  final String n2;
}

const _langs = <String, _L>{
  'en': _L('USD', 1, 'Local family', 'Food bank'),
  'ar': _L('SAR', 3.75, 'أسرة محتاجة', 'جمعية خيرية'),
  'tr': _L('TRY', 42, 'Komşu aile', 'Gıda bankası'),
  'ur': _L('PKR', 280, 'ضرورت مند خاندان', 'فلاحی ادارہ'),
  'id': _L('IDR', 16000, 'Keluarga sekitar', 'Lembaga amil zakat'),
  'fr': _L('EUR', 0.92, 'Famille du quartier', 'Banque alimentaire'),
  'ms': _L('MYR', 4.4, 'Keluarga jiran', 'Pusat zakat'),
  'bn': _L('BDT', 122, 'অভাবী পরিবার', 'দাতব্য সংস্থা'),
};

double _r(double v, double rate) {
  final x = v * rate;
  if (x >= 1000) return (x / 100).round() * 100.0;
  if (x >= 100) return x.roundToDouble();
  return (x * 10).round() / 10;
}

Map<String, Object> _seed({required String lang}) {
  final now = kShotAt;
  final l = _langs[lang]!;
  final f = l.rate;
  final input = {
    'a': {
      'cash': _r(4800, f),
      'bank': _r(25400, f),
      'investments': _r(11000, f),
      'receivables': _r(1500, f),
      'debts': _r(2400, f),
    },
    'gi': [
      {'g': 60, 'k': 21, 'p': true},
      {'g': 25, 'k': 24, 'p': false},
    ],
    'sg': 200,
    'gp': _r(95, f),
    'sp': _r(1.1, f),
    'b': 'silver',
    'cj': true,
  };
  return {
    'onboarded': true,
    'langCode': lang,
    'currency': l.cur,
    'themeCode': 'light',
    'input': jsonEncode(input),
    'hawlStart': now
        .add(const Duration(days: 41))
        .subtract(const Duration(days: 365))
        .toIso8601String(),
    'payments': [
      jsonEncode({
        'amount': _r(400, f),
        'date': now.subtract(const Duration(days: 20)).toIso8601String(),
        'note': l.n1,
      }),
      jsonEncode({
        'amount': _r(250, f),
        'date': now.subtract(const Duration(days: 55)).toIso8601String(),
        'note': l.n2,
      }),
    ],
    'history': [
      jsonEncode({
        'date': now.subtract(const Duration(days: 21)).toIso8601String(),
        'currency': l.cur,
        'net': _r(51800, f),
        'nisab': _r(673.6, f),
        'due': _r(1295, f),
      }),
    ],
  };
}

Map<String, Object> _seedEmpty({required String lang}) => {
  'onboarded': true,
  'langCode': lang,
  'currency': _langs[lang]!.cur,
  'themeCode': 'light',
};

Future<void> _pump(WidgetTester tester, {required String lang}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(_seed(lang: lang));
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


/// Evidence for the capture_windows gate, written in the same breath as the
/// PNG from the tree that was rasterised. This lane has no window to dump -
/// the frame is drawn in-process from the app's own widget tree - so the dump
/// names the frame, the app root found in the tree, the route, whether an
/// ErrorWidget stood in for a screen, and the visible words the screen
/// carried. A frame with no dump beside it is unverified and fails the run.
void _writeTreeDump(WidgetTester tester, String frame) {
  final texts = <String>{};
  for (final e in find.byType(RichText).evaluate()) {
    final t = (e.widget as RichText).text.toPlainText().trim();
    if (t.isNotEmpty) texts.add(t.replaceAll('\n', ' '));
  }
  String route;
  try {
    route = GoRouterState.of(
      tester.element(find.byType(RepaintBoundary).first),
    ).uri.path;
  } catch (_) {
    route = 'unknown';
  }
  final stem = frame.substring(0, frame.length - 4);
  final f = File('test/captures/tree-$stem.txt')..createSync(recursive: true);
  f.writeAsStringSync(
    [
      'frame: $frame',
      'root: ${find.byType(ZakatApp).evaluate().isNotEmpty ? 'ZakatApp' : ''}',
      'route: $route',
      'error-widget: '
          '${find.byType(ErrorWidget).evaluate().isEmpty ? 'absent' : 'present'}',
      for (final t in texts.take(200)) 'text: $t',
      '',
    ].join('\n'),
  );
}

Future<void> _save(WidgetTester tester, String name) async {
  _writeTreeDump(tester, '$name.png');
  final ro = tester.renderObject(
    find.byType(RepaintBoundary).first,
  ) as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 3.0);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    final f = File('test/captures/$name.png')..createSync(recursive: true);
    f.writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Future<void> _pumpEmpty(WidgetTester tester, {required String lang}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(_seedEmpty(lang: lang));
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => AdService.disabled = true);
  setUpAll(_loadDeclaredFonts);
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
          },
        );
  });

  // Empty-state coverage: fresh install with no amounts, payments or history.
  for (final l in const ['en', 'ar']) {
    shotTest('empty states $l', (tester) async {
      await _pumpEmpty(tester, lang: l);
      await _shot(tester, '/home', '${l}_empty_calc');
      await _shot(tester, '/tracker', '${l}_empty_tracker');
      await _shot(tester, '/fitr', '${l}_empty_fitr');
    });
  }

  const only = String.fromEnvironment('LANGS');
  for (final l in _langs.keys) {
    if (only.isNotEmpty && !only.split(',').contains(l)) continue;
    shotTest('screens $l', (tester) async {
      await _pump(tester, lang: l);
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
      final m = allStrings[l]!;
      for (final k in ['learn2t', 'learn3t']) {
        await tester.tap(find.text(m[k]!));
        await _settle(tester);
      }
      await _save(tester, '${l}_learn');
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
      _go(tester, '/shares');
      await _settle(tester);
      await tester.enterText(find.byType(TextField).first, '44000');
      await _settle(tester);
      await _save(tester, '${l}_shares');
      _go(tester, '/business');
      await _settle(tester);
      await tester.enterText(find.byType(TextField).at(0), '18000');
      await tester.enterText(find.byType(TextField).at(1), '32000');
      await _settle(tester);
      await _save(tester, '${l}_business');
      _go(tester, '/crops');
      await _settle(tester);
      await tester.enterText(find.byType(TextField).first, '2400');
      await _settle(tester);
      await _save(tester, '${l}_crops');
    });
  }
}

/// Register every family the app declares in pubspec.yaml.
///
/// The loader above lists families by hand, so a family the theme names but that
/// list never mentions renders as Ahem in a headless capture: a solid block where
/// the text should be, with nothing failing. This walks pubspec instead, so a
/// family added to the theme is registered the moment it is declared.
Future<void> _loadDeclaredFonts() async {
  final lines = File('pubspec.yaml').readAsLinesSync();
  String? family;
  for (final line in lines) {
    final fam = RegExp(r'^\s*-\s*family:\s*(\S+)').firstMatch(line);
    if (fam != null) {
      family = fam.group(1);
      continue;
    }
    final asset = RegExp(r'^\s*-\s*asset:\s*(\S+)').firstMatch(line);
    if (asset != null && family != null) {
      final loader = FontLoader(family);
      loader.addFont(
        Future.value(
          File(asset.group(1)!).readAsBytesSync().buffer.asByteData(),
        ),
      );
      await loader.load();
    }
  }
}
