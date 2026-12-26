import 'package:grocery_app/core/storage/json_store.dart';
import 'package:grocery_app/features/cart/data/cart_item_dto.dart';
import 'package:grocery_app/features/cart/domain/entities/cart.dart';
import 'package:grocery_app/features/cart/domain/repositories/cart_repository.dart';

class PreferencesCartStore implements CartPhoneStore {
  const PreferencesCartStore(this._store);

  final JsonStore _store;

  static const guestCartKey = 'guestCart.v1';
  static const tickedKey = 'cartTicked.v1';

  @override
  Cart readGuestCart() {
    final json = _store.read(guestCartKey);
    if (json is! List) return const Cart.empty();
    return Cart([
      for (final item in json)
        if (item is Map<String, Object?>) ?CartItemDto.fromJson(item),
    ]);
  }

  @override
  Future<void> writeGuestCart(Cart cart) => cart.isEmpty
      ? _store.remove(guestCartKey)
      : _store.write(guestCartKey, [
          for (final item in cart.items) CartItemDto.toJson(item),
        ]);

  @override
  Set<String> readTicked() {
    final json = _store.read(tickedKey);
    return json is List ? {...json.whereType<String>()} : {};
  }

  @override
  Future<void> writeTicked(Set<String> productIds) => productIds.isEmpty
      ? _store.remove(tickedKey)
      : _store.write(tickedKey, [...productIds]);
}
