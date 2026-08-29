import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:wifi_iot/wifi_iot.dart';

import '../../core/services/socket_service.dart';
import '../../core/services/wifi_p2p_service.dart';
import '../../data/models/message_model.dart';
import '../../data/sources/local_data_source.dart';
import '/core/utils/logger.dart';

enum ConnectionMode { local, none }

typedef StatusCallback = void Function(String status);
typedef MessageCallback = void Function(String message);

class ConnectionManager {
  static ConnectionMode _currentMode = ConnectionMode.none;
  static ConnectionMode get currentMode => _currentMode;

  static StatusCallback? onStatusChanged;
  static MessageCallback? onMessageReceived;

  static bool _isHosting = false;

  /// Initialize all the core services (called once in main.dart)
  static Future<void> initialize() async {
    Logger.log("Initializing ConnectionManager...");

    await WifiP2PService.initialize();

    Logger.log("ConnectionManager initialized successfully.");
  }

  /// Detect current connection mode
  static Future<ConnectionMode> detectMode() async {
    Logger.log("Detecting connection mode...");

    if (await _checkLocalNetwork()) {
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
    if (_currentMode == ConnectionMode.local) {
      // Build a proper MessageModel with correct type and keys
      final localIp = await _getLocalIp();
      final userName = await LocalDataSource().getUserName() ?? 'Unknown';
      final payload = MessageModel(
        id: DateTime.now().millisecondsSinceEpoch.toString() + (localIp ?? 'unknown').hashCode.toString(),
        senderId: localIp ?? '',
        senderName: userName,
        content: message,
        timestamp: DateTime.now(),
      ).toJson();
      await SocketService.sendMessage(payload);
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

  static Future<String?> _getLocalIp() async {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
    );

    // Pass 1: Strict Wi-Fi interface names
    for (final iface in interfaces) {
      final name = iface.name.toLowerCase();
      if (name.startsWith('wlan') || name.startsWith('wifi') || name.startsWith('ap') || name.startsWith('swlan')) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback) return addr.address;
        }
      }
    }

    // Pass 2: Any private IP (192.168, 172.16-31, 10.x) on non-cellular interfaces
    for (final iface in interfaces) {
      final name = iface.name.toLowerCase();
      final isCellular = name.contains('rmnet') || name.contains('ccmni') || name.contains('pdp') || name.contains('wwan') || name.contains('cellular');
      
      if (!isCellular) {
        for (final addr in iface.addresses) {
          if (addr.address.startsWith('192.168.')) return addr.address;
        }
        for (final addr in iface.addresses) {
          if (addr.address.startsWith('172.')) return addr.address;
        }
        for (final addr in iface.addresses) {
          if (addr.address.startsWith('10.')) return addr.address;
        }
      }
    }
    
    // Pass 3: Any non-loopback IPv4 on non-cellular interfaces
    for (final iface in interfaces) {
      final name = iface.name.toLowerCase();
      final isCellular = name.contains('rmnet') || name.contains('ccmni') || name.contains('pdp') || name.contains('wwan') || name.contains('cellular');
      
      if (!isCellular) {
        for (final addr in iface.addresses) {
           if (!addr.isLoopback) return addr.address;
        }
      }
    }

    // Last resort: any non-loopback IPv4
    for (final iface in interfaces) {
      for (final addr in iface.addresses) {
        if (!addr.isLoopback) return addr.address;
      }
    }
    return null;
  }

  static void setMode(ConnectionMode mode) {
    _currentMode = mode;
    Logger.log("Mode manually set to: $_currentMode");
    onStatusChanged?.call("Mode manually set to: $mode");
  }
}
