# Engineering Decisions

Each entry gives the decision, the alternatives considered, and the reason. All of these are reversible unless noted.

## D-01: Branch and baseline
- **Decision:** work on `production-readiness`, branched from `chore/flutter-dependency-refresh` at `bed34c6` (one commit ahead of `main`). The uncommitted lockfile and `analysis_options` changes are carried over and superseded by the dependency refresh.
- **Alternatives:** branch from `main` and lose the lockfile refresh.
- **Why:** the refresh branch is the newest consistent state of the code.

## D-02: Do Phases 3 (architecture) and 5 (UI/UX) together, feature by feature
- **Decision:** every screen is rewritten once. Each feature commit covers layering, theme tokens, l10n, states and accessibility together.
- **Alternatives:** refactor the architecture first, then restyle each screen again.
- **Why:** nearly every widget has to change for l10n/RTL and for theme tokens anyway. Touching each file twice doubles the review cost and the regression risk.

## D-03: Target architecture is pragmatic layering without use cases
- **Decision:** `features/<name>/{data,domain,presentation}`. `domain` holds immutable entities and abstract repositories. `data` holds DTOs, data sources and repository implementations. `presentation` holds Cubits (immutable Equatable state), screens and widgets. Cubits depend on repository interfaces.
- **Alternatives:** (a) full Clean Architecture with a use-case class per action; (b) keep Cubit-first with services called from widgets.
- **Why:** (a) would add about 25 one-line pass-through classes with no behavior. (b) is what made the current code untestable. Repository interfaces give the test seam and keep Firebase and Dio out of the UI. Use cases can be added per feature later if real orchestration logic shows up (checkout will likely need one).

## D-04: Error model is a Dart 3 sealed `Result<T>` plus a sealed `Failure`, and `dartz` is removed
- **Decision:** `core/error/result.dart` (`Success`/`Err`) and `core/error/failure.dart` (`NetworkFailure`, `TimeoutFailure`, `ServerFailure`, `AuthFailure(code)`, `PermissionFailure`, `NotFoundFailure`, `ValidationFailure`, `UnknownFailure`). Mapping from `DioException`, `FirebaseAuthException` and `FirebaseException` lives in `core/error/error_mapper.dart`. The UI turns a `Failure` into a localized message, so raw exception text is never shown.
- **Alternatives:** keep `dartz` `Either`; switch to `fpdart`.
- **Why:** `dartz` hasn't been released since 2022. Sealed classes give exhaustive `switch` with no dependency, and the team only used `fold`.

## D-05: DI is a `get_it` composition root with constructor injection
- **Decision:** `lib/app/di.dart` registers singletons (Firebase instances, Dio clients, repositories). Cubits are created in `BlocProvider`s by reading the locator **only at the composition boundary** (app widget and router). Classes never call `GetIt.I` internally.
- **Alternatives:** `injectable` codegen; `RepositoryProvider` only; Riverpod.
- **Why:** about 10 registrations don't justify codegen. `RepositoryProvider` alone makes the router's redirect logic awkward, because it needs the session outside the widget tree. Riverpod would replace BLoC, which the brief rules out.

## D-06: Lints are `flutter_lints` 6 plus strict analyzer modes and a curated rule list
- **Decision:** `strict-casts`, `strict-inference`, `strict-raw-types`, and rules such as `unawaited_futures`, `discarded_futures`, `cancel_subscriptions`, `close_sinks`, `use_build_context_synchronously` (no longer suppressed), `avoid_dynamic_calls`, `prefer_const_constructors`, `directives_ordering`, `prefer_single_quotes`, `always_declare_return_types`, `avoid_print`, `require_trailing_commas` and `use_super_parameters`. Generated files (`*.g.dart`, `lib/l10n/gen/**`) are excluded.
- **Alternatives:** `very_good_analysis`.
- **Why:** VGA turns on `public_member_api_docs` and other rules that are mostly noise in an app (as opposed to a package). A curated list catches the real bug classes found in the audit (unawaited futures, context after await, dynamic calls) without forced boilerplate.

