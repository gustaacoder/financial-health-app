import 'package:financial_health_app/data/repositories/auth_repository.dart';
import 'package:flutter/material.dart';

enum AuthStatus {
  uninitialized,
  authenticated,
  unauthenticated,
  authenticating,
}

class AuthProvider with ChangeNotifier {
  final AuthRepository _authRepository;

  AuthStatus _status = AuthStatus.uninitialized;
  String? _token;
  int? _userId;
  String? _userName;

  AuthProvider({required AuthRepository authRepository})
      : _authRepository = authRepository {
    _checkAuthStatus();
  }

  AuthStatus get status => _status;
  String? get token => _token;
  int? get userId => _userId;
  String? get userName => _userName;
  bool get isAuthenticated => _status == AuthStatus.authenticated;

  Future<void> _checkAuthStatus() async {
    _token = await _authRepository.getToken();
    _userId = await _authRepository.getUserId();
    _userName = await _authRepository.getUserName();

    if (_token != null && _userId != null && _userName != null) {
      _status = AuthStatus.authenticated;
    } else {
      _status = AuthStatus.unauthenticated;
      _userId = null;
      _userName = null;
    }
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _status = AuthStatus.authenticating;
    notifyListeners();

    final success = await _authRepository.login(email, password);
    if (success) {
      await _checkAuthStatus();
      return true;
    } else {
      _status = AuthStatus.unauthenticated;
      _userId = null;
      _userName = null;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _authRepository.deleteToken();
    _status = AuthStatus.unauthenticated;
    _token = null;
    _userId = null;
    _userName = null;
    notifyListeners();
  }
}
