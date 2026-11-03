# Grocery App: Production-Readiness Audit (Phase 1)

- **Audited commit:** `bed34c6` on `chore/flutter-dependency-refresh`, plus the uncommitted lockfile/analysis_options changes that were in the working tree.
- **Date:** 2026-11-03
- **Toolchain:** Flutter 3.48.0-0.5.pre (beta), Dart 3.14.0, Java 17, Android SDK 36, Firebase CLI 15.11, Node 24.
- **Method:** read every Dart file in `lib/` (106 files, about 8.8k lines), all native config, `pubspec.*`, `analysis_options.yaml`, `firebase.json` and `.gitignore`; ran `flutter analyze` and `flutter pub outdated`; called the live demo APIs to check their payloads against the models.

## 0. Checking the prompt's assumptions

| Claim in the brief | Verified? | Notes |
|---|---|---|
| Stack: BLoC/Cubit, Dio+Retrofit, Firebase Auth+Firestore, json_serializable, equatable, cached_network_image, shimmer, SVG, go_router | Partly | `cached_network_image` is declared but **never used**; every image uses `Image.network` with no disk cache. `shared_preferences` is used but **not declared** (it only resolves transitively). |
| Firestore holds favorites, cart and profile | **Partly false** | Profile (`users/{uid}`) and favorites (`favorites/{uid}/userFavorites/{productId}`) are in Firestore. **The cart is in memory only**, and it is shared across users. |
| Feature-first structure, `auth` layered, the rest Cubit-first | True | Also present: `splash`, empty stub files (`favorites/cubit/cubit.dart`, `layout/presentation/cubit/cubit.dart`, `profile/cubit/cubit.dart`, `profile/data/models/model.dart`, `splash_cubit.dart`, `products_home/cubit/cubit.dart`, `cart/cubit/cart_states.dart`). |
| No tests | True | There is no `test/` directory. |
| CI runs `dart format` + `flutter analyze` | True on `origin/main` | *Correction:* the audit first said "no CI" because the local `main` was stale. `origin/main` (4f19d23) has `flutter-quality.yml` (format + analyze, no tests, no builds). It is superseded by `ci.yml` and merged in `a166f26`. |
| Hardcoded API base URL | True, and there are **two** | `https://67eeeff6c11d5ff4bf7b5aeb.mockapi.io/` (products) and `https://6903cbebd0f10a340b25af97.mockapi.io/` (home), both in Retrofit annotations. |
| Stray root files | True | `a.scss` (an ASCII diagram in Arabic comments), `data.json` (a copy of the products payload), `main.excalidraw` (an empty canvas), `.jules/` (three agent notes), `et --hard c32afc8` (captured `git reflog` output). None of them is referenced from code or build files. |
| No checkout/payment; demo API | True | "PLACE ORDER" is an empty `onPressed`. |
| Target market Egypt/Arabic | Consistent with the data | The API returns **Arabic product names** and EGP-scale prices, but the UI shows `$` and `₹` and has no l10n or RTL support. |

## 1.1 Project map

### Features

| Feature | Screens | State | Data | Notes |
|---|---|---|---|---|
| splash | `SplashScreen` | none (empty `splash_cubit.dart`) | `AppPrefs`, `FirebaseAuth.instance` | Fixed 3 s delay, then picks a route by hand. |
| onboarding | `OnboardingScreen` (3 pages, custom painter indicator) | `StatefulWidget` | `AppPrefs` | Sets "seen" only when the user taps **LOGIN**. |
| auth | `SignInScreen`, `SignUpScreen`, `CongratulationsScreen` | `SignInCubit`, `SignUpCubit` | `AuthRepoImpl` → `FirebaseAuthService`, `FirebaseStoreService`, `AppPrefs` | The only layered feature: domain `AuthRepo`/`UserEntity`, data `AuthRepoImpl`/`UserModel`, `dartz` `Either`. Dependencies are created inside the classes (`final AuthRepo authRepo = AuthRepoImpl();`). |
| layout | `LayoutScreen` (5 tabs, `CurvedNavigationBar`) | `setState` index | n/a | Tabs are rebuilt each time they are switched, so their state is lost. |
| home | `HomeScreen` | `HomeCubit` (global, fetches at app start) | `HomeApiService` (Retrofit), `FirebaseStoreService` | **The home screen ignores `HomeCubit`** and renders hardcoded asset images and prices (`custom_trending_grid.dart`, `custom_recommended_list.dart`). It does its own `FutureBuilder` Firestore read for the user's name. |
| trending_deals | `TrendingDealsScreen` | `HomeCubit` | `HomeApiService` | Re-fetches **both** home endpoints on every open. |
| categories | `CategoriesScreen`, `CategoryProductsScreen` | `ProductsCubit` (one global instance **and** a new instance per route) | `ApiService` (Retrofit) | Category names and icons are hardcoded; the counts come from the API. |
| products_home | `ProductsHomeScreen` (`/product`) | none | Hardcoded list | Dead: no navigation leads to it. |
| cart | `CartScreen` | `CartCubit` (global, holds a mutable model), `CartItemCubit` (screen-level, used to force rebuilds) | none (memory only) | Mixed currency, a fake "free delivery" banner, an empty "PLACE ORDER". |
| favorites | `FavoritesScreen` | none: `StreamBuilder` over `FavoritesService` | Firestore | The stream is recreated on every build. |
| profile | `ProfileScreen` | none: `FutureBuilder` | Firestore plus `getUser()` from SharedPreferences | The "Verified" badge is always shown. Settings rows do nothing. Logout is not awaited. |

