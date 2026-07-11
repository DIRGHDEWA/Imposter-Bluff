import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/stats_manager.dart';
import '../../core/services/network_manager.dart';
import '../../widgets/neon_button.dart';
import 'widgets/voice_controls_bar.dart';
import 'online_lobby_screen.dart';

class OnlineResultsScreen extends StatefulWidget {
  final String roomCode;
  final String playerName;
  final bool isHost;

  const OnlineResultsScreen({
    super.key,
    required this.roomCode,
    required this.playerName,
    required this.isHost,
  });

  @override
  State<OnlineResultsScreen> createState() => _OnlineResultsScreenState();
}

class _OnlineResultsScreenState extends State<OnlineResultsScreen> {
  late DatabaseReference _roomRef;

  bool _isLoading = true;
  bool _showEliminated = false;
  bool _showVictory = false;

  String _eliminatedPlayer = '';
  bool _impostorsWon = false;

  // NEW: State variables to hold the extracted match data
  final Map<String, String> _roles = {};
  final Map<String, String> _votes = {};

  @override
  void initState() {
    super.initState();
    _roomRef = FirebaseDatabase.instance.ref('rooms/${widget.roomCode}');
    _fetchResultsAndAnimate();
    _listenForReplay();
  }

  void _listenForReplay() {
    _roomRef.child('status').onValue.listen((event) {
      if (event.snapshot.value == 'waiting') {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => OnlineLobbyScreen(
                roomCode: widget.roomCode,
                playerName: widget.playerName,
                isHost: widget.isHost,
              ),
            ),
          );
        }
      }
    });
  }

  Future<void> _fetchResultsAndAnimate() async {
    final roomSnapshot = await _roomRef.get();
    if (roomSnapshot.exists) {
      Map<dynamic, dynamic> roomData = roomSnapshot.value as Map<dynamic, dynamic>;
      _eliminatedPlayer = roomData['eliminatedPlayer'] ?? 'UNKNOWN';
      _impostorsWon = roomData['impostorsWon'] ?? false;

      List<String> winners = [];
      List<String> losers = [];

      Map<dynamic, dynamic> playersData = roomData['players'] ?? {};

      // Clear maps just in case
      _roles.clear();
      _votes.clear();

      // Extract Roles
      playersData.forEach((key, value) {
        bool isImpostor = value['isImpostor'] ?? false;
        String name = value['name'];

        // Populate the roles map for the UI
        _roles[name] = isImpostor ? 'IMPOSTER' : 'CREWMATE';

        if (_impostorsWon) {
          if (isImpostor) winners.add(name);
          else losers.add(name);
        } else {
          if (!isImpostor) winners.add(name);
          else losers.add(name);
        }
      });

      // Extract Votes
      if (roomData['votes'] != null) {
        Map<dynamic, dynamic> rawVotes = roomData['votes'];
        rawVotes.forEach((voter, votedFor) {
          _votes[voter.toString()] = votedFor.toString();
        });
      }

      StatsManager.recordGameResults(
        eliminatedPlayerName: _eliminatedPlayer,
        impostorsWon: _impostorsWon,
        winners: winners,
        losers: losers,
      );

      setState(() => _isLoading = false);
      _triggerAnimations();
    }
  }

  void _triggerAnimations() async {
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _showEliminated = true);
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _showVictory = true);
  }

  void _leaveGame() {
    NetworkManager.kickPlayer(widget.roomCode, widget.playerName);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  // NEW: The requested result list builder method
  Widget _buildResultList() {
    return ListView.builder(
      shrinkWrap: true, // Required when placing a ListView inside a Column
      itemCount: _roles.keys.length,
      itemBuilder: (context, index) {
        String name = _roles.keys.elementAt(index);
        String role = _roles[name] ?? 'UNKNOWN';
        String votedFor = _votes[name] ?? 'NO VOTE';

        bool isImposter = role == 'IMPOSTER';

        return Card(
          color: AppColors.surface,
          margin: const EdgeInsets.symmetric(vertical: 4), // Slimmed down to fit nicely
          shape: RoundedRectangleBorder(
            side: BorderSide(color: isImposter ? Colors.redAccent : Colors.blueAccent),
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            title: Text(
              name,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
            subtitle: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: isImposter ? Colors.redAccent.withValues(alpha: 0.2) : Colors.blueAccent.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    role,
                    style: TextStyle(
                        color: isImposter ? Colors.redAccent : Colors.blueAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.bold
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '🎯 Voted For: $votedFor',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: AppColors.accent),
              SizedBox(height: 20),
              Text('CALCULATING VOTES...', style: TextStyle(color: AppColors.accent, letterSpacing: 2)),
            ],
          ),
        ),
      );
    }

    final victoryColor = _impostorsWon ? AppColors.accent : AppColors.secondary;
    final victoryText = _impostorsWon ? 'IMPOSTORS WIN' : 'CREWMATES WIN';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: const [VoiceControlsBar()],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
        child: Column(
          children: [
            AnimatedOpacity(
              opacity: _showEliminated ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 800),
              child: Column(
                children: [
                  const Text('THE VOTES ARE IN.', style: TextStyle(color: AppColors.textSecondary, letterSpacing: 2)),
                  const SizedBox(height: 10),
                  Text(
                    _eliminatedPlayer,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontSize: 32, // Slightly reduced to fit the new list
                      fontWeight: FontWeight.bold,
                      letterSpacing: 3,
                      shadows: [Shadow(color: Colors.redAccent, blurRadius: 15)],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _eliminatedPlayer.contains('TIE') || _eliminatedPlayer.contains('SKIPPED')
                        ? 'NO ONE WAS EJECTED'
                        : 'WAS EJECTED',
                    style: const TextStyle(color: Colors.white, fontSize: 18),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            AnimatedOpacity(
              opacity: _showVictory ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 800),
              child: Text(
                victoryText,
                style: TextStyle(
                  color: victoryColor,
                  fontSize: 32, // Slightly reduced to fit the new list
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4,
                  shadows: [Shadow(color: victoryColor, blurRadius: 20)],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // NEW: The Color-Coded Stats Matrix inside an Expanded widget
            Expanded(
              child: AnimatedOpacity(
                opacity: _showVictory ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 1000),
                child: _buildResultList(),
              ),
            ),

            const SizedBox(height: 16),

            // BUTTONS FIXED AT THE BOTTOM
            AnimatedOpacity(
              opacity: _showVictory ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 800),
              child: Column(
                children: [
                  if (widget.isHost)
                    NeonButton(
                      text: 'PLAY AGAIN',
                      icon: Icons.refresh,
                      color: AppColors.accent,
                      onPressed: () {
                        NetworkManager.resetRoomToLobby(widget.roomCode);
                      },
                    ),
                  const SizedBox(height: 16),
                  NeonButton(
                    text: 'DISCONNECT',
                    icon: Icons.exit_to_app,
                    color: Colors.redAccent,
                    onPressed: _leaveGame,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}