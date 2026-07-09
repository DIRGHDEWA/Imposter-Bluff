import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/player.dart';
import '../../core/models/category.dart';
import '../../widgets/neon_button.dart';
import '../home/home_screen.dart';
import 'category_selection_screen.dart';
import 'discussion_screen.dart';
import '../../core/services/stats_manager.dart';

class ResultsScreen extends StatefulWidget {
  final List<Player> players;
  final Map<String, List<String>> votes;
  final String secretWord;
  final List<GameCategory> categories;
  final int impostorCount;
  final int discussionTime;
  final bool impostorsKnowEachOther;

  const ResultsScreen({
    super.key,
    required this.players,
    required this.votes,
    required this.secretWord,
    required this.categories,
    required this.impostorCount,
    required this.discussionTime,
    required this.impostorsKnowEachOther,
  });

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  late List<Player> _allImpostors;
  List<Player> _eliminatedPlayers = [];
  bool _isTie = false;
  bool _impostorEliminated = false;
  List<String> _tiedPlayerIds = [];
  bool _showVotingLog = false;

  @override
  void initState() {
    super.initState();
    _calculateResults();
    _saveGameStats();
  }

  Future<void> _saveGameStats() async {
    // 1. Calculate who won using the variables already processed by _calculateResults()
    bool impostorsWon = !_impostorEliminated;

    List<String> winners = [];
    List<String> losers = [];

    if (impostorsWon) {
      winners = widget.players.where((p) => p.isImpostor).map((p) => p.name).toList();
      losers = widget.players.where((p) => !p.isImpostor).map((p) => p.name).toList();
    } else {
      winners = widget.players.where((p) => !p.isImpostor).map((p) => p.name).toList();
      losers = widget.players.where((p) => p.isImpostor).map((p) => p.name).toList();
    }

    // 2. Safely get the eliminated player's name from the local list
    String eliminatedName = _eliminatedPlayers.isNotEmpty
        ? _eliminatedPlayers.first.name
        : "";

    // 3. Save everything to the local database
    await StatsManager.recordGameResults(
      winners: winners,
      losers: losers,
      impostorsWon: impostorsWon,
      eliminatedPlayerName: eliminatedName,
    );
  }
  void _calculateResults() {
    _allImpostors = widget.players.where((p) => p.isImpostor).toList();
    Map<String, int> voteCounts = {};

    for (var votedIds in widget.votes.values) {
      for (var id in votedIds) {
        if (id != 'SKIP') {
          voteCounts[id] = (voteCounts[id] ?? 0) + 1;
        }
      }
    }

    var sortedVotes = voteCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    int elimCount = widget.impostorCount;
    if (sortedVotes.length < elimCount) {
      elimCount = sortedVotes.length;
    }

    if (sortedVotes.isEmpty) {
      _isTie = true;
      _tiedPlayerIds = [];
    } else if (sortedVotes.length > elimCount && sortedVotes[elimCount - 1].value == sortedVotes[elimCount].value) {
      _isTie = true;
      int tieVotes = sortedVotes[elimCount - 1].value;
      _tiedPlayerIds = sortedVotes.where((e) => e.value == tieVotes).map((e) => e.key).toList();
    } else {
      _isTie = false;
      _eliminatedPlayers = sortedVotes.take(elimCount).map((e) => widget.players.firstWhere((p) => p.id == e.key)).toList();
      _impostorEliminated = _eliminatedPlayers.length == widget.impostorCount && _eliminatedPlayers.every((p) => p.isImpostor);

      if (_impostorEliminated) {
        for (var p in widget.players) {
          if (!p.isImpostor) p.score += 10;
        }
      } else {
        for (var p in _allImpostors) {
          p.score += 30;
        }
      }
    }

    if (_isTie && _tiedPlayerIds.isEmpty) {
      _impostorEliminated = false;
      for (var p in _allImpostors) {
        p.score += 30;
      }
    }
  }

