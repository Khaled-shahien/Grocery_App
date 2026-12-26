# Final Report: Grocery App Production Readiness

**Branch:** `production-readiness`, merged into `main` (fast-forward). It includes `origin/main` (`4f19d23`).
**Toolchain verified:** Flutter 3.48.0-0.5.pre, Dart 3.14, Gradle 9.3.1 / AGP 9.1 / Kotlin 2.4, Java 17.
Details: [AUDIT](AUDIT.md) · [DECISIONS](DECISIONS.md) · [CHANGELOG_PRODUCTION](CHANGELOG_PRODUCTION.md) · [HUMAN_ACTIONS](HUMAN_ACTIONS.md) · [STORE_COMPLIANCE](STORE_COMPLIANCE.md)

## 1. What was fixed and improved

### Correctness
- **Release builds had no network access** (missing INTERNET permission). Fixed.
- **Profile tab crash** when the cached user was missing. The PII cache was removed, and the profile is streamed from Firestore.
- Sign-in no longer reports failure when the profile document is missing. After sign-up the user lands in the app instead of bouncing back to login.
- **Cart:** was memory-only and **leaked between accounts**. It is now per-user in Firestore, reset on sign-out, quantities bounded to 1–99, and **money in integer piasters, shown as EGP** (it was a `$`/`₹` mix).
- **Favorites:** one live source for every heart (was one Firestore read per card, often stale).
- Session-driven routing (no back-to-login, safe deep links, no `currentUser!`). Onboarding marked as seen on every exit. Logout awaited and state cleared. Every auth error code mapped. Passwords no longer trimmed.
- Offline hangs on sign-up and name update fixed. Malformed API items are skipped instead of failing whole screens.

### Security
- Owner-only, schema-validated **Firestore rules**, compatible with existing data and installed v1.0.0 clients, with **19 emulator tests**.
- **App Check** (Play Integrity / App Attest in prod; debug providers elsewhere).
- No HTTP logging in release; HTTPS-only base URLs; timeouts; retries for idempotent requests only.
- No PII on the device (legacy cache purged); Android backups disabled; cleartext allowed **only in debug builds** and only to the local emulators.
- Release signing via a gitignored `key.properties`; **prod refuses to build debug-signed**; R8 + obfuscation + split debug info.
- Open-redirect-safe deep links; enumeration-safe password reset; account deletion with re-authentication.
- CI actions pinned by commit SHA.

### Architecture and quality
- Consistent `domain / data / presentation` layering for every feature; sealed `Result`/`Failure`; get_it composition root; go_router with a pure, tested redirect policy.
- Strict analyzer (`strict-casts/inference/raw-types` + ~40 rules): **0 issues** with `--fatal-infos`.

### UI/UX
- Material 3 design system with tokens; **light and dark**; **Arabic and English with full RTL**; Tajawal for Arabic.
- Complete loading / empty / error / offline states; optimistic updates with rollback and undo; haptics; Hero transitions; pull-to-refresh.
- Debounced search (Arabic/English, letter-variant aware), sort, filters, product details.
- 48 dp targets, semantics labels, AA contrast, 200% text without overflow, navigation rail on tablets.
- Account deletion, password reset, email verification, language/theme/consent settings, privacy policy, force update and maintenance screens, consent-gated analytics and crash reporting.

## 2. Metrics

| Metric | Before | After |
|---|---|---|
| Arm64 release APK | 26.0 MB | **23.7 MB (−8.7%)** |
| Bundled assets | 4.84 MB | **1.20 MB** |
| Catalog downloads when opening 3 categories | 4 | **1** |
| Firestore reads for the hearts on a 40-item grid | 40 per render | **1 listener per session** |
| Fixed splash delay | 3 s | **0** (leaves as soon as the session is known) |
| `flutter analyze` (strict) | n/a (5 diagnostics suppressed) | **0 issues** |
| Automated tests | 0 | **145 Flutter + 19 rules + 1 end-to-end** |
| Coverage, domain + state | 0% | **92.2%** (domain 91.2%, cubits 92.5%, data 88.3%) |
| Cold start (emulator) | median 2,454 ms | **inconclusive** (emulator crashed; re-measure on a device, HUMAN_ACTIONS 15) |

