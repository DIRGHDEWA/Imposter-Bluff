import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/player.dart';
import '../../widgets/neon_button.dart';
import 'category_selection_screen.dart';

class PlayerSetupScreen extends StatefulWidget {
  const PlayerSetupScreen({super.key});

  @override
  State<PlayerSetupScreen> createState() => _PlayerSetupScreenState();
}

class _PlayerSetupScreenState extends State<PlayerSetupScreen> {
  final List<Player> _players = [];
  final TextEditingController _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Add default players to speed up testing
    _players.addAll([
      Player(id: '1', name: 'Player 1'),
      Player(id: '2', name: 'Player 2'),
      Player(id: '3', name: 'Player 3'),
    ]);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _addPlayer() {
    final name = _nameController.text.trim();
    if (name.isNotEmpty && _players.length < 20) {
      setState(() {
        _players.add(Player(id: DateTime.now().toString(), name: name));
        _nameController.clear();
      });
    }
  }

  void _removePlayer(int index) {
    if (_players.length > 3) {
      setState(() {
        _players.removeAt(index);
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You need at least 3 players to play.'),
          backgroundColor: AppColors.accent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SETUP LOBBY'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.secondary.withOpacity(0.5)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _nameController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        hintText: 'Enter new player name...',
                        hintStyle: TextStyle(color: AppColors.textSecondary),
                        border: InputBorder.none,
                      ),
                      onSubmitted: (_) => _addPlayer(),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle, color: AppColors.secondary),
                    onPressed: _addPlayer,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'PLAYERS (${_players.length}/20)',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.builder(
                itemCount: _players.length,
                itemBuilder: (context, index) {
                  return Card(
                    color: AppColors.surface,
                    margin: const EdgeInsets.only(bottom: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: AppColors.primary.withOpacity(0.3)),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.primary.withOpacity(0.2),
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(color: AppColors.primary),
                        ),
                      ),
                      title: TextFormField(
                        key: ValueKey(_players[index].id),
                        initialValue: _players[index].name,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 8),
                          hintText: 'Player Name',
                          hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                          // Moved the edit icon here to prevent overflow
                          suffixIcon: const Icon(Icons.edit, color: AppColors.textSecondary, size: 16),
                          suffixIconConstraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                        ),
                        onChanged: (newValue) {
                          _players[index].name = newValue.trim();
                        },
                      ),
                      // Simplified trailing widget
                      trailing: IconButton(
                        icon: const Icon(Icons.close, color: AppColors.accent),
                        onPressed: () => _removePlayer(index),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            NeonButton(
              text: 'NEXT: CHOOSE CATEGORY',
              color: AppColors.primary,
              icon: Icons.arrow_forward,
              onPressed: () {
                if (_players.length >= 3) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CategorySelectionScreen(players: _players),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('You need at least 3 players to play.'),
                      backgroundColor: AppColors.accent,
                    ),
                  );
                }
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}