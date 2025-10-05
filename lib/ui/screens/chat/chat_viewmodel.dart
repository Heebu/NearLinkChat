import 'dart:async';
import 'dart:io';

import 'package:stacked/stacked.dart';
import '../../../data/models/message_model.dart';
import '/core/services/socket_service.dart';
import '/core/utils/logger.dart';

class ChatViewModel extends BaseViewModel {
  bool _isConnected = false;
  bool get isConnected => _isConnected;
  String _localIp = "Fetching IP...";
  String get localIp => _localIp;
  late String _peerIp;

  final _messageStream = StreamController<MessageModel>.broadcast();
  Stream<MessageModel> get messages => _messageStream.stream;

  void handleIncomingMessage(MessageModel msg) {
    _messageStream.add(msg);
    print('[MessageViewModel] Message received: ${msg.content}');
  }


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

  // ---------------------------------------------------------
  // Connection Setup
  // ---------------------------------------------------------
  Future<void> connectToPeer(String peerIp) async {
    _peerIp = peerIp;
    Logger.log("Attempting connection to $_peerIp...");
    _fetchLocalIp();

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
    MessageModel messageModel = MessageModel(
        senderId: _localIp, senderName: _localIp, content: text, timestamp: DateTime.now());

    _messageStream.add(messageModel);
    notifyListeners();

    SocketService.sendMessage({
      'sender': _localIp,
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
