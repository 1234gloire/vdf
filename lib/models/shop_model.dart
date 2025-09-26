import 'package:cloud_firestore/cloud_firestore.dart';

class ShopModel {
  const ShopModel({
    required this.id,
    required this.ownerId,
    required this.name,
    this.description = '',
    this.phoneNumber,
    this.bannerUrl,
    this.logoUrl,
    this.status = ShopStatus.pending,
    this.isPremium = false,
    this.productsCount = 0,
    this.followersCount = 0,
    this.pendingReasons = const <String>[],
    this.verificationNotes,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String name;
  final String description;
  final String? phoneNumber;
  final String? bannerUrl;
  final String? logoUrl;
  final ShopStatus status;
  final bool isPremium;
  final int productsCount;
  final int followersCount;
  final List<String> pendingReasons;
  final String? verificationNotes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isActive => status == ShopStatus.active;
  bool get isPending => status == ShopStatus.pending;
  bool get isRejected => status == ShopStatus.rejected;

  ShopModel copyWith({
    String? id,
    String? ownerId,
    String? name,
    String? description,
    String? phoneNumber,
    String? bannerUrl,
    String? logoUrl,
    ShopStatus? status,
    bool? isPremium,
    int? productsCount,
    int? followersCount,
    List<String>? pendingReasons,
    String? verificationNotes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ShopModel(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      description: description ?? this.description,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      bannerUrl: bannerUrl ?? this.bannerUrl,
      logoUrl: logoUrl ?? this.logoUrl,
      status: status ?? this.status,
      isPremium: isPremium ?? this.isPremium,
      productsCount: productsCount ?? this.productsCount,
      followersCount: followersCount ?? this.followersCount,
      pendingReasons: pendingReasons ?? this.pendingReasons,
      verificationNotes: verificationNotes ?? this.verificationNotes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory ShopModel.fromMap(Map<String, dynamic> map, {required String id}) {
    return ShopModel(
      id: id,
      ownerId: map['ownerId'] as String? ?? '',
      name: map['name'] as String? ?? 'Boutique',
      description: map['description'] as String? ?? '',
      phoneNumber: map['phoneNumber'] as String?,
      bannerUrl: map['bannerUrl'] as String?,
      logoUrl: map['logoUrl'] as String?,
      status: _parseStatus(map['status']),
      isPremium: map['isPremium'] as bool? ?? false,
      productsCount: (map['productsCount'] as num?)?.toInt() ?? 0,
      followersCount: (map['followersCount'] as num?)?.toInt() ?? 0,
      pendingReasons: _parseStringList(map['pendingReasons']),
      verificationNotes: map['verificationNotes'] as String?,
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
    );
  }

  factory ShopModel.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    return ShopModel.fromMap(doc.data() ?? <String, dynamic>{}, id: doc.id);
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'ownerId': ownerId,
      'name': name,
      'description': description,
      'phoneNumber': phoneNumber,
      'bannerUrl': bannerUrl,
      'logoUrl': logoUrl,
      'status': status.name,
      'isPremium': isPremium,
      'productsCount': productsCount,
      'followersCount': followersCount,
      'pendingReasons': pendingReasons,
      'verificationNotes': verificationNotes,
      'createdAt': createdAt,
      'updatedAt': updatedAt ?? DateTime.now(),
    };
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }

  static ShopStatus _parseStatus(dynamic value) {
    if (value is String) {
      switch (value.toLowerCase()) {
        case 'active':
          return ShopStatus.active;
        case 'rejected':
          return ShopStatus.rejected;
        case 'pending':
        default:
          return ShopStatus.pending;
      }
    }
    return ShopStatus.pending;
  }

  static List<String> _parseStringList(dynamic value) {
    if (value is List) {
      return value.whereType<String>().toList();
    }
    return const <String>[];
  }
}

enum ShopStatus {
  pending,
  active,
  rejected,
}
