import 'package:grocery_app/core/money/money.dart';
import 'package:grocery_app/features/cart/domain/entities/cart.dart';
import 'package:grocery_app/features/catalog/data/dtos/json_readers.dart';
import 'package:grocery_app/features/catalog/data/english_names.dart';

/// A cart line as it is stored, in Firestore and on the phone.
abstract final class CartItemDto {
  static CartItem? fromJson(Map<String, Object?> json) {
    final productId = JsonReaders.string(json['productId']);
    final name = JsonReaders.string(json['name']);
    final imageUrl = JsonReaders.httpsUrl(json['imageUrl']);
    final unitPriceMinor = json['unitPriceMinor'];
    final quantity = json['quantity'];
    if (productId == null || name == null || imageUrl == null) return null;
    if (unitPriceMinor is! int || unitPriceMinor < 0) return null;
    if (quantity is! int || quantity < CartItem.minQuantity) return null;
    return CartItem(
      productId: productId,
      name: name,
      nameEn: JsonReaders.string(json['nameEn']) ?? englishProductNames[name],
      imageUrl: imageUrl,
      unitPrice: Money(unitPriceMinor),
      quantity: quantity.clamp(CartItem.minQuantity, CartItem.maxQuantity),
      unit: JsonReaders.string(json['unit']),
    );
  }

  static Map<String, Object?> toJson(CartItem item) => {
    'productId': item.productId,
    'name': item.name,
    if (item.nameEn != null) 'nameEn': item.nameEn,
    'imageUrl': item.imageUrl,
    'unitPriceMinor': item.unitPrice.minor,
    'quantity': item.quantity.clamp(CartItem.minQuantity, CartItem.maxQuantity),
    if (item.unit != null) 'unit': item.unit,
  };
}
