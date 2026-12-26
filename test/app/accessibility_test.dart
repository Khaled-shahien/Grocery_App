import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:grocery_app/app/router/app_routes.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/features/app_status/domain/app_status_config.dart';
import 'package:grocery_app/features/auth/domain/entities/app_user.dart';

import '../helpers/builders.dart';
import '../helpers/fake_repositories.dart';
import '../helpers/launch_app.dart';

typedef _Prepare = void Function(LaunchedApp app);

/// Every page for someone without an account, in the state that shows most.
final _pages = <String, (String, _Prepare)>{
  'introduction': (AppRoutes.onboarding, (app) => app.introductionSeen = false),
  'maintenance': (
    AppRoutes.maintenance,
    (app) => app.appStatus = const AppStatusConfig(maintenanceMode: true),
  ),
  'forced update': (
    AppRoutes.updateRequired,
    (app) => app.appStatus = const AppStatusConfig(minSupportedBuild: 2),
  ),
  'home': (AppRoutes.home, _withList),
  'home without internet': (
    AppRoutes.home,
    (app) {
      app.catalogStore.result = const Err(NetworkFailure());
      app.homeStore.result = const Err(NetworkFailure());
    },
  ),
  'deals': (AppRoutes.deals, (_) {}),
  'categories': (AppRoutes.categories, (_) {}),
  'category': (AppRoutes.category('fruits'), _withList),
  'search': (AppRoutes.search, (_) {}),
  'product': (AppRoutes.product('milk'), (_) {}),
  'product in the cart': (AppRoutes.product('apple'), _withList),
  'favorites': (
    AppRoutes.favorites,
    (app) => app.phoneFavorites.favorites = [product('apple'), product('x')],
  ),
  'no favorites': (AppRoutes.favorites, (_) {}),
  'list': (AppRoutes.cart, _withList),
  'empty list': (AppRoutes.cart, (_) {}),
  'profile without an account': (AppRoutes.profile, (_) {}),
  'sign in': (AppRoutes.login, (_) {}),
  'sign up': (AppRoutes.signUp, (_) {}),
  'forgotten password': (AppRoutes.forgotPassword, (_) {}),
  'privacy': (AppRoutes.privacy, (_) {}),
};

void _withList(LaunchedApp app) {
  app.phoneCart
    ..guestCart = cart([
      cartItem('apple', quantity: 12, priceMinor: 1999),
      cartItem('milk', quantity: 99, priceMinor: 999999),
      cartItem('gone', name: 'A product with a very long name of its own'),
      cartItem('banana'),
    ])
    ..ticked = {'banana'};
}

void main() {
  Future<LaunchedApp> open(
    WidgetTester tester,
    String route,
    _Prepare prepare, {
    required String language,
    ThemeMode theme = ThemeMode.light,
    Size size = const Size(411, 890),
    double textScale = 1,
    AppUser? user,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    // A new app each time, not the state of the one before.
    await tester.pumpWidget(const SizedBox());
    final app = LaunchedApp();
    prepare(app);
    await app.startAsGuest(tester, language: language, theme: theme);
    if (user != null) {
      app.auth.emitUser(user);
      await tester.settle();
    }
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first))
      ..go(route);
    await tester.settle();
    expect(router.state.uri.path, route);
    return app;
  }

  /// Checks a page at its usual size, and its colors with large letters: the
  /// contrast check looks at whole pixels, and thin small letters have none
  /// in their full color.
  Future<void> check(
    WidgetTester tester,
    String route,
    _Prepare prepare, {
    required String language,
    required ThemeMode theme,
    AppUser? user,
  }) async {
    final semantics = tester.ensureSemantics();
    await open(
      tester,
      route,
      prepare,
      language: language,
      theme: theme,
      user: user,
    );
    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    await open(
      tester,
      route,
      prepare,
      language: language,
      theme: theme,
      user: user,
      size: const Size(822, 1780),
      textScale: 2,
    );
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantics.dispose();
  }

  Future<void> checkSmall(
    WidgetTester tester,
    String route,
    _Prepare prepare, {
    AppUser? user,
  }) async {
    for (final language in ['ar', 'en']) {
      await open(
        tester,
        route,
        prepare,
        language: language,
        size: const Size(320, 640),
        textScale: 2,
        user: user,
      );
      expect(tester.takeException(), isNull, reason: language);
    }
  }

  const looks = [('ar', ThemeMode.light), ('en', ThemeMode.dark)];

  for (final MapEntry(key: name, value: (route, prepare)) in _pages.entries) {
    for (final (language, theme) in looks) {
      testWidgets('$name can be used by everyone ($language)', (tester) async {
        await check(tester, route, prepare, language: language, theme: theme);
      });
    }

    testWidgets('$name fits a small phone with large text', (tester) async {
      await checkSmall(tester, route, prepare);
    });
  }

  const accountPages = [AppRoutes.profile, AppRoutes.welcome];
  for (final route in accountPages) {
    for (final (language, theme) in looks) {
      testWidgets('$route of an account can be used by everyone ($language)', (
        tester,
      ) async {
        await check(
          tester,
          route,
          (_) {},
          language: language,
          theme: theme,
          user: alice,
        );
      });
    }

    testWidgets('$route of an account fits a small phone with large text', (
      tester,
    ) async {
      await checkSmall(tester, route, (_) {}, user: alice);
    });
  }

  testWidgets('every page fits a tablet', (tester) async {
    for (final MapEntry(key: name, value: (route, prepare)) in _pages.entries) {
      await open(
        tester,
        route,
        prepare,
        language: 'en',
        size: const Size(1280, 800),
      );
      expect(tester.takeException(), isNull, reason: name);
    }
  });
}
