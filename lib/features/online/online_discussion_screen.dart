import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/network_manager.dart';
import '../../widgets/neon_button.dart';
import 'online_voting_screen.dart';
import 'widgets/voice_controls_bar.dart';
import 'widgets/global_chat_sheet.dart';

class OnlineDiscussionScreen extends StatefulWidget {
  final String roomCode;
  final String playerName;
  final bool isHost;

  const OnlineDiscussionScreen({
    super.key,
    required this.roomCode,
    required this.playerName,
    required this.isHost,
  });

  @override
  State<OnlineDiscussionScreen> createState() => _OnlineDiscussionScreenState();
}

class _OnlineDiscussionScreenState extends State<OnlineDiscussionScreen> {
  late DatabaseReference _roomRef;
  StreamSubscription? _roomSubscription;

  int _timeLeft = 180; // Default fallback
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _roomRef = FirebaseDatabase.instance.ref('rooms/${widget.roomCode}');
    _fetchSettingsAndStart();
    _listenForVotingPhase();
  }

  Future<void> _fetchSettingsAndStart() async {
    // Fetch custom discussion time from Host
    final snapshot = await _roomRef.child('discussionTime').get();
    if (snapshot.exists) {
      if (mounted) {
        setState(() {
          _timeLeft = (snapshot.value as num).toInt();
        });
      }
    }
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeLeft > 0) {
        setState(() => _timeLeft--);
      } else {
        _timer?.cancel();
        if (widget.isHost) {
          NetworkManager.startVoting(widget.roomCode);
        }
      }
    });
  }

  void _listenForVotingPhase() {
    _roomSubscription = _roomRef.child('status').onValue.listen((event) {
      if (event.snapshot.value == 'voting') {
        if (mounted) {
          _timer?.cancel();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('VOTING PROTOCOL INITIATED')),
          );

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => OnlineVotingScreen(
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

  @override
  void dispose() {
    _timer?.cancel();
    _roomSubscription?.cancel();
    super.dispose();
  }

  String get _formattedTime {
    int minutes = _timeLeft ~/ 60;
    int seconds = _timeLeft % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    Color timerColor = _timeLeft > 30 ? AppColors.accent : Colors.redAccent;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('INTERROGATION PHASE'),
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
          const SizedBox(height: 20),
          const Text('DISCUSS AND IDENTIFY THE ANOMALY', style: TextStyle(color: AppColors.textSecondary, letterSpacing: 2)),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 40),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: timerColor, width: 2),
              boxShadow: [
                BoxShadow(color: timerColor.withValues(alpha: 0.3), blurRadius: 20, spreadRadius: 5)
              ],
            ),
            child: Text(
              _formattedTime,
              style: TextStyle(
                color: timerColor,
                fontSize: 50,
                fontWeight: FontWeight.bold,
                letterSpacing: 5,
              ),
            ),
          ),
          const SizedBox(height: 30),

          // NEW: Player UI List for easy discussion reference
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

                    return Card(
                      color: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: isMe ? AppColors.accent : AppColors.primary),
                      ),
                      child: ListTile(
                        leading: const Icon(Icons.person, color: AppColors.secondary),
                        title: Text(
                          targetName,
                          style: TextStyle(
                            color: isMe ? AppColors.accent : Colors.white,
                            fontWeight: isMe ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        trailing: isMe ? const Text('YOU', style: TextStyle(color: AppColors.accent, fontSize: 10)) : null,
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
                text: 'FORCE VOTE NOW',
                icon: Icons.how_to_vote,
                color: Colors.redAccent,
                onPressed: () => NetworkManager.startVoting(widget.roomCode),
              ),
            )
          else
            const Padding(
              padding: EdgeInsets.all(32.0),
              child: Text(
                'MAINTAINING COMMS...\nWAITING FOR HOST TO CALL A VOTE.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, letterSpacing: 1.5, height: 1.5),
              ),
            ),
        ],
      ),
    );
  }
}