import 'package:cloud_firestore/cloud_firestore.dart';

/// Every Firestore path the app uses, in one place. Must stay in sync with
/// `firestore.rules`.
extension FirestorePaths on FirebaseFirestore {
  DocumentReference<Map<String, dynamic>> userDoc(String uid) =>
      collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> favoritesOf(String uid) =>
      collection('favorites').doc(uid).collection('userFavorites');

  CollectionReference<Map<String, dynamic>> cartItemsOf(String uid) =>
      collection('carts').doc(uid).collection('items');
}
