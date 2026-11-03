import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/error/failure_mapper.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/l10n/l10n.dart';

import '../../helpers/fakes.dart';
import '../../helpers/l10n.dart';

void main() {
  late RecordingCrashReporter reporter;
  late FailureMapper mapper;

  setUp(() {
    reporter = RecordingCrashReporter();
    mapper = FailureMapper(reporter);
  });

  Failure map(Object error) => mapper.map(error, StackTrace.empty);

  DioException dio(DioExceptionType type, {int? status, Object? error}) {
    final options = RequestOptions(path: '/x');
    return DioException(
      requestOptions: options,
      type: type,
      error: error,
      response: status == null
          ? null
          : Response<void>(requestOptions: options, statusCode: status),
    );
  }

  group('Dio errors', () {
    test('timeouts', () {
      for (final type in [
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
        DioExceptionType.transformTimeout,
      ]) {
        expect(map(dio(type)), const TimeoutFailure());
      }
    });

    test('connectivity', () {
      expect(
        map(dio(DioExceptionType.connectionError)),
        const NetworkFailure(),
      );
      expect(
        map(dio(DioExceptionType.unknown, error: const SocketException('x'))),
        const NetworkFailure(),
      );
    });

    test('HTTP status codes', () {
      expect(
        map(dio(DioExceptionType.badResponse, status: 401)),
        const PermissionFailure(),
      );
      expect(
        map(dio(DioExceptionType.badResponse, status: 404)),
        const NotFoundFailure(),
      );
      expect(
        map(dio(DioExceptionType.badResponse, status: 503)),
        const ServerFailure(statusCode: 503),
      );
    });

    test('cancellation', () {
      expect(map(dio(DioExceptionType.cancel)), const CancelledFailure());
    });
  });

  group('Firebase errors', () {
    test('every documented auth code is mapped', () {
      const expected = {
        'invalid-credential': AuthFailureCode.invalidCredentials,
        'wrong-password': AuthFailureCode.invalidCredentials,
        'user-not-found': AuthFailureCode.invalidCredentials,
        'email-already-in-use': AuthFailureCode.emailAlreadyInUse,
        'invalid-email': AuthFailureCode.invalidEmail,
        'weak-password': AuthFailureCode.weakPassword,
        'user-disabled': AuthFailureCode.userDisabled,
        'too-many-requests': AuthFailureCode.tooManyRequests,
        'operation-not-allowed': AuthFailureCode.operationNotAllowed,
        'requires-recent-login': AuthFailureCode.requiresRecentLogin,
        'user-token-expired': AuthFailureCode.sessionExpired,
        'something-new': AuthFailureCode.unknown,
      };
      expected.forEach((code, failureCode) {
        expect(
          map(FirebaseAuthException(code: code)),
          AuthFailure(failureCode),
          reason: code,
        );
      });
      expect(
        map(FirebaseAuthException(code: 'network-request-failed')),
        const NetworkFailure(),
      );
    });

    test('firestore codes', () {
      FirebaseException fs(String code) =>
          FirebaseException(plugin: 'cloud_firestore', code: code);
      expect(map(fs('permission-denied')), const PermissionFailure());
      expect(map(fs('unavailable')), const NetworkFailure());
      expect(map(fs('deadline-exceeded')), const TimeoutFailure());
      expect(map(fs('not-found')), const NotFoundFailure());
      expect(
        map(fs('unauthenticated')),
        const AuthFailure(AuthFailureCode.sessionExpired),
      );
    });
  });

  test('malformed payloads become ServerFailure and are reported', () {
    expect(map(const FormatException('bad')), const ServerFailure());
    expect(reporter.errors, hasLength(1));
  });

  test('expected failures are not reported to crash reporting', () {
    map(dio(DioExceptionType.connectionError));
    map(FirebaseAuthException(code: 'wrong-password'));
    expect(reporter.errors, isEmpty);
  });

  test('unknown errors are reported', () {
    expect(map(StateError('boom')), const UnknownFailure());
    expect(reporter.errors, hasLength(1));
  });

  test('guard wraps success and failure', () async {
    expect(await mapper.guard(() async => 42), isA<Success<int>>());
    final result = await mapper.guard<int>(
      () => Future.error(TimeoutException('t')),
    );
    expect((result as Err<int>).failure, const TimeoutFailure());
  });

  test('mapErrors converts stream errors', () async {
    final stream = mapper.mapErrors(
      Stream<int>.error(FirebaseException(plugin: 'x', code: 'unavailable')),
    );
    await expectLater(stream, emitsError(const NetworkFailure()));
  });

  test('every failure has a localized message in both languages', () {
    final failures = <Failure>[
      const NetworkFailure(),
      const TimeoutFailure(),
      const ServerFailure(),
      const PermissionFailure(),
      const NotFoundFailure(),
      const CancelledFailure(),
      const UnknownFailure(),
      for (final code in AuthFailureCode.values) AuthFailure(code),
    ];
    for (final failure in failures) {
      expect(failure.message(l10nEn), isNotEmpty);
      expect(failure.message(l10nAr), isNotEmpty);
      expect(failure.message(l10nEn), isNot(contains('Exception')));
    }
  });
}
