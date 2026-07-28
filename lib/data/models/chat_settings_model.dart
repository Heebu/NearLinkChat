class ChatSettingsModel {
  final String peerIp;
  final int disappearingTimerHours;
  final String? customName;

  ChatSettingsModel({
    required this.peerIp,
    this.disappearingTimerHours = 0,
    this.customName,
  });

  factory ChatSettingsModel.fromJson(Map<String, dynamic> json) => ChatSettingsModel(
    peerIp: json['peerIp']?.toString() ?? '',
    disappearingTimerHours: int.tryParse(json['disappearingTimerHours']?.toString() ?? '0') ?? 0,
    customName: json['customName']?.toString(),
  );

  Map<String, dynamic> toJson() => {
    'peerIp': peerIp,
    'disappearingTimerHours': disappearingTimerHours,
    if (customName != null) 'customName': customName,
  };
}
