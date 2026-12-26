@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/error/failure.dart';
import 'package:grocery_app/core/money/money.dart';
import 'package:grocery_app/core/widgets/price_text.dart';
import 'package:grocery_app/core/widgets/quantity_stepper.dart';
import 'package:grocery_app/core/widgets/state_views.dart';
import 'package:grocery_app/features/catalog/presentation/widgets/product_card.dart';

import '../helpers/app_harness.dart';
import '../helpers/builders.dart';

/// Golden matrix for the core reusable widgets: light/dark × LTR/RTL.
///
/// Regenerate with `flutter test --update-goldens --tags golden`.
void main() {
  const variants = [
    ('light_en', ThemeMode.light, Locale('en')),
    ('dark_en', ThemeMode.dark, Locale('en')),
    ('light_ar', ThemeMode.light, Locale('ar')),
    ('dark_ar', ThemeMode.dark, Locale('ar')),
  ];

  Future<void> golden(
    WidgetTester tester,
    String name,
    Widget child, {
    Size size = const Size(360, 240),
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final (variant, mode, locale) in variants) {
      // Starts from an empty tree: a changed theme is animated, and the picture
      // would show buttons whose text is still fading in.
      await tester.pumpWidget(const SizedBox());
      final app = AppHarness();
      addTearDown(app.dispose);
      await app.pump(
        tester,
        Scaffold(
          body: Padding(padding: const EdgeInsets.all(16), child: child),
        ),
        themeMode: mode,
        locale: locale,
      );
      await app.signIn(tester);
      await tester.pump(const Duration(milliseconds: 300));
      await expectLater(
        find.byType(Scaffold).first,
        matchesGoldenFile('goldens/${name}_$variant.png'),
      );
    }
  }

  testWidgets('ProductCard', (tester) async {
    await golden(
      tester,
      'product_card',
      Center(
        child: SizedBox(
          width: 180,
          height: 300,
          child: ProductCard(
            product: product(
              'p1',
              name: 'تفاح أحمر',
              nameEn: 'Red apple',
              priceMinor: 2500,
              oldPriceMinor: 3000,
              rating: 4.5,
            ),
          ),
        ),
      ),
      size: const Size(360, 340),
    );
  });

  testWidgets('PriceText and QuantityStepper', (tester) async {
    await golden(
      tester,
      'price_and_stepper',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PriceText(
            price: Money(1999),
            oldPrice: Money(2500),
            unit: 'kg',
            axis: Axis.horizontal,
          ),
          const SizedBox(height: 16),
          QuantityStepper(
            quantity: 3,
            itemName: 'Apple',
            onChanged: (_) {},
            onRemove: () {},
          ),
          const SizedBox(height: 16),
          QuantityStepper(
            quantity: 1,
            itemName: 'Apple',
            onChanged: (_) {},
            onRemove: () {},
          ),
        ],
      ),
    );
  });

  testWidgets('EmptyView and ErrorView', (tester) async {
    await golden(
      tester,
      'state_views',
      Column(
        children: [
          Expanded(
            child: EmptyView(
              icon: Icons.shopping_bag_outlined,
              title: 'Your cart is empty',
              action: FilledButton(onPressed: () {}, child: const Text('Go')),
            ),
          ),
          Expanded(
            child: ErrorView(failure: const NetworkFailure(), onRetry: () {}),
          ),
        ],
      ),
      size: const Size(360, 640),
    );
  });
}
