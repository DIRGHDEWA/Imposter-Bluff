import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/network_manager.dart';
import '../../core/models/category.dart';
import '../../core/data/mock_categories.dart';
import 'online_role_screen.dart';
import 'widgets/voice_controls_bar.dart';
import 'widgets/global_chat_sheet.dart';

class OnlineCategoryScreen extends StatefulWidget {
  final String roomCode;
  final List<String> playerNames;
  final String playerName;

  const OnlineCategoryScreen({
    super.key,
    required this.roomCode,
    required this.playerNames,
    required this.playerName,
  });

  @override
  State<OnlineCategoryScreen> createState() => _OnlineCategoryScreenState();
}

class _OnlineCategoryScreenState extends State<OnlineCategoryScreen> {
  bool _isRandomMode = false;
  int _fixedImpostorCount = 1;
  late int _maxImpostors;
  Map<int, double> _probabilities = {};

  final Set<GameCategory> _selectedCategories = {};

  // NEW: Host setting for discussion time
  int _discussionTime = 180;

  @override
  void initState() {
    super.initState();
    _maxImpostors = widget.playerNames.length - 1;
    if (_maxImpostors < 1) _maxImpostors = 1;

    for (int i = 1; i <= _maxImpostors; i++) {
      _probabilities[i] = 100.0;
    }
  }

  int _getWeightedRandomImpostorCount() {
    double totalWeight = 0;
    for (int i = 1; i <= _maxImpostors; i++) {
      totalWeight += _probabilities[i]!;
    }
    if (totalWeight <= 0) return 1;

    double randomVal = Random().nextDouble() * totalWeight;
    double cumulative = 0;

    for (int i = 1; i <= _maxImpostors; i++) {
      cumulative += _probabilities[i]!;
      if (randomVal <= cumulative) return i;
    }
    return 1;
  }

  void _launchMission(BuildContext context) async {
    if (_selectedCategories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('SELECT AT LEAST ONE DATABASE TO CONTINUE.')),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
    );

    int numImpostors = _isRandomMode ? _getWeightedRandomImpostorCount() : _fixedImpostorCount;
    List<String> shuffledPlayers = List.from(widget.playerNames)..shuffle();
    List<String> chosenImpostors = shuffledPlayers.take(numImpostors).toList();

    List<GameWord> allAvailableWords = [];
    for (var cat in _selectedCategories) {
      allAvailableWords.addAll(cat.words);
    }

    final random = Random();
    GameWord chosenWord = allAvailableWords[random.nextInt(allAvailableWords.length)];
    GameCategory chosenCategory = _selectedCategories.firstWhere((c) => c.words.contains(chosenWord));

    // Save custom time to database before starting
    await FirebaseDatabase.instance.ref('rooms/${widget.roomCode}').update({
      'discussionTime': _discussionTime
    });

    await NetworkManager.startGame(
      roomCode: widget.roomCode,
      playerNames: widget.playerNames,
      secretWord: chosenWord.text,
      categoryName: chosenCategory.name,
      hint: chosenWord.hint,
      impostorHint: chosenWord.impostorHint,
      impostorNames: chosenImpostors,
    );

