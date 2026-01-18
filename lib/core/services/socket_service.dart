import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import '../../data/models/message_model.dart';
import '../../data/sources/local_data-source.dart';
import '/core/utils/logger.dart';

typedef MessageHandler = void Function(Map<String, dynamic> message);
typedef ConnectionHandler = void Function(String peerAddress);
typedef ErrorHandler = void Function(Object error);
typedef OnMessageHandler = void Function(Map<String, dynamic> msg);
typedef SocketEventHandler = void Function();
typedef DisconnectHandler = void Function();

/// Socket service for LAN-based peer-to-peer chat and signaling.
/// Supports text, signaling, and UDP voice streaming.
/// Works over Wi-Fi without internet access.
class SocketService {
  static const int tcpPort = 5050;
  static const int udpPort = 5051;
  final _connectionController = StreamController<String>.broadcast();
  Stream<String> get connectionStream => _connectionController.stream;
  static OnMessageHandler? _onMessageHandler;
  static ConnectionHandler? _onPeerConnected;
  static ConnectionHandler? _onPeerDisconnected;
  static ErrorHandler? _onError;
  static DisconnectHandler? _onDisconnected;
  static ConnectionHandler? _onClientConnected;
  static ServerSocket? _server;
  static Socket? _clientSocket;
  static final List<Socket> _clients = [];
  static RawDatagramSocket? _udpSocket;
  void Function()? onCallReceived;
  void Function()? onCallAccepted;
  void Function()? onCallEnded;
  final _discoveredPeersController =
      StreamController<Map<String, String>>.broadcast();
  Stream<Map<String, String>> get discoveredPeersStream =>
      _discoveredPeersController.stream;

  final _messageStreamController = StreamController<MessageModel>.broadcast();
  Stream<MessageModel> get messageStream => _messageStreamController.stream;

  final _callStreamController =
      StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get callStream => _callStreamController.stream;

  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;
  SocketService._internal();
  Socket? _socket;
  bool _initialized = false;
  // removed _viewModel

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  Timer? _discoveryTimer;
  String deviceName = "Unknown Device";

  Future<void> loadProfile() async {
    final LocalDataSource dataSource = LocalDataSource();
    final name = await dataSource.getUserName();
    if (name != null && name.isNotEmpty) {
      deviceName = name;
      Logger.log("👤 Loaded profile name: $deviceName");
    }
  }

  void sendCallRequest(String peerIp) {
    sendMessage({'type': 'call_request', 'to': peerIp});
  }

  void acceptCall() {
    sendMessage({'type': 'call_accept'});
    onCallAccepted?.call();
  }

  void rejectCall() {
    sendMessage({'type': 'call_reject'});
  }

  void endCall() {
    sendMessage({'type': 'call_end'});
    onCallEnded?.call();
  }

  static String? _hostIP;

  /// Whether this device is acting as the host
  static bool get isHost => _server != null;

  /// Whether connected to any peer(s)
  static bool get isConnected => _clients.isNotEmpty || _clientSocket != null;

  /// Return current host IP (if known)
  static String? get hostIP => _hostIP;

  // ---------------------------------------------------------------------------
  // Initialization
  // ---------------------------------------------------------------------------

  static Future<void> initializeServer({int port = tcpPort}) async {
    try {
      _server = await ServerSocket.bind(InternetAddress.anyIPv4, port);
      _server!.listen((client) {
        Logger.log("New peer connected: ${client.remoteAddress.address}");
        _clients.add(client);
        _handleIncomingData2(client);
      });
      Logger.log("Socket server started on port $port.");
    } catch (e) {
      Logger.log("SocketService server init error: $e");
      _onError?.call(e);
    }
  }

