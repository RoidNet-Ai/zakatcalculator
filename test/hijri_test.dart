import 'package:flutter_test/flutter_test.dart';
import 'package:zakat_calculator/core/hijri.dart';

void main() {
  test('1 Ramadan 1447 falls on 18-19 Feb 2026 (tabular, +-1 day)', () {
    final a = toHijri(DateTime(2026, 2, 18));
    final b = toHijri(DateTime(2026, 2, 19));
    final hit = (a.month == 9 && a.day <= 2) || (b.month == 9 && b.day <= 2);
    expect(hit, isTrue);
    expect(a.year, 1447);
  });

  test('days until Ramadan is within a lunar year', () {
    final n = daysUntilRamadan(DateTime(2026, 11, 27));
    expect(n, inInclusiveRange(70, 100));
  });

  test('month names exist for all 12 months in both languages', () {
    expect(hijriMonthsEn.length, 12);
    expect(hijriMonthsAr.length, 12);
  });
}
