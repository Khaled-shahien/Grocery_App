import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:grocery_app/app/app.dart';
import 'package:grocery_app/app/di.dart';
import 'package:grocery_app/core/config/app_config.dart';
import 'package:grocery_app/core/config/app_info.dart';
import 'package:grocery_app/core/config/firebase/firebase_options_for_flavor.dart';
import 'package:grocery_app/core/observability/firebase_observability.dart';
import 'package:grocery_app/core/security/app_check.dart';
import 'package:grocery_app/core/storage/app_preferences.dart';
import 'package:grocery_app/core/storage/json_store.dart';
import 'package:grocery_app/features/app_status/data/remote_config_app_status_repository.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Integration tests run against the Firebase Emulator Suite
/// (`--dart-define=USE_FIREBASE_EMULATOR=true`). Never allowed in prod.
const _useEmulator = bool.fromEnvironment('USE_FIREBASE_EMULATOR');
const _emulatorHost = String.fromEnvironment(
  'FIREBASE_EMULATOR_HOST',
  defaultValue: '10.0.2.2', // host loopback as seen from the Android emulator
);
const _emulatorProjectId = 'demo-grocery';

/// Starts the app.
///
/// Order matters: crash handlers are installed right after Firebase, before
/// anything else can throw; independent startup work runs in parallel; the
/// first frame does not wait for any network call.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  final AppConfig config;
  try {
    config = AppConfig.fromEnvironment();
  } on StateError catch (error) {
    runApp(_ConfigErrorApp(message: error.message));
    return;
  }

  // A real check, not an assert (asserts are stripped from release builds).
  if (_useEmulator && config.isProd) {
    runApp(
      const _ConfigErrorApp(
        message: 'USE_FIREBASE_EMULATOR must never be enabled in prod builds.',
      ),
    );
    return;
  }

  final options = firebaseOptionsFor(config.flavor);
  // Emulator runs use a "demo-" project id, so no request can ever reach a
  // real Firebase project.
  await Firebase.initializeApp(
    options: _useEmulator
        ? options.copyWith(projectId: _emulatorProjectId)
        : options,
  );

  final crashlytics = FirebaseCrashlytics.instance;
  FlutterError.onError = (details) {
    unawaited(crashlytics.recordFlutterFatalError(details));
    if (kDebugMode) FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    unawaited(crashlytics.recordError(error, stack, fatal: true));
    return true;
  };

  final auth = FirebaseAuth.instance;
  final firestore = FirebaseFirestore.instance;
  if (_useEmulator) {
    await auth.useAuthEmulator(_emulatorHost, 9099);
    firestore.useFirestoreEmulator(_emulatorHost, 8080);
  }

  final crashReporter = FirebaseCrashReporter(crashlytics);
  final appStatusRepository = RemoteConfigAppStatusRepository(
    remoteConfig: FirebaseRemoteConfig.instance,
    crashReporter: crashReporter,
    isProd: config.isProd,
  );

  // Independent platform work runs concurrently; none of it hits the network.
  final (preferences, store, packageInfo, _, _) = await (
    AppPreferences.create(),
    JsonStore.create(),
    PackageInfo.fromPlatform(),
    _useEmulator
        ? Future<void>.value()
        : activateAppCheck(FirebaseAppCheck.instance, config.flavor),
    appStatusRepository.initialize(),
  ).wait;

  registerDependencies(
    config: config,
    appInfo: AppInfo(
      version: packageInfo.version,
      buildNumber: packageInfo.buildNumber,
    ),
    preferences: preferences,
    store: store,
    crashReporter: crashReporter,
    analytics: FirebaseAnalyticsService(FirebaseAnalytics.instance),
    auth: auth,
    firestore: firestore,
    appStatusRepository: appStatusRepository,
  );

  runApp(const GroceryApp());
}

/// Shown instead of the app when build configuration is missing, so a
/// misconfigured build fails loudly instead of calling the wrong backend.
class _ConfigErrorApp extends StatelessWidget {
  const _ConfigErrorApp({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Center(child: SelectableText(message)),
          ),
        ),
      ),
    );
  }
}