## D-07: Remove the `linux/`, `macos/`, `windows/` and `web/` platform folders
- **Decision:** delete them, along with their entries in `firebase_options.dart`.
- **Alternatives:** keep them "just in case".
- **Why:** the target is Android and iOS for Egypt. Desktop/web carry plugin registration churn (they were the only files modified in the working tree), stale Firebase registrations, and test burden. They can be restored with `flutter create --platforms=web,macos .` plus `flutterfire configure`.

## D-08: No PII cache in SharedPreferences, and `flutter_secure_storage` is not added
- **Amended by D-28 and D-30:** SharedPreferences also keeps the last catalog, the ticks, and the cart and favorites of someone without an account.
- **Decision:** remove the `User Data` JSON cache. The profile comes from a Firestore snapshot stream; Firestore's on-device cache gives offline reads. SharedPreferences keeps only non-sensitive flags (onboarding seen, locale, theme mode, analytics consent). `android:allowBackup="false"`.
- **Alternatives:** move the cache to `flutter_secure_storage`.
- **Why:** the cache was the cause of crash C-02 and it duplicated data Firestore already caches. Keeping no secret is safer than keeping it encrypted, and it avoids a dependency with Keychain/Keystore edge cases. If tokens are ever stored for a first-party backend, add `flutter_secure_storage` then.

## D-09: Keep the existing Firestore paths so existing user data stays valid
- **Decision:** profile `users/{uid}` (fields `uId`, `fName`, `lName`, `email`, plus a new `createdAt`) and favorites `favorites/{uid}/userFavorites/{productId}` (same product JSON shape, plus `addedAt`) **don't change**. The cart is new: `carts/{uid}/items/{productId}`.
- **Alternatives:** move everything under `users/{uid}/...`.
- **Why:** moving paths without a migration would silently hide existing users' favorites, and the brief forbids modifying real user data. The cart mirrors the favorites layout so the rules stay uniform.

## D-10: Money is integer minor units (piasters) and displayed as EGP
- **Decision:** a `Money` value object stores `int minor`. API prices (`num`) are converted once at the DTO boundary with `(price * 100).round()`. Totals are integer sums. Display uses `intl` `NumberFormat.currency(name: 'EGP')` in the active locale.
- **Alternatives:** the `decimal` package; keep `double`.
- **Why:** integers are exact and need no dependency. The data is Egyptian-pound priced (Egypt is the market). **User-visible:** `$`/`₹` become EGP. No price *values* change.

## D-11: Cart quantity is bounded to 1-99 per line
- **Decision:** the client clamps quantity to 1-99, and the Firestore rules enforce the same range. Decrementing at 1 offers removal instead of going to 0.
- **Why:** a safety and UX bound, not a business rule. It stops absurd writes and keeps rule validation simple. **Recommendation:** the real stock and limit rules must come from the inventory backend (see D-20).

## D-12: Remove the fake "free delivery" banner and the misleading "Verified" badge
- **Decision:** delete the static "Add items worth ₹130 more for FREE delivery" text. The badge shows the real `emailVerified` state with a "Resend verification" action.
- **Why:** both claimed things the system doesn't do. Delivery thresholds are a business rule I'm not allowed to invent.

## D-13: "Place order" becomes an informational "checkout coming soon" sheet
- **Superseded by D-29.** The button and its sheet are gone.
- **Decision:** keep the button and show a sheet explaining that online checkout isn't available yet. No order is created.
- **Why:** an empty `onPressed` reads as broken. Real payments are out of scope (D-20).

## D-14: Navigation uses go_router redirect driven by a `SessionCubit`, with `StatefulShellRoute` tabs
- **Amended by D-28:** signed out no longer means `/login`; the whole app is open.
- **Decision:** a `GoRouterRefreshStream` listens to the session. The redirect handles unknown → `/splash`, onboarding not seen → `/onboarding`, signed out → `/login`, and signed in on an auth route → `/home`. Tabs are `StatefulShellRoute.indexedStack`, which keeps each tab's state and gives each tab a URL.
- **Why:** this fixes H-03, removes manual `push`/`go` session logic from screens, and makes deep links safe.

