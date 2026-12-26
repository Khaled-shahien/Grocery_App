import 'package:grocery_app/core/storage/json_store.dart';
import 'package:grocery_app/features/catalog/data/dtos/product_dto.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';
import 'package:grocery_app/features/favorites/domain/favorites_repository.dart';

class PreferencesFavoritesStore implements GuestFavoritesStore {
  const PreferencesFavoritesStore(this._store);

  final JsonStore _store;

  static const storageKey = 'guestFavorites.v1';

  @override
  List<Product> read() {
    final json = _store.read(storageKey);
    if (json is! List) return const [];
    return [
      for (final item in json)
        if (item is Map<String, Object?>)
          ?ProductDto.tryParse(item)?.toEntity(),
    ];
  }

  @override
  Future<void> write(List<Product> favorites) => favorites.isEmpty
      ? _store.remove(storageKey)
      : _store.write(storageKey, [
          for (final product in favorites)
            ProductDto.fromEntity(product).toJson(),
        ]);
}
