import 'package:flutter/material.dart';
import '../core/network/admin_api_client.dart';
import '../models/admin_transaction_model.dart';

typedef JsonMap = Map<String, dynamic>;

class AdminFinanceProvider extends ChangeNotifier {
  List<AdminTransactionModel> _deposits = [];
  List<AdminTransactionModel> _withdrawals = [];
  bool _isLoading = false;

  List<AdminTransactionModel> get deposits => _deposits;
  List<AdminTransactionModel> get withdrawals => _withdrawals;
  bool get isLoading => _isLoading;

  Future<void> fetchTransactions() async {
    _isLoading = true;
    notifyListeners();
    try {
      final depRes = await AdminApiClient().dio.get('/admin/transactions', queryParameters: {'type': 'DEPOSIT'});
      final witRes = await AdminApiClient().dio.get('/admin/transactions', queryParameters: {'type': 'WITHDRAWAL'});
      _deposits = (depRes.data['data'] as List<dynamic>? ?? [])
          .map((e) => AdminTransactionModel.fromJson(JsonMap.from(e as Map)))
          .toList();
      _withdrawals = (witRes.data['data'] as List<dynamic>? ?? [])
          .map((e) => AdminTransactionModel.fromJson(JsonMap.from(e as Map)))
          .toList();
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }

  Future<void> reviewDeposit(String id, bool approved, {String? note}) async {
    await AdminApiClient().dio.post('/admin/transactions/$id/deposit', data: {
      'approved': approved,
      if (note != null) 'adminNote': note,
    });
    await fetchTransactions();
  }

  Future<void> reviewWithdrawal(String id, bool approved, {String? externalRef, String? note}) async {
    await AdminApiClient().dio.post('/admin/transactions/$id/withdrawal', data: {
      'approved': approved,
      if (externalRef != null) 'externalRef': externalRef,
      if (note != null) 'adminNote': note,
    });
    await fetchTransactions();
  }
}