class WishlistModel {
  const WishlistModel({required this.userId, required this.productIds});

  final String userId;
  final List<String> productIds;

  factory WishlistModel.fromMap(Map<String, dynamic> map) {
    final items = map['productIds'];
    return WishlistModel(
      userId: (map['userId'] as String?) ?? 'unknown',
      productIds: items is List
          ? items.whereType<String>().toList()
          : <String>[],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'productIds': productIds,
    };
  }

  WishlistModel copyWith({String? userId, List<String>? productIds}) {
    return WishlistModel(
      userId: userId ?? this.userId,
      productIds: productIds ?? this.productIds,
    );
  }
}
