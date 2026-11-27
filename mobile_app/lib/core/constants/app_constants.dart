import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConstants {
  static String get apiBaseUrl => dotenv.env['API_BASE_URL'] ?? 'http://10.0.2.2:4000/api';
  static String get socketUrl => dotenv.env['SOCKET_URL'] ?? 'http://10.0.2.2:4000';
  static String get assetsBaseUrl => dotenv.env['ASSETS_BASE_URL'] ?? 'http://10.0.2.2:4000';
  static String get appShareUrl => dotenv.env['APP_SHARE_URL'] ?? 'https://play.google.com/store/apps/details?id=com.lidolakay.lidolakay';

  static const double minBetHtg = 25.0;
  static const double maxBetHtg = 25000.0;
  static const double commissionRate = 0.10;
  static const int turnTimeoutSeconds = 15;

  static const List<String> haitiCities = [
    'Pòtoprens',
    'Petyonvil',
    'Dèlma',
    'Kafou',
    'Tigwav',
    'Grangwav',
    'Jakmèl',
    'Leyogàn',
    'Okap',
    'Okay',
    'Gonayiv',
    'Sen Mak',
    'Jeremi',
    'Fòlibète',
    'Pòdepè',
    'Ench',
    'Miragwàn',
  ];

  static String resolveMediaUrl(String? path) {
    if (path == null || path.isEmpty) {
      return '';
    }
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    return '$assetsBaseUrl$path';
  }
}