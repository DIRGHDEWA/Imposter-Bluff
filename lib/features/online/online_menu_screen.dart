import 'dart:async';
import 'package:flutter/material.dart';
import 'package:app_links/app_links.dart'; // NEW: For catching invite links

import '../../core/constants/app_colors.dart';
import '../../core/services/network_manager.dart';
import '../../widgets/neon_button.dart';
import 'online_lobby_screen.dart';

class OnlineMenuScreen extends StatefulWidget {
  const OnlineMenuScreen({super.key});

  @override
  State<OnlineMenuScreen> createState() => _OnlineMenuScreenState();
}

class _OnlineMenuScreenState extends State<OnlineMenuScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  bool _isLoading = false;

  // --- NEW: DEEP LINK VARIABLES ---
  late AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSubscription;

  @override
  void initState() {
    super.initState();
    _initDeepLinks(); // Start listening for links as soon as the screen loads
  }

  // --- UPDATED: THE DEEP LINK CATCHER ---
  void _initDeepLinks() {
    _appLinks = AppLinks();

    _linkSubscription = _appLinks.uriLinkStream.listen((uri) {
      // NEW: Checks if the link has a 'code' parameter, regardless of http or custom scheme
      if (uri.queryParameters.containsKey('code')) {
        String? roomCode = uri.queryParameters['code'];

        if (roomCode != null && roomCode.isNotEmpty) {
          // 1. Auto-fill the text box
          setState(() {
            _codeController.text = roomCode;
          });

          // 2. Gatekeeper Check: Ensure they entered a name
          if (_nameController.text.trim().isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('ENTER YOUR NAME TO JOIN THE INVITE.'),
                backgroundColor: Colors.redAccent,
              ),
            );
          } else {
            // If they have a name, join automatically!
            _joinGame();
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _linkSubscription?.cancel(); // Prevent memory leaks
    _nameController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _hostGame() async {
    // --- UPDATED: GATEKEEPER CHECK ---
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ERROR: OPERATIVE DESIGNATION (NAME) REQUIRED.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      String playerName = _nameController.text.trim().toUpperCase();
      String roomCode = await NetworkManager.createRoom(playerName);

      if (mounted) {
        setState(() => _isLoading = false);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OnlineLobbyScreen(
              roomCode: roomCode,
              playerName: playerName,
              isHost: true,
            ),
          ),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('CONNECTION FAILED: $e')),
      );
    }
  }

  void _joinGame() async {
    // --- UPDATED: GATEKEEPER CHECKS ---
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ERROR: OPERATIVE DESIGNATION (NAME) REQUIRED.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    if (_codeController.text.trim().length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ERROR: 6-DIGIT ROOM CODE REQUIRED TO ESTABLISH UPLINK.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      String playerName = _nameController.text.trim().toUpperCase();
      String roomCode = _codeController.text.trim().toUpperCase();

      bool success = await NetworkManager.joinRoom(roomCode, playerName);

      if (mounted) {
        setState(() => _isLoading = false);
        if (success) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => OnlineLobbyScreen(
                roomCode: roomCode,
                playerName: playerName,
                isHost: false,
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Room not found! Check the code.')),
          );
        }
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('CONNECTION FAILED: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('NETWORK TERMINAL'), backgroundColor: Colors.transparent),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: _nameController,
              style: const TextStyle(color: Colors.white, fontSize: 20),
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'ENTER OPERATIVE NAME',
                labelStyle: TextStyle(color: AppColors.primary),
                enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppColors.accent)),
              ),
            ),
            const SizedBox(height: 40),
            NeonButton(text: 'HOST NEW SECURE ROOM', icon: Icons.cell_tower, color: AppColors.secondary, onPressed: _hostGame),
            const Padding(padding: EdgeInsets.symmetric(vertical: 30), child: Text('--- OR ---', style: TextStyle(color: AppColors.textSecondary))),
            TextField(
              controller: _codeController,
              style: const TextStyle(color: Colors.white, fontSize: 20, letterSpacing: 5),
              textCapitalization: TextCapitalization.characters,
              maxLength: 6,
              textAlign: TextAlign.center,
              decoration: const InputDecoration(
                labelText: 'ENTER 6-DIGIT ROOM CODE',
                labelStyle: TextStyle(color: AppColors.accent),
                enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: AppColors.accent)),
                focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppColors.accent)),
              ),
            ),
            const SizedBox(height: 20),
            NeonButton(text: 'INFILTRATE ROOM', icon: Icons.login, color: AppColors.accent, onPressed: _joinGame),
          ],
        ),
      ),
    );
  }
}