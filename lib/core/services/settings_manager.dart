import 'package:shared_preferences/shared_preferences.dart';

class SettingsManager {
  static bool audioEnabled = true;
  static bool animationsEnabled = true;
  static bool vibrationEnabled = true;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    audioEnabled = prefs.getBool('audioEnabled') ?? true;
    animationsEnabled = prefs.getBool('animationsEnabled') ?? true;
  }

  static Future<void> toggleAudio(bool value) async {
    audioEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('audioEnabled', value);
  }

  static Future<void> toggleAnimations(bool value) async {
    animationsEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('animationsEnabled', value);
  }
}