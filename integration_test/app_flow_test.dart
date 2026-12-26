// End-to-end flow against the Firebase Emulator Suite.
//
// 1. firebase emulators:start --only auth,firestore --project demo-grocery
// 2. flutter test integration_test --flavor dev \
//      --dart-define-from-file=config/dev.json \
//      --dart-define=USE_FIREBASE_EMULATOR=true
//
// Products come from the demo API (network required).
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/app/bootstrap.dart';
import 'package:grocery_app/l10n/gen/app_localizations_en.dart';
import 'package:integration_test/integration_test.dart';

final l10n = AppLocalizationsEn();

/// Pumps until [finder] matches or [timeout] elapses (network + emulator).
Future<void> pumpUntil(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 250));
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure('Timed out waiting for $finder');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('guest -> cart -> sign up -> list -> favorites -> sign out', (
    tester,
  ) async {
    final email = 'e2e${Random().nextInt(1 << 31)}@example.com';
    // bootstrap() installs the app's crash handlers; give the test
    // framework its own handler back so failures are reported normally.
    final testErrorHandler = FlutterError.onError;
    await bootstrap();
    FlutterError.onError = testErrorHandler;

    // Onboarding (first launch) -> straight into the app, without an account.
    await pumpUntil(tester, find.text(l10n.onboardingSkip));
    await tester.tap(find.text(l10n.onboardingSkip));
    await pumpUntil(tester, find.text(l10n.consentDeny));
    await tester.tap(find.text(l10n.consentDeny));

    // Add the first deal to the cart and favorite it.
    final addButton = find.text(l10n.add);
    await pumpUntil(tester, addButton);
    await tester.ensureVisible(addButton.first);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(addButton.first);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byIcon(Icons.favorite_border).first);
    await tester.pump(const Duration(seconds: 1));

    // Create an account from the profile.
    await tester.tap(find.text(l10n.navProfile));
    await pumpUntil(tester, find.text(l10n.guestTitle));
    await tester.tap(find.text(l10n.createAccountLink));
    await pumpUntil(tester, find.text(l10n.signUpTitle));

    Finder field(String label) => find.widgetWithText(TextFormField, label);
    await tester.enterText(field(l10n.firstNameLabel), 'Test');
    await tester.enterText(field(l10n.lastNameLabel), 'User');
    await tester.enterText(field(l10n.emailLabel), email);
    await tester.enterText(field(l10n.passwordLabel), 'abcd1234');
    await tester.tap(find.widgetWithText(FilledButton, l10n.signUpButton));

    // Welcome -> home.
    await pumpUntil(tester, find.text(l10n.startShopping));
    expect(find.text(l10n.welcomeTitle('Test')), findsOneWidget);
    await tester.tap(find.text(l10n.startShopping));

    // The product that was added without an account is in the new one.
    await pumpUntil(tester, find.text(l10n.navCart));
    await tester.tap(find.text(l10n.navCart));
    await pumpUntil(tester, find.text(l10n.cartPicked(0, 1)));
    await tester.tap(find.byType(Checkbox));
    await pumpUntil(tester, find.text(l10n.cartAllPicked));

    // Favorites tab shows the product.
    await tester.tap(find.text(l10n.navFavorites));
    await pumpUntil(tester, find.byIcon(Icons.favorite_rounded));

    // Sign out -> the same page, without the account.
    await tester.tap(find.text(l10n.navProfile));
    await pumpUntil(tester, find.text(l10n.settingsSection));
    // "Sign out" is below the fold of a lazily built list.
    await tester.scrollUntilVisible(
      find.text(l10n.signOut),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text(l10n.signOut));
    await pumpUntil(tester, find.widgetWithText(FilledButton, l10n.signOut));
    await tester.tap(find.widgetWithText(FilledButton, l10n.signOut));
    await pumpUntil(tester, find.text(l10n.guestTitle));
    await tester.tap(find.text(l10n.navCart));
    await pumpUntil(tester, find.text(l10n.cartEmptyTitle));
  });
}
