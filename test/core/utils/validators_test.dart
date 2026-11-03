import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/utils/validators.dart';

import '../../helpers/l10n.dart';

void main() {
  final l10n = l10nEn;

  group('email', () {
    test('requires a value', () {
      expect(Validators.email(null, l10n), l10n.validationEmailRequired);
      expect(Validators.email('   ', l10n), l10n.validationEmailRequired);
    });

    test('accepts common valid addresses (trimmed)', () {
      for (final email in [
        'a@b.co',
        'first.last+tag@example.com',
        ' user@sub.domain.eg ',
        "o'brien@example.org",
      ]) {
        expect(Validators.email(email, l10n), isNull, reason: email);
      }
    });

    test('rejects malformed addresses', () {
      for (final email in [
        'plainaddress',
        '@example.com',
        'user@',
        'user@example',
        'user@exa mple.com',
        'user@-example.com',
        '${'a' * 250}@b.com',
      ]) {
        expect(
          Validators.email(email, l10n),
          l10n.validationEmailInvalid,
          reason: email,
        );
      }
    });
  });

  group('existingPassword', () {
    test('only checks presence (legacy short passwords still sign in)', () {
      expect(
        Validators.existingPassword('', l10n),
        l10n.validationPasswordRequired,
      );
      expect(Validators.existingPassword('1234567', l10n), isNull);
    });
  });

  group('newPassword', () {
    test('enforces length, a letter and a digit', () {
      expect(Validators.newPassword('', l10n), l10n.validationPasswordRequired);
      expect(
        Validators.newPassword('abc123', l10n),
        l10n.validationPasswordTooShort,
      );
      expect(
        Validators.newPassword('abcdefgh', l10n),
        l10n.validationPasswordWeak,
      );
      expect(
        Validators.newPassword('12345678', l10n),
        l10n.validationPasswordWeak,
      );
      expect(Validators.newPassword('abcd1234', l10n), isNull);
    });

    test('counts Arabic letters and digits', () {
      expect(Validators.newPassword('كلمةسر١٢٣', l10n), isNull);
    });

    test('does not trim (spaces are part of the password)', () {
      expect(Validators.newPassword(' abc1234 ', l10n), isNull);
    });
  });

  group('names', () {
    test('required and max 50 characters', () {
      expect(Validators.firstName(' ', l10n), l10n.validationFirstNameRequired);
      expect(Validators.lastName('', l10n), l10n.validationLastNameRequired);
      expect(Validators.firstName('a' * 51, l10n), l10n.validationNameTooLong);
      expect(Validators.firstName('خالد', l10n), isNull);
    });
  });
}
