# Final APP – Personal Expense Management App

Flutter + Firebase app for tracking income/expenses, budgets, debts, recurring bills, shared group expenses,
investments, AI insights, receipt OCR and voice entry.

## Architecture
- **Feature-first Clean Architecture**: each feature in `lib/features/<feature>/{domain,data,presentation}`.
- **State management**: Riverpod 2. **Routing**: go_router 14 with an auth guard.
- **Backend**: Firebase Auth, Cloud Firestore (offline persistence), Storage, Cloud Functions (`functions/`, Node 20, TypeScript).
- **Theming & i18n**: Material 3, light/dark/system, 6 seed colours, English/Vietnamese (`lib/l10n/*.arb`).

## Requirements
- Flutter 3.29+ (Dart 3.7+), Android SDK, JDK 17 (Gradle 8.10 does **not** run on Java 25:
  `flutter config --jdk-dir "<path-to-jdk-17>"`).
- A Firebase project (free Spark plan is enough for the app; Functions need the Blaze plan).

## Setup
```bash
flutter pub get

# 1. Connect your Firebase project (creates android/app/google-services.json + iOS plist)
dart pub global activate flutterfire_cli
flutterfire configure

# 2. In the Firebase console enable: Authentication (Email/Password, Google, Phone),
#    Cloud Firestore, Storage.

# 3. Deploy security rules + indexes
firebase deploy --only firestore,storage

# 4. (optional, Blaze plan) Cloud Functions: exchange rates, monthly report e-mail, weekly backup, AI tips
cd functions && npm install && cd ..
firebase functions:secrets:set GEMINI_API_KEY     # optional – falls back to rule-based tips
firebase functions:secrets:set SENDGRID_API_KEY   # optional – monthly report e-mail
firebase deploy --only functions

# 5. Run
flutter run
```
If Firebase is not configured yet the app shows a setup screen instead of crashing.

## Tests & quality
```bash
flutter analyze                              # 0 errors
flutter test                                 # unit + widget tests
flutter test --coverage
dart run scripts/verify_code_coverage.dart   # real domain coverage from coverage/lcov.info
```

## Feature map (where to find things in the app)
| Requirement | Screen |
|---|---|
| Income/expense entry, categories, tags, search | Transactions tab, `+` quick-add |
| Voice input (vi-VN) | Home → mic icon / "Voice" |
| Receipt OCR (ML Kit, on-device) | Home → scan icon / "Scan receipt" |
| Multi-currency, auto exchange rates | Settings → Base/Display currency |
| Debts & loans, repayments, reminders | Home → "Debts" |
| Budgets per category, 80 %/100 % alerts, suggestions | Budgets tab |
| Charts day/week/month, PDF/Excel export | Reports tab |
| Recurring bills & reminders | Home → "Bills" |
| Offline mode + sync status | Home app bar sync badge |
| Backup / restore (AES-256) | Home → "Backup" |
| Theme, dark mode, language | Settings |
| Groups, split & settle up, family budget | Home → "Groups" |
| AI chatbot, predictions, anomaly alerts, saving tips | Home → "AI insights" |
| PIN / biometrics / private mode | Settings → Security & Privacy |
| 50/30/20 planning | Budgets tab / Home → "50/30/20" |
| Bank / e-wallet link (sandbox), CSV import | Home → "Bank link" |
| Investments (stocks, crypto, gold, real estate) | Home → "Investments" |

## CI
`.github/workflows/ci.yml` runs `flutter analyze` and `flutter test` on every push / PR.
