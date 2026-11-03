import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:grocery_app/core/firebase/firestore_paths.dart';

/// Deletes every document owned by a user (account deletion).
///
/// Runs client-side under the owner-only security rules. A server-side
/// safety net (the "Delete User Data" extension or an Auth onDelete
/// function) is recommended in docs/HUMAN_ACTIONS.md for accounts deleted
/// from the console.
class UserDataPurger {
  UserDataPurger(this._firestore);

  final FirebaseFirestore _firestore;

  /// Firestore batches are limited to 500 operations.
  static const _batchSize = 400;

  Future<void> purge(String uid) async {
    await _deleteCollection(_firestore.cartItemsOf(uid));
    await _deleteCollection(_firestore.favoritesOf(uid));
    await _firestore.userDoc(uid).delete();
  }

  Future<void> _deleteCollection(CollectionReference<Object?> ref) async {
    while (true) {
      final snapshot = await ref.limit(_batchSize).get();
      if (snapshot.docs.isEmpty) return;
      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      if (snapshot.docs.length < _batchSize) return;
    }
  }
}
