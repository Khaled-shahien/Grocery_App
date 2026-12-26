import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:grocery_app/features/catalog/presentation/screens/product_details_screen.dart';
import 'package:grocery_app/features/catalog/presentation/widgets/product_card.dart';
import 'package:grocery_app/features/home/domain/entities/home_feed.dart';
import 'package:grocery_app/features/home/presentation/screens/home_screen.dart';
import 'package:grocery_app/features/profile/presentation/profile_screen.dart';

import '../helpers/builders.dart';
import '../helpers/fake_repositories.dart';
import '../helpers/l10n.dart';
import '../helpers/launch_app.dart';

void main() {
  Finder tab(String label) => find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(label),
  );

  testWidgets('from the first start to a list, without an account', (
    tester,
  ) async {
    final app = LaunchedApp();
    await app.start(tester);
    app.auth.emitUser(null);
    await tester.settle();

    expect(find.text(l10nEn.onboarding1Title), findsOneWidget);
    await tester.tapAndSettle(find.text(l10nEn.onboardingNext));
    await tester.tapAndSettle(find.text(l10nEn.startShopping));
    expect(find.byType(HomeScreen), findsOneWidget);
    await tester.tapAndSettle(find.text(l10nEn.consentDeny));

    await tester.tapAndSettle(
      find.bySemanticsLabel(l10nEn.addToCartSemantic('Fresh tomatoes')),
    );
    expect(app.phoneCart.guestCart.quantityOf('deal'), 1);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 900));
    await tester.settle();
    expect(find.text(l10nEn.yourListTitle), findsOneWidget);

    await tester.tapAndSettle(find.text(l10nEn.yourListTitle));
    expect(find.text('Fresh tomatoes'), findsOneWidget);
    expect(find.text(l10nEn.categoryVegetables), findsOneWidget);
  });

  testWidgets('"I have an account" opens sign-in above the app', (
    tester,
  ) async {
    final app = LaunchedApp();
    await app.start(tester);
    app.auth.emitUser(null);
    await tester.settle();
    await tester.tapAndSettle(find.text(l10nEn.onboardingNext));
    await tester.tapAndSettle(find.text(l10nEn.onboardingHaveAccount));
    expect(find.byType(SignInScreen), findsOneWidget);
    // The question about statistics waits for the next start.
    expect(find.text(l10nEn.consentTitle), findsNothing);

    await tester.tapAndSettle(find.text(l10nEn.continueAsGuest));
    expect(find.byType(SignInScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('signing in returns to the page and keeps the cart', (
    tester,
  ) async {
    final app = LaunchedApp();
    await app.startAsGuest(tester);
    await tester.tapAndSettle(
      find.bySemanticsLabel(l10nEn.addToCartSemantic('Fresh tomatoes')),
    );
    await tester.tapAndSettle(tab(l10nEn.navProfile));
    expect(find.text(l10nEn.guestTitle), findsOneWidget);
    expect(find.text(l10nEn.signOut), findsNothing);

    await tester.tapAndSettle(find.text(l10nEn.onboardingHaveAccount));
    await tester.enterText(
      find.widgetWithText(TextFormField, l10nEn.emailLabel),
      'alice@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, l10nEn.passwordLabel),
      'secret123',
    );
    await tester.tapAndSettle(
      find.widgetWithText(FilledButton, l10nEn.signInButton),
    );
    expect(find.byType(SignInScreen), findsNothing);
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text(l10nEn.guestTitle), findsNothing);
    expect(app.carts.itemsOf('alice').single.productId, 'deal');
    expect(find.text(l10nEn.cartMovedToAccount), findsOneWidget);
  });

  testWidgets('signing out leaves an empty phone behind', (tester) async {
    final app = LaunchedApp();
    app.carts.seed('alice', [cartItem('apple')]);
    await app.startAsGuest(tester);
    app.auth.emitUser(alice);
    await tester.settle();
    expect(find.text(l10nEn.yourListTitle), findsOneWidget);

    await tester.tapAndSettle(tab(l10nEn.navProfile));
    await tester.dragUntilVisible(
      find.text(l10nEn.signOut),
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.tapAndSettle(find.text(l10nEn.signOut));
    await tester.tapAndSettle(
      find.widgetWithText(FilledButton, l10nEn.signOut),
    );
    expect(find.text(l10nEn.signOut), findsNothing);
    await tester.tapAndSettle(tab(l10nEn.navCart));
    expect(find.text(l10nEn.cartEmptyTitle), findsOneWidget);
    expect(app.carts.itemsOf('alice'), hasLength(1));
  });

  testWidgets('a product that is on two tabs opens', (tester) async {
    final app = LaunchedApp();
    await app.startAsGuest(tester);
    await tester.tapAndSettle(
      find.byTooltip(l10nEn.addToFavorites('Fresh tomatoes')),
    );
    await tester.tapAndSettle(tab(l10nEn.navFavorites));
    expect(find.text('Fresh tomatoes'), findsOneWidget);
    await tester.tapAndSettle(tab(l10nEn.navHome));
    await tester.tap(find.text('Fresh tomatoes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);
    await tester.settle();
    expect(find.byType(ProductDetailsScreen), findsOneWidget);
  });

  testWidgets('a favorite shows the price of today', (tester) async {
    final app = LaunchedApp();
    app.phoneFavorites.favorites = [
      product('apple', nameEn: 'Red apples', priceMinor: 100),
    ];
    await app.startAsGuest(tester);
    await tester.tapAndSettle(tab(l10nEn.navFavorites));
    expect(find.text('EGP 25'), findsOneWidget);
    expect(find.text('EGP 1'), findsNothing);
  });

  testWidgets('offline: saved products stay, and the return catches up', (
    tester,
  ) async {
    final app = LaunchedApp();
    final fresh = app.catalogStore.result;
    app.catalogStore
      ..saved = catalog({
        'fruits': [product('apple', nameEn: 'Apples of yesterday')],
      })
      ..result = const Err(NetworkFailure());
    await app.startAsGuest(tester);
    await app.setOnline(tester, online: false);
    expect(find.text(l10nEn.offlineBannerSaved), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Apples of yesterday'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );

    app.catalogStore.result = fresh;
    await app.setOnline(tester, online: true);
    expect(find.text(l10nEn.offlineBannerSaved), findsNothing);
    expect(find.text('Apples of yesterday'), findsNothing);
  });

  testWidgets('a refresh that fails says so once', (tester) async {
    final app = LaunchedApp();
    await app.startAsGuest(tester);
    app.catalogStore.result = const Err(ServerFailure());
    app.homeStore.result = const Err(ServerFailure());
    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, 400),
      1200,
    );
    await tester.settle();
    await tester.settle();
    expect(find.text(l10nEn.refreshFailed), findsOneWidget);
    expect(find.text('Fresh tomatoes'), findsOneWidget);
  });

  testWidgets('one part that fails does not hide the others', (tester) async {
    final app = LaunchedApp();
    app.homeStore.result = const Err(ServerFailure());
    await app.startAsGuest(tester);
    expect(find.text(l10nEn.dealsLoadError), findsOneWidget);
    expect(find.text(l10nEn.categoryFruits), findsOneWidget);
  });

  testWidgets('a page leaves no room for the bar below it', (tester) async {
    tester.view.padding = const FakeViewPadding(top: 90, bottom: 72);
    addTearDown(tester.view.reset);
    final app = LaunchedApp();
    await app.startAsGuest(tester);
    EdgeInsets padding() =>
        MediaQuery.paddingOf(tester.element(find.byType(HomeScreen)));
    expect(padding(), const EdgeInsets.only(top: 30));

    // With the banner under the clock, not for the clock either.
    await app.setOnline(tester, online: false);
    expect(padding(), EdgeInsets.zero);
  });

  testWidgets('previews fill whole rows on every screen', (tester) async {
    addTearDown(tester.view.reset);
    for (final (width, count) in [(411.0, 4), (700.0, 6), (1000.0, 4)]) {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = Size(width, 3000);
      await tester.pumpWidget(const SizedBox());
      final app = LaunchedApp();
      app.homeStore.result = Success(
        HomeFeed(deals: [for (var i = 0; i < 6; i++) product('deal$i')]),
      );
      app.catalogStore.result = Success(catalog({}));
      await app.startAsGuest(tester);
      expect(find.byType(ProductCard), findsNWidgets(count), reason: '$width');
    }
  });
}
