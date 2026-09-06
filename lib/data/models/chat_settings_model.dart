class ChatSettingsModel {
  final String peerIp;
  final int disappearingTimerHours;
  final String? customName;
  final bool isMuted;
  final String? wallpaperPath;
  final bool isArchived;
  final bool isBlocked;

  ChatSettingsModel({
    required this.peerIp,
    this.disappearingTimerHours = 0,
    this.customName,
    this.isMuted = false,
    this.wallpaperPath,
    this.isArchived = false,
    this.isBlocked = false,
  });

  factory ChatSettingsModel.fromJson(Map<String, dynamic> json) => ChatSettingsModel(
    peerIp: json['peerIp']?.toString() ?? '',
    disappearingTimerHours: int.tryParse(json['disappearingTimerHours']?.toString() ?? '0') ?? 0,
    customName: json['customName']?.toString(),
    isMuted: json['isMuted'] == true,
    wallpaperPath: json['wallpaperPath']?.toString(),
    isArchived: json['isArchived'] == true,
    isBlocked: json['isBlocked'] == true,
  );

  Map<String, dynamic> toJson() => {
    'peerIp': peerIp,
    'disappearingTimerHours': disappearingTimerHours,
    if (customName != null) 'customName': customName,
    'isMuted': isMuted,
    if (wallpaperPath != null) 'wallpaperPath': wallpaperPath,
    'isArchived': isArchived,
    'isBlocked': isBlocked,
  };

  ChatSettingsModel copyWith({
    String? peerIp,
    int? disappearingTimerHours,
    String? customName,
    bool? isMuted,
    String? wallpaperPath,
    bool? isArchived,
    bool? isBlocked,
  }) {
    return ChatSettingsModel(
      peerIp: peerIp ?? this.peerIp,
      disappearingTimerHours: disappearingTimerHours ?? this.disappearingTimerHours,
      customName: customName ?? this.customName,
      isMuted: isMuted ?? this.isMuted,
      wallpaperPath: wallpaperPath ?? this.wallpaperPath,
      isArchived: isArchived ?? this.isArchived,
      isBlocked: isBlocked ?? this.isBlocked,
    );
  }
}
