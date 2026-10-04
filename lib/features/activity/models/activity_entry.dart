class ActivityEntry {
  final String id;
  final String groupId;
  final String text; // E.g. "You created the group 'test'"
  final DateTime timestamp;
  final String? expenseId; // Optional link to expense
  final String? type; // 'group_created', 'expense_added', 'payment_settled', 'comment_added', 'member_added', 'member_removed', 'role_changed'
  final String? groupName;
  final String? targetName; // e.g. expense name, group name, member name
  final double? amount;
  final String? currency;
  final String? actorName;
  final String? payeeName;
  final String? extraData;

  ActivityEntry({
    required this.id,
    required this.groupId,
    required this.text,
    required this.timestamp,
    this.expenseId,
    this.type,
    this.groupName,
    this.targetName,
    this.amount,
    this.currency,
    this.actorName,
    this.payeeName,
    this.extraData,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'groupId': groupId,
      'text': text,
      'timestamp': timestamp.toIso8601String(),
      'expenseId': expenseId,
      'type': type,
      'groupName': groupName,
      'targetName': targetName,
      'amount': amount,
      'currency': currency,
      'actorName': actorName,
      'payeeName': payeeName,
      'extraData': extraData,
    };
  }

  factory ActivityEntry.fromJson(Map<String, dynamic> json) {
    final text = json['text'] as String? ?? '';
    String? inferredType = json['type'] as String?;
    
    // Auto-infer type if loading older activity data
    if (inferredType == null) {
      final lower = text.toLowerCase();
      if (lower.contains('created the group')) {
        inferredType = 'group_created';
      } else if (lower.contains('for payment') || lower.contains('settled')) {
        inferredType = 'payment_settled';
      } else if (lower.contains('paid') || lower.contains('added')) {
        inferredType = 'expense_added';
      } else if (lower.contains('commented')) {
        inferredType = 'comment_added';
      } else if (lower.contains('removed')) {
        inferredType = 'member_removed';
      } else {
        inferredType = 'general';
      }
    }

    return ActivityEntry(
      id: json['id'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
      groupId: json['groupId'] as String? ?? '',
      text: text,
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now(),
      expenseId: json['expenseId'] as String?,
      type: inferredType,
      groupName: json['groupName'] as String?,
      targetName: json['targetName'] as String?,
      amount: (json['amount'] as num?)?.toDouble(),
      currency: json['currency'] as String?,
      actorName: json['actorName'] as String?,
      payeeName: json['payeeName'] as String?,
      extraData: json['extraData'] as String?,
    );
  }

  ActivityEntry copyWith({
    String? id,
    String? groupId,
    String? text,
    DateTime? timestamp,
    String? expenseId,
    String? type,
    String? groupName,
    String? targetName,
    double? amount,
    String? currency,
    String? actorName,
    String? payeeName,
    String? extraData,
  }) {
    return ActivityEntry(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      text: text ?? this.text,
      timestamp: timestamp ?? this.timestamp,
      expenseId: expenseId ?? this.expenseId,
      type: type ?? this.type,
      groupName: groupName ?? this.groupName,
      targetName: targetName ?? this.targetName,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      actorName: actorName ?? this.actorName,
      payeeName: payeeName ?? this.payeeName,
      extraData: extraData ?? this.extraData,
    );
  }
}
