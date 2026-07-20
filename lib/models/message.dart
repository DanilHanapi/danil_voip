enum MessageType { incoming, outgoing }

class Message {
  final String id;
  final String fromExtension;
  final String toExtension;
  final String text;
  final DateTime timestamp;
  final MessageType type;
  final bool isRead;
  final String status;
  final String ownerExtension; // Extension pemilik pesan di device ini

  Message({
    required this.id,
    required this.fromExtension,
    required this.toExtension,
    required this.text,
    required this.timestamp,
    required this.type,
    required this.ownerExtension,
    this.isRead = false,
    this.status = 'sent',
  });

  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: json['id'] as String,
      fromExtension: json['fromExtension'] as String,
      toExtension: json['toExtension'] as String,
      text: json['text'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      ownerExtension:
          json['ownerExtension'] as String? ?? json['owner_extension'] as String? ?? json['fromExtension'] as String,
      type: MessageType.values.firstWhere(
        (e) => e.toString() == 'MessageType.${json['type']}',
        orElse: () => MessageType.incoming,
      ),
      isRead: (json['isRead'] == 1 || json['isRead'] == true || json['isRead'] == '1'),
      status: json['status'] as String? ?? 'sent',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fromExtension': fromExtension,
      'toExtension': toExtension,
      'text': text,
      'timestamp': timestamp.toIso8601String(),
      'type': type.toString().split('.').last,
      'ownerExtension': ownerExtension,
      'isRead': isRead,
      'status': status,
    };
  }
}
