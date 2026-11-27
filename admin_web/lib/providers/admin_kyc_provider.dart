import 'package:flutter/material.dart';
import '../core/network/admin_api_client.dart';
import '../models/admin_kyc_model.dart';

typedef JsonMap = Map<String, dynamic>;

class AdminKycProvider extends ChangeNotifier {
  List<AdminKycModel> _submissions = [];
  bool _isLoading = false;

  List<AdminKycModel> get submissions => _submissions;
  bool get isLoading => _isLoading;

  Future<void> fetchKycs() async {
    _isLoading = true;
    notifyListeners();
    try {
      final res = await AdminApiClient().dio.get('/admin/kyc');
      _submissions = (res.data['data'] as List<dynamic>? ?? [])
          .map((e) => AdminKycModel.fromJson(JsonMap.from(e as Map)))
          .toList();
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }

  Future<void> reviewKyc(String id, bool approved, {String? reason}) async {
    await AdminApiClient().dio.post('/admin/kyc/$id/review', data: {
      'approved': approved,
      if (reason != null) 'rejectionReason': reason,
    });
    await fetchKycs();
  }
}