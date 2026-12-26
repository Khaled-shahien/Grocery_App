import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/app/app.dart';
import 'package:grocery_app/app/di.dart';
import 'package:grocery_app/core/config/app_config.dart';
import 'package:grocery_app/core/config/app_info.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/observability/analytics.dart';
import 'package:grocery_app/core/observability/crash_reporter.dart';
import 'package:grocery_app/core/sharing/text_sharer.dart';
import 'package:grocery_app/core/storage/app_preferences.dart';
import 'package:grocery_app/features/app_status/domain/app_status_config.dart';
import 'package:grocery_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:grocery_app/features/cart/domain/repositories/cart_repository.dart';
import 'package:grocery_app/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:grocery_app/features/favorites/domain/favorites_repository.dart';
import 'package:grocery_app/features/home/domain/entities/home_feed.dart';
import 'package:grocery_app/features/home/domain/repositories/home_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_harness.dart';
import 'builders.dart';
import 'fake_repositories.dart';
import 'fakes.dart';

class _FixedAppStatus implements AppStatusRepository {
  const _FixedAppStatus(this.current);

  @override
  final AppStatusConfig current;

  @override
  Future<void> initialize() async {}

  @override
  Stream<AppStatusConfig> watch() => const Stream.empty();
}

/// The whole app with its real router and wiring, on in-memory data.
class LaunchedApp {
  final auth = FakeAuthRepository();
  final profiles = FakeProfileRepository();
  final carts = FakeCartRepository();
  final phoneCart = FakeCartPhoneStore();
  final favorites = FakeFavoritesRepository();
  final phoneFavorites = FakeGuestFavoritesStore();
  final catalogStore = FakeCatalogRepository()
    ..result = Success(
      catalog({
        'fruits': [
          product('apple', name: 'تفاح أحمر', nameEn: 'Red apples'),
          product('banana', name: 'موز', nameEn: 'Bananas', rating: 4.9),
        ],
        'dairy': [
          product(
            'milk',
            name: 'حليب كامل الدسم',
            nameEn: 'Whole milk',
            categoryId: 'dairy',
            oldPriceMinor: 3000,
          ),
        ],
      }),
    );
  final homeStore = FakeHomeRepository()
    ..result = Success(
      HomeFeed(
        deals: [
          product(
            'deal',
            name: 'طماطم طازجة',
            nameEn: 'Fresh tomatoes',
            priceMinor: 1200,
            oldPriceMinor: 1500,
            categoryId: 'vegetables',
            unit: 'kg',
          ),
        ],
      ),
    );
  final sharer = RecordingTextSharer();
  final analytics = RecordingAnalytics();

  /// The remote switches for maintenance and forced updates.
  AppStatusConfig appStatus = const AppStatusConfig();
  bool introductionSeen = true;
  late MockStreamHandlerEventSink _connectivity;

  /// Starts at the first page a person would see. [settings] are the stored
  /// preferences; without any it is the very first start.
  Future<void> start(
    WidgetTester tester, {
    Map<String, Object> settings = const {},
  }) async {
    SharedPreferences.setMockInitialValues(settings);
    tester.binding.defaultBinaryMessenger.setMockStreamHandler(
      const EventChannel('dev.fluttercommunity.plus/connectivity_status'),
      MockStreamHandler.inline(
        onListen: (_, sink) {
          _connectivity = sink;
        },
      ),
    );
    await locator.reset();
    locator
      ..registerSingleton<AppConfig>(
        const AppConfig(
          flavor: Flavor.dev,
          productsApiBaseUrl: 'https://example.com/',
          homeApiBaseUrl: 'https://example.com/',
        ),
      )
      ..registerSingleton(const AppInfo(version: '1.0.0', buildNumber: '1'))
      ..registerSingleton(await AppPreferences.create())
      ..registerSingleton<AnalyticsService>(analytics)
      ..registerSingleton<CrashReporter>(RecordingCrashReporter())
      ..registerSingleton<TextSharer>(sharer)
      ..registerSingleton<AppStatusRepository>(_FixedAppStatus(appStatus))
      ..registerSingleton<AuthRepository>(auth)
      ..registerSingleton<ProfileRepository>(profiles)
      ..registerSingleton<CartRepository>(carts)
      ..registerSingleton<CartPhoneStore>(phoneCart)
      ..registerSingleton<FavoritesRepository>(favorites)
      ..registerSingleton<GuestFavoritesStore>(phoneFavorites)
      ..registerSingleton<CatalogRepository>(catalogStore)
      ..registerSingleton<HomeRepository>(homeStore);
    addTearDown(locator.reset);
    addTearDown(auth.dispose);
    await tester.pumpWidget(const GroceryApp());
    await tester.pump();
  }

  /// Past the introduction (unless [introductionSeen] is off) and the
  /// question about statistics.
  Future<void> startAsGuest(
    WidgetTester tester, {
    String language = 'en',
    ThemeMode theme = ThemeMode.light,
  }) async {
    await start(
      tester,
      settings: {
        'onBoardingViewSeen': introductionSeen,
        'analyticsConsent': false,
        'locale': language,
        'themeMode': theme.name,
      },
    );
    auth.emitUser(null);
    await tester.settle();
  }

  Future<void> setOnline(WidgetTester tester, {required bool online}) async {
    _connectivity.success([
      if (online)
        ConnectivityResult.wifi.name
      else
        ConnectivityResult.none.name,
    ]);
    await tester.settle();
  }
}

extension SettleApp on WidgetTester {
  /// Lets transitions finish. Placeholders shimmer for ever, so
  /// `pumpAndSettle` would never return.
  Future<void> settle() async {
    for (var i = 0; i < 6; i++) {
      await pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tapAndSettle(Finder finder) async {
    await ensureVisible(finder);
    await pump();
    await tap(finder);
    await settle();
  }
}
