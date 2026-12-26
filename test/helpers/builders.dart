import 'package:grocery_app/core/money/money.dart';
import 'package:grocery_app/features/cart/domain/entities/cart.dart';
import 'package:grocery_app/features/catalog/domain/entities/catalog.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';

Product product(
  String id, {
  String? name,
  String? nameEn,
  int priceMinor = 2500,
  int? oldPriceMinor,
  double? rating = 4.5,
  String? categoryId = 'fruits',
  String? unit,
}) {
  return Product(
    id: id,
    name: name ?? 'منتج $id',
    nameEn: nameEn,
    price: Money(priceMinor),
    oldPrice: oldPriceMinor == null ? null : Money(oldPriceMinor),
    rating: rating,
    imageUrl: 'https://images.example.com/$id.jpg',
    categoryId: categoryId,
    unit: unit,
  );
}

CartItem cartItem(
  String id, {
  int quantity = 1,
  int priceMinor = 2500,
  String? name,
}) {
  return CartItem.fromProduct(
    product(id, name: name, priceMinor: priceMinor),
    quantity: quantity,
  );
}

Cart cart(List<CartItem> items) => Cart(items);

Catalog catalog(Map<String, List<Product>> byCategory) =>
    Catalog(productsByCategory: byCategory);

/// The real shape of the demo API's `/products` response (trimmed).
const catalogJson = [
  {
    'categories': {
      'fruits': [
        {
          'id': 'fruit_001',
          'name': 'تفاح أحمر',
          'price': 25,
          'oldPrice': 30,
          'rating': 4.5,
          'imageUrl': 'https://images.unsplash.com/photo-1?w=400',
        },
        {
          'id': 'fruit_002',
          'name': 'موز',
          'price': 15.5,
          'oldPrice': 20,
          'rating': 4.7,
          'imageUrl': 'https://images.unsplash.com/photo-2?w=400',
        },
      ],
      'dairy': [
        {
          'id': 'dairy_001',
          'name': 'حليب',
          'price': '30',
          'imageUrl': 'https://images.unsplash.com/photo-3?w=400',
        },
      ],
    },
  },
];
