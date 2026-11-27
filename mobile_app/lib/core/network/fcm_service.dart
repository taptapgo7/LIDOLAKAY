import 'api_client.dart';

class FcmService {
  static Future<void> syncTokenWithBackend(String token) async {
    if (token.isEmpty) {
      return;
    }
    try {
      await ApiClient().dio.patch('/users/me', data: {'fcmToken': token});
    } catch (_) {}
  }
}