  void _startSuddenDeath() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => DiscussionScreen(
          players: widget.players,
          secretWord: widget.secretWord,
          categories: widget.categories,
          impostorCount: widget.impostorCount,
          discussionTime: widget.discussionTime,
          impostorsKnowEachOther: widget.impostorsKnowEachOther,
          tiedPlayerIds: _tiedPlayerIds,
        ),
      ),
    );
  }

  void _playNextRound() {
    for (var p in widget.players) {
      p.isImpostor = false;
      p.hasSeenRole = false;
      p.isEliminated = false;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => CategorySelectionScreen(
          players: widget.players,
          initialCategories: widget.categories,
          initialImpostorCount: widget.impostorCount,
          initialDiscussionTime: widget.discussionTime,
          initialImpostorsKnowEachOther: widget.impostorsKnowEachOther,
        ),
      ),
          (route) => false,
    );
  }

  Widget _buildVotingLog() {
    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      child: !_showVotingLog
          ? const SizedBox.shrink()
          : Container(
        margin: const EdgeInsets.only(top: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.secondary.withOpacity(0.3))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: widget.votes.entries.map((entry) {
            final voter = widget.players.firstWhere((p) => p.id == entry.key).name;
            final targetNames = entry.value.map((id) {
              if (id == 'SKIP') return 'Skipped Vote';
              return widget.players.firstWhere((p) => p.id == id).name;
            }).join(', ');

            return Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$voter ', style: const TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.bold, fontSize: 16)),
                  const Text('voted: ', style: TextStyle(color: Colors.grey, fontSize: 14)),
                  Expanded(
                      child: Text(targetNames, style: TextStyle(color: entry.value.contains('SKIP') ? Colors.grey : Colors.white, fontWeight: FontWeight.w600, fontSize: 16))
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              const SizedBox(height: 20),
              if (_isTie) ...[
                Text(
                    _tiedPlayerIds.isEmpty ? 'EVERYONE SKIPPED!\nIMPOSTORS SURVIVED' : 'TIE VOTE!\nNO ONE WAS ELIMINATED',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey, fontSize: 24, fontWeight: FontWeight.bold)
                ),
                const SizedBox(height: 20),
                if (_tiedPlayerIds.isNotEmpty)
                  FittedBox(fit: BoxFit.scaleDown, child: NeonButton(text: 'SUDDEN DEATH RE-VOTE', color: AppColors.accent, icon: Icons.warning, onPressed: _startSuddenDeath)),
              ] else ...[
                const Text('ELIMINATED PLAYERS:', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.bold, letterSpacing: 2)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12, runSpacing: 12, alignment: WrapAlignment.center,
                  children: _eliminatedPlayers.map((p) => Chip(
                    label: Text(p.name.toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    backgroundColor: p.isImpostor ? AppColors.secondary : AppColors.accent,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  )).toList(),
                ),
                const SizedBox(height: 20),
                Text(
                  _impostorEliminated ? (widget.impostorCount > 1 ? 'All Impostors were caught!' : 'They were the Impostor!') : (widget.impostorCount > 1 ? 'The Crew failed to catch all Impostors!' : 'They were a Crewmate.'),
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
              ],

              const SizedBox(height: 40),
              FittedBox(fit: BoxFit.scaleDown, child: Text(_impostorEliminated ? 'CREWMATES WIN!' : 'IMPOSTORS WIN!', style: TextStyle(color: _impostorEliminated ? AppColors.secondary : AppColors.accent, fontSize: 40, fontWeight: FontWeight.bold, shadows: [Shadow(color: _impostorEliminated ? AppColors.secondary : AppColors.accent, blurRadius: 20)]))),
              const SizedBox(height: 30),

              Container(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 32),
                decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.2), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.primary)),
                child: Column(
                  children: [
                    const Text('The secret word was:', style: TextStyle(color: AppColors.textSecondary)),
                    const SizedBox(height: 8),
                    Text(widget.secretWord, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              const Text('THE IMPOSTORS WERE:', style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, children: _allImpostors.map((imp) => Chip(label: Text(imp.name, style: const TextStyle(color: Colors.white)), backgroundColor: AppColors.accent.withOpacity(0.5), side: const BorderSide(color: AppColors.accent))).toList()),
              const SizedBox(height: 30),

              OutlinedButton.icon(
                icon: Icon(_showVotingLog ? Icons.visibility_off : Icons.visibility, color: AppColors.primary),
                label: Text(_showVotingLog ? 'HIDE VOTING LOG' : 'WHO VOTED WHOM?', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.primary), padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))),
                onPressed: () => setState(() => _showVotingLog = !_showVotingLog),
              ),

              _buildVotingLog(),

              const SizedBox(height: 40),
              const Text('SCOREBOARD', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.bold, letterSpacing: 2)),
              const SizedBox(height: 10),
              ...widget.players.map((p) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Text(p.name, style: const TextStyle(color: Colors.white, fontSize: 16), overflow: TextOverflow.ellipsis)),
                    const SizedBox(width: 16),
                    Text('${p.score} pts', style: const TextStyle(color: AppColors.secondary, fontSize: 16, fontWeight: FontWeight.bold)),
                  ],
                ),
              )).toList(),

              const SizedBox(height: 50),
              FittedBox(fit: BoxFit.scaleDown, child: NeonButton(text: 'PLAY NEXT ROUND', icon: Icons.replay, color: AppColors.secondary, onPressed: _playNextRound)),
              const SizedBox(height: 16),
              TextButton(onPressed: () => Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const HomeScreen()), (route) => false), child: const Text('Quit to Main Menu', style: TextStyle(color: Colors.grey, fontSize: 16))),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}