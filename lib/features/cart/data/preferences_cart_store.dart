import 'package:grocery_app/core/storage/json_store.dart';
import 'package:grocery_app/features/cart/data/cart_item_dto.dart';
import 'package:grocery_app/features/cart/domain/entities/cart.dart';
import 'package:grocery_app/features/cart/domain/repositories/cart_repository.dart';

class PreferencesCartStore implements CartPhoneStore {
  const PreferencesCartStore(this._store);

  final JsonStore _store;

  static const guestCartKey = 'guestCart.v1';
  static const waitingKey = 'cartWaiting.v1';
  static const tickedKey = 'cartTicked.v1';

  @override
  Cart readGuestCart() => _decode(_store.read(guestCartKey));

  @override
  Future<void> writeGuestCart(Cart cart) => cart.isEmpty
      ? _store.remove(guestCartKey)
      : _store.write(guestCartKey, _encode(cart));

  @override
  Cart readWaiting(String uid) => _decode(_store.readFor(uid, waitingKey));

  @override
  Future<void> writeWaiting(String uid, Cart cart) =>
      _store.writeFor(uid, waitingKey, cart.isEmpty ? null : _encode(cart));

  static Cart _decode(Object? json) => Cart([
    if (json is List)
      for (final item in json)
        if (item is Map<String, Object?>) ?CartItemDto.fromJson(item),
  ]);

  static List<Object?> _encode(Cart cart) => [
    for (final item in cart.items) CartItemDto.toJson(item),
  ];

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
