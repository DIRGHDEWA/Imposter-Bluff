import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../../../core/constants/app_colors.dart';

class GlobalChatSheet extends StatefulWidget {
  final String roomCode;
  final String playerName;

  const GlobalChatSheet({
    super.key,
    required this.roomCode,
    required this.playerName,
  });

  static void show(BuildContext context, String roomCode, String playerName) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: GlobalChatSheet(roomCode: roomCode, playerName: playerName),
      ),
    );
  }

  @override
  State<GlobalChatSheet> createState() => _GlobalChatSheetState();
}

class _GlobalChatSheetState extends State<GlobalChatSheet> {
  final TextEditingController _messageController = TextEditingController();
  late DatabaseReference _chatRef;
  late DatabaseReference _typingRef;
  Timer? _typingTimer;

  @override
  void initState() {
    super.initState();
    _chatRef = FirebaseDatabase.instance.ref('rooms/${widget.roomCode}/chat');
    // NEW: Reference to track who is currently typing
    _typingRef = FirebaseDatabase.instance.ref('rooms/${widget.roomCode}/typing');
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    // NEW: Instantly wipe this player's typing status if they close the chat window
    _typingRef.child(widget.playerName).remove();
    _messageController.dispose();
    super.dispose();
  }

  // NEW: Triggers every time a letter is typed
  void _onTextChanged(String text) {
    if (_typingTimer?.isActive ?? false) _typingTimer?.cancel();

    if (text.trim().isNotEmpty) {
      _typingRef.child(widget.playerName).set(true);

      // Auto-clear their typing status if they stop typing for 2.5 seconds
      _typingTimer = Timer(const Duration(milliseconds: 2500), () {
        _typingRef.child(widget.playerName).remove();
      });
    } else {
      _typingRef.child(widget.playerName).remove();
    }
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    _chatRef.push().set({
      'sender': widget.playerName,
      'text': text,
      'timestamp': ServerValue.timestamp,
    });

    _messageController.clear();

    // NEW: Wipe typing status immediately upon sending the message
    _typingRef.child(widget.playerName).remove();
    if (_typingTimer?.isActive ?? false) _typingTimer?.cancel();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.65,
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(top: BorderSide(color: AppColors.primary, width: 2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                'SECURE COMMS',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 2),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder(
              stream: _chatRef.orderByChild('timestamp').onValue,
              builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
                if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
                  return const Center(child: Text('NO MESSAGES YET', style: TextStyle(color: AppColors.textSecondary)));
                }

                Map<dynamic, dynamic> chatMap = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
                List<dynamic> messages = chatMap.values.toList();
                messages.sort((a, b) => (a['timestamp'] ?? 0).compareTo(b['timestamp'] ?? 0));

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final bool isMe = msg['sender'] == widget.playerName;

                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: isMe ? AppColors.accent.withValues(alpha: 0.2) : AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isMe ? AppColors.accent : Colors.white24),
                        ),
                        child: Column(
                          crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                          children: [
                            Text(
                              msg['sender'],
                              style: TextStyle(color: isMe ? AppColors.accent : AppColors.secondary, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              msg['text'],
                              style: const TextStyle(color: Colors.white, fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // --- NEW: THE LIVE TYPING INDICATOR UI ---
          StreamBuilder(
            stream: _typingRef.onValue,
            builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
              if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
                return const SizedBox(height: 20); // Keep layout from jumping
              }

              Map<dynamic, dynamic> typingMap = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
              List<String> typingPlayers = [];

              // Find out who is typing, excluding ourselves
              typingMap.forEach((key, value) {
                if (key != widget.playerName && value == true) {
                  typingPlayers.add(key.toString());
                }
              });

              if (typingPlayers.isEmpty) return const SizedBox(height: 20);

              // Dynamic text based on how many people are typing
              String typingText = typingPlayers.length == 1
                  ? '[ OPERATIVE ${typingPlayers.first} IS TRANSMITTING... ]'
                  : '[ MULTIPLE OPERATIVES ARE TRANSMITTING... ]';

              return Padding(
                padding: const EdgeInsets.only(left: 20, bottom: 4),
                child: Text(
                  typingText,
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              );
            },
          ),

          // --- TEXT INPUT BAR ---
          Padding(
            padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    onChanged: _onTextChanged, // Connects the typing logic
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Type a message...',
                      hintStyle: const TextStyle(color: AppColors.textSecondary),
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: AppColors.accent,
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.black),
                    onPressed: _sendMessage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}