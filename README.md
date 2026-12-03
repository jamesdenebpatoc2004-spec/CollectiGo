# Collectigo

Collectigo is a Flutter prototype for a community trading-card marketplace. It
includes a storefront-style card browser, card details, a personal collection,
trade request history, and an inbox for accepting, declining, and completing
trades. It does not process payments or arrange real shipping.

## Run the demo

```powershell
flutter pub get
flutter run
```

Without Firebase settings the app uses clearly labelled demo data. Changes in
demo mode are kept in memory for the current app session.

## Connect Firebase

1. Create a Firebase project and a Cloud Firestore database.
2. In Firebase project settings, register the platform app you are running.
   Copy its API key, app ID, project ID, and messaging sender ID.
3. Run the app with those values supplied as Dart defines:

```powershell
flutter run `
  --dart-define=FIREBASE_API_KEY=your-api-key `
  --dart-define=FIREBASE_APP_ID=your-app-id `
  --dart-define=FIREBASE_PROJECT_ID=your-project-id `
  --dart-define=FIREBASE_MESSAGING_SENDER_ID=your-sender-id
```

For web, also supply `FIREBASE_AUTH_DOMAIN` and `FIREBASE_STORAGE_BUCKET` if
they are present in your Firebase app configuration. These values are client
configuration, not a substitute for Firestore security rules.

The app reads and writes these collections:

- `cards`: listings with `name`, `setName`, `rarity`, `price`, `category`,
  `seller`, `isOwned`, and `isPublished` fields.
- `tradeRequests`: offers and statuses (`pending`, `accepted`, `rejected`, or
  `complete`).

Sample cards remain visible alongside Firestore listings so the storefront has
content while the database is being populated. Adding a card or
submitting/updating a trade request writes to Firestore. Configure security
rules for your project before using real data; this prototype does not yet
include Firebase Authentication.

## Verify

```powershell
flutter test
flutter analyze
```
