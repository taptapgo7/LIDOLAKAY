import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/network/api_client.dart';
import '../core/services/feedback_service.dart';

class SettingsProvider extends ChangeNotifier {
  String _appTheme = 'auto'; // 'auto', 'light', 'dark_gold'
  String _boardTheme = 'royal_blue';
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;

  bool _notifCompetition = true;
  bool _notifBonus = true;
  bool _notifFriends = true;

  String get appTheme => _appTheme;
  String get boardTheme => _boardTheme;
  bool get soundEnabled => _soundEnabled;
  bool get vibrationEnabled => _vibrationEnabled;

  bool get notifCompetition => _notifCompetition;
  bool get notifBonus => _notifBonus;
  bool get notifFriends => _notifFriends;
  bool get notifMaster => _notifCompetition || _notifBonus || _notifFriends;

  ThemeMode get themeMode {
    switch (_appTheme) {
      case 'light':
        return ThemeMode.light;
      case 'dark_gold':
        return ThemeMode.dark;
      case 'auto':
      default:
        return ThemeMode.system;
    }
  }

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _appTheme = prefs.getString('app_theme') ?? 'auto';
    _boardTheme = prefs.getString('board_theme') ?? 'royal_blue';
    _soundEnabled = prefs.getBool('sound_enabled') ?? true;
    _vibrationEnabled = prefs.getBool('vibration_enabled') ?? true;

    _notifCompetition = prefs.getBool('notif_competition') ?? true;
    _notifBonus = prefs.getBool('notif_bonus') ?? true;
    _notifFriends = prefs.getBool('notif_friends') ?? true;

    FeedbackService.soundEnabled = _soundEnabled;
    FeedbackService.vibrationEnabled = _vibrationEnabled;
    notifyListeners();
    await syncPushSubscriptions();
  }

  Future<void> syncPushSubscriptions() async {
    try {
      final fcm = FirebaseMessaging.instance;
      await fcm.requestPermission(alert: true, badge: true, sound: true);

      if (_notifCompetition) {
        await fcm.subscribeToTopic('lidolakay_competition');
      } else {
        await fcm.unsubscribeFromTopic('lidolakay_competition');
      }

      if (_notifBonus) {
        await fcm.subscribeToTopic('lidolakay_bonus');
      } else {
        await fcm.unsubscribeFromTopic('lidolakay_bonus');
      }

      if (_notifFriends) {
        await fcm.subscribeToTopic('lidolakay_friends');
      } else {
        await fcm.unsubscribeFromTopic('lidolakay_friends');
      }

      // ignore: deprecated_member_use
      final token = await fcm.getToken();
      if (token != null && token.isNotEmpty) {
        await ApiClient().dio.patch('/users/me', data: {'fcmToken': token});
      }
    } catch (e) {
      debugPrint('FCM sync avètisman: $e');
    }
  }

  Future<void> setNotifMaster(bool enabled) async {
    _notifCompetition = enabled;
    _notifBonus = enabled;
    _notifFriends = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notif_competition', enabled);
    await prefs.setBool('notif_bonus', enabled);
    await prefs.setBool('notif_friends', enabled);
    notifyListeners();
    await syncPushSubscriptions();
  }

  Future<void> setNotifCategory(String category, bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    if (category == 'competition') {
      _notifCompetition = enabled;
      await prefs.setBool('notif_competition', enabled);
    } else if (category == 'bonus') {
      _notifBonus = enabled;
      await prefs.setBool('notif_bonus', enabled);
    } else if (category == 'friends') {
      _notifFriends = enabled;
      await prefs.setBool('notif_friends', enabled);
    }
    notifyListeners();
    await syncPushSubscriptions();
  }

  Future<void> setAppTheme(String theme) async {
    _appTheme = theme;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_theme', theme);
    notifyListeners();
    try {
      await ApiClient().dio.patch('/users/me', data: {'appTheme': theme});
    } catch (_) {}
  }

  Future<void> setBoardTheme(String theme) async {
    _boardTheme = theme;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('board_theme', theme);
    notifyListeners();
  }

  Future<void> toggleSound(bool value) async {
    _soundEnabled = value;
    FeedbackService.soundEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sound_enabled', value);
    notifyListeners();
    if (value) {
      await FeedbackService.playTap(forceSound: true);
    }
  }

  Future<void> toggleVibration(bool value) async {
    _vibrationEnabled = value;
    FeedbackService.vibrationEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('vibration_enabled', value);
    notifyListeners();
    if (value) {
      await FeedbackService.playTap(forceVibrate: true);
    }
  }
}