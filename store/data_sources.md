# Live price data: terms review (checked Nov 27, 2026)

The calculator's "Get live prices" button calls two free public endpoints from the device. No account, no API key, no user data in the request (only the currency code in the exchange-rate URL path).

| Source | Use | Terms found | Our compliance |
|---|---|---|---|
| gold-api.com (`/price/XAU`, `/price/XAG`) | Spot gold and silver, USD per troy ounce | https://gold-api.com/terms : lawful use only; no spamming or abuse (multiple requests per second can lead to an IP ban); data is provided as is, no accuracy guarantee. Home page: unlimited free real-time requests, no rate limit. No attribution requirement found. No restriction on commercial use found. | Two requests per tap, only when the user taps. Quote cached for one hour. In-app text names the source. Note that "as is" data means prices are guidance only; the app says to check the local market. |
| open.er-api.com (ExchangeRate-API open access) | USD to local currency rate | https://www.exchangerate-api.com/terms and /docs/free : free open endpoint, personal or commercial use allowed, caching allowed, **attribution required** with a link, no redistribution, rate limited (429 for 20 minutes if abused; once per hour is safe, data refreshes daily). Free plans can change or end without notice. | Attribution link "Rates By Exchange Rate API" to https://www.exchangerate-api.com shown under the price buttons. One request per tap, one-hour cache (the 1,500 requests a month limit belongs to the keyed free plan, not this open endpoint). |

Risks to keep in mind
- Both services can change or stop without notice. The app falls back to the last saved price with its date, or manual entry, so nothing breaks.
- Neither source guarantees accuracy. Prices are spot, not the local jeweller or market price.
- If volume grows, move to a keyed plan or a small own proxy that caches once an hour.

# Charity links (checked Nov 27, 2026)
Opened in the browser only, no payments in the app. Each page loaded with the expected organisation title, or came from the organisation's own search result:
TDV (tdv.org/tr-TR/zekat), BAZNAS, Dompet Dhuafa, PPZ-MAIWP (zakat.com.my), Zakat Board Bangladesh (ezakat.gov.bd, from the Islamic Foundation result), Edhi, Alkhidmat, Secours Islamique France, Ehsan (ehsan.sa), Kuwait Zakat House, UAE Zakat Fund (zakatfund.gov.ae, appeared in search; site did not load in the crawler), Qatar Charity, Egyptian Food Bank, Islamic Relief UK, Canada and Worldwide.
Rejected: misrelkheir.org (serves unrelated Japanese content), zakat.org.my (a local agent site, not the official LZS).
