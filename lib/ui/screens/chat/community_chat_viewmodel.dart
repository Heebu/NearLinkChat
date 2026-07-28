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

  StreamSubscription? _messageSubscription;
  StreamSubscription? _connectionSubscription;
  StreamSubscription? _messageStatusSubscription;
  StreamSubscription? _typingSubscription;

  final Set<String> _typingUsers = {};
  List<String> get typingUsers => _typingUsers.toList();
  Timer? _typingDebounceTimer;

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

    _typingSubscription = _socketService.typingStream.listen((event) {
      // In community, any typing event not from us is tracked
      if (event['senderId'] != null && event['senderId'] != _localIp) {
        final senderName = event['senderName'] ?? connectedPeers[event['senderId']] ?? 'Someone';
        if (event['isTyping'] == true) {
          _typingUsers.add(senderName);
        } else {
          _typingUsers.remove(senderName);
        }
        notifyListeners();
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
    );

    // Add locally
    _messages.insert(0, messageModel);
    _chatRepository.saveMessage("COMMUNITY_ROOM", messageModel);
    notifyListeners();

    // Broadcast via SocketService
    await SocketService.sendMessage(messageModel.toJson());
  }

  void onTyping(String text) {
    if (!SocketService.isActive) return;
    
    // Send typing = true
    SocketService.sendMessage({
      'type': 'typing',
      'senderId': _localIp,
      'senderName': _userName,
      'isTyping': true,
    });

    // Debounce to send typing = false
    if (_typingDebounceTimer?.isActive ?? false) _typingDebounceTimer!.cancel();
    _typingDebounceTimer = Timer(const Duration(seconds: 2), () {
      SocketService.sendMessage({
        'type': 'typing',
        'senderId': _localIp,
        'senderName': _userName,
        'isTyping': false,
      });
    });
  }

  @override
  void dispose() {
    _typingDebounceTimer?.cancel();
    _messageSubscription?.cancel();
    _connectionSubscription?.cancel();
    _messageStatusSubscription?.cancel();
    _typingSubscription?.cancel();
    super.dispose();
  }
}
