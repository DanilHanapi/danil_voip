import 'package:flutter/material.dart';
import '../models/call_record.dart';
import '../models/contact.dart';

class CallHistoryPage extends StatefulWidget {
  final List<CallRecord> callHistory;
  final List<Contact> contacts;
  final Function(String extension) onCallAgain;

  const CallHistoryPage({
    super.key,
    required this.callHistory,
    required this.contacts,
    required this.onCallAgain,
  });

  @override
  State<CallHistoryPage> createState() => _CallHistoryPageState();
}

class _CallHistoryPageState extends State<CallHistoryPage> {
  String _getContactName(String extension) {
    try {
      return widget.contacts.firstWhere((c) => c.extension == extension).name;
    } catch (e) {
      return extension;
    }
  }

  String _formatDuration(Duration? duration) {
    if (duration == null) return '0s';
    if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes % 60}m';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes}m ${duration.inSeconds % 60}s';
    } else {
      return '${duration.inSeconds}s';
    }
  }

  IconData _getCallIcon(CallType type) {
    return type == CallType.incoming ? Icons.call_received : Icons.call_made;
  }

  Color _getCallIconColor(CallType type) {
    return type == CallType.incoming ? Colors.green : Colors.blue;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.callHistory.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history, size: 60, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Belum ada riwayat panggilan',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: widget.callHistory.length,
      itemBuilder: (context, index) {
        final call = widget.callHistory[index];
        final contactExt = call.type == CallType.incoming
            ? call.fromExtension
            : call.toExtension;
        final contactName = _getContactName(contactExt);

        return ListTile(
          leading: CircleAvatar(
            backgroundColor: Colors.grey[300],
            child: Icon(
              _getCallIcon(call.type),
              color: _getCallIconColor(call.type),
            ),
          ),
          title: Text(contactName),
          subtitle: Row(
            children: [
              Icon(
                _getCallIcon(call.type),
                size: 14,
                color: _getCallIconColor(call.type),
              ),
              const SizedBox(width: 4),
              Text(
                '${call.startTime.day}/${call.startTime.month} - ${_formatDuration(call.duration)}',
              ),
            ],
          ),
          trailing: IconButton(
            icon: const Icon(Icons.call, color: Colors.green),
            onPressed: () => widget.onCallAgain(contactExt),
          ),
        );
      },
    );
  }
}
