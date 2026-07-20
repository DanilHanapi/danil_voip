import 'package:flutter/material.dart';
import '../models/message.dart';
import '../models/contact.dart';

class ChatsListPage extends StatefulWidget {
  final List<Message> allMessages;
  final List<Contact> contacts;
  final Function(String extension) onSelectChat;

  const ChatsListPage({
    super.key,
    required this.allMessages,
    required this.contacts,
    required this.onSelectChat,
  });

  @override
  State<ChatsListPage> createState() => _ChatsListPageState();
}

class _ChatsListPageState extends State<ChatsListPage> {
  Map<String, Message> _getLastMessagePerContact() {
    Map<String, Message> lastMessages = {};

    for (var msg in widget.allMessages) {
      String contactExt = msg.type == MessageType.incoming
          ? msg.fromExtension
          : msg.toExtension;
      if (!lastMessages.containsKey(contactExt) ||
          msg.timestamp.isAfter(lastMessages[contactExt]!.timestamp)) {
        lastMessages[contactExt] = msg;
      }
    }

    return lastMessages;
  }

  String _getContactName(String extension) {
    try {
      return widget.contacts.firstWhere((c) => c.extension == extension).name;
    } catch (e) {
      return 'Unknown ($extension)';
    }
  }

  @override
  Widget build(BuildContext context) {
    final lastMessages = _getLastMessagePerContact();

    return ListView.builder(
      itemCount: lastMessages.length,
      itemBuilder: (context, index) {
        final entries = lastMessages.entries.toList();
        final contactExt = entries[index].key;
        final lastMessage = entries[index].value;
        final contactName = _getContactName(contactExt);

        return ListTile(
          leading: CircleAvatar(
            backgroundColor: Colors.blue,
            child: Text(
              contactName[0].toUpperCase(),
              style: const TextStyle(color: Colors.white),
            ),
          ),
          title: Text(contactName),
          subtitle: Text(
            lastMessage.text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: lastMessage.isRead
                  ? FontWeight.normal
                  : FontWeight.bold,
            ),
          ),
          trailing: Text(
            _formatTime(lastMessage.timestamp),
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          onTap: () => widget.onSelectChat(contactExt),
        );
      },
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final messageDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (messageDate == today) {
      return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else if (messageDate == yesterday) {
      return 'Kemarin';
    } else {
      return '${messageDate.day}/${messageDate.month}';
    }
  }
}
