import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/engine/game_engine.dart';
import '../../core/models/player.dart';
import '../../core/models/category.dart';
import '../../widgets/neon_button.dart';
import 'discussion_screen.dart';
import '../../core/services/settings_manager.dart';
import '../../core/services/sound_service.dart';

class PassAndPlayScreen extends StatefulWidget {
  final List<Player> players;
  final List<GameCategory> categories;
  final int impostorCount;
  final int discussionTime;
  final bool impostorsKnowEachOther;

  const PassAndPlayScreen({
    super.key,
    required this.players,
    required this.categories,
    required this.impostorCount,
    required this.discussionTime,
    required this.impostorsKnowEachOther,
  });

  @override
  State<PassAndPlayScreen> createState() => _PassAndPlayScreenState();
}

class _PassAndPlayScreenState extends State<PassAndPlayScreen> {
  late GameEngine _engine;
  Player? _activePlayer;
  bool _isCardRevealed = false;

  @override
  void initState() {
    super.initState();
    _engine = GameEngine(
      players: widget.players,
      categories: widget.categories,
      impostorCount: widget.impostorCount,
    );
  }

  void _selectPlayer(Player player) {
    if (!player.hasSeenRole) {
      HapticFeedback.mediumImpact();
      SoundService.playSfx('flip.mp3');
      setState(() {
        _activePlayer = player;
        _isCardRevealed = false;
      });
    }
  }

  void _revealRole() {
    HapticFeedback.heavyImpact();
    SoundService.playSfx('reveal.mp3');
    setState(() {
      _isCardRevealed = true;
      _activePlayer!.hasSeenRole = true;
    });
  }

  void _closeRole() {
    HapticFeedback.lightImpact();
    setState(() {
      _activePlayer = null;
    });
  }

  Widget _buildPlayerList() {
    return Column(
      children: [
        const SizedBox(height: 20),
        const Text('TAP YOUR NAME TO REVEAL ROLE', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
        const SizedBox(height: 20),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: _engine.players.length,
            itemBuilder: (context, index) {
              final p = _engine.players[index];
              return Card(
                color: p.hasSeenRole ? AppColors.surface.withOpacity(0.5) : AppColors.surface,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: p.hasSeenRole ? Colors.grey : AppColors.primary)),
                child: ListTile(
                  title: Text(p.name, style: TextStyle(color: p.hasSeenRole ? Colors.grey : Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  trailing: p.hasSeenRole ? const Icon(Icons.check_circle, color: Colors.green) : const Icon(Icons.touch_app, color: AppColors.primary),
                  onTap: () => _selectPlayer(p),
                ),
              );
            },
          ),
        ),
        if (_engine.allRolesRevealed)
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: NeonButton(
              text: 'START DISCUSSION',
              icon: Icons.timer,
              color: AppColors.secondary,
              onPressed: () {
                HapticFeedback.heavyImpact();
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (_) => DiscussionScreen(
                      players: _engine.players,
                      secretWord: _engine.secretWord.text,
                      categories: widget.categories,
                      impostorCount: widget.impostorCount,
                      discussionTime: widget.discussionTime,
                      impostorsKnowEachOther: widget.impostorsKnowEachOther,
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildHiddenCard() {
    return Center(
      key: const ValueKey('hidden'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.screen_lock_portrait, size: 80, color: AppColors.secondary),
          const SizedBox(height: 30),
          const Text('HAND PHONE TO', style: TextStyle(color: AppColors.textSecondary, letterSpacing: 2)),
          const SizedBox(height: 10),
          Text(_activePlayer!.name.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.bold)),
          const SizedBox(height: 60),
          NeonButton(text: 'TAP TO REVEAL ROLE', icon: Icons.visibility, color: AppColors.primary, onPressed: _revealRole),
        ],
      ),
    );
  }

  Widget _buildRevealedCard() {
    final isImpostor = _activePlayer!.isImpostor;

    List<String> allies = [];
    if (isImpostor && widget.impostorsKnowEachOther && widget.impostorCount > 1) {
      allies = _engine.players
          .where((p) => p.isImpostor && p.id != _activePlayer!.id)
          .map((p) => p.name)
          .toList();
    }

    return Center(
      key: const ValueKey('revealed'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
              isImpostor ? 'YOU ARE THE IMPOSTOR' : 'YOU ARE A CREWMATE',
              style: TextStyle(
                  color: isImpostor ? Colors.redAccent : Colors.blueAccent, // Changed colors here!
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5
              )
          ),
          const SizedBox(height: 40),
          Container(
            padding: const EdgeInsets.all(24),
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isImpostor ? AppColors.accent : AppColors.secondary, width: 2),
              boxShadow: [BoxShadow(color: (isImpostor ? AppColors.accent : AppColors.secondary).withOpacity(0.5), blurRadius: 30, spreadRadius: 5)],
            ),
            child: Column(
              children: [
                Text('CATEGORY: ${_engine.activeCategoryName.toUpperCase()}', style: TextStyle(color: isImpostor ? AppColors.accent : AppColors.primary, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                const SizedBox(height: 20),
                const Text('SECRET WORD', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                const SizedBox(height: 4),
                Text(isImpostor ? '???' : _engine.secretWord.text, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                const Padding(padding: EdgeInsets.symmetric(vertical: 20), child: Divider(color: AppColors.textSecondary)),

                const Text('HINT', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                const SizedBox(height: 4),
                Text(isImpostor ? _engine.secretWord.impostorHint : _engine.secretWord.hint, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 16, fontStyle: FontStyle.italic)),

                if (allies.isNotEmpty) ...[
                  const Padding(padding: EdgeInsets.symmetric(vertical: 20), child: Divider(color: AppColors.textSecondary)),
                  const Text('YOUR ALLIES (OTHER IMPOSTORS)', style: TextStyle(color: AppColors.accent, fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Text(allies.join(', '), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                ]
              ],
            ),
          ),
          const SizedBox(height: 60),
          NeonButton(text: 'HIDE & RETURN TO LIST', icon: Icons.list, color: AppColors.primary, onPressed: _closeRole),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // FIXED: Now we only build the card UI if a player is ACTUALLY selected!
    Widget mainContent;

    if (_activePlayer == null) {
      mainContent = _buildPlayerList();
    } else {
      Widget cardContent = _isCardRevealed ? _buildRevealedCard() : _buildHiddenCard();
      mainContent = SettingsManager.animationsEnabled
          ? AnimatedSwitcher(
        duration: const Duration(milliseconds: 600),
        transitionBuilder: (Widget child, Animation<double> animation) {
          final rotateAnim = Tween(begin: pi, end: 0.0).animate(animation);
          return AnimatedBuilder(
            animation: rotateAnim,
            child: child,
            builder: (context, widget) {
              final isUnder = (ValueKey(_isCardRevealed ? 'revealed' : 'hidden') != widget!.key);
              final value = isUnder ? min(rotateAnim.value, pi / 2) : rotateAnim.value;
              return Transform(transform: Matrix4.rotationY(value), alignment: Alignment.center, child: widget);
            },
          );
        },
        child: cardContent,
      )
          : cardContent;
    }

    return Scaffold(
      appBar: _activePlayer == null ? AppBar(title: const Text('ROLE REVEAL')) : null,
      body: SafeArea(
        child: mainContent,
      ),
    );
  }
}