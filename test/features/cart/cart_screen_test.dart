import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
    expect(find.text('EGP 44.98'), findsOneWidget); // subtotal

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

  testWidgets('checkout explains it is not available yet', (tester) async {
    final app = newApp();
    app.carts.seed('alice', [cartItem('a')]);
    await app.pump(tester, const CartScreen());
    await app.signIn(tester);
    await tester.pump();

    await tester.tap(find.widgetWithText(FilledButton, l10nEn.checkout));
    // Image placeholders shimmer forever offline, so never pumpAndSettle.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(l10nEn.checkoutUnavailableTitle), findsOneWidget);
  });

  testWidgets('Arabic cart is right-to-left and formatted in EGP', (
    tester,
  ) async {
    final app = newApp();
    app.carts.seed('alice', [cartItem('a', priceMinor: 2500)]);
    await app.pump(tester, const CartScreen(), locale: const Locale('ar'));
    await app.signIn(tester);
    await tester.pump();
    expect(find.text(l10nAr.subtotal), findsOneWidget);
    expect(find.textContaining('ج.م.'), findsWidgets);
    expect(
      Directionality.of(tester.element(find.text(l10nAr.subtotal))),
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
