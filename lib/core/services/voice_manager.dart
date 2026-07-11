import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:permission_handler/permission_handler.dart';

class VoiceManager {
  // TODO: Paste your actual Agora App ID inside these quotes!
  static const String appId = "77b8d20571ad44849879ef84c0787712";

  static late RtcEngine _engine;
  static bool isMuted = true; // Start muted by default
  static bool isSpeakerOn = true;
  static bool _isInitialized = false;

  static Future<void> init() async {
    if (_isInitialized) return;

    print("🎙️ [VOICE] Requesting microphone permissions...");
    // 1. Force the popup to ask for Microphone access
    var status = await Permission.microphone.request();
    if (status != PermissionStatus.granted) {
      print("❌ [VOICE] Microphone permission denied by user!");
      return;
    }

    print("🎙️ [VOICE] Initializing Agora Engine...");
    _engine = createAgoraRtcEngine();
    await _engine.initialize(const RtcEngineContext(
      appId: appId,
      channelProfile: ChannelProfileType.channelProfileCommunication,
    ));

    // 2. Set up the Debug Trackers!
    _engine.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
          print("✅ [VOICE] Successfully joined channel: ${connection.channelId}");
        },
        onUserJoined: (RtcConnection connection, int remoteUid, int elapsed) {
          print("👋 [VOICE] Another operative (UID: $remoteUid) connected to audio!");
        },
        onUserOffline: (RtcConnection connection, int remoteUid, UserOfflineReasonType reason) {
          print("👻 [VOICE] Operative (UID: $remoteUid) disconnected.");
        },
        onError: (ErrorCodeType err, String msg) {
          print("🚨 [VOICE ERROR] $err : $msg");
        },
      ),
    );

    _isInitialized = true;
    print("✅ [VOICE] Initialization complete.");
  }

  static Future<void> joinChannel(String roomCode) async {
    if (!_isInitialized) await init();

    print("📡 [VOICE] Attempting to join channel: $roomCode...");

    // --- NEW: Force audio to the main loudspeaker immediately! ---
    await _engine.setDefaultAudioRouteToSpeakerphone(true);

    // Join the channel. (Leave token as empty string "" if using Testing Mode in Agora)
    await _engine.joinChannel(
      token: "",
      channelId: roomCode,
      uid: 0, // 0 lets Agora auto-assign a random ID
      options: const ChannelMediaOptions(
        autoSubscribeAudio: true,
        publishMicrophoneTrack: true,
        clientRoleType: ClientRoleType.clientRoleBroadcaster,
      ),
    );

    // Apply the default states
    await toggleMic(isMuted);
    await toggleSpeaker(isSpeakerOn);
  }

  static Future<void> leaveChannel() async {
    if (!_isInitialized) return;
    print("🔌 [VOICE] Leaving channel...");
    await _engine.leaveChannel();
  }

  static Future<void> toggleMic(bool enable) async {
    if (!_isInitialized) return;
    isMuted = enable;
    await _engine.muteLocalAudioStream(isMuted);
    print(isMuted ? "🔇 [VOICE] Microphone MUTED" : "🎤 [VOICE] Microphone LIVE");
  }

  // --- UPDATED: Actually mute incoming audio instead of routing to earpiece ---
  static Future<void> toggleSpeaker(bool enable) async {
    if (!_isInitialized) return;
    isSpeakerOn = enable;

    // true = Mute everyone else, false = Hear everyone else
    await _engine.muteAllRemoteAudioStreams(!isSpeakerOn);
    print(isSpeakerOn ? "🔊 [VOICE] Incoming Audio ON" : "🔈 [VOICE] Incoming Audio MUTED");
  }
}