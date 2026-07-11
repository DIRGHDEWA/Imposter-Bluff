import 'package:shared_preferences/shared_preferences.dart';
import '../models/player_profile.dart';

class StatsManager {
  static const String _storageKey = 'player_profiles';
  static Map<String, PlayerProfile> _profiles = {};
  static int totalGamesPlayed = 0;
  static int totalWins = 0;

  // 1. Load all profiles when the app starts
  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? savedData = prefs.getStringList(_storageKey);

    if (savedData != null) {
      for (String jsonStr in savedData) {
        final profile = PlayerProfile.fromJson(jsonStr);
        _profiles[profile.name.toLowerCase()] = profile; // Store by name for easy lookup
      }
    }
  }

  // 2. Get a profile by name (or create one if it doesn't exist)
  static PlayerProfile getOrCreateProfile(String playerName) {
    final key = playerName.toLowerCase();
    if (!_profiles.containsKey(key)) {
      _profiles[key] = PlayerProfile(
        id: DateTime.now().millisecondsSinceEpoch.toString() + key,
        name: playerName,
      );
      _saveAll(); // Save the new profile immediately
    }
    return _profiles[key]!;
  }

  // 3. Get all profiles for the leaderboard
  static List<PlayerProfile> getAllProfiles() {
    return _profiles.values.toList();
  }

  // 4. Update stats at the end of a game
  static Future<void> recordGameResults({
    required List<String> winners,
    required List<String> losers,
    required bool impostorsWon,
    required String eliminatedPlayerName,
  })
  async {
    // Update Winners
    for (String name in winners) {
      final profile = getOrCreateProfile(name);
      profile.gamesPlayed++;
      if (impostorsWon) {
        profile.impostorWins++;
      } else {
        profile.crewmateWins++;
      }
    }





    // Update Losers
    for (String name in losers) {
      final profile = getOrCreateProfile(name);
      profile.gamesPlayed++;
    }

    // Update Eliminated Player
    final eliminatedProfile = getOrCreateProfile(eliminatedPlayerName);
    eliminatedProfile.timesEliminated++;

    await _saveAll();
  }

  // 5. Save everything to local storage
  static Future<void> _saveAll() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> dataToSave = _profiles.values.map((p) => p.toJson()).toList();
    await prefs.setStringList(_storageKey, dataToSave);
  }

  // 6. Delete a specific profile
  static Future<void> deleteProfile(String playerName) async {
    final key = playerName.toLowerCase();
    if (_profiles.containsKey(key)) {
      _profiles.remove(key);
      await _saveAll(); // Save the updated list to local storage
    }
  }
}

