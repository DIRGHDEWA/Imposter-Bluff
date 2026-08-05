import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/network_manager.dart';
import '../../widgets/neon_button.dart';
import 'online_discussion_screen.dart';
import 'widgets/voice_controls_bar.dart'; // NEW
import 'widgets/global_chat_sheet.dart';

class OnlineRoleScreen extends StatefulWidget {
  final String roomCode;
  final String playerName;
  final bool isHost;

  const OnlineRoleScreen({
    super.key,
    required this.roomCode,
    required this.playerName,
    required this.isHost,
  });

  @override
  State<OnlineRoleScreen> createState() => _OnlineRoleScreenState();
}

class _OnlineRoleScreenState extends State<OnlineRoleScreen> {
  late DatabaseReference _roomRef;
  StreamSubscription? _roomSubscription;

  bool _isLoading = true;
  bool _isImpostor = false;

  String _category = '';
  String _secretWord = '';
  String _hint = '';
  String _impostorHint = '';

  @override
  void initState() {
    super.initState();
    _roomRef = FirebaseDatabase.instance.ref('rooms/${widget.roomCode}');

    _fetchRoleData();
    _listenForDiscussionPhase();
  }

  Future<void> _fetchRoleData() async {
    final snapshot = await _roomRef.get();
    if (snapshot.exists) {
      Map<dynamic, dynamic> roomData = snapshot.value as Map<dynamic, dynamic>;

      setState(() {
        _category = roomData['category'] ?? 'UNKNOWN DATABASE';
        _secretWord = roomData['secretWord'] ?? 'ERROR';
        _hint = roomData['hint'] ?? '';
        _impostorHint = roomData['impostorHint'] ?? '';

        List<dynamic> impostorList = roomData['impostors'] ?? [];
        _isImpostor = impostorList.contains(widget.playerName);

        _isLoading = false;
      });
    }
  }

  void _listenForDiscussionPhase() {
    _roomSubscription = _roomRef.child('status').onValue.listen((event) {
      if (event.snapshot.value == 'discussion') {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => OnlineDiscussionScreen(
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.accent)),
      );
    }

    final roleColor = _isImpostor ? Colors.redAccent : AppColors.accent;
    final roleText = _isImpostor ? 'IMPOSTOR' : 'CREWMATE';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('CLASSIFIED ROLE'),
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
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'YOU ARE ASSIGNED AS:',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                roleText,
                style: TextStyle(
                  color: roleColor,
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 5,
                  shadows: [
                    Shadow(
                      color: roleColor.withValues(alpha: 0.5),
                      blurRadius: 20,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: roleColor),
                ),
                child: Column(
                  children: [
                    const Text(
                      'DATABASE CATEGORY',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _category,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Divider(color: Colors.grey, height: 30),
                    if (!_isImpostor) ...[
                      const Text(
                        'TARGET WORD',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _secretWord,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'YOUR HINT',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _hint,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ] else ...[
                      const Text(
                        'TARGET WORD',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'CLASSIFIED',
                        style: TextStyle(
                          color: Colors.redAccent,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'SURVIVAL HINT',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _impostorHint,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 60),
              if (widget.isHost)
                NeonButton(
                  text: 'BEGIN INTERROGATION',
                  icon: Icons.timer,
                  color: AppColors.accent,
                  onPressed: () {
                    NetworkManager.startDiscussion(widget.roomCode);
                  },
                )
              else
                const Text(
                  'AWAITING HOST TO\nINITIATE INTERROGATION...',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    letterSpacing: 1.5,
                    height: 1.5,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
