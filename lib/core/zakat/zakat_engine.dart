/// Pure zakat math. No Flutter imports so it is trivially testable.
///
/// Nisab (threshold): 20 mithqal of gold = 87.48 g, or 200 dirham of silver
/// = 612.36 g. Rate: 2.5% of net zakatable wealth held for one lunar year.
library;

import '../hijri.dart';

/// Precise mithqal/dirham conversion (20 mithqal / 200 dirham).
const double goldNisabGrams = 87.48;
const double silverNisabGrams = 612.36;

/// AAOIFI rounded conversion used by many contemporary scholars.
const double goldNisabGramsAaoifi = 85;
const double silverNisabGramsAaoifi = 595;

/// Which gram conversion the nisab uses. Both are shown honestly in the UI;
/// the user (or their scholar) picks, the app never hides the difference.
enum NisabStandard { precise, aaoifi }

double nisabGrams(NisabBasis basis, NisabStandard standard) =>
    switch ((basis, standard)) {
      (NisabBasis.gold, NisabStandard.precise) => goldNisabGrams,
      (NisabBasis.gold, NisabStandard.aaoifi) => goldNisabGramsAaoifi,
      (NisabBasis.silver, NisabStandard.precise) => silverNisabGrams,
      (NisabBasis.silver, NisabStandard.aaoifi) => silverNisabGramsAaoifi,
    };

/// Money/weights are never negative, NaN or infinite in a real calculation.
/// Bad persisted or typed values count as 0 instead of poisoning the result.
double cleanAmount(double v) => v.isFinite && v > 0 ? v : 0;
const double zakatRate = 0.025;

/// Crops nisab: 5 awsuq, about 653 kg.
const double cropNisabKg = 653;

/// Zakat on shares/funds held for trade: a flat [zakatRate] on market
/// value, like trade goods. Indicative only (see the shares page note).
double zakatOnShares(double marketValue) => cleanAmount(marketValue) * zakatRate;
const double cropRateRain = 0.10;
const double cropRateIrrigated = 0.05;
const double cropRateMixed = 0.075;

enum NisabBasis { silver, gold }

class GoldItem {
  const GoldItem({
    required this.grams,
    required this.karat,
    required this.personalUse,
  });

  final double grams;
  final int karat; // 24, 22, 21, 18, 14
  final bool personalUse;

  double get pureGrams => cleanAmount(grams) * karat.clamp(0, 24) / 24;

  Map<String, dynamic> toJson() => {'g': grams, 'k': karat, 'p': personalUse};

  factory GoldItem.fromJson(Map<String, dynamic> j) => GoldItem(
    grams: (j['g'] as num).toDouble(),
    karat: (j['k'] as num).toInt(),
    personalUse: j['p'] as bool? ?? false,
  );
}

/// Money fields the user types in. Keys are stable (they are persisted).
const List<String> assetKeys = [
  'cash',
  'bank',
  'investments',
  'inventory',
  'receivables',
  'crypto',
  'other',
];
const List<String> deductionKeys = ['debts', 'bills'];

class ZakatInput {
  const ZakatInput({
    this.amounts = const {},
    this.goldItems = const [],
    this.silverGrams = 0,
    this.goldPrice = 0,
    this.silverPrice = 0,
    this.basis = NisabBasis.silver,
    this.standard = NisabStandard.precise,
    this.countPersonalJewelry = true,
    this.schoolCode = 'Hanafi',
  });

  final Map<String, double> amounts;
  final List<GoldItem> goldItems;
  final double silverGrams;
  final double goldPrice; // per gram, 24k
  final double silverPrice; // per gram
  final NisabBasis basis;
  final NisabStandard standard;
  final bool countPersonalJewelry;

  /// Madhhab picked for the jewelry rule: Hanafi, Shafii, Maliki, Hanbali.
  final String schoolCode;

  double amount(String key) => cleanAmount(amounts[key] ?? 0);

  ZakatInput copyWith({
    Map<String, double>? amounts,
    List<GoldItem>? goldItems,
    double? silverGrams,
    double? goldPrice,
    double? silverPrice,
    NisabBasis? basis,
    NisabStandard? standard,
    bool? countPersonalJewelry,
    String? schoolCode,
  }) => ZakatInput(
    amounts: amounts ?? this.amounts,
    goldItems: goldItems ?? this.goldItems,
    silverGrams: silverGrams ?? this.silverGrams,
    goldPrice: goldPrice ?? this.goldPrice,
    silverPrice: silverPrice ?? this.silverPrice,
    basis: basis ?? this.basis,
    standard: standard ?? this.standard,
    countPersonalJewelry: countPersonalJewelry ?? this.countPersonalJewelry,
    schoolCode: schoolCode ?? this.schoolCode,
  );

  Map<String, dynamic> toJson() => {
    'a': amounts,
    'gi': goldItems.map((e) => e.toJson()).toList(),
    'sg': silverGrams,
    'gp': goldPrice,
    'sp': silverPrice,
    'b': basis.name,
    'ns': standard.name,
    'cj': countPersonalJewelry,
    'sc': schoolCode,
  };

