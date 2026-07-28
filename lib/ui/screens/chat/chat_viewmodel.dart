import 'dart:async';
import 'dart:io';

import 'package:stacked/stacked.dart';
import '../../../data/models/message_model.dart';
import '../../../data/repositories/chat_repository.dart';
import '/core/services/socket_service.dart';
import '/core/utils/logger.dart';
import '../../../data/sources/local_data-source.dart';

class ChatViewModel extends BaseViewModel {
  final SocketService _socketService = SocketService();
  final ChatRepository _chatRepository = ChatRepository();
  
  bool _isConnected = false;
  bool get isConnected => _isConnected;
  
  String _localIp = "Fetching IP...";
  String get localIp => _localIp;
  
  String _userName = "Me";
  late String _peerIp;
  String get peerIp => _peerIp;

  final List<MessageModel> _messages = [];
  List<MessageModel> get messages => _messages;

  StreamSubscription? _messageSubscription;

  Future<void> _fetchLocalIp() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      if (interfaces.isNotEmpty && interfaces.first.addresses.isNotEmpty) {
        _localIp = interfaces.first.addresses.first.address;
      } else {
        _localIp = "Unknown IP";
      }
    } catch (e) {
      _localIp = "Error: $e";
    }
    notifyListeners();
  }

  Future<void> _loadUserName() async {
    final name = await LocalDataSource().getUserName();
    if (name != null && name.isNotEmpty) {
      _userName = name;
    }
  }

  Future<void> _loadChatHistory() async {
    setBusy(true);
    final history = await _chatRepository.getChatHistory(_peerIp);
    _messages.clear();
    // SharedPreferences stores in chronological order, but UI uses reverse: true
    _messages.addAll(history.reversed);
    setBusy(false);
    notifyListeners();
  }

  Future<void> connectToPeer(String peerIp) async {
    _peerIp = peerIp;
    SocketService.currentChatPeerIp = peerIp;
    Logger.log("Opening chat for $_peerIp...");

    await _fetchLocalIp();
    await _loadUserName();
    await _loadChatHistory();

    // Listen to messages from SocketService
    _messageSubscription = _socketService.messageStream.listen((msg) async {
      // Skip our own messages echoed back by the server
      if (msg.senderId == _localIp) return;

      // Save incoming message to local storage
      await _chatRepository.saveMessage(_peerIp, msg);
      
      _messages.insert(0, msg);
      notifyListeners();
    });

    // If not already connected, connect now
    if (!SocketService.isConnected) {
      try {
        await _socketService.connectToHost(peerIp);
        _isConnected = true;
        Logger.log("Connected to $_peerIp");
      } catch (e) {
        Logger.log("❌ Connection error: $e");
        _isConnected = false;
      }
    } else {
      _isConnected = true;
    }

    notifyListeners();
  }

  void sendMessage(String text) async {
    if (text.isEmpty || !_isConnected) return;

    final messageModel = MessageModel(
      senderId: _localIp,
      senderName: _userName,
      content: text,
      timestamp: DateTime.now(),
    );

    // Save to local storage
    await _chatRepository.saveMessage(_peerIp, messageModel);

    // Add to local list immediately
    _messages.insert(0, messageModel);
    notifyListeners();

    // Send to peer
    SocketService.sendMessage(messageModel.toJson());

    Logger.log("Message sent: $text");
  }

  void closeConnection() {
    _isConnected = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _messageSubscription?.cancel();
    SocketService.currentChatPeerIp = null;
    super.dispose();
  }
}
