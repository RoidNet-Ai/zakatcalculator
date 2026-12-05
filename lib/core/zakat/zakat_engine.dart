/// Pure zakat math. No Flutter imports so it is trivially testable.
///
/// Nisab (threshold): 20 mithqal of gold = 87.48 g, or 200 dirham of silver
/// = 612.36 g. Rate: 2.5% of net zakatable wealth held for one lunar year.
library;

const double goldNisabGrams = 87.48;
const double silverNisabGrams = 612.36;
const double zakatRate = 0.025;

/// Crops nisab: 5 awsuq, about 653 kg.
const double cropNisabKg = 653;

/// Zakat on shares/funds held for trade: a flat [zakatRate] on market
/// value, like trade goods. Indicative only (see the shares page note).
double zakatOnShares(double marketValue) =>
    marketValue <= 0 ? 0 : marketValue * zakatRate;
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

  double get pureGrams => grams * karat / 24;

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
    this.countPersonalJewelry = true,
    this.schoolCode = 'Hanafi',
  });

  final Map<String, double> amounts;
  final List<GoldItem> goldItems;
  final double silverGrams;
  final double goldPrice; // per gram, 24k
  final double silverPrice; // per gram
  final NisabBasis basis;
  final bool countPersonalJewelry;

  /// Madhhab picked for the jewelry rule: Hanafi, Shafii, Maliki, Hanbali.
  final String schoolCode;

  double amount(String key) => amounts[key] ?? 0;

  ZakatInput copyWith({
    Map<String, double>? amounts,
    List<GoldItem>? goldItems,
    double? silverGrams,
    double? goldPrice,
    double? silverPrice,
    NisabBasis? basis,
    bool? countPersonalJewelry,
    String? schoolCode,
  }) => ZakatInput(
    amounts: amounts ?? this.amounts,
    goldItems: goldItems ?? this.goldItems,
    silverGrams: silverGrams ?? this.silverGrams,
    goldPrice: goldPrice ?? this.goldPrice,
    silverPrice: silverPrice ?? this.silverPrice,
    basis: basis ?? this.basis,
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
    'gold': goldGrams * input.goldPrice,
    'silver': input.silverGrams * input.silverPrice,
  };
  final totalAssets = parts.values.fold<double>(0, (a, b) => a + b);
  final deductions = deductionKeys.fold<double>(
    0,
    (a, k) => a + input.amount(k),
  );
  final net = (totalAssets - deductions).clamp(0, double.infinity).toDouble();

  final unitPrice = input.basis == NisabBasis.gold
      ? input.goldPrice
      : input.silverPrice;
  final grams = input.basis == NisabBasis.gold
      ? goldNisabGrams
      : silverNisabGrams;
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
}) => people * kgPerPerson * pricePerKg;

class CropResult {
  const CropResult({required this.nisabReached, required this.due});
  final bool nisabReached;
  final double due; // kg
}

/// Zakat on harvested crops, in kilograms.
CropResult zakatOnCrops({required double harvestKg, required double rate}) {
  if (harvestKg < cropNisabKg) {
    return const CropResult(nisabReached: false, due: 0);
  }
  return CropResult(nisabReached: true, due: harvestKg * rate);
}

/// The next anniversary of [hawlStart] on or after [from] (date only).
DateTime nextHawlDate(DateTime hawlStart, DateTime from) {
  final today = DateTime(from.year, from.month, from.day);
  final next = _anniversary(hawlStart, today.year);
  return next.isBefore(today) ? _anniversary(hawlStart, today.year + 1) : next;
}

/// Whole days from [from] to the next anniversary of [hawlStart] (0 = today).
int daysUntilHawl(DateTime hawlStart, DateTime from) {
  final today = DateTime(from.year, from.month, from.day);
  return nextHawlDate(hawlStart, from).difference(today).inDays;
}

DateTime _anniversary(DateTime d, int year) {
  final lastDay = DateTime(year, d.month + 1, 0).day;
  return DateTime(year, d.month, d.day > lastDay ? lastDay : d.day);
}
