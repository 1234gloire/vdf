import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/product_model.dart';
import '../../models/shop_model.dart';
import '../../models/user_model.dart';

class AdminService {
  AdminService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<List<UserModel>> getUsers({
    String? role,
    UserStatus? status,
    int limit = 20,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
  }) async {
    Query<Map<String, dynamic>> query = _firestore.collection('users');

    if (role != null && role.isNotEmpty) {
      query = query.where('role', isEqualTo: role.toLowerCase());
    }

    if (status != null) {
      query = query.where('status', isEqualTo: status.name);
    }

    query = query.orderBy('createdAt', descending: true).limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => UserModel.fromMap(<String, dynamic>{...doc.data(), 'uid': doc.id}))
        .toList();
  }

  Future<List<UserModel>> getPendingSellers() async {
    final snapshot = await _firestore
        .collection('users')
        .where('role', isEqualTo: 'seller')
        .where('sellerVerificationStatus', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => UserModel.fromMap(<String, dynamic>{...doc.data(), 'uid': doc.id}))
        .toList();
  }

  Future<void> approveSellerVerification(
    String sellerId, {
    String? verificationNotes,
  }) async {
    final batch = _firestore.batch();

    final userRef = _firestore.collection('users').doc(sellerId);
    batch.update(userRef, <String, dynamic>{
      'sellerVerificationStatus': SellerVerificationStatus.approved.name,
      'status': UserStatus.active.name,
      'verificationNotes': verificationNotes,
      'rejectionReason': null,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final notificationRef = _firestore.collection('notifications').doc();
    batch.set(notificationRef, <String, dynamic>{
      'userId': sellerId,
      'title': 'Compte vendeur validé',
      'message':
          'Félicitations ! Votre compte vendeur a été validé. Vous pouvez maintenant publier vos produits.',
      'type': 'seller_approved',
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> rejectSellerVerification(
    String sellerId, {
    required String rejectionReason,
    String? verificationNotes,
  }) async {
    final batch = _firestore.batch();

    final userRef = _firestore.collection('users').doc(sellerId);
    batch.update(userRef, <String, dynamic>{
      'sellerVerificationStatus': SellerVerificationStatus.rejected.name,
      'rejectionReason': rejectionReason,
      'verificationNotes': verificationNotes,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final notificationRef = _firestore.collection('notifications').doc();
    batch.set(notificationRef, <String, dynamic>{
      'userId': sellerId,
      'title': 'Demande de validation rejetée',
      'message':
          'Votre demande de validation en tant que vendeur a été rejetée. Raison: $rejectionReason',
      'type': 'seller_rejected',
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> putSellerUnderReview(
    String sellerId, {
    String? verificationNotes,
  }) async {
    await _firestore.collection('users').doc(sellerId).update(<String, dynamic>{
      'sellerVerificationStatus': SellerVerificationStatus.underReview.name,
      'verificationNotes': verificationNotes,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> suspendUser(
    String userId, {
    required String reason,
  }) async {
    final batch = _firestore.batch();

    final userRef = _firestore.collection('users').doc(userId);
    batch.update(userRef, <String, dynamic>{
      'status': UserStatus.suspended.name,
      'rejectionReason': reason,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final productsSnapshot = await _firestore
        .collection('products')
        .where('sellerId', isEqualTo: userId)
        .get();

    for (final productDoc in productsSnapshot.docs) {
      batch.update(productDoc.reference, <String, dynamic>{
        'isAvailable': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    final notificationRef = _firestore.collection('notifications').doc();
    batch.set(notificationRef, <String, dynamic>{
      'userId': userId,
      'title': 'Compte suspendu',
      'message': 'Votre compte a été suspendu. Raison: $reason',
      'type': 'account_suspended',
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> reactivateUser(String userId) async {
    final batch = _firestore.batch();

    final userRef = _firestore.collection('users').doc(userId);
    batch.update(userRef, <String, dynamic>{
      'status': UserStatus.active.name,
      'rejectionReason': null,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final notificationRef = _firestore.collection('notifications').doc();
    batch.set(notificationRef, <String, dynamic>{
      'userId': userId,
      'title': 'Compte réactivé',
      'message': 'Votre compte a été réactivé avec succès.',
      'type': 'account_reactivated',
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<List<ShopModel>> getShops({ShopStatus? status}) async {
    Query<Map<String, dynamic>> query = _firestore.collection('shops');
    if (status != null) {
      query = query.where('status', isEqualTo: status.name);
    }
    query = query.orderBy('createdAt', descending: true);
    final snapshot = await query.get();
    return snapshot.docs.map(ShopModel.fromDocument).toList();
  }

  Future<void> updateShopStatus(
    String shopId,
    ShopStatus status, {
    List<String>? reasons,
    String? notes,
    bool? isPremium,
  }) {
    return _firestore.collection('shops').doc(shopId).update(<String, dynamic>{
      'status': status.name,
      'pendingReasons': reasons ?? const <String>[],
      'verificationNotes': notes,
      if (isPremium != null) 'isPremium': isPremium,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<AdminStats> getAdminStats() async {
    final results = await Future.wait<int>(<Future<int>>[
      _getTotalUsers(),
      _getTotalSellers(),
      _getTotalBuyers(),
      _getPendingSellerCount(),
      _getSuspendedUserCount(),
      _getTotalProducts(),
      _getActiveProducts(),
      _getTotalOrders(),
      _getRecentUsers(7),
    ]);

    return AdminStats(
      totalUsers: results[0],
      totalSellers: results[1],
      totalBuyers: results[2],
      pendingSellers: results[3],
      suspendedUsers: results[4],
      totalProducts: results[5],
      activeProducts: results[6],
      totalOrders: results[7],
      newUsersThisWeek: results[8],
    );
  }

  Future<int> _getTotalUsers() async {
    final snapshot = await _firestore.collection('users').count().get();
    return snapshot.count ?? 0;
  }

  Future<int> _getTotalSellers() async {
    final snapshot = await _firestore
        .collection('users')
        .where('role', isEqualTo: 'seller')
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  Future<int> _getTotalBuyers() async {
    final snapshot = await _firestore
        .collection('users')
        .where('role', isEqualTo: 'buyer')
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  Future<int> _getPendingSellerCount() async {
    final snapshot = await _firestore
        .collection('users')
        .where('role', isEqualTo: 'seller')
        .where('sellerVerificationStatus', isEqualTo: 'pending')
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  Future<int> _getSuspendedUserCount() async {
    final snapshot = await _firestore
        .collection('users')
        .where('status', isEqualTo: 'suspended')
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  Future<int> _getTotalProducts() async {
    final snapshot = await _firestore.collection('products').count().get();
    return snapshot.count ?? 0;
  }

  Future<int> _getActiveProducts() async {
    final snapshot = await _firestore
        .collection('products')
        .where('isAvailable', isEqualTo: true)
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  Future<int> _getTotalOrders() async {
    final snapshot = await _firestore.collection('orders').count().get();
    return snapshot.count ?? 0;
  }

  Future<int> _getRecentUsers(int days) async {
    final cutoffDate = DateTime.now().subtract(Duration(days: days));
    final snapshot = await _firestore
        .collection('users')
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(cutoffDate))
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  Future<List<ProductModel>> getReportedProducts({int limit = 50}) async {
    final snapshot = await _firestore
        .collection('products')
        .where('reportCount', isGreaterThan: 0)
        .orderBy('reportCount', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs.map(ProductModel.fromDocument).toList();
  }

  Future<void> deleteProduct(String productId, {required String reason}) async {
    final batch = _firestore.batch();

    final productRef = _firestore.collection('products').doc(productId);
    batch.update(productRef, <String, dynamic>{
      'isAvailable': false,
      'isDeleted': true,
      'deletionReason': reason,
      'deletedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<List<UserModel>> searchUsers(String query) async {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) {
      return <UserModel>[];
    }

    final snapshot = await _firestore
        .collection('users')
        .where('email', isGreaterThanOrEqualTo: normalized)
        .where('email', isLessThan: '$normalized\uf8ff')
        .limit(10)
        .get();

    return snapshot.docs
        .map((doc) => UserModel.fromMap(<String, dynamic>{...doc.data(), 'uid': doc.id}))
        .toList();
  }
}

class AdminStats {
  const AdminStats({
    required this.totalUsers,
    required this.totalSellers,
    required this.totalBuyers,
    required this.pendingSellers,
    required this.suspendedUsers,
    required this.totalProducts,
    required this.activeProducts,
    required this.totalOrders,
    required this.newUsersThisWeek,
  });

  final int totalUsers;
  final int totalSellers;
  final int totalBuyers;
  final int pendingSellers;
  final int suspendedUsers;
  final int totalProducts;
  final int activeProducts;
  final int totalOrders;
  final int newUsersThisWeek;

  double get sellerApprovalRate {
    if (totalSellers == 0) {
      return 0;
    }
    return ((totalSellers - pendingSellers) / totalSellers) * 100;
  }

  double get productAvailabilityRate {
    if (totalProducts == 0) {
      return 0;
    }
    return (activeProducts / totalProducts) * 100;
  }
}
