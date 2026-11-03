import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/observability/analytics.dart';
import 'package:grocery_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:grocery_app/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:grocery_app/features/auth/presentation/screens/sign_up_screen.dart';

import '../../helpers/fake_repositories.dart';
import '../../helpers/l10n.dart';

void main() {
  late FakeAuthRepository auth;

  setUp(() => auth = FakeAuthRepository());
  tearDown(() => auth.dispose());

  Future<void> pump(WidgetTester tester, Widget screen, {Locale? locale}) {
    return tester.pumpApp(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AuthRepository>.value(value: auth),
          RepositoryProvider<AnalyticsService>.value(
            value: const NoopAnalyticsService(),
          ),
        ],
        child: screen,
      ),
      locale: locale ?? const Locale('en'),
    );
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  group('SignInScreen', () {
    testWidgets('shows inline validation and does not submit', (tester) async {
      await pump(tester, const SignInScreen());
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pump();

      expect(find.text(l10nEn.validationEmailRequired), findsOneWidget);
      expect(find.text(l10nEn.validationPasswordRequired), findsOneWidget);
      expect(auth.signInCalls, 0);
    });

    testWidgets('rejects a malformed email', (tester) async {
      await pump(tester, const SignInScreen());
      await tester.enterText(field('Email'), 'not-an-email');
      await tester.enterText(field('Password'), 'secret123');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pump();
      expect(find.text(l10nEn.validationEmailInvalid), findsOneWidget);
      expect(auth.signInCalls, 0);
    });

    testWidgets('submits the exact password and shows a localized error', (
      tester,
    ) async {
      auth.nextFailure = const AuthFailure(AuthFailureCode.invalidCredentials);
      await pump(tester, const SignInScreen());
      await tester.enterText(field('Email'), ' user@example.com ');
      await tester.enterText(field('Password'), ' pass word ');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();

      expect(auth.signInCalls, 1);
      expect(find.text(l10nEn.authErrorInvalidCredentials), findsOneWidget);
    });

    testWidgets('password visibility can be toggled', (tester) async {
      await pump(tester, const SignInScreen());
      EditableText password() => tester.widget<EditableText>(
        find.descendant(
          of: field('Password'),
          matching: find.byType(EditableText),
        ),
      );
      expect(password().obscureText, isTrue);
      await tester.tap(find.byTooltip(l10nEn.showPassword));
      await tester.pump();
      expect(password().obscureText, isFalse);
    });

    testWidgets('renders in Arabic, right-to-left', (tester) async {
      await pump(tester, const SignInScreen(), locale: const Locale('ar'));
      expect(find.text(l10nAr.signInTitle), findsOneWidget);
      final direction = Directionality.of(
        tester.element(find.text(l10nAr.signInTitle)),
      );
      expect(direction, TextDirection.rtl);
    });

    testWidgets('no overflow at 200% text size', (tester) async {
      await tester.pumpApp(
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider<AuthRepository>.value(value: auth),
            RepositoryProvider<AnalyticsService>.value(
              value: const NoopAnalyticsService(),
            ),
          ],
          child: const SignInScreen(),
        ),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('SignUpScreen', () {
    testWidgets('enforces the new-password policy', (tester) async {
      await pump(tester, const SignUpScreen());
      await tester.enterText(field('First name'), 'Sara');
      await tester.enterText(field('Last name'), 'Ali');
      await tester.enterText(field('Email'), 'sara@example.com');
      await tester.enterText(field('Password'), 'abcdefgh');
      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
      await tester.pump();
      expect(find.text(l10nEn.validationPasswordWeak), findsOneWidget);
      expect(auth.signUpCalls, 0);
    });

    testWidgets('requires names', (tester) async {
      await pump(tester, const SignUpScreen());
      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
      await tester.pump();
      expect(find.text(l10nEn.validationFirstNameRequired), findsOneWidget);
      expect(find.text(l10nEn.validationLastNameRequired), findsOneWidget);
    });
  });
}
