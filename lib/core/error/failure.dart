import 'package:equatable/equatable.dart';

/// A typed, user-presentable description of why an operation failed.
///
/// Failures never carry raw exception text for display; the presentation
/// layer maps each subtype to a localized message (`core/l10n/l10n.dart`).
sealed class Failure extends Equatable implements Exception {
  const Failure();

  @override
  List<Object?> get props => const [];
}

/// The device is offline or the host could not be reached.
final class NetworkFailure extends Failure {
  const NetworkFailure();
}

/// The request took longer than the configured timeout.
final class TimeoutFailure extends Failure {
  const TimeoutFailure();
}

/// The backend answered with an error or an unreadable payload.
final class ServerFailure extends Failure {
  const ServerFailure({this.statusCode});

  final int? statusCode;

  @override
  List<Object?> get props => [statusCode];
}

/// The signed-in user is not allowed to perform the operation.
final class PermissionFailure extends Failure {
  const PermissionFailure();
}

/// The requested resource does not exist.
final class NotFoundFailure extends Failure {
  const NotFoundFailure();
}

/// The request was cancelled (e.g. the screen that started it was closed).
final class CancelledFailure extends Failure {
  const CancelledFailure();
}

/// An authentication-specific failure.
final class AuthFailure extends Failure {
  const AuthFailure(this.code);

  final AuthFailureCode code;

  @override
  List<Object?> get props => [code];
}

enum AuthFailureCode {
  invalidCredentials,
  emailAlreadyInUse,
  invalidEmail,
  weakPassword,
  userDisabled,
  tooManyRequests,
  operationNotAllowed,
  requiresRecentLogin,
  sessionExpired,
  unknown,
}

/// Anything not covered above. Always reported to crash reporting.
final class UnknownFailure extends Failure {
  const UnknownFailure();
}
