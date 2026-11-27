import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FeedbackService {
  static bool soundEnabled = true;
  static bool vibrationEnabled = true;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    soundEnabled = prefs.getBool('sound_enabled') ?? true;
    vibrationEnabled = prefs.getBool('vibration_enabled') ?? true;
  }

  static Future<void> playTap({bool forceSound = false, bool forceVibrate = false}) async {
    if (soundEnabled || forceSound) {
      await SystemSound.play(SystemSoundType.click);
    }
    if (vibrationEnabled || forceVibrate) {
      await HapticFeedback.mediumImpact();
    }
  }

  static Future<void> playDiceOrWin() async {
    if (soundEnabled) {
      await SystemSound.play(SystemSoundType.alert);
    }
    if (vibrationEnabled) {
      await HapticFeedback.heavyImpact();
    }
  }
}