### Navigation map (`lib/core/navigation/app_router.dart`)

| Route | Screen | Guard |
|---|---|---|
| `/` | SplashScreen | none |
| `/onboarding` | OnboardingScreen | none |
| `/login` | SignInScreen | none |
| `/signup` | SignUpScreen | none |
| `/congratulations` | CongratulationsScreen (`extra: String`) | none |
| `/categories` | CategoriesScreen (+ new `ProductsCubit`) | none |
| `/category-products/:categoryName` | CategoryProductsScreen (+ new `ProductsCubit`) | none |
| `/cart` | CartScreen | none |
| `/product` | ProductsHomeScreen (dead mock) | none |
| `/layout` | LayoutScreen (tabs) | none |
| `/trending-deals` | TrendingDealsScreen | none |

There are **no redirects or guards** and deep links aren't configured. Each screen navigates with ad-hoc `push`/`go`. `AppRoutes.home` and `AppRoutes.productDetails` are declared but have no route. Opening `/layout` while signed out crashes on `currentUser!` (`home_screen_body.dart:29`).

### Data flow today

```mermaid
flowchart LR
  subgraph UI
    Splash --> Prefs[(SharedPreferences)]
    SignIn --> SignInCubit --> AuthRepoImpl
    SignUp --> SignUpCubit --> AuthRepoImpl
    AuthRepoImpl --> FirebaseAuthService --> FA[(Firebase Auth)]
    AuthRepoImpl --> FirebaseStoreService --> FS[(Firestore users/)]
    AuthRepoImpl --> Prefs
    Home -->|FutureBuilder| FirebaseStoreService
    Home -.->|ignores| HomeCubit
    HomeCubit --> HomeApiService --> MockA[(mockapi #2)]
    Trending --> HomeCubit
    Categories --> ProductsCubit --> ApiService --> MockB[(mockapi #1)]
    ProductCard --> CartCubit --> Mem[(in-memory CartModel)]
    ProductCard --> FavButton -->|per-card get()| FavoritesService --> FS2[(Firestore favorites/)]
    Favorites -->|StreamBuilder| FavoritesService
    Profile --> FirebaseStoreService
    Profile --> Prefs
  end
```

The widgets call services directly (`FavoritesService`, `FirebaseStoreService`, `FirebaseAuth.instance`). Only `auth` goes through a repository.

### Dependency inventory

