import 'dart:async';
import 'dart:io';
import 'package:stacked/stacked.dart';
import '../../../data/models/message_model.dart';
import '../../../data/repositories/chat_repository.dart';
import '/core/services/socket_service.dart';
import '../../../data/sources/local_data-source.dart';

class CommunityChatViewModel extends BaseViewModel {
  final SocketService _socketService = SocketService();
  final ChatRepository _chatRepository = ChatRepository();
  
  String _localIp = "";
  String get localIp => _localIp;
  
  String _userName = "Me";
  
  final List<MessageModel> _messages = [];
  List<MessageModel> get messages => _messages;

  MessageModel? _replyingTo;
  MessageModel? get replyingTo => _replyingTo;

  StreamSubscription? _messageSubscription;
  StreamSubscription? _connectionSubscription;
  StreamSubscription? _messageStatusSubscription;

  bool _isConnected = false;
  bool get isConnected => _isConnected;

  Map<String, String> get connectedPeers => SocketService.connectedPeers;

  Future<void> init() async {
    _localIp = await _getLocalIp();
    final name = await LocalDataSource().getUserName();
    if (name != null) _userName = name;

    // Load group chat history
    final history = await _chatRepository.getChatHistory("COMMUNITY_ROOM");
    _messages.addAll(history.reversed);
    notifyListeners();

    // Listen for messages
    _messageSubscription = _socketService.messageStream.listen((msg) {
      // Skip our own messages echoed back by the server
      if (msg.senderId == _localIp) return;

      _messages.insert(0, msg);
      
      // Auto-send read receipt
      if (msg.id.isNotEmpty && msg.senderId != _localIp) {
        SocketService.sendMessage({
          'type': 'message_read',
          'id': msg.id,
          'recipientId': msg.senderId,
        });
        
        // Update local status to read
        msg.status = MessageStatus.read;
      }
      
      _chatRepository.saveMessage("COMMUNITY_ROOM", msg);
      notifyListeners();
    });

    _messageStatusSubscription = _socketService.messageStatusStream.listen((event) {
      if (event['recipientId'] == _localIp) {
        final msgId = event['id'];
        final isRead = event['type'] == 'message_read';
        final newStatus = isRead ? MessageStatus.read : MessageStatus.delivered;

        final index = _messages.indexWhere((m) => m.id == msgId);
        if (index != -1) {
          _messages[index].status = newStatus;
          _chatRepository.updateMessageStatus("COMMUNITY_ROOM", msgId, newStatus);
          notifyListeners();
        }
      }
    });

    _isConnected = SocketService.isActive;
    _connectionSubscription = _socketService.connectionStream.listen((event) {
      _isConnected = SocketService.isActive;
      notifyListeners();
    });
  }

  Future<String> _getLocalIp() async {
    final interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
    for (var interface in interfaces) {
      for (var addr in interface.addresses) {
        if (!addr.isLoopback) return addr.address;
      }
    }
    return "Unknown";
  }

  void sendMessage(String text) async {
    if (text.isEmpty || !SocketService.isActive) return;

    final messageModel = MessageModel(
      id: DateTime.now().millisecondsSinceEpoch.toString() + _localIp.hashCode.toString(),
      senderId: _localIp,
      senderName: _userName,
      content: text,
      timestamp: DateTime.now(),
      replyToId: _replyingTo?.id,
      replyToContent: _replyingTo?.content,
      replyToSender: _replyingTo?.senderName,
    );

    // Add locally
    _messages.insert(0, messageModel);
    _chatRepository.saveMessage("COMMUNITY_ROOM", messageModel);
    _replyingTo = null;
    notifyListeners();

    // Broadcast via SocketService
    await SocketService.sendMessage(messageModel.toJson());
  }

  void startReply(MessageModel msg) {
    _replyingTo = msg;
    notifyListeners();
  }

  void cancelReply() {
    _replyingTo = null;
    notifyListeners();
  }

  void onTyping(String text) {
    // Disabled in community chat
  }

  @override
  void dispose() {
    _messageSubscription?.cancel();
    _connectionSubscription?.cancel();
    _messageStatusSubscription?.cancel();
    super.dispose();
  }
}
