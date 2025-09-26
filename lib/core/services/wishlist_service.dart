import 'package:cloud_firestore/cloud_firestore.dart';

class WishlistService {
  WishlistService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _doc(String userId) =>
      _firestore.collection('wishlists').doc(userId);

  Stream<List<String>> watchWishlist(String userId) {
    return _doc(userId).snapshots().map((snapshot) {
      final data = snapshot.data();
      final items = data?['productIds'];
      if (items is List) {
        return items.whereType<String>().toList();
      }
      return <String>[];
    });
  }

  Future<void> addProduct(String userId, String productId) {
    return _doc(userId).set(
      <String, dynamic>{
        'productIds': FieldValue.arrayUnion(<String>[productId]),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> removeProduct(String userId, String productId) {
    return _doc(userId).set(
      <String, dynamic>{
        'productIds': FieldValue.arrayRemove(<String>[productId]),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> clear(String userId) {
    return _doc(userId).delete();
  }
}
