/// Every route path in the app. Screens navigate with these, never with
/// string literals.
abstract final class AppRoutes {
  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const signUp = '/signup';
  static const forgotPassword = '/forgot-password';
  static const welcome = '/welcome';

  // Tabs (StatefulShellRoute branches).
  static const home = '/home';
  static const categories = '/categories';
  static const favorites = '/favorites';
  static const cart = '/cart';
  static const profile = '/profile';

  static const deals = '/home/deals';
  static const search = '/search';
  static const privacy = '/privacy';
  static const updateRequired = '/update';
  static const maintenance = '/maintenance';

  static String category(String categoryId) =>
      '$categories/${Uri.encodeComponent(categoryId)}';

  static String product(String productId) =>
      '/product/${Uri.encodeComponent(productId)}';

  /// Reachable without an account.
  static const publicRoutes = {
    splash,
    onboarding,
    login,
    signUp,
    forgotPassword,
    privacy,
    updateRequired,
    maintenance,
  };

  /// Signed-in users are sent home from these.
  static const signedOutOnlyRoutes = {
    splash,
    onboarding,
    login,
    forgotPassword,
  };
}
