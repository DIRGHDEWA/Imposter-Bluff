import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:permission_handler/permission_handler.dart';

class VoiceManager {
  static late RtcEngine _engine;
  static bool _isInitialized = false;
  static bool isMuted = true;// We start muted so there isn't sudden echo

  static bool isSpeakerOn = true;

  static Future<void> toggleSpeaker(bool enable) async {
    isSpeakerOn = enable;
    await _engine.setEnableSpeakerphone(enable);
  }

  // TODO: PASTE YOUR AGORA APP ID HERE
  static const String _appId = 'a40143a615dd4247b4b8e23c8cec4927';

  /// 1. Boot up the engine and ask for mic permissions
  static Future<void> init() async {
    if (_isInitialized) return;

    // Ask the OS for microphone access
    await [Permission.microphone].request();

    // Create and initialize the Agora Engine
    _engine = createAgoraRtcEngine();
    await _engine.initialize(const RtcEngineContext(
      appId: _appId,
      channelProfile: ChannelProfileType.channelProfileCommunication,
    ));

    _isInitialized = true;
  }

  /// 2. Join the secure voice channel
  static Future<void> joinChannel(String roomCode) async {
    if (!_isInitialized) await init();

    // We use the 6-digit room code as the actual voice channel name!
    // Passing '' for the token works because you set your Agora project to "Testing Mode"
    await _engine.joinChannel(
      token: '',
      channelId: roomCode,
      uid: 0, // 0 tells Agora to assign a random ID automatically
      options: const ChannelMediaOptions(
        clientRoleType: ClientRoleType.clientRoleBroadcaster,
        autoSubscribeAudio: true,
        publishMicrophoneTrack: true,
      ),
    );

    // Ensure the mic starts muted
    await toggleMic(true);
  }

  /// 3. Mute / Unmute the microphone
  static Future<void> toggleMic(bool mute) async {
    isMuted = mute;
    await _engine.muteLocalAudioStream(mute);
  }

  /// 4. Leave the channel when the discussion ends
  static Future<void> leaveChannel() async {
    if (_isInitialized) {
      await _engine.leaveChannel();
    }
  }
}