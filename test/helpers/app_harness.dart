import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/observability/analytics.dart';
import 'package:grocery_app/core/sharing/text_sharer.dart';
import 'package:grocery_app/features/auth/presentation/session/session_cubit.dart';
import 'package:grocery_app/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:grocery_app/features/catalog/domain/entities/catalog.dart';
import 'package:grocery_app/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:grocery_app/features/catalog/presentation/cubit/catalog_cubits.dart';
import 'package:grocery_app/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:grocery_app/features/home/domain/entities/home_feed.dart';
import 'package:grocery_app/features/home/domain/repositories/home_repository.dart';
import 'package:grocery_app/features/home/presentation/cubit/home_cubit.dart';

import 'fake_repositories.dart';
import 'fakes.dart';
import 'l10n.dart';

class FakeCatalogRepository implements CatalogRepository {
  @override
  Catalog? saved;

  Result<Catalog> result = const Err(NetworkFailure());

  @override
  Future<Result<Catalog>> getCatalog({bool forceRefresh = false}) async =>
      result;
}

class FakeHomeRepository implements HomeRepository {
  @override
  HomeFeed? saved;

  Result<HomeFeed> result = const Err(NetworkFailure());

  @override
  Future<Result<HomeFeed>> getFeed({bool forceRefresh = false}) async => result;
}

/// App state (session, products, cart, favorites) backed by in-memory fakes.
class AppHarness {
  AppHarness() {
    session = SessionCubit(
      authRepository: auth,
      profileRepository: profiles,
      crashReporter: RecordingCrashReporter(),
    );
    cart = CartCubit(
      repository: carts,
      phoneStore: phoneCart,
      session: session,
      analytics: analytics,
    );
    favorites = FavoritesCubit(
      repository: favoriteStore,
      phoneStore: phoneFavorites,
      session: session,
      analytics: analytics,
    );
  }

  final auth = FakeAuthRepository();
  final profiles = FakeProfileRepository();
  final carts = FakeCartRepository();
  final phoneCart = FakeCartPhoneStore();
  final favoriteStore = FakeFavoritesRepository();
  final phoneFavorites = FakeGuestFavoritesStore();
  final catalogStore = FakeCatalogRepository();
  final homeStore = FakeHomeRepository();
  final analytics = RecordingAnalytics();
  final sharer = RecordingTextSharer();
  late final SessionCubit session;
  late final CartCubit cart;
  late final FavoritesCubit favorites;
  late final catalog = CatalogCubit(catalogStore);
  late final home = HomeCubit(homeStore);

  Future<void> signIn(WidgetTester tester) async {
    auth.emitUser(alice);
    await tester.pump();
    await tester.pump();
  }

  /// Goes on without an account.
  Future<void> asGuest(WidgetTester tester) async {
    auth.emitUser(null);
    await tester.pump();
    await tester.pump();
  }

  Widget wrap(Widget child) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AnalyticsService>.value(value: analytics),
        RepositoryProvider<TextSharer>.value(value: sharer),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: session),
          BlocProvider.value(value: cart),
          BlocProvider.value(value: favorites),
          BlocProvider.value(value: catalog),
          BlocProvider.value(value: home),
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
    await catalog.close();
    await home.close();
    await session.close();
    await auth.dispose();
  }
}
