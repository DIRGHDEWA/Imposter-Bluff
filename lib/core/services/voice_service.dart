import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart'; // Make sure this is imported!

class VoiceService {
  // ---- SINGLETON PATTERN ----
  static final VoiceService _instance = VoiceService._internal();
  factory VoiceService() => _instance;
  VoiceService._internal();

  // ---- VOICE ENGINE VARIABLES ----
  RtcEngine? _engine; // The actual Agora Engine

  bool _isMuted = false;
  bool _isSpeakerPhone = true;
  String? _currentRoomCode;

  // Getters to read status from any UI screen
  bool get isMuted => _isMuted;
  bool get isSpeakerPhone => _isSpeakerPhone;
  String? get currentRoomCode => _currentRoomCode;

  /// Call this once when the app launches (e.g., in main.dart)
  /// Note: Pass your actual Agora App ID into this method from main.dart
  Future<void> initEngine(String appId) async {
    if (_engine != null) return; // Already initialized

    try {
      debugPrint("🎙️ Initializing Agora Voice Engine...");
      _engine = createAgoraRtcEngine();

      // Initialize with your Agora App ID
      await _engine!.initialize(RtcEngineContext(appId: appId));

      // Enable the audio module
      await _engine!.enableAudio();

      // Set default speakerphone state
      await _engine!.setEnableSpeakerphone(_isSpeakerPhone);

    } catch (e) {
      debugPrint("❌ Voice Initialization Failed: $e");
    }
  }

  /// Call this inside your OnlineLobbyScreen when the player successfully joins a lobby
  Future<void> joinVoiceRoom(String roomCode, String playerName) async {
    if (_currentRoomCode == roomCode) return; // Already in this room

    _currentRoomCode = roomCode;
    debugPrint("🎙️ Joining Voice Channel: $roomCode as $playerName");

    try {
      await _engine!.joinChannel(
        token: "", // Keep empty if you are not using an Agora secure token server yet
        channelId: roomCode,
        uid: 0, // CRITICAL FIX: 0 forces Agora to auto-assign a unique ID, preventing collisions
        options: const ChannelMediaOptions(
          // CRITICAL FIX: Forces EVERY player to have an open mic, fixing the "4th player mute" bug
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
        ),
      );

      _isMuted = false; // Reset mute status on new room entry
    } catch (e) {
      debugPrint("❌ Failed to join voice room: $e");
    }
  }

  /// Toggles local microphone state. Accessible from widgets/voice_controls_bar.dart
  Future<void> toggleMute() async {
    _isMuted = !_isMuted;
    debugPrint("🎙️ Microphone Mute Status: $_isMuted");

    try {
      // Tells Agora to mute/unmute the user's microphone
      await _engine!.muteLocalAudioStream(_isMuted);
    } catch (e) {
      debugPrint("❌ Failed to toggle mute: $e");
    }
  }

  /// Toggles phone earpiece vs speaker output
  Future<void> toggleSpeaker() async {
    _isSpeakerPhone = !_isSpeakerPhone;
    debugPrint("🎙️ Speakerphone Status: $_isSpeakerPhone");

    try {
      // Tells Agora to route audio to the main speaker or the earpiece
      await _engine!.setEnableSpeakerphone(_isSpeakerPhone);
    } catch (e) {
      debugPrint("❌ Failed to toggle speaker: $e");
    }
  }

  /// Call this ONLY when leaving the game completely back to the Main Menu
  Future<void> leaveVoiceRoom() async {
    if (_currentRoomCode == null) return;

    debugPrint("🎙️ Disconnecting from Voice Channel: $_currentRoomCode");
    try {
      // Disconnects from the current channel
      await _engine!.leaveChannel();
      _currentRoomCode = null;
    } catch (e) {
      debugPrint("❌ Error leaving voice channel: $e");
    }
  }
}