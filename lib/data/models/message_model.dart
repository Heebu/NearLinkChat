enum MessageStatus { sent, delivered, read }

class MessageModel {
  final String id;
  final String senderId;
  final String senderName;
  String content;
  final DateTime timestamp;
  MessageStatus status;
  
  final String? replyToId;
  final String? replyToContent;
  final String? replyToSender;

  final String? attachmentName;
  final String? attachmentType; // 'image', 'audio', 'video', 'file'
  final String? attachmentLocalPath;

  bool isEdited;
  bool isDeletedForMe;
  bool isDeletedForAll;
  bool isViewOnce;
  bool isViewed;
  bool isStarred;
  bool isForwarded;
  final String? groupId; // null = 1-on-1 chat, non-null = group chat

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
    this.isEdited = false,
    this.isDeletedForMe = false,
    this.isDeletedForAll = false,
    this.isViewOnce = false,
    this.isViewed = false,
    this.isStarred = false,
    this.isForwarded = false,
    this.groupId,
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
    isEdited: json['isEdited'] == true,
    isDeletedForMe: json['isDeletedForMe'] == true,
    isDeletedForAll: json['isDeletedForAll'] == true,
    isViewOnce: json['isViewOnce'] == true,
    isViewed: json['isViewed'] == true,
    isStarred: json['isStarred'] == true,
    isForwarded: json['isForwarded'] == true,
    groupId: json['groupId']?.toString(),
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
    'isEdited': isEdited,
    'isDeletedForMe': isDeletedForMe,
    'isDeletedForAll': isDeletedForAll,
    'isViewOnce': isViewOnce,
    'isViewed': isViewed,
    'isStarred': isStarred,
    'isForwarded': isForwarded,
    if (groupId != null) 'groupId': groupId,
  };

  MessageModel copyWith({
    String? id,
    String? senderId,
    String? senderName,
    String? content,
    DateTime? timestamp,
    MessageStatus? status,
    String? replyToId,
    String? replyToContent,
    String? replyToSender,
    String? attachmentName,
    String? attachmentType,
    String? attachmentLocalPath,
    bool? isEdited,
    bool? isDeletedForMe,
    bool? isDeletedForAll,
    bool? isViewOnce,
    bool? isViewed,
    bool? isStarred,
    bool? isForwarded,
    String? groupId,
  }) {
    return MessageModel(
      id: id ?? this.id,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
      replyToId: replyToId ?? this.replyToId,
      replyToContent: replyToContent ?? this.replyToContent,
      replyToSender: replyToSender ?? this.replyToSender,
      attachmentName: attachmentName ?? this.attachmentName,
      attachmentType: attachmentType ?? this.attachmentType,
      attachmentLocalPath: attachmentLocalPath ?? this.attachmentLocalPath,
      isEdited: isEdited ?? this.isEdited,
      isDeletedForMe: isDeletedForMe ?? this.isDeletedForMe,
      isDeletedForAll: isDeletedForAll ?? this.isDeletedForAll,
      isViewOnce: isViewOnce ?? this.isViewOnce,
      isViewed: isViewed ?? this.isViewed,
      isStarred: isStarred ?? this.isStarred,
      isForwarded: isForwarded ?? this.isForwarded,
      groupId: groupId ?? this.groupId,
    );
  }
}
