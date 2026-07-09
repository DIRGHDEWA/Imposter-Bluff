import 'package:flutter/material.dart';
import '../../../core/services/voice_manager.dart';
import '../../../core/constants/app_colors.dart';

class VoiceControlsBar extends StatefulWidget {
  const VoiceControlsBar({super.key});

  @override
  State<VoiceControlsBar> createState() => _VoiceControlsBarState();
}

class _VoiceControlsBarState extends State<VoiceControlsBar> {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(VoiceManager.isSpeakerOn ? Icons.volume_up : Icons.volume_off,
              color: VoiceManager.isSpeakerOn ? AppColors.accent : Colors.red),
          onPressed: () async {
            await VoiceManager.toggleSpeaker(!VoiceManager.isSpeakerOn);
            setState(() {});
          },
        ),
        IconButton(
          icon: Icon(VoiceManager.isMuted ? Icons.mic_off : Icons.mic,
              color: VoiceManager.isMuted ? Colors.red : AppColors.accent),
          onPressed: () async {
            await VoiceManager.toggleMic(!VoiceManager.isMuted);
            setState(() {});
          },
        ),
      ],
    );
  }
}