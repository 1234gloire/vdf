import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../core/services/shop_service.dart';
import '../models/shop_model.dart';

class ShopProvider extends ChangeNotifier {
  ShopProvider({ShopService? shopService})
      : _shopService = shopService ?? ShopService();

  final ShopService _shopService;

  final List<ShopModel> _shops = <ShopModel>[];
  final Map<String, ShopModel> _shopCache = <String, ShopModel>{};
  bool _isLoading = false;
  bool _hasMore = true;
  String? _error;
  DocumentSnapshot<Map<String, dynamic>>? _lastDocument;

  List<ShopModel> get shops => List<ShopModel>.unmodifiable(_shops);
  bool get isLoading => _isLoading;
  bool get hasMore => _hasMore;
  String? get error => _error;

  Future<void> loadShops({bool refresh = false, bool premiumOnly = false}) async {
    if (_isLoading) {
      return;
    }

    if (refresh) {
      _shops.clear();
      _hasMore = true;
      _lastDocument = null;
      _error = null;
    }

    if (!_hasMore) {
      return;
    }

    _setLoading(true);
    try {
      const pageSize = 20;
      final querySnapshot = await _shopService.getShopSnapshot(
        onlyPremium: premiumOnly,
        startAfter: _lastDocument,
        limit: pageSize,
      );

      final shops = querySnapshot.docs.map(ShopModel.fromDocument).toList();

      _error = null;

      if (refresh) {
        _shops
          ..clear()
          ..addAll(shops);
      } else {
        _shops.addAll(shops);
      }

      for (final shop in shops) {
        _shopCache[shop.id] = shop;
      }

      if (querySnapshot.docs.isNotEmpty) {
        _lastDocument = querySnapshot.docs.last;
        _hasMore = querySnapshot.docs.length == pageSize;
      } else {
        _hasMore = false;
      }

      notifyListeners();
    } catch (error) {
      _error = 'Impossible de charger les boutiques: $error';
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  Future<ShopModel?> fetchShop(String shopId) async {
    if (_shopCache.containsKey(shopId)) {
      return _shopCache[shopId];
    }
    final shop = await _shopService.getShopById(shopId);
    if (shop != null) {
      _shopCache[shopId] = shop;
    }
    return shop;
  }

  Future<String?> updateShop(String shopId, Map<String, dynamic> data) async {
    try {
      await _shopService.updateShop(shopId, data);
      final updated = await _shopService.getShopById(shopId);
      if (updated != null) {
        _shopCache[shopId] = updated;
        final index = _shops.indexWhere((shop) => shop.id == shopId);
        if (index != -1) {
          _shops[index] = updated;
          notifyListeners();
        }
      }
      return null;
    } catch (error) {
      return 'Impossible de mettre à jour la boutique: $error';
    }
  }

  Future<String?> updateStatus(
    String shopId,
    ShopStatus status, {
    List<String>? reasons,
    String? notes,
    bool? isPremium,
  }) async {
    try {
      await _shopService.updateShopStatus(
        shopId,
        status,
        reasons: reasons,
        notes: notes,
        isPremium: isPremium,
      );
      final updated = await _shopService.getShopById(shopId);
      if (updated != null) {
        _shopCache[shopId] = updated;
        final index = _shops.indexWhere((shop) => shop.id == shopId);
        if (index != -1) {
          _shops[index] = updated;
        }
        notifyListeners();
      }
      return null;
    } catch (error) {
      return 'Impossible de modifier le statut: $error';
    }
  }

  void _setLoading(bool value) {
    if (_isLoading != value) {
      _isLoading = value;
      notifyListeners();
    }
  }
}
