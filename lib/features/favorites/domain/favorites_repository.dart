import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';

/// The favorites of an account, the same on every phone it is signed in on.
abstract interface class FavoritesRepository {
  /// Live favorites for [uid], most recently added first.
  Stream<List<Product>> watchFavorites(String uid);

  Future<Result<void>> add(String uid, Product product);

  Future<Result<void>> remove(String uid, String productId);

  /// Adds the [products] that are not there yet, so doing it again right away
  /// changes nothing.
  Future<Result<void>> addAll(String uid, List<Product> products);
}

/// The favorites of someone without an account, kept on this phone. Most
/// recently added first.
abstract interface class GuestFavoritesStore {
  List<Product> read();

  Future<void> write(List<Product> favorites);

  /// What is on its way into the account [uid]; see `CartPhoneStore`.
  List<Product> readWaiting(String uid);

  Future<void> writeWaiting(String uid, List<Product> favorites);
}
