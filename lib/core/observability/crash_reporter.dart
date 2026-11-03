import 'package:flutter/foundation.dart';

/// Abstraction over crash reporting so domain/data code never depends on a
/// concrete SDK and tests can assert on reported errors.
abstract interface class CrashReporter {
  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    bool fatal = false,
    String? reason,
  });

  Future<void> setUserId(String? userId);

  Future<void> setCollectionEnabled({required bool enabled});
}

/// Used in tests and before consent; prints in debug builds only.
class DebugCrashReporter implements CrashReporter {
  const DebugCrashReporter();

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    bool fatal = false,
    String? reason,
  }) async {
    if (kDebugMode) {
      debugPrint(
        '[CrashReporter] ${fatal ? 'FATAL' : 'non-fatal'} '
        '${reason ?? ''}: $error',
      );
    }
  }

  @override
  Future<void> setUserId(String? userId) async {}

  @override
  Future<void> setCollectionEnabled({required bool enabled}) async {}
}
