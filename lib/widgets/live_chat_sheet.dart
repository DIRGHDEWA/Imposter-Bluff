import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../core/constants/app_colors.dart';
import '../core/services/network_manager.dart';

class LiveChatSheet extends StatefulWidget {
  final String roomCode;
  final String playerName;

  const LiveChatSheet({
    super.key,
    required this.roomCode,
    required this.playerName,
  });

  @override
  State<LiveChatSheet> createState() => _LiveChatSheetState();
}

class _LiveChatSheetState extends State<LiveChatSheet> {
  final TextEditingController _msgController = TextEditingController();
  late DatabaseReference _chatRef;

  @override
  void initState() {
    super.initState();
    _chatRef = FirebaseDatabase.instance.ref('rooms/${widget.roomCode}/messages');
  }

  void _send() {
    if (_msgController.text.trim().isNotEmpty) {
      NetworkManager.sendMessage(widget.roomCode, widget.playerName, _msgController.text);
      _msgController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.95), // FIXED WARNING
        border: const Border(top: BorderSide(color: AppColors.accent, width: 2)),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text('SECURE COMMS CHANNEL', style: TextStyle(color: AppColors.accent, letterSpacing: 2, fontWeight: FontWeight.bold)),
          ),
          const Divider(color: AppColors.primary),

          Expanded(
            child: StreamBuilder(
              stream: _chatRef.orderByChild('timestamp').onValue,
              builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
                if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
                  return const Center(child: Text('NO TRANSMISSIONS YET.', style: TextStyle(color: AppColors.textSecondary)));
                }

                Map<dynamic, dynamic> messagesMap = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;

                List<dynamic> messages = messagesMap.values.toList();
                messages.sort((a, b) => (a['timestamp'] ?? 0).compareTo(b['timestamp'] ?? 0));

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final isMe = msg['sender'] == widget.playerName;

                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8), // FIXED TYPO
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: isMe ? AppColors.primary.withValues(alpha: 0.2) : AppColors.surface, // FIXED WARNING
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isMe ? AppColors.primary : Colors.grey.shade800),
                        ),
                        child: Column(
                          crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                          children: [
                            Text(
                              msg['sender'],
                              style: TextStyle(
                                color: isMe ? AppColors.primary : AppColors.secondary,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(msg['text'], style: const TextStyle(color: Colors.white)),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          Container(
            padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
                left: 16, right: 16, top: 16
            ),
            decoration: const BoxDecoration(color: AppColors.surface),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _msgController,
                    style: const TextStyle(color: Colors.white),
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: 'TYPE ACCUSATION...',
                      hintStyle: const TextStyle(color: AppColors.textSecondary),
                      filled: true,
                      fillColor: AppColors.background,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FloatingActionButton(
                  mini: true,
                  backgroundColor: AppColors.accent,
                  onPressed: _send,
                  child: const Icon(Icons.send, color: Colors.black),
                )
              ],
            ),
          ),
        ],
      ),
    );
  }
}