| Package | Constraint | Resolved | Latest | Used? | Verdict |
|---|---|---|---|---|---|
| go_router | ^16.3.0 | 16.3.0 | 18.1.2 | yes | upgrade |
| flutter_bloc | ^9.1.1 | 9.1.x | current | yes | keep |
| dio | ^5.9.0 | current | current | yes | keep |
| retrofit | ^4.0.3 | current | current | yes | keep |
| dartz | ^0.10.1 | 0.10.1 | 0.10.1 (last release 2022) | auth only | **replace** with a Dart 3 sealed `Result` |
| equatable | ^2.0.7 | 2.1.0 | 3.0.0 | yes | upgrade |
| json_annotation | ^4.9.0 | current | current | yes | keep |
| json_serializable | ^6.11.1 (in **dependencies**) | current | current | codegen | move to dev_dependencies |
| cached_network_image | ^3.4.1 | 3.4.1 | 4.0.6 | **no** | upgrade and actually use it |
| dots_indicator | ^4.0.1 | 4.0.1 | 5.0.0 | **no** | remove |
| curved_navigation_bar | ^1.0.6 | 1.0.6 | 1.0.6 | layout | replace with M3 `NavigationBar` (labels, semantics, RTL) |
| google_nav_bar | ^5.0.7 | 5.0.7 | 5.0.7 | **no** | remove |
| shimmer | ^3.0.0 | 3.0.0 | 4.0.0 | yes | upgrade |
| flutter_svg | ^2.2.1 | current | current | yes | keep |
| firebase_core | ^4.2.0 | 4.15.2 | 5.1.0 | yes | upgrade |
| firebase_auth | ^6.1.1 | 6.7.1 | 7.0.1 | yes | upgrade |
| cloud_firestore | ^6.0.3 | 6.10.2 | 7.1.0 | yes | upgrade |
| device_preview | ^1.3.1 | 1.3.1 | 3.0.0 | **no** | remove |
| cupertino_icons | ^1.0.8 | 1.0.9 | 2.0.0 | **no** (no `CupertinoIcons` reference) | remove |
| shared_preferences | **undeclared** | transitive | n/a | yes | declare explicitly |
| flutter_lints (dev) | ^5.0.0 | 5.0.0 | 6.0.0 | yes | upgrade and tighten |
| build_runner, retrofit_generator (dev) | | current | current | yes | keep |

## 1.2 Bugs and correctness

Line numbers refer to the audited commit.

