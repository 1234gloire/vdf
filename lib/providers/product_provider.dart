import 'dart:async';

import 'package:flutter/material.dart';

import '../core/services/product_service.dart';
import '../core/services/shop_service.dart';
import '../models/product_model.dart';

class ProductFilters {
  const ProductFilters({
    this.searchQuery,
    this.category,
    this.subcategory,
    this.minPrice,
    this.maxPrice,
    this.sizes = const <String>[],
    this.conditions = const <String>[],
    this.colors = const <String>[],
    this.brands = const <String>[],
    this.location,
    this.isNegotiable,
    this.sortBy = ProductSortBy.newest,
  });

  final String? searchQuery;
  final String? category;
  final String? subcategory;
  final double? minPrice;
  final double? maxPrice;
  final List<String> sizes;
  final List<String> conditions;
  final List<String> colors;
  final List<String> brands;
  final String? location;
  final bool? isNegotiable;
  final ProductSortBy sortBy;

  bool get hasActiveFilters =>
      searchQuery?.isNotEmpty == true ||
      category != null ||
      subcategory != null ||
      minPrice != null ||
      maxPrice != null ||
      sizes.isNotEmpty ||
      conditions.isNotEmpty ||
      colors.isNotEmpty ||
      brands.isNotEmpty ||
      location?.isNotEmpty == true ||
      isNegotiable != null;

  ProductFilters copyWith({
    String? searchQuery,
    String? category,
    String? subcategory,
    double? minPrice,
    double? maxPrice,
    List<String>? sizes,
    List<String>? conditions,
    List<String>? colors,
    List<String>? brands,
    String? location,
    bool? isNegotiable,
    ProductSortBy? sortBy,
  }) {
    return ProductFilters(
      searchQuery: searchQuery ?? this.searchQuery,
      category: category ?? this.category,
      subcategory: subcategory ?? this.subcategory,
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      sizes: sizes ?? this.sizes,
      conditions: conditions ?? this.conditions,
      colors: colors ?? this.colors,
      brands: brands ?? this.brands,
      location: location ?? this.location,
      isNegotiable: isNegotiable ?? this.isNegotiable,
      sortBy: sortBy ?? this.sortBy,
    );
  }

  ProductFilters clear() => const ProductFilters();
}

enum ProductSortBy {
  newest('Plus récent'),
  oldest('Plus ancien'),
  priceLowToHigh('Prix croissant'),
  priceHighToLow('Prix décroissant'),
  mostViewed('Plus vus'),
  mostFavorited('Plus favoris');

  const ProductSortBy(this.label);
  final String label;
}

class ProductProvider extends ChangeNotifier {
  ProductProvider({ProductService? productService, ShopService? shopService})
      : _productService = productService ?? ProductService(),
        _shopService = shopService ?? ShopService();

  final ProductService _productService;
  final ShopService _shopService;

  final List<ProductModel> _allProducts = <ProductModel>[];
  List<ProductModel> _filteredProducts = <ProductModel>[];
  ProductFilters _filters = const ProductFilters();
  bool _isLoading = false;
  String? _errorMessage;
  bool _disposed = false;
  String? _currentSellerId;
  String? _currentShopId;
  StreamSubscription<List<ProductModel>>? _subscription;

  List<ProductModel> get products => List.unmodifiable(_filteredProducts);
  List<ProductModel> get allProducts => List.unmodifiable(_allProducts);
  ProductFilters get filters => _filters;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasResults => _filteredProducts.isNotEmpty;
  int get totalCount => _allProducts.length;
  int get filteredCount => _filteredProducts.length;

  List<ProductModel> get availableProducts =>
      _allProducts.where((product) => product.isAvailable).toList();
  List<ProductModel> get unavailableProducts =>
      _allProducts.where((product) => !product.isAvailable).toList();
  int get totalViews =>
      _allProducts.fold<int>(0, (sum, product) => sum + product.views);
  int get totalFavorites =>
      _allProducts.fold<int>(0, (sum, product) => sum + product.favorites);

  Future<void> listenToProducts({String? sellerId, String? shopId, bool forceRefresh = false}) async {
    if (!forceRefresh &&
        _subscription != null &&
        _currentSellerId == sellerId &&
        _currentShopId == shopId) {
      return;
    }
    await _subscription?.cancel();
    _currentSellerId = sellerId;
    _currentShopId = shopId;
    _setLoading(true);
    _subscription =
        _productService.watchProducts(sellerId: sellerId, shopId: shopId).listen(
      (products) {
        _allProducts
          ..clear()
          ..addAll(products);
        _applyFilters();
        _errorMessage = null;
        _setLoading(false);
        _notify();
      },
      onError: (error) {
        _errorMessage = 'Impossible de charger les produits.';
        _setLoading(false);
      },
    );
  }

  Future<void> refresh({String? sellerId, String? shopId}) {
    return listenToProducts(
      sellerId: sellerId,
      shopId: shopId,
      forceRefresh: true,
    );
  }

