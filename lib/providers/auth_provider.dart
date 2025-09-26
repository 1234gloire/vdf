import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/services/auth_service.dart';
import '../models/user_model.dart';

enum AuthStatus {
  initial,
  loading,
  authenticated,
  unauthenticated,
  emailNotVerified,
  error,
}

class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? authService})
      : _authService = authService ?? AuthService() {
    _subscribeToAuthChanges();
  }

  final AuthService _authService;
  StreamSubscription<User?>? _authSubscription;

  AuthStatus _status = AuthStatus.initial;
  String? _errorMessage;
  bool _isBusy = false;
  bool _disposed = false;
  User? _firebaseUser;
  UserModel? _userModel;

  AuthStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isBusy => _isBusy;
  User? get firebaseUser => _firebaseUser;
  UserModel? get userProfile => _userModel;

  void _subscribeToAuthChanges() {
    _setStatus(AuthStatus.loading);
    _authSubscription = _authService.authStateChanges().listen(
      (user) async {
        if (user == null) {
          _firebaseUser = null;
          _userModel = null;
          _setStatus(AuthStatus.unauthenticated);
          return;
        }

        _firebaseUser = user;
        if (!user.emailVerified) {
          _setStatus(AuthStatus.emailNotVerified);
          return;
        }

        _setStatus(AuthStatus.loading);
        try {
          final profile = await _authService.fetchUserProfile(user.uid);
          _userModel = (profile ??
                  UserModel(
                    uid: user.uid,
                    email: user.email ?? '',
                    role: 'buyer',
                    isEmailVerified: user.emailVerified,
                  ))
              .copyWith(isEmailVerified: user.emailVerified);
          _setError(null);
          _setStatus(AuthStatus.authenticated);
        } catch (error) {
          _setError('Impossible de récupérer le profil utilisateur.');
          _setStatus(AuthStatus.error);
        }
      },
      onError: (error) {
        _setError(error.toString());
        _setStatus(AuthStatus.error);
      },
    );
  }

  Future<String?> signIn({required String email, required String password}) async {
    _setBusy(true);
    _setError(null);
    _setStatus(AuthStatus.loading);
    try {
      await _authService.signIn(email: email, password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      final message = _mapFirebaseAuthError(e);
      _setError(message);
      _setStatus(AuthStatus.unauthenticated);
      return message;
    } catch (error) {
      final message = 'Erreur inattendue lors de la connexion.';
      _setError(message);
      _setStatus(AuthStatus.error);
      return message;
    } finally {
      _setBusy(false);
    }
  }

  Future<String?> signUp({
    required String email,
    required String password,
    required String role,
    String? sellerShopName,
    String? sellerShopPhone,
    String? sellerShopDescription,
  }) async {
    _setBusy(true);
    _setError(null);
    _setStatus(AuthStatus.loading);
    try {
      await _authService.signUp(
        email: email,
        password: password,
        role: role,
        sellerShopName: sellerShopName,
        sellerShopPhone: sellerShopPhone,
        sellerShopDescription: sellerShopDescription,
      );
      _setStatus(AuthStatus.emailNotVerified);
      return null;
    } on FirebaseAuthException catch (e) {
      final message = _mapFirebaseAuthError(e);
      _setError(message);
      _setStatus(AuthStatus.unauthenticated);
      return message;
    } catch (error) {
      final message = 'Erreur inattendue lors de l\'inscription.';
      _setError(message);
      _setStatus(AuthStatus.error);
      return message;
    } finally {
      _setBusy(false);
    }
  }

  Future<String?> sendPasswordResetEmail(String email) async {
    _setBusy(true);
    _setError(null);
    try {
      await _authService.sendPasswordResetEmail(email);
      return null;
    } on FirebaseAuthException catch (e) {
      final message = _mapFirebaseAuthError(e);
      _setError(message);
      return message;
    } catch (error) {
      final message = 'Erreur inattendue lors de la réinitialisation.';
      _setError(message);
      return message;
    } finally {
      _setBusy(false);
      _notify();
    }
  }

  Future<String?> resendEmailVerification() async {
    _setBusy(true);
    _setError(null);
    try {
      await _authService.sendEmailVerification();
      return null;
    } on FirebaseAuthException catch (e) {
      final message = _mapFirebaseAuthError(e);
      _setError(message);
      return message;
    } catch (error) {
      const message = 'Erreur inattendue lors de l\'envoi de l\'email.';
      _setError(message);
      return message;
    } finally {
      _setBusy(false);
      _notify();
    }
  }

  Future<void> refreshUser() async {
    _setBusy(true);
    try {
      final user = await _authService.refreshUser();
      if (user == null) {
        _setStatus(AuthStatus.unauthenticated);
        return;
      }
      _firebaseUser = user;
      if (user.emailVerified) {
        _setStatus(AuthStatus.loading);
        final profile = await _authService.fetchUserProfile(user.uid);
        _userModel = (profile ??
                UserModel(
                  uid: user.uid,
                  email: user.email ?? '',
                  role: 'buyer',
                  isEmailVerified: user.emailVerified,
                ))
            .copyWith(isEmailVerified: user.emailVerified);
        _setStatus(AuthStatus.authenticated);
      } else {
        _setStatus(AuthStatus.emailNotVerified);
      }
    } finally {
      _setBusy(false);
    }
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _firebaseUser = null;
    _userModel = null;
    _setStatus(AuthStatus.unauthenticated);
  }

  String _mapFirebaseAuthError(FirebaseAuthException exception) {
    switch (exception.code) {
      case 'invalid-email':
        return 'Adresse e-mail invalide.';
      case 'user-disabled':
        return 'Ce compte est désactivé.';
      case 'user-not-found':
        return 'Aucun utilisateur trouvé pour cet e-mail.';
      case 'wrong-password':
        return 'Mot de passe incorrect.';
      case 'email-already-in-use':
        return 'Cette adresse e-mail est déjà utilisée.';
      case 'weak-password':
        return 'Le mot de passe est trop faible.';
      case 'operation-not-allowed':
        return 'Action non autorisée. Contactez le support.';
      default:
        return exception.message ?? 'Une erreur d\'authentification est survenue.';
    }
  }

  void _setStatus(AuthStatus status) {
    _status = status;
    _notify();
  }

  void _setBusy(bool value) {
    if (_isBusy == value) {
      return;
    }
    _isBusy = value;
    _notify();
  }

  void _setError(String? message) {
    _errorMessage = message;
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
    _authSubscription?.cancel();
    super.dispose();
  }
}
