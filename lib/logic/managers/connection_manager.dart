import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:wifi_iot/wifi_iot.dart';

import '../../core/services/cloud_chat_service.dart';
import '../../core/services/socket_service.dart';
import '../../core/services/wifi_p2p_service.dart';
import '/core/utils/logger.dart';

enum ConnectionMode { online, local, none }

typedef StatusCallback = void Function(String status);
typedef MessageCallback = void Function(String message);

class ConnectionManager {
  static ConnectionMode _currentMode = ConnectionMode.none;
  static ConnectionMode get currentMode => _currentMode;
  // static Future<void> startVoiceSession();
  // static Future<void> sendVoiceFrame(Uint8List frame);

  static StatusCallback? onStatusChanged;
  static MessageCallback? onMessageReceived;

  static bool _isHosting = false;

  /// Initialize all the core services (called once in main.dart)
  static Future<void> initialize() async {
    Logger.log("Initializing ConnectionManager...");

    await Future.wait([
      CloudChatService.initialize(),
      WifiP2PService.initialize(),
    ]);

    Logger.log("ConnectionManager initialized successfully.");
  }

  /// Detect current connection mode
  static Future<ConnectionMode> detectMode() async {
    Logger.log("Detecting connection mode...");

    if (await _checkInternet()) {
      _currentMode = ConnectionMode.online;
      Logger.log("Mode: ONLINE");
    } else if (await _checkLocalNetwork()) {
      _currentMode = ConnectionMode.local;
      Logger.log("Mode: LOCAL");
    } else {
      _currentMode = ConnectionMode.none;
      Logger.log("Mode: NONE");
    }

    onStatusChanged?.call("Mode: $_currentMode");
    return _currentMode;
  }

  /// --- CONNECTION LOGIC BELOW ---

  static Future<void> startServer() async {
    try {
      // await SocketService.startServer(onMessage: (msg) {
      //   onMessageReceived?.call(msg['message']);
      // });
      await SocketService().startServer();
      _isHosting = true;
      _currentMode = ConnectionMode.local;
      onStatusChanged?.call("Hosting local session...");
    } catch (e) {
      Logger.log("Failed to start server: $e");
      onStatusChanged?.call("Error starting server: $e");
    }
  }

  static Future<void> connectToServer(String hostIP) async {
    try {
      await SocketService().connectToHost(hostIP);
      _isHosting = false;
      _currentMode = ConnectionMode.local;
      onStatusChanged?.call("Connected to $hostIP");
    } catch (e) {
      Logger.log("Failed to connect to server: $e");
      onStatusChanged?.call("Connection failed: $e");
    }
  }

  static Future<void> sendMessage(String message) async {
    final payload = {'type': 'chat', 'text': message};
    if (_currentMode == ConnectionMode.local) {
      await SocketService.sendMessage(payload);
    } else if (_currentMode == ConnectionMode.online) {
      CloudChatService.sendMessage(message: message);
    } else {
      Logger.log("No active connection to send message.");
    }
  }

  static Future<void> disconnect() async {
    try {
      if (_currentMode == ConnectionMode.local) {
        await SocketService.disconnect();
      }
      _isHosting = false;
      _currentMode = ConnectionMode.none;
      onStatusChanged?.call("Disconnected");
    } catch (e) {
      Logger.log("Error during disconnect: $e");
      onStatusChanged?.call("Disconnect error: $e");
    }
  }

  static bool get isHosting => _isHosting;

  /// --- NETWORK CHECKS ---

  static Future<bool> _checkInternet() async {
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      if (connectivityResult.contains(ConnectivityResult.none)) return false;

      final result = await InternetAddress.lookup(
        'google.com',
      ).timeout(const Duration(seconds: 3));
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } catch (e) {
      Logger.log("Internet check failed: $e");
      return false;
    }
  }

  static Future<bool> _checkLocalNetwork() async {
    try {
      // Check for generic connectivity first (Emulator often appears as Ethernet)
      final connectivityResult = await Connectivity().checkConnectivity();
      if (connectivityResult.contains(ConnectivityResult.wifi) ||
          connectivityResult.contains(ConnectivityResult.ethernet)) {
        return true;
      }

      // Fallback: Check strictly for WiFi if prior check failed but plugin is available
      try {
        bool wifiEnabled = await WiFiForIoTPlugin.isEnabled();
        if (wifiEnabled) return true;
      } catch (_) {
        // Plugin might fail on emulator/no-wifi devices, ignore.
      }

      final peersAvailable = await WifiP2PService.hasConnectedPeers();
      if (peersAvailable) return true;

      final socketActive = SocketService.isConnected;
      return socketActive;
    } catch (e) {
      Logger.log("Local network check failed: $e");
      return false;
    }
  }

  static void setMode(ConnectionMode mode) {
    _currentMode = mode;
    Logger.log("Mode manually set to: $_currentMode");
    onStatusChanged?.call("Mode manually set to: $mode");
  }
}
