import 'package:flutter/material.dart';

import '../core/services/admin_service.dart';
import '../models/product_model.dart';
import '../models/shop_model.dart';
import '../models/user_model.dart';

class AdminProvider extends ChangeNotifier {
  AdminProvider({AdminService? adminService})
      : _adminService = adminService ?? AdminService();

  final AdminService _adminService;

  AdminStats? _stats;
  List<UserModel> _users = <UserModel>[];
  List<UserModel> _pendingSellers = <UserModel>[];
  List<ProductModel> _reportedProducts = <ProductModel>[];
  List<ShopModel> _shops = <ShopModel>[];
  List<ShopModel> _pendingShops = <ShopModel>[];
  final Map<String, ShopModel> _shopCache = <String, ShopModel>{};

  String? _error;
  bool _isLoadingStats = false;
  bool _isLoadingUsers = false;
  bool _isLoadingPendingSellers = false;
  bool _isLoadingReportedProducts = false;
  bool _isLoadingShops = false;
  bool _isLoadingPendingShops = false;
  bool _isPerformingAction = false;

  String? _userRoleFilter;
  UserStatus? _userStatusFilter;

  AdminStats? get stats => _stats;
  List<UserModel> get users => List<UserModel>.unmodifiable(_users);
  List<UserModel> get pendingSellers => List<UserModel>.unmodifiable(_pendingSellers);
  List<ProductModel> get reportedProducts =>
      List<ProductModel>.unmodifiable(_reportedProducts);
  List<ShopModel> get shops => List<ShopModel>.unmodifiable(_shops);
  List<ShopModel> get pendingShops => List<ShopModel>.unmodifiable(_pendingShops);

  String? get error => _error;
  bool get isLoadingStats => _isLoadingStats;
  bool get isLoadingUsers => _isLoadingUsers;
  bool get isLoadingPendingSellers => _isLoadingPendingSellers;
  bool get isLoadingReportedProducts => _isLoadingReportedProducts;
  bool get isLoadingShops => _isLoadingShops;
  bool get isLoadingPendingShops => _isLoadingPendingShops;
  bool get isPerformingAction => _isPerformingAction;
  bool get isBusy =>
      _isLoadingStats ||
      _isLoadingUsers ||
      _isLoadingPendingSellers ||
      _isLoadingReportedProducts ||
      _isLoadingShops ||
      _isLoadingPendingShops ||
      _isPerformingAction;

  String? get userRoleFilter => _userRoleFilter;
  UserStatus? get userStatusFilter => _userStatusFilter;

  Future<void> loadStats() async {
    _setError(null);
    _setLoadingStats(true);
    try {
      _stats = await _adminService.getAdminStats();
      notifyListeners();
    } catch (error) {
      _setError('Erreur lors du chargement des statistiques: $error');
    } finally {
      _setLoadingStats(false);
    }
  }

  Future<void> loadUsers({
    String? role,
    UserStatus? status,
  }) async {
    _setError(null);
    _setLoadingUsers(true);
    try {
      _userRoleFilter = role;
      _userStatusFilter = status;

      final result = await _adminService.getUsers(
        role: role,
        status: status,
        limit: 40,
      );
      _users = result;
      notifyListeners();
    } catch (error) {
      _setError('Erreur lors du chargement des utilisateurs: $error');
    } finally {
      _setLoadingUsers(false);
    }
  }

  Future<void> loadPendingSellers() async {
    _setError(null);
    _setLoadingPendingSellers(true);
    try {
      _pendingSellers = await _adminService.getPendingSellers();
      notifyListeners();
    } catch (error) {
      _setError('Erreur lors du chargement des vendeurs: $error');
    } finally {
      _setLoadingPendingSellers(false);
    }
  }

  Future<void> loadReportedProducts() async {
    _setError(null);
    _setLoadingReportedProducts(true);
    try {
      _reportedProducts = await _adminService.getReportedProducts();
      notifyListeners();
    } catch (error) {
      _setError('Erreur lors du chargement des produits signalés: $error');
    } finally {
      _setLoadingReportedProducts(false);
    }
  }

  Future<void> refreshAll() async {
    await Future.wait<void>(<Future<void>>[
      loadStats(),
      loadUsers(role: _userRoleFilter, status: _userStatusFilter),
      loadPendingSellers(),
      loadReportedProducts(),
      loadShops(),
      loadPendingShops(),
    ]);
  }

