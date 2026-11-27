import 'package:flutter/material.dart';
import '../core/network/admin_api_client.dart';
import '../models/admin_stats_model.dart';
import '../models/admin_user_model.dart';

typedef JsonMap = Map<String, dynamic>;

class AdminDashboardProvider extends ChangeNotifier {
  AdminStatsModel? _stats;
  List<AdminUserModel> _users = [];
  List<JsonMap> _matches = [];
  List<JsonMap> _paymentConfigs = [];
  bool _isLoading = false;

  AdminStatsModel? get stats => _stats;
  List<AdminUserModel> get users => _users;
  List<JsonMap> get matches => _matches;
  List<JsonMap> get paymentConfigs => _paymentConfigs;
  bool get isLoading => _isLoading;

  Future<void> fetchOverview() async {
    _isLoading = true;
    notifyListeners();
    try {
      final res = await AdminApiClient().dio.get('/admin/overview');
      _stats = AdminStatsModel.fromJson(JsonMap.from(res.data['data'] as Map));
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchUsers() async {
    _isLoading = true;
    notifyListeners();
    try {
      final res = await AdminApiClient().dio.get('/admin/users');
      final raw = res.data['data'] as List<dynamic>? ?? [];
      _users = raw.map((e) => AdminUserModel.fromJson(JsonMap.from(e as Map))).toList();
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }

  Future<void> toggleUserStatus(String userId, bool isActive) async {
    await AdminApiClient().dio.patch('/admin/users/$userId/status', data: {'isActive': isActive});
    await fetchUsers();
  }

  Future<void> fetchMatches() async {
    _isLoading = true;
    notifyListeners();
    try {
      final res = await AdminApiClient().dio.get('/admin/matches');
      final raw = res.data['data'] as List<dynamic>? ?? [];
      _matches = raw.map((e) => JsonMap.from(e as Map)).toList();
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchPaymentConfigs() async {
    try {
      final res = await AdminApiClient().dio.get('/admin/payment-configs');
      final raw = res.data['data'] as List<dynamic>? ?? [];
      _paymentConfigs = raw.map((e) => JsonMap.from(e as Map)).toList();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> savePaymentConfig(String method, String accountName, String accountPhone) async {
    await AdminApiClient().dio.post('/admin/payment-configs', data: {
      'method': method,
      'accountName': accountName,
      'accountPhone': accountPhone,
    });
    await fetchPaymentConfigs();
  }
}