1. **Release builds have no network access.** `android/app/src/main/AndroidManifest.xml` doesn't declare `android.permission.INTERNET`; only the `debug` and `profile` manifests do. Every Firebase call and API request fails in a release APK/AAB. (C-01)
2. **Profile tab can crash.** `getUser()` (`core/helper_function/get_user_data.dart:9-10`) runs `jsonDecode('')` when the cached user is missing. That happens on iOS after a reinstall (the Firebase session survives in the Keychain), after "clear storage", or when the user signed up but never signed in. The `FormatException` is thrown in `initState` (`profile_screen_body.dart:33`) and becomes a red error screen. (C-02)
3. **Sign-in can report failure while the user is in fact signed in.** `AuthRepoImpl.signInWithEmailPassword` (`auth_repo_impl.dart:36-44`) treats a missing `users/{uid}` document as a failure, but Firebase Auth has already created a session. The user sees "Something went wrong" and on the next launch the splash sends them into the app. (H-01)
4. **Session state after sign-up is inconsistent.** `createUserWithEmailAndPassword` signs the user in, but the flow then goes Congratulations → **Login screen**. The profile isn't cached, so the profile tab crashes (item 2) if they reach it without signing in again. (H-02)
5. **No auth-driven routing.** Sign-in uses `context.push(AppRoutes.layout)` (`sign_in_screen.dart:45`), so Back returns to the login screen while signed in. The login/sign-up links stack screens with `push`. Nothing reacts to `authStateChanges` (an expired or revoked session, a disabled user). Deep-linking `/layout` while signed out crashes on `currentUser!` (`home_screen_body.dart:29`). (H-03)
6. **The cart is global, in memory, and not tied to a user.** `CartCubit` is created once in `main.dart:36`. Sign-out doesn't clear it, so **the next account on the device sees the previous user's cart**. The cart is lost on restart. (H-04)
7. **Cart model is mutable and quantity is unbounded.** `CartItemModel.quantity` is mutated in widgets (`cart_item.dart:103,124`), and a separate `CartItemCubit` exists only to force rebuilds. The total is rebuilt through a different cubit than the list. There's no upper bound and the tap targets are tiny. `getCartItem` returns a *new* detached item when nothing matches (`cart_model.dart:24`), which hides errors. (M-01)
8. **Money handling.** Totals are summed as `double`/`num` (`cart_model.dart:27-33`). The UI shows `$` in product cards, cart items and favorites, but `₹` in the cart total, home tiles and the mock details screen, while the data is Egyptian-pound scale. (H-05)
9. **Favorites are inconsistent and expensive.** Each `CustomFavoriteButton` does its own `get()` (`custom_favorite_button.dart:31`), so a 40-product grid costs 40 document reads, and the state isn't reactive across screens. Removing an item on the Favorites tab doesn't update hearts elsewhere until those widgets are recreated. `_toggleFavorite` reads a possibly stale future, so a double tap can race. (H-06)
10. **Favorites screen.** `stream: _favoritesService.getFavoriteProducts()` is created inside `build` (`favorites_screen_body.dart:25`), which means a new Firestore listener on every rebuild. `_removeFromFavorites` doesn't await, so its `try/catch` never catches anything. The "Log In" button does nothing. `getFavoriteProducts()` throws synchronously when signed out. (M-02)
11. **Raw errors are shown to users.** `ProductsFailure(e.toString())` and `HomeError(message: e.toString())` display `DioException [connection error]: ...` text. Auth messages append `Error: ${e.message}`. The router error page shows `state.error?.message`. (M-03)
12. **ProductsCubit.** `getProductsByCategory` calls `getAllProducts`, which emits `CategoriesSuccess` in the middle of the flow. When the API returns `[]`, nothing is emitted and the UI spins forever (`products_cubit.dart:24`). A global instance is created in `main.dart:37` but every route makes a new one (`app_router.dart:51,60`), so the cache never helps and each category screen downloads the whole catalog again. (M-04)
13. **Onboarding comes back.** "CREATE AN ACCOUNT" doesn't set `kOnBoardingViewSeen` (`onboarding_screen_body.dart:120-123`). `AppPrefs.setBool` is `void async`, so the write is fire-and-forget. (M-05)
14. **Logout.** `FirebaseAuth.instance.signOut()` and `deleteUserData()` aren't awaited, errors are ignored, and cart/favorites state isn't reset (`profile_screen_body.dart:503-509`). (M-06)
15. **Non-functional controls.** Forgot Password (`sign_in_view_body.dart:138`), favorites "Log In", profile Notifications / Privacy Policy / About, cart "HELP" and "PLACE ORDER". (M-07)
16. **Misleading UI.** The "Verified" badge is unconditional. The cart shows "Add items worth ₹130 more for FREE delivery" as a static string that isn't backed by any rule. (M-08)
17. **Password handling.** Passwords are `.trim()`-ed before submission (`sign_in_view_body.dart:159`, `signup_view_body.dart:179`), which silently changes what the user typed. The minimum is 7 characters with the message "must be 7 digit". There's no visibility toggle. (M-09)
18. **Auth error mapping is incomplete.** `too-many-requests`, `operation-not-allowed`, `user-token-expired`, `requires-recent-login`, `invalid-credential` on sign-up, and `channel-error` aren't mapped. (M-10)
19. **Dead and broken code.** `product_details_screen_body.dart` has `Expanded` inside a `SizedBox` (throws an "Incorrect use of ParentDataWidget") and loads the non-existent asset `images/tomatos.jpg`. `product_details_screen.dart` and `home/presentation/.../home_screen.dart` both define a `HomeScreen` class. `trending_dtails.dart` is unused. `usage_examples.dart` is 1,314 lines of comments. `CartIteDecrease` is a typo and unused. (L-01)
20. **`CustomLoadingDialog.hide`** pops whatever is on top (`Navigator.canPop`) even when no dialog is showing. *Suspected:* if a listener ever emits a non-loading state without a preceding Loading, it pops the screen. Confirm with a widget test that emits Failure without Loading. (L-02)
21. **Global cart snackbar.** It's raised from `MaterialApp.builder` (`main.dart:44-63`), whose context is above the Navigator's `Overlay`. *Suspected:* `Overlay.maybeOf` returns null, `Navigator.of` throws, and the code falls back to a plain `SnackBar`. Confirm by running and adding to cart. (L-03)
22. **Resource lifetime in the app widget.** `GroceryApp.build` creates `Dio()`/`ApiService` on every rebuild. The products client uses a bare `Dio()` with no timeouts, while the home client uses `DioFactory`. (L-04)
23. **Responsiveness.** All sizing is `screenWidth * k` (for example `cart_item.dart:17-23`), which gives huge fonts on tablets and ignores the text scale. Fixed-height containers (cart bottom bar 100-140 px, nav bar) overflow at 200% text. Landscape is enabled with no layout handling. (M-11)

## 1.3 Security (OWASP MASVS v2 categories in brackets)

