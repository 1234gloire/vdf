import 'package:flutter/material.dart';

import '../models/user_model.dart';

class UserProvider extends ChangeNotifier {
  UserModel? _user;

  UserModel? get user => _user;
  bool get isAuthenticated => _user != null;

  void updateUser(UserModel? user) {
    if (identical(_user, user)) {
      return;
    }

    final hasMeaningfulChange = _hasMeaningfulDifference(_user, user);
    _user = user;

    if (hasMeaningfulChange) {
      notifyListeners();
    }
  }

  void clear() {
    if (_user == null) {
      return;
    }
    _user = null;
    notifyListeners();
  }

  bool _hasMeaningfulDifference(UserModel? current, UserModel? next) {
    if (current == null && next == null) {
      return false;
    }
    if (current == null || next == null) {
      return true;
    }
    return current.uid != next.uid ||
        current.email != next.email ||
        current.role != next.role ||
        current.status != next.status ||
        current.sellerVerificationStatus != next.sellerVerificationStatus;
  }
}
