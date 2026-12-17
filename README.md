# Zakat Calculator: Nisab & Gold

Flutter app (Android; iOS-ready code) that works out zakat on cash, bank savings, gold, silver, investments and business stock. Arabic (RTL) and English, 24 currencies, fully offline.

- Package id: `com.roidnet.zakatcalculator`
- Math lives in `lib/core/zakat/zakat_engine.dart` (pure Dart, unit tested): nisab 87.48 g gold or 612.36 g silver (user picks), 2.5% of net wealth, gold by karat, optional exclusion of worn jewelry, debts and bills deducted. Gold and silver prices are typed by the user (no network, no keys).
- Tools: Zakat al-Fitr, crops (10% / 5% / 7.5%), a short zakat guide, zakat date countdown, payment log and saved calculations.
- Data is stored on the device (SharedPreferences); pubspec lists Firebase packages. Religious-app flag is set (`AppConfig.isReligiousApp`) for ad policy.
- Ads: all five AdMob formats (banner above the slim bottom bar, interstitial at natural breaks, app-open on return from background, native with own MediaView factory, rewarded opening saved calculations for 24 hours). Pro removes all. Paywall close shows the welcome discount offering. Latin digits everywhere; WhatsApp is a button only, no number as text.
- Store assets: `store/` (EN and AR listings, 5 frames per language, feature graphics). Frames are rebuilt locally with `flutter test --tags screenshots --update-goldens test/screenshot_test.dart` then `python3 store/make_frames.py`.
- Build: GitHub Actions. `ci.yml` runs analyze + tests + debug-signed APK on push; `android_release.yml` (manual) builds a signed AAB/APK and can send the APK to Telegram. Release signing needs repo secrets `KEYSTORE_BASE64`, `KEYSTORE_STORE_PASSWORD`, `KEYSTORE_KEY_PASSWORD` (falls back to the store password), `KEYSTORE_KEY_ALIAS`; Telegram needs `TELEGRAM_API_ID`, `TELEGRAM_API_HASH`, `TELEGRAM_SESSION`, `TELEGRAM_CHAT_ID`.

iOS metadata: `fastlane/metadata/ios/<locale>/` is the canonical iOS source; top-level `fastlane/metadata/<locale>/` dirs are synced copies of it.

Versioning: `pubspec.yaml` is 1.0.11+11; `android_release.yml` sets version name/code from its manual workflow inputs at build time. Competitor study: `docs/competitor-study.md`.
