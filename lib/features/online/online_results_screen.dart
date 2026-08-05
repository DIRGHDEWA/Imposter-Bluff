import 'dart:async'; // Required for StreamSubscription
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/stats_manager.dart';
import '../../core/services/network_manager.dart';
import '../../widgets/neon_button.dart';
import 'widgets/voice_controls_bar.dart';
import 'online_lobby_screen.dart';
import 'widgets/global_chat_sheet.dart';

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
  StreamSubscription<DatabaseEvent>? _resultsSubscription; // ADDED: To listen for the exact moment votes are ready

  bool _isLoading = true;
  bool _showEliminated = false;
  bool _showVictory = false;

  String _eliminatedPlayer = '';
  bool _impostorsWon = false;

  final Map<String, String> _roles = {};
  final Map<String, String> _votes = {};

  @override
  void initState() {
    super.initState();
    _roomRef = FirebaseDatabase.instance.ref('rooms/${widget.roomCode}');
    _fetchResultsAndAnimate();
    _listenForReplay();
  }

  @override
  void dispose() {
    _resultsSubscription?.cancel(); // Clean up the listener when leaving the screen
    super.dispose();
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

  // FIXED: Changed from .get() to .listen() to wait for the network to finish syncing
  void _fetchResultsAndAnimate() {
    _resultsSubscription = _roomRef.onValue.listen((event) {
      if (!event.snapshot.exists) return;

      Map<dynamic, dynamic> roomData = event.snapshot.value as Map<dynamic, dynamic>;

      // 1. THE RACE CONDITION FIX:
      // If the database hasn't saved the eliminated player yet, KEEP WAITING.
      if (roomData['eliminatedPlayer'] == null) return;

      // Prevent animations from triggering twice if the database updates again
      if (!_isLoading) return;

      String rawEliminatedData = roomData['eliminatedPlayer'].toString();
      _impostorsWon = roomData['impostorsWon'] ?? false;

      List<String> winners = [];
      List<String> losers = [];
      Map<dynamic, dynamic> playersData = roomData['players'] ?? {};

      _roles.clear();
      _votes.clear();

      // 2. THE ID-TO-NAME FIX:
      // In case the voting screen saved the Player ID instead of their Name,
      // this loop finds the exact Name associated with that ID.
      String actualPlayerName = rawEliminatedData;

      playersData.forEach((key, value) {
        bool isImpostor = value['isImpostor'] ?? false;
        String name = value['name'];

        // If the raw data matches the player's ID OR Name, lock in the real name
        if (key.toString() == rawEliminatedData || name == rawEliminatedData) {
          actualPlayerName = name;
        }

        _roles[name] = isImpostor ? 'IMPOSTER' : 'CREWMATE';

        if (_impostorsWon) {
          if (isImpostor) {
            winners.add(name);
          } else {
            losers.add(name);
          }
        } else {
          if (!isImpostor) {
            winners.add(name);
          } else {
            losers.add(name);
          }
        }
      });

      // Handle Tie or Skipped votes safely
      if (rawEliminatedData.contains('TIE') || rawEliminatedData.contains('SKIPPED') || rawEliminatedData.contains('NO ONE')) {
        _eliminatedPlayer = rawEliminatedData;
      } else {
        _eliminatedPlayer = actualPlayerName; // Set the confirmed name
      }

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

      if (mounted) {
        setState(() => _isLoading = false);
        _triggerAnimations();
      }
    });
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

  Widget _buildResultList() {
    return ListView.builder(
      shrinkWrap: true,
      itemCount: _roles.keys.length,
      itemBuilder: (context, index) {
        String name = _roles.keys.elementAt(index);
        String role = _roles[name] ?? 'UNKNOWN';
        String votedFor = _votes[name] ?? 'NO VOTE';

        bool isImposter = role == 'IMPOSTER';

        return Card(
          color: AppColors.surface,
          margin: const EdgeInsets.symmetric(vertical: 4),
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
        actions: [
          const VoiceControlsBar(),
          IconButton(
            icon: const Icon(Icons.chat, color: Colors.white),
            onPressed: () {
              GlobalChatSheet.show(context, widget.roomCode, widget.playerName);
            },
          ),
        ],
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
                      fontSize: 32,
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
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4,
                  shadows: [Shadow(color: victoryColor, blurRadius: 20)],
                ),
              ),
            ),

            const SizedBox(height: 20),

            Expanded(
              child: AnimatedOpacity(
                opacity: _showVictory ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 1000),
                child: _buildResultList(),
              ),
            ),

            const SizedBox(height: 16),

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