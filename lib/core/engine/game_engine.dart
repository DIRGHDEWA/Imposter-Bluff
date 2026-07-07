import 'dart:math';
import '../models/player.dart';
import '../models/category.dart';

class GameEngine {
  final List<Player> players;
  final List<GameCategory> categories;
  final int impostorCount;

  late final GameWord secretWord;
  late final String activeCategoryName;

  GameEngine({
    required this.players,
    required this.categories,
    required this.impostorCount,
  }) {
    _initializeRound();
  }

  void _initializeRound() {
    final random = Random();

    // Pick random category and word
    final chosenCategory = categories[random.nextInt(categories.length)];
    activeCategoryName = chosenCategory.name;
    secretWord = chosenCategory.words[random.nextInt(chosenCategory.words.length)];

    // Reset all players
    for (var player in players) {
      player.isImpostor = false;
      player.isEliminated = false;
      player.hasSeenRole = false;
    }

    // Assign multiple impostors safely
    int assigned = 0;
    while (assigned < impostorCount && assigned < players.length) {
      int index = random.nextInt(players.length);
      if (!players[index].isImpostor) {
        players[index].isImpostor = true;
        assigned++;
      }
    }
  }

  bool get allRolesRevealed => players.every((p) => p.hasSeenRole);
}