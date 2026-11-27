class AdminConstants {
  static const String apiBaseUrl = 'https://lidolakay-backend-production.up.railway.app/api';
  static const String socketUrl = 'https://lidolakay-backend-production.up.railway.app';
  static const String assetsBaseUrl = 'https://lidolakay-backend-production.up.railway.app';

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
