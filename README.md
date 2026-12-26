# Grocery App

[![CI](https://github.com/Khaled-shahien/Grocery_App/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Khaled-shahien/Grocery_App/actions/workflows/ci.yml)

A grocery app for Egypt, in **Arabic and English (full RTL)**, built with Flutter, BLoC and Firebase. Look around without an account, build a shopping list, tick it off in the shop, and sign in when you want it on every phone.

> **Status:** the client is ready; **ordering online is not** (no real backend or payments, see `docs/DECISIONS.md` D-20). Products come from a demo API.

## Screenshots

Captured on an Android emulator with the release build.

| Home | Category | Product | Shopping list |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/after/home_en.webp" width="200" alt="Home with search, the shopping list, categories and deals"> | <img src="docs/screenshots/after/category.webp" width="200" alt="Fruits, with add buttons and quantity steppers"> | <img src="docs/screenshots/after/product.webp" width="200" alt="Product page for bananas"> | <img src="docs/screenshots/after/list.webp" width="200" alt="Shopping list grouped by category, one of four products picked"> |

| Home (Arabic) | Shopping list (Arabic) | Dark theme | Without an account |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/after/home_ar.webp" width="200" alt="Home in Arabic, right to left"> | <img src="docs/screenshots/after/list_ar.webp" width="200" alt="Shopping list in Arabic"> | <img src="docs/screenshots/after/home_ar_dark.webp" width="200" alt="Home in Arabic, dark theme"> | <img src="docs/screenshots/after/profile.webp" width="200" alt="Profile page without an account"> |

Captures from before the redesign are in [`docs/screenshots/before/`](docs/screenshots/before/).

## Features
- **No account needed.** Browse, search, keep a list and favorites on the phone. Sign in later and they move into the account.
- **A shopping list, not a dead checkout:** grouped by the parts of the shop, tick products off, see what is left, share the list as text, finish and undo
- **Works without internet:** the last catalog opens at once, and an offline banner says so
- Deals, top rated products, categories, **search in Arabic and English**, sorting and filters
- Prices in **EGP**, computed in integer piasters. The list and the favorites follow the catalog, and the list says when a price went up
- Cart and favorites **synced to the account** (Firestore), optimistic updates with rollback, undo on removal
- Email sign-up / sign-in, password reset, email verification, **in-app account deletion**
- Light/dark theme, 200% text, screen-reader labels, 48dp targets, tablet layout with a navigation rail
- Force-update and maintenance mode via Remote Config
- Anonymous crash reports and statistics, **only after consent**

## Tech stack
- **Framework:** Flutter and Dart (CI pins Flutter 3.47.9), Material 3
- **State:** BLoC / Cubit (`flutter_bloc`) with immutable `equatable` state
- **Navigation:** `go_router` with a unit-tested redirect function
- **Dependency injection:** `get_it`
- **Networking:** Dio and Retrofit (generated clients) against a demo API
- **Firebase:** Authentication, Cloud Firestore, App Check, Crashlytics, Analytics, Remote Config
- **Localization:** `flutter_localizations` and ARB files (Arabic and English)
- **On the phone:** `shared_preferences` for the settings, the last catalog and the list without an account
- **Testing:** unit, Cubit, widget, whole-app, accessibility, golden and integration tests, plus Firestore rules tests on the emulator

## Architecture

```
lib/
├── app/                 bootstrap, DI (get_it), router (go_router), shell
├── core/                config, error (Result/Failure), network (Dio), money,
│                        theme/tokens, l10n helpers, widgets, observability
├── features/<feature>/
│   ├── domain/          entities + repository interfaces (pure Dart)
│   ├── data/            DTOs, Retrofit APIs, Firestore/Firebase repositories
│   └── presentation/    Cubits (immutable Equatable state), screens, widgets
└── l10n/                app_en.arb / app_ar.arb (+ generated code in gen/)
```

```mermaid
flowchart LR
  UI[Screens] --> C[Cubits]
  C --> R[(Repository interfaces)]
  R -.implemented by.-> D1[Retrofit + Dio -> demo API]
  R -.implemented by.-> D2[Firestore / Firebase Auth]
  D1 --> K[Last copy on the phone]
  S[SessionCubit] --> Router[go_router redirect]
  S --> Cart[CartCubit] & Fav[FavoritesCubit]
```

- **Errors:** every data call returns `Result<T>`. `FailureMapper` is the single place where exceptions become typed `Failure`s, and the UI maps failures to localized messages.
- **Routing:** a pure `resolveRedirect()` (unit-tested) drives splash → onboarding → app, plus force-update and maintenance. Signing in is a page above the app, never a gate.
- **Per-user state:** cart and favorites cubits follow the `SessionCubit`: on the phone without an account, in Firestore with one. Signing in merges the two, signing out clears them.
- **Offline:** `CachedFetch` keeps the last catalog in memory and on the phone; a failed refresh keeps the older data on screen and says so.
- Decisions and trade-offs: [`docs/DECISIONS.md`](docs/DECISIONS.md). Original audit: [`docs/AUDIT.md`](docs/AUDIT.md).

## Getting started

Requirements: Flutter **3.47.9** (the version CI uses), Java 17 for Android builds, Xcode 16+ for iOS, Node 20+ and Java 21+ for the Firestore rules tests.

```bash
flutter pub get        # also generates l10n
# Run a flavor (dev | staging | prod):
flutter run --flavor dev --dart-define-from-file=config/dev.json
```

A run without `--dart-define-from-file` shows a configuration error instead of silently calling the wrong backend. See [`config/README.md`](config/README.md) for the keys.

| Flavor | Android app id | App name | Firebase project |
|---|---|---|---|
| dev | `com.example.grocery_app.dev` | Grocery Dev | `nti-project-811dc` |
| staging | `com.example.grocery_app.staging` | Grocery Staging | dev project for now ⚠️ |
| prod | `com.example.grocery_app` | Grocery App | dev project for now ⚠️ |

⚠️ Separate Firebase projects and the final app ID are owner actions ([`docs/HUMAN_ACTIONS.md`](docs/HUMAN_ACTIONS.md)).

### Local backend (Firebase Emulator Suite)
```bash
firebase emulators:start --only auth,firestore --project demo-grocery
flutter run --flavor dev --dart-define-from-file=config/dev.json --dart-define=USE_FIREBASE_EMULATOR=true
```
Emulator mode uses the `demo-grocery` project ID, so it never touches real data.

### Code generation
```bash
flutter gen-l10n                                            # after editing lib/l10n/*.arb
dart run build_runner build --delete-conflicting-outputs    # Retrofit clients
```

## Testing
```bash
flutter analyze --fatal-infos                 # strict rule set, must be 0 issues
flutter test --coverage                       # unit + cubit + widget (+ golden on Linux)
node tool/coverage_report.mjs --min=80        # domain + state coverage gate
flutter test --update-goldens --tags golden   # regenerate goldens on Linux after UI changes (DECISIONS D-18)
cd firestore-tests && npm ci && npm run test:emulator    # security rules
# End-to-end (Android emulator + Firebase emulators running):
flutter test integration_test --flavor dev --dart-define-from-file=config/dev.json --dart-define=USE_FIREBASE_EMULATOR=true
```

CI ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)) runs format, analyze (fatal on infos), generated-code drift, tests with the coverage gate, the rules tests, an obfuscated Android AAB and an iOS no-codesign build on every PR. [`integration.yml`](.github/workflows/integration.yml) runs the end-to-end flow on main.

