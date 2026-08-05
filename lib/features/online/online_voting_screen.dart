import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/network_manager.dart';
import '../../widgets/neon_button.dart';
import 'online_results_screen.dart';
import 'widgets/voice_controls_bar.dart';
import 'widgets/global_chat_sheet.dart';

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

  String? _temporarySelection; // Tracks item clicked before locking
  String? _selectedVote;       // The final locked vote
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

  // Two-step verification confirmation step
  void _confirmAndLockVote() async {
    if (_hasVoted || _temporarySelection == null) return;

    setState(() {
      _selectedVote = _temporarySelection;
      _hasVoted = true;
    });

    await NetworkManager.submitVote(
      widget.roomCode,
      widget.playerName,
      _selectedVote!,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('VOTE LOCKED IN SUCCESSFULLY.'),
          backgroundColor: AppColors.accent,
        ),
      );
    }
  }

  Future<void> _tallyVotesWithMajorityRule() async {
    final playersSnap = await _roomRef.child('players').get();
    final votesSnap = await _roomRef.child('votes').get();

    int totalPlayers = (playersSnap.value as Map).length;
    int majorityThreshold = totalPlayers ~/ 2;

    Map<String, int> voteCounts = {};
    if (votesSnap.exists) {
      Map<dynamic, dynamic> votes = votesSnap.value as Map<dynamic, dynamic>;
      votes.forEach((voter, votedFor) {
        voteCounts[votedFor] = (voteCounts[votedFor] ?? 0) + 1;
      });
    }

    String? topVotedPlayer;
    int highestVotes = 0;

    voteCounts.forEach((player, count) {
      if (count > highestVotes) {
        highestVotes = count;
        topVotedPlayer = player;
      }
    });

    // ... inside your _tallyVotesWithMajorityRule() function ...

    String winner = 'impostors';
    String eliminated = 'No one (No Majority)';

    // CREWMATES WIN RULE: The Impostor must receive STRICTLY > 50% of total votes
    if (highestVotes > majorityThreshold && topVotedPlayer != null) {
      eliminated = topVotedPlayer!;

      // SAFEGUARD: Even if the imposter disconnected, check if the voted name was originally an imposter!
      if (_impostors.contains(topVotedPlayer)) {
        winner = 'crewmates'; // Caught an impostor!
      } else {
        winner = 'impostors'; // Eliminated a crewmate
      }
    } else {
      // Tie or scattered vote: Impostors win by default
      winner = 'impostors';
    }

    await _roomRef.update({
      'status': 'results',
      'winner': winner,
      'eliminated': eliminated,
    });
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
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              'ELIMINATE THE ANOMALY',
              style: TextStyle(
                color: AppColors.accent,
                fontSize: 18,
                letterSpacing: 2,
                fontWeight: FontWeight.bold,
              ),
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

                    // Highlight logic using the new temporary pointer variable
                    final isSelected = _temporarySelection == targetName;

                    return GestureDetector(
                      onTap: () {
                        // Prevent clicking on yourself or modifying selections after locking
                        if (isMe || _hasVoted) return;
                        setState(() {
                          _temporarySelection = targetName;
                        });
                      },
                      child: Card(
                        color: isSelected
                            ? AppColors.accent.withValues(alpha: 0.2)
                            : AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: isSelected ? AppColors.accent : AppColors.primary,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: ListTile(
                          title: Text(
                            targetName + (isMe ? ' (YOU)' : ''),
                            style: TextStyle(
                              color: isMe ? Colors.grey : Colors.white,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                          trailing: _hasVoted && _selectedVote == targetName
                              ? const Icon(Icons.lock, color: Colors.redAccent) // Visual lock indicator
                              : isSelected
                              ? const Icon(Icons.check_circle_outline, color: AppColors.accent)
                              : null,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // Dynamic button configuration section based on state configurations
          if (!_hasVoted)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: NeonButton(
                text: 'LOCK VOTE',
                icon: Icons.lock_outline,
                color: AppColors.accent,
                // Pass it directly; the internal method handles checking for empty selections Safely!
                onPressed: _confirmAndLockVote,
              ),
            ),

          if (widget.isHost)
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: NeonButton(
                text: 'TALLY VOTES',
                icon: Icons.calculate,
                color: Colors.redAccent,
                onPressed: () => _tallyVotesWithMajorityRule(),
              ),
            )
          else if (_hasVoted)
            const Padding(
              padding: EdgeInsets.all(32.0),
              child: Text(
                'VOTE SECURED.\nWAITING FOR PROTOCOL COMPUTATION...',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  letterSpacing: 1.5,
                  height: 1.5,
                ),
              ),
            ),
        ],
      ),
    );
  }
}