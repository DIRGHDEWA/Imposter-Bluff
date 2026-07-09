import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/settings_manager.dart';
import '../../widgets/neon_button.dart';
import '../offline/player_setup_screen.dart';
import '../stats/leaderboard_screen.dart';
import '../online/online_menu_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    await SettingsManager.init();
    setState(() => _isLoading = false);
  }

  void _showSettingsDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return StatefulBuilder(
            builder: (context, setModalState) {
              return Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('GAME SETTINGS', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 2)),
                    const SizedBox(height: 24),
                    SwitchListTile(
                      title: const Text('Sound Effects & Music', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      subtitle: const Text('Play immersive sounds during gameplay', style: TextStyle(color: AppColors.textSecondary)),
                      activeColor: AppColors.primary,
                      value: SettingsManager.audioEnabled,
                      onChanged: (val) async {
                        await SettingsManager.toggleAudio(val);
                        setModalState(() {});
                        setState(() {});
                      },
                    ),
                    const Divider(color: Colors.grey),
                    SwitchListTile(
                      title: const Text('3D Animations', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      subtitle: const Text('Card flips and dynamic transitions', style: TextStyle(color: AppColors.textSecondary)),
                      activeColor: AppColors.primary,
                      value: SettingsManager.animationsEnabled,
                      onChanged: (val) async {
                        await SettingsManager.toggleAnimations(val);
                        setModalState(() {});
                        setState(() {});
                      },
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              );
            }
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.primary)));

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.public, size: 100, color: AppColors.primary),
                      const SizedBox(height: 20),
                      const Text(
                          'IMPOSTOR X',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 48,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 4,
                              shadows: [Shadow(color: AppColors.primary, blurRadius: 20)]
                          )
                      ),
                      const SizedBox(height: 60),

                      // 1. OFFLINE LOCAL PLAY BUTTON
                      NeonButton(
                        text: 'LOCAL PASS & PLAY',
                        icon: Icons.people,
                        color: AppColors.primary,
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const PlayerSetupScreen()),
                          );
                        },
                      ),
                      const SizedBox(height: 20),

                      // 2. ONLINE MULTIPLAYER BUTTON
                      NeonButton(
                        text: 'GLOBAL MULTIPLAYER',
                        icon: Icons.public,
                        color: AppColors.accent,
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const OnlineMenuScreen()),
                          );
                        },
                      ),
                      const SizedBox(height: 20),

                      // 3. STATS LEADERBOARD BUTTON
                      NeonButton(
                        text: 'OPERATIVE STATS',
                        icon: Icons.bar_chart,
                        color: AppColors.secondary,
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const LeaderboardScreen()),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // SETTINGS BUTTON AT BOTTOM
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.settings, color: AppColors.textSecondary, size: 30),
                    onPressed: _showSettingsDialog,
                  ),
                  const Text('SETTINGS', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.bold, letterSpacing: 1.5))
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}