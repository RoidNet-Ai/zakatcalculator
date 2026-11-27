# Firestore setup for roidnet-ai (NOT applied yet, for review)

The app reads `config/app_control` and writes to `feedback`. Nothing in the shared project was created or edited by this build.

## Security rules (from the RoidNet standard)

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /feedback/{document=**} {
      allow create: if request.resource.data.keys().hasAll(['email', 'message', 'timestamp'])
                    && request.resource.data.message is string
                    && request.resource.data.message.size() > 0
                    && request.resource.data.message.size() <= 1000;
      allow read, update, delete: if false;
    }
    match /config/app_control {
      allow read: if true;
      allow write: if false;
    }
  }
}
```

The app sends: email (may be empty), message, timestamp (server), appVersion, package, platform, language.
The shared project's rules apply to all apps. Check them before publishing this one.

## Document `config/app_control`

Zakat keys live under the package map, so other apps are unaffected. See `docs/app_control_zakat.json`. Leave `latest_version` empty (or equal to the installed version) until a newer build is live in a store.
