import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:grocery_app/core/error/failure_mapper.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/firebase/firestore_paths.dart';
import 'package:grocery_app/core/money/money.dart';
import 'package:grocery_app/features/cart/domain/entities/cart.dart';
import 'package:grocery_app/features/cart/domain/repositories/cart_repository.dart';
import 'package:grocery_app/features/catalog/data/dtos/json_readers.dart';

/// `carts/{uid}/items/{productId}`. Schema mirrored in firestore.rules.
class FirestoreCartRepository implements CartRepository {
  FirestoreCartRepository({
    required FirebaseFirestore firestore,
    required FailureMapper failureMapper,
  }) : _firestore = firestore,
       _failureMapper = failureMapper;

  final FirebaseFirestore _firestore;
  final FailureMapper _failureMapper;

  /// Generous cap; the UI limits distinct lines far below this.
  static const _maxLines = 200;

  @override
  Stream<Cart> watchCart(String uid) {
    final carts = _firestore
        .cartItemsOf(uid)
        .orderBy('name')
        .limit(_maxLines)
        .snapshots()
        .map(
          (snapshot) => Cart([
            for (final doc in snapshot.docs) ?CartItemDto.fromJson(doc.data()),
          ]),
        );
    return _failureMapper.mapErrors(carts, reason: 'cart stream');
  }

  @override
  Future<Result<void>> putItem(String uid, CartItem item) {
    return _failureMapper.guard(
      () => _firestore
          .cartItemsOf(uid)
          .doc(item.productId)
          .set(CartItemDto.toJson(item)),
      reason: 'cart put',
    );
  }

  @override
  Future<Result<void>> removeItem(String uid, String productId) {
    return _failureMapper.guard(
      () => _firestore.cartItemsOf(uid).doc(productId).delete(),
      reason: 'cart remove',
    );
  }
}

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
      nameEn: JsonReaders.string(json['nameEn']),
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
    'updatedAt': FieldValue.serverTimestamp(),
  };
}