## D-15: Replace `curved_navigation_bar` with Material 3 `NavigationBar`
- **Decision:** use M3 `NavigationBar` with labelled destinations. **User-visible change.**
- **Alternatives:** keep the curved bar and add semantics.
- **Why:** the package exposes no labels or semantics, its fixed heights break at large text, and it doesn't mirror for RTL. `NavigationBar` gets all three for free and follows the theme, including dark mode.

## D-16: Flavors use `--dart-define-from-file`, Android `productFlavors`, and Dart-side Firebase options
- **Decision:** `config/{dev,staging,prod}.json` hold `FLAVOR`, `PRODUCTS_API_BASE_URL` and `HOME_API_BASE_URL`. `AppConfig.fromEnvironment()` reads them, and `firebase_options_<flavor>.dart` are picked by flavor. Android flavors `dev` (`.dev` suffix), `staging` (`.staging` suffix) and `prod` (no suffix) let the three install side by side. **The `com.google.gms.google-services` Gradle plugin and `google-services.json` are removed.** Firebase is initialized from the Dart options, which FlutterFire supports.
- **Alternatives:** keep the google-services plugin with a `src/<flavor>/google-services.json` per flavor.
- **Why:** with the plugin, any flavor whose package name isn't registered in Firebase **fails to build**. Only `com.example.grocery_app` is registered today, so staging and prod builds (and CI) would break until a human registers the apps. With Dart options every flavor builds today. **Today staging and prod point at the dev Firebase project** (clearly marked in the code), and separate projects are a human action. Trade-off: native crashes that happen *before* Dart initializes Firebase aren't captured. That's acceptable for a Flutter app.

## D-17: Keep `applicationId`/bundle ID `com.example.grocery_app` for now, and flag it as a human decision
- **Decision:** the prod `applicationId` stays `com.example.grocery_app`, and dev/staging add suffixes.
- **Why:** the final store identifier is permanent after the first upload and is tied to branding and Firebase registration. That's the owner's call, so it's listed in HUMAN_ACTIONS (step-by-step), with every reference in one place (`android/app/build.gradle.kts` `appIdBase`).

## D-18: Goldens are rendered and enforced on Linux (CI)
- **Decision:** goldens in `test/golden/goldens` are the Linux renders produced by CI. The `golden` tag is skipped on Windows and macOS via `dart_test.yaml` (`on_os`), and the comparator still accepts ≤ 1.5% pixel difference for anti-aliasing noise between Linux runners.
- **Why:** the original approach (goldens generated on Windows, 1.5% tolerance) failed on CI: Linux rasterizes the Arabic text lines ~3 px differently, giving 1.6–3.8% diffs with no visual regression. A single canonical OS keeps goldens strict without flaky tolerances.
- **Updating goldens:** run `flutter test --update-goldens --tags golden` on Linux (CI runner, WSL or Docker). When a golden fails on CI, the `golden-failures` artifact contains the Linux `*_testImage.png` renders; review them, then copy them over the goldens.
## D-19: CI pins the Flutter version that was verified locally (3.47.9, stable)
- **Why:** reproducibility. The lockfile was resolved and every check passed on this exact SDK. **Recommendation:** move to the next stable release when it comes out (HUMAN_ACTIONS), changing the version in one place in the workflow.


## D-20: Backend for a real launch (catalog, inventory, orders, payments). Recommendation only, not implemented
**Today:** the products come from two public mockapi.io endpoints (anyone can edit them), and nothing creates orders. Cart prices are display snapshots.

