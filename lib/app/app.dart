import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:grocery_app/app/di.dart';
import 'package:grocery_app/app/router/app_router.dart';
import 'package:grocery_app/core/config/app_config.dart';
import 'package:grocery_app/core/config/app_info.dart';
import 'package:grocery_app/core/connectivity/connectivity_cubit.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/observability/analytics.dart';
import 'package:grocery_app/core/observability/crash_reporter.dart';
import 'package:grocery_app/core/sharing/text_sharer.dart';
import 'package:grocery_app/core/storage/app_preferences.dart';
import 'package:grocery_app/core/theme/app_theme.dart';
import 'package:grocery_app/features/app_status/domain/app_status_config.dart';
import 'package:grocery_app/features/app_status/presentation/app_status_cubit.dart';
import 'package:grocery_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:grocery_app/features/auth/presentation/session/session_cubit.dart';
import 'package:grocery_app/features/cart/domain/repositories/cart_repository.dart';
import 'package:grocery_app/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:grocery_app/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:grocery_app/features/catalog/presentation/cubit/catalog_cubits.dart';
import 'package:grocery_app/features/favorites/domain/favorites_repository.dart';
import 'package:grocery_app/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:grocery_app/features/home/domain/repositories/home_repository.dart';
import 'package:grocery_app/features/home/presentation/cubit/home_cubit.dart';
import 'package:grocery_app/features/settings/settings_cubit.dart';

/// Root widget. Owns the app-wide cubits and the router (created once).
class GroceryApp extends StatefulWidget {
  const GroceryApp({super.key});

  @override
  State<GroceryApp> createState() => _GroceryAppState();
}

class _GroceryAppState extends State<GroceryApp> {
  late final SessionCubit _session;
  late final SettingsCubit _settings;
  late final AppStatusCubit _appStatus;
  late final CartCubit _cart;
  late final FavoritesCubit _favorites;
  late final CatalogCubit _catalog;
  late final HomeCubit _home;
  late final ConnectivityCubit _connectivity;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    final analytics = locator<AnalyticsService>();
    final crashReporter = locator<CrashReporter>();
    _settings = SettingsCubit(
      preferences: locator<AppPreferences>(),
      analytics: analytics,
      crashReporter: crashReporter,
    );
    _session = SessionCubit(
      authRepository: locator<AuthRepository>(),
      profileRepository: locator<ProfileRepository>(),
      crashReporter: crashReporter,
    );
    _appStatus = AppStatusCubit(
      repository: locator<AppStatusRepository>(),
      currentBuild: locator<AppInfo>().build,
    );
    _cart = CartCubit(
      repository: locator<CartRepository>(),
      phoneStore: locator<CartPhoneStore>(),
      session: _session,
      analytics: analytics,
    );
    _favorites = FavoritesCubit(
      repository: locator<FavoritesRepository>(),
      phoneStore: locator<GuestFavoritesStore>(),
      session: _session,
      analytics: analytics,
    );
    _catalog = CatalogCubit(locator<CatalogRepository>());
    _home = HomeCubit(locator<HomeRepository>());
    _connectivity = ConnectivityCubit();
    _router = createAppRouter(
      session: _session,
      settings: _settings,
      appStatus: _appStatus,
    );
  }

  @override
  void dispose() {
    _router.dispose();
    for (final cubit in <BlocBase<Object?>>[
      _cart,
      _favorites,
      _catalog,
      _home,
      _connectivity,
      _appStatus,
      _session,
      _settings,
    ]) {
      unawaited(cubit.close());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: locator<AppConfig>()),
        RepositoryProvider.value(value: locator<AppInfo>()),
        RepositoryProvider.value(value: locator<AnalyticsService>()),
        RepositoryProvider.value(value: locator<AuthRepository>()),
        RepositoryProvider.value(value: locator<ProfileRepository>()),
        RepositoryProvider.value(value: locator<TextSharer>()),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: _settings),
          BlocProvider.value(value: _session),
          BlocProvider.value(value: _appStatus),
          BlocProvider.value(value: _cart),
          BlocProvider.value(value: _favorites),
          BlocProvider.value(value: _catalog),
          BlocProvider.value(value: _home),
          BlocProvider.value(value: _connectivity),
        ],
        child: BlocBuilder<SettingsCubit, SettingsState>(
          buildWhen: (previous, current) =>
              previous.locale != current.locale ||
              previous.themeMode != current.themeMode,
          builder: (context, settings) => MaterialApp.router(
            routerConfig: _router,
            debugShowCheckedModeBanner: false,
            onGenerateTitle: (context) => context.l10n.appTitle,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: settings.themeMode,
            locale: settings.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
          ),
        ),
      ),
    );
  }
}
