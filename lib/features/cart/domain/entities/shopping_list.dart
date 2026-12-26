import 'package:equatable/equatable.dart';
import 'package:grocery_app/core/money/money.dart';
import 'package:grocery_app/features/cart/domain/entities/cart.dart';
import 'package:grocery_app/features/catalog/domain/entities/catalog.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';

enum PriceChange { none, up, down }

/// One line of the shopping list: what is in the cart, with what the catalog
/// says about the product today.
class ShoppingLine extends Equatable {
  const ShoppingLine({
    required this.item,
    required this.isTicked,
    this.product,
  });

  final CartItem item;

  /// The product as the catalog has it now. Null when it is not known.
  final Product? product;
  final bool isTicked;

  String get categoryId => product?.categoryId ?? '';

  /// Today's price. The price in the cart is the one from when the product
  /// was added.
  Money get unitPrice => product?.price ?? item.unitPrice;

  Money get lineTotal => unitPrice * item.quantity;

  PriceChange get priceChange => switch (unitPrice.compareTo(item.unitPrice)) {
    > 0 => PriceChange.up,
    < 0 => PriceChange.down,
    _ => PriceChange.none,
  };

  String localizedName(String languageCode) =>
      product?.localizedName(languageCode) ?? item.localizedName(languageCode);

  @override
  List<Object?> get props => [item, product, isTicked];
}

/// Everything still to pick from one part of the shop.
class ShoppingSection extends Equatable {
  const ShoppingSection({required this.categoryId, required this.lines});

  /// Empty for products whose category is not known.
  final String categoryId;
  final List<ShoppingLine> lines;

  @override
  List<Object?> get props => [categoryId, lines];
}

/// The cart, arranged the way someone walks through a shop: what is still
/// missing by category, and below it what is in the basket already.
class ShoppingList extends Equatable {
  const ShoppingList._({required this.sections, required this.picked});

  factory ShoppingList.of(
    Cart cart, {
    required Set<String> ticked,
    required Product? Function(String productId) productOf,
  }) {
    final lines = [
      for (final item in cart.items)
        ShoppingLine(
          item: item,
          product: productOf(item.productId),
          isTicked: ticked.contains(item.productId),
        ),
    ];
    final missing = <String, List<ShoppingLine>>{};
    for (final line in lines) {
      if (!line.isTicked) (missing[line.categoryId] ??= []).add(line);
    }
    return ShoppingList._(
      sections: [
        for (final id in missing.keys.toList()..sort(compareCategoryIds))
          ShoppingSection(categoryId: id, lines: missing[id]!),
      ],
      picked: [
        for (final line in lines)
          if (line.isTicked) line,
      ],
    );
  }

  final List<ShoppingSection> sections;
  final List<ShoppingLine> picked;

  Iterable<ShoppingLine> get lines => [
    for (final section in sections) ...section.lines,
    ...picked,
  ];

  /// Lines, not units: three apples are one thing to pick.
  int get lineCount => lines.length;

  bool get isComplete => sections.isEmpty && picked.isNotEmpty;

  Money get total => lines.map((line) => line.lineTotal).sum();

  @override
  List<Object?> get props => [sections, picked];
}