    if (context.mounted) {
      Navigator.pop(context);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OnlineRoleScreen(
            roomCode: widget.roomCode,
            playerName: widget.playerName,
            isHost: true,
          ),
        ),
      );
    }
  }

  void _openProbabilityDialog() {
    showDialog(
        context: context,
        builder: (context) {
          return StatefulBuilder(
              builder: (context, setDialogState) {
                return AlertDialog(
                  backgroundColor: AppColors.surface,
                  title: const Text('PROBABILITY WEIGHTS', style: TextStyle(color: AppColors.accent)),
                  content: SizedBox(
                    width: double.maxFinite,
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _maxImpostors,
                      itemBuilder: (context, index) {
                        int count = index + 1;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('$count Impostor(s)', style: const TextStyle(color: Colors.white)),
                            Slider(
                              activeColor: AppColors.primary,
                              inactiveColor: Colors.grey.shade800,
                              value: _probabilities[count]!,
                              min: 0,
                              max: 100,
                              divisions: 10,
                              label: '${_probabilities[count]!.toInt()}% Weight',
                              onChanged: (val) {
                                setDialogState(() => _probabilities[count] = val);
                                setState(() => _probabilities[count] = val);
                              },
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('CONFIRM', style: TextStyle(color: AppColors.accent)),
                    )
                  ],
                );
              }
          );
        }
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('SELECT DATABASES'),
        backgroundColor: Colors.transparent,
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
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _selectedCategories.isEmpty ? Colors.grey : AppColors.accent,
        icon: const Icon(Icons.rocket_launch, color: Colors.black),
        label: const Text('LAUNCH MISSION', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        onPressed: () => _launchMission(context),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primary),
            ),
            child: Column(
              children: [
                const Text('IMPOSTOR PROTOCOL', style: TextStyle(color: AppColors.textSecondary, letterSpacing: 2)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ChoiceChip(
                      label: const Text('FIXED'),
                      selected: !_isRandomMode,
                      selectedColor: AppColors.primary,
                      onSelected: (val) => setState(() => _isRandomMode = false),
                    ),
                    const SizedBox(width: 16),
                    ChoiceChip(
                      label: const Text('RANDOM'),
                      selected: _isRandomMode,
                      selectedColor: AppColors.primary,
                      onSelected: (val) => setState(() => _isRandomMode = true),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (!_isRandomMode)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline, color: Colors.white),
                        onPressed: _fixedImpostorCount > 1 ? () => setState(() => _fixedImpostorCount--) : null,
                      ),
                      Text('$_fixedImpostorCount', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline, color: Colors.white),
                        onPressed: _fixedImpostorCount < _maxImpostors ? () => setState(() => _fixedImpostorCount++) : null,
                      ),
                    ],
                  )
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('1 to $_maxImpostors (Weighted)', style: const TextStyle(color: Colors.white, fontSize: 16)),
                      const SizedBox(width: 10),
                      IconButton(
                        icon: const Icon(Icons.more_vert, color: AppColors.accent),
                        onPressed: _openProbabilityDialog,
                      ),
                    ],
                  ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                  child: Divider(color: Colors.white24),
                ),

                // NEW: Timer slider UI
                const Text('DISCUSSION TIME', style: TextStyle(color: AppColors.textSecondary, letterSpacing: 2)),
                Slider(
                  activeColor: AppColors.primary,
                  inactiveColor: Colors.grey.shade800,
                  value: _discussionTime.toDouble(),
                  min: 60,
                  max: 300,
                  divisions: 8,
                  label: '$_discussionTime seconds',
                  onChanged: (val) => setState(() => _discussionTime = val.toInt()),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: GridView.builder(
                padding: const EdgeInsets.only(bottom: 80),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 0.8,
                ),
                itemCount: MockData.categories.length,
                itemBuilder: (context, index) {
                  final category = MockData.categories[index];
                  final isSelected = _selectedCategories.contains(category);

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (isSelected) {
                          _selectedCategories.remove(category);
                        } else {
                          _selectedCategories.add(category);
                        }
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primary.withValues(alpha: 0.2) : AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: isSelected ? AppColors.accent : AppColors.primary,
                            width: isSelected ? 3 : 2
                        ),
                        boxShadow: isSelected ? [
                          BoxShadow(color: AppColors.accent.withValues(alpha: 0.4), blurRadius: 15, spreadRadius: 2)
                        ] : [],
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(category.icon, style: const TextStyle(fontSize: 45)),
                              const SizedBox(height: 12),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                                child: Text(
                                  category.name,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: isSelected ? AppColors.accent : Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (isSelected)
                            const Positioned(
                              top: 8,
                              right: 8,
                              child: Icon(Icons.check_circle, color: AppColors.accent),
                            )
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}