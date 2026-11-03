import 'dart:async';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:grocery_app/core/observability/crash_reporter.dart';
import 'package:grocery_app/features/app_status/domain/app_status_config.dart';

/// Remote Config parameters (create them in the Firebase console, see
/// docs/HUMAN_ACTIONS.md):
///
/// | key                     | type    | default |
/// |-------------------------|---------|---------|
/// | `min_supported_build`   | number  | 0       |
/// | `maintenance_mode`      | boolean | false   |
/// | `store_url_android`     | string  | ""      |
/// | `store_url_ios`         | string  | ""      |
class RemoteConfigAppStatusRepository implements AppStatusRepository {
  RemoteConfigAppStatusRepository({
    required FirebaseRemoteConfig remoteConfig,
    required CrashReporter crashReporter,
    required bool isProd,
  }) : _remoteConfig = remoteConfig,
       _crashReporter = crashReporter,
       _isProd = isProd;

  final FirebaseRemoteConfig _remoteConfig;
  final CrashReporter _crashReporter;
  final bool _isProd;

  static const _minBuildKey = 'min_supported_build';
  static const _maintenanceKey = 'maintenance_mode';
  static const _storeAndroidKey = 'store_url_android';
  static const _storeIosKey = 'store_url_ios';

  @override
  Future<void> initialize() async {
    try {
      await _remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: _isProd
              ? const Duration(hours: 1)
              : const Duration(minutes: 5),
        ),
      );
      await _remoteConfig.setDefaults(const {
        _minBuildKey: 0,
        _maintenanceKey: false,
        _storeAndroidKey: '',
        _storeIosKey: '',
      });
    } on Object catch (error, stackTrace) {
      await _crashReporter.recordError(
        error,
        stackTrace,
        reason: 'remote config init',
      );
    }
  }

  @override
  AppStatusConfig get current {
    try {
      final storeKey = defaultTargetPlatform == TargetPlatform.iOS
          ? _storeIosKey
          : _storeAndroidKey;
      final store = _remoteConfig.getString(storeKey);
      final storeUri = Uri.tryParse(store);
      return AppStatusConfig(
        minSupportedBuild: _remoteConfig.getInt(_minBuildKey),
        maintenanceMode: _remoteConfig.getBool(_maintenanceKey),
        storeUrl: storeUri != null && storeUri.scheme == 'https'
            ? storeUri
            : null,
      );
    } on Object {
      // Fail open: never lock users out because config can't be read.
      return const AppStatusConfig();
    }
  }

  @override
  Stream<AppStatusConfig> watch() {
    late final StreamController<AppStatusConfig> controller;
    StreamSubscription<RemoteConfigUpdate>? updates;

    Future<void> activateAndEmit(Future<bool> Function() load) async {
      try {
        await load();
        if (!controller.isClosed) controller.add(current);
      } on Object catch (error) {
        // Offline or throttled: keep the last activated values. Expected
        // often (no network), so it is not reported as an error.
        if (kDebugMode) debugPrint('Remote Config fetch skipped: $error');
      }
    }

    controller = StreamController<AppStatusConfig>(
      onListen: () {
        unawaited(activateAndEmit(_remoteConfig.fetchAndActivate));
        updates = _remoteConfig.onConfigUpdated.listen(
          (_) => unawaited(activateAndEmit(_remoteConfig.activate)),
          onError: (Object _) {},
        );
      },
      onCancel: () async {
        await updates?.cancel();
        await controller.close();
      },
    );
    return controller.stream;
  }
}
