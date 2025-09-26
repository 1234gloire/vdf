enum PaymentStatus { pending, succeeded, failed, refunded }

enum PaymentMethod { card, paypal, mobileMoney, cashOnDelivery }

class PaymentModel {
  const PaymentModel({
    required this.id,
    required this.orderId,
    required this.amount,
    required this.status,
    required this.method,
    required this.createdAt,
    this.transactionReference,
  });

  final String id;
  final String orderId;
  final double amount;
  final PaymentStatus status;
  final PaymentMethod method;
  final DateTime createdAt;
  final String? transactionReference;

  factory PaymentModel.fromMap(Map<String, dynamic> map, {required String id}) {
    return PaymentModel(
      id: id,
      orderId: (map['orderId'] as String?) ?? 'unknown',
      amount: _parseDouble(map['amount']),
      status: _parseStatus(map['status']),
      method: _parseMethod(map['method']),
      createdAt: _parseDateTime(map['createdAt']) ?? DateTime.now(),
      transactionReference: map['transactionReference'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'orderId': orderId,
      'amount': amount,
      'status': status.name,
      'method': method.name,
      'createdAt': createdAt.toIso8601String(),
      'transactionReference': transactionReference,
    };
  }

  PaymentModel copyWith({
    String? id,
    String? orderId,
    double? amount,
    PaymentStatus? status,
    PaymentMethod? method,
    DateTime? createdAt,
    String? transactionReference,
  }) {
    return PaymentModel(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      amount: amount ?? this.amount,
      status: status ?? this.status,
      method: method ?? this.method,
      createdAt: createdAt ?? this.createdAt,
      transactionReference: transactionReference ?? this.transactionReference,
    );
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

  static PaymentStatus _parseStatus(dynamic value) {
    if (value is String) {
      return PaymentStatus.values.firstWhere(
        (status) => status.name == value,
        orElse: () => PaymentStatus.pending,
      );
    }
    return PaymentStatus.pending;
  }

  static PaymentMethod _parseMethod(dynamic value) {
    if (value is String) {
      return PaymentMethod.values.firstWhere(
        (method) => method.name == value,
        orElse: () => PaymentMethod.card,
      );
    }
    return PaymentMethod.card;
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value is DateTime) {
      return value;
    }
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}
