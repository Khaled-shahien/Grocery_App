import 'package:grocery_app/core/storage/json_store.dart';
import 'package:grocery_app/features/catalog/data/dtos/product_dto.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';
import 'package:grocery_app/features/favorites/domain/favorites_repository.dart';

class PreferencesFavoritesStore implements GuestFavoritesStore {
  const PreferencesFavoritesStore(this._store);

  final JsonStore _store;

  static const storageKey = 'guestFavorites.v1';

  static const waitingKey = 'favoritesWaiting.v1';

  @override
  List<Product> read() => _decode(_store.read(storageKey));

  @override
  Future<void> write(List<Product> favorites) => favorites.isEmpty
      ? _store.remove(storageKey)
      : _store.write(storageKey, _encode(favorites));

  @override
  List<Product> readWaiting(String uid) =>
      _decode(_store.readFor(uid, waitingKey));

  @override
  Future<void> writeWaiting(String uid, List<Product> favorites) => _store
      .writeFor(uid, waitingKey, favorites.isEmpty ? null : _encode(favorites));

  static List<Product> _decode(Object? json) => [
    if (json is List)
      for (final item in json)
        if (item is Map<String, Object?>)
          ?ProductDto.tryParse(item)?.toEntity(),
  ];

  static List<Object?> _encode(List<Product> favorites) => [
    for (final product in favorites) ProductDto.fromEntity(product).toJson(),
  ];
}
