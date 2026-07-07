class GameWord {
  final String text;
  final String hint;         // Fixed hint for the normal players
  final String impostorHint; // Vague hint for the Impostor

  GameWord({
    required this.text,
    required this.hint,
    required this.impostorHint,
  });
}

class GameCategory {
  final String id;
  final String name;
  final String icon;
  final List<GameWord> words;
  final bool isPremium;

  GameCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.words,
    this.isPremium = false,
  });
}