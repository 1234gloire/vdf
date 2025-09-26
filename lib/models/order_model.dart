import 'package:cloud_firestore/cloud_firestore.dart';

import 'cart_item.dart';

enum OrderStatus { pending, confirmed, shipped, delivered, cancelled }

class OrderModel {
  const OrderModel({
    required this.id,
    required this.userId,
    required this.sellerId,
    required this.items,
    required this.totalAmount,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String sellerId;
  final List<CartItem> items;
  final double totalAmount;
  final OrderStatus status;
  final DateTime createdAt;

  factory OrderModel.fromMap(Map<String, dynamic> map, {required String id}) {
    return OrderModel(
      id: id,
      userId: (map['userId'] as String?) ?? 'unknown',
      sellerId: (map['sellerId'] as String?) ?? 'unknown',
      items: _parseItems(map['items']),
      totalAmount: _parseDouble(map['totalAmount']),
      status: _parseStatus(map['status']),
      createdAt: _parseDateTime(map['createdAt']) ?? DateTime.now(),
    );
  }

  factory OrderModel.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    return OrderModel.fromMap(doc.data() ?? <String, dynamic>{}, id: doc.id);
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'sellerId': sellerId,
      'items': items.map((item) => item.toMap()).toList(),
      'totalAmount': totalAmount,
      'status': status.name,
      'createdAt': createdAt,
    };
  }

  OrderModel copyWith({
    String? id,
    String? userId,
    String? sellerId,
    List<CartItem>? items,
    double? totalAmount,
    OrderStatus? status,
    DateTime? createdAt,
  }) {
    return OrderModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      sellerId: sellerId ?? this.sellerId,
      items: items ?? this.items,
      totalAmount: totalAmount ?? this.totalAmount,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  static List<CartItem> _parseItems(dynamic value) {
    if (value is List) {
      return value
          .whereType<Map<String, dynamic>>()
          .map((item) => CartItem.fromMap(item))
          .toList();
    }
    return <CartItem>[];
  }

  static double _parseDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value) ?? 0;
    }
    return 0;
  }

  static OrderStatus _parseStatus(dynamic value) {
    if (value is String) {
      return OrderStatus.values.firstWhere(
        (status) => status.name == value,
        orElse: () => OrderStatus.pending,
      );
    }
    return OrderStatus.pending;
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value is DateTime) {
      return value;
    }
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }

  static List<OrderModel> sampleOrders(String userId) {
    return [
      OrderModel(
        id: 'o1',
        userId: userId,
        sellerId: 'seller_demo',
        items: const [],
        totalAmount: 129.99,
        status: OrderStatus.pending,
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
      OrderModel(
        id: 'o2',
        userId: userId,
        sellerId: 'seller_demo',
        items: const [],
        totalAmount: 89.5,
        status: OrderStatus.delivered,
        createdAt: DateTime.now().subtract(const Duration(days: 5)),
      ),
    ];
  }
}
