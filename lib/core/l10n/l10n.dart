import 'package:flutter/widgets.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/l10n/gen/app_localizations.dart';

export 'package:grocery_app/l10n/gen/app_localizations.dart';

extension L10nContextX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  /// Language code of the active locale, e.g. `en` or `ar`.
  String get languageCode => Localizations.localeOf(this).languageCode;
}

extension FailureMessageX on Failure {
  /// The only place a [Failure] becomes user-facing text.
  String message(AppLocalizations l10n) {
    return switch (this) {
      NetworkFailure() => l10n.errorNetwork,
      TimeoutFailure() => l10n.errorTimeout,
      ServerFailure() => l10n.errorServer,
      PermissionFailure() => l10n.errorPermission,
      NotFoundFailure() => l10n.errorNotFound,
      CancelledFailure() || UnknownFailure() => l10n.errorUnknown,
      AuthFailure(:final code) => switch (code) {
        AuthFailureCode.invalidCredentials => l10n.authErrorInvalidCredentials,
        AuthFailureCode.emailAlreadyInUse => l10n.authErrorEmailInUse,
        AuthFailureCode.invalidEmail => l10n.authErrorInvalidEmail,
        AuthFailureCode.weakPassword => l10n.authErrorWeakPassword,
        AuthFailureCode.userDisabled => l10n.authErrorUserDisabled,
        AuthFailureCode.tooManyRequests => l10n.authErrorTooManyRequests,
        AuthFailureCode.operationNotAllowed =>
          l10n.authErrorOperationNotAllowed,
        AuthFailureCode.requiresRecentLogin =>
          l10n.authErrorRequiresRecentLogin,
        AuthFailureCode.sessionExpired => l10n.authErrorSessionExpired,
        AuthFailureCode.unknown => l10n.errorUnknown,
      },
    };
  }
}
