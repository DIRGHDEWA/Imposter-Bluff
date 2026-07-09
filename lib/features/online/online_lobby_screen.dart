import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:share_plus/share_plus.dart'; // NEW: For sharing the link

import '../../core/constants/app_colors.dart';
import '../../core/services/network_manager.dart';
import '../../core/services/voice_manager.dart';
import '../../widgets/neon_button.dart';
import 'widgets/voice_controls_bar.dart';
import 'online_role_screen.dart';
import 'online_category_screen.dart';
import 'dart:async';
import 'package:app_links/app_links.dart';

class OnlineLobbyScreen extends StatefulWidget {
  final String roomCode;
  final String playerName;
  final bool isHost;

  const OnlineLobbyScreen({
    super.key,
    required this.roomCode,
    required this.playerName,
    required this.isHost,
  });

  @override
  State<OnlineLobbyScreen> createState() => _OnlineLobbyScreenState();
}

class _OnlineLobbyScreenState extends State<OnlineLobbyScreen> {
  late DatabaseReference _roomRef;
  StreamSubscription? _roomSubscription;
  List<String> _currentPlayers = [];



  @override
  void initState() {
    super.initState();
    _roomRef = FirebaseDatabase.instance.ref('rooms/${widget.roomCode}');
    _listenForGameStart();

    // Connect to Voice the second they enter the Lobby!
    VoiceManager.joinChannel(widget.roomCode);
  }

  void _listenForGameStart() {
    _roomSubscription = _roomRef.child('status').onValue.listen((event) {
      if (event.snapshot.value == 'playing') {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('UPLINK ESTABLISHED. STARTING...')));

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => OnlineRoleScreen(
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
    _roomSubscription?.cancel();
    // Disconnect Voice only if they leave the Lobby to go to the Home screen
    VoiceManager.leaveChannel();
    super.dispose();
  }

  void _hostStartGame() {
    if (_currentPlayers.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('NEED AT LEAST 3 OPERATIVES TO START.')),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OnlineCategoryScreen(
          roomCode: widget.roomCode,
          playerNames: _currentPlayers,
        ),
      ),
    );
  }

  // --- NEW: SHARE INVITE LOGIC ---
  void _shareInviteLink() {
    // UPDATED: Now uses imposterbluff://
    final String deepLink = "imposterbluff://join?code=${widget.roomCode}";

    final String shareText =
        "🕵️ You're invited to a classified mission in Imposter Bluff!\n\n"
        "Room Code: ${widget.roomCode}\n\n"
        "Tap the link to join instantly:\n$deepLink";

    Share.share(shareText);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('SECURE LOBBY'),
        backgroundColor: Colors.transparent,
        actions: const [VoiceControlsBar()], // Voice Controls
      ),
      body: Column(
        children: [
          const SizedBox(height: 20),
          const Text('ROOM CODE', style: TextStyle(color: AppColors.textSecondary, letterSpacing: 2)),

          // --- NEW: SHARE BUTTON UI ADDED HERE ---
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                widget.roomCode,
                style: const TextStyle(color: Colors.white, fontSize: 50, fontWeight: FontWeight.bold, letterSpacing: 10, shadows: [Shadow(color: AppColors.primary, blurRadius: 20)]),
              ),
              const SizedBox(width: 10),
              IconButton(
                icon: const Icon(Icons.share, color: AppColors.accent, size: 30),
                onPressed: _shareInviteLink,
              ),
            ],
          ),

          const SizedBox(height: 30),
          Expanded(
            child: StreamBuilder(
              stream: _roomRef.child('players').onValue,
              builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
                if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
                  return const Center(child: CircularProgressIndicator());
                }

                Map<dynamic, dynamic> playersMap = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
                List<dynamic> playerList = playersMap.values.toList();
                _currentPlayers = playerList.map((p) => p['name'].toString()).toList();

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  itemCount: playerList.length,
                  itemBuilder: (context, index) {
                    final p = playerList[index];
                    final bool isMe = p['name'] == widget.playerName;
                    final bool isPlayerHost = p['isHost'] == true;

                    return Card(
                      color: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: isMe ? AppColors.accent : AppColors.primary),
                      ),
                      child: ListTile(
                        leading: Icon(Icons.person, color: isPlayerHost ? AppColors.secondary : Colors.grey),
                        title: Text(
                          p['name'],
                          style: TextStyle(color: Colors.white, fontWeight: isMe ? FontWeight.bold : FontWeight.normal),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isPlayerHost)
                              const Text('HOST', style: TextStyle(color: AppColors.secondary, fontWeight: FontWeight.bold)),

                            // KICK BUTTON (Only visible to the Host, and Host cannot kick themselves)
                            if (widget.isHost && !isPlayerHost)
                              IconButton(
                                icon: const Icon(Icons.person_remove, color: Colors.redAccent),
                                onPressed: () {
                                  NetworkManager.kickPlayer(widget.roomCode, p['name']);
                                },
                              ),
                          ],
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
                text: 'INITIALIZE GAME',
                icon: Icons.rocket_launch,
                color: AppColors.secondary,
                onPressed: _hostStartGame,
              ),
            )
          else
            const Padding(
              padding: EdgeInsets.all(32.0),
              child: Text('WAITING FOR HOST TO START...', style: TextStyle(color: AppColors.textSecondary, letterSpacing: 2)),
            )
        ],
      ),
    );
  }
}