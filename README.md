# Final APP – Personal Expense Management App

A cross-platform **Personal Finance & Expense Management** mobile application built with **Flutter 3**, **Material Design 3**, **Riverpod 2**, and **Firebase** using a **Feature-First Clean Architecture**.

Designed to work **offline-first** on the free **Firebase Spark** tier, `Final APP` combines daily expense tracking, multi-currency conversion, budgets, debt amortization, recurring bills, shared group splitting, AES-256 encrypted local backups, Vietnamese voice parsing, on-device ML Kit receipt OCR, and statistical spending insights without requiring paid cloud API billing.

---

## Team Information

- **Course:** Mobile Application Development (Final Project)
- **Instructor:** Dương Hữu Phước
- **Students:**
  - **Thân Vũ Gia Khiêm** (`524K0006`) — Clean Architecture scaffolding, GoRouter & Auth/Security (Salted SHA-256 PIN lock, 30s lockout, inline Forgot PIN, Biometrics, Private Mode), Transactions, Tags & `CategoryVisuals`, Budgets & 50/30/20, Debt Amortization, Offline Sync & AES-256 Backup, Unit Testing
  - **Bùi Quang Huy** (`523V0002`) — Multi-Currency & 3-Step FX Caching, Recurring Bills & Reminders, Shared Group Splitting & Family Budget (`SettleUpService`), Vietnamese Voice Parser & ML Kit Receipt OCR, On-Device AI Hub (WMA Forecast, MAD Outliers, Saving Tips, Advisor Chat), PDF/Excel Export, Bank Sandbox & Investments

---

## Key Features

### 1. Daily Transactions, Categories & Multi-Currency
- **Quick-Add Numeric Keypad (`QuickAddBottomSheet`):** Fast expense/income entry, `Repeat Last`, smart note-based category suggestion (`SmartCategoryChip`), date selection, and tag assignment.
- **Unified Iconography (`CategoryVisuals`):** 18 selectable Material icons and 12 curated accent colors shared across Home, Transactions, Quick Add, Category Manager, Budgets, and Reports.
- **Multi-Currency & 3-Step FX Lookup (`ExchangeRateDataSource`):** Supports `VND`, `USD`, `EUR`, `JPY`, `GBP`, `AUD`, `CAD`, `SGD`, and `THB`. Looks up Firestore `exchange_rate_cache`, falls back to free `open.er-api.com` cached in `SharedPreferences` for 6 hours, and retains static baseline rates offline.
- **Exact Minor-Unit Storage:** All amounts are stored as 64-bit integers (`amountMinor = round(MajorAmount × 100)`) to avoid floating-point rounding drift.

### 2. Budgets, Safe-to-Spend & 50/30/20 Planning
- **Dynamic Threshold Colors:** Progress bars automatically switch between **Green (`< 80%`)**, **Amber (`80% – 99%`)**, and **Red (`>= 100%`)** with daily **Safe-to-Spend** allowances and optional unused budget rollover.
- **Proactive Alerts & Recommendations:** Fires local notifications when spending crosses **80%** or **100%** in a period (`EvaluateBudgetThresholdsUseCase`) and proposes adjustments (`ProposeBudgetAdjustmentsUseCase`).
- **50/30/20 Rule Planner (`FinancialPlanningService`):** Automatically splits monthly income into Needs (50%), Wants (30%), and Savings (20%) budget allocations.

### 3. Debt & Loan Management + Recurring Bills
- **Borrowed & Lent Tracking:** Supports **None**, **Flat**, and **Reducing-Balance** interest modes with a full 12-month annuity amortization schedule (`DebtAmortizationService`).
- **Repayment Auto-Sync:** Recording partial or full loan repayments updates remaining balance (marking `0 ₫` as `Paid off`) and automatically logs the corresponding income/expense transaction.
- **Recurring Bills:** Weekly/monthly/yearly bills and credit installments with auto-advancing `nextDueDate`, local notifications, and simulated email/SMS reminder blueprints.

### 4. Shared Group Expenses & Family Budgets
- **4 Split Strategies:** Equal, Exact amounts, Percentages (enforces strict `100.0%` validation inline), and Shares.
- **Minimum-Transfer Settlement (`SettleUpService`):** Computes net balances ($b_i = \text{paid}_i - \text{owed}_i$) and uses a greedy matcher to settle $m$ members in at most $m - 1$ transfers.
- **Non-Enumerable Invite Codes:** Shareable codes stored in `group_invites/{code}` (`get` allowed for signed-in users, `list` denied).

