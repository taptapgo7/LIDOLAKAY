import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/network/admin_api_client.dart';
import '../core/network/admin_socket_client.dart';

class AdminAuthProvider extends ChangeNotifier {
  String? _token;
  Map<String, dynamic>? _adminUser;
  bool _isLoading = false;
  String? _error;

  bool get isAuthenticated => _token != null && _adminUser != null;
  bool get isLoading => _isLoading;
  String? get error => _error;
  Map<String, dynamic>? get adminUser => _adminUser;

  Future<bool> tryRestoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('admin_token');
    if (saved == null || saved.isEmpty) {
      return false;
    }
    _token = saved;
    try {
      final res = await AdminApiClient().dio.get('/users/me');
      final user = Map<String, dynamic>.from(res.data['data'] as Map);
      if (user['role'] != 'ADMIN') {
        await logout();
        return false;
      }
      _adminUser = user;
      AdminSocketClient().connect(_token!);
      notifyListeners();
      return true;
    } catch (_) {
      await logout();
      return false;
    }
  }

  Future<bool> login(String phone, String pin) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await AdminApiClient().dio.post('/auth/login', data: {'phone': phone, 'pin': pin});
      final data = res.data['data'];
      final user = Map<String, dynamic>.from(data['user'] as Map);
      if (user['role'] != 'ADMIN') {
        _error = 'Kont sa a pa gen dwa Administratè';
        _isLoading = false;
        notifyListeners();
        return false;
      }
      _token = data['token'].toString();
      _adminUser = user;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('admin_token', _token!);

      AdminSocketClient().connect(_token!);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = AdminApiClient.extractError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('admin_token');
    AdminSocketClient().disconnect();
    _token = null;
    _adminUser = null;
    notifyListeners();
  }
}