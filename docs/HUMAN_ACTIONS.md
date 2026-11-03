# Actions That Need a Human

Everything here needs console access, accounts, credentials or a product/brand decision. All code and config for each item is already in place on the `production-readiness` branch.

> **No URGENT items.** No real secrets (service accounts, keystores, `.env` files, private keys) were found in the working tree or in git history. The committed Firebase client config is public by design; it still needs API-key restrictions (item 3).

Order: **1–5 before any public release**, then 6–14 before store submission. 15–18 are housekeeping.

---

## 1. Review, then deploy the Firestore security rules (Critical, S1)
The rules in the console are unknown (likely test mode). The new rules are owner-only and schema-validated, compatible with existing data and with v1.0.0 clients, and covered by 19 emulator tests.
1. Firebase console → Firestore → Rules: copy the current rules somewhere safe (rollback).
2. Run the tests locally: `cd firestore-tests && npm ci && npm run test:emulator` (needs Java 21+).
3. Deploy: `firebase deploy --only firestore:rules --project nti-project-811dc`
4. Smoke test: sign in, add to cart, favorite an item. Watch Firestore → Usage for denied requests over the next day.

## 2. Choose the final application ID / bundle ID (D-17)
`com.example.*` is rejected by Google Play, and the ID can't change after the first upload.
1. Pick an ID you own, e.g. `com.<yourcompany>.grocery`.
2. Android: change `appIdBase` in `android/app/build.gradle.kts`. Optionally move `MainActivity.kt` and update `namespace` to match.
3. iOS: change `PRODUCT_BUNDLE_IDENTIFIER` (3 Runner configurations) in Xcode.
4. Register the new IDs in Firebase (item 4) and regenerate the options.

## 3. Restrict the Firebase API keys (S5)
Google Cloud console → APIs & Services → Credentials, for project `nti-project-811dc`:
- **Android key** (`AIzaSyAFg3z…`): Application restriction "Android apps", adding each package name (`<appId>`, `<appId>.dev`, `<appId>.staging`) with its SHA-1 (debug, upload key, and the Play App Signing key).
- **iOS key** (`AIzaSyA4W5I…`): restriction "iOS apps" with the bundle ID.
- **Web key** (`AIzaSyDg1Rv…`): only used by the removed web/windows targets. Delete it, or restrict it to the Firebase Auth domain.
- API restrictions for each key: Identity Toolkit API, Token Service API, Cloud Firestore API, Firebase Installations API, Firebase App Check API, Firebase Remote Config API, Firebase Crashlytics API, Google Analytics for Firebase (Firebase Management not needed).

## 4. Separate Firebase projects per flavor (D-16)
Today dev, staging and prod all use `nti-project-811dc` (clearly marked in `lib/core/config/firebase/firebase_options_for_flavor.dart`).
1. Create `grocery-staging` and `grocery-prod` projects (keep the current one as dev). Enable Email/Password auth and Firestore (region close to Egypt, e.g. `europe-west1`/`me-central1`).
2. For each flavor, run:
   ```bash
   flutterfire configure --project=<project> --platforms=android,ios \
     --android-package-name=<appId>[.staging] --ios-bundle-id=<bundleId> \
     --out=lib/core/config/firebase/firebase_options_<flavor>.dart
   ```
   (Only the Dart options file is needed; the google-services Gradle plugin is intentionally not used.) Rename the generated class to `StagingFirebaseOptions` / `ProdFirebaseOptions` and switch the cases in `firebase_options_for_flavor.dart`.
3. Deploy the rules (item 1) to each project.

