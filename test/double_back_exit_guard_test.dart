// Double-press-back-to-exit guard (Muhammad, 2026-12-29, ALL apps):
// on home the first Android back press shows the notice and stays, a
// second press within 2 seconds exits, back from another tab returns
// home first. Fails CI if the shell PopScope guard is removed.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('shell has double-press-back-to-exit PopScope guard', () {
    final app = File('lib/app.dart').readAsStringSync();
    expect(app.contains('PopScope('), isTrue,
        reason: 'lib/app.dart lost the shell PopScope');
    expect(app.contains('canPop: false'), isTrue,
        reason: 'shell PopScope must block the first back press');
    expect(app.contains('onPopInvokedWithResult'), isTrue);
    expect(app.contains("context.t('pressBackAgain')"), isTrue,
        reason: 'first back press must show the press-back-again notice');
    expect(app.contains('Duration(seconds: 2)'), isTrue,
        reason: 'second press window must be 2 seconds');
    expect(app.contains('SystemNavigator.pop()'), isTrue,
        reason: 'second back press must exit');
    expect(app.contains('shell.goBranch(0)'), isTrue,
        reason: 'back from another tab must return home first');
  });

  test('press-back-again notice exists in Arabic and English', () {
    final strings = File('lib/core/l10n/strings.dart').readAsStringSync();
    expect(strings.contains("'pressBackAgain': 'Press back again to exit'"),
        isTrue);
    expect(strings.contains("'pressBackAgain': 'اضغط مرة ثانية للخروج'"),
        isTrue);
  });
}
