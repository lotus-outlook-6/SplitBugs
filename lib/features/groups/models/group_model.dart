import 'package:flutter/material.dart';
import 'package:splitsbug_app/core/utils/color_utils.dart';
import 'package:splitsbug_app/features/groups/models/expense_model.dart';
import 'package:splitsbug_app/features/groups/models/comment_entry.dart';

class GroupModel {
  final String id;
  final String name;
  final String type;
  final String currency;
  final List<String> members;
  final Map<String, String> roles;
  final DateTime createdAt;
  final DateTime? startDate;
  final DateTime? endDate;
  final List<ExpenseModel> expenses;
  final List<CommentEntry> comments;
  final int? avatarColorValue;
  final DateTime? lastActivityAt;

  GroupModel({
    required this.id,
    required this.name,
    required this.type,
    required this.currency,
    required this.members,
    this.roles = const {},
    required this.createdAt,
    this.startDate,
    this.endDate,
    this.expenses = const [],
    this.comments = const [],
    this.avatarColorValue,
    this.lastActivityAt,
  });

  GroupModel copyWith({
    String? id,
    String? name,
    String? type,
    String? currency,
    List<String>? members,
    Map<String, String>? roles,
    DateTime? createdAt,
    DateTime? startDate,
    DateTime? endDate,
    List<ExpenseModel>? expenses,
    List<CommentEntry>? comments,
    int? avatarColorValue,
    DateTime? lastActivityAt,
  }) {
    return GroupModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      currency: currency ?? this.currency,
      members: members ?? this.members,
      roles: roles ?? this.roles,
      createdAt: createdAt ?? this.createdAt,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      expenses: expenses ?? this.expenses,
      comments: comments ?? this.comments,
      avatarColorValue: avatarColorValue ?? this.avatarColorValue,
      lastActivityAt: lastActivityAt ?? this.lastActivityAt,
    );
  }

  DateTime get latestActivity {
    DateTime latest = lastActivityAt ?? createdAt;
    for (final expense in expenses) {
      if (expense.date.isAfter(latest)) {
        latest = expense.date;
      }
    }
    for (final comment in comments) {
      if (comment.timestamp.isAfter(latest)) {
        latest = comment.timestamp;
      }
    }
    return latest;
  }

  Color get avatarColor => avatarColorValue != null
      ? Color(avatarColorValue!)
      : ColorUtils.getColorForId(id, name: name);

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'currency': currency,
      'members': members,
      'roles': roles,
      'createdAt': createdAt.toIso8601String(),
      'startDate': startDate?.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'expenses': expenses.map((e) => e.toJson()).toList(),
      'comments': comments.map((c) => c.toJson()).toList(),
      'avatarColorValue': avatarColorValue,
      'lastActivityAt': (lastActivityAt ?? latestActivity).toIso8601String(),
    };
  }

  List<String> get sortedMembers {
    if (members.isEmpty) return [];
    
    final mainAdmin = members[0];
    final others = members.sublist(1);
    
    others.sort((a, b) {
      final roleA = roles[a] ?? 'Viewer';
      final roleB = roles[b] ?? 'Viewer';
      
      final weightA = roleA == 'Admin' ? 3 : (roleA == 'Editor' ? 2 : 1);
      final weightB = roleB == 'Admin' ? 3 : (roleB == 'Editor' ? 2 : 1);
      
      if (weightA != weightB) {
        return weightB.compareTo(weightA);
      }
      return a.toLowerCase().compareTo(b.toLowerCase());
    });
    
    return [mainAdmin, ...others];
  }

  factory GroupModel.fromJson(Map<String, dynamic> json) {
    return GroupModel(
      id: json['id'],
      name: json['name'],
      type: json['type'],
      currency: json['currency'],
      members: List<String>.from(json['members']),
      roles: json['roles'] != null ? Map<String, String>.from(json['roles']) : {},
      createdAt: DateTime.parse(json['createdAt']),
      startDate: json['startDate'] != null ? DateTime.parse(json['startDate']) : null,
      endDate: json['endDate'] != null ? DateTime.parse(json['endDate']) : null,
      expenses: json['expenses'] != null
          ? (json['expenses'] as List).map((e) => ExpenseModel.fromJson(e)).toList()
          : [],
      comments: json['comments'] != null
          ? (json['comments'] as List).map((c) => CommentEntry.fromJson(c)).toList()
          : [],
      avatarColorValue: json['avatarColorValue'] as int?,
      lastActivityAt: json['lastActivityAt'] != null
          ? DateTime.tryParse(json['lastActivityAt'])
          : null,
    );
  }
}