## 3. Production Readiness Checklist

✅ done · ⚠️ partial · ❌ needs your action

| Area | Item | Status |
|---|---|---|
| Correctness | All Critical/High audit issues fixed | ✅ |
| Correctness | Tests: unit, cubit, repository, widget, golden, integration | ✅ |
| Security | Firestore rules written and tested | ✅ |
| Security | Firestore rules deployed | ❌ HUMAN_ACTIONS 1 |
| Security | App Check in code | ✅ |
| Security | App Check enforcement in the console | ❌ HUMAN_ACTIONS 6 |
| Security | API keys restricted | ❌ HUMAN_ACTIONS 3 |
| Security | No secrets in the repo or history | ✅ |
| Security | Release hardening (R8, obfuscation, no cleartext, no release logging, backups off) | ✅ |
| Config | Flavors dev/staging/prod + validated config | ✅ |
| Config | Separate Firebase projects per flavor | ❌ HUMAN_ACTIONS 4 |
| Release | Final application ID / bundle ID | ❌ HUMAN_ACTIONS 2 |
| Release | Android signing (`key.properties`, Play App Signing) | ⚠️ wired in code; keystore ❌ HUMAN_ACTIONS 5 |
| Release | iOS signing / App Attest capability | ❌ HUMAN_ACTIONS 6–7 |
| Release | Dev release build with obfuscation | ✅ verified locally |
| Release | Prod release build | ⚠️ blocked by design until a keystore exists |
| Release | iOS build | ⚠️ in CI on macOS (can't run on Windows) |
| Release | Launcher icon + native splash | ⚠️ placeholder art; final art ❌ HUMAN_ACTIONS 12 |
| Release | Versioning (`1.1.0+2`) | ✅ |
| Observability | Crashlytics + Analytics with consent | ✅ code; console setup and symbol upload ❌ HUMAN_ACTIONS 10 |
| Ops | Force update / maintenance (Remote Config) | ✅ code; parameters ❌ HUMAN_ACTIONS 9 |
| Store | In-app account deletion | ✅ |
| Store | Privacy manifest, Data safety / App Privacy answers | ✅ |
| Store | Public privacy-policy URL, web deletion URL | ❌ HUMAN_ACTIONS 11 |
| UX | Arabic + English, RTL, dark mode, 200% text, a11y | ✅ |
| CI | Format, analyze, tests + coverage gate, rules, AAB, iOS | ✅ written; first run on GitHub after push |
| Performance | Size and network/Firestore cost reduced | ✅ |
| Performance | Startup and frame timing on real hardware | ❌ HUMAN_ACTIONS 15 |
| Business | Real backend, orders, payments | ❌ out of engineering scope; plan in DECISIONS D-20 |

No ❌ item above is within engineering scope: each needs console access, credentials, hardware or a business decision.

## 4. Decisions made on your behalf
See [DECISIONS.md](DECISIONS.md) for the full reasoning. In short:
- **D-02/D-26** Architecture and UI rewritten together, landed as one compiling commit.
- **D-03** Layered features without use-case classes. **D-04** Sealed Result/Failure, `dartz` removed. **D-05** get_it composition root.
- **D-06** Strict lints (and `avoid_redundant_argument_values` off: its auto-fix broke config).
- **D-07** Desktop/web platforms removed (Android + iOS only).
- **D-28 to D-32** (later) The app works without an account, the cart is a shopping list, the last catalog is kept on the phone.
- **D-08** No PII on device; no secure-storage dependency.
- **D-09** Existing Firestore paths kept (no data migration); new `carts/{uid}/items`.
- **D-10** Money as integer piasters in EGP. **D-11** Quantity 1–99.
- **D-12/D-13** Fake "free delivery" banner and fake "Verified" badge removed. The "checkout coming soon" sheet of D-13 was later replaced by the shopping list (D-29).
- **D-14/D-15** Session-driven go_router; Material 3 navigation bar instead of the curved bar.
- **D-16** Flavors via `--dart-define-from-file`; google-services plugin removed (Dart options).
- **D-17** App ID unchanged pending your decision.
- **D-18** Tolerant golden comparator. **D-19** CI pinned to the verified beta SDK.
- **D-20** Backend recommendation: Firestore + Cloud Functions, Paymob + cash on delivery, server-side re-pricing.
- **D-21** Tajawal Arabic font. **D-22** Emulator mode uses a `demo-` project. **D-23** Placeholder icon. **D-24** Analytics and crash reporting are opt-in. **D-25** Action snackbars persist only for screen-reader users.
- The merge of `origin/main`: legacy files it reformatted stay replaced; `flutter-quality.yml` is superseded by `ci.yml`.

## 5. Your to-do list (summary of HUMAN_ACTIONS.md)
1. Deploy the Firestore rules (after backing up the current ones).
2. Choose the final app ID / bundle ID.
3. Restrict the three Firebase API keys.
4. Create staging/prod Firebase projects and run `flutterfire configure` per flavor.
5. Create the upload keystore and `key.properties`; enroll in Play App Signing.
6. Register App Check apps and debug tokens, enable the App Attest capability, then enforce.
7. Set up iOS signing and run the first `flutter build ipa`.
8. Firebase Auth: enumeration protection, password policy, Arabic email templates.
9. Create the Remote Config parameters (`min_supported_build`, `maintenance_mode`, store URLs).
10. Enable Crashlytics; upload Dart symbols after each release.
11. Publish the privacy-policy URL and a web account-deletion URL; fill in the store privacy forms.
12. Replace the placeholder icon and splash art.
13. Install the "Delete User Data" extension as a server-side safety net.
14. Decide on the real backend and payment provider (D-20).
15. Re-measure startup on a physical device.
16. Move CI to stable Flutter when 3.48 stable ships.
17. Optional local cleanup (leftover desktop folders, the `../gw-verify` worktree).

## 6. Self-review
A fresh reviewer agent (no prior context) read `git diff origin/main...HEAD`. It found **no Critical or High issues** and confirmed the rules, redirect safety, logging, cleartext scoping and subscription lifecycles. It reported 8 Medium/Low issues, **all fixed in `bf405cc` with regression tests**:

| # | Severity | Issue | Fix |
|---|---|---|---|
| 1 | Medium | A non-finite or huge price from the (publicly writable, suspected) demo API could throw and leave the catalog loading forever | Bounded parsing (same limits as the rules), conversion inside `guard`, `LoadCubit` can't get stuck |
| 2 | Medium | Emulator-mode guard was an `assert` (stripped in release) | Real check before Firebase init |
| 3 | Medium | Add-to-cart before the cart loaded could overwrite the stored quantity | `add()` refused until the cart is ready |
| 4 | Low | Prod signing guard ran after a debug-signed AAB was written | Checked when the task graph is ready, for every `*ProdRelease` task |
| 5 | Low | `refreshUser` could emit after close or after sign-out | Guarded |
| 6 | Low | Profile stream died after a single error | Re-subscribes with backoff |
| 7 | Low | Products exceeding rules limits caused permanent sync errors | Rejected or dropped at parse time |
| 8 | Low | Sync errors from a previous account leaked into the next session | Write results scoped to the uid |

Known remaining limitation: two devices adding the *same* product at the same instant can still lose one increment (last write wins). This is acceptable for a cart; use `FieldValue.increment` or a transaction if it ever matters.
