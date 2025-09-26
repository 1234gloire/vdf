import 'dart:async';

import 'package:flutter/material.dart';

import '../core/services/order_service.dart';
import '../models/cart_item.dart';
import '../models/order_model.dart';

enum _OrderScope { none, user, seller }

class OrderProvider extends ChangeNotifier {
  OrderProvider({OrderService? orderService})
      : _orderService = orderService ?? OrderService();

  final OrderService _orderService;

  final List<OrderModel> _orders = <OrderModel>[];
  bool _isLoading = false;
  String? _errorMessage;
  bool _disposed = false;
  String? _currentContextId;
  _OrderScope _currentScope = _OrderScope.none;
  StreamSubscription<List<OrderModel>>? _subscription;

  List<OrderModel> get orders => List.unmodifiable(_orders);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get pendingOrdersCount =>
      _orders.where((order) => order.status == OrderStatus.pending).length;
  int get deliveredOrdersCount =>
      _orders.where((order) => order.status == OrderStatus.delivered).length;

  Future<void> listenToUserOrders(String userId) {
    return _listenToOrders(scope: _OrderScope.user, contextId: userId);
  }

  Future<void> listenToSellerOrders(String sellerId) {
    return _listenToOrders(scope: _OrderScope.seller, contextId: sellerId);
  }

  Future<void> _listenToOrders({
    required _OrderScope scope,
    required String contextId,
  }) async {
    if (_subscription != null &&
        _currentScope == scope &&
        _currentContextId == contextId) {
      return;
    }
    await _subscription?.cancel();
    _currentScope = scope;
    _currentContextId = contextId;
    _setLoading(true);

    final stream = scope == _OrderScope.user
        ? _orderService.watchOrdersForUser(contextId)
        : _orderService.watchOrdersForSeller(contextId);

    _subscription = stream.listen(
      (orders) {
        _orders
          ..clear()
          ..addAll(orders);
        _errorMessage = null;
        _setLoading(false);
        _notify();
      },
      onError: (error) {
        _errorMessage = 'Impossible de récupérer les commandes.';
        _setLoading(false);
      },
    );
  }

  Future<String> createOrder({
    required String userId,
    required List<CartItem> cartItems,
  }) async {
    if (cartItems.isEmpty) {
      throw Exception('Le panier est vide.');
    }
    String? sellerId;
    for (final item in cartItems) {
      final id = item.product.sellerId;
      if (id != null && id.isNotEmpty) {
        sellerId = id;
        break;
      }
    }
    if (sellerId == null || sellerId.isEmpty) {
      throw Exception('Impossible de déterminer le vendeur pour cette commande.');
    }
    return _orderService.createOrder(
      userId: userId,
      sellerId: sellerId,
      items: cartItems,
    );
  }

  Future<void> updateStatus(String orderId, OrderStatus status) {
    return _orderService.updateOrderStatus(orderId, status);
  }

  void reset() {
    _subscription?.cancel();
    _subscription = null;
    _currentScope = _OrderScope.none;
    _currentContextId = null;
    _orders.clear();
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