  static void _handleIncomingData2(Socket client) {
    final addr = client.remoteAddress.address;
    final buffer = StringBuffer();

    client.listen(
      (data) {
        buffer.write(utf8.decode(data));

        // Handle multi-packet messages separated by '\n'
        while (buffer.toString().contains('\n')) {
          final parts = buffer.toString().split('\n');
          for (int i = 0; i < parts.length - 1; i++) {
            final raw = parts[i].trim();
            if (raw.isEmpty) continue;

            try {
              final msg = jsonDecode(raw);
              if (msg is Map<String, dynamic>) {
                _onMessageHandler?.call(msg);

                if (_instance._isServiceMode) {
                  if (msg['type'] == 'message') {
                    FlutterBackgroundService().invoke('incoming_message', msg);
                    _instance._showNotification(
                      msg['senderName'] ?? 'Unknown',
                      msg['content'] ?? 'New Message',
                    );
                  } else if (msg['type'] == 'call') {
                    FlutterBackgroundService().invoke('incoming_call', msg);
                    _instance._showNotification(
                      'Incoming Call',
                      'From ${msg['from'] ?? 'Unknown'}',
                    );
                  }
                }
              } else {
                _onMessageHandler?.call({'type': 'raw', 'data': raw});
              }
            } catch (_) {
              _onMessageHandler?.call({'type': 'raw', 'data': raw});
            }

            // Re-broadcast to others if host
            if (isHost) {
              for (final other in _clients) {
                if (other != client) {
                  other.write(raw + "\n");
                }
              }
            }
          }
          buffer.clear();
          buffer.write(parts.last);
        }
      },
      onError: (err) {
        Logger.log("⚠️ Socket error from $addr: $err");
        _onError?.call(err);
        _clients.remove(client);
        client.destroy();
        _onPeerDisconnected?.call(addr);
      },
      onDone: () {
        Logger.log("🔌 Disconnected: $addr");
        _clients.remove(client);
        _onPeerDisconnected?.call(addr);
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Server Mode
  // ---------------------------------------------------------------------------

  Future<void> startServer() async {
    if (!_isServiceMode) {
      // In UI Mode, server logic runs in background.
      _connectionController.add('host_started');
      return;
    }

    try {
      _server = await ServerSocket.bind(InternetAddress.anyIPv4, tcpPort);
      Logger.log("📡 Server started at ${_server!.address.address}:$tcpPort");
      _hostIP = _server!.address.address;

      _server!.listen((client) {
        final addr = client.remoteAddress.address;
        Logger.log("👥 Peer connected: $addr");
        _clients.add(client);
        _onPeerConnected?.call(addr);
        _handleIncomingData2(client);
      });

      _connectionController.add('host_started');
    } catch (e) {
      Logger.log("❌ Server start error: $e");
      _onError?.call(e);
    }
  }

  /// Register callback for incoming messages
  static void setOnMessageHandler(OnMessageHandler handler) {
    _onMessageHandler = handler;
    Logger.log("✅ SocketService message handler registered.");
  }

  /// Register callback for disconnect event
  static void setOnDisconnectHandler(DisconnectHandler handler) {
    _onDisconnected = handler;
    Logger.log("✅ SocketService disconnect handler registered.");
  }

  /// Register callback for connect event
  static void setOnConnectHandler(ConnectionHandler handler) {
    _onClientConnected = handler;
    Logger.log("✅ SocketService connect handler registered.");
  }

  /// Returns true if socket server is running or connected
  static bool get isActive => isHost || isConnected;

  static Future<void> safeShutdown() async {
    try {
      await stopServer();
      await disconnect();
      Logger.log("🧹 Safe shutdown complete.");
    } catch (e) {
      Logger.log("❌ Safe shutdown error: $e");
    }
  }

  // ---------------------------------------------------------------------------
  // Client Mode
  // ---------------------------------------------------------------------------

  Future<void> connectToHost(String hostIp, {int port = tcpPort}) async {
    if (!_isServiceMode) {
      FlutterBackgroundService().invoke('connect_to_host', {
        'ip': hostIp,
        'port': port,
      });
      return;
    }

    try {
      Logger.log("🔌 Attempting to connect to $hostIp:$port...");
      _clientSocket = await Socket.connect(
        hostIp,
        port,
        timeout: const Duration(seconds: 5),
      );

      _hostIP = hostIp;
      Logger.log("✅ Connected to $hostIp");
      _onClientConnected?.call(hostIp);
      _connectionController.add('connected');
      _handleIncomingData2(_clientSocket!);
    } catch (e) {
      Logger.log("❌ Connection error: $e");
      _onError?.call(e);
      _connectionController.add('connect_failed');
    }
  }

  // ---------------------------------------------------------------------------
  // Messaging (TCP)
  // ---------------------------------------------------------------------------

  static Future<void> sendMessage(Map<String, dynamic> payload) async {
    if (!_instance._isServiceMode) {
      FlutterBackgroundService().invoke('send_message', payload);
      return;
    }

    final data = jsonEncode(payload) + "\n";
    try {
      if (isHost) {
        for (final client in _clients) {
          client.write(data);
        }
      } else {
        _clientSocket?.write(data);
      }
      Logger.log("📤 Sent message: $payload");
    } catch (e) {
      Logger.log("❌ Send error: $e");
      _onError?.call(e);
    }
  }

  /// Send a signaling message (string or JSON)
  static void sendSignalingMessage(dynamic payload) {
    try {
      final jsonPayload = payload is String
          ? jsonDecode(payload)
          : payload as Map<String, dynamic>;
      sendMessage(jsonPayload);
      Logger.log("📡 Signaling message sent: $jsonPayload");
    } catch (e) {
      Logger.log("❌ Signaling send error: $e");
      _onError?.call(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Voice Data (UDP)
  // ---------------------------------------------------------------------------

  static Future<void> startUDP() async {
    try {
      _udpSocket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        udpPort,
      );
      Logger.log("🎧 UDP socket bound on port $udpPort");

      _udpSocket!.listen((RawSocketEvent event) {
        if (event == RawSocketEvent.read) {
          final dg = _udpSocket!.receive();
          if (dg != null) {
            // Future: handle audio stream packets here
          }
        }
      });
    } catch (e) {
      Logger.log("❌ UDP setup error: $e");
      _onError?.call(e);
    }
  }

  static void sendUDP(List<int> data, InternetAddress target) {
    if (_udpSocket == null) return;
    _udpSocket!.send(data, target, udpPort);
  }

  // ---------------------------------------------------------------------------
  // Internal: Data Handling
  // ---------------------------------------------------------------------------

  // ---------------------------------------------------------------------------
  // Discovery (UDP Broadcast)
  // ---------------------------------------------------------------------------

  void startDiscovery() async {
    if (!_instance._isServiceMode) {
      FlutterBackgroundService().invoke('start_discovery');
      return;
    }

    try {
      // Ensure UDP is running
      _udpSocket ??= await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        udpPort,
      );
      _udpSocket!.broadcastEnabled = true;

      Logger.log("📡 Discovery started on UDP port $udpPort");

      // Listen for other peers' broadcasts
      _udpSocket!.listen((event) {
        if (event == RawSocketEvent.read) {
          final dg = _udpSocket!.receive();
          if (dg == null) return;
          try {
            final msg = jsonDecode(utf8.decode(dg.data));
            if (msg["type"] == "discovery") {
              final senderIp = msg["ip"];
              if (senderIp != hostIP) {
                final peer = {"ip": senderIp, "name": msg["name"] ?? "Unknown"};
                // If service mode, broadcast to UI
                if (_instance._isServiceMode) {
                  FlutterBackgroundService().invoke('discovery_update', peer);
                }
                _discoveredPeersController.add(Map<String, String>.from(peer));
              }
            }
          } catch (_) {}
        }
      });

      // Broadcast our presence every 3 seconds
      _discoveryTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
        final localIp = await _getLocalIp(); // Await result here
        final payload = jsonEncode({
          "type": "discovery",
          "name": deviceName,
          "ip": localIp ?? "0.0.0.0",
          "time": DateTime.now().toIso8601String(),
        });

        _udpSocket!.send(
          utf8.encode(payload),
          InternetAddress("255.255.255.255"), // broadcast to all on LAN
          udpPort,
        );
      });
    } catch (e) {
      Logger.log("❌ Discovery error: $e");
    }
  }

  void stopDiscovery() {
    if (!_instance._isServiceMode) {
      FlutterBackgroundService().invoke('stop_discovery');
      return;
    }

    _discoveryTimer?.cancel();
    _discoveryTimer = null;
    Logger.log("🛑 Discovery stopped.");
  }

  // Helper to get local IP (optional improvement)
  Future<String?> _getLocalIp() async {
    final interfaces = NetworkInterface.list(type: InternetAddressType.IPv4);
    for (final iface in await interfaces) {
      for (final addr in iface.addresses) {
        if (!addr.isLoopback) return addr.address;
      }
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Teardown
  // ---------------------------------------------------------------------------
  void disconnectConnection() async {
    await disconnect();
    _connectionController.add('disconnected');
    Logger.log("🔌 Disconnected from peer.");
  }

  static Future<void> disconnect() async {
    try {
      _clientSocket?.destroy();
      _clientSocket = null;

      for (final c in _clients) {
        c.destroy();
      }
      _clients.clear();

      Logger.log("🛑 All TCP connections closed.");
      _onDisconnected?.call();
    } catch (e) {
      Logger.log("❌ Disconnect error: $e");
      _onError?.call(e);
    }
  }

  bool _isServiceMode = false;

  Future<void> init({bool isServiceMode = false}) async {
    if (_initialized) return;
    _initialized = true;
    _isServiceMode = isServiceMode;

    if (_isServiceMode) {
      // BACKGROUND MODE
      await loadProfile();

      // Notifications
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: android);
      await _notifications.initialize(initSettings);

      // Start Server (Bind Port)
      await startServer();

      // Setup UI -> Background Listeners
      final service = FlutterBackgroundService();
      service.on('send_message').listen((event) {
        if (event != null) sendMessage(event);
      });
      service.on('start_discovery').listen((_) => startDiscovery());
      service.on('stop_discovery').listen((_) => stopDiscovery());
    } else {
      // UI MODE (Proxy)
      // Listen to Background -> UI Events
      final service = FlutterBackgroundService();

      service.on('incoming_message').listen((event) {
        if (event != null) {
          final msg = MessageModel.fromJson(event);
          _messageStreamController.add(msg);
        }
      });

      service.on('incoming_call').listen((event) {
        if (event != null) {
          _callStreamController.add(event);
        }
      });

      service.on('discovery_update').listen((event) {
        if (event != null) {
          _discoveredPeersController.add(Map<String, String>.from(event));
        }
      });
    }
  }

  Future<void> _showNotification(String title, String body) async {
    const android = AndroidNotificationDetails(
      'nearlink_channel',
      'NearLink Alerts',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );
    const details = NotificationDetails(android: android);
    await _notifications.show(0, title, body, details);
  }

  void send(Map<String, dynamic> data) {
    if (_socket != null) {
      _socket!.write(jsonEncode(data));
    }
  }

  static Future<void> stopServer() async {
    await disconnect();
    await _server?.close();
    _server = null;
    Logger.log("🛑 Server stopped.");
  }

  static Future<void> shutdownUDP() async {
    _udpSocket?.close();
    _udpSocket = null;
    Logger.log("🎙️ UDP socket closed.");
  }

  static Future<void> dispose() async {
    try {
      await disconnect();
      await shutdownUDP();
      await _server?.close();
      _server = null;
      _onMessageHandler = null;
      _onDisconnected = null;
      _onPeerConnected = null;
      _onPeerDisconnected = null;
      _onError = null;

      Logger.log("🧹 SocketService disposed safely.");
    } catch (e) {
      Logger.log("❌ Error disposing SocketService: $e");
    }
  }
}
