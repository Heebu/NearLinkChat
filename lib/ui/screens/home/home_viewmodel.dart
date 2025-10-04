import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

import '../../../logic/managers/connection_manager.dart';
import '../../../core/utils/logger.dart';

class HomeViewModel extends BaseViewModel {
  bool _isConnected = false;
  bool _isHosting = false;
  String _connectionStatus = 'Not connected';

  bool get isConnected => _isConnected;
  bool get isHosting => _isHosting;
  String get connectionStatus => _connectionStatus;

  HomeViewModel() {
    _initialize();
  }

  /// Initialize connection manager and listen to updates
  Future<void> _initialize() async {
    Logger.log("HomeViewModel: Initializing...");
    await ConnectionManager.initialize();

    ConnectionManager.onStatusChanged = (status) {
      _connectionStatus = status;
      notifyListeners();
    };

    ConnectionManager.onMessageReceived = (msg) {
      Logger.log("Message received at HomeViewModel: $msg");
      // you can handle signaling or simple messages here
    };

    await ConnectionManager.detectMode();
    _updateStatus();
  }

  void _updateStatus() {
    _isConnected = ConnectionManager.currentMode != ConnectionMode.none;
    _isHosting = ConnectionManager.isHosting;
    notifyListeners();
  }

  /// Start hosting a socket server
  Future<void> startHosting() async {
    setBusy(true);
    try {
      await ConnectionManager.startServer();
      _connectionStatus = "Hosting session...";
      _isHosting = true;
      _isConnected = true;
    } catch (e) {
      Logger.log("Error starting host: $e");
      _connectionStatus = "Error: $e";
    }
    setBusy(false);
    notifyListeners();
  }

  /// Connect to another peer using IP
  Future<void> connectToPeer(String hostIP) async {
    setBusy(true);
    try {
      await ConnectionManager.connectToServer(hostIP);
      _connectionStatus = "Connected to $hostIP";
      _isConnected = true;
    } catch (e) {
      Logger.log("Error connecting to peer: $e");
      _connectionStatus = "Error: $e";
    }
    setBusy(false);
    notifyListeners();
  }

  /// Navigate to chat screen
  void goToChat(BuildContext context) {
    Navigator.of(context).pushNamed('/chat');
  }

  /// Navigate to voice call screen
  void startVoiceCall(BuildContext context) {
    Navigator.of(context).pushNamed('/voiceCall');
  }

  /// Disconnect
  Future<void> disconnect() async {
    await ConnectionManager.disconnect();
    _connectionStatus = "Disconnected";
    _isConnected = false;
    _isHosting = false;
    notifyListeners();
  }
}