| # | Finding | MASVS | Severity |
|---|---|---|---|
| S1 | **No Firestore security rules in the repo** and no `firestore` section in `firebase.json`. The deployed rules can't be verified from code. FlutterFire quick-start projects often stay in test mode (`allow read, write: if request.time < ...`). Treat this as an open, all-users-readable database until a human confirms otherwise. | MASVS-AUTH, MASVS-STORAGE | **Critical** |
| S2 | **App Check not enabled.** Any client holding the public API key can call Auth and Firestore. | MASVS-RESILIENCE | High |
| S3 | `LogInterceptor(requestBody, responseBody, requestHeader, responseHeader: true)` runs in **all build modes**, including release (`dio_factory.dart:16-23`). Today only the demo API goes through it, but any future token or PII would end up in logcat. | MASVS-STORAGE (logs) | High |
| S4 | PII (`uId`, first and last name, email) is cached as JSON in **plain SharedPreferences** (`auth_repo_impl.dart:48-51`). `android:allowBackup` is at its default (true), so it is included in cloud/adb backups. | MASVS-STORAGE | Medium |
| S5 | Firebase client config is committed (`lib/firebase_options.dart`, `android/app/google-services.json`, `firebase.json`). **These aren't secrets.** The risk comes from unrestricted keys: they must be restricted in Google Cloud (Android package + SHA-1, iOS bundle ID, and API allow-list) and backed by App Check and rules. No service account, keystore or `.env` was found. **Nothing needs URGENT rotation.** | MASVS-STORAGE | Medium (human action) |
| S6 | Release builds are **signed with the debug key** (`android/app/build.gradle.kts`, release block), and `applicationId` is `com.example.grocery_app`. Play rejects both. | MASVS-RESILIENCE | High (release blocker) |
| S7 | Error messages leak internals (raw exception text). | MASVS-CODE | Medium |
| S8 | Weak password policy (7 characters, no complexity) and no account-deletion flow (a store requirement). | MASVS-AUTH | Medium / High (store) |
| S9 | Network: all endpoints are HTTPS. No `usesCleartextTraffic` and no ATS exceptions (good). Android targetSdk ≥ 28 blocks cleartext by default. The products client has **no timeouts**. | MASVS-NETWORK | Low |
| S10 | Release hardening: R8 is on by default through the Flutter Gradle plugin, but `--obfuscate --split-debug-info` isn't documented or scripted, and there are no global error handlers (crash data is lost). | MASVS-RESILIENCE / CODE | Medium |
| S11 | Dependencies: `dartz` is unmaintained. Several majors are behind (Firebase, go_router). No known CVEs in the resolved set (checked `pub outdated`; pub.dev shows no security advisories for these versions). | MASVS-CODE | Low |
| S12 | Input validation: email uses a reasonable regex. Names have no length limit or trimming rules. Quantities are unbounded. There is no server-side validation at all (no rules). | MASVS-CODE | Medium |

## 1.4 Performance

- **Startup.** `main()` awaits `Firebase.initializeApp` and `SharedPreferences` (both needed), then the splash **sleeps 3 s**. `HomeCubit..fetchHomeData()` fires before the user is even signed in.
- **Images.** Everything uses `Image.network`, so there is no disk cache and images are decoded at full size. `cached_network_image` is declared but unused. `ImageWithShimmer` calls `setState` from a post-frame callback inside `loadingBuilder`, which runs for every progress event and every rebuild. Local PNGs are up to **745 KB** (`Brocoli.png`) and shown as small tiles; assets total 4.3 MB.
- **Rebuilds.** `CartScreenBody` `watch`es the whole `CartCubit`. Product-card sizes are computed per build from `MediaQuery.of(context).size`, which rebuilds on every keyboard or inset change (`sizeOf` would be cheaper). `const` is missing almost everywhere.
- **Network.** The catalog is downloaded again for every category screen (item 12). Trending deals fetch both endpoints on each open. There's no cancellation and no retry.
- **Firestore.** N reads per grid for favorite state. The favorites listener is re-subscribed on rebuild. Queries are unbounded (low risk at current sizes).
- **Lists.** Builders are lazy (good). The home trending grid uses `shrinkWrap` inside a `CustomScrollView` (fine for 4 items). There's no pagination, but the API doesn't support it: `/products` returns a single document containing all 40 products.
- **JSON.** The payloads are about 7 KB, so parsing on the main isolate is fine. **No isolate needed**; documented in DECISIONS.

## 1.5 UI/UX

