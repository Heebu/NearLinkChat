import 'dart:async';

import 'package:stacked/stacked.dart';
import '../../../data/models/message_model.dart';
import '/core/services/socket_service.dart';
import '/core/utils/logger.dart';

class ChatViewModel extends BaseViewModel {
  bool _isConnected = false;
  bool get isConnected => _isConnected;

  late String _peerIp;

  final _messageStream = StreamController<MessageModel>.broadcast();
  Stream<MessageModel> get messages => _messageStream.stream;

  void handleIncomingMessage(MessageModel msg) {
    _messageStream.add(msg);
    print('[MessageViewModel] Message received: ${msg.content}');
  }


  // ---------------------------------------------------------
  // Connection Setup
  // ---------------------------------------------------------
  Future<void> connectToPeer(String peerIp) async {
    _peerIp = peerIp;
    Logger.log("Attempting connection to $_peerIp...");

    // Register handlers
    SocketService.setOnMessageHandler(_onMessageReceived);
    SocketService.setOnDisconnectHandler(_onDisconnected);

    // If not already connected, connect now
    if (!SocketService.isConnected) {
      try {
        await SocketService().connectToHost(peerIp);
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

  // ---------------------------------------------------------
  // Messaging
  // ---------------------------------------------------------
  void sendMessage(String text) {
    if (text.isEmpty || !_isConnected) return;

    final message = {
      'sender': 'me',
      'text': text,
      'timestamp': DateTime.now().toIso8601String(),
    };

    _messageStream.add(MessageModel.fromJson(message));
    notifyListeners();

    SocketService.sendMessage({
      'sender': 'peer',
      'text': text,
    });

    Logger.log("Message sent: $text");
  }

  void _onMessageReceived(Map<String, dynamic> msg) {
    Logger.log("Message received: $msg");
    MessageModel message = MessageModel.fromJson(msg);
    _messageStream.add(message);

    notifyListeners();
  }

  // ---------------------------------------------------------
  // Disconnect Handling
  // ---------------------------------------------------------
  void closeConnection() async {
    await SocketService.disconnect();
    _isConnected = false;
    notifyListeners();
  }

  void _onDisconnected() {
    _isConnected = false;
    Logger.log("Peer disconnected");
    notifyListeners();
  }

  @override
  void dispose() {
    closeConnection();
    _messageStream.close();
    super.dispose();
  }
}
