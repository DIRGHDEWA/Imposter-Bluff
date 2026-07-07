class Player {
  final String id;
  String name;
  bool isImpostor;
  bool isEliminated;
  bool hasSeenRole;
  int score; // NEW: Point system

  Player({
    required this.id,
    required this.name,
    this.isImpostor = false,
    this.isEliminated = false,
    this.hasSeenRole = false,
    this.score = 0,
  });
}