class CallLogModel {
  final String peerIp;
  final String peerName;
  final DateTime timestamp;
  final String duration;
  final bool isIncoming;
  final bool wasAccepted;
  final bool isVideo;

  CallLogModel({
    required this.peerIp,
    required this.peerName,
    required this.timestamp,
    required this.duration,
    required this.isIncoming,
    required this.wasAccepted,
    this.isVideo = false,
  });

  factory CallLogModel.fromJson(Map<String, dynamic> json) => CallLogModel(
    peerIp: json['peerIp'],
    peerName: json['peerName'],
    timestamp: DateTime.parse(json['timestamp']),
    duration: json['duration'],
    isIncoming: json['isIncoming'],
    wasAccepted: json['wasAccepted'],
    isVideo: json['isVideo'] == true,
  );

  Map<String, dynamic> toJson() => {
    'peerIp': peerIp,
    'peerName': peerName,
    'timestamp': timestamp.toIso8601String(),
    'duration': duration,
    'isIncoming': isIncoming,
    'wasAccepted': wasAccepted,
    'isVideo': isVideo,
  };
}
