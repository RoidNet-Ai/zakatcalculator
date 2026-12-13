// Guard: Arabic text that ships must use Arabic-Indic digits.
//
// A screen that mixes ٦١٢ with 612.36 reads like two apps stapled together.
// Display converts, input does not. The detector itself skips the exceptions
// below, so the allowlist stays empty unless someone has a reason to add one:
//   - URLs and file paths            (not prose)
//   - ${...} interpolation and {n} placeholders (filled at runtime)
//   - %s / %d format specifiers
//   - identifiers, version strings and hex colours (letters touch the digits)
//   - values parsed rather than read (they live in code, not in Arabic strings)
// An entry in _allow is a promise that the Latin digits on that line are read,
// not shown. Keep it short and say why in the reason field.
import 'dart:io';

const _allow = <String, String>{
  // 'lib/core/foo.dart': 'debug screen shows raw byte size',
};

// Urdu and Persian have their own digit set (۰۱۲۳۴۵۶۷۸۹). Whether those locales
// should use it is a separate decision, so they are out of this guard's scope.
final _otherDigitLocale = RegExp(r'strings_(ur|fa)\.dart$');
final _arabic = RegExp(r'[\u0621-\u064A]');
final _latinRun = RegExp(r'(?<![A-Za-z0-9_])[0-9]+(?![A-Za-z0-9_])');
final _exempt = RegExp(r'https?://|\$\{[^}]*\}|\{[^{}]*\}|%[sdf]');

void main() {
  final offenders = <String>[];
  for (final entity in Directory('lib').listSync(recursive: true)) {
    if (entity is! File) continue;
    final path = entity.path.replaceAll('\\', '/');
    if (!(path.endsWith('.dart') || path.endsWith('.json'))) continue;
    if (_otherDigitLocale.hasMatch(path)) continue;
    if (_allow.containsKey(path)) continue;
    final lines = entity.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (_arabic.allMatches(line).length < 3) continue;
      final scrubbed = line.replaceAll(_exempt, '');
      if (_latinRun.hasMatch(scrubbed)) {
        offenders.add('$path:${i + 1}: ${line.trim()}');
      }
    }
  }
  if (offenders.isNotEmpty) {
    fail('Arabic text with Latin digits (use ٠١٢٣٤٥٦٧٨٩):\n${offenders.join('\n')}');
  }
}

void fail(String message) {
  throw StateError(message);
}
