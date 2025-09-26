import 'package:cloud_firestore/cloud_firestore.dart';

enum UserStatus {
  active,
  pending,
  suspended,
  rejected,
}

enum SellerVerificationStatus {
  notApplicable,
  pending,
  approved,
  rejected,
  underReview,
}

class UserModel {
  const UserModel({
    required this.uid,
    required this.email,
    required this.role,
    this.firstName,
    this.lastName,
    this.phoneNumber,
    this.profileImageUrl,
    this.address,
    this.city,
    this.postalCode,
    this.country = 'Sénégal',
    this.status = UserStatus.active,
    this.sellerVerificationStatus = SellerVerificationStatus.notApplicable,
    this.sellerDocuments = const <String>[],
    this.shopId,
    this.shopName,
    this.shopDescription,
    this.shopPhoneNumber,
    this.rejectionReason,
    this.verificationNotes,
    this.lastLoginAt,
    this.createdAt,
    this.updatedAt,
    this.isEmailVerified = false,
    this.isPhoneVerified = false,
    this.totalSales = 0,
    this.totalPurchases = 0,
    this.rating = 0.0,
    this.reviewCount = 0,
  });

  final String uid;
  final String email;
  final String role; // buyer, seller, admin
  final String? firstName;
  final String? lastName;
  final String? phoneNumber;
  final String? profileImageUrl;
  final String? address;
  final String? city;
  final String? postalCode;
  final String country;
  final UserStatus status;
  final SellerVerificationStatus sellerVerificationStatus;
  final List<String> sellerDocuments;
  final String? shopId;
  final String? shopName;
  final String? shopDescription;
  final String? shopPhoneNumber;
  final String? rejectionReason;
  final String? verificationNotes;
  final DateTime? lastLoginAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool isEmailVerified;
  final bool isPhoneVerified;
  final int totalSales;
  final int totalPurchases;
  final double rating;
  final int reviewCount;

  String get displayName {
    if (firstName != null && lastName != null && firstName!.isNotEmpty && lastName!.isNotEmpty) {
      return '$firstName $lastName';
    }
    if (firstName != null && firstName!.isNotEmpty) {
      return firstName!;
    }
    if (email.isNotEmpty) {
      return email.split('@').first;
    }
    return 'Utilisateur';
  }

  String get fullAddress {
    final parts = <String>[];
    if (address != null && address!.isNotEmpty) {
      parts.add(address!);
    }
    if (city != null && city!.isNotEmpty) {
      parts.add(city!);
    }
    if (postalCode != null && postalCode!.isNotEmpty) {
      parts.add(postalCode!);
    }
    if (country.isNotEmpty) {
      parts.add(country);
    }
    return parts.isEmpty ? 'Adresse indisponible' : parts.join(', ');
  }

  bool get isBuyer => role == 'buyer';
  bool get isSeller => role == 'seller';
  bool get isAdmin => role == 'admin';

  bool get isActive => status == UserStatus.active;
  bool get isPending => status == UserStatus.pending;
  bool get isSuspended => status == UserStatus.suspended;
  bool get isRejected => status == UserStatus.rejected;

  bool get canSell => isSeller && isActive && sellerVerificationStatus == SellerVerificationStatus.approved;

  bool get needsSellerVerification =>
      isSeller && sellerVerificationStatus == SellerVerificationStatus.pending;

  String get statusDisplayText {
    switch (status) {
      case UserStatus.active:
        return 'Actif';
      case UserStatus.pending:
        return 'En attente';
      case UserStatus.suspended:
        return 'Suspendu';
      case UserStatus.rejected:
        return 'Rejeté';
    }
  }

