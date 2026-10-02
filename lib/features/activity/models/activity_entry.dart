class ActivityEntry {
  final String id;
  final String groupId;
  final String text; // E.g. "You created the group 'test'"
  final DateTime timestamp;
  final String? expenseId; // Optional link to expense

  ActivityEntry({
    required this.id,
    required this.groupId,
    required this.text,
    required this.timestamp,
    this.expenseId,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'groupId': groupId,
      'text': text,
      'timestamp': timestamp.toIso8601String(),
      'expenseId': expenseId,
    };
  }

  factory ActivityEntry.fromJson(Map<String, dynamic> json) {
    return ActivityEntry(
      id: json['id'],
      groupId: json['groupId'],
      text: json['text'],
      timestamp: DateTime.parse(json['timestamp']),
      expenseId: json['expenseId'],
    );
  }
}