## 5. Android release signing
1. Create an upload key (keep it out of the repo):
   ```bash
   keytool -genkey -v -keystore ~/keys/grocery-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Create `android/key.properties` (gitignored):
   ```
   storeFile=/absolute/path/grocery-upload.jks
   storePassword=…
   keyAlias=upload
   keyPassword=…
   ```
3. Enroll in **Play App Signing** at first upload. Back up the keystore and passwords in a password manager.
4. For CI release builds, store the keystore (base64) and passwords as GitHub secrets and write `key.properties` in a workflow step.
5. Build: `flutter build appbundle --release --flavor prod --dart-define-from-file=config/prod.json --obfuscate --split-debug-info=build/symbols/prod`. Prod builds **refuse** to run without `key.properties`.

## 6. Turn on App Check enforcement (S2)
App Check is activated in code. Requests are only rejected once enforcement is on.
1. Firebase console → App Check → register the Android app with **Play Integrity** (add the SHA-256 of the Play App Signing key) and the iOS app with **App Attest** (and DeviceCheck).
2. Apple Developer portal → Identifiers → your App ID: enable the **App Attest** capability, then regenerate provisioning profiles (the entitlement is already in `ios/Runner/Runner.entitlements`).
3. Register debug tokens for dev/staging devices: run the app and copy the token printed in logcat/Xcode ("Enter this debug secret…"), then App Check → Apps → Manage debug tokens. **Never commit these tokens.**
4. Watch App Check → Metrics for ~1 week. When unverified traffic is about zero, **Enforce** for Cloud Firestore and Authentication.

## 7. iOS signing and first build
- Open `ios/Runner.xcworkspace`, set the Team for Runner, and confirm the bundle ID (item 2). Deployment target is iOS 15.
- Run `flutter build ipa --release --dart-define-from-file=config/prod.json --obfuscate --split-debug-info=build/symbols/ios`.
- iOS uses one scheme. Flavors there are selected by `--dart-define-from-file`. Separate iOS schemes/bundle IDs per flavor are an Xcode task if you need side-by-side installs.

## 8. Firebase Authentication settings
- Authentication → Settings → **Email enumeration protection**: enable it.
- Authentication → Settings → **Password policy**: require ≥ 8 characters with a letter and a number (matches the app's validator).
- Authentication → Templates: add **Arabic** versions of the verification and password-reset emails, and set the sender name.

## 9. Remote Config parameters (force update / maintenance)
Create these in Firebase → Remote Config (types matter):

| Key | Type | Default |
|---|---|---|
| `min_supported_build` | Number | `0` |
| `maintenance_mode` | Boolean | `false` |
| `store_url_android` | String | Play Store URL |
| `store_url_ios` | String | App Store URL |

To force an update, set `min_supported_build` to the first acceptable build number (the `+N` in `pubspec.yaml`).

## 10. Crashlytics and Analytics
- Enable Crashlytics in the console (the 404 seen in debug logs means it isn't enabled yet).
- After each obfuscated release build, upload the Dart symbols:
  `firebase crashlytics:symbols:upload --app=<firebase-app-id> build/symbols/prod`
- Analytics is off until the user consents in the app. Mark these GA4 events as key events if wanted: `sign_up`, `add_to_cart`, `begin_checkout`.

## 11. Privacy policy URL and store listings
- Host the privacy policy (the in-app text in `lib/l10n/app_*.arb` → `privacyPolicyBody` is a good starting point; have it reviewed for Egyptian PDPL Law 151/2020) at a public HTTPS URL.
- Put the URL in `config/prod.json` → `PRIVACY_POLICY_URL`, and set `SUPPORT_EMAIL`.
- Fill in Google Play **Data safety** and App Store **App Privacy** using `docs/STORE_COMPLIANCE.md`.
- Account deletion: both stores require an in-app path (done: Profile → Delete account). Play also requires a **web** deletion-request URL; provide one (a simple form or email is acceptable).

## 12. Final app icon and splash artwork
The launcher icon and splash are a generated placeholder (white basket on brand green). Replace `assets/branding/app_icon.png` (1024×1024, no transparency), `app_icon_foreground.png` (adaptive foreground, glyph within the central 66%) and `splash.png`, then run:
```bash
dart run flutter_launcher_icons && dart run flutter_native_splash:create
```

## 13. Server-side safety net for account data
Accounts deleted from the Firebase console (not via the app) leave their data behind. Install the **Delete User Data** Firebase extension, configured for paths `users/{UID}`, `carts/{UID}`, `favorites/{UID}` (recursive), or deploy an equivalent `auth.user().onDelete` function.

## 14. Real backend before taking orders (D-20)
The catalog comes from a public demo API (mockapi.io) and there is no checkout. See DECISIONS D-20 for the recommended path (catalog/inventory/orders on Firestore + Cloud Functions, Paymob for payments). Choosing the provider, signing the merchant agreement and getting the API keys are business steps.

## 15. Re-measure startup on a physical device
The Android emulator on the dev machine crashed repeatedly during the cold-start benchmark (`docs/CHANGELOG_PRODUCTION.md`, Phase 4), so startup numbers are inconclusive. On a mid-range Android phone, run:
```bash
flutter run --profile --flavor dev --dart-define-from-file=config/dev.json --trace-startup
```
for both `main` and this branch (3+ runs each) and compare `timeToFirstFrameMicros`.

## 16. Move CI to a stable Flutter release (D-19)
CI pins `3.48.0-0.5.pre` (beta), the exact SDK this branch was verified with. When 3.48 (or later) is stable, change `FLUTTER_VERSION`/`FLUTTER_CHANNEL` in both workflow files and run CI.

## 17. Local machine cleanup (optional)
- Delete the leftover `linux/`, `macos/`, `windows/` folders: they only contain regenerated build files and are gitignored.
- Delete the temporary worktree: `git worktree remove ../gw-verify`.
- Delete `grocery_app_production_prompt.md` if it isn't needed in the repo (it was never committed).