## Releasing
1. Bump `version: x.y.z+build` in `pubspec.yaml`. The build number must always increase. Use semver for `x.y.z`.
2. Android (needs `android/key.properties`; prod refuses to build without it):
   ```bash
   flutter build appbundle --release --flavor prod --dart-define-from-file=config/prod.json \
     --obfuscate --split-debug-info=build/symbols/prod
   firebase crashlytics:symbols:upload --app=<android-app-id> build/symbols/prod
   ```
3. iOS:
   ```bash
   flutter build ipa --release --dart-define-from-file=config/prod.json \
     --obfuscate --split-debug-info=build/symbols/ios
   ```
4. To force old versions to update, raise `min_supported_build` in Remote Config.

Store privacy answers: [`docs/STORE_COMPLIANCE.md`](docs/STORE_COMPLIANCE.md).

## Project status
Ordering online is not live: there is no real order backend or payment provider yet (`docs/DECISIONS.md` D-20). The cart is a shopping list until then (D-29). Staging and prod still point at the dev Firebase project, and the final app ID is pending; both are owner actions in [`docs/HUMAN_ACTIONS.md`](docs/HUMAN_ACTIONS.md). Full readiness status: [`docs/FINAL_REPORT.md`](docs/FINAL_REPORT.md).

## License
Released under the [MIT License](LICENSE).

Fonts: Poppins and Tajawal (SIL Open Font License 1.1). Product images and data are from the public demo API.

## Maintainer
Built and maintained by [Khaled Shahien](https://github.com/Khaled-shahien).