  Future<List<ProductModel>> fetchProductsForShop(
    String shopId, {
    bool onlyAvailable = true,
  }) async {
    try {
      return await _productService.fetchProducts(
        shopId: shopId,
        onlyAvailable: onlyAvailable,
      );
    } catch (error) {
      return <ProductModel>[];
    }
  }

  void updateFilters(ProductFilters filters) {
    _filters = filters;
    _applyFilters();
    _notify();
  }

  void clearFilters() {
    _filters = const ProductFilters();
    _applyFilters();
    _notify();
  }

  void updateSearchQuery(String? query) {
    final normalized = query?.trim();
    _filters = _filters.copyWith(
      searchQuery: (normalized == null || normalized.isEmpty) ? null : normalized,
    );
    _applyFilters();
    _notify();
  }

  void updateCategory(String? category) {
    _filters = _filters.copyWith(category: category, subcategory: null);
    _applyFilters();
    _notify();
  }

  void updateSubcategory(String? subcategory) {
    _filters = _filters.copyWith(subcategory: subcategory);
    _applyFilters();
    _notify();
  }

  void updatePriceRange(double? minPrice, double? maxPrice) {
    _filters = _filters.copyWith(minPrice: minPrice, maxPrice: maxPrice);
    _applyFilters();
    _notify();
  }

  void toggleSize(String size) {
    final sizes = List<String>.from(_filters.sizes);
    if (sizes.contains(size)) {
      sizes.remove(size);
    } else {
      sizes.add(size);
    }
    _filters = _filters.copyWith(sizes: sizes);
    _applyFilters();
    _notify();
  }

  void toggleCondition(String condition) {
    final conditions = List<String>.from(_filters.conditions);
    if (conditions.contains(condition)) {
      conditions.remove(condition);
    } else {
      conditions.add(condition);
    }
    _filters = _filters.copyWith(conditions: conditions);
    _applyFilters();
    _notify();
  }

  void toggleColor(String color) {
    final colors = List<String>.from(_filters.colors);
    if (colors.contains(color)) {
      colors.remove(color);
    } else {
      colors.add(color);
    }
    _filters = _filters.copyWith(colors: colors);
    _applyFilters();
    _notify();
  }

  void toggleBrand(String brand) {
    final brands = List<String>.from(_filters.brands);
    if (brands.contains(brand)) {
      brands.remove(brand);
    } else {
      brands.add(brand);
    }
    _filters = _filters.copyWith(brands: brands);
    _applyFilters();
    _notify();
  }

  void updateLocation(String? location) {
    _filters = _filters.copyWith(location: location);
    _applyFilters();
    _notify();
  }

  void updateNegotiable(bool? isNegotiable) {
    _filters = _filters.copyWith(isNegotiable: isNegotiable);
    _applyFilters();
    _notify();
  }

  void updateSortBy(ProductSortBy sortBy) {
    _filters = _filters.copyWith(sortBy: sortBy);
    _applyFilters();
    _notify();
  }

