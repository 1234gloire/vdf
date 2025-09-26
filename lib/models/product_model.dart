import 'package:cloud_firestore/cloud_firestore.dart';

class ProductModel {
  const ProductModel({
    required this.id,
    required this.title,
    required this.price,
    this.description = '',
    this.images = const <String>[],
    this.category,
    this.subcategory,
    this.brand,
    this.size,
    this.condition,
    this.color,
    this.material,
    this.gender,
    this.sellerId,
    this.sellerName,
    this.shopId,
    this.sellerLocation,
    this.isAvailable = true,
    this.isNegotiable = false,
    this.views = 0,
    this.favorites = 0,
    this.tags = const <String>[],
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final double price;
  final String description;
  final List<String> images;
  final String? category;
  final String? subcategory;
  final String? brand;
  final String? size;
  final String? condition;
  final String? color;
  final String? material;
  final String? gender;
  final String? sellerId;
  final String? sellerName;
  final String? shopId;
  final String? sellerLocation;
  final bool isAvailable;
  final bool isNegotiable;
  final int views;
  final int favorites;
  final List<String> tags;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String get primaryImage => images.isNotEmpty ? images.first : '';
  bool get hasMultipleImages => images.length > 1;
  String get displayCondition => condition ?? 'État non précisé';
  String get displaySize => size ?? 'Taille non précisée';
  String get displayLocation => sellerLocation ?? 'Localisation non précisée';

  factory ProductModel.fromMap(Map<String, dynamic> map, {required String id}) {
    final List<String> imageList = _parseStringList(map['images']) ??
        _singleToList(map['imageUrl']);

    return ProductModel(
      id: id,
      title: (map['title'] as String?) ?? (map['name'] as String?) ?? 'Sans titre',
      price: _parsePrice(map['price']),
      description: (map['description'] as String?) ?? '',
      images: imageList,
      category: map['category'] as String?,
      subcategory: map['subcategory'] as String?,
      brand: map['brand'] as String?,
      size: map['size'] as String?,
      condition: map['condition'] as String?,
      color: map['color'] as String?,
      material: map['material'] as String?,
      gender: map['gender'] as String?,
      sellerId: map['sellerId'] as String?,
      sellerName: map['sellerName'] as String?,
      shopId: map['shopId'] as String?,
      sellerLocation: map['sellerLocation'] as String?,
      isAvailable: (map['isAvailable'] as bool?) ?? true,
      isNegotiable: (map['isNegotiable'] as bool?) ?? false,
      views: (map['views'] as int?) ?? 0,
      favorites: (map['favorites'] as int?) ?? 0,
      tags: _parseStringList(map['tags']) ?? const <String>[],
      createdAt: _parseDateTime(map['createdAt']),
      updatedAt: _parseDateTime(map['updatedAt']),
    );
  }

  factory ProductModel.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    return ProductModel.fromMap(doc.data() ?? <String, dynamic>{}, id: doc.id);
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'price': price,
      'description': description,
      'images': images,
      'category': category,
      'subcategory': subcategory,
      'brand': brand,
      'size': size,
      'condition': condition,
      'color': color,
      'material': material,
      'gender': gender,
      'sellerId': sellerId,
      'sellerName': sellerName,
      'shopId': shopId,
      'sellerLocation': sellerLocation,
      'isAvailable': isAvailable,
      'isNegotiable': isNegotiable,
      'views': views,
      'favorites': favorites,
      'tags': tags,
      'createdAt': createdAt,
      'updatedAt': updatedAt ?? DateTime.now(),
    };
  }

  ProductModel copyWith({
    String? id,
    String? title,
    double? price,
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
    String? sellerId,
    String? sellerName,
    String? shopId,
    String? sellerLocation,
    bool? isAvailable,
    bool? isNegotiable,
    int? views,
    int? favorites,
    List<String>? tags,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ProductModel(
      id: id ?? this.id,
      title: title ?? this.title,
      price: price ?? this.price,
      description: description ?? this.description,
      images: images ?? this.images,
      category: category ?? this.category,
      subcategory: subcategory ?? this.subcategory,
      brand: brand ?? this.brand,
      size: size ?? this.size,
      condition: condition ?? this.condition,
      color: color ?? this.color,
      material: material ?? this.material,
      gender: gender ?? this.gender,
      sellerId: sellerId ?? this.sellerId,
      sellerName: sellerName ?? this.sellerName,
      shopId: shopId ?? this.shopId,
      sellerLocation: sellerLocation ?? this.sellerLocation,
      isAvailable: isAvailable ?? this.isAvailable,
      isNegotiable: isNegotiable ?? this.isNegotiable,
      views: views ?? this.views,
      favorites: favorites ?? this.favorites,
      tags: tags ?? this.tags,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static double _parsePrice(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value) ?? 0;
    }
    return 0;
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

  static List<String>? _parseStringList(dynamic value) {
    if (value is List) {
      return value.whereType<String>().toList();
    }
    return null;
  }

  static List<String> _singleToList(dynamic value) {
    if (value is String && value.isNotEmpty) {
      return <String>[value];
    }
    return <String>[];
  }

  static const List<String> categories = <String>[
    'Homme',
    'Femme',
    'Enfant',
    'Accessoires',
    'Chaussures',
    'Sacs',
  ];

  static const Map<String, List<String>> subcategoriesByCategory = <String, List<String>>{
    'Homme': <String>['T-shirt', 'Chemise', 'Pantalon', 'Jean', 'Veste', 'Pull', 'Short', 'Costume'],
    'Femme': <String>['T-shirt', 'Chemisier', 'Robe', 'Jupe', 'Pantalon', 'Jean', 'Veste', 'Pull', 'Lingerie'],
    'Enfant': <String>['T-shirt', 'Pantalon', 'Robe', 'Short', 'Pyjama', 'Manteau'],
    'Accessoires': <String>['Ceinture', 'Écharpe', 'Chapeau', 'Bijoux', 'Montre'],
    'Chaussures': <String>['Sneakers', 'Bottes', 'Sandales', 'Chaussures de ville', 'Baskets'],
    'Sacs': <String>['Sac à main', 'Sac à dos', 'Pochette', 'Sac de voyage'],
  };

  static const List<String> conditions = <String>[
    'Neuf avec étiquettes',
    'Très bon état',
    'Bon état',
    'État correct',
    'Pour pièces/réparation',
  ];

  static const List<String> sizes = <String>[
    'XS', 'S', 'M', 'L', 'XL', 'XXL',
    '34', '36', '38', '40', '42', '44', '46', '48', '50',
    '35', '36', '37', '38', '39', '40', '41', '42', '43', '44', '45',
  ];

  static const List<String> colors = <String>[
    'Noir', 'Blanc', 'Gris', 'Bleu', 'Rouge', 'Vert', 'Jaune',
    'Orange', 'Violet', 'Rose', 'Marron', 'Beige', 'Multicolore',
  ];

  static const List<String> materials = <String>[
    'Coton', 'Polyester', 'Laine', 'Soie', 'Lin', 'Cuir',
    'Denim', 'Velours', 'Cachemire', 'Viscose', 'Élasthanne',
  ];
}
