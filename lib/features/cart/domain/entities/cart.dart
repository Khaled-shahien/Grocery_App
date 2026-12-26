import 'package:equatable/equatable.dart';
import 'package:grocery_app/core/money/money.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';

/// One line in the cart: a product snapshot and a quantity.
class CartItem extends Equatable {
  const CartItem({
    required this.productId,
    required this.name,
    required this.imageUrl,
    required this.unitPrice,
    required this.quantity,
    this.nameEn,
    this.unit,
  });

  factory CartItem.fromProduct(Product product, {int quantity = 1}) {
    return CartItem(
      productId: product.id,
      name: product.name,
      nameEn: product.nameEn,
      imageUrl: product.imageUrl,
      unitPrice: product.price,
      unit: product.unit,
      quantity: quantity,
    );
  }

  /// Per-line bounds, also enforced by the Firestore rules (D-11).
  static const minQuantity = 1;
  static const maxQuantity = 99;

  final String productId;
  final String name;
  final String? nameEn;
  final String imageUrl;

  /// Display price captured when added. Never trusted for checkout: the
  /// order backend re-prices server-side (D-20).
  final Money unitPrice;
  final int quantity;
  final String? unit;

  String localizedName(String languageCode) =>
      languageCode == 'en' && (nameEn?.isNotEmpty ?? false) ? nameEn! : name;

  CartItem copyWith({int? quantity}) => CartItem(
    productId: productId,
    name: name,
    nameEn: nameEn,
    imageUrl: imageUrl,
    unitPrice: unitPrice,
    unit: unit,
    quantity: (quantity ?? this.quantity).clamp(minQuantity, maxQuantity),
  );

  @override
  List<Object?> get props => [
    productId,
    name,
    nameEn,
    imageUrl,
    unitPrice,
    quantity,
    unit,
  ];
}

class Cart extends Equatable {
  const Cart(this.items);

  const Cart.empty() : items = const [];

  final List<CartItem> items;

  bool get isEmpty => items.isEmpty;

  /// Total number of units (sum of quantities).
  int get unitCount => items.fold(0, (sum, item) => sum + item.quantity);

  CartItem? itemFor(String productId) =>
      items.where((item) => item.productId == productId).firstOrNull;

  int quantityOf(String productId) => itemFor(productId)?.quantity ?? 0;

  /// Both carts in one. A product that is in both keeps the larger quantity.
  Cart mergedWith(Cart other) => Cart([
    for (final item in items)
      if (other.itemFor(item.productId) case final twin?
          when twin.quantity > item.quantity)
        twin
      else
        item,
    for (final item in other.items)
      if (itemFor(item.productId) == null) item,
  ]);

  @override
  List<Object?> get props => [items];
}
