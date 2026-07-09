import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/network_manager.dart';
import '../../widgets/neon_button.dart';
import 'online_results_screen.dart';
import 'widgets/voice_controls_bar.dart'; // NEW

class OnlineVotingScreen extends StatefulWidget {
  final String roomCode;
  final String playerName;
  final bool isHost;

  const OnlineVotingScreen({
    super.key,
    required this.roomCode,
    required this.playerName,
    required this.isHost,
  });

  @override
  State<OnlineVotingScreen> createState() => _OnlineVotingScreenState();
}

class _OnlineVotingScreenState extends State<OnlineVotingScreen> {
  late DatabaseReference _roomRef;
  StreamSubscription? _roomSubscription;

  String? _selectedVote;
  bool _hasVoted = false;
  List<String> _impostors = [];

  @override
  void initState() {
    super.initState();
    _roomRef = FirebaseDatabase.instance.ref('rooms/${widget.roomCode}');
    _fetchImpostors();
    _listenForResults();
  }

  Future<void> _fetchImpostors() async {
    if (!widget.isHost) return;

    final snapshot = await _roomRef.child('players').get();
    if (snapshot.exists) {
      Map<dynamic, dynamic> players = snapshot.value as Map<dynamic, dynamic>;
      players.forEach((key, value) {
        if (value['isImpostor'] == true) {
          _impostors.add(value['name']);
        }
      });
    }
  }

  void _listenForResults() {
    _roomSubscription = _roomRef.child('status').onValue.listen((event) {
      if (event.snapshot.value == 'results') {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => OnlineResultsScreen(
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

  void _castVote(String votedFor) async {
    if (_hasVoted) return;

    setState(() {
      _selectedVote = votedFor;
      _hasVoted = true;
    });

    await NetworkManager.submitVote(widget.roomCode, widget.playerName, votedFor);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('VOTE LOCKED IN.')));
  }

  @override
  void dispose() {
    _roomSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('CAST YOUR VOTE'),
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
        actions: const [VoiceControlsBar()], // NEW: Voice Controls
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              'ELIMINATE THE ANOMALY',
              style: TextStyle(color: AppColors.accent, fontSize: 18, letterSpacing: 2, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: StreamBuilder(
              stream: _roomRef.child('players').onValue,
              builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
                if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
                  return const Center(child: CircularProgressIndicator());
                }

                Map<dynamic, dynamic> playersMap = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
                List<dynamic> playerList = playersMap.values.toList();

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  itemCount: playerList.length,
                  itemBuilder: (context, index) {
                    final targetName = playerList[index]['name'];
                    final isMe = targetName == widget.playerName;

                    return GestureDetector(
                      onTap: () => isMe ? null : _castVote(targetName),
                      child: Card(
                        // Fixed Deprecation: withOpacity is now withValues
                        color: _selectedVote == targetName ? AppColors.accent.withValues(alpha: 0.3) : AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: _selectedVote == targetName ? AppColors.accent : AppColors.primary,
                            width: _selectedVote == targetName ? 2 : 1,
                          ),
                        ),
                        child: ListTile(
                          title: Text(
                            targetName,
                            style: TextStyle(
                              color: isMe ? Colors.grey : Colors.white,
                              fontWeight: _selectedVote == targetName ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                          trailing: _selectedVote == targetName
                              ? const Icon(Icons.check_circle, color: AppColors.accent)
                              : null,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          if (widget.isHost)
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: NeonButton(
                text: 'TALLY VOTES',
                icon: Icons.calculate,
                color: Colors.redAccent,
                onPressed: () => NetworkManager.tallyVotes(widget.roomCode, _impostors),
              ),
            )
          else if (_hasVoted)
            const Padding(
              padding: EdgeInsets.all(32.0),
              child: Text(
                'VOTE SUBMITTED.\nWAITING FOR HOST TO TALLY...',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, letterSpacing: 1.5, height: 1.5),
              ),
            )
        ],
      ),
    );
  }
}