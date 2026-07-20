class Contact {
  final String id;
  final String name;
  final String extension;
  final String? avatar;
  final DateTime? lastUpdated;

  Contact({
    required this.id,
    required this.name,
    required this.extension,
    this.avatar,
    this.lastUpdated,
  });

  factory Contact.fromJson(Map<String, dynamic> json) {
    return Contact(
      id: json['id'] as String,
      name: json['name'] as String,
      extension: json['extension'] as String,
      avatar: json['avatar'] as String?,
      lastUpdated: json['lastUpdated'] != null
          ? DateTime.parse(json['lastUpdated'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'extension': extension,
      'avatar': avatar,
      'lastUpdated': lastUpdated?.toIso8601String(),
    };
  }
}
