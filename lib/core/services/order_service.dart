import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/cart_item.dart';
import '../../models/order_model.dart';

class OrderService {
  OrderService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('orders');

  Stream<List<OrderModel>> watchOrdersForUser(String userId) {
    return _collection
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map(OrderModel.fromDocument).toList(),
        );
  }

  Stream<List<OrderModel>> watchOrdersForSeller(String sellerId) {
    return _collection
        .where('sellerId', isEqualTo: sellerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map(OrderModel.fromDocument).toList(),
        );
  }

  Future<String> createOrder({
    required String userId,
    required String sellerId,
    required List<CartItem> items,
  }) async {
    final total = items.fold<double>(0, (total, item) => total + item.lineTotal);
    final docRef = await _collection.add(<String, dynamic>{
      'userId': userId,
      'sellerId': sellerId,
      'items': items.map((item) => item.toMap()).toList(),
      'totalAmount': total,
      'status': OrderStatus.pending.name,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  Future<void> updateOrderStatus(String orderId, OrderStatus status) {
    return _collection.doc(orderId).update(<String, dynamic>{
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
