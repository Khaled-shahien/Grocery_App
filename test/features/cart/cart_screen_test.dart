import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/features/cart/presentation/screens/cart_screen.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/builders.dart';
import '../../helpers/l10n.dart';

void main() {
  // Built inside each test so its streams live in the fake-async zone.
  AppHarness newApp() {
    final app = AppHarness();
    addTearDown(app.dispose);
    return app;
  }

  testWidgets('empty cart shows the empty state with a call to action', (
    tester,
  ) async {
    final app = newApp();
    await app.pump(tester, const CartScreen());
    await app.signIn(tester);
    expect(find.text(l10nEn.cartEmptyTitle), findsOneWidget);
    expect(find.text(l10nEn.browseProducts), findsOneWidget);
  });

  testWidgets('lists items with exact EGP totals and updates quantities', (
    tester,
  ) async {
    final app = newApp();
    app.carts.seed('alice', [
      cartItem('a', quantity: 2, priceMinor: 1999),
      cartItem('b', priceMinor: 500),
    ]);
    await app.pump(tester, const CartScreen());
    await app.signIn(tester);
    await tester.pump();

    expect(find.text('EGP 39.98'), findsOneWidget); // line total a
    expect(find.text('EGP 44.98'), findsOneWidget); // total

    await tester.tap(find.byTooltip(l10nEn.increaseQuantity('منتج b')));
    await tester.pump();
    await tester.pump();
    expect(app.carts.itemsOf('alice').last.quantity, 2);
    expect(find.text('EGP 49.98'), findsOneWidget);
  });

  testWidgets('removing at quantity 1 offers undo', (tester) async {
    final app = newApp();
    app.carts.seed('alice', [cartItem('a')]);
    await app.pump(tester, const CartScreen());
    await app.signIn(tester);
    await tester.pump();

    await tester.tap(find.byTooltip(l10nEn.removeItem('منتج a')));
    await tester.pump();
    // Let the snackbar finish sliding in before tapping its action.
    await tester.pump(const Duration(milliseconds: 750));
    expect(find.text(l10nEn.removedFromCart('منتج a')), findsOneWidget);

    await tester.tap(find.text(l10nEn.undo));
    await tester.pump();
    await tester.pump();
    expect(app.carts.itemsOf('alice').single.productId, 'a');
  });

  testWidgets('says when products still wait for the account', (tester) async {
    final app = newApp();
    await app.pump(tester, const CartScreen());
    await app.asGuest(tester);
    app.cart.add(product('a'));
    app.carts.failWrites = const NetworkFailure();
    await app.signIn(tester);
    await tester.pump();
    expect(find.text(l10nEn.cartWaiting(1)), findsOneWidget);
    expect(find.text(l10nEn.cartEmptyTitle), findsOneWidget);

    app.carts.failWrites = null;
    await tester.tap(find.text(l10nEn.retry));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(find.text(l10nEn.cartWaiting(1)), findsNothing);
    expect(app.carts.itemsOf('alice').single.productId, 'a');
    expect(find.text(l10nEn.cartEmptyTitle), findsNothing);
  });

  testWidgets('ticking moves a product to the basket and back', (tester) async {
    final app = newApp();
    await app.pump(tester, const CartScreen());
    await app.asGuest(tester);
    app.cart
      ..add(product('a'))
      ..add(product('b'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(l10nEn.cartPicked(0, 2)), findsOneWidget);
    expect(find.text(l10nEn.cartFinish), findsNothing);

    await tester.tap(find.bySemanticsLabel(l10nEn.tickItem('منتج a')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(l10nEn.cartInBasket), findsOneWidget);
    expect(find.text(l10nEn.cartPicked(1, 2)), findsOneWidget);

    await tester.tap(find.text(l10nEn.shareListLine('منتج a', 1)));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(l10nEn.cartInBasket), findsNothing);
  });

  testWidgets('finishing clears the basket and can be undone', (tester) async {
    final app = newApp();
    await app.pump(tester, const CartScreen());
    await app.asGuest(tester);
    app.cart
      ..add(product('a'))
      ..toggleTicked('a');
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(l10nEn.cartAllPicked), findsOneWidget);

    await tester.tap(find.text(l10nEn.cartFinish));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    expect(find.text(l10nEn.cartEmptyTitle), findsOneWidget);
    await tester.tap(find.text(l10nEn.undo));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(l10nEn.cartAllPicked), findsOneWidget);
  });

  testWidgets('shares what is still missing, with current prices', (
    tester,
  ) async {
    final app = newApp();
    app.catalogStore.result = Success(
      catalog({
        'fruits': [product('a', nameEn: 'Apples', priceMinor: 3000)],
        'dairy': [product('m', nameEn: 'Milk', categoryId: 'dairy')],
      }),
    );
    await app.pump(tester, const CartScreen());
    await app.asGuest(tester);
    await app.catalog.ensureLoaded();
    app.cart
      ..add(product('m', nameEn: 'Milk', categoryId: 'dairy'))
      ..add(product('a', nameEn: 'Apples', priceMinor: 2000))
      ..add(product('x', nameEn: 'Old thing'))
      ..toggleTicked('m');
    await tester.pump(const Duration(milliseconds: 400));
    // The price went up from 20 since the product was added.
    expect(find.text(l10nEn.priceWentUp('EGP 20')), findsOneWidget);

    await tester.tap(find.byTooltip(l10nEn.shareList));
    expect(
      app.sharer.texts.single,
      'Your shopping list\n'
      '\n'
      '${l10nEn.categoryFruits}\n'
      '- Apples × 1\n'
      '\n'
      '${l10nEn.categoryOther}\n'
      '- Old thing × 1\n'
      '\n'
      'Total: about EGP 55',
    );
  });

  testWidgets('Arabic cart is right-to-left and formatted in EGP', (
    tester,
  ) async {
    final app = newApp();
    app.carts.seed('alice', [cartItem('a', priceMinor: 2500)]);
    await app.pump(tester, const CartScreen(), locale: const Locale('ar'));
    await app.signIn(tester);
    await tester.pump();
    expect(find.text(l10nAr.total), findsOneWidget);
    expect(find.textContaining('ج.م.'), findsWidgets);
    expect(
      Directionality.of(tester.element(find.text(l10nAr.total))),
      TextDirection.rtl,
    );
  });

  testWidgets('no overflow at 200% text with long names', (tester) async {
    final app = newApp();
    app.carts.seed('alice', [cartItem('a', quantity: 99, priceMinor: 999999)]);
    await app.pump(tester, const CartScreen(), textScale: 2);
    await app.signIn(tester);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
