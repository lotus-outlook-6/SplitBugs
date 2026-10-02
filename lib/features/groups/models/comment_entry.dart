class CommentEntry {
  final String id;
  final String authorName;
  final String text;
  final DateTime timestamp;

  CommentEntry({
    required this.id,
    required this.authorName,
    required this.text,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'authorName': authorName,
      'text': text,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory CommentEntry.fromJson(Map<String, dynamic> json) {
    return CommentEntry(
      id: json['id'],
      authorName: json['authorName'],
      text: json['text'],
      timestamp: DateTime.parse(json['timestamp']),
    );
  }
}
