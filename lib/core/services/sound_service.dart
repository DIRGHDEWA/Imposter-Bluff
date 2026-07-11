import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:haptic_feedback/haptic_feedback.dart'; // NEW: Haptic package imported
import 'settings_manager.dart';

class SoundService {
  static final AudioPlayer _sfxPlayer = AudioPlayer();
  static final AudioPlayer _bgmPlayer = AudioPlayer();

  static Future<void> playSfx(String fileName) async {
    if (!SettingsManager.audioEnabled) return;
    try {
      await _sfxPlayer.play(AssetSource('sounds/$fileName'));
    } catch (e) {
      debugPrint('Audio missing: Add $fileName to assets/sounds/');
    }
  }

  static Future<void> playBgm(String fileName) async {
    if (!SettingsManager.audioEnabled) return;
    try {
      _bgmPlayer.setReleaseMode(ReleaseMode.loop);
      await _bgmPlayer.play(AssetSource('sounds/$fileName'));
    } catch (e) {
      debugPrint('Audio missing: Add $fileName to assets/sounds/');
    }
  }

  static Future<void> stopBgm() async {
    await _bgmPlayer.stop();
  }

  // --- NEW: Haptic Feedback Function ---
  static Future<void> vibrate(HapticsType type) async {
    if (!SettingsManager.vibrationEnabled) return;

    try {
      // Safety check: Only vibrate if the device physically supports it
      final canVibrate = await Haptics.canVibrate();
      if (canVibrate) {
        await Haptics.vibrate(type);
      }
    } catch (e) {
      debugPrint('Haptics not supported on this device.');
    }
  }
}