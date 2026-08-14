class GroupModel {
  final String id;
  final String name;
  final String description;
  final String? avatarPath;
  final String creatorId; // IP of creator
  final DateTime createdAt;
  final List<String> memberIps;
  final List<String> adminIps;

  GroupModel({
    required this.id,
    required this.name,
    this.description = '',
    this.avatarPath,
    required this.creatorId,
    required this.createdAt,
    required this.memberIps,
    List<String>? adminIps,
  }) : adminIps = adminIps ?? [creatorId];

  factory GroupModel.fromJson(Map<String, dynamic> json) => GroupModel(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? 'Unnamed Group',
    description: json['description']?.toString() ?? '',
    avatarPath: json['avatarPath']?.toString(),
    creatorId: json['creatorId']?.toString() ?? '',
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    memberIps: (json['memberIps'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
    adminIps: (json['adminIps'] as List<dynamic>?)?.map((e) => e.toString()).toList(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    if (avatarPath != null) 'avatarPath': avatarPath,
    'creatorId': creatorId,
    'createdAt': createdAt.toIso8601String(),
    'memberIps': memberIps,
    'adminIps': adminIps,
  };

  GroupModel copyWith({
    String? id,
    String? name,
    String? description,
    String? avatarPath,
    String? creatorId,
    DateTime? createdAt,
    List<String>? memberIps,
    List<String>? adminIps,
  }) {
    return GroupModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      avatarPath: avatarPath ?? this.avatarPath,
      creatorId: creatorId ?? this.creatorId,
      createdAt: createdAt ?? this.createdAt,
      memberIps: memberIps ?? this.memberIps,
      adminIps: adminIps ?? this.adminIps,
    );
  }

  bool isAdmin(String ip) => adminIps.contains(ip);
  bool isMember(String ip) => memberIps.contains(ip);
  bool isCreator(String ip) => creatorId == ip;
}
