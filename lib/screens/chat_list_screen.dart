import 'package:flutter/material.dart';
import '../models/message.dart';

class ChatListScreen extends StatelessWidget {
  final List<Message> messages;
  final String userExtension;
  final void Function(String contactExtension) onSelectChat;

  const ChatListScreen({
    super.key,
    required this.messages,
    required this.userExtension,
    required this.onSelectChat,
  });

  Map<String, Message> _lastMessagesPerContact() {
    final lastMessages = <String, Message>{};
    for (final message in messages) {
      final contact = message.type == MessageType.incoming
          ? message.fromExtension
          : message.toExtension;
      final current = lastMessages[contact];
      if (current == null || message.timestamp.isAfter(current.timestamp)) {
        lastMessages[contact] = message;
      }
    }
    return lastMessages;
  }

  @override
  Widget build(BuildContext context) {
    final lastMessages = _lastMessagesPerContact();
    final pairs = lastMessages.entries.toList();

    Widget content;
    if (pairs.isEmpty) {
      content = Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'Belum ada pesan.',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            const Text(
              'Mulai chat dengan menekan tombol + di bawah.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => _showStartChatDialog(context),
              icon: const Icon(Icons.message),
              label: const Text('Mulai Chat'),
            ),
          ],
        ),
      );
    } else {
      content = ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: pairs.length,
        itemBuilder: (context, index) {
          final contactExtension = pairs[index].key;
          final message = pairs[index].value;
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.blue,
                child: Text(
                  contactExtension[0],
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              title: Text('Ext $contactExtension'),
              subtitle: Text(
                message.text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: message.type == MessageType.outgoing
                      ? Colors.blueAccent
                      : Colors.black54,
                ),
              ),
              trailing: Text(
                _formatTime(message.timestamp),
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              onTap: () => onSelectChat(contactExtension),
            ),
          );
        },
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: content,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showStartChatDialog(context),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showStartChatDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mulai Chat'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Ekstensi tujuan',
            hintText: 'Masukkan ekstensi',
          ),
          keyboardType: TextInputType.number,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final extension = controller.text.trim();
              if (extension.isNotEmpty) {
                Navigator.of(context).pop();
                onSelectChat(extension);
              }
            },
            child: const Text('Mulai'),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    if (timestamp.day == now.day &&
        timestamp.month == now.month &&
        timestamp.year == now.year) {
      return '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
    }
    return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
  }
}
