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
    );
  }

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
    );
  }
}