### 5. On-Device Automation (Voice NLP, Receipt OCR & App Shortcuts)
- **Vietnamese Voice Input (`VietnameseMoneyParser`):** Parses `vi_VN` speech (`speech_to_text`) for currency, income intent (`lương`, `nhận`, `thưởng`…), relative dates (`hôm qua`, `thứ 6 tuần trước`…), and Vietnamese multipliers (`k`, `nghìn`, `lít`, `tr`, `triệu`, `củ`, `tỷ`, `rưỡi`).
- **On-Device Receipt OCR (`ReceiptOcrExtractor`):** Uses **Google ML Kit Text Recognition v2** (camera or gallery) to extract merchant name, total amount, date, confidence score (`50% – 100%`), and auto-suggest categories via `AutoClassifierService` (60+ keywords + persistent user corrections).
- **Android App Shortcuts (`shortcuts.xml`):** Long-press app icon shortcuts to jump directly to **Quick Add**, **Voice Entry**, or **Scan Receipt**.

### 6. On-Device AI Insights, Analytics & Export
- **WMA Spending Forecast (`SpendingPredictionService`):** Estimates next month's category spend via $\text{WMA} = 0.5 S_1 + 0.3 S_2 + 0.2 S_3$, linear trend $(S_1 - S_3)/2$, upcoming recurring bills $R$, and a $\pm 12.5\%$ confidence interval.
- **MAD Outlier Detection (`AnomalyDetectionService`):** Flags unusual spending spikes using robust Median Absolute Deviation ($x_i > M + 3.0 \times \max(\text{MAD}, 0.25 M)$), unfamiliar merchants (`> 500,000 VND`), and `>= 3×` frequency surges.
- **Personalized Saving Tips & Advisor Chat:** 4-rule savings analyzer and rate-limited (`15 req/min`) local financial advisor chat with explicit Privacy & Investment disclaimers.
- **Charts & Export (`ExportReportService`):** Interactive `fl_chart` Donut, Bar, and Net Savings Trend charts with Day/Week/Month/Year/Custom views plus **A4 PDF** and **2-sheet Excel (`.xlsx`)** export.

### 7. Security, Offline Sync, Bank Sandbox & Investments
- **App Lock & Privacy:** 4- or 6-digit **salted SHA-256 PIN** stored in Android Keystore (`FlutterSecureStorage`) with **30-second lockout** after 5 failed attempts, inline `Forgot PIN?` confirmation, biometric unlock (`local_auth`), and **Private Mode** balance masking.
- **AES-256-CBC Local Backups (`BackupRestoreService`):** Encrypts 7 collections using a SHA-256 password-derived key and a fresh 16-byte random IV per export.
- **Offline-First Sync (`SyncStatusService`, `ConflictResolutionService`):** Real-time top-bar badge (`Synced` / `Offline` / `Pending N changes`) powered by Firestore disk persistence, Last-Write-Wins (`updatedAt`), and soft-delete tombstones (`deletedAt`).
- **Open Banking Sandbox & Portfolio Tracker:** Mock OAuth connectors (`Vietcombank`, `MoMo`, `ZaloPay`, `PayPal`), flexible **CSV Statement Importer** (with SHA-256 duplicate detection), **Bank SMS Parser**, and per-user **Investment Portfolio** (`Stocks`, `Crypto`, `Gold`, `Real Estate`, `Savings Deposit`) persisted locally (`saved_investments_v2_{uid}`) with live CoinGecko price updates.

---

## Architecture & Project Structure

The codebase implements **Feature-First Clean Architecture**:
- **`domain/`**: Pure Dart entities, repository interfaces, use cases, and deterministic domain math services (no Flutter/Firebase coupling).
- **`data/`**: Firestore, `SharedPreferences`, `FlutterSecureStorage`, and REST API repository implementations.
- **`presentation/`**: Material 3 screens, widgets, and Riverpod 2 providers (`StreamProvider`, `FutureProvider`, `StateNotifierProvider`).

