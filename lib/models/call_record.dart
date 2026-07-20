enum CallType { incoming, outgoing, missed }

enum CallStatus { calling, connected, ended, failed }

class CallRecord {
  final String id;
  final String fromExtension;
  final String toExtension;
  final CallType type;
  final CallStatus status;
  final DateTime startTime;
  final DateTime? endTime;
  final Duration? duration;

  CallRecord({
    required this.id,
    required this.fromExtension,
    required this.toExtension,
    required this.type,
    required this.status,
    required this.startTime,
    this.endTime,
    this.duration,
  });

  String get callTypeLabel {
    switch (type) {
      case CallType.incoming:
        return 'Incoming';
      case CallType.outgoing:
        return 'Outgoing';
      case CallType.missed:
        return 'Missed';
    }
  }

  factory CallRecord.fromJson(Map<String, dynamic> json) {
    return CallRecord(
      id: json['id'] as String,
      fromExtension: json['fromExtension'] as String,
      toExtension: json['toExtension'] as String,
      type: CallType.values.firstWhere(
        (e) => e.toString() == 'CallType.${json['type']}',
        orElse: () => CallType.incoming,
      ),
      status: CallStatus.values.firstWhere(
        (e) => e.toString() == 'CallStatus.${json['status']}',
        orElse: () => CallStatus.ended,
      ),
      startTime: DateTime.parse(json['startTime'] as String),
      endTime: json['endTime'] != null
          ? DateTime.parse(json['endTime'] as String)
          : null,
      duration: json['duration'] != null
          ? Duration(seconds: json['duration'] as int)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fromExtension': fromExtension,
      'toExtension': toExtension,
      'type': type.toString().split('.').last,
      'status': status.toString().split('.').last,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime?.toIso8601String(),
      'duration': duration?.inSeconds,
    };
  }
}
