# Production-Readiness Changelog

Branch `production-readiness`. Commit hashes refer to this branch. Phases 3 and 5 were done together (D-02).

---

## Phase 1: Discovery and audit

**Summary:** read the whole repository, checked the brief's assumptions (two were wrong: there was **no CI at all**, and the **cart was never stored in Firestore**), called the live demo APIs, and produced `docs/AUDIT.md` with a prioritized issue table (3 Critical, 10 High) and a phased plan.

**Commits:** `109e93f` docs: audit, decisions log, progress tracker.

**Verification:** `flutter analyze` reported "No issues" only because 5 important diagnostics were suppressed. Git history was scanned for secrets: none found.

**Behavior changes:** none.

**Risks / follow-ups:** the deployed Firestore rules couldn't be inspected (no console access), so they're treated as open (S1).

---

## Phase 2: Critical fixes and security hardening

**Summary**
- Repository: removed stray files and the unused desktop/web platforms; completed `.gitignore`.
- Dependencies: removed 6 unused or unmaintained packages (incl. `dartz`); declared the undeclared `shared_preferences`; upgraded to the latest majors; iOS target raised to 15.
- **C-01 (Critical):** release builds had **no INTERNET permission**. Fixed. Backups disabled (S4).
- **S1 (Critical):** owner-only, schema-validated Firestore rules, compatible with existing data and installed v1.0.0 clients; **19 emulator tests**.
- Android toolchain brought up to what Flutter 3.48 requires (the build was already broken on this SDK); google-services plugin replaced by Dart-side options per flavor.
- Flavors (`dev`/`staging`/`prod`) with `--dart-define-from-file`; hardcoded URLs removed; startup validation of the config.
- Hardened Dio: timeouts, retry with backoff (idempotent requests only), **no request/response logging in release** (S3), auth-token interceptor for a future first-party API.
- Release signing via a gitignored `key.properties`; **prod release refuses to build debug-signed**; R8 and resource shrinking.
- **App Check** activated (Play Integrity / App Attest in prod; debug providers elsewhere).

**Commits:** `569e9db`, `b02f9d2`, `53b2d92`, `f9911fd`, `fdfe4a6`, `d871e62`, `07e2a45`, `4654577`, `c9afa95`.

**Verification**
- Rules: `firebase emulators:exec … npm test` gives **19/19 passing**.
- `flutter build apk --release --flavor dev --obfuscate --split-debug-info=…` builds (57.4 MB universal APK).
- Each commit's tree was checked to compile in a separate worktree.

**Behavior changes:** the app now needs `--dart-define-from-file`. Without it, a configuration error screen appears instead of the app. Android app names now include the flavor (dev/staging).

**Risks / follow-ups:** rules deployment, App Check enforcement, separate Firebase projects and API-key restrictions are human actions (HUMAN_ACTIONS 1, 3, 4, 6).

---

## Phases 3 and 5: Architecture and UI/UX

**Summary**
- Every feature rebuilt as `domain/data/presentation` with repository interfaces, immutable Equatable state, a sealed `Result`/`Failure` model and a get_it composition root.
- go_router with a **pure, tested redirect policy** (session, onboarding, force update, maintenance), `StatefulShellRoute` tabs and deep links that survive sign-in.
- All Critical/High audit bugs fixed: C-02 profile crash, H-01 sign-in failing without a profile document, H-02 post-sign-up login bounce, H-03 routing, **H-04 cross-account cart leak (the cart is now per-user in Firestore)**, H-05 money as integer piasters in EGP, H-06 favorites consistency and cost. M-01…M-10 fixed as well.
- Design system: M3 theme from the brand green, **light and dark**, AA-contrast price colors, spacing/radius tokens.
- **Arabic and English with full RTL**. Tajawal bundled for consistent Arabic typography.
- Complete states (skeleton, empty, error-with-retry, offline banner), optimistic cart/favorites with rollback, undo, haptics, Hero transitions, pull-to-refresh.
- **Search** (debounced, Arabic letter-variant aware), sorting, category filter, product details.
- Accessibility: semantics labels, 48 dp targets, 200% text without overflow, NavigationRail on wide screens, reduced motion honored in onboarding.
- In-app **account deletion**, password reset, email verification, name editing, language/theme settings, privacy policy.
- Strict lints: `strict-casts/inference/raw-types` plus about 40 rules, **0 issues**.