  Future<bool> approveSeller(
    String sellerId, {
    String? notes,
  }) async {
    _setPerformingAction(true);
    _setError(null);
    try {
      await _adminService.approveSellerVerification(
        sellerId,
        verificationNotes: notes,
      );
      _updateUserInCache(
        sellerId,
        (user) => user.copyWith(
          sellerVerificationStatus: SellerVerificationStatus.approved,
          status: UserStatus.active,
          verificationNotes: notes,
          rejectionReason: null,
          updatedAt: DateTime.now(),
        ),
      );
      _pendingSellers.removeWhere((seller) => seller.uid == sellerId);
      notifyListeners();
      return true;
    } catch (error) {
      _setError('Erreur lors de la validation: $error');
      return false;
    } finally {
      _setPerformingAction(false);
    }
  }

  Future<void> loadShops({
    ShopStatus status = ShopStatus.active,
    bool refresh = false,
  }) async {
    _setError(null);
    _setLoadingShops(true);
    try {
      if (refresh) {
        _shops.clear();
      }
      _shops = await _adminService.getShops(status: status);
      for (final shop in _shops) {
        _shopCache[shop.id] = shop;
      }
      notifyListeners();
    } catch (error) {
      _setError('Erreur lors du chargement des boutiques: $error');
    } finally {
      _setLoadingShops(false);
    }
  }

  Future<void> loadPendingShops({bool refresh = false}) async {
    _setError(null);
    _setLoadingPendingShops(true);
    try {
      if (refresh) {
        _pendingShops.clear();
      }
      _pendingShops = await _adminService.getShops(status: ShopStatus.pending);
      for (final shop in _pendingShops) {
        _shopCache[shop.id] = shop;
      }
      notifyListeners();
    } catch (error) {
      _setError('Erreur lors du chargement des boutiques en attente: $error');
    } finally {
      _setLoadingPendingShops(false);
    }
  }

  Future<bool> approveShop(
    String shopId, {
    String? notes,
    bool premium = false,
  }) async {
    _setPerformingAction(true);
    _setError(null);
    try {
      await _adminService.updateShopStatus(
        shopId,
        ShopStatus.active,
        notes: notes,
        isPremium: premium,
      );
      await loadShops(refresh: true);
      await loadPendingShops(refresh: true);
      return true;
    } catch (error) {
      _setError('Erreur lors de l\'approbation de la boutique: $error');
      return false;
    } finally {
      _setPerformingAction(false);
    }
  }

  Future<bool> rejectShop(
    String shopId, {
    required String reason,
    String? notes,
  }) async {
    _setPerformingAction(true);
    _setError(null);
    try {
      await _adminService.updateShopStatus(
        shopId,
        ShopStatus.rejected,
        reasons: <String>[reason],
        notes: notes,
      );
      await loadShops(refresh: true);
      await loadPendingShops(refresh: true);
      return true;
    } catch (error) {
      _setError('Erreur lors du rejet de la boutique: $error');
      return false;
    } finally {
      _setPerformingAction(false);
    }
  }

  Future<bool> markShopPending(
    String shopId, {
    List<String>? reasons,
    String? notes,
  }) async {
    _setPerformingAction(true);
    _setError(null);
    try {
      await _adminService.updateShopStatus(
        shopId,
        ShopStatus.pending,
        reasons: reasons,
        notes: notes,
      );
      await loadShops(refresh: true);
      await loadPendingShops(refresh: true);
      return true;
    } catch (error) {
      _setError('Erreur lors du passage en attente: $error');
      return false;
    } finally {
      _setPerformingAction(false);
    }
  }

  Future<bool> rejectSeller(
    String sellerId, {
    required String reason,
    String? notes,
  }) async {
    _setPerformingAction(true);
    _setError(null);
    try {
      await _adminService.rejectSellerVerification(
        sellerId,
        rejectionReason: reason,
        verificationNotes: notes,
      );
      _updateUserInCache(
        sellerId,
        (user) => user.copyWith(
          sellerVerificationStatus: SellerVerificationStatus.rejected,
          rejectionReason: reason,
          verificationNotes: notes,
          updatedAt: DateTime.now(),
        ),
      );
      _pendingSellers.removeWhere((seller) => seller.uid == sellerId);
      notifyListeners();
      return true;
    } catch (error) {
      _setError('Erreur lors du rejet: $error');
      return false;
    } finally {
      _setPerformingAction(false);
    }
  }

  Future<bool> putSellerUnderReview(
    String sellerId, {
    String? notes,
  }) async {
    _setPerformingAction(true);
    _setError(null);
    try {
      await _adminService.putSellerUnderReview(
        sellerId,
        verificationNotes: notes,
      );
      _updateUserInCache(
        sellerId,
        (user) => user.copyWith(
          sellerVerificationStatus: SellerVerificationStatus.underReview,
          verificationNotes: notes,
          updatedAt: DateTime.now(),
        ),
      );
      notifyListeners();
      return true;
    } catch (error) {
      _setError('Erreur lors de la mise sous révision: $error');
      return false;
    } finally {
      _setPerformingAction(false);
    }
  }

