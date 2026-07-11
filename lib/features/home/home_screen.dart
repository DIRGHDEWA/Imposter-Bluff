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
          body: Center(
              child: CircularProgressIndicator(color: AppColors.primary)
          )
      );
    }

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
                      const Icon(Icons.public, size: 80, color: AppColors.primary),
                      const SizedBox(height: 10),

                      // --- UPGRADED GAME LOGO ---
                      Column(
                        children: [
                          const Text(
                            'IMPOSTER',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 52,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              letterSpacing: 8,
                              shadows: [
                                Shadow(color: Colors.redAccent, blurRadius: 20, offset: Offset(0, 2)),
                                Shadow(color: Colors.redAccent, blurRadius: 40, offset: Offset(0, -2)),
                              ],
                            ),
                          ),
                          Text(
                            'BLUFF',
                            style: TextStyle(
                              color: AppColors.accent,
                              fontSize: 52,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              letterSpacing: 12,
                              shadows: [
                                Shadow(color: AppColors.accent, blurRadius: 20, offset: Offset(0, 2)),
                                Shadow(color: AppColors.accent, blurRadius: 40, offset: Offset(0, -2)),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 50),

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
                      Icon(Icons.settings, color: AppColors.textSecondary, size: 30),
                      SizedBox(width: 8),
                      Text('SETTINGS', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.bold, letterSpacing: 1.5))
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