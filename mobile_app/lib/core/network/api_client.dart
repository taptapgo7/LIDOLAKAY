import 'package:dio/dio.dart';
import '../storage/secure_storage_service.dart';

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;

  static const String baseUrl = 'https://lidolakay-backend-production.up.railway.app/api';
  late final Dio dio;

  ApiClient._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 35),
        receiveTimeout: const Duration(seconds: 35),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await SecureStorageService.getAccessToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  static String extractError(dynamic error) {
    if (error is DioException) {
      final resData = error.response?.data;
      if (resData is Map) {
        final msg = resData['message'] ?? resData['error'];
        if (msg != null && msg.toString().trim().isNotEmpty) {
          return msg.toString().trim();
        }
      }
      if (error.response?.statusCode != null) {
        return 'Erè sèvè (Kòd ${error.response!.statusCode})';
      }
      return 'Erè rezo (${error.type.name}): ${error.message ?? 'Pa ka konekte ak lidolakay-backend-production.up.railway.app'}';
    }
    return error.toString().replaceFirst('Exception:', '').trim();
  }
}