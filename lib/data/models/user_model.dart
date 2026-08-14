class UserModel {
  final String id; // IP address as ID on local network
  final String name;
  final String about;
  final String? avatarPath; // Local file path to avatar image
  final DateTime? lastSeen;
  final bool isOnline;

  UserModel({
    required this.id,
    required this.name,
    this.about = 'Hey there! I am using NearLink',
    this.avatarPath,
    this.lastSeen,
    this.isOnline = false,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? 'Unknown',
    about: json['about']?.toString() ?? 'Hey there! I am using NearLink',
    avatarPath: json['avatarPath']?.toString(),
    lastSeen: json['lastSeen'] != null
        ? DateTime.tryParse(json['lastSeen'].toString())
        : null,
    isOnline: json['isOnline'] == true,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'about': about,
    if (avatarPath != null) 'avatarPath': avatarPath,
    if (lastSeen != null) 'lastSeen': lastSeen!.toIso8601String(),
    'isOnline': isOnline,
  };

  UserModel copyWith({
    String? id,
    String? name,
    String? about,
    String? avatarPath,
    DateTime? lastSeen,
    bool? isOnline,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      about: about ?? this.about,
      avatarPath: avatarPath ?? this.avatarPath,
      lastSeen: lastSeen ?? this.lastSeen,
      isOnline: isOnline ?? this.isOnline,
    );
  }
}
