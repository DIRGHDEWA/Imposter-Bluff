import 'package:firebase_database/firebase_database.dart';
import 'dart:math';

class NetworkManager {
  // This creates the main connection pipeline to your Firebase Realtime Database
  static final DatabaseReference _db = FirebaseDatabase.instance.ref();

  /// 1. Generates a random 6-character alphanumeric room code
  static String generateRoomCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    Random rnd = Random();
    return String.fromCharCodes(Iterable.generate(
        6, (_) => chars.codeUnitAt(rnd.nextInt(chars.length))));
  }

  /// 2. Host a new room: Creates the room in Firebase and adds the host
  static Future<String> createRoom(String hostName) async {
    String roomCode = generateRoomCode();

    await _db.child('rooms').child(roomCode).set({
      'status': 'waiting', // The game states will be: waiting, playing, voting
      'host': hostName,
      'players': {
        hostName: {
          'name': hostName,
          'isHost': true,
          'isReady': false,
        }
      }
    });

    return roomCode;
  }

  /// 3. Join an existing room: Checks if the code exists, then adds the player
  static Future<bool> joinRoom(String roomCode, String playerName) async {
    // Look up the room code in the database
    final snapshot = await _db.child('rooms').child(roomCode).get();

    if (snapshot.exists) {
      // 1. Create a specific reference for this exact player
      DatabaseReference playerRef = _db.child('rooms').child(roomCode).child('players').child(playerName);

      // 2. Inject the new player into the 'players' list
      await playerRef.set({
        'name': playerName,
        'isHost': false,
        'isReady': false,
      });

      // 3. THE GHOST PLAYER FIX
      // Tells Firebase: "If this phone loses internet or closes the app, delete this node."
      playerRef.onDisconnect().remove();

      return true; // Successfully joined
    }

    return false; // Room code was invalid or expired
  }

  /// 4. Leave a room: Removes the player from the database when they exit the lobby
  static Future<void> leaveRoom(String roomCode, String playerName) async {
    await _db.child('rooms').child(roomCode).child('players').child(playerName).remove();
  }

  /// 5. Start the game (Host Only)
  static Future<void> startGame({
    required String roomCode,
    required List<String> playerNames,
    required String secretWord,
    required String categoryName, // NEW
    required String hint,         // NEW
    required String impostorHint, // NEW
    required List<String> impostorNames,
  }) async {
    await _db.child('rooms').child(roomCode).update({
      'status': 'playing',
      'secretWord': secretWord,
      'category': categoryName,   // NEW
      'hint': hint,               // NEW
      'impostorHint': impostorHint, // NEW
      'impostors': impostorNames,
    });

    // 2. Assign roles to every player in Firebase
    for (String name in playerNames) {
      bool isImpostor = impostorNames.contains(name);
      await _db.child('rooms').child(roomCode).child('players').child(name).update({
        'isImpostor': isImpostor,
      });
    }
  }
  /// 6. Move the game to the Discussion phase (Host Only)
  static Future<void> startDiscussion(String roomCode) async {
    await _db.child('rooms').child(roomCode).update({
      'status': 'discussion',
    });
  }

  /// 7. Move the game to the Voting phase (Host Only)
  static Future<void> startVoting(String roomCode) async {
    await _db.child('rooms').child(roomCode).update({
      'status': 'voting',
    });
  }

  /// 8. Submit a vote to Firebase
  static Future<void> submitVote(String roomCode, String voterName, String votedForName) async {
    await _db.child('rooms').child(roomCode).child('votes').child(voterName).set(votedForName);
  }

  /// 9. Tally the votes and move to the Results phase (Host Only)
  static Future<void> tallyVotes(String roomCode, List<String> impostorNames) async {
    final snapshot = await _db.child('rooms').child(roomCode).child('votes').get();

    String eliminatedPlayer = '';
    bool impostorsWon = true; // Assume impostors win unless they get voted out

    if (snapshot.exists) {
      Map<dynamic, dynamic> votes = snapshot.value as Map<dynamic, dynamic>;
      Map<String, int> voteCounts = {};

      // Count the votes
      for (var votedFor in votes.values) {
        String name = votedFor.toString();
        voteCounts[name] = (voteCounts[name] ?? 0) + 1;
      }

      // Find the player with the most votes
      int maxVotes = 0;
      bool isTie = false;

      voteCounts.forEach((player, count) {
        if (count > maxVotes) {
          maxVotes = count;
          eliminatedPlayer = player;
          isTie = false;
        } else if (count == maxVotes) {
          isTie = true; // We have a tie!
        }
      });

      // If it's a tie, no one gets eliminated. Impostors survive and win.
      if (isTie) {
        eliminatedPlayer = 'NO ONE (TIE)';
      } else {
        // Did they vote out the impostor?
        if (impostorNames.contains(eliminatedPlayer)) {
          impostorsWon = false;
        }
      }
    } else {
      // No one voted at all
      eliminatedPlayer = 'NO ONE (SKIPPED)';
    }

    // Publish the final results to Firebase!
    await _db.child('rooms').child(roomCode).update({
      'status': 'results',
      'eliminatedPlayer': eliminatedPlayer,
      'impostorsWon': impostorsWon,
    });
  }

  /// 10. Send a secure text transmission to the room
  static Future<void> sendMessage(String roomCode, String playerName, String message) async {
    if (message.trim().isEmpty) return;

    // .push() creates a unique ID for every single message
    final chatRef = _db.child('rooms').child(roomCode).child('messages').push();

    await chatRef.set({
      'sender': playerName,
      'text': message.trim(),
      'timestamp': ServerValue.timestamp, // Uses Firebase's internal clock
    });
  }

  /// 11. KICK PROTOCOL: Host removes a player
  static Future<void> kickPlayer(String roomCode, String playerName) async {
    await _db.child('rooms').child(roomCode).child('players').child(playerName).remove();
  }

  /// 12. REPLAY PROTOCOL: Reset the room for another round
  static Future<void> resetRoomToLobby(String roomCode) async {
    // 1. Reset room status back to waiting
    await _db.child('rooms').child(roomCode).update({
      'status': 'waiting', // This will pull everyone back to the Lobby screen!
      'category': null,
      'secretWord': null,
      'hint': null,
      'impostorHint': null,
      'impostors': null,
      'eliminatedPlayer': null,
      'impostorsWon': null,
    });

    // 2. Wipe the old votes and chat history
    await _db.child('rooms').child(roomCode).child('votes').remove();
    await _db.child('rooms').child(roomCode).child('messages').remove();
  }





}