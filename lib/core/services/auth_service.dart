import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/user_model.dart';

class AuthService {
  AuthService({FirebaseAuth? firebaseAuth, FirebaseFirestore? firestore})
      : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;

  Stream<User?> authStateChanges() => _firebaseAuth.authStateChanges();

  User? get currentUser => _firebaseAuth.currentUser;

  Future<UserCredential> signIn({required String email, required String password}) {
    return _firebaseAuth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<UserCredential> signUp({
    required String email,
    required String password,
    required String role,
    String? sellerShopName,
    String? sellerShopPhone,
    String? sellerShopDescription,
  }) async {
    final credential = await _firebaseAuth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final uid = credential.user?.uid;
    if (uid == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Impossible de récupérer les informations utilisateur.',
      );
    }

    final normalizedRole = role.toLowerCase();
    final isSeller = normalizedRole == 'seller';

    final payload = <String, dynamic>{
      'uid': uid,
      'email': email,
      'role': normalizedRole,
      'status': isSeller ? 'pending' : 'active',
      'sellerVerificationStatus': isSeller ? 'pending' : 'notApplicable',
      'sellerDocuments': <String>[],
      'isEmailVerified': false,
      'isPhoneVerified': false,
      'totalSales': 0,
      'totalPurchases': 0,
      'rating': 0,
      'reviewCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    String? shopId;
    if (isSeller) {
      shopId = uid;
      payload['shopId'] = shopId;
      if (sellerShopName != null && sellerShopName.isNotEmpty) {
        payload['shopName'] = sellerShopName;
      }
      if (sellerShopPhone != null && sellerShopPhone.isNotEmpty) {
        payload['shopPhoneNumber'] = sellerShopPhone;
      }
      if (sellerShopDescription != null && sellerShopDescription.isNotEmpty) {
        payload['shopDescription'] = sellerShopDescription;
      }
    }

    final userRef = _firestore.collection('users').doc(uid);
    final batch = _firestore.batch();

    batch.set(userRef, payload, SetOptions(merge: true));

    if (isSeller) {
      final shopRef = _firestore.collection('shops').doc(shopId);
      batch.set(shopRef, <String, dynamic>{
        'id': shopId,
        'ownerId': uid,
        'name': sellerShopName ?? email.split('@').first,
        'description': sellerShopDescription ?? '',
        'phoneNumber': sellerShopPhone ?? '',
        'status': 'pending',
        'isPremium': false,
        'productsCount': 0,
        'followersCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();

    await credential.user?.sendEmailVerification();
    return credential;
  }

  Future<void> signOut() => _firebaseAuth.signOut();

  Future<void> sendPasswordResetEmail(String email) {
    return _firebaseAuth.sendPasswordResetEmail(email: email);
  }

  Future<void> sendEmailVerification() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Aucun utilisateur connecté.',
      );
    }
    if (user.emailVerified) {
      return;
    }
    await user.sendEmailVerification();
  }

  Future<User?> refreshUser() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      return null;
    }
    await user.reload();
    return _firebaseAuth.currentUser;
  }

  Future<UserModel?> fetchUserProfile(String uid) async {
    final snapshot = await _firestore.collection('users').doc(uid).get();
    final data = snapshot.data();
    if (data == null) {
      return null;
    }
    return UserModel.fromMap({...data, 'uid': uid});
  }
}