  Future<bool> suspendUser(
    String userId, {
    required String reason,
  }) async {
    _setPerformingAction(true);
    _setError(null);
    try {
      await _adminService.suspendUser(userId, reason: reason);
      _updateUserInCache(
        userId,
        (user) => user.copyWith(
          status: UserStatus.suspended,
          rejectionReason: reason,
          updatedAt: DateTime.now(),
        ),
      );
      notifyListeners();
      return true;
    } catch (error) {
      _setError('Erreur lors de la suspension: $error');
      return false;
    } finally {
      _setPerformingAction(false);
    }
  }

  Future<bool> reactivateUser(String userId) async {
    _setPerformingAction(true);
    _setError(null);
    try {
      await _adminService.reactivateUser(userId);
      _updateUserInCache(
        userId,
        (user) => user.copyWith(
          status: UserStatus.active,
          rejectionReason: null,
          updatedAt: DateTime.now(),
        ),
      );
      notifyListeners();
      return true;
    } catch (error) {
      _setError('Erreur lors de la réactivation: $error');
      return false;
    } finally {
      _setPerformingAction(false);
    }
  }

  Future<bool> deleteProduct(
    String productId, {
    required String reason,
  }) async {
    _setPerformingAction(true);
    _setError(null);
    try {
      await _adminService.deleteProduct(productId, reason: reason);
      _reportedProducts.removeWhere((product) => product.id == productId);
      notifyListeners();
      return true;
    } catch (error) {
      _setError('Erreur lors de la suppression: $error');
      return false;
    } finally {
      _setPerformingAction(false);
    }
  }

  Future<List<UserModel>> searchUsers(String query) {
    return _adminService.searchUsers(query);
  }

  void applyUserFilters({String? role, UserStatus? status}) {
    loadUsers(role: role, status: status);
  }

  void clearUserFilters() {
    _userRoleFilter = null;
    _userStatusFilter = null;
    loadUsers();
  }

  void clearError() => _setError(null);

  void reset() {
    _stats = null;
    _users = <UserModel>[];
    _pendingSellers = <UserModel>[];
    _reportedProducts = <ProductModel>[];
    _error = null;
    _isLoadingStats = false;
    _isLoadingUsers = false;
    _isLoadingPendingSellers = false;
    _isLoadingReportedProducts = false;
    _isPerformingAction = false;
    _userRoleFilter = null;
    _userStatusFilter = null;
    notifyListeners();
  }

  void _updateUserInCache(
    String userId,
    UserModel Function(UserModel user) transform,
  ) {
    var updated = false;
    _users = _users.map((user) {
      if (user.uid == userId) {
        updated = true;
        return transform(user);
      }
      return user;
    }).toList();

    _pendingSellers = _pendingSellers.map((user) {
      if (user.uid == userId) {
        updated = true;
        return transform(user);
      }
      return user;
    }).toList();

    if (updated) {
      notifyListeners();
    }
  }

  void _setError(String? message) {
    if (_error == message) {
      return;
    }
    _error = message;
    notifyListeners();
  }

  void _setLoadingStats(bool value) {
    if (_isLoadingStats == value) {
      return;
    }
    _isLoadingStats = value;
    notifyListeners();
  }

  void _setLoadingUsers(bool value) {
    if (_isLoadingUsers == value) {
      return;
    }
    _isLoadingUsers = value;
    notifyListeners();
  }

  void _setLoadingPendingSellers(bool value) {
    if (_isLoadingPendingSellers == value) {
      return;
    }
    _isLoadingPendingSellers = value;
    notifyListeners();
  }

  void _setLoadingReportedProducts(bool value) {
    if (_isLoadingReportedProducts == value) {
      return;
    }
    _isLoadingReportedProducts = value;
    notifyListeners();
  }

  void _setLoadingShops(bool value) {
    if (_isLoadingShops == value) {
      return;
    }
    _isLoadingShops = value;
    notifyListeners();
  }

  void _setLoadingPendingShops(bool value) {
    if (_isLoadingPendingShops == value) {
      return;
    }
    _isLoadingPendingShops = value;
    notifyListeners();
  }

  void _setPerformingAction(bool value) {
    if (_isPerformingAction == value) {
      return;
    }
    _isPerformingAction = value;
    notifyListeners();
  }
}
