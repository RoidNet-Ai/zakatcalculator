import 'package:flutter_test/flutter_test.dart';
import 'package:zakat_calculator/core/format.dart';
import 'package:zakat_calculator/core/l10n/strings.dart';
import 'package:zakat_calculator/core/zakat/zakat_engine.dart';

void main() {
  group('calculateZakat', () {
    test('2.5% of net wealth above the silver nisab', () {
      const input = ZakatInput(
        amounts: {'cash': 5000, 'bank': 10000, 'debts': 2000},
        silverPrice: 1,
      );
      final r = calculateZakat(input);
      expect(r.totalAssets, 15000);
      expect(r.net, 13000);
      expect(r.nisab, closeTo(612.36, 0.001));
      expect(r.nisabReached, isTrue);
      expect(r.due, closeTo(325, 0.001));
    });

    test('nothing due below nisab', () {
      const input = ZakatInput(amounts: {'cash': 500}, silverPrice: 1);
      final r = calculateZakat(input);
      expect(r.nisabReached, isFalse);
      expect(r.due, 0);
    });

    test('exactly at nisab is due', () {
      final input = ZakatInput(
        amounts: {'cash': silverNisabGrams * 2},
        silverPrice: 2,
      );
      expect(calculateZakat(input).nisabReached, isTrue);
    });

    test('missing price reports priceMissing and no zakat', () {
      const input = ZakatInput(amounts: {'cash': 100000});
      final r = calculateZakat(input);
      expect(r.priceMissing, isTrue);
      expect(r.due, 0);
    });

    test('gold basis uses 87.48 g', () {
      const input = ZakatInput(
        amounts: {'cash': 10000},
        goldPrice: 100,
        basis: NisabBasis.gold,
      );
      final r = calculateZakat(input);
      expect(r.nisab, closeTo(8748, 0.001));
      expect(r.nisabReached, isTrue);
    });

    test('gold karat converts to pure grams', () {
      const input = ZakatInput(
        goldItems: [GoldItem(grams: 48, karat: 18, personalUse: false)],
        goldPrice: 100,
      );
      expect(calculateZakat(input).parts['gold'], closeTo(3600, 0.001));
    });

    test('worn jewelry is skipped when the setting is off', () {
      const input = ZakatInput(
        goldItems: [
          GoldItem(grams: 24, karat: 24, personalUse: true),
          GoldItem(grams: 10, karat: 24, personalUse: false),
        ],
        goldPrice: 100,
        countPersonalJewelry: false,
      );
      final r = calculateZakat(input);
      expect(r.parts['gold'], closeTo(1000, 0.001));
      expect(r.exemptJewelryGrams, closeTo(24, 0.001));
    });

    test('debts larger than assets never go negative', () {
      const input = ZakatInput(
        amounts: {'cash': 100, 'debts': 500},
        silverPrice: 1,
      );
      expect(calculateZakat(input).net, 0);
    });

    test('input survives a JSON round trip', () {
      const input = ZakatInput(
        amounts: {'cash': 12.5},
        goldItems: [GoldItem(grams: 5, karat: 21, personalUse: true)],
        silverGrams: 3,
        goldPrice: 70,
        silverPrice: 0.9,
        basis: NisabBasis.gold,
        countPersonalJewelry: false,
      );
      final back = ZakatInput.fromJson(input.toJson());
      expect(back.amounts['cash'], 12.5);
      expect(back.goldItems.single.karat, 21);
      expect(back.basis, NisabBasis.gold);
      expect(back.countPersonalJewelry, isFalse);
    });
  });

  group('tools', () {
    test('zakat al-Fitr multiplies people, kg and price', () {
      expect(zakatAlFitr(people: 4, kgPerPerson: 3, pricePerKg: 2), 24);
    });

    test('zakatOnShares: flat 2.5% of market value, never negative', () {
    expect(zakatOnShares(0), 0);
    expect(zakatOnShares(-50), 0);
    expect(zakatOnShares(40000), closeTo(1000, 1e-9));
    expect(zakatOnShares(1234.56), closeTo(1234.56 * 0.025, 1e-9));
  });

  test('crops: below nisab nothing, above uses the rate', () {
      expect(
        zakatOnCrops(harvestKg: 600, rate: cropRateRain).nisabReached,
        isFalse,
      );
      expect(zakatOnCrops(harvestKg: 1000, rate: cropRateRain).due, 100);
      expect(zakatOnCrops(harvestKg: 1000, rate: cropRateIrrigated).due, 50);
    });

    test('hawl is one lunar year, not a Gregorian anniversary', () {
      // 2025-01-01 was 1 Rajab 1446; 1 Rajab 1448 is 2026-12-11,
      // about 11 days before the Gregorian anniversary.
      expect(
        nextHawlDate(DateTime(2025, 1, 1), DateTime(2026, 11, 27)),
        DateTime(2026, 12, 11),
      );
      expect(daysUntilHawl(DateTime(2025, 1, 1), DateTime(2026, 11, 27)), 14);
      expect(daysUntilHawl(DateTime(2026, 11, 27), DateTime(2026, 11, 27)), 0);
      expect(
        nextHawlDate(DateTime(2026, 1, 7), DateTime(2026, 11, 27)),
        DateTime(2026, 12, 28),
      );
    });

    test('AAOIFI standard uses 85 g / 595 g', () {
      const gold = ZakatInput(
        amounts: {'cash': 9000},
        goldPrice: 100,
        basis: NisabBasis.gold,
        standard: NisabStandard.aaoifi,
      );
      expect(calculateZakat(gold).nisab, closeTo(8500, 0.001));
      const silver = ZakatInput(
        amounts: {'cash': 9000},
        silverPrice: 2,
        standard: NisabStandard.aaoifi,
      );
      expect(calculateZakat(silver).nisab, closeTo(1190, 0.001));
    });

    test('negative, NaN and infinite values never poison the result', () {
      const input = ZakatInput(
        amounts: {'cash': -500, 'bank': double.nan, 'debts': -100},
        goldItems: [GoldItem(grams: -10, karat: 99, personalUse: false)],
        silverGrams: double.infinity,
        goldPrice: 100,
        silverPrice: 1,
      );
      final r = calculateZakat(input);
      expect(r.totalAssets, 0);
      expect(r.deductions, 0);
      expect(r.net, 0);
      expect(r.due, 0);
      expect(zakatAlFitr(people: -2, kgPerPerson: 3, pricePerKg: 2), 0);
      expect(zakatOnCrops(harvestKg: double.nan, rate: 0.1).due, 0);
    });
  });

  group('parseAmount', () {
    test('handles separators and Arabic digits', () {
      expect(parseAmount('1,234.5'), 1234.5);
      expect(parseAmount('12,5'), 12.5);
      expect(parseAmount('1,234'), 1234);
      expect(parseAmount('١٢٣'), 123);
      expect(parseAmount('abc'), 0);
    });
  });

  group('translations', () {
    final ph = RegExp(r'\{[a-zA-Z]+\}');
    for (final e in allStrings.entries) {
      test('${e.key}: same keys, placeholders, no empty values', () {
        expect(e.value.keys.toSet(), enStrings.keys.toSet());
        for (final k in enStrings.keys) {
          final v = e.value[k]!;
          expect(v.trim(), isNotEmpty, reason: '${e.key}.$k');
          expect(
            ph.allMatches(v).map((m) => m.group(0)).toSet(),
            ph.allMatches(enStrings[k]!).map((m) => m.group(0)).toSet(),
            reason: '${e.key}.$k placeholders',
          );
        }
      });
      test('${e.key}: no "no ads" claim', () {
        final all = e.value.values.join(' ').toLowerCase();
        expect(all.contains('ad-free'), isFalse);
        expect(all.contains('no ads'), isFalse);
      });
    }
  });
}