**Commits:** `0c928ee` (the rewrite, D-26), `2e2849a`, `15a8a3d`.

**Verification**
- `flutter analyze --fatal-infos`: no issues.
- Manual run on an Android emulator against the Firebase emulators: onboarding → sign-up → welcome → home (live API data) → add to cart → cart → profile → switch to Arabic (full RTL) all worked. Screenshots in `docs/screenshots/after/`.
- Two production bugs found by the new tests were fixed (privacy URL normalization; `?from=/onboarding`). Offline hangs on sign-up and name update were found during manual QA and fixed.

**Before/after per screen** (before = `screenshot/`, after = `docs/screenshots/after/`)

| Screen | Before | After |
|---|---|---|
| Splash | 3 s fixed delay | Native splash; leaves as soon as the session is known |
| Onboarding | No skip; came back after "create account" | Skip on every page, both exits mark it as seen, localized, reduced-motion aware |
| Sign in / up | Width-scaled fonts, no autofill/toggle, trimmed passwords, raw errors | Themed fields, autofill, password toggle, inline validation, localized typed errors, loading button (no double submit) |
| Home | Hardcoded asset tiles and ₹ prices; ignored the API | Live recommended/deals/categories, greeting, search entry, skeletons, error/retry, pull-to-refresh |
| Categories | Wrong icons, refetch per screen | Correct icons, counts, shared cached catalog, sort |
| Product details | Broken mock (never reachable) | Real screen: Hero image, rating, discount, unit price, add/stepper, favorite |
| Cart | Memory only, shared across users, $/₹, fake delivery banner, dead checkout | Firestore per user, EGP, stepper 1–99, swipe/undo, subtotal, honest "checkout coming soon" |
| Favorites | N reads per grid, stale hearts | Single live source, undo, empty state |
| Profile | Crash without cache, fake "Verified", dead rows | Real verification + resend, edit name, language/theme/consent, privacy, about, sign out, delete account |

**Behavior changes (user-visible)**
- Prices show as EGP (they were `$` or `₹`). Values are unchanged.
- The curved bottom bar was replaced by a labelled Material 3 navigation bar (D-15).
- After sign-up the user goes straight into the app.
- The new password rule (≥ 8 characters with a letter and a digit) applies to new accounts only. Existing accounts can still sign in.
- The "free delivery" banner and the "Verified" badge are removed/made real (D-12).
- "Place order" became "Checkout", which explains that online ordering isn't available yet (D-13).

**Risks / follow-ups:** product names in the demo API are Arabic only. `nameEn` exists only for trending deals.

---

## Phase 4: Performance

**Summary:** image disk caching plus decode-at-display-size (`memCacheWidth`), removal of 3.4 MB of unused images and 4 unused fonts, a cached and de-duplicated catalog/home fetch (each category screen used to re-download the catalog), the per-card Firestore favorite reads removed (N → 1 listener), selective rebuilds (`BlocSelector`/`context.select`), no fixed 3 s splash, and parallel startup work.

**Commits:** `0c928ee` (bulk), `3de1a47` (parallel Remote Config init).

**Metrics.** Arm64 release APK, `--analyze-size`, same dependency set:

| Component | Before (legacy UI, `c9afa95`) | After | Δ |
|---|---|---|---|
| assets | 4.84 MB | 1.20 MB | −3.64 MB |
| Dart AOT (`libapp.so`) | 6.60 MB | 8.00 MB | +1.40 MB (new features, l10n, search, settings) |
| **APK total** | **26.0 MB** | **23.7 MB** | **−2.3 MB (−8.7%)** |

Network and Firestore cost:

