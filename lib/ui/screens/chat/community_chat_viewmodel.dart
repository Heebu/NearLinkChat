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

  bool _isConnected = false;
  bool get isConnected => _isConnected;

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
      _chatRepository.saveMessage("COMMUNITY_ROOM", msg);
      notifyListeners();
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

  @override
  void dispose() {
    _messageSubscription?.cancel();
    _connectionSubscription?.cancel();
    super.dispose();
  }
}
