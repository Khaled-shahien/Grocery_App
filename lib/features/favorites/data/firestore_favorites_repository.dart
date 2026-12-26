import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:grocery_app/core/error/failure_mapper.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/firebase/firestore_paths.dart';
import 'package:grocery_app/features/catalog/data/dtos/product_dto.dart';
import 'package:grocery_app/features/catalog/domain/entities/product.dart';
import 'package:grocery_app/features/favorites/domain/favorites_repository.dart';

/// `favorites/{uid}/userFavorites/{productId}`: the v1.0.0 path and
/// document shape, kept so existing favorites survive the update (D-09).
class FirestoreFavoritesRepository implements FavoritesRepository {
  FirestoreFavoritesRepository({
    required FirebaseFirestore firestore,
    required FailureMapper failureMapper,
  }) : _firestore = firestore,
       _failureMapper = failureMapper;

  final FirebaseFirestore _firestore;
  final FailureMapper _failureMapper;

  static const _maxFavorites = 500;

  @override
  Stream<List<Product>> watchFavorites(String uid) {
    // Legacy documents have no `addedAt`; ordering client-side keeps them
    // (an orderBy on a missing field would silently exclude them).
    final favorites = _firestore
        .favoritesOf(uid)
        .limit(_maxFavorites)
        .snapshots()
        .map((snapshot) {
          final entries = <(Product, Timestamp?)>[
            for (final doc in snapshot.docs)
              if (ProductDto.tryParse(doc.data()) case final dto?)
                (
                  dto.toEntity(),
                  switch (doc.data()['addedAt']) {
                    final Timestamp t => t,
                    _ => null,
                  },
                ),
          ]..sort((a, b) => _compareNewestFirst(a.$2, b.$2));
          return [for (final (product, _) in entries) product];
        });
    return _failureMapper.mapErrors(favorites, reason: 'favorites stream');
  }

  static int _compareNewestFirst(Timestamp? a, Timestamp? b) {
    if (a == null && b == null) return 0;
    // Pending server timestamps (just added) and newer items go first.
    if (a == null) return -1;
    if (b == null) return 1;
    return b.compareTo(a);
  }

  @override
  Future<Result<void>> add(String uid, Product product) {
    return _failureMapper.guard(
      () => _firestore.favoritesOf(uid).doc(product.id).set(_document(product)),
      reason: 'favorite add',
    );
  }

  @override
  Future<Result<void>> remove(String uid, String productId) {
    return _failureMapper.guard(
      () => _firestore.favoritesOf(uid).doc(productId).delete(),
      reason: 'favorite remove',
    );
  }

  @override
  Future<Result<void>> addAll(String uid, List<Product> products) {
    return _failureMapper.guard(() async {
      final ref = _firestore.favoritesOf(uid);
      final present = {
        for (final doc in await _onServer(ref, _maxFavorites)) doc.id,
      };
      final batch = _firestore.batch();
      for (final product in products) {
        // Writing one again would only move it to the top of the list.
        if (!present.contains(product.id)) {
          batch.set(ref.doc(product.id), _document(product));
        }
      }
      await batch.commit();
    }, reason: 'favorites merge');
  }

  /// What the server has. The copy on the phone may lack what another phone
  /// has added, and merging into it could undo that.
  static Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> _onServer(
    CollectionReference<Map<String, dynamic>> ref,
    int limit,
  ) async {
    final snapshot = await ref
        .limit(limit)
        .get(const GetOptions(source: Source.server));
    return snapshot.docs;
  }

  static Map<String, Object?> _document(Product product) => {
    ...ProductDto.fromEntity(product).toJson(),
    'addedAt': FieldValue.serverTimestamp(),
  };
}
