import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/observability/crash_reporter.dart';

/// The single place where low-level exceptions become [Failure]s.
///
/// Unexpected failures (server errors, unknown exceptions) are forwarded to
/// the [CrashReporter] as non-fatals so they are visible in production.
class FailureMapper {
  const FailureMapper(this._reporter);

  final CrashReporter _reporter;

  /// Runs [body] and converts any thrown error into an [Err].
  Future<Result<T>> guard<T>(
    Future<T> Function() body, {
    String? reason,
  }) async {
    try {
      return Success(await body());
    } on Object catch (error, stackTrace) {
      return Err(map(error, stackTrace, reason: reason));
    }
  }

  /// Converts errors emitted by [stream] into [Failure]s.
  Stream<T> mapErrors<T>(Stream<T> stream, {String? reason}) {
    return stream.transform(
      StreamTransformer<T, T>.fromHandlers(
        handleError: (error, stackTrace, sink) =>
            sink.addError(map(error, stackTrace, reason: reason), stackTrace),
      ),
    );
  }

  Failure map(Object error, StackTrace stackTrace, {String? reason}) {
    final failure = _toFailure(error);
    if (failure is UnknownFailure || failure is ServerFailure) {
      unawaited(_reporter.recordError(error, stackTrace, reason: reason));
    }
    return failure;
  }

  static Failure _toFailure(Object error) {
    return switch (error) {
      final Failure failure => failure,
      final DioException e => _fromDio(e),
      final FirebaseAuthException e => _fromAuthCode(e.code),
      final FirebaseException e => _fromFirebaseCode(e.code),
      SocketException() => const NetworkFailure(),
      TimeoutException() => const TimeoutFailure(),
      // A payload that does not match the expected shape.
      FormatException() || TypeError() => const ServerFailure(),
      _ => const UnknownFailure(),
    };
  }

  static Failure _fromDio(DioException e) {
    return switch (e.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.transformTimeout => const TimeoutFailure(),
      DioExceptionType.connectionError => const NetworkFailure(),
      DioExceptionType.cancel => const CancelledFailure(),
      DioExceptionType.badResponse => switch (e.response?.statusCode) {
        401 || 403 => const PermissionFailure(),
        404 => const NotFoundFailure(),
        final code => ServerFailure(statusCode: code),
      },
      DioExceptionType.badCertificate => const ServerFailure(),
      DioExceptionType.unknown =>
        e.error is SocketException
            ? const NetworkFailure()
            : _toFailure(e.error ?? e),
    };
  }

  static Failure _fromAuthCode(String code) {
    final mapped = switch (code) {
      'invalid-credential' ||
      'invalid-login-credentials' ||
      'wrong-password' ||
      'user-not-found' => AuthFailureCode.invalidCredentials,
      'email-already-in-use' => AuthFailureCode.emailAlreadyInUse,
      'invalid-email' => AuthFailureCode.invalidEmail,
      'weak-password' ||
      'password-does-not-meet-requirements' => AuthFailureCode.weakPassword,
      'user-disabled' => AuthFailureCode.userDisabled,
      'too-many-requests' => AuthFailureCode.tooManyRequests,
      'operation-not-allowed' => AuthFailureCode.operationNotAllowed,
      'requires-recent-login' => AuthFailureCode.requiresRecentLogin,
      'user-token-expired' ||
      'invalid-user-token' ||
      'user-mismatch' => AuthFailureCode.sessionExpired,
      'network-request-failed' => null,
      _ => AuthFailureCode.unknown,
    };
    return mapped == null ? const NetworkFailure() : AuthFailure(mapped);
  }

  static Failure _fromFirebaseCode(String code) {
    return switch (code) {
      'permission-denied' => const PermissionFailure(),
      'unauthenticated' => const AuthFailure(AuthFailureCode.sessionExpired),
      'unavailable' => const NetworkFailure(),
      'deadline-exceeded' => const TimeoutFailure(),
      'not-found' => const NotFoundFailure(),
      'cancelled' => const CancelledFailure(),
      _ => const UnknownFailure(),
    };
  }
}
