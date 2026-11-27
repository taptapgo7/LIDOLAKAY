import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../core/network/api_client.dart';
import '../models/transaction_model.dart';
import '../models/user_model.dart';

class WalletProvider extends ChangeNotifier {
  WalletModel? _wallet;
  List<TransactionModel> _transactions = [];
  List<PaymentAccountModel> _paymentAccounts = [];
  bool _isLoading = false;
  String? _error;

  WalletModel? get wallet => _wallet;
  List<TransactionModel> get transactions => _transactions;
  List<PaymentAccountModel> get paymentAccounts => _paymentAccounts;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchWallet() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await ApiClient().dio.get('/wallet');
      final data = res.data['data'];
      _wallet = WalletModel.fromJson(data['wallet']);
      _transactions = (data['transactions'] as List<dynamic>? ?? [])
          .map((e) => TransactionModel.fromJson(e as Map<String, dynamic>))
          .toList();
      _paymentAccounts = (data['paymentAccounts'] as List<dynamic>? ?? [])
          .map((e) => PaymentAccountModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      _error = ApiClient.extractError(e);
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<bool> submitDeposit({
    required String method,
    required double amount,
    required String externalRef,
    File? proofFile,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final map = <String, dynamic>{
        'method': method,
        'amount': amount.toString(),
        'externalRef': externalRef,
      };
      if (proofFile != null) {
        map['proof'] = await MultipartFile.fromFile(proofFile.path);
      }
      await ApiClient().dio.post('/wallet/deposit', data: FormData.fromMap(map));
      await fetchWallet();
      return true;
    } catch (e) {
      _error = ApiClient.extractError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> submitWithdrawal({
    required String method,
    required double amount,
    required String targetPhone,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await ApiClient().dio.post('/wallet/withdraw', data: {
        'method': method,
        'amount': amount,
        'targetPhone': targetPhone,
      });
      await fetchWallet();
      return true;
    } catch (e) {
      _error = ApiClient.extractError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}