```text
lib/
├── core/
│   ├── currency/           # Multi-currency models, 3-step FX data source, conversion service
│   ├── firebase/           # Current UID helper
│   ├── localization/       # Locale controller (EN / VI)
│   ├── router/             # GoRouter 14 auth guard & ShellRoute (5 main tabs)
│   ├── theme/              # Material 3 Light/Dark themes & 6 seed accent colors
│   ├── utils/              # CategoryVisuals (18 icons + 12 colors), CurrencyFormatter
│   ├── voice/              # Speech-to-text service & VietnameseMoneyParser
│   └── widgets/            # Shared AmountText, EmptyState, ErrorState, LoadingSkeleton
├── features/
│   ├── ai/                 # WMA forecasts, MAD anomalies, saving tips, local AI chat
│   ├── analytics/          # Charts, period switcher, feedback, PDF/Excel export
│   ├── auth/               # Login, salted SHA-256 PIN lock, biometrics, Private Mode
│   ├── automation/         # 50/30/20 rule, ML Kit ReceiptOcrExtractor, AutoClassifierService
│   ├── budget/             # Budget math, Safe-to-Spend, 80%/100% local notifications
│   ├── data_management/    # Firestore persistence, LWW conflict resolver, AES-256 backup, DemoDataSeeder
│   ├── debt/               # Borrowed/lent tracking, amortization schedules, reminders
│   ├── home/               # Net Worth dashboard, 10-tile grid, recent transactions
│   ├── integration/        # Bank sandbox, CSV importer, SMS parser, Investment Portfolio
│   ├── main/               # Bottom navigation bar scaffold
│   ├── recurring/          # Recurring bills & scheduled reminders
│   ├── settings/           # Theme, language, currency, PIN settings, demo data trigger
│   ├── social/             # Group splitting, invite codes, Settle-Up, shared family budget
│   └── transaction/        # Transaction CRUD, QuickAdd, categories, tags, voice confirm modal
├── l10n/                   # English & Vietnamese ARB localization files
└── main.dart               # Guarded Firebase init, Firestore persistence, threshold listener, AppLockScreen
```

---

## Firestore Security Rules & Storage Map

Configured in [`firestore.rules`](firestore.rules):
- **`users/{uid}` & `/{document=**}`:** Strictly owner-only (`request.auth.uid == uid`) for `transactions`, `categories`, `tags`, `budgets`, and `recurring_rules`.
- **`debts/{debtId}` & `/repayments/{repaymentId}`:** Owner-only via `userId == request.auth.uid`.
- **`groups/{groupId}` & sub-collections:** Member-only (`auth.uid in memberUids`); non-members can only append themselves to `memberUids`/`members` via invite join.
- **`group_invites/{code}`:** Direct `get` allowed for authenticated users; `list` disabled to prevent code enumeration.
- **`exchange_rate_cache/{code}`:** Authenticated `read`, client `write: false`.
- **Local-only keys:** `saved_investments_v2_{uid}` (`SharedPreferences`) and `secure_pin_*` / `biometrics_enabled` (`FlutterSecureStorage`).

---

## Requirements & Setup

### Prerequisites
- **Flutter SDK:** `>= 3.29.0` (Dart SDK `>= 3.3.0 < 4.0.0`)
- **JDK:** **JDK 17** (Gradle 8.10.2 does not support Java 25; configure via `flutter config --jdk-dir "<path-to-jdk-17>"`)
- **Android SDK:** `minSdk 23`, NDK `27.0.12077973`
- **Firebase Project:** Free **Spark** plan is sufficient for all app features.

### Installation & Run
```bash
# 1. Install Dart/Flutter dependencies
flutter pub get

# 2. Configure Firebase (generates android/app/google-services.json & lib/firebase_options.dart)
dart pub global activate flutterfire_cli
flutterfire configure

# 3. Enable Authentication providers & Firestore in Firebase Console, then deploy rules
firebase deploy --only firestore,storage

# 4. (Optional – Blaze plan only) Deploy scheduled Cloud Functions
cd functions && npm install && cd ..
firebase deploy --only functions

# 5. Run on emulator or physical Android device
flutter run
```
> **Note:** If Firebase has not been configured yet, the app boots into `FirebaseSetupRequiredApp` with step-by-step setup instructions instead of crashing.

### Populating 3-Month Demo Data
After signing in, open **Settings → Seed 3-Month Demo Data** (`DemoDataSeeder`) to populate realistic multi-month Vietnamese transactions, budgets, recurring bills, 4-member group expenses, debts, and investment holdings (`SJC Gold`, `FPT`) for immediate testing.

---

## Feature Map (Where to Find Things in the App)

