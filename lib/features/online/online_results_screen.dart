import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/stats_manager.dart';
import '../../core/services/network_manager.dart'; // NEW
import '../../widgets/neon_button.dart';
import 'widgets/voice_controls_bar.dart'; // NEW
import 'online_lobby_screen.dart'; // NEW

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

  @override
  void initState() {
    super.initState();
    _roomRef = FirebaseDatabase.instance.ref('rooms/${widget.roomCode}');
    _fetchResultsAndAnimate();
    _listenForReplay(); // NEW: Listen for the host to reset the room
  }

  // NEW: Triggers when the Host presses "Play Again"
  void _listenForReplay() {
    _roomRef.child('status').onValue.listen((event) {
      if (event.snapshot.value == 'waiting') {
        if (mounted) {
          // Send everyone back to a fresh Lobby screen!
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

      Map<dynamic, dynamic> playersData = roomData['players'];
      playersData.forEach((key, value) {
        bool isImpostor = value['isImpostor'] ?? false;
        String name = value['name'];

        if (_impostorsWon) {
          if (isImpostor) winners.add(name);
          else losers.add(name);
        } else {
          if (!isImpostor) winners.add(name);
          else losers.add(name);
        }
      });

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
    NetworkManager.kickPlayer(widget.roomCode, widget.playerName); // Remove self from database
    Navigator.of(context).popUntil((route) => route.isFirst); // Go to Home Screen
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
      // NEW: Added an AppBar just to hold the Voice Controls!
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: const [VoiceControlsBar()],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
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
                        fontSize: 40,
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
                      style: const TextStyle(color: Colors.white, fontSize: 20),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 60),

              AnimatedOpacity(
                opacity: _showVictory ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 800),
                child: Column(
                  children: [
                    Text(
                      victoryText,
                      style: TextStyle(
                        color: victoryColor,
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 4,
                        shadows: [Shadow(color: victoryColor, blurRadius: 20)],
                      ),
                    ),
                    const SizedBox(height: 60),

                    // NEW: DYNAMIC BUTTONS FOR HOST VS PLAYERS
                    if (widget.isHost)
                      NeonButton(
                        text: 'PLAY AGAIN',
                        icon: Icons.refresh,
                        color: AppColors.accent,
                        onPressed: () {
                          // This triggers the _listenForReplay() function for EVERYONE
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
      ),
    );
  }
}