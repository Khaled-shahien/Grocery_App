import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';

abstract interface class FavoritesRepository {
  /// Live favorites for [uid], most recently added first.
  Stream<List<Product>> watchFavorites(String uid);

  Future<Result<void>> add(String uid, Product product);

  Future<Result<void>> remove(String uid, String productId);
}
