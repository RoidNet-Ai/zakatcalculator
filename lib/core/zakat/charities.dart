/// Recognised zakat institutions, by currency/market. Public websites only,
/// each opened in the browser. The app takes no payments and endorses none.
/// URLs were checked reachable on Nov 27, 2026 (see store/data_sources.md).
class Charity {
  const Charity(this.name, this.url, this.currencies);
  final String name;
  final String url;

  /// Currencies of the markets this institution serves. Empty = worldwide.
  final List<String> currencies;
}

const List<Charity> charities = [
  Charity('Türkiye Diyanet Vakfı', 'https://tdv.org/tr-TR/zekat/', ['TRY']),
  Charity('BAZNAS', 'https://www.baznas.go.id', ['IDR']),
  Charity('Dompet Dhuafa', 'https://www.dompetdhuafa.org', ['IDR']),
  Charity('PPZ-MAIWP', 'https://www.zakat.com.my', ['MYR']),
  Charity(
    'Zakat Board, Islamic Foundation Bangladesh',
    'https://www.ezakat.gov.bd/',
    ['BDT'],
  ),
  Charity('Edhi Foundation', 'https://edhi.org', ['PKR']),
  Charity('Alkhidmat Foundation', 'https://www.alkhidmat.org', ['PKR']),
  Charity('Secours Islamique France', 'https://secours-islamique.org', ['EUR']),
  Charity('منصة إحسان', 'https://ehsan.sa', ['SAR']),
  Charity('بيت الزكاة', 'https://www.zakathouse.org.kw', ['KWD']),
  Charity('صندوق الزكاة', 'https://www.zakatfund.gov.ae', ['AED']),
  Charity('Qatar Charity', 'https://www.qcharity.org', ['QAR']),
  Charity('بنك الطعام المصري', 'https://www.egyptianfoodbank.com', ['EGP']),
  Charity('Islamic Relief UK', 'https://www.islamic-relief.org.uk', ['GBP']),
  Charity('Islamic Relief Canada', 'https://www.islamicreliefcanada.org', [
    'CAD',
  ]),
  Charity('Islamic Relief Worldwide', 'https://www.islamic-relief.org', []),
];

/// Institutions for [currency], followed by the worldwide ones.
List<Charity> charitiesFor(String currency) => [
  ...charities.where((c) => c.currencies.contains(currency)),
  ...charities.where((c) => c.currencies.isEmpty),
];
