import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/settings_manager.dart';
import '../../widgets/neon_button.dart';
import '../offline/player_setup_screen.dart';
import '../stats/leaderboard_screen.dart';
import '../online/online_menu_screen.dart';
import '../../screens/settings_screen.dart';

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

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
          backgroundColor: AppColors.background,
          body: Center(
              child: CircularProgressIndicator(color: AppColors.accent)
          )
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // --- NEW BIOMETRIC ICON ---
                      // --- NEW BIOMETRIC HOODED LOGO ---
                      Container(
                        padding: const EdgeInsets.all(4), // Slight padding for the border
                        decoration: BoxDecoration(
                          shape: BoxShape.circle, // Keeps the glowing circle effect
                          color: AppColors.surface,
                          border: Border.all(color: AppColors.accent.withValues(alpha: 0.5), width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.accent.withValues(alpha: 0.2),
                              blurRadius: 40,
                              spreadRadius: 10,
                            )
                          ],
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/imposter-bluff_icon.png',
                            width: 90,
                            height: 90,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),

                      // --- UPGRADED SLEEK LOGO ---
                      const Text(
                        'IMPOSTER',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 42,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 16, // Wide spacing for premium look
                        ),
                      ),
                      const Text(
                        'BLUFF',
                        style: TextStyle(
                          color: AppColors.accent,
                          fontSize: 42,
                          fontWeight: FontWeight.w300, // Thin font for contrast
                          letterSpacing: 20,
                          shadows: [
                            Shadow(color: AppColors.accent, blurRadius: 10),
                          ],
                        ),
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
                        icon: Icons.wifi_tethering,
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
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  );
                },
                child: const Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.settings, color: AppColors.textSecondary, size: 24),
                      SizedBox(width: 8),
                      Text('SYSTEM PREFERENCES', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.bold, letterSpacing: 2))
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}