  factory ZakatInput.fromJson(Map<String, dynamic> j) => ZakatInput(
    amounts: (j['a'] as Map<String, dynamic>? ?? {}).map(
      (k, v) => MapEntry(k, (v as num).toDouble()),
    ),
    goldItems: (j['gi'] as List? ?? [])
        .map((e) => GoldItem.fromJson(e as Map<String, dynamic>))
        .toList(),
    silverGrams: (j['sg'] as num? ?? 0).toDouble(),
    goldPrice: (j['gp'] as num? ?? 0).toDouble(),
    silverPrice: (j['sp'] as num? ?? 0).toDouble(),
    basis: j['b'] == 'gold' ? NisabBasis.gold : NisabBasis.silver,
    standard: j['ns'] == 'aaoifi'
        ? NisabStandard.aaoifi
        : NisabStandard.precise,
    countPersonalJewelry: j['cj'] as bool? ?? true,
    // Backward compatible: derive a school from the old boolean rule.
    schoolCode:
        j['sc'] as String? ?? ((j['cj'] as bool? ?? true) ? 'Hanafi' : 'Shafii'),
  );
}

class ZakatResult {
  const ZakatResult({
    required this.parts,
    required this.totalAssets,
    required this.deductions,
    required this.net,
    required this.nisab,
    required this.priceMissing,
    required this.due,
    required this.exemptJewelryGrams,
  });

  /// Zakatable value per category key, including 'gold' and 'silver'.
  final Map<String, double> parts;
  final double totalAssets;
  final double deductions;
  final double net;

  /// Nisab value in money, or 0 when the price for the chosen basis is unset.
  final double nisab;
  final bool priceMissing;
  final double due;
  final double exemptJewelryGrams;

  bool get nisabReached => !priceMissing && net >= nisab;
}

ZakatResult calculateZakat(ZakatInput input) {
  var goldGrams = 0.0;
  var exempt = 0.0;
  for (final item in input.goldItems) {
    if (item.personalUse && !input.countPersonalJewelry) {
      exempt += item.pureGrams;
    } else {
      goldGrams += item.pureGrams;
    }
  }
  final parts = <String, double>{
    for (final k in assetKeys) k: input.amount(k),
    'gold': goldGrams * cleanAmount(input.goldPrice),
    'silver': cleanAmount(input.silverGrams) * cleanAmount(input.silverPrice),
  };
  final totalAssets = parts.values.fold<double>(0, (a, b) => a + b);
  final deductions = deductionKeys.fold<double>(
    0,
    (a, k) => a + input.amount(k),
  );
  final net = (totalAssets - deductions).clamp(0, double.infinity).toDouble();

  final unitPrice = cleanAmount(
    input.basis == NisabBasis.gold ? input.goldPrice : input.silverPrice,
  );
  final grams = nisabGrams(input.basis, input.standard);
  final missing = unitPrice <= 0;
  final nisab = missing ? 0.0 : grams * unitPrice;
  final due = (!missing && net >= nisab) ? net * zakatRate : 0.0;
  return ZakatResult(
    parts: parts,
    totalAssets: totalAssets,
    deductions: deductions,
    net: net,
    nisab: nisab,
    priceMissing: missing,
    due: due,
    exemptJewelryGrams: exempt,
  );
}

/// Zakat al-Fitr: one sa' of staple food per person (about 3 kg by default).
double zakatAlFitr({
  required int people,
  required double kgPerPerson,
  required double pricePerKg,
}) => (people < 0 ? 0 : people) * cleanAmount(kgPerPerson) * cleanAmount(pricePerKg);

class CropResult {
  const CropResult({required this.nisabReached, required this.due});
  final bool nisabReached;
  final double due; // kg
}

/// Zakat on harvested crops, in kilograms.
CropResult zakatOnCrops({required double harvestKg, required double rate}) {
  final harvest = cleanAmount(harvestKg);
  final r = rate.isFinite ? rate.clamp(0, 1).toDouble() : 0.0;
  if (harvest < cropNisabKg) {
    return const CropResult(nisabReached: false, due: 0);
  }
  return CropResult(nisabReached: true, due: harvest * r);
}

/// The next lunar (Hijri) anniversary of [hawlStart] on or after [from].
///
/// A hawl is one lunar year (about 354 days), not a Gregorian year: using
/// the Gregorian anniversary would push the zakat date about 11 days late
/// every year. The tabular Hijri calendar can differ from moon sighting by
/// a day, so the UI labels the date approximate. If the start day was the
/// 30th and the same Hijri month has 29 days next year, the last day of
/// that month counts.
DateTime nextHawlDate(DateTime hawlStart, DateTime from) {
  final today = DateTime(from.year, from.month, from.day);
  final start = toHijri(DateTime(hawlStart.year, hawlStart.month, hawlStart.day));
  for (var i = 0; i <= 400; i++) {
    final d = today.add(Duration(days: i));
    final h = toHijri(d);
    if (h.month != start.month) continue;
    if (h.day == start.day) return d;
    // 30th start, 29-day month this year: month end is the anniversary.
    if (start.day == 30 && h.day == 29) {
      final tomorrow = toHijri(d.add(const Duration(days: 1)));
      if (tomorrow.month != start.month) return d;
    }
  }
  return today.add(const Duration(days: 354));
}

/// Whole days from [from] to the next lunar anniversary (0 = today).
int daysUntilHawl(DateTime hawlStart, DateTime from) {
  final today = DateTime(from.year, from.month, from.day);
  return nextHawlDate(hawlStart, from).difference(today).inDays;
}
