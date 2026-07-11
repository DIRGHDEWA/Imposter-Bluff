import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../core/services/settings_manager.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('SYSTEM PREFERENCES', style: TextStyle(letterSpacing: 2, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16.0),
          child: Column(
            children: [
              // --- SOUND TOGGLE ---
              SwitchListTile(
                activeColor: AppColors.accent,
                title: const Text('AUDIO FX', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                subtitle: const Text('Enable in-game sound effects', style: TextStyle(color: AppColors.textSecondary)),
                secondary: Icon(SettingsManager.audioEnabled ? Icons.volume_up : Icons.volume_off, color: AppColors.primary),
                value: SettingsManager.audioEnabled,
                onChanged: (value) {
                  setState(() {
                    SettingsManager.audioEnabled = value;
                  });
                },
              ),

              const Divider(color: Colors.white12, indent: 20, endIndent: 20),

              // --- VIBRATION TOGGLE ---
              SwitchListTile(
                activeColor: AppColors.accent,
                title: const Text('HAPTIC FEEDBACK', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                subtitle: const Text('Enable physical device vibrations', style: TextStyle(color: AppColors.textSecondary)),
                secondary: Icon(SettingsManager.vibrationEnabled ? Icons.vibration : Icons.smartphone, color: AppColors.primary),
                value: SettingsManager.vibrationEnabled,
                onChanged: (value) {
                  setState(() {
                    SettingsManager.vibrationEnabled = value;
                  });
                },
              ),

              const SizedBox(height: 120),

              // --- SUPERIOR SIGNATURE FOOTER ---
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 1,
                    width: 120,
                    color: Colors.white24,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'DEVELOPED BY',
                    style: TextStyle(
                      color: Colors.white.withAlpha(100),
                      fontSize: 11,
                      letterSpacing: 5,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.primary.withAlpha(128), width: 1.5),
                      borderRadius: BorderRadius.circular(4),
                      color: AppColors.primary.withAlpha(13),
                    ),
                    child: const Text(
                      'DIRGH',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 8,
                        shadows: [
                          Shadow(color: AppColors.primary, blurRadius: 12),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}