| Feature Group | Where to Access in App |
|---|---|
| Transactions, Search, Filter, Categories & Tags | **Transactions** tab, `+` Quick Add FAB, AppBar Category/Tag icons |
| Voice Input (`vi-VN`) & Android App Shortcuts | **Home → Voice** (or long-press app launcher icon) |
| Receipt OCR (ML Kit Camera / Gallery) | **Home → Scan receipt** |
| Multi-Currency & FX Rate Timestamp | **Settings → Base currency / Display currency** |
| Budgets, Safe-to-Spend & 80%/100% Alerts | **Budgets** tab |
| 50/30/20 Financial Planner | **Home → 50/30/20** or **Budgets** banner |
| Debts, Amortization Schedule & Payoff | **Home → Debts** |
| Recurring Bills & Reminders | **Home → Bills** |
| Charts, Period Analytics, PDF & Excel Export | **Reports** tab |
| Offline Sync Status (`Synced` / `Offline` / `Pending`) | **Home** top app bar status pill |
| AES-256 Encrypted Local Backup & Restore | **Home → Backup** |
| Groups, 4-Mode Split, Settle-Up & Family Budget | **Home → Groups** |
| AI Forecasts (WMA), Outliers (MAD), Saving Tips & Chat | **Home → AI insights** |
| PIN Lock, Biometrics & Private Mode | **Settings → Security & Privacy** |
| Bank/E-Wallet Sandbox, CSV Importer & SMS Parser | **Home → Bank link** |
| Investment Portfolio (`Stock`, `Crypto`, `Gold`, `Real Estate`) | **Home → Investments** |

---

## Testing, Static Analysis & CI

### Commands
```bash
# Static analysis (0 errors, 0 warnings)
flutter analyze lib test

# Run all 96 unit & widget tests across 16 test files
flutter test

# Measure domain test coverage
flutter test --coverage
dart run scripts/verify_code_coverage.dart

# Build debug APK
flutter build apk --debug
```

### Automated Test Suite Breakdown (96 / 96 Passing)
| Test File (`test/`) | Scope Verified |
|---|---|
| `core/currency/currency_converter_test.dart` | Cross-currency conversion & fallback rates |
| `core/voice/vietnamese_money_parser_test.dart` | 33 Vietnamese spoken money, date & intent cases |
| `features/ai/ai_layer_test.dart`, `saving_tips_test.dart` | WMA forecast, MAD Z-score outliers, 4-rule saving tips, chat rate limit |
| `features/analytics/analytics_test.dart` | Period analytics, A4 PDF & 2-sheet `.xlsx` generation |
| `features/auth/auth_security_test.dart` | Random salt generation & SHA-256 PIN verification |
| `features/automation/receipt_ocr_test.dart` | 10/10 retail Vietnamese/English receipt OCR text fixtures |
| `features/budget/budget_recurring_test.dart` | Rollover math, thresholds, Safe-to-Spend, recurring schedules |
| `features/data_management/data_management_test.dart`, `demo_data_seeder_test.dart` | AES-256-CBC encrypt/decrypt round-trip, wrong-password rejection, demo seeder |
| `features/debt/debt_amortization_test.dart` | Zero-interest, flat, and reducing-balance loan schedules |
| `features/integration/integration_test.dart`, `offline_sync_integration_test.dart` | Bank SMS sign/date parsing, CSV SHA-256 deduplication, LWW & tombstones |
| `features/social/group_split_settle_test.dart` | Multi-mode group splitting & greedy settlement |
| `features/transaction/transaction_unit_test.dart` | Minor-unit integer formatting & category suggestions |
| `test/widget_test.dart` | `BudgetDetailScreen` rendering & Vietnamese i18n labels |

GitHub Actions (`.github/workflows/ci.yml`) automatically runs `flutter analyze --no-fatal-infos`, `flutter test --coverage`, domain coverage verification (`scripts/verify_code_coverage.dart`), and TypeScript type-checking for `functions/` on every push and pull request.

---

## Known Limitations & Scope Notes
- **Voice Input Scope:** Uses in-app `speech_to_text` (`vi_VN`) and Android App Shortcuts (`shortcuts.xml`) rather than OS-level Google Assistant or Siri voice routing.
- **Email/SMS Reminders:** Implemented as client-side notification blueprints alongside local push notifications because Firebase Spark excludes paid Cloud Functions / SendGrid / SMS gateways.
- **Bank Connectors:** Bank/e-wallet linking runs in Open Banking sandbox mode paired with real CSV statement import and SMS/notification text parsing.
- **Hardware-Dependent Flows:** Live microphone capture, physical camera shutter OCR, hardware biometrics, Google Sign-In, and Phone OTP require a physical Android device with Google Play Services / SIM.