**What a real launch needs:**
1. **Catalog and inventory owned by the business:** product master data, per-branch stock, prices with history, and admin tooling.
2. **Orders:** an `orders/{orderId}` model (lines, quantities, server-computed totals, delivery slot and address, status machine *pending → paid → preparing → out for delivery → delivered / cancelled*), written **only by the server**.
3. **Server-side pricing:** checkout is a callable Cloud Function that reads the cart, **re-prices every line from the catalog, re-checks stock**, applies delivery fees and promotions, and creates the order. **Client-sent prices are never trusted.** The cart's `unitPriceMinor` is only for display.
4. **Payments:** an intent created server-side, the provider's hosted checkout or SDK, and **webhook-confirmed** payment status (never trust the client's "success").
5. Delivery addresses, a notifications channel (FCM), and refunds/cancellations.

**Backend options**

| Option | Pros | Cons |
|---|---|---|
| **A. Firestore + Cloud Functions (recommended)** | Already in use (auth, rules, emulator tests); no servers to run; Functions handle checkout, webhooks and stock with transactions; scales to an early-stage Egyptian grocery easily | Reporting/analytics needs BigQuery export; complex inventory queries are limited |
| B. Dedicated API (NestJS/Go + Postgres) behind Firebase Auth tokens | Relational inventory and reporting; ACID across tables | A service to build and operate (hosting, on-call, migrations); slower to first order |
| C. Commerce SaaS (Shopify/commercetools headless) | Admin, catalog and orders out of the box | Cost; Arabic/EGP/local payment support varies; less control |

**Payment providers for Egypt**

| Provider | Notes |
|---|---|
| **Paymob (recommended first)** | Widest local coverage: cards (Meeza, Visa/MC), mobile wallets (Vodafone Cash etc.), kiosks, installments (valU, Souhoola); Flutter SDK + server API + HMAC-signed webhooks; EGP settlement |
| Fawry | Very strong cash/kiosk network and FawryPay cards; good as a second method for cash-preferring customers |
| Stripe | Not available to Egyptian-registered businesses (as of the last review); only viable for a foreign entity |
| Cash on delivery | Lowest friction locally; needs server-side order confirmation and COD reconciliation |

**Recommendation:** Option A. Move the catalog into Firestore (read-only to clients by rules, edited through an admin tool or Functions); add a `createOrder` callable Function that re-prices and reserves stock in a transaction; integrate **Paymob** (cards + wallets) with webhook confirmation, plus **cash on delivery** at launch; add Fawry later if kiosk payments are wanted. The client changes are contained: swap `CatalogRepositoryImpl`'s data source, and add a checkout feature behind a new repository. The cart model already uses integer money.

## D-21: Tajawal bundled as the Arabic fallback font
- **Why:** Poppins has no Arabic glyphs, so Arabic text used each OEM's fallback font. Tajawal (SIL OFL, 184 KB for three weights) gives consistent Arabic typography, pairs with Poppins' geometric style, and makes golden tests deterministic.

## D-22: Emulator runs use a `demo-grocery` project id
- **Why:** with `USE_FIREBASE_EMULATOR=true`, bootstrap overrides the Firebase project ID with a `demo-` ID, so emulator-based tests and manual QA can never reach real data. Debug builds alone allow cleartext to `10.0.2.2`/`localhost` (debug source set); release keeps cleartext blocked. The assert in bootstrap also forbids emulator mode in prod builds.

## D-23: Generated placeholder launcher icon and splash
- **Why:** the app shipped Flutter's default icon, and the only brand mark (lemon, 171×186 px) is too small for a 1024 px store icon. A white Material basket glyph on brand green is generated reproducibly (`tool/brand/`) and fed to `flutter_launcher_icons`/`flutter_native_splash`. Final artwork is a human action (HUMAN_ACTIONS 12).

## D-24: Analytics and crash collection are opt-in
- **Decision:** collection is disabled in the Android manifest and iOS Info.plist and enabled at runtime only after the user taps "Allow" (a one-time prompt; a switch in Profile). Debug builds never send crash reports.
- **Alternatives:** on by default with opt-out.
- **Why:** the brief says "respect user consent". Egypt's PDPL (Law 151/2020) favors explicit consent, and it keeps the store privacy answers simple.

