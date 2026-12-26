import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:grocery_app/core/error/failure_mapper.dart';
import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/firebase/firestore_paths.dart';
import 'package:grocery_app/features/cart/data/cart_item_dto.dart';
import 'package:grocery_app/features/cart/domain/entities/cart.dart';
import 'package:grocery_app/features/cart/domain/repositories/cart_repository.dart';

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
      () =>
          _firestore.cartItemsOf(uid).doc(item.productId).set(_document(item)),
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

  @override
  Future<Result<void>> mergeItems(String uid, List<CartItem> items) {
    return _failureMapper.guard(() async {
      final ref = _firestore.cartItemsOf(uid);
      final present = {
        for (final doc in await _onServer(ref, _maxLines))
          if (CartItemDto.fromJson(doc.data()) case final item?)
            item.productId: item.quantity,
      };
      final batch = _firestore.batch();
      for (final item in items) {
        if (item.quantity > (present[item.productId] ?? 0)) {
          batch.set(ref.doc(item.productId), _document(item));
        }
      }
      await batch.commit();
    }, reason: 'cart merge');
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

  static Map<String, Object?> _document(CartItem item) => {
    ...CartItemDto.toJson(item),
    'updatedAt': FieldValue.serverTimestamp(),
  };
}
