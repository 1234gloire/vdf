import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/product_model.dart';

class ProductService {
  ProductService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('products');

  Stream<List<ProductModel>> watchProducts({String? sellerId, String? shopId}) {
    Query<Map<String, dynamic>> query =
        _collection.orderBy('createdAt', descending: true);
    if (sellerId != null) {
      query = query.where('sellerId', isEqualTo: sellerId);
    }
    if (shopId != null) {
      query = query.where('shopId', isEqualTo: shopId);
    }
    return query.snapshots().map(
          (snapshot) => snapshot.docs.map(ProductModel.fromDocument).toList(),
        );
  }

  Future<List<ProductModel>> fetchProducts({
    String? sellerId,
    String? shopId,
    bool onlyAvailable = false,
  }) async {
    Query<Map<String, dynamic>> query =
        _collection.orderBy('createdAt', descending: true);
    if (sellerId != null) {
      query = query.where('sellerId', isEqualTo: sellerId);
    }
    if (shopId != null) {
      query = query.where('shopId', isEqualTo: shopId);
    }
    final snapshot = await query.get();
    final products = snapshot.docs.map(ProductModel.fromDocument).toList();
    if (onlyAvailable) {
      return products.where((product) => product.isAvailable).toList();
    }
    return products;
  }

  Future<ProductModel?> fetchProduct(String productId) async {
    final doc = await _collection.doc(productId).get();
    if (!doc.exists) {
      return null;
    }
    return ProductModel.fromDocument(doc);
  }

  Future<String> addProduct({
    required String sellerId,
    required String? shopId,
    required String title,
    required double price,
    String? description,
    List<String>? images,
    String? category,
    String? subcategory,
    String? brand,
    String? size,
    String? condition,
    String? color,
    String? material,
    String? gender,
    String? sellerName,
    String? sellerLocation,
    bool isAvailable = true,
    bool isNegotiable = false,
    List<String>? tags,
  }) async {
    final now = FieldValue.serverTimestamp();
    final doc = await _collection.add(<String, dynamic>{
      'sellerId': sellerId,
      'title': title,
      'price': price,
      'description': description,
      'images': (images ?? const <String>[]).where((url) => url.isNotEmpty).toList(),
      'category': category,
      'subcategory': subcategory,
      'brand': brand,
      'size': size,
      'condition': condition,
      'color': color,
      'material': material,
      'gender': gender,
      'sellerName': sellerName,
      'sellerLocation': sellerLocation,
      'shopId': shopId,
      'isNegotiable': isNegotiable,
      'tags': tags ?? const <String>[],
      'createdAt': now,
      'updatedAt': now,
      'views': 0,
      'favorites': 0,
      'isAvailable': isAvailable,
    });
    return doc.id;
  }

  Future<void> updateProduct(String productId, Map<String, dynamic> data) {
    return _collection.doc(productId).update(<String, dynamic>{
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteProduct(String productId) {
    return _collection.doc(productId).delete();
  }

  Future<void> incrementViews(String productId) {
    return _collection.doc(productId).update(<String, dynamic>{
      'views': FieldValue.increment(1),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
