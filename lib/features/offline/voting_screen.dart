import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/player.dart';
import '../../core/models/category.dart';
import '../../widgets/neon_button.dart';
import 'results_screen.dart';

class VotingScreen extends StatefulWidget {
  final List<Player> players;
  final String secretWord;
  final List<GameCategory> categories;
  final int impostorCount;
  final int discussionTime;
  final bool impostorsKnowEachOther;
  final List<String>? tiedPlayerIds;

  const VotingScreen({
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
  State<VotingScreen> createState() => _VotingScreenState();
}

class _VotingScreenState extends State<VotingScreen> {
  int _currentPlayerIndex = 0;
  bool _isVotingPhase = false;

  final Map<String, List<String>> _votes = {};
  final Set<String> _currentSelections = {};

  void _togglePhase() {
    HapticFeedback.lightImpact();
    setState(() => _isVotingPhase = !_isVotingPhase);
  }

  void _toggleSelection(String targetId, int maxVotesAllowed) {
    HapticFeedback.lightImpact();
    setState(() {
      if (targetId == 'SKIP') {
        if (_currentSelections.contains('SKIP')) {
          _currentSelections.remove('SKIP');
        } else {
          _currentSelections.clear();
          _currentSelections.add('SKIP');
        }
      } else {
        _currentSelections.remove('SKIP');
        if (_currentSelections.contains(targetId)) {
          _currentSelections.remove(targetId);
        } else if (_currentSelections.length < maxVotesAllowed) {
          _currentSelections.add(targetId);
        }
      }
    });
  }

  void _confirmVote() {
    HapticFeedback.mediumImpact();
    _votes[widget.players[_currentPlayerIndex].id] = _currentSelections.toList();

    if (_currentPlayerIndex < widget.players.length - 1) {
      setState(() {
        _currentPlayerIndex++;
        _isVotingPhase = false;
        _currentSelections.clear();
      });
    } else {
      HapticFeedback.heavyImpact();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ResultsScreen(
            players: widget.players,
            votes: _votes,
            secretWord: widget.secretWord,
            categories: widget.categories,
            impostorCount: widget.impostorCount,
            discussionTime: widget.discussionTime,
            impostorsKnowEachOther: widget.impostorsKnowEachOther,
          ),
        ),
      );
    }
  }

  Widget _buildHiddenState() {
    final currentPlayer = widget.players[_currentPlayerIndex];
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.how_to_vote, size: 80, color: AppColors.secondary),
        const SizedBox(height: 30),
        const Text('PASS TO VOTE', style: TextStyle(color: AppColors.textSecondary, letterSpacing: 2)),
        const SizedBox(height: 10),
        Text(currentPlayer.name.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.bold, shadows: [Shadow(color: AppColors.primary, blurRadius: 15)])),
        const SizedBox(height: 60),
        NeonButton(text: 'TAP TO VOTE', icon: Icons.touch_app, color: AppColors.primary, onPressed: _togglePhase),
      ],
    );
  }

  Widget _buildVotingState() {
    final currentPlayer = widget.players[_currentPlayerIndex];

    List<Player> voteablePlayers = widget.players.where((p) => p.id != currentPlayer.id).toList();
    if (widget.tiedPlayerIds != null) {
      voteablePlayers = voteablePlayers.where((p) => widget.tiedPlayerIds!.contains(p.id)).toList();
    }

    int maxVotesAllowed = widget.impostorCount;
    if (voteablePlayers.length < maxVotesAllowed) maxVotesAllowed = voteablePlayers.length;

    // FIXED: The player can confirm as long as they have selected at least 1 person or 'SKIP'.
    bool canConfirm = _currentSelections.isNotEmpty;

    return Column(
      children: [
        const SizedBox(height: 20),
        Text(widget.tiedPlayerIds == null ? 'WHO ARE THE IMPOSTORS?' : 'SUDDEN DEATH RE-VOTE', style: const TextStyle(color: AppColors.accent, fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
        const SizedBox(height: 10),
        Text('Voting as: ${currentPlayer.name}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 16)),
        const SizedBox(height: 16),

        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              ...voteablePlayers.map((target) {
                bool isSelected = _currentSelections.contains(target.id);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: InkWell(
                    onTap: () => _toggleSelection(target.id, maxVotesAllowed),
                    borderRadius: BorderRadius.circular(12),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                          color: isSelected ? AppColors.primary.withOpacity(0.2) : AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isSelected ? AppColors.primary : AppColors.secondary.withOpacity(0.3), width: isSelected ? 2 : 1)
                      ),
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(target.name, style: const TextStyle(color: Colors.white, fontSize: 18)),
                            Icon(
                                isSelected ? Icons.check_circle : Icons.circle_outlined,
                                color: isSelected ? AppColors.primary : Colors.grey
                            ),
                          ]
                      ),
                    ),
                  ),
                );
              }).toList(),

              if (widget.tiedPlayerIds == null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: InkWell(
                    onTap: () => _toggleSelection('SKIP', maxVotesAllowed),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                          color: _currentSelections.contains('SKIP') ? Colors.grey.withOpacity(0.2) : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey, style: BorderStyle.solid)
                      ),
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Skip Vote', style: TextStyle(color: Colors.grey, fontSize: 18)),
                            Icon(_currentSelections.contains('SKIP') ? Icons.check_circle : Icons.fast_forward, color: Colors.grey),
                          ]
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),

        Padding(
          padding: const EdgeInsets.all(24.0),
          child: NeonButton(
            text: _currentSelections.contains('SKIP')
                ? 'CONFIRM SKIP'
                : 'CONFIRM VOTE (${_currentSelections.length}/$maxVotesAllowed)',
            icon: Icons.how_to_vote,
            color: canConfirm ? AppColors.primary : Colors.grey,
            onPressed: () {
              if (canConfirm) _confirmVote();
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: AnimatedSwitcher(duration: const Duration(milliseconds: 300), child: _isVotingPhase ? _buildVotingState() : _buildHiddenState())),
    );
  }
}