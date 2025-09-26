import 'dart:async';

import 'package:flutter/material.dart';

import '../core/services/wishlist_service.dart';

class WishlistProvider extends ChangeNotifier {
  WishlistProvider({WishlistService? wishlistService})
      : _wishlistService = wishlistService ?? WishlistService();

  final WishlistService _wishlistService;

  final Set<String> _productIds = <String>{};
  StreamSubscription<List<String>>? _subscription;
  String? _userId;
  bool _disposed = false;

  List<String> get productIds => List.unmodifiable(_productIds);
  bool get isAnonymous => _userId == null;

  void attachUser(String? userId) {
    if (_userId == userId) {
      return;
    }
    _subscription?.cancel();
    _productIds.clear();
    _userId = userId;
    if (userId == null) {
      _notify();
      return;
    }
    _subscription = _wishlistService.watchWishlist(userId).listen(
      (items) {
        _productIds
          ..clear()
          ..addAll(items);
        _notify();
      },
      onError: (_) {
        // Conserver l'état local et laisser l'utilisateur relancer plus tard.
      },
    );
  }

  bool isInWishlist(String productId) => _productIds.contains(productId);

  Future<String?> toggle(String productId) async {
    if (_userId == null) {
      // Mode invité : garder la logique locale.
      if (_productIds.remove(productId)) {
        _notify();
        return null;
      }
      _productIds.add(productId);
      _notify();
      return null;
    }

    final userId = _userId!;
    final alreadyAdded = _productIds.contains(productId);
    if (alreadyAdded) {
      _productIds.remove(productId);
      _notify();
      try {
        await _wishlistService.removeProduct(userId, productId);
        return null;
      } catch (error) {
        _productIds.add(productId);
        _notify();
        return 'Impossible de retirer le produit de la wishlist.';
      }
    } else {
      _productIds.add(productId);
      _notify();
      try {
        await _wishlistService.addProduct(userId, productId);
        return null;
      } catch (error) {
        _productIds.remove(productId);
        _notify();
        return 'Impossible d\'ajouter le produit à la wishlist.';
      }
    }
  }

  Future<void> clear() async {
    _productIds.clear();
    _notify();
    final userId = _userId;
    if (userId != null) {
      await _wishlistService.clear(userId);
    }
  }

  void reset() {
    _subscription?.cancel();
    _subscription = null;
    _productIds.clear();
    _userId = null;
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
