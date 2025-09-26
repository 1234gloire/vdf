import 'product_model.dart';

class CartItem {
  const CartItem({required this.product, this.quantity = 1});

  final ProductModel product;
  final int quantity;

  double get lineTotal => product.price * quantity;

  CartItem copyWith({ProductModel? product, int? quantity}) {
    return CartItem(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'product': product.toMap(),
      'quantity': quantity,
    };
  }

  factory CartItem.fromMap(Map<String, dynamic> map) {
    final productMap = map['product'] as Map<String, dynamic>?;
    final productId = (productMap?['id'] as String?) ?? 'unknown';
    return CartItem(
      product: ProductModel.fromMap(productMap ?? <String, dynamic>{}, id: productId),
      quantity: (map['quantity'] as int?) ?? 1,
    );
  }
}
