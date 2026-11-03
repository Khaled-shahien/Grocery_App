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
- **Decision:** keep the button and show a sheet explaining that online checkout isn't available yet. No order is created.
- **Why:** an empty `onPressed` reads as broken. Real payments are out of scope (D-20).

## D-14: Navigation uses go_router redirect driven by a `SessionCubit`, with `StatefulShellRoute` tabs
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

## D-18: Golden tests use a tolerant comparator
- **Decision:** goldens are generated on the developer OS, and the comparator accepts ≤ 1.5% pixel difference so CI (Linux) and Windows/macOS don't flake on anti-aliasing.
- **Alternatives:** run goldens only on one OS; Docker-generated goldens.
- **Why:** it keeps goldens enforced everywhere with low maintenance. If CI ever flakes, regenerate them on CI with `--update-goldens` via the manual workflow input.

## D-19: CI pins the Flutter version that was verified locally (3.48.0-0.5.pre, beta)
- **Why:** reproducibility. The lockfile was resolved and every check passed on this exact SDK. **Recommendation:** move to the next stable release when it comes out (HUMAN_ACTIONS), changing the version in one place in the workflow.

## D-20: Backend for real launch (catalog, inventory, orders, payments)
*(Phase 7; the full analysis is appended below when that phase is reached.)*
