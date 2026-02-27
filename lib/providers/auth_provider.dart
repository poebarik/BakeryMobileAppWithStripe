// lib/providers/auth_provider.dart
import 'package:flutter/foundation.dart';

class AuthProvider extends ChangeNotifier {
  String _token = '';
  String? _userId;  // 🔥 Добавили userId
  String? _username;

  String get token => _token;
  String? get userId => _userId;  // 🔥 Геттер для userId
  String? get username => _username;

  bool get isAuthenticated => _token.isNotEmpty;

  void setToken(String token) {
    _token = token;
    notifyListeners();
  }

  // 🔥 Метод для установки пользователя после логина
  void setUser({required String userId, required String username}) {
    _userId = userId;
    _username = username;
    notifyListeners();
  }

  void clear() {
    _token = '';
    _userId = null;
    _username = null;
    notifyListeners();
  }
}