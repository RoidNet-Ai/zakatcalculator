# Privacy text and store questionnaire answers: network call for prices (DRAFT)

## Add to the privacy policy (all languages, same meaning)
"Live gold and silver prices. When you tap 'Get live prices', the app contacts gold-api.com and open.er-api.com to fetch public gold and silver spot prices and the exchange rate for your chosen currency. The request contains no account, name, calculation, balance or asset data. These services receive your IP address and the currency code, as any website does, and handle them under their own terms. We save the last prices on your device so they can be shown offline."

Keep the existing lines: calculation data stays on the device; Google AdMob shows ads and may use device identifiers and consent choices (UMP); RevenueCat handles purchases when the user buys.

## Google Play Data safety (draft answers)
- Data collected or shared with third parties: no new data type for the price fetch. The IP address is processed by the two public APIs only as part of a normal request, and is not collected by us.
- Existing answers stay: AdMob (device or other IDs, advertising, optional per consent), RevenueCat (purchase history, app user id).
- "Data encrypted in transit": yes (both calls use HTTPS).
- "Users can request deletion": calculation data is on device and is removed by clearing app data or uninstalling.

## Apple App Privacy (draft answers)
- Tracking: AdMob per consent; the ATT prompt is shown before ads start (usage text in Info.plist). When denied, ads are non-personalized.
- Data not linked to you / not collected for the price call. Nothing new to declare.
- Keep AdMob (Identifiers, Usage data for advertising) and RevenueCat (Purchases, Identifiers) as already planned.

Needs the user's final review before any store form is filled.

## Firebase (Analytics, Crashlytics, Firestore), added after the price-fetch review
- Firebase Analytics: app events and device/app identifiers (collected, linked to device ID, analytics purpose). No zakat amounts or entered figures are logged.
- Firebase Crashlytics: crash logs and diagnostics (collected, not linked to identity, app functionality and analytics).
- Firestore: reads the public `config/app_control` document (version check). Feedback is written only when the user sends it: message, optional email, app version, platform, language.
- Update the Play Data safety form and the App Store privacy labels to include these before submission. The in-app privacy policy page must name them.
