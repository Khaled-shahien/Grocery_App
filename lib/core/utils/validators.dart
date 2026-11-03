import 'package:grocery_app/l10n/gen/app_localizations.dart';

/// Form validators returning localized messages (null when valid).
///
/// Passwords are validated exactly as typed: they are never trimmed, so
/// what the user enters is what Firebase receives (audit M-09).
abstract final class Validators {
  static const minPasswordLength = 8;
  static const maxNameLength = 50;

  static final _email = RegExp(
    r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?)*\.[A-Za-z]{2,}$",
  );
  static final _letter = RegExp(r'\p{L}', unicode: true);
  static final _digit = RegExp(r'\p{Nd}', unicode: true);

  static String? email(String? value, AppLocalizations l10n) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return l10n.validationEmailRequired;
    if (email.length > 254 || !_email.hasMatch(email)) {
      return l10n.validationEmailInvalid;
    }
    return null;
  }

  /// Sign-in: only presence is checked, so legacy accounts with shorter
  /// passwords (the old minimum was 7) can still sign in.
  static String? existingPassword(String? value, AppLocalizations l10n) {
    if (value == null || value.isEmpty) return l10n.validationPasswordRequired;
    return null;
  }

  /// Sign-up: at least 8 characters including a letter and a digit.
  static String? newPassword(String? value, AppLocalizations l10n) {
    if (value == null || value.isEmpty) return l10n.validationPasswordRequired;
    if (value.length < minPasswordLength) {
      return l10n.validationPasswordTooShort;
    }
    if (!_letter.hasMatch(value) || !_digit.hasMatch(value)) {
      return l10n.validationPasswordWeak;
    }
    return null;
  }

  static String? firstName(String? value, AppLocalizations l10n) =>
      _name(value, l10n, l10n.validationFirstNameRequired);

  static String? lastName(String? value, AppLocalizations l10n) =>
      _name(value, l10n, l10n.validationLastNameRequired);

  static String? _name(String? value, AppLocalizations l10n, String required) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return required;
    if (name.length > maxNameLength) return l10n.validationNameTooLong;
    return null;
  }
}
