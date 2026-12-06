import 'package:intl/intl.dart';

final _money = NumberFormat('#,##0.00', 'en');
final _plain = NumberFormat('#,##0.##', 'en');

/// "1,234.50 USD"
/// Set by the app root from the active locale so Arabic shows ر.س etc.
bool moneyArabic = false;

const _arSymbols = <String, String>{
  'SAR': 'ر.س',
  'AED': 'د.إ',
  'EGP': 'ج.م',
  'KWD': 'د.ك',
  'QAR': 'ر.ق',
  'BHD': 'د.ب',
  'OMR': 'ر.ع',
  'JOD': 'د.أ',
  'MAD': 'د.م',
  'DZD': 'د.ج',
  'TND': 'د.ت',
  'IQD': 'د.ع',
  'LBP': 'ل.ل',
};

String money(double v, String currency) =>
    '${_money.format(v)} ${moneyArabic ? (_arSymbols[currency] ?? currency) : currency}';

String number(double v) => _plain.format(v);

/// Parses what a user typed. Accepts Arabic-Indic digits and comma/dot decimals.
double parseAmount(String raw) {
  var s = raw.trim();
  const ar = '٠١٢٣٤٥٦٧٨٩';
  for (var i = 0; i < 10; i++) {
    s = s.replaceAll(ar[i], '$i');
  }
  s = s.replaceAll('٫', '.').replaceAll('٬', '').replaceAll(' ', '');
  if (s.contains(',') && !s.contains('.')) {
    // "12,5" is a decimal comma; "1,234" is a thousands separator.
    final parts = s.split(',');
    s = parts.length == 2 && parts[1].length != 3
        ? '${parts[0]}.${parts[1]}'
        : s.replaceAll(',', '');
  } else {
    s = s.replaceAll(',', '');
  }
  return double.tryParse(s) ?? 0;
}

/// Locale-neutral date, e.g. 2026-11-27.
String ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