- **No theme.** `MaterialApp.router` has no `theme`, and colors and fonts are hardcoded per widget. No dark mode.
- **Incomplete states.** Loading is a spinner almost everywhere (shimmer exists only per image). Empty states exist only for favorites and category products. Error states exist on some screens, with raw text. Offline is never detected. The cart has no empty state.
- **Feedback.** Custom overlay snackbars, a heavy loading dialog with particles, no haptics, no optimistic UI, no undo on removing a cart item (swipe-to-delete is immediate).
- **Forms.** No `keyboardType`, `textInputAction`, autofill hints or password visibility toggle. Validation messages are lowercase and ungrammatical.
- **Localization.** All strings are hardcoded English while product data is Arabic. RTL breaks: `EdgeInsets.only(left: ...)`, `Alignment.centerRight`, `Positioned(right: ...)`, and `arrow_forward_ios` icons that don't mirror.
- **Accessibility.** `GestureDetector` targets are 24-35 dp with no semantics (cart ±, add-to-cart, category tiles). The curved nav bar has no labels. Contrast fails: yellow `#FFDB20` text on white is about **1.4:1**, and orange `#E67F1E` text on white is about **2.9:1** (AA needs 4.5:1). Fonts don't scale safely.
- **Onboarding** has no skip button and comes back when the user picks "create account".
- **No pull-to-refresh, search, sorting or filtering.**

## 1.6 Architecture and code quality

- **Two architectures.** `auth` is layered (with `dartz`). Everything else is widgets talking to services or cubits holding mutable models.
- **Recommended target (adopted):** a *pragmatic layered* structure for every feature:
  `data/` (DTOs, remote/Firestore data sources, repository implementations) → `domain/` (immutable entities and abstract repositories) → `presentation/` (Cubits with immutable Equatable states, screens, widgets).
  Use-case classes are **left out**: in this app they would be one-line pass-throughs. Repositories are the seam for tests. The reasoning is in DECISIONS (D-03).
- **Error model.** `Failure`/`ServerFailure`/`CustomExceptions` are used only by auth. Target: a sealed `Failure` hierarchy (network, server, auth(code), permission, notFound, unknown) and a sealed `Result<T>` in `core/error`, with mapping from `DioException`, `FirebaseAuthException` and `FirebaseException` in one place (D-04).
- **DI.** Everything is instantiated inline (`FirebaseAuth.instance` in widgets, `AuthRepoImpl()` in cubits). Target: `get_it` as the composition root (registrations only, no service-locator calls inside widgets or cubits), with constructor injection everywhere and `BlocProvider` for cubits (D-05).
- **Lints.** `flutter_lints` with five important diagnostics **suppressed** (`use_build_context_synchronously`, `deprecated_member_use`, `depend_on_referenced_packages`, `unused_element`, `file_names`). That's why `analyze` reports zero issues today. Target: flutter_lints 6 plus `strict-casts`, `strict-inference`, `strict-raw-types` and about 30 extra rules (D-06).
- **Naming.** Typos and spaces in paths: `custome_build_text_feld.dart`, `custome_eleveted_button.dart`, `cusom_category_list.dart`, `trending_dtails.dart`, directories `sign in/` and `cart item/`, file `list_ cart_items.dart`, imports with `%20`.
- **Duplication.** `lib/constants/assets.dart` and `lib/core/constants/assets.dart` both exist. Two `ProductModel` definitions (one commented out). Two `TrendingDetailsBody` widgets.

## 1.7 Repository and DevOps hygiene

- All five stray items were confirmed unreferenced by searching the code, build files and docs. Remove them.
- `.gitignore` is missing: `.env*`, `*.keystore`/`*.jks` at the root, `key.properties` at the root, `coverage/`, `firebase-debug.log`, `*-debug.log`, `node_modules/`, `/config/*.local.json`, `.flutter-plugins`.
- Platform folders `linux/`, `macos/`, `windows/` and `web/` aren't targets (the market is Android and iOS). Remove them to cut plugin maintenance and stale Firebase registrations; they can be recreated with `flutter create --platforms=...` (D-07).
- CI on `origin/main` only checks format and analyze: no tests, no builds, no rules tests (see the correction in section 0).

## 1.8 Prioritized issue table

