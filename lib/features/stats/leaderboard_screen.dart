import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/player_profile.dart';
import '../../core/services/stats_manager.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  List<PlayerProfile> _profiles = [];

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  void _loadStats() {
    setState(() {
      _profiles = StatsManager.getAllProfiles();
      _profiles.sort((a, b) {
        int aTotal = a.impostorWins + a.crewmateWins;
        int bTotal = b.impostorWins + b.crewmateWins;
        return bTotal.compareTo(aTotal);
      });
    });
  }

  // NEW: Confirmation Dialog before deleting
  void _confirmDelete(PlayerProfile profile) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: Colors.redAccent, width: 1),
          borderRadius: BorderRadius.circular(12),
        ),
        title: const Text(
          'PURGE RECORD?',
          style: TextStyle(
            color: Colors.redAccent,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
        content: Text(
          'Are you sure you want to permanently delete the operative record for ${profile.name.toUpperCase()}?\n\nThis action cannot be undone.',
          style: const TextStyle(color: Colors.white, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context); // Close dialog
              await StatsManager.deleteProfile(profile.name); // Delete from DB
              _loadStats(); // Refresh the screen
            },
            child: const Text(
              'DELETE',
              style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String label, int value, Color color) {
    return Column(
      children: [
        Text(
          value.toString(),
          style: TextStyle(
            color: color,
            fontSize: 20,
            fontWeight: FontWeight.bold,
            shadows: [BoxShadow(color: color, blurRadius: 10)],
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 10,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'OPERATIVE STATS',
          style: TextStyle(letterSpacing: 2, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _profiles.isEmpty
          ? const Center(
        child: Text(
          'NO DATA LOGGED.\nPLAY A MATCH TO INITIATE TRACKING.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary, letterSpacing: 1.5),
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _profiles.length,
        itemBuilder: (context, index) {
          final profile = _profiles[index];
          final winRate = profile.gamesPlayed > 0
              ? (((profile.impostorWins + profile.crewmateWins) / profile.gamesPlayed) * 100).toStringAsFixed(1)
              : "0.0";

          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primary.withOpacity(0.5)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.1),
                  blurRadius: 10,
                  spreadRadius: 2,
                )
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '#${index + 1} ${profile.name.toUpperCase()}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        'WIN RATE: $winRate%',
                        style: const TextStyle(
                          color: AppColors.accent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      // NEW: Delete Button
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.grey, size: 20),
                        onPressed: () => _confirmDelete(profile),
                        splashRadius: 20,
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(color: AppColors.textSecondary),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatColumn('PLAYED', profile.gamesPlayed, Colors.white),
                      _buildStatColumn('IMP WINS', profile.impostorWins, AppColors.accent),
                      _buildStatColumn('CREW WINS', profile.crewmateWins, AppColors.secondary),
                      _buildStatColumn('ELIMINATED', profile.timesEliminated, Colors.redAccent),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}