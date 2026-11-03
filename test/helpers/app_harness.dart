import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/observability/analytics.dart';
import 'package:grocery_app/features/auth/presentation/session/session_cubit.dart';
import 'package:grocery_app/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:grocery_app/features/favorites/presentation/cubit/favorites_cubit.dart';

import 'fake_repositories.dart';
import 'fakes.dart';
import 'l10n.dart';

/// Signed-in app state (session, cart, favorites) backed by in-memory fakes.
class AppHarness {
  AppHarness() {
    session = SessionCubit(
      authRepository: auth,
      profileRepository: profiles,
      crashReporter: RecordingCrashReporter(),
      analytics: analytics,
    );
    cart = CartCubit(repository: carts, session: session, analytics: analytics);
    favorites = FavoritesCubit(
      repository: favoriteStore,
      session: session,
      analytics: analytics,
    );
  }

  final auth = FakeAuthRepository();
  final profiles = FakeProfileRepository();
  final carts = FakeCartRepository();
  final favoriteStore = FakeFavoritesRepository();
  final analytics = RecordingAnalytics();
  late final SessionCubit session;
  late final CartCubit cart;
  late final FavoritesCubit favorites;

  Future<void> signIn(WidgetTester tester) async {
    auth.emitUser(alice);
    await tester.pump();
    await tester.pump();
  }

  Widget wrap(Widget child) {
    return RepositoryProvider<AnalyticsService>.value(
      value: analytics,
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: session),
          BlocProvider.value(value: cart),
          BlocProvider.value(value: favorites),
        ],
        child: child,
      ),
    );
  }

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Locale locale = const Locale('en'),
    ThemeMode themeMode = ThemeMode.light,
    double textScale = 1,
  }) {
    return tester.pumpApp(
      wrap(child),
      locale: locale,
      themeMode: themeMode,
      textScale: textScale,
    );
  }

  Future<void> dispose() async {
    await cart.close();
    await favorites.close();
    await session.close();
    await auth.dispose();
  }
}
