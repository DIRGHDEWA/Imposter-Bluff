import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/player.dart';
import '../../core/models/category.dart';
import '../../widgets/neon_button.dart';
import 'voting_screen.dart';
// ADD THIS IMPORT AT THE TOP
import '../../core/services/sound_service.dart';

// ... (Keep existing imports)

class DiscussionScreen extends StatefulWidget {
  final List<Player> players;
  final String secretWord;
  final List<GameCategory> categories;
  final int impostorCount;
  final int discussionTime;
  final bool impostorsKnowEachOther;
  final List<String>? tiedPlayerIds;

  const DiscussionScreen({
    super.key,
    required this.players,
    required this.secretWord,
    required this.categories,
    required this.impostorCount,
    required this.discussionTime,
    required this.impostorsKnowEachOther,
    this.tiedPlayerIds,
  });

  @override
  State<DiscussionScreen> createState() => _DiscussionScreenState();
}

class _DiscussionScreenState extends State<DiscussionScreen> {
  late int _timeLeft;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timeLeft = widget.tiedPlayerIds != null ? 30 : widget.discussionTime;
    SoundService.playBgm('suspense.mp3'); // NEW: Start BGM
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeLeft > 0) {
        setState(() {
          _timeLeft--;
          if (_timeLeft <= 10 && _timeLeft > 0) {
            HapticFeedback.lightImpact();
            SoundService.playSfx('tick.mp3'); // NEW: Ticking clock sound
          }
        });
      } else {
        _timer?.cancel();
        _goToVoting();
      }
    });
  }

  void _goToVoting() {
    _timer?.cancel();
    SoundService.stopBgm();
    HapticFeedback.heavyImpact();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => VotingScreen(
          players: widget.players,
          secretWord: widget.secretWord,
          categories: widget.categories,
          impostorCount: widget.impostorCount,
          discussionTime: widget.discussionTime,
          impostorsKnowEachOther: widget.impostorsKnowEachOther,
          tiedPlayerIds: widget.tiedPlayerIds,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    SoundService.stopBgm(); // NEW: Stop BGM if back button is pressed
    super.dispose();
  }

  String get _formattedTime {
    int minutes = _timeLeft ~/ 60;
    int seconds = _timeLeft % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    bool isWarning = _timeLeft <= 30;
    bool isSuddenDeath = widget.tiedPlayerIds != null;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                isSuddenDeath ? 'SUDDEN DEATH TIE-BREAKER!' : 'FIND THE IMPOSTOR',
                style: TextStyle(color: isSuddenDeath ? AppColors.accent : AppColors.textSecondary, letterSpacing: 2, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 40),
              Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: isWarning ? AppColors.accent : AppColors.secondary, width: 4),
                  boxShadow: [BoxShadow(color: (isWarning ? AppColors.accent : AppColors.secondary).withOpacity(0.3), blurRadius: 30, spreadRadius: 5)],
                ),
                child: Center(
                  child: Text(_formattedTime, style: TextStyle(fontSize: 60, fontWeight: FontWeight.bold, color: isWarning ? AppColors.accent : Colors.white)),
                ),
              ),
              const SizedBox(height: 60),
              NeonButton(
                text: 'START VOTING NOW',
                icon: Icons.how_to_vote,
                color: isSuddenDeath ? AppColors.accent : AppColors.primary,
                onPressed: _goToVoting,
              ),
            ],
          ),
        ),
      ),
    );
  }
}