| ID | Area | Severity | File(s) & line(s) | Problem | Impact | Proposed fix | Effort |
|---|---|---|---|---|---|---|---|
| C-01 | Android | **Critical** | `android/app/src/main/AndroidManifest.xml` | No INTERNET permission in the main manifest | Release builds have no network | Add the permission | S |
| C-02 | Profile | **Critical** | `core/helper_function/get_user_data.dart:9`, `profile_screen_body.dart:33` | `jsonDecode('')` when there's no cached user | Profile tab crash | Load the profile from the session/Firestore stream; delete the prefs cache | S |
| S1 | Firestore | **Critical** | (no rules file) | No rules in source control | Possible open database | Owner-only rules with schema validation and emulator tests; deploying is a human action | M |
| H-01 | Auth | High | `auth_repo_impl.dart:36-44` | Missing profile doc fails sign-in after the session exists | Wrong error; inconsistent session | Sign-in succeeds on auth; the profile is loaded separately with a fallback | S |
| H-02 | Auth | High | `sign_up_screen.dart:51`, `congratulations.dart:26` | Signed-in user sent to login | Confusing; leads to C-02 | Welcome screen → home; router driven by session | S |
| H-03 | Navigation | High | `app_router.dart`, `sign_in_screen.dart:45`, `home_screen_body.dart:29` | No guards; `push` to the shell; `currentUser!` | Back returns to login; crash on deep link | go_router `redirect` + `refreshListenable` on auth state; `StatefulShellRoute` | M |
| H-04 | Cart | High | `main.dart:36`, `cart_cubit.dart` | Cart global, not per user, not persisted | Privacy leak between accounts; data loss | Firestore `carts/{uid}/items`, a cubit keyed to the session, reset on sign-out | M |
| H-05 | Money | High | `cart_model.dart:27`, `product_card.dart:136`, `cart_screen_body.dart:81` | `double` math; `$`/`₹` mix | Wrong totals/currency for an EGP market | `Money` (int piasters), `intl` EGP formatting | S |
| H-06 | Favorites | High | `custom_favorite_button.dart:31`, `favorites_service.dart` | Per-card reads, not reactive, racy toggle | Cost, stale hearts | One `FavoritesCubit` streaming the ID set; optimistic toggle with rollback | M |
| S2 | Security | High | `main.dart` | No App Check | Backend abuse | `firebase_app_check` (Play Integrity / App Attest; debug in dev) | S |
| S3 | Security | High | `dio_factory.dart:16` | Full HTTP logging in release | Data in device logs | Debug-only logging, headers excluded | S |
| S6 | Release | High | `android/app/build.gradle.kts` | Debug signing, `com.example` ID | Play rejects the upload | `key.properties` signing config; flavors; final ID is a human decision | S |
| R-01 | Release | High | n/a | No in-app account deletion | Store rejection | Delete-account flow (re-auth, data purge) | M |
| T-01 | Quality | High | n/a | No tests; CI is format + analyze only | Regressions ship | Unit/widget/golden/integration tests + GitHub Actions | L |
| L10N | UX | High | all screens | No l10n/RTL for an Arabic-first market | Unusable for the main audience | gen-l10n ARB en/ar, directional layout | L |
| M-01 | Cart | Medium | `cart_item.dart:103,124`, `cart_model.dart:24` | Mutable model, unbounded quantity | Glitches | Immutable entities, 1-99 bound | S |
| M-02 | Favorites | Medium | `favorites_screen_body.dart:25,337` | Stream in build; unawaited catch | Listener churn; silent failures | Cubit-driven screen | S |
| M-03 | Errors | Medium | `products_cubit.dart:29`, `home_cubit.dart:36`, `firebase_auth_service.dart` | Raw exception text in the UI | Info leak, bad UX | Typed failures → localized messages | S |
| M-04 | Catalog | Medium | `products_cubit.dart`, `app_router.dart:51,60` | Mid-flow emits; stuck on empty; cache defeated | Spinner forever; repeated downloads | Repository-level cache; one catalog cubit | S |
| M-05 | Onboarding | Medium | `onboarding_screen_body.dart:120` | "Seen" not set on sign-up path | Onboarding repeats | Set on completion/skip; await the write | S |
| M-06 | Auth | Medium | `profile_screen_body.dart:503` | Logout not awaited; state not cleared | Stale data | `SessionCubit.signOut`, state reset | S |
| M-07 | UX | Medium | several | Dead buttons | Broken expectations | Implement (reset password, privacy, about) or remove | M |
| M-08 | UX | Medium | `profile_screen_body.dart:204`, `cart_screen_body.dart:68` | Fake "Verified" badge and delivery banner | Misleading | Real `emailVerified`; remove the banner | S |
| M-09 | Auth | Medium | `sign_in_view_body.dart:159` | Password trimmed; weak policy | Login failures; weak accounts | No trim; ≥ 8 characters with a letter and a digit on sign-up | S |
| M-10 | Auth | Medium | `firebase_auth_service.dart` | Incomplete error-code mapping | Generic errors | Full code map, localized | S |
| M-11 | UI | Medium | all widgets | Width-proportional sizing; fixed heights | Tablet/landscape/large-text breakage | Theme tokens, `LayoutBuilder` breakpoints, flexible layouts | L |
| S4 | Security | Medium | `auth_repo_impl.dart:48` | PII in SharedPreferences; allowBackup | Data at rest exposed | Stop caching PII; `allowBackup=false` + backup rules | S |
| S5 | Security | Medium | `firebase_options.dart` | Unrestricted client keys (assumed) | Quota abuse | Human: restrict keys in GCP; App Check | S (human) |
| S8 | Security | Medium | auth forms | Weak password policy | Account takeover risk | Policy + Firebase password policy (console) | S |
| S10 | Security | Medium | `main.dart` | No global error handlers or crash reporting | Blind to crashes | Crashlytics + `FlutterError`/`PlatformDispatcher` handlers | S |
| P-01 | Perf | Medium | `image_with_shimmer.dart` | No image caching; `setState` per frame | Jank, data use | `CachedNetworkImage` + `memCacheWidth` | S |
| P-02 | Perf | Medium | `splash_screen_body.dart:23` | 3 s artificial splash | Slow start | Native splash + redirect on auth resolution | S |
| P-03 | Perf | Medium | `assets/images` | 4.3 MB of PNGs, mostly unused after the rewrite | App size | Delete unused assets | S |
| A11Y | UX | Medium | many | Small targets, no semantics, contrast below AA | Inaccessible | 48 dp targets, semantic labels, AA palette | M |
| THEME | UX | Medium | `main.dart` | No ThemeData/dark mode | Inconsistent UI | M3 theme + tokens + dark mode | M |
| ARCH | Arch | Medium | all features | Inconsistent layering, no DI | Untestable | Layered features + get_it composition root | L |
| LINT | Quality | Medium | `analysis_options.yaml` | Key lints suppressed | Hidden bugs | Strict rule set, zero issues | M |
| L-01 | Code | Low | see 1.2 #19 | Dead/broken files | Noise | Delete after a reference search | S |
| L-02 | UI | Low (suspected) | `custom_loading_dialog.dart:33` | `hide` pops any route | Could pop a screen | Inline button loading state instead of a dialog | S |
| L-03 | UI | Low (suspected) | `main.dart:44` | Snackbar context above the Navigator | Inconsistent toast | `ScaffoldMessenger` key | S |
| L-04 | Code | Low | `main.dart:30-32` | Clients built in `build()` | Leaks/duplication | DI | S |
| HYG | Repo | Low | root | Stray files, gitignore gaps, unused platforms | Clutter, risk | Clean up | S |
| DEP | Deps | Low | `pubspec.yaml` | Unused/outdated/undeclared deps | Size, risk | Prune, declare, upgrade | S |

