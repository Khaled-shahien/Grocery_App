# Store Compliance

Reference answers for the Google Play **Data safety** form and Apple **App Privacy** labels, based on what the code actually does on this branch. Re-check this whenever a dependency or feature changes.

## What the app collects

| Data | Source | Purpose | Shared with third parties? | Optional? |
|---|---|---|---|---|
| Email address | Sign-up / sign-in (Firebase Auth) | Account management, app functionality | No (Google is a processor) | **Yes**: the app works without an account |
| Name (first, last) | Sign-up, profile edit (Firestore `users/{uid}`) | App functionality (greeting, profile) | No | **Yes**: only with an account |
| User ID (Firebase uid) | Firebase Auth | Account, app functionality. Statistics and crash reports never carry it | No | **Yes**: only with an account |
| Purchase intent: cart and favorites | Firestore `carts/`, `favorites/` | App functionality (sync across devices) | No | **Yes**: without an account they stay on the phone |
| App interactions (sign-up, login, search, view item, add to cart/wishlist) | Firebase Analytics | Analytics | No | **Yes**: off until consent |
| Crash logs and diagnostics | Firebase Crashlytics | App functionality / stability | No | **Yes**: off until consent |
| Search terms | Firebase Analytics `search` event | Analytics | No | **Yes**: off until consent |

**Not collected:** location, contacts, photos, payment info, advertising ID (the `AD_ID` permission is removed and ad personalization is disabled), device identifiers for tracking. There are no ads and no tracking (`NSPrivacyTracking = false`).

## Security practices (both stores)
- Data is encrypted in transit (HTTPS only; Android blocks cleartext in release, iOS ATS has no exceptions).
- Users can delete their account and all its data in the app: Profile → Delete account (re-authentication → Firestore purge → auth deletion).
- Firestore access is restricted to the owning user by security rules (`firestore.rules`).
- Local data in SharedPreferences/NSUserDefaults: UI flags, the last catalog, which list items are ticked off and, without an account, the cart and favorites. Products that wait to be added to an account are filed under its opaque id. Nothing in it names a person. Android cloud/device-transfer backup is disabled.

## Google Play: Data safety answers
- Does your app collect or share user data? **Yes, collects; does not share.**
- Is all user data encrypted in transit? **Yes.**
- Do you provide a way to request data deletion? **Yes**: in-app, plus a web URL (required; see HUMAN_ACTIONS 11).
- Data types:
  - Personal info → **Email address**, **Name**, **User IDs**: collected, **optional**, for *App functionality* and *Account management*.
  - App activity → **App interactions**, **In-app search history**: collected, **optional**, for *Analytics*.
  - App info and performance → **Crash logs**, **Diagnostics**: collected, **optional**, for *App functionality*.
  - Financial info → **Purchase history**: no (no orders exist). Cart contents leave the phone only with an account; declare as *Other actions* under App activity if Play review asks.
- Advertising ID: **not used** (permission removed in the manifest).

## Apple: App Privacy labels
Matches `ios/Runner/PrivacyInfo.xcprivacy`:
- **Data Linked to You:** Contact Info → Email Address, Name; Identifiers → User ID; Usage Data → Product Interaction. Purpose: App Functionality; Product Interaction also Analytics, only after consent and without the account id (Apple allows one answer per type, so the stricter "linked" stays).
- **Data Not Linked to You:** Diagnostics → Crash Data (App Functionality).
- **Tracking:** none.
- Required-reason APIs declared: `NSUserDefaults` (CA92.1). Firebase and the plugins ship their own privacy manifests, which Xcode aggregates in *Product → Archive → Generate Privacy Report*. Review that report before submission.

## Other requirements checklist
| Requirement | Status |
|---|---|
| In-app account deletion | ✅ Profile → Delete account |
| Web account-deletion URL (Play) | ❌ human (HUMAN_ACTIONS 11) |
| Privacy policy URL in listing and in app | ⚠️ in-app text ✅; public URL ❌ human |
| Permission usage strings (iOS) | ✅ none needed (no camera/location/photos/tracking) |
| Android target SDK | ✅ 36 (Flutter default) |
| 64-bit, AAB | ✅ `flutter build appbundle` |
| Consent before analytics/crash collection | ✅ off by default, prompt + Profile switch |
| Export compliance (iOS) | Uses only standard HTTPS. Answer "uses exempt encryption" and add `ITSAppUsesNonExemptEncryption = NO` if desired |