## D-25: Snackbars with actions auto-dismiss unless a screen reader is on
- **Why:** recent Flutter makes action snackbars persistent by default, which covered the checkout button. They now use `persist: MediaQuery.accessibleNavigationOf(context)`, so screen-reader users still get unlimited time to reach "Undo".

## D-26: The feature rewrite landed as one commit
- **Why:** the legacy features were coupled through global mutable cubits and shared models (e.g. the cart model inside `categories`). Splitting per feature would have needed throwaway adapters for every step to keep each commit compiling. The infrastructure work before it (deps, toolchain, rules, config, network, App Check) and the follow-ups (tests, performance, fonts, compliance) are separate, focused commits.

## D-27: Merging `origin/main` (4f19d23) and retiring `flutter-quality.yml`
- **Decision:** merged (not rebased) so history is preserved. Legacy files that `origin/main` only reformatted stay deleted (they were replaced). README kept from this branch. `flutter-quality.yml` (format + analyze) removed because `ci.yml` runs the same checks plus tests, coverage, rules tests and builds. Its practice of pinning actions by SHA was adopted in `ci.yml`/`integration.yml`.
- **Why:** two workflows running the same checks would double CI minutes and give conflicting signals.

## D-28: The app works without an account
- **Decision:** nothing asks for an account. Without one, the cart and the favorites are kept on the phone (`CartPhoneStore`, `GuestFavoritesStore`). Signing in adds them to the account: a product that is in both carts keeps the larger quantity, and a favorite that is there already is left alone. The merge reads the server, never the local cache. From the moment somebody signs in, the products wait for that account only (stored under its opaque id), so they cannot end up in the account that signs in next. They leave the phone once the server has confirmed everything. While they wait, the cart and the favorites say so and offer to try again.
- **Alternatives:** Firebase anonymous accounts. They need the network at the first start, leave accounts behind that nobody cleans up, and linking fails when the email exists already, which is the common case.
- **Why:** somebody who installs a grocery app wants to see products and prices first. Running an interrupted merge again gives the same result, unless the cart was changed in between: a line that was removed in those seconds comes back. That was preferred to losing products when the server refuses the merge.
- **Privacy:** the lists on the phone hold products and at most the opaque id of the account they wait for, no name or email. Signing out empties the lists on screen, and Android backups are off.

## D-29: The cart is a shopping list
- **Decision:** the cart is grouped by the parts of a shop, every line can be ticked off, and the list can be shared as text. The checkout button and its "coming soon" sheet are removed; one line under the total says that ordering online is not available yet.
- **Why:** there is no order backend (D-20). A list is useful in a real shop today, and it does not promise what the app cannot do. A real checkout can return next to it.
- **Ticks stay on the phone.** They describe one walk through one shop, and the Firestore rules allow only the known fields of a cart line.
- **Prices:** the list counts with today's price of the catalog and says so when a product became more expensive after it was added.

## D-30: The last catalog is kept on the phone
- **Decision:** `CachedFetch` keeps the last catalog and deals in memory (10 minutes) and as JSON on the phone. A start shows them at once and asks for new ones. A failed request is reported as a failure and the older data stays on screen with a notice, instead of being passed off as fresh.
- **Alternatives:** a database. The whole catalog is 40 products in one response, so one document is enough.

## D-31: English product names live in the app
- **Decision:** the demo catalog has Arabic names only. `english_names.dart` maps the 40 exact Arabic names to English ones; a name sent by the backend always wins, and an unknown product keeps its own name.
- **Why:** half of the interface was in the wrong language for English users. It belongs in the backend once there is one (D-20).

## D-32: No "Recommended" row on the home page
- **Decision:** the endpoint is no longer used. "Top rated" shows the best rated products of the catalog instead.
- **Why:** its four entries (snacks, beverages, sweets, pickles) name categories that the catalog does not have, so tapping them could lead nowhere.