## 1.9 Phased implementation plan

1. **Phase 2 (Critical/High + security).** Repo cleanup and dependency refresh. Environment config (`--dart-define-from-file`, dev/staging/prod) with Android product flavors. Core infrastructure: `Result`/`Failure`, a hardened Dio client, `get_it`. Firestore rules + emulator tests. App Check. Release hardening (INTERNET permission, signing via `key.properties`, `allowBackup=false`, obfuscation scripts). Fix C-01, C-02, H-01…H-06.
2. **Phase 3 (architecture).** Rebuild each feature on the layered template (auth → catalog → home → cart → favorites → profile → onboarding/shell). Router with session-driven redirects and `StatefulShellRoute`. Strict lints.
3. **Phase 5 (UI/UX)**, done alongside Phase 3 because every screen is being rewritten anyway: theme tokens + dark mode, shared state widgets, l10n en/ar + RTL, accessibility, optimistic cart/favorites with undo, search/sort, connectivity banner.
4. **Phase 4 (performance).** Baseline vs. after: APK size (`--analyze-size`), profile-mode startup and frame timings on the emulator, image caching, asset pruning.
5. **Phase 6 (tests + CI).** bloc_test/mocktail unit tests, repository tests with fakes, widget/golden tests, integration test against the emulator suite, GitHub Actions.
6. **Phase 7 (production).** Crashlytics/Analytics with consent, Remote Config force-update/maintenance, launcher icons/splash, privacy manifest, account deletion, store docs, backend gap analysis, README, readiness checklist.

> Phases 3 and 5 are combined on purpose. Each screen gets touched once (architecture, theming, l10n and states together) instead of being refactored twice. This is recorded as D-02.
