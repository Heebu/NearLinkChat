class MessageModel {
  final String senderId;
  final String senderName;
  final String content;
  final DateTime timestamp;

  MessageModel({
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.timestamp,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) => MessageModel(
    senderId: json['senderId']?.toString() ?? '',
    senderName: json['senderName']?.toString() ?? 'Unknown',
    content: json['content']?.toString() ?? '',
    timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ?? DateTime.now(),
  );

  Map<String, dynamic> toJson() => {
    'type': 'message',
    'senderId': senderId,
    'senderName': senderName,
    'content': content,
    'timestamp': timestamp.toIso8601String(),
  };
}
