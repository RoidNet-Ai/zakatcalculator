import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Gold and silver price per gram in the user's currency, with the time it
/// was fetched. Sources are free public endpoints that need no key and
/// receive no personal data: gold-api.com (spot USD per troy ounce) and
/// open.er-api.com (USD exchange rates).
class PriceQuote {
  const PriceQuote({
    required this.currency,
    required this.goldGram,
    required this.silverGram,
    required this.time,
  });

  final String currency;
  final double goldGram;
  final double silverGram;
  final DateTime time;

  Map<String, dynamic> toJson() => {
    'c': currency,
    'g': goldGram,
    's': silverGram,
    't': time.millisecondsSinceEpoch,
  };

  factory PriceQuote.fromJson(Map<String, dynamic> j) => PriceQuote(
    currency: j['c'] as String,
    goldGram: (j['g'] as num).toDouble(),
    silverGram: (j['s'] as num).toDouble(),
    time: DateTime.fromMillisecondsSinceEpoch(j['t'] as int),
  );
}

const double _gramsPerOunce = 31.1034768;
const _prefsKey = 'priceQuote';

PriceQuote? cachedQuote(SharedPreferences prefs, String currency) {
  final raw = prefs.getString(_prefsKey);
  if (raw == null) return null;
  try {
    final q = PriceQuote.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    return q.currency == currency ? q : null;
  } catch (_) {
    return null;
  }
}

Future<dynamic> _getJson(String url) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final req = await client.getUrl(Uri.parse(url));
    final res = await req.close().timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
    final body = await res.transform(utf8.decoder).join();
    return jsonDecode(body);
  } finally {
    client.close(force: true);
  }
}

/// Fetches live prices. Returns null on any failure so callers can fall back
/// to the cached value.
Future<PriceQuote?> fetchQuote(SharedPreferences prefs, String currency) async {
  // Be gentle with the free APIs: reuse a quote younger than one hour.
  final fresh = cachedQuote(prefs, currency);
  if (fresh != null && clock.now().difference(fresh.time).inMinutes < 60) {
    return fresh;
  }
  try {
    final r = await Future.wait([
      _getJson('https://api.gold-api.com/price/XAU'),
      _getJson('https://api.gold-api.com/price/XAG'),
      if (currency != 'USD') _getJson('https://open.er-api.com/v6/latest/USD'),
    ]);
    final xau = (r[0]['price'] as num).toDouble();
    final xag = (r[1]['price'] as num).toDouble();
    var rate = 1.0;
    if (currency != 'USD') {
      rate = ((r[2]['rates'] as Map)[currency] as num).toDouble();
    }
    if (xau <= 0 || xag <= 0 || rate <= 0) return null;
    final q = PriceQuote(
      currency: currency,
      goldGram: xau * rate / _gramsPerOunce,
      silverGram: xag * rate / _gramsPerOunce,
      time: clock.now(),
    );
    await prefs.setString(_prefsKey, jsonEncode(q.toJson()));
    return q;
  } catch (_) {
    return null;
  }
}

String quoteDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
