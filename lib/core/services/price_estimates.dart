import '../zakat/zakat_engine.dart';

/// Built-in fallback estimate of the gold and silver price per gram, used
/// only when the user has not entered a price. Snapshot of 6 December 2026
/// spot (gold 3795.15 USD/oz, silver 46.3535 USD/oz) converted with the
/// open.er-api.com USD rates of the same day. The UI labels any figure based
/// on this estimate and invites entering today's price; the live fetch in
/// price_service.dart stays the up-to-date path.
const String priceEstimateDate = '2026-12-06';

const double _goldGramUsd = 122.02;
const double _silverGramUsd = 1.4903;

/// Units per 1 USD, 6 December 2026 (open.er-api.com).
const Map<String, double> _usdRates = {
  'USD': 1,
  'EUR': 0.9239,
  'GBP': 0.7708,
  'TRY': 50.9694,
  'SAR': 3.75,
  'AED': 3.6725,
  'EGP': 53.9218,
  'PKR': 276.1604,
  'INR': 93.0982,
  'MYR': 4.1846,
  'IDR': 18413.0939,
};

double? estimateGoldGram(String currency) {
  final rate = _usdRates[currency];
  return rate == null ? null : _goldGramUsd * rate;
}

double? estimateSilverGram(String currency) {
  final rate = _usdRates[currency];
  return rate == null ? null : _silverGramUsd * rate;
}

/// True when the active nisab basis has no entered price but a built-in
/// estimate exists for [currency].
bool usesPriceEstimate(ZakatInput input, String currency) {
  final gold = input.basis == NisabBasis.gold;
  final price = gold ? input.goldPrice : input.silverPrice;
  final estimate = gold
      ? estimateGoldGram(currency)
      : estimateSilverGram(currency);
  return price <= 0 && estimate != null;
}

/// [input] with missing prices filled from the built-in estimate, so the
/// nisab and the result are never blank. Entered prices always win.
ZakatInput withEstimatedPrices(ZakatInput input, String currency) =>
    input.copyWith(
      goldPrice: input.goldPrice > 0
          ? input.goldPrice
          : (estimateGoldGram(currency) ?? 0),
      silverPrice: input.silverPrice > 0
          ? input.silverPrice
          : (estimateSilverGram(currency) ?? 0),
    );
