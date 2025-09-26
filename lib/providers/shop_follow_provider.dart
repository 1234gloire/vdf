import 'package:flutter/material.dart';

import '../core/services/shop_follow_service.dart';

class ShopFollowProvider extends ChangeNotifier {
  ShopFollowProvider({ShopFollowService? shopFollowService})
      : _shopFollowService = shopFollowService ?? ShopFollowService();

  final ShopFollowService _shopFollowService;

  String? _userId;
  final Set<String> _followedShopIds = <String>{};
  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  void attachUser(String? userId) {
    if (_userId == userId) {
      return;
    }

    _userId = userId;
    _followedShopIds.clear();
    _error = null;

    if (_userId != null) {
      _loadFollowedShops();
    } else {
      notifyListeners();
    }
  }

  Future<void> _loadFollowedShops() async {
    if (_userId == null) {
      return;
    }
    _setLoading(true);
    try {
      final ids = await _shopFollowService.fetchFollowedShopIds(_userId!);
      _followedShopIds
        ..clear()
        ..addAll(ids);
      _error = null;
      notifyListeners();
    } catch (error) {
      _error = 'Impossible de charger les boutiques suivies: $error';
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  bool isFollowing(String shopId) => _followedShopIds.contains(shopId);

  Future<bool> follow(String shopId) async {
    final userId = _userId;
    if (userId == null) {
      return false;
    }
    try {
      await _shopFollowService.followShop(userId, shopId);
      _followedShopIds.add(shopId);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> unfollow(String shopId) async {
    final userId = _userId;
    if (userId == null) {
      return false;
    }
    try {
      await _shopFollowService.unfollowShop(userId, shopId);
      _followedShopIds.remove(shopId);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> toggleFollow(String shopId) async {
    if (isFollowing(shopId)) {
      return await unfollow(shopId);
    }
    return await follow(shopId);
  }

  void _setLoading(bool value) {
    if (_isLoading != value) {
      _isLoading = value;
      notifyListeners();
    }
  }
}
