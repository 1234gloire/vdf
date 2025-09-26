import 'package:flutter/material.dart';

class RoleProvider extends ChangeNotifier {
  String _role = 'buyer';

  String get role => _role;

  bool get isBuyer => _role == 'buyer';
  bool get isSeller => _role == 'seller';
  bool get isAdmin => _role == 'admin';

  void syncRole(String? role) {
    final normalized = _normalize(role);
    if (normalized == _role) {
      return;
    }
    _role = normalized;
    notifyListeners();
  }

  String _normalize(String? role) {
    switch (role?.toLowerCase()) {
      case 'seller':
        return 'seller';
      case 'admin':
        return 'admin';
      default:
        return 'buyer';
    }
  }
}
