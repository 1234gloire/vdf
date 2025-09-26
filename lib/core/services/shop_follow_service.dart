import 'package:cloud_firestore/cloud_firestore.dart';

class ShopFollowService {
  ShopFollowService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('shopFollowers');

  Future<Set<String>> fetchFollowedShopIds(String userId) async {
    final snapshot = await _collection.where('userId', isEqualTo: userId).get();
    return snapshot.docs.map((doc) => doc.data()['shopId'] as String? ?? '').where((id) => id.isNotEmpty).toSet();
  }

  Future<bool> isFollowing(String userId, String shopId) async {
    final doc = await _collection.doc(_docId(userId, shopId)).get();
    return doc.exists;
  }

  Future<void> followShop(String userId, String shopId) async {
    final docRef = _collection.doc(_docId(userId, shopId));
    final shopRef = _firestore.collection('shops').doc(shopId);

    await _firestore.runTransaction((transaction) async {
      final existing = await transaction.get(docRef);
      if (existing.exists) {
        return;
      }

      transaction.set(docRef, <String, dynamic>{
        'userId': userId,
        'shopId': shopId,
        'createdAt': FieldValue.serverTimestamp(),
      });

      transaction.update(shopRef, <String, dynamic>{
        'followersCount': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> unfollowShop(String userId, String shopId) async {
    final docRef = _collection.doc(_docId(userId, shopId));
    final shopRef = _firestore.collection('shops').doc(shopId);

    await _firestore.runTransaction((transaction) async {
      final existing = await transaction.get(docRef);
      if (!existing.exists) {
        return;
      }

      transaction.delete(docRef);
      transaction.update(shopRef, <String, dynamic>{
        'followersCount': FieldValue.increment(-1),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  String _docId(String userId, String shopId) => '${userId}_$shopId';
}
