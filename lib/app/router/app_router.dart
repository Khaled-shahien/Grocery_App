import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:grocery_app/app/router/app_redirect.dart';
import 'package:grocery_app/app/router/app_routes.dart';
import 'package:grocery_app/app/shell/app_shell.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/widgets/state_views.dart';
import 'package:grocery_app/features/app_status/presentation/app_status_cubit.dart';
import 'package:grocery_app/features/app_status/presentation/app_status_screens.dart';
import 'package:grocery_app/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:grocery_app/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:grocery_app/features/auth/presentation/screens/sign_up_screen.dart';
import 'package:grocery_app/features/auth/presentation/screens/welcome_screen.dart';
import 'package:grocery_app/features/auth/presentation/session/session_cubit.dart';
import 'package:grocery_app/features/cart/presentation/screens/cart_screen.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';
import 'package:grocery_app/features/catalog/presentation/screens/categories_screen.dart';
import 'package:grocery_app/features/catalog/presentation/screens/category_products_screen.dart';
import 'package:grocery_app/features/catalog/presentation/screens/product_details_screen.dart';
import 'package:grocery_app/features/catalog/presentation/screens/search_screen.dart';
import 'package:grocery_app/features/favorites/presentation/screens/favorites_screen.dart';
import 'package:grocery_app/features/home/presentation/screens/home_screen.dart';
import 'package:grocery_app/features/home/presentation/screens/trending_deals_screen.dart';
import 'package:grocery_app/features/legal/privacy_policy_screen.dart';
import 'package:grocery_app/features/onboarding/presentation/onboarding_screen.dart';
import 'package:grocery_app/features/profile/presentation/profile_screen.dart';
import 'package:grocery_app/features/settings/settings_cubit.dart';
import 'package:grocery_app/features/splash/splash_screen.dart';

/// Builds the app's [GoRouter]. Created once by the app widget.
GoRouter createAppRouter({
  required SessionCubit session,
  required SettingsCubit settings,
  required AppStatusCubit appStatus,
  String initialLocation = AppRoutes.splash,
}) {
  final rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: initialLocation,
    debugLogDiagnostics: kDebugMode,
    refreshListenable: StreamsListenable([
      session.stream,
      settings.stream.map((s) => s.onboardingSeen).distinct(),
      appStatus.stream,
    ]),
    redirect: (context, state) => resolveRedirect(
      uri: state.uri,
      session: session.state.status,
      onboardingSeen: settings.state.onboardingSeen,
      appStatus: appStatus.state,
    ),
    // Unknown deep links get a friendly not-found page, not raw errors.
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(),
      body: const ErrorView(failure: NotFoundFailure()),
    ),
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (_, _) => const OnboardingScreen(),
      ),
      GoRoute(path: AppRoutes.login, builder: (_, _) => const SignInScreen()),
      GoRoute(path: AppRoutes.signUp, builder: (_, _) => const SignUpScreen()),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.welcome,
        builder: (_, _) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.privacy,
        builder: (_, _) => const PrivacyPolicyScreen(),
      ),
      GoRoute(
        path: AppRoutes.updateRequired,
        builder: (_, _) => const UpdateRequiredScreen(),
      ),
      GoRoute(
        path: AppRoutes.maintenance,
        builder: (_, _) => const MaintenanceScreen(),
      ),
      GoRoute(
        path: AppRoutes.search,
        parentNavigatorKey: rootKey,
        builder: (_, _) => const SearchScreen(),
      ),
      GoRoute(
        path: '/product/:productId',
        parentNavigatorKey: rootKey,
        builder: (_, state) => ProductDetailsScreen(
          productId: state.pathParameters['productId']!,
          initialProduct: switch (state.extra) {
            final Product product => product,
            _ => null,
          },
        ),
      ),
      StatefulShellRoute(
        builder: (_, _, shell) => AppShell(navigationShell: shell),
        navigatorContainerBuilder: _tabContainer,
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (_, _) => const HomeScreen(),
                routes: [
                  GoRoute(
                    path: 'deals',
                    builder: (_, _) => const TrendingDealsScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.categories,
                builder: (_, _) => const CategoriesScreen(),
                routes: [
                  GoRoute(
                    path: ':categoryId',
                    builder: (_, state) => CategoryProductsScreen(
                      categoryId: state.pathParameters['categoryId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.favorites,
                builder: (_, _) => const FavoritesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.cart,
                builder: (_, _) => const CartScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

/// Keeps every visited tab alive and shows the current one.
///
/// Unlike `StatefulShellRoute.indexedStack` it takes the pictures of hidden
/// tabs out of the transition to the product page: the same product can be
/// in the favorites and on the home page, and only one of them may fly.
Widget _tabContainer(
  BuildContext context,
  StatefulNavigationShell shell,
  List<Widget> tabs,
) {
  return IndexedStack(
    index: shell.currentIndex,
    children: [
      for (final (index, tab) in tabs.indexed)
        HeroMode(
          enabled: index == shell.currentIndex,
          child: TickerMode(enabled: index == shell.currentIndex, child: tab),
        ),
    ],
  );
}

/// Notifies go_router when any of [streams] emits.
class StreamsListenable extends ChangeNotifier {
  StreamsListenable(List<Stream<Object?>> streams) {
    _subscriptions = [
      for (final stream in streams) stream.listen((_) => notifyListeners()),
    ];
  }

  late final List<StreamSubscription<Object?>> _subscriptions;

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    super.dispose();
  }
}
