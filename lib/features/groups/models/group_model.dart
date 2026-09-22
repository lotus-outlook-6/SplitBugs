class GroupModel {
  final String id;
  final String name;
  final String type;
  final String currency;
  final List<String> members;
  final DateTime createdAt;
  final DateTime? startDate;
  final DateTime? endDate;

  GroupModel({
    required this.id,
    required this.name,
    required this.type,
    required this.currency,
    required this.members,
    required this.createdAt,
    this.startDate,
    this.endDate,
  });

  GroupModel copyWith({
    String? id,
    String? name,
    String? type,
    String? currency,
    List<String>? members,
    DateTime? createdAt,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    return GroupModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      currency: currency ?? this.currency,
      members: members ?? this.members,
      createdAt: createdAt ?? this.createdAt,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'currency': currency,
      'members': members,
      'createdAt': createdAt.toIso8601String(),
      'startDate': startDate?.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
    };
  }

  factory GroupModel.fromJson(Map<String, dynamic> json) {
    return GroupModel(
      id: json['id'],
      name: json['name'],
      type: json['type'],
      currency: json['currency'],
      members: List<String>.from(json['members']),
      createdAt: DateTime.parse(json['createdAt']),
      startDate: json['startDate'] != null ? DateTime.parse(json['startDate']) : null,
      endDate: json['endDate'] != null ? DateTime.parse(json['endDate']) : null,
    );
  }
}
