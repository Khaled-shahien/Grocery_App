import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/connectivity/connectivity_cubit.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/presentation/load_state.dart';
import 'package:grocery_app/core/presentation/submission_state.dart';
import 'package:grocery_app/core/storage/app_preferences.dart';
import 'package:grocery_app/features/app_status/domain/app_status.dart';
import 'package:grocery_app/features/app_status/domain/app_status_config.dart';
import 'package:grocery_app/features/app_status/presentation/app_status_cubit.dart';
import 'package:grocery_app/features/auth/presentation/session/session_cubit.dart';
import 'package:grocery_app/features/catalog/domain/product_query.dart';
import 'package:grocery_app/features/catalog/presentation/cubit/catalog_cubits.dart';
import 'package:grocery_app/features/profile/presentation/account_cubit.dart';
import 'package:grocery_app/features/settings/settings_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_repositories.dart';
import '../helpers/fakes.dart';

class _CountingLoadCubit extends LoadCubit<int> {
  final results = <Result<int>>[];
  int calls = 0;

  @override
  Future<Result<int>> fetch({required bool forceRefresh}) async {
    calls++;
    return results.removeAt(0);
  }
}

class _FakeAppStatusRepository implements AppStatusRepository {
  _FakeAppStatusRepository(this.current);

  @override
  AppStatusConfig current;
  // Closed by the test that uses it.
  // ignore: close_sinks
  final updates = StreamController<AppStatusConfig>();

  @override
  Future<void> initialize() async {}

  @override
  Stream<AppStatusConfig> watch() => updates.stream;
}

