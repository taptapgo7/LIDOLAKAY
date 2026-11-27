import '../core/storage/secure_storage_service.dart';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/network/api_client.dart';
import '../core/network/socket_client.dart';
import '../models/user_model.dart';

typedef JsonMap = Map<String, dynamic>;

class AuthProvider extends ChangeNotifier {
  UserModel? _user;
  String? _token;
  bool _isLoading = false;
  String? _error;

  UserModel? get user => _user;
  String? get token => _token;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _token != null && _user != null;

  Future<bool> tryAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    String? savedToken = await SecureStorageService.getAccessToken();
    if (savedToken == null || savedToken.isEmpty) {
      savedToken = prefs.getString('auth_token');
    }
    if (savedToken == null || savedToken.isEmpty) {
      return false;
    }
    _token = savedToken;
    try {
      final res = await ApiClient().dio.get('/users/me');
      _user = UserModel.fromJson(res.data['data']);
      SocketClient().connect(_token!);
      notifyListeners();
    } catch (e) {
      // Si sèvè a refize token nan (401), dekonekte; sinon kenbe sesyon an pou ekran kòd PIN nan
      final errStr = e.toString();
      if (errStr.contains('401')) {
        await logout();
        return false;
      }
    }
    return true;
  }

  Future<JsonMap?> checkPhone(String phone) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await ApiClient().dio.post('/auth/check-phone', data: {'phone': phone});
      _isLoading = false;
      notifyListeners();
      return JsonMap.from(res.data['data'] as Map);
    } catch (e) {
      _error = ApiClient.extractError(e);
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<JsonMap?> resendOtp(String phone) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await ApiClient().dio.post('/auth/resend-otp', data: {'phone': phone});
      _isLoading = false;
      notifyListeners();
      return JsonMap.from(res.data['data'] as Map);
    } catch (e) {
      _error = ApiClient.extractError(e);
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> verifyFirebasePhoneToken(String phone, String idToken) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await ApiClient().dio.post('/auth/verify-firebase-otp', data: {
        'phone': phone,
        'idToken': idToken,
      });
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = ApiClient.extractError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> verifyOtp(String phone, String code) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await ApiClient().dio.post('/auth/verify-otp', data: {'phone': phone, 'code': code});
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = ApiClient.extractError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<JsonMap?> sendEmailOtp(String email) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await ApiClient().dio.post('/auth/send-email-otp', data: {'email': email});
      _isLoading = false;
      notifyListeners();
      return JsonMap.from(res.data['data'] as Map);
    } catch (e) {
      _error = ApiClient.extractError(e);
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> verifyEmailOtp(String email, String code) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await ApiClient().dio.post('/auth/verify-email-otp', data: {'email': email, 'code': code});
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = ApiClient.extractError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> login(String phone, String pin) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await ApiClient().dio.post('/auth/login', data: {'phone': phone, 'pin': pin});
      final data = res.data['data'];
      _token = data['token'].toString();
      _user = UserModel.fromJson(data['user']);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', _token!);

      SocketClient().connect(_token!);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = ApiClient.extractError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String phone,
    required String email,
    required String pin,
    required String fullName,
    required String username,
    required String city,
    required String birthDate,
    File? avatarFile,
    String? referralCode,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final formMap = JsonMap.from({
        'phone': phone,
        'email': email,
        'pin': pin,
        'fullName': fullName,
        'username': username,
        'city': city,
        'birthDate': birthDate,
        if (referralCode != null && referralCode.isNotEmpty) 'referralCode': referralCode,
      });

      if (avatarFile != null) {
        formMap['avatar'] = await MultipartFile.fromFile(avatarFile.path);
      }

      final res = await ApiClient().dio.post('/auth/register', data: FormData.fromMap(formMap));
      final data = res.data['data'];
      _token = data['token'].toString();
      _user = UserModel.fromJson(data['user']);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', _token!);

      SocketClient().connect(_token!);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = ApiClient.extractError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> refreshProfile() async {
    try {
      final res = await ApiClient().dio.get('/users/me');
      _user = UserModel.fromJson(res.data['data']);
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> updatePreferences({String? fullName, String? city, File? avatarFile, String? boardTheme, String? appTheme}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final map = JsonMap.from({
        if (fullName != null) 'fullName': fullName,
        if (city != null) 'city': city,
        if (boardTheme != null) 'boardTheme': boardTheme,
        if (appTheme != null) 'appTheme': appTheme,
      });
      if (avatarFile != null) {
        map['avatar'] = await MultipartFile.fromFile(avatarFile.path, filename: 'avatar.jpg', contentType: DioMediaType('image', 'jpeg'));
      }
      final res = await ApiClient().dio.patch('/users/me', data: FormData.fromMap(map));
      _user = UserModel.fromJson(res.data['data']);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = ApiClient.extractError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> changePin(String oldPin, String newPin) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await ApiClient().dio.post('/users/change-pin', data: {'oldPin': oldPin, 'newPin': newPin});
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = ApiClient.extractError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteAccount(String pin) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await ApiClient().dio.post('/users/delete-account', data: {'pin': pin});
      await logout();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = ApiClient.extractError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await SecureStorageService.clearTokens();
    SocketClient().disconnect();
    _token = null;
    _user = null;
    notifyListeners();
  }
}