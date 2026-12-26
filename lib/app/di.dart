import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';
import 'package:grocery_app/core/config/app_config.dart';
import 'package:grocery_app/core/config/app_info.dart';
import 'package:grocery_app/core/error/failure_mapper.dart';
import 'package:grocery_app/core/network/dio_client_factory.dart';
import 'package:grocery_app/core/observability/analytics.dart';
import 'package:grocery_app/core/observability/crash_reporter.dart';
import 'package:grocery_app/core/sharing/text_sharer.dart';
import 'package:grocery_app/core/storage/app_preferences.dart';
import 'package:grocery_app/core/storage/json_store.dart';
import 'package:grocery_app/features/app_status/domain/app_status_config.dart';
import 'package:grocery_app/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:grocery_app/features/auth/data/repositories/user_data_purger.dart';
import 'package:grocery_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:grocery_app/features/cart/data/firestore_cart_repository.dart';
import 'package:grocery_app/features/cart/data/preferences_cart_store.dart';
import 'package:grocery_app/features/cart/domain/repositories/cart_repository.dart';
import 'package:grocery_app/features/catalog/data/api/catalog_api.dart';
import 'package:grocery_app/features/catalog/data/repositories/catalog_repository_impl.dart';
import 'package:grocery_app/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:grocery_app/features/favorites/data/firestore_favorites_repository.dart';
import 'package:grocery_app/features/favorites/data/preferences_favorites_store.dart';
import 'package:grocery_app/features/favorites/domain/favorites_repository.dart';
import 'package:grocery_app/features/home/data/api/home_api.dart';
import 'package:grocery_app/features/home/data/repositories/home_repository_impl.dart';
import 'package:grocery_app/features/home/domain/repositories/home_repository.dart';

/// Composition root (docs/DECISIONS.md D-05).
///
/// Only `bootstrap.dart` and the app widget read from the locator; every
/// class receives its dependencies through its constructor.
final GetIt locator = GetIt.instance;

void registerDependencies({
  required AppConfig config,
  required AppInfo appInfo,
  required AppPreferences preferences,
  required JsonStore store,
  required CrashReporter crashReporter,
  required AnalyticsService analytics,
  required FirebaseAuth auth,
  required FirebaseFirestore firestore,
  required AppStatusRepository appStatusRepository,
}) {
  final failureMapper = FailureMapper(crashReporter);

  locator
    ..registerSingleton<AppConfig>(config)
    ..registerSingleton<AppInfo>(appInfo)
    ..registerSingleton<AppPreferences>(preferences)
    ..registerSingleton<CrashReporter>(crashReporter)
    ..registerSingleton<AnalyticsService>(analytics)
    ..registerSingleton<FailureMapper>(failureMapper)
    ..registerLazySingleton<CatalogRepository>(
      () => CatalogRepositoryImpl(
        api: CatalogApi(
          DioClientFactory.create(baseUrl: config.productsApiBaseUrl),
        ),
        failureMapper: failureMapper,
        store: store,
      ),
    )
    ..registerLazySingleton<HomeRepository>(
      () => HomeRepositoryImpl(
        api: HomeApi(DioClientFactory.create(baseUrl: config.homeApiBaseUrl)),
        failureMapper: failureMapper,
        store: store,
      ),
    )
    ..registerLazySingleton<AuthRepository>(
      () => FirebaseAuthRepository(
        auth: auth,
        firestore: firestore,
        purger: UserDataPurger(firestore),
        failureMapper: failureMapper,
        crashReporter: crashReporter,
      ),
    )
    ..registerLazySingleton<ProfileRepository>(
      () => FirestoreProfileRepository(
        firestore: firestore,
        failureMapper: failureMapper,
      ),
    )
    ..registerLazySingleton<CartRepository>(
      () => FirestoreCartRepository(
        firestore: firestore,
        failureMapper: failureMapper,
      ),
    )
    ..registerLazySingleton<CartPhoneStore>(() => PreferencesCartStore(store))
    ..registerLazySingleton<GuestFavoritesStore>(
      () => PreferencesFavoritesStore(store),
    )
    ..registerLazySingleton<TextSharer>(PlatformTextSharer.new)
    ..registerLazySingleton<FavoritesRepository>(
      () => FirestoreFavoritesRepository(
        firestore: firestore,
        failureMapper: failureMapper,
      ),
    )
    ..registerSingleton<AppStatusRepository>(appStatusRepository);
}
