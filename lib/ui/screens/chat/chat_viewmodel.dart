import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';
import '/core/services/socket_service.dart';
import '/core/utils/logger.dart';

class ChatViewModel extends BaseViewModel {
  final List<Map<String, dynamic>> messages = [];
  bool _isConnected = false;
  bool get isConnected => _isConnected;

  late String _peerIp;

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

    messages.add(message);
    notifyListeners();

    SocketService.sendMessage({
      'sender': 'peer',
      'text': text,
    });

    Logger.log("Message sent: $text");
  }

  void _onMessageReceived(Map<String, dynamic> msg) {
    Logger.log("Message received: $msg");
    messages.add({
      'sender': 'peer',
      'text': msg['text'] ?? '[Unknown message]',
      'timestamp': DateTime.now().toIso8601String(),
    });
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
    super.dispose();
  }
}
