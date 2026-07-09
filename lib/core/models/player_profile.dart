import 'dart:convert';

class PlayerProfile {
  final String id;
  final String name;
  int gamesPlayed;
  int impostorWins;
  int crewmateWins;
  int timesEliminated;

  PlayerProfile({
    required this.id,
    required this.name,
    this.gamesPlayed = 0,
    this.impostorWins = 0,
    this.crewmateWins = 0,
    this.timesEliminated = 0,
  });

  // Convert to JSON to save in local storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'gamesPlayed': gamesPlayed,
      'impostorWins': impostorWins,
      'crewmateWins': crewmateWins,
      'timesEliminated': timesEliminated,
    };
  }

  // Create from JSON when loading from local storage
  factory PlayerProfile.fromMap(Map<String, dynamic> map) {
    return PlayerProfile(
      id: map['id'],
      name: map['name'],
      gamesPlayed: map['gamesPlayed'] ?? 0,
      impostorWins: map['impostorWins'] ?? 0,
      crewmateWins: map['crewmateWins'] ?? 0,
      timesEliminated: map['timesEliminated'] ?? 0,
    );
  }

  String toJson() => json.encode(toMap());
  factory PlayerProfile.fromJson(String source) => PlayerProfile.fromMap(json.decode(source));
}