import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/shop_model.dart';

class ShopService {
  ShopService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<QuerySnapshot<Map<String, dynamic>>> getShopSnapshot({
    bool onlyActive = true,
    bool onlyPremium = false,
    int limit = 20,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
  }) async {
    Query<Map<String, dynamic>> query = _firestore.collection('shops');

    if (onlyActive) {
      query = query.where('status', isEqualTo: ShopStatus.active.name);
    }

    if (onlyPremium) {
      query = query.where('isPremium', isEqualTo: true);
    }

    query = query.orderBy('isPremium', descending: true).orderBy('createdAt', descending: true);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    return query.limit(limit).get();
  }

  Future<List<ShopModel>> getShops({
    bool onlyActive = true,
    bool onlyPremium = false,
    int limit = 20,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
  }) async {
    final snapshot = await getShopSnapshot(
      onlyActive: onlyActive,
      onlyPremium: onlyPremium,
      limit: limit,
      startAfter: startAfter,
    );
    return snapshot.docs.map(ShopModel.fromDocument).toList();
  }

  Future<ShopModel?> getShopById(String shopId) async {
    final doc = await _firestore.collection('shops').doc(shopId).get();
    if (!doc.exists) {
      return null;
    }
    return ShopModel.fromDocument(doc);
  }

  Future<void> updateShop(String shopId, Map<String, dynamic> data) async {
    await _firestore.collection('shops').doc(shopId).update(<String, dynamic>{
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateShopStatus(
    String shopId,
    ShopStatus status, {
    List<String>? reasons,
    String? notes,
    bool? isPremium,
  }) async {
    await _firestore.collection('shops').doc(shopId).update(<String, dynamic>{
      'status': status.name,
      'pendingReasons': reasons ?? const <String>[],
      'verificationNotes': notes,
      if (isPremium != null) 'isPremium': isPremium,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> incrementProductCount(String shopId, {int delta = 1}) async {
    await _firestore.collection('shops').doc(shopId).update(<String, dynamic>{
      'productsCount': FieldValue.increment(delta),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