| | Before | After |
|---|---|---|
| Catalog downloads when opening 3 categories | 4 (global + one per screen) | 1 (10-minute cache, shared in-flight request) |
| Home endpoints on "Trending deals" | refetched both on every open | 0 (shared cubit) |
| Firestore reads for a 40-product grid's hearts | 40 `get()` calls per render | 1 snapshot listener for the session |
| Image decode size (800 px source in a 160 dp tile) | full size | ≈ display size × DPR |

**Startup: inconclusive.** Profile-mode trace on the x86_64 emulator, first launch: before 6.27 s, after 13.1 s to first frame. Most of the difference falls *before* any Dart code runs (framework init 3.1 s vs 5.3 s), and both builds contain the same native SDKs. A repeated cold-start benchmark (`am start -W`) gave a legacy median of **2,454 ms** (5 runs), but the emulator crashed (exit 139, GPU emulation) after one run of the new build (**2,752 ms**, n=1). Time to an interactive screen did improve by design: the legacy splash waited a fixed **+3 s**, while the new router leaves the splash as soon as the session is known. **Action:** re-measure on a physical device (HUMAN_ACTIONS 15). Frame timings (build/raster) need a device that stays stable under DevTools, so they were not captured here.

**Behavior changes:** none beyond the removed splash delay.

**Risks / follow-ups:** startup and frame metrics on real hardware (HUMAN_ACTIONS 15).

---

## Phase 6: Testing and CI/CD

**Summary**
- **138 Flutter tests**: unit (money, validators, config, failure mapping, interceptors, redirect policy, DTOs, search), cubit (`bloc_test`), repository (fake_cloud_firestore, firebase_auth_mocks, mocktail), widget (auth forms, cart incl. RTL and 200% text) and **12 goldens** (light/dark × LTR/RTL).
- **19 Firestore rules tests** on the emulator.
- **Integration test** (`integration_test/app_flow_test.dart`): sign up → home → add to cart → favorite → cart → favorites → profile → sign out, on an Android emulator against the Firebase emulators.
- GitHub Actions: format, generated-code drift, analyze (fatal on infos), tests with a coverage gate, rules tests, obfuscated AAB and iOS no-codesign builds; a separate e2e workflow.

**Commits:** `b4e7b19`, `8f889ef`, `1fbb3ba`, `46ad487`, plus the integration-test commit.

**Verification**
- `flutter test`: 138/138 pass.
- Coverage: **domain 91.2%, state (cubits) 92.5%, domain + state 92.2%** (target ≥ 80%); data 88.3%.
- Integration test: run locally against the emulators (result recorded in FINAL_REPORT).
- The workflows weren't executed on GitHub (the branch isn't pushed). Every command they run was run locally on the same SDK, except the macOS iOS build, which can't run on Windows.

**Risks / follow-ups:** goldens use a 1.5% tolerance (D-18). If Linux CI rendering differs more, regenerate them on CI.

---

## Phase 7: Production readiness

**Summary**
- Crashlytics and Analytics behind **explicit consent** (off by default in the manifest/plist, a prompt, a switch in Profile). GA4 e-commerce events carry only IDs and amounts.
- Remote Config **force update / maintenance** screens, failing open.
- Adaptive launcher icon (placeholder art), light/dark native splash, version `1.1.0+2`.
- Store compliance: iOS privacy manifest, export-compliance key, AD_ID removed, Data safety / App Privacy answers (`docs/STORE_COMPLIANCE.md`), in-app account deletion, privacy policy.
- Backend gap analysis with a recommendation (Firestore + Cloud Functions, Paymob + cash on delivery; server-side re-pricing) in D-20.
- README rewritten; `HUMAN_ACTIONS.md` lists the remaining owner steps.

**Commits:** `a48a74c`, `1a1305f`, `79d8387`, plus docs.

**Verification:** analyze, tests and a debug build (resources incl. adaptive icons compile) pass. The prod release build needs a signing key (human action), and the dev release build was verified.

**Risks / follow-ups:** see `docs/HUMAN_ACTIONS.md` (Firebase console work, signing, final IDs, artwork, privacy URL, real backend).
