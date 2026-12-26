import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/money/money.dart';
import 'package:grocery_app/features/cart/domain/entities/cart.dart';
import 'package:grocery_app/features/cart/domain/entities/shopping_list.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';

import '../../helpers/builders.dart';

void main() {
  ShoppingList list(
    List<CartItem> items, {
    Set<String> ticked = const {},
    List<Product> products = const [],
  }) => ShoppingList.of(
    Cart(items),
    ticked: ticked,
    productOf: (id) => products.where((p) => p.id == id).firstOrNull,
  );

  test('follows the shop, not the order of adding', () {
    final result = list(
      [cartItem('bread'), cartItem('new'), cartItem('apple'), cartItem('pear')],
      products: [
        product('bread', categoryId: 'bread'),
        product('apple'),
        product('pear'),
      ],
    );
    expect(result.sections.map((s) => s.categoryId), ['fruits', 'bread', '']);
    expect(result.sections.first.lines.map((l) => l.item.productId), [
      'apple',
      'pear',
    ]);
  });

  test('what is ticked leaves its section but still counts', () {
    final result = list(
      [cartItem('a', quantity: 2, priceMinor: 100), cartItem('b')],
      ticked: {'a', 'gone'},
    );
    expect(result.picked.single.item.productId, 'a');
    expect(result.sections.single.lines.single.item.productId, 'b');
    expect(result.lineCount, 2);
    expect(result.total, const Money(2700));
    expect(result.isComplete, isFalse);
    expect(list([cartItem('a')], ticked: {'a'}).isComplete, isTrue);
    expect(list(const []).isComplete, isFalse);
  });

  test('the total is an exact sum of piasters', () {
    final result = list([
      cartItem('a', quantity: 3, priceMinor: 1999),
      cartItem('b', quantity: 2, priceMinor: 1),
    ]);
    expect(result.total, const Money(5999));
  });

  test("counts with today's price and says how it moved", () {
    ShoppingLine line(int nowMinor) => list(
      [cartItem('a', quantity: 3, priceMinor: 1000)],
      products: [product('a', priceMinor: nowMinor)],
    ).lines.single;
    expect(line(1200).lineTotal, const Money(3600));
    expect(line(1200).priceChange, PriceChange.up);
    expect(line(900).priceChange, PriceChange.down);
    expect(line(1000).priceChange, PriceChange.none);
  });
}