  String get sellerVerificationDisplayText {
    switch (sellerVerificationStatus) {
      case SellerVerificationStatus.notApplicable:
        return 'Non applicable';
      case SellerVerificationStatus.pending:
        return 'En attente de validation';
      case SellerVerificationStatus.approved:
        return 'Validé';
      case SellerVerificationStatus.rejected:
        return 'Rejeté';
      case SellerVerificationStatus.underReview:
        return 'En cours de révision';
    }
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    final createdAtValue = map['createdAt'];
    final updatedAtValue = map['updatedAt'];
    final lastLoginValue = map['lastLoginAt'];

    DateTime? createdAt;
    DateTime? updatedAt;
    DateTime? lastLoginAt;

    if (createdAtValue is Timestamp) {
      createdAt = createdAtValue.toDate();
    } else if (createdAtValue is DateTime) {
      createdAt = createdAtValue;
    } else if (createdAtValue is String) {
      createdAt = DateTime.tryParse(createdAtValue);
    }

    if (updatedAtValue is Timestamp) {
      updatedAt = updatedAtValue.toDate();
    } else if (updatedAtValue is DateTime) {
      updatedAt = updatedAtValue;
    } else if (updatedAtValue is String) {
      updatedAt = DateTime.tryParse(updatedAtValue);
    }

    if (lastLoginValue is Timestamp) {
      lastLoginAt = lastLoginValue.toDate();
    } else if (lastLoginValue is DateTime) {
      lastLoginAt = lastLoginValue;
    } else if (lastLoginValue is String) {
      lastLoginAt = DateTime.tryParse(lastLoginValue);
    }

    return UserModel(
      uid: map['uid'] as String,
      email: (map['email'] as String?) ?? '',
      role: (map['role'] as String?)?.toLowerCase() ?? 'buyer',
      firstName: map['firstName'] as String?,
      lastName: map['lastName'] as String?,
      phoneNumber: map['phoneNumber'] as String?,
      profileImageUrl: map['profileImageUrl'] as String?,
      address: map['address'] as String?,
      city: map['city'] as String?,
      postalCode: map['postalCode'] as String?,
      country: map['country'] as String? ?? 'Sénégal',
      status: _parseUserStatus(map['status']),
      sellerVerificationStatus: _parseSellerVerificationStatus(map['sellerVerificationStatus']),
      sellerDocuments: _parseStringList(map['sellerDocuments']) ?? const <String>[],
      shopId: map['shopId'] as String?,
      shopName: map['shopName'] as String?,
      shopDescription: map['shopDescription'] as String?,
      shopPhoneNumber: map['shopPhoneNumber'] as String?,
      rejectionReason: map['rejectionReason'] as String?,
      verificationNotes: map['verificationNotes'] as String?,
      lastLoginAt: lastLoginAt,
      createdAt: createdAt,
      updatedAt: updatedAt,
      isEmailVerified: map['isEmailVerified'] as bool? ?? false,
      isPhoneVerified: map['isPhoneVerified'] as bool? ?? false,
      totalSales: (map['totalSales'] as num?)?.toInt() ?? 0,
      totalPurchases: (map['totalPurchases'] as num?)?.toInt() ?? 0,
      rating: (map['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: (map['reviewCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'uid': uid,
      'email': email,
      'role': role,
      'firstName': firstName,
      'lastName': lastName,
      'phoneNumber': phoneNumber,
      'profileImageUrl': profileImageUrl,
      'address': address,
      'city': city,
      'postalCode': postalCode,
      'country': country,
      'status': status.name,
      'sellerVerificationStatus': sellerVerificationStatus.name,
      'sellerDocuments': sellerDocuments,
      'shopId': shopId,
      'shopName': shopName,
      'shopDescription': shopDescription,
      'shopPhoneNumber': shopPhoneNumber,
      'rejectionReason': rejectionReason,
      'verificationNotes': verificationNotes,
      'lastLoginAt': lastLoginAt,
      'createdAt': createdAt,
      'updatedAt': updatedAt ?? DateTime.now(),
      'isEmailVerified': isEmailVerified,
      'isPhoneVerified': isPhoneVerified,
      'totalSales': totalSales,
      'totalPurchases': totalPurchases,
      'rating': rating,
      'reviewCount': reviewCount,
    };
  }

  UserModel copyWith({
    String? uid,
    String? email,
    String? role,
    String? firstName,
    String? lastName,
    String? phoneNumber,
    String? profileImageUrl,
    String? address,
    String? city,
    String? postalCode,
    String? country,
    UserStatus? status,
    SellerVerificationStatus? sellerVerificationStatus,
    List<String>? sellerDocuments,
    String? shopId,
    String? shopName,
    String? shopDescription,
    String? shopPhoneNumber,
    String? rejectionReason,
    String? verificationNotes,
    DateTime? lastLoginAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isEmailVerified,
    bool? isPhoneVerified,
    int? totalSales,
    int? totalPurchases,
    double? rating,
    int? reviewCount,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      role: role ?? this.role,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      address: address ?? this.address,
      city: city ?? this.city,
      postalCode: postalCode ?? this.postalCode,
      country: country ?? this.country,
      status: status ?? this.status,
      sellerVerificationStatus: sellerVerificationStatus ?? this.sellerVerificationStatus,
      sellerDocuments: sellerDocuments ?? this.sellerDocuments,
      shopId: shopId ?? this.shopId,
      shopName: shopName ?? this.shopName,
      shopDescription: shopDescription ?? this.shopDescription,
      shopPhoneNumber: shopPhoneNumber ?? this.shopPhoneNumber,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      verificationNotes: verificationNotes ?? this.verificationNotes,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isEmailVerified: isEmailVerified ?? this.isEmailVerified,
      isPhoneVerified: isPhoneVerified ?? this.isPhoneVerified,
      totalSales: totalSales ?? this.totalSales,
      totalPurchases: totalPurchases ?? this.totalPurchases,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
    );
  }

  static UserStatus _parseUserStatus(dynamic value) {
    if (value is String) {
      switch (value.toLowerCase()) {
        case 'pending':
          return UserStatus.pending;
        case 'suspended':
          return UserStatus.suspended;
        case 'rejected':
          return UserStatus.rejected;
        case 'active':
          return UserStatus.active;
      }
    }
    return UserStatus.active;
  }

  static SellerVerificationStatus _parseSellerVerificationStatus(dynamic value) {
    if (value is String) {
      switch (value.toLowerCase()) {
        case 'pending':
          return SellerVerificationStatus.pending;
        case 'approved':
          return SellerVerificationStatus.approved;
        case 'rejected':
          return SellerVerificationStatus.rejected;
        case 'underreview':
        case 'under_review':
          return SellerVerificationStatus.underReview;
        case 'notapplicable':
        case 'not_applicable':
          return SellerVerificationStatus.notApplicable;
      }
    }
    return SellerVerificationStatus.notApplicable;
  }

  static List<String>? _parseStringList(dynamic value) {
    if (value is List) {
      return value.whereType<String>().toList();
    }
    return null;
  }
}