  void _applyFilters() {
    var filtered = List<ProductModel>.from(_allProducts);

    filtered = filtered.where((product) => product.isAvailable).toList();

    if (_filters.searchQuery?.isNotEmpty == true) {
      final query = _filters.searchQuery!.toLowerCase();
      filtered = filtered.where((product) {
        return product.title.toLowerCase().contains(query) ||
            product.description.toLowerCase().contains(query) ||
            product.brand?.toLowerCase().contains(query) == true ||
            product.tags.any((tag) => tag.toLowerCase().contains(query));
      }).toList();
    }

    if (_filters.category != null) {
      filtered =
          filtered.where((product) => product.category == _filters.category).toList();
    }

    if (_filters.subcategory != null) {
      filtered = filtered
          .where((product) => product.subcategory == _filters.subcategory)
          .toList();
    }

    if (_filters.minPrice != null) {
      filtered =
          filtered.where((product) => product.price >= _filters.minPrice!).toList();
    }
    if (_filters.maxPrice != null) {
      filtered =
          filtered.where((product) => product.price <= _filters.maxPrice!).toList();
    }

    if (_filters.sizes.isNotEmpty) {
      filtered = filtered
          .where((product) => product.size != null && _filters.sizes.contains(product.size))
          .toList();
    }

    if (_filters.conditions.isNotEmpty) {
      filtered = filtered
          .where((product) =>
              product.condition != null && _filters.conditions.contains(product.condition))
          .toList();
    }

    if (_filters.colors.isNotEmpty) {
      filtered = filtered
          .where((product) =>
              product.color != null && _filters.colors.contains(product.color))
          .toList();
    }

    if (_filters.brands.isNotEmpty) {
      filtered = filtered
          .where((product) =>
              product.brand != null && _filters.brands.contains(product.brand))
          .toList();
    }

    if (_filters.location?.isNotEmpty == true) {
      final locationQuery = _filters.location!.toLowerCase();
      filtered = filtered
          .where((product) =>
              product.sellerLocation?.toLowerCase().contains(locationQuery) == true)
          .toList();
    }

    if (_filters.isNegotiable != null) {
      filtered =
          filtered.where((product) => product.isNegotiable == _filters.isNegotiable).toList();
    }

    switch (_filters.sortBy) {
      case ProductSortBy.newest:
        filtered.sort((a, b) =>
            (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
        break;
      case ProductSortBy.oldest:
        filtered.sort((a, b) =>
            (a.createdAt ?? DateTime(0)).compareTo(b.createdAt ?? DateTime(0)));
        break;
      case ProductSortBy.priceLowToHigh:
        filtered.sort((a, b) => a.price.compareTo(b.price));
        break;
      case ProductSortBy.priceHighToLow:
        filtered.sort((a, b) => b.price.compareTo(a.price));
        break;
      case ProductSortBy.mostViewed:
        filtered.sort((a, b) => b.views.compareTo(a.views));
        break;
      case ProductSortBy.mostFavorited:
        filtered.sort((a, b) => b.favorites.compareTo(a.favorites));
        break;
    }

    _filteredProducts = filtered;
  }

  ProductModel? findById(String id) {
    try {
      return _allProducts.firstWhere((product) => product.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<ProductModel?> fetchProduct(String id) async {
    final cached = findById(id);
    if (cached != null) {
      await incrementViews(id);
      return cached;
    }
    final product = await _productService.fetchProduct(id);
    if (product != null) {
      _allProducts.removeWhere((item) => item.id == product.id);
      _allProducts.add(product);
      _applyFilters();
      _notify();
      await incrementViews(id);
    }
    return product;
  }

  Future<void> incrementViews(String productId) async {
    try {
      await _productService.incrementViews(productId);
      final index = _allProducts.indexWhere((product) => product.id == productId);
      if (index != -1) {
        _allProducts[index] =
            _allProducts[index].copyWith(views: _allProducts[index].views + 1);
        _applyFilters();
        _notify();
      }
    } catch (_) {
      // Ignore silently
    }
  }

  Future<String?> addProduct({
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
    try {
      await _productService.addProduct(
        sellerId: sellerId,
        shopId: shopId,
        title: title,
        price: price,
        description: description,
        images: images,
        category: category,
        subcategory: subcategory,
        brand: brand,
        size: size,
        condition: condition,
        color: color,
        material: material,
        gender: gender,
        sellerName: sellerName,
        sellerLocation: sellerLocation,
        isAvailable: isAvailable,
        isNegotiable: isNegotiable,
        tags: tags,
      );
      if (shopId != null) {
        await _shopService.incrementProductCount(shopId, delta: 1);
      }
      return null;
    } catch (error) {
      return "Impossible d'ajouter le produit: ${error.toString()}";
    }
  }

  Future<String?> updateProduct(String productId, Map<String, dynamic> data) async {
    try {
      data['updatedAt'] = DateTime.now();
      await _productService.updateProduct(productId, data);
      return null;
    } catch (error) {
      return "Impossible de mettre à jour le produit: ${error.toString()}";
    }
  }

  Future<String?> toggleAvailability(String productId) async {
    final product = findById(productId);
    if (product == null) {
      return 'Produit non trouvé';
    }
    return updateProduct(productId, <String, dynamic>{'isAvailable': !product.isAvailable});
  }

  Future<String?> deleteProduct(String productId) async {
    try {
      await _productService.deleteProduct(productId);
      return null;
    } catch (error) {
      return "Impossible de supprimer le produit: ${error.toString()}";
    }
  }

  List<String> getAvailableBrands() {
    return _allProducts
        .where((product) => product.brand?.isNotEmpty == true)
        .map((product) => product.brand!)
        .toSet()
        .toList()
      ..sort();
  }

  List<String> getAvailableLocations() {
    return _allProducts
        .where((product) => product.sellerLocation?.isNotEmpty == true)
        .map((product) => product.sellerLocation!)
        .toSet()
        .toList()
      ..sort();
  }

  double get minPrice =>
      _allProducts.isEmpty ? 0 : _allProducts.map((product) => product.price).reduce((a, b) => a < b ? a : b);
  double get maxPrice =>
      _allProducts.isEmpty ? 0 : _allProducts.map((product) => product.price).reduce((a, b) => a > b ? a : b);

  void reset() {
    _subscription?.cancel();
    _subscription = null;
    _currentSellerId = null;
    _allProducts.clear();
    _filteredProducts.clear();
    _filters = const ProductFilters();
    _errorMessage = null;
    _setLoading(false);
  }

  void _setLoading(bool value) {
    if (_isLoading == value) {
      return;
    }
    _isLoading = value;
    _notify();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription?.cancel();
    super.dispose();
  }
}
