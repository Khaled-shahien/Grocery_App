import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/features/cart/domain/entities/cart.dart';

abstract interface class CartRepository {
  /// Live cart for [uid]. Local writes are reflected immediately (Firestore
  /// latency compensation), and reverted if the server rejects them.
  Stream<Cart> watchCart(String uid);

  /// Creates or replaces a line (quantity is clamped to the allowed range).
  Future<Result<void>> putItem(String uid, CartItem item);

  Future<Result<void>> removeItem(String uid, String productId);
}
