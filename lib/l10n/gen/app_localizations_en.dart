// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Grocery App';

  @override
  String get retry => 'Retry';

  @override
  String get cancel => 'Cancel';

  @override
  String get ok => 'OK';

  @override
  String get undo => 'Undo';

  @override
  String get close => 'Close';

  @override
  String get save => 'Save';

  @override
  String get seeAll => 'See all';

  @override
  String get back => 'Back';

  @override
  String get loading => 'Loading…';

  @override
  String get offlineBanner => 'You\'re offline.';

  @override
  String get offlineBannerSaved =>
      'You\'re offline. Prices may have changed since the last update.';

  @override
  String get refreshFailed =>
      'We couldn\'t refresh the products. You\'re seeing the ones from before.';

  @override
  String get errorNetwork =>
      'No internet connection. Check your connection and try again.';

  @override
  String get errorTimeout => 'The request took too long. Please try again.';

  @override
  String get errorServer =>
      'Something went wrong on our side. Please try again later.';

  @override
  String get errorPermission =>
      'You don\'t have permission to do that. Please sign in again.';

  @override
  String get errorNotFound => 'We couldn\'t find what you\'re looking for.';

  @override
  String get errorUnknown => 'Something went wrong. Please try again.';

  @override
  String get authErrorInvalidCredentials => 'Incorrect email or password.';

  @override
  String get authErrorEmailInUse => 'An account already exists for this email.';

  @override
  String get authErrorInvalidEmail => 'This email address isn\'t valid.';

  @override
  String get authErrorWeakPassword => 'This password is too weak.';

  @override
  String get authErrorUserDisabled =>
      'This account has been disabled. Please contact support.';

  @override
  String get authErrorTooManyRequests =>
      'Too many attempts. Wait a few minutes and try again.';

  @override
  String get authErrorOperationNotAllowed =>
      'Email sign-in is currently unavailable.';

  @override
  String get authErrorRequiresRecentLogin =>
      'For your security, confirm your password and try again.';

  @override
  String get authErrorSessionExpired =>
      'Your session has expired. Please sign in again.';

  @override
  String get validationEmailRequired => 'Enter your email.';

  @override
  String get validationEmailInvalid => 'Enter a valid email address.';

  @override
  String get validationPasswordRequired => 'Enter your password.';

  @override
  String get validationPasswordTooShort => 'Use at least 8 characters.';

  @override
  String get validationPasswordWeak =>
      'Use at least one letter and one number.';

  @override
  String get validationFirstNameRequired => 'Enter your first name.';

  @override
  String get validationLastNameRequired => 'Enter your last name.';

  @override
  String get validationNameTooLong => 'Use 50 characters or fewer.';

  @override
  String get signInTitle => 'Welcome back';

  @override
  String get signInSubtitle => 'Your cart and favorites, on every phone.';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get signInButton => 'Sign in';

  @override
  String get noAccountPrompt => 'Don\'t have an account?';

  @override
  String get createAccountLink => 'Create account';

  @override
  String get signUpTitle => 'Create your account';

  @override
  String get signUpSubtitle => 'Your cart and favorites, on every phone.';

  @override
  String get firstNameLabel => 'First name';

  @override
  String get lastNameLabel => 'Last name';

  @override
  String get passwordHelper =>
      'At least 8 characters, with a letter and a number.';

  @override
  String get signUpButton => 'Create account';

  @override
  String get haveAccountPrompt => 'Already have an account?';

  @override
  String get signInLink => 'Sign in';

  @override
  String get continueAsGuest => 'Continue without an account';

  @override
  String get forgotPasswordTitle => 'Reset password';

  @override
  String get forgotPasswordBody =>
      'Enter the email you signed up with and we\'ll send you a link to reset your password.';

  @override
  String get sendResetLink => 'Send reset link';

  @override
  String resetLinkSent(String email) {
    return 'If an account exists for $email, a reset link is on its way. Check your inbox.';
  }

  @override
  String get backToSignIn => 'Back to sign in';

  @override
  String welcomeTitle(String name) {
    return 'Welcome, $name!';
  }

  @override
  String welcomeBody(String email) {
    return 'Your account is ready. We sent a verification link to $email.';
  }

  @override
  String get startShopping => 'Start shopping';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingHaveAccount => 'I have an account';

  @override
  String get onboarding1Title => 'Everything for your kitchen';

  @override
  String get onboarding1Body =>
      'Fruit, vegetables, dairy, bread and more, with the price of each.';

  @override
  String get onboarding2Title => 'A list that follows the shop';

  @override
  String get onboarding2Body =>
      'Add what you need, then tick it off while you shop. No account needed.';

  @override
  String onboardingPageLabel(int current, int total) {
    return 'Page $current of $total';
  }

  @override
  String get navHome => 'Home';

  @override
  String get navCategories => 'Categories';

  @override
  String get navFavorites => 'Favorites';

  @override
  String get navCart => 'Cart';

  @override
  String get navProfile => 'Profile';

  @override
  String get greetingMorning => 'Good morning';

  @override
  String get greetingAfternoon => 'Good afternoon';

  @override
  String get greetingEvening => 'Good evening';

  @override
  String greetingWithName(String greeting, String name) {
    return '$greeting, $name';
  }

  @override
  String get searchHint => 'Search products';

  @override
  String get categoriesTitle => 'Categories';

  @override
  String get trendingDealsTitle => 'Trending deals';

  @override
  String get topRatedTitle => 'Top rated';

  @override
  String get yourListTitle => 'Your shopping list';

  @override
  String yourListSummary(String items, String total) {
    return '$items · $total';
  }

  @override
  String get dealsLoadError => 'We couldn\'t load the deals.';

  @override
  String productCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
      zero: 'No items',
    );
    return '$_temp0';
  }

  @override
  String get categoryFruits => 'Fruits';

  @override
  String get categoryVegetables => 'Vegetables';

  @override
  String get categoryMushroom => 'Mushrooms';

  @override
  String get categoryDairy => 'Dairy';

  @override
  String get categoryOats => 'Oats';

  @override
  String get categoryBread => 'Bread';

  @override
  String get categoryRice => 'Rice';

  @override
  String get categoryEgg => 'Eggs';

  @override
  String get categoryOther => 'Other';

  @override
  String get categoryEmpty => 'No products in this category yet.';

  @override
  String get searchTitle => 'Search';

  @override
  String get searchPrompt => 'Search across all products.';

  @override
  String searchNoResults(String query) {
    return 'No products match \"$query\".';
  }

  @override
  String get searchShowAll => 'Show all products';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get sortLabel => 'Sort';

  @override
  String get sortRelevance => 'Recommended';

  @override
  String get sortPriceLowHigh => 'Price: low to high';

  @override
  String get sortPriceHighLow => 'Price: high to low';

  @override
  String get sortRating => 'Top rated';

  @override
  String get sortDiscount => 'Biggest discount';

  @override
  String get filterAll => 'All';

  @override
  String get addToCart => 'Add to cart';

  @override
  String get add => 'Add';

  @override
  String addToCartSemantic(String name) {
    return 'Add $name to cart';
  }

  @override
  String addToFavorites(String name) {
    return 'Add $name to favorites';
  }

  @override
  String removeFromFavorites(String name) {
    return 'Remove $name from favorites';
  }

  @override
  String ratingLabel(String rating) {
    return 'Rated $rating out of 5';
  }

  @override
  String discountBadge(int percent) {
    return '-$percent%';
  }

  @override
  String priceWas(String price) {
    return 'Was $price';
  }

  @override
  String perUnit(String unit) {
    return 'per $unit';
  }

  @override
  String get unitKg => 'kg';

  @override
  String get cartTitle => 'My cart';

  @override
  String get cartEmptyTitle => 'Your cart is empty';

  @override
  String get cartEmptyBody =>
      'Add what you need and it turns into your shopping list.';

  @override
  String get browseProducts => 'Browse products';

  @override
  String get total => 'Total';

  @override
  String cartPicked(int picked, int total) {
    return '$picked of $total picked';
  }

  @override
  String get cartAllPicked => 'Everything is in your basket';

  @override
  String get cartInBasket => 'In your basket';

  @override
  String tickItem(String name) {
    return '$name, not picked yet';
  }

  @override
  String untickItem(String name) {
    return '$name, picked';
  }

  @override
  String get cartFinish => 'Finish shopping';

  @override
  String cartFinished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count products cleared',
      one: '1 product cleared',
    );
    return '$_temp0';
  }

  @override
  String get shareList => 'Share list';

  @override
  String shareListLine(String name, int quantity) {
    return '$name × $quantity';
  }

  @override
  String shareListTotal(String total) {
    return 'Total: about $total';
  }

  @override
  String priceWentUp(String price) {
    return 'Was $price when you added it';
  }

  @override
  String removedFromCart(String name) {
    return '$name removed from cart';
  }

  @override
  String removeItem(String name) {
    return 'Remove $name';
  }

  @override
  String increaseQuantity(String name) {
    return 'Increase quantity of $name';
  }

  @override
  String decreaseQuantity(String name) {
    return 'Decrease quantity of $name';
  }

  @override
  String quantityLabel(int count) {
    return 'Quantity $count';
  }

  @override
  String maxQuantityReached(int max) {
    return 'You can add up to $max of this item.';
  }

  @override
  String get cartSyncError =>
      'We couldn\'t update your cart. Please try again.';

  @override
  String get cartLoadError => 'Your cart hasn\'t loaded yet. Try again.';

  @override
  String get cartMovedToAccount => 'Your cart is now saved to your account.';

  @override
  String get pricesDisclaimer =>
      'Prices are a guide and can change. Ordering online isn\'t available yet.';

  @override
  String get favoritesTitle => 'Favorites';

  @override
  String get favoritesEmptyTitle => 'No favorites yet';

  @override
  String get favoritesEmptyBody =>
      'Tap the heart on any product to save it here.';

  @override
  String removedFromFavorites(String name) {
    return '$name removed from favorites';
  }

  @override
  String get favoritesSyncError =>
      'We couldn\'t update your favorites. Please try again.';

  @override
  String get profileTitle => 'Profile';

  @override
  String get guestTitle => 'You\'re shopping without an account';

  @override
  String get guestBody =>
      'Your cart and favorites stay on this phone. With an account they are on every phone you sign in on.';

  @override
  String get emailVerified => 'Email verified';

  @override
  String get emailNotVerified => 'Email not verified';

  @override
  String get resendVerification => 'Resend link';

  @override
  String get refreshVerification => 'I\'ve verified';

  @override
  String get stillNotVerified =>
      'Not verified yet. Open the link in the email first.';

  @override
  String verificationSent(String email) {
    return 'Verification email sent to $email.';
  }

  @override
  String get editName => 'Edit name';

  @override
  String get nameUpdated => 'Name updated';

  @override
  String get settingsSection => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System default';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageArabic => 'العربية';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System default';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get analyticsConsentTitle => 'Share usage & crash reports';

  @override
  String get analyticsConsentSubtitle =>
      'Helps us fix problems and improve the app. Your name and email are never shared.';

  @override
  String get aboutSection => 'About';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get aboutApp => 'About this app';

  @override
  String appVersion(String version, String build) {
    return 'Version $version ($build)';
  }

  @override
  String get contactSupport => 'Contact support';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutConfirmTitle => 'Sign out?';

  @override
  String get signOutConfirmBody =>
      'Your cart and favorites stay in your account. This phone starts with an empty cart.';

  @override
  String get accountSection => 'Account';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountTitle => 'Delete your account?';

  @override
  String get deleteAccountBody =>
      'This permanently deletes your profile, cart and favorites. It can\'t be undone. Enter your password to confirm.';

  @override
  String get deleteAccountConfirm => 'Delete permanently';

  @override
  String get accountDeleted => 'Your account has been deleted.';

  @override
  String get consentTitle => 'Help us improve';

  @override
  String get consentBody =>
      'Can we collect anonymous usage statistics and crash reports? You can change this anytime in Profile.';

  @override
  String get consentAllow => 'Allow';

  @override
  String get consentDeny => 'Not now';

  @override
  String get privacyPolicyBody =>
      'Grocery App (\"we\") respects your privacy.\n\nWhat we collect\n• Account details you provide: first name, last name and email address.\n• Your cart and favorites, so they are available on any device you sign in on.\n• Without an account, your cart and favorites stay on this phone only.\n• Only if you allow it: anonymous usage statistics and crash reports, used to fix problems and improve the app.\n\nHow we store it\nYour data is stored with Google Firebase (Authentication and Cloud Firestore) and is accessible only to your account. Traffic is encrypted with HTTPS.\n\nWhat we don\'t do\nWe don\'t sell your data or share it with advertisers. The app has no ads and no payment processing.\n\nYour choices\n• Turn usage & crash reports on or off anytime in Profile → Settings.\n• Delete your account and all associated data anytime in Profile → Delete account.\n\nContact\nFor privacy questions, use the contact option on the About screen.';

  @override
  String get updateRequiredTitle => 'Update required';

  @override
  String get updateRequiredBody =>
      'This version is no longer supported. Please update to continue.';

  @override
  String get updateNow => 'Update now';

  @override
  String get maintenanceTitle => 'We\'ll be right back';

  @override
  String get maintenanceBody =>
      'The app is under maintenance. Please try again soon.';

  @override
  String cartWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count products you picked before signing in aren\'t in your account yet. They\'re safe on this phone.',
      one:
          '1 product you picked before signing in isn\'t in your account yet. It\'s safe on this phone.',
    );
    return '$_temp0';
  }
}
