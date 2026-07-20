import 'package:flutter/material.dart';
import '../models/call_record.dart';
import '../models/contact.dart';
import '../services/database_service.dart';

class HistoryScreen extends StatelessWidget {
  final List<CallRecord> callHistory;
  final String userExtension;
  final void Function(String extension) onCallAgain;

  const HistoryScreen({
    super.key,
    required this.callHistory,
    required this.userExtension,
    required this.onCallAgain,
  });

  IconData _getIcon(CallType type) {
    switch (type) {
      case CallType.outgoing:
        return Icons.call_made;
      case CallType.incoming:
        return Icons.call_received;
      default:
        return Icons.call_missed;
    }
  }

  Color _getColor(CallType type) {
    switch (type) {
      case CallType.outgoing:
        return Colors.blue;
      case CallType.incoming:
        return Colors.green;
      default:
        return Colors.red;
    }
  }

  String _getCounterpart(CallRecord record) {
    return record.type == CallType.incoming
        ? record.fromExtension
        : record.toExtension;
  }

  String _formatDuration(Duration? duration) {
    if (duration == null) return '0s';
    if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes % 60}m';
    }
    if (duration.inMinutes > 0) {
      return '${duration.inMinutes}m ${duration.inSeconds % 60}s';
    }
    return '${duration.inSeconds}s';
  }

  void _saveContact(BuildContext context, String extension) {
    final nameController = TextEditingController(text: extension);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Save Contact'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(
            labelText: 'Contact Name',
            prefixIcon: Icon(Icons.person),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final contact = Contact(
                id: '${extension}_${DateTime.now().millisecondsSinceEpoch}',
                name: nameController.text.isEmpty
                    ? extension
                    : nameController.text,
                extension: extension,
                lastUpdated: DateTime.now(),
              );
              await DatabaseService.instance.saveContact(contact);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Contact saved'),
                    duration: Duration(seconds: 2),
                  ),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (callHistory.isEmpty) {
      return const Center(child: Text('Belum ada riwayat panggilan'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: callHistory.length,
      itemBuilder: (context, index) {
        final record = callHistory[index];
        final counterpart = _getCounterpart(record);
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: CircleAvatar(
              radius: 24,
              backgroundColor: _getColor(record.type).withValues(alpha: 0.15),
              child: Icon(_getIcon(record.type), color: _getColor(record.type), size: 24),
            ),
            title: Text(
              counterpart,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: Text(
                '${record.callTypeLabel} • ${_formatDuration(record.duration)}',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ),
            trailing: PopupMenuButton(
              icon: Icon(Icons.more_vert, color: Colors.grey.shade400),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              itemBuilder: (context) => [
                PopupMenuItem(
                  onTap: () => onCallAgain(counterpart),
                  child: const Row(
                    children: [
                      Icon(Icons.call, color: Colors.green, size: 20),
                      SizedBox(width: 12),
                      Text('Hubungi Kembali'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  onTap: () => _saveContact(context, counterpart),
                  child: const Row(
                    children: [
                      Icon(Icons.person_add, color: Colors.blue, size: 20),
                      SizedBox(width: 12),
                      Text('Simpan Kontak'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
