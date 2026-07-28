enum MessageStatus { sent, delivered, read }

class MessageModel {
  final String id;
  final String senderId;
  final String senderName;
  final String content;
  final DateTime timestamp;
  MessageStatus status;
  
  final String? replyToId;
  final String? replyToContent;
  final String? replyToSender;

  final String? attachmentName;
  final String? attachmentType; // 'image', 'audio', 'file'
  final String? attachmentLocalPath;

  MessageModel({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.timestamp,
    this.status = MessageStatus.sent,
    this.replyToId,
    this.replyToContent,
    this.replyToSender,
    this.attachmentName,
    this.attachmentType,
    this.attachmentLocalPath,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) => MessageModel(
    id: json['id']?.toString() ?? '',
    senderId: json['senderId']?.toString() ?? '',
    senderName: json['senderName']?.toString() ?? 'Unknown',
    content: json['content']?.toString() ?? '',
    timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ?? DateTime.now(),
    status: MessageStatus.values.firstWhere(
      (e) => e.toString() == 'MessageStatus.${json['status']}',
      orElse: () => MessageStatus.sent,
    ),
    replyToId: json['replyToId']?.toString(),
    replyToContent: json['replyToContent']?.toString(),
    replyToSender: json['replyToSender']?.toString(),
    attachmentName: json['attachmentName']?.toString(),
    attachmentType: json['attachmentType']?.toString(),
    attachmentLocalPath: json['attachmentLocalPath']?.toString(),
  );

  Map<String, dynamic> toJson() => {
    'type': 'message',
    'id': id,
    'senderId': senderId,
    'senderName': senderName,
    'content': content,
    'timestamp': timestamp.toIso8601String(),
    'status': status.name,
    if (replyToId != null) 'replyToId': replyToId,
    if (replyToContent != null) 'replyToContent': replyToContent,
    if (replyToSender != null) 'replyToSender': replyToSender,
    if (attachmentName != null) 'attachmentName': attachmentName,
    if (attachmentType != null) 'attachmentType': attachmentType,
    if (attachmentLocalPath != null) 'attachmentLocalPath': attachmentLocalPath,
  };
}