void main() {
  group('LoadCubit', () {
    test('loads once, refresh keeps data, failures keep stale data', () async {
      final cubit = _CountingLoadCubit()
        ..results.addAll([
          const Success(1),
          const Err(NetworkFailure()),
          const Success(2),
        ]);
      await cubit.ensureLoaded();
      expect(cubit.state.data, 1);
      await cubit.ensureLoaded(); // no-op
      expect(cubit.calls, 1);

      await cubit.refresh();
      expect(cubit.state.data, 1);
      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.failure, const NetworkFailure());

      await cubit.retry();
      expect(cubit.state.data, 2);
      expect(cubit.state.failure, isNull);
    });

    blocTest<_CountingLoadCubit, LoadState<int>>(
      'first-load failure shows the error state',
      build: () =>
          _CountingLoadCubit()..results.add(const Err(TimeoutFailure())),
      act: (cubit) => cubit.ensureLoaded(),
      expect: () => const [
        LoadState<int>(status: LoadStatus.loading),
        LoadState<int>(status: LoadStatus.failure, failure: TimeoutFailure()),
      ],
    );
  });

  group('ProductQueryCubit', () {
    test('debounces search text and logs meaningful searches', () async {
      final analytics = RecordingAnalytics();
      final cubit =
          ProductQueryCubit(
              analytics: analytics,
              debounce: const Duration(milliseconds: 20),
            )
            ..setQuery('a')
            ..setQuery('ap')
            ..setQuery('apple ');
      expect(cubit.state.query, '');
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(cubit.state.query, 'apple');
      expect(analytics.events, ['search:apple']);

      cubit
        ..setSort(ProductSort.priceLowHigh)
        ..setCategory('fruits')
        ..clearQuery();
      expect(cubit.state.sort, ProductSort.priceLowHigh);
      expect(cubit.state.categoryId, 'fruits');
      expect(cubit.state.query, '');
      cubit.setCategory(null);
      expect(cubit.state.categoryId, isNull);
      await cubit.close();
    });
  });

  group('SettingsCubit', () {
    late AppPreferences prefs;
    late RecordingAnalytics analytics;
    late RecordingCrashReporter crash;

    Future<SettingsCubit> build([
      Map<String, Object> initial = const {},
    ]) async {
      SharedPreferences.setMockInitialValues(initial);
      prefs = await AppPreferences.create();
      analytics = RecordingAnalytics();
      crash = RecordingCrashReporter();
      return SettingsCubit(
        preferences: prefs,
        analytics: analytics,
        crashReporter: crash,
      );
    }

    test('purges the legacy PII cache and keeps the onboarding flag', () async {
      final cubit = await build({
        'User Data': '{"email":"a@b.co"}',
        'onBoardingViewSeen': true,
      });
      final raw = await SharedPreferences.getInstance();
      expect(raw.containsKey('User Data'), isFalse);
      expect(cubit.state.onboardingSeen, isTrue);
    });

    test('collection is off until consent, then follows the choice', () async {
      final cubit = await build();
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.analyticsConsent, isNull);
      expect(analytics.collectionEnabled, isFalse);
      expect(crash.collectionEnabled, isFalse);

      await cubit.setAnalyticsConsent(granted: true);
      expect(analytics.collectionEnabled, isTrue);
      expect(crash.collectionEnabled, isTrue);
      expect(prefs.analyticsConsent, isTrue);
    });

    test('persists locale, theme and onboarding', () async {
      final cubit = await build();
      await cubit.setLocale(const Locale('ar'));
      await cubit.setThemeMode(ThemeMode.dark);
      await cubit.completeOnboarding();
      expect(prefs.localeCode, 'ar');
      expect(prefs.themeMode, ThemeMode.dark);
      expect(prefs.onboardingSeen, isTrue);
      await cubit.setLocale(null);
      expect(prefs.localeCode, isNull);
      expect(cubit.state.locale, isNull);
    });
  });

  group('AppStatus', () {
    test('config rules: maintenance wins, then minimum build', () {
      const config = AppStatusConfig(minSupportedBuild: 10);
      expect(config.statusFor(9), AppStatus.updateRequired);
      expect(config.statusFor(10), AppStatus.ok);
      expect(config.statusFor(0), AppStatus.ok); // unknown build: fail open
      expect(
        const AppStatusConfig(
          maintenanceMode: true,
          minSupportedBuild: 99,
        ).statusFor(1),
        AppStatus.maintenance,
      );
    });

    test('cubit reacts to remote updates', () async {
      final repo = _FakeAppStatusRepository(const AppStatusConfig());
      final cubit = AppStatusCubit(repository: repo, currentBuild: 5);
      expect(cubit.state, AppStatus.ok);
      repo.updates.add(
        AppStatusConfig(
          minSupportedBuild: 6,
          storeUrl: Uri.parse('https://play.google.com/x'),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state, AppStatus.updateRequired);
      expect(cubit.storeUrl, isNotNull);
      await cubit.close();
    });
  });

  group('ConnectivityCubit', () {
    test('maps interface changes to online/offline', () async {
      final changes = StreamController<List<ConnectivityResult>>();
      final cubit = ConnectivityCubit.fromStream(
        changes.stream,
        initial: Future.value([ConnectivityResult.wifi]),
      );
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state, ConnectivityStatus.online);
      changes.add([ConnectivityResult.none]);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state, ConnectivityStatus.offline);
      await cubit.close();
      await changes.close();
    });
  });

  group('AccountCubit', () {
    late FakeAuthRepository auth;
    late FakeProfileRepository profiles;
    late SessionCubit session;

    setUp(() async {
      auth = FakeAuthRepository();
      profiles = FakeProfileRepository();
      session = SessionCubit(
        authRepository: auth,
        profileRepository: profiles,
        crashReporter: RecordingCrashReporter(),
        analytics: RecordingAnalytics(),
      );
      auth.emitUser(alice);
      await Future<void>.delayed(Duration.zero);
    });

    tearDown(() async {
      await session.close();
      await auth.dispose();
    });

    AccountCubit build() => AccountCubit(
      authRepository: auth,
      profileRepository: profiles,
      session: session,
    );

    blocTest<AccountCubit, AccountState>(
      'updates the name of the signed-in user',
      build: build,
      act: (cubit) => cubit.updateName(firstName: 'Sara', lastName: 'Ali'),
      expect: () => const [
        AccountState(
          action: AccountAction.updateName,
          submission: SubmissionState.submitting(),
        ),
        AccountState(
          action: AccountAction.updateName,
          submission: SubmissionState.success(),
        ),
      ],
      verify: (_) => expect(profiles.updates, ['alice:Sara Ali']),
    );

    blocTest<AccountCubit, AccountState>(
      'account deletion passes the password through and reports failures',
      setUp: () => auth.nextFailure = const AuthFailure(
        AuthFailureCode.invalidCredentials,
      ),
      build: build,
      act: (cubit) => cubit.deleteAccount('pw'),
      skip: 1,
      expect: () => const [
        AccountState(
          action: AccountAction.deleteAccount,
          submission: SubmissionState.failure(
            AuthFailure(AuthFailureCode.invalidCredentials),
          ),
        ),
      ],
      verify: (_) => expect(auth.deletedWithPassword, 'pw'),
    );

    test('sign-out and verification flows', () async {
      final cubit = build();
      await cubit.resendVerification();
      expect(cubit.state.submission, const SubmissionState.success());
      await cubit.refreshVerification();
      expect(session.state.user?.emailVerified, isTrue);
      await cubit.signOut();
      await Future<void>.delayed(Duration.zero);
      expect(session.state.status, SessionStatus.unauthenticated);
      await cubit.close();
    });
  });
}
