# Grocery App

Grocery App is a Flutter shopping experience with account flows, product
discovery, categories, trending deals, favorites, and cart management. It
combines a public demonstration product API with Firebase-backed user data.

> Portfolio project. It is not connected to a production retailer, checkout
> service, or public store listing.

## Product experience

- Onboarding, sign-up, and sign-in
- Product and category browsing
- Trending and recommended items
- Product details with image loading states
- Favorites and cart management
- Profile and bottom-navigation flows
- Responsive screens for different device sizes

## Interface

<p align="center">
  <img src="screenshot/Screenshot_1761909739.png" width="23%" alt="Grocery App onboarding">
  <img src="screenshot/Screenshot_1761909742.png" width="23%" alt="Grocery App authentication">
  <img src="screenshot/Screenshot_1761909763.png" width="23%" alt="Grocery App home">
  <img src="screenshot/Screenshot_1761909770.png" width="23%" alt="Grocery App products">
</p>

<p align="center">
  <img src="screenshot/Screenshot_1761909772.png" width="23%" alt="Grocery App categories">
  <img src="screenshot/Screenshot_1761909775.png" width="23%" alt="Grocery App product details">
  <img src="screenshot/Screenshot_1761909777.png" width="23%" alt="Grocery App favorites">
  <img src="screenshot/Screenshot_1761909874.png" width="23%" alt="Grocery App cart">
</p>

## Technical overview

- **State management:** BLoC and Cubit
- **Networking:** Dio and Retrofit against a demonstration product API
- **Backend services:** Firebase Authentication and Cloud Firestore
- **Models:** JSON serialization and `equatable`
- **UI:** cached images, shimmer loading, SVG assets, responsive layouts
- **Navigation:** `go_router`

The codebase is organized by feature, with shared services and widgets under
`lib/core`. The authentication feature has explicit domain, data, and
presentation boundaries; other features use a lighter Cubit-first structure.
The repository therefore avoids claiming uniform Clean Architecture across
every feature.

```text
lib/
├── core/
│   ├── api/
│   ├── constants/
│   ├── errors/
│   ├── navigation/
│   ├── services/
│   ├── theme/
│   └── widgets/
├── features/
│   ├── auth/
│   ├── cart/
│   ├── categories/
│   ├── favorites/
│   ├── home/
│   ├── layout/
│   ├── onboarding/
│   ├── products_home/
│   ├── profile/
│   └── trending_deals/
└── main.dart
```

## Getting started

### Requirements

- Flutter matching the SDK constraint in `pubspec.yaml`
- A Firebase project for authentication and Firestore-backed user data

```bash
git clone https://github.com/Khaled-shahien/Grocery_App.git
cd Grocery_App
flutter pub get
flutter run
```

To connect a separate Firebase project, regenerate the platform configuration:

```bash
flutterfire configure
```

Firebase client API keys should be restricted to the intended apps and APIs in
Google Cloud. Do not add server credentials or signing files to this repository.

## Quality status

```bash
dart format --output=none --set-exit-if-changed lib
flutter analyze --no-pub
```

Static analysis currently passes. The repository does not yet contain an
automated test suite, so the quality workflow intentionally validates formatting
and analysis without making an unsupported testing claim.

## Roadmap

- Add unit tests for cart, favorites, and authentication state
- Add widget coverage for loading, empty, and failure states
- Move the demonstration API base URL into environment-aware configuration
- Add Firebase emulator coverage for account flows

## Maintainer

Built and maintained by [Khaled Shahien](https://github.com/Khaled-shahien).
Professional contact details are available on the
[GitHub profile](https://github.com/Khaled-shahien).
