import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/features/cart/domain/entities/cart.dart';

/// The cart of an account, the same on every phone it is signed in on.
abstract interface class CartRepository {
  /// Live cart for [uid]. Local writes are reflected immediately (Firestore
  /// latency compensation), and reverted if the server rejects them.
  Stream<Cart> watchCart(String uid);

  /// Creates or replaces a line (quantity is clamped to the allowed range).
  Future<Result<void>> putItem(String uid, CartItem item);

  Future<Result<void>> removeItem(String uid, String productId);

  /// Adds [items] to the cart of [uid]. A product that is there already keeps
  /// the larger quantity, so doing it again right away changes nothing.
  Future<Result<void>> mergeItems(String uid, List<CartItem> items);
}

/// What the cart keeps on this phone only.
abstract interface class CartPhoneStore {
  /// The cart of someone who shops without an account.
  Cart readGuestCart();

  Future<void> writeGuestCart(Cart cart);

  /// What was collected without an account and is on its way into the account
  /// [uid]. It is nobody else's: not the next guest's, and not that of
  /// another account.
  Cart readWaiting(String uid);

  Future<void> writeWaiting(String uid, Cart cart);

  /// Products ticked off while shopping, for guests and accounts alike.
  Set<String> readTicked();

  Future<void> writeTicked(Set<String> productIds);
}
