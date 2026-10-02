class CommentEntry {
  final String id;
  final String authorName;
  final String text;
  final DateTime timestamp;
  final String? avatarBase64;
  final String? avatarColor;

  CommentEntry({
    required this.id,
    required this.authorName,
    required this.text,
    required this.timestamp,
    this.avatarBase64,
    this.avatarColor,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'authorName': authorName,
      'text': text,
      'timestamp': timestamp.toIso8601String(),
      'avatarBase64': avatarBase64,
      'avatarColor': avatarColor,
    };
  }

  factory CommentEntry.fromJson(Map<String, dynamic> json) {
    return CommentEntry(
      id: json['id'],
      authorName: json['authorName'],
      text: json['text'],
      timestamp: DateTime.parse(json['timestamp']),
      avatarBase64: json['avatarBase64'],
      avatarColor: json['avatarColor'],
    );
  }
}
