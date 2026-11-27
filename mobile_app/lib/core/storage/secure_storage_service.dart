import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.write(key: 'access_token', value: accessToken);
    await _storage.write(key: 'refresh_token', value: refreshToken);
  }

  static Future<String?> getAccessToken() async {
    return _storage.read(key: 'access_token');
  }

  static Future<void> clearTokens() async {
    await _storage.delete(key: 'access_token');
    await _storage.delete(key: 'refresh_token');
    await _storage.delete(key: 'app_lock_pin');
  }

  static Future<void> saveAppLockPin(String pin) async {
    await _storage.write(key: 'app_lock_pin', value: pin);
  }

  static Future<String?> getAppLockPin() async {
    return _storage.read(key: 'app_lock_pin');
  }

  static Future<void> savePendingReferralCode(String code) async {
    final clean = code.trim().toUpperCase();
    if (clean.isEmpty) return;
    await _storage.write(key: 'pending_referral_code', value: clean);
  }

  static Future<String?> getPendingReferralCode() async {
    return _storage.read(key: 'pending_referral_code');
  }
}