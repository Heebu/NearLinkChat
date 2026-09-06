import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:path/path.dart' as p;
import '../../data/models/message_model.dart';
import '../../data/sources/local_data_source.dart';
import 'file_server_service.dart';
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
  static const int udpDiscoveryPort = 5052; // Separate port for discovery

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
  static final Map<String, String> _connectedPeerNames = {}; // IP -> Name
  Map<String, String> _uiConnectedPeers = {};

  /// Returns a map of connected peers (IP -> Name).
  /// In UI mode, reads from the mirrored state sent by the background service.
  static Map<String, String> get connectedPeers {
    if (!_instance._isServiceMode) return _instance._uiConnectedPeers;
    final Map<String, String> peers = {};
    for (var c in _clients) {
      peers[c.remoteAddress.address] = _connectedPeerNames[c.remoteAddress.address] ?? 'Unknown';
    }
    if (_clientSocket != null) {
      peers[_clientSocket!.remoteAddress.address] = _connectedPeerNames[_clientSocket!.remoteAddress.address] ?? 'Unknown';
    }
    return peers;
  }

  static RawDatagramSocket? _udpSocket;
  static RawDatagramSocket? _discoverySocket; // Separate socket for discovery

  void Function()? onCallReceived;
  void Function()? onCallAccepted;
  void Function()? onCallEnded;

  final _discoveredPeersController =
      StreamController<Map<String, String>>.broadcast();
  Stream<Map<String, String>> get discoveredPeersStream =>
      _discoveredPeersController.stream;

  final StreamController<Map<String, dynamic>> _rawMessageStreamController = StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<MessageModel> _messageStreamController = StreamController<MessageModel>.broadcast();
  final StreamController<Map<String, dynamic>> _callStreamController = StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _messageStatusStreamController = StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _typingStreamController = StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _groupManagementStreamController = StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _profileSyncStreamController = StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get rawMessageStream => _rawMessageStreamController.stream;
  Stream<MessageModel> get messageStream => _messageStreamController.stream;
  Stream<Map<String, dynamic>> get callStream => _callStreamController.stream;
  Stream<Map<String, dynamic>> get messageStatusStream => _messageStatusStreamController.stream;
  Stream<Map<String, dynamic>> get typingStream => _typingStreamController.stream;
  Stream<Map<String, dynamic>> get groupManagementStream => _groupManagementStreamController.stream;
  Stream<Map<String, dynamic>> get profileSyncStream => _profileSyncStreamController.stream;

  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;
  SocketService._internal();

  bool _initialized = false;

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  Timer? _discoveryTimer;
  String deviceName = "Unknown Device";
  String? deviceAvatarPath;
  String? deviceAvatarServedName;

  final StreamController<Map<String, dynamic>> _profileUpdateController =
      StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get profileUpdateStream =>
      _profileUpdateController.stream;

  // UI-side state mirrors (only meaningful in UI mode)
  bool _uiIsConnected = false;
  bool _uiIsHost = false;
  String? _uiLastPeer;
  String? _cachedLocalIp; // Cached local IP for self-discovery filtering

  Future<void> loadProfile() async {
    final LocalDataSource dataSource = LocalDataSource();
    final name = await dataSource.getUserName();
    if (name != null && name.isNotEmpty) {
      deviceName = name;
      Logger.log("👤 Loaded profile name: $deviceName");
    }
    final avatar = await dataSource.getProfileImage();
    if (avatar != null && avatar.isNotEmpty && File(avatar).existsSync()) {
      deviceAvatarPath = avatar;
      try {
        deviceAvatarServedName = await FileServerService.prepareFileForSending(avatar);
      } catch (e) {
        Logger.log("Error preparing avatar for serving: $e");
      }
    } else {
      deviceAvatarPath = null;
      deviceAvatarServedName = null;
    }
  }

  Future<void> broadcastProfileUpdate() async {
    await loadProfile();
    final localIp = _cachedLocalIp ?? await getLocalIp();
    if (localIp == null) return;

    // 1. Notify local UI immediately
    _profileUpdateController.add({
      'ip': localIp,
      'name': deviceName,
      'avatar': deviceAvatarPath,
      'isSelf': true,
    });

    if (!_isServiceMode) {
      _instance._invokeEvent('broadcast_profile_update');
    }

    final payload = {
      "type": "profile_update",
      "name": deviceName,
      "ip": localIp,
      "avatar": deviceAvatarServedName,
      "time": DateTime.now().toIso8601String(),
    };

    // 2. Broadcast via UDP to entire subnet
    final rawJson = jsonEncode(payload);
    final data = utf8.encode(rawJson);

    if (_discoverySocket != null) {
      final subnetBroadcast = _getSubnetBroadcast(localIp);
      if (subnetBroadcast != "255.255.255.255") {
        try {
          _discoverySocket!.send(data, InternetAddress(subnetBroadcast), udpDiscoveryPort);
        } catch (_) {}
      }
      try {
        _discoverySocket!.send(data, InternetAddress("255.255.255.255"), udpDiscoveryPort);
      } catch (_) {}
    }

    // 3. Send over active TCP connections
    sendMessage(payload);
  }

  Future<void> _handlePeerProfileReceived(String senderIp, String peerName, String? avatarName) async {
    String? localAvatarPath;
    if (avatarName != null && avatarName.isNotEmpty) {
      try {
        final attachDir = await FileServerService.getAttachmentsDirectory();
        final expectedPath = p.join(attachDir, avatarName);
        if (await File(expectedPath).exists()) {
          localAvatarPath = expectedPath;
        } else {
          localAvatarPath = await FileServerService.downloadFile(senderIp, avatarName);
        }
      } catch (e) {
        Logger.log("Error downloading peer avatar: $e");
      }
    }

    await LocalDataSource().savePeerProfile(senderIp, name: peerName, avatarPath: localAvatarPath ?? '');

    final peer = {
      "ip": senderIp,
      "name": peerName,
      if (localAvatarPath != null) "avatar": localAvatarPath,
    };

    if (_instance._isServiceMode) {
      _instance._invokeEvent('discovery_update', peer);
      _instance._invokeEvent('profile_update', {
        "ip": senderIp,
        "name": peerName,
        "avatarPath": localAvatarPath,
        "isSelf": false,
      });
    }
    _discoveredPeersController.add(Map<String, String>.from(peer));
    _profileUpdateController.add({
      "ip": senderIp,
      "name": peerName,
      "avatarPath": localAvatarPath,
      "isSelf": false,
    });
  }

  void sendCallRequest(String peerIp, {bool isVideo = false}) async {
    final localIp = await getLocalIp();
    sendMessage({
      'type': 'call',
      'isVideo': isVideo,
      'targetIp': peerIp,
      'fromIp': localIp ?? 'Unknown',
      'fromName': deviceName,
      'fromAvatar': deviceAvatarServedName,
      'callId': DateTime.now().millisecondsSinceEpoch.toString(),
    });
  }

  void acceptCall({bool isVideo = false}) {
    sendMessage({
      'type': 'call_accepted',
      'isVideo': isVideo,
    });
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

  /// Whether this device is acting as the host.
  /// In UI mode, reads from the mirrored state sent by the background service.
  static bool get isHost {
    if (!_instance._isServiceMode) return _instance._uiIsHost;
    return _server != null;
  }

  /// Whether connected to any peer(s).
  /// In UI mode, reads from the mirrored state sent by the background service.
  static bool get isConnected {
    if (!_instance._isServiceMode) return _instance._uiIsConnected;
    return _clients.isNotEmpty || _clientSocket != null;
  }

  static String? _lastConnectedPeer;

  /// Return current host IP (if known)
  static String? get hostIP => _hostIP;

  /// Returns the last connected peer's IP address.
  /// In UI mode, reads from the mirrored state sent by the background service.
  static String? get lastConnectedPeer {
    if (!_instance._isServiceMode) return _instance._uiLastPeer;
    return _lastConnectedPeer;
  }

  /// Cache of seen message hashes to prevent echo loops in mesh/dual connections
  static final Set<String> _seenMessages = {};

  /// IP of the peer currently being chatted with (to suppress duplicate in-app notifications)
  static String? currentChatPeerIp;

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

        while (buffer.toString().contains('\n')) {
          final parts = buffer.toString().split('\n');
          for (int i = 0; i < parts.length - 1; i++) {
            final raw = parts[i].trim();
            if (raw.isEmpty) continue;

            try {
              final msg = jsonDecode(raw);
              if (msg is Map<String, dynamic>) {
                // Prevent Echo Loops / Duplicates
                final msgId = "${msg['senderId'] ?? ''}_${msg['type']}_${msg['timestamp'] ?? ''}_${msg['content']?.hashCode ?? ''}";
                if (msgId.length > 10 && _seenMessages.contains(msgId)) {
                  continue; // Already processed this message!
                }
                _seenMessages.add(msgId);
                if (_seenMessages.length > 500) _seenMessages.clear(); // keep memory low

                // If it's a join or profile_update message, record the name and avatar
                if (msg['type'] == 'join' || msg['type'] == 'profile_update') {
                  final peerName = msg['name']?.toString() ?? 'Unknown';
                  _connectedPeerNames[addr] = peerName;
                  _instance._connectionController.add('peer_updated');
                  final senderIp = msg['fromIp']?.toString() ?? msg['ip']?.toString() ?? addr;
                  final avatarName = msg['avatar']?.toString();
                  _instance._handlePeerProfileReceived(senderIp, peerName, avatarName);

                  if (msg['type'] == 'join' && isHost) {
                    sendMessage({
                      'type': 'profile_update',
                      'name': _instance.deviceName,
                      'fromIp': _instance._cachedLocalIp,
                      'avatar': _instance.deviceAvatarServedName,
                    });
                  }
                }

                if (msg['type'] == 'call') {
                  final fromIp = msg['fromIp']?.toString() ?? addr;
                  final fromName = msg['fromName']?.toString();
                  final fromAvatar = msg['fromAvatar']?.toString();
                  if (fromName != null || fromAvatar != null) {
                    _instance._handlePeerProfileReceived(fromIp, fromName ?? '', fromAvatar);
                  }
                }

                _onMessageHandler?.call(msg);
                _instance._rawMessageStreamController.add(msg);

                if (_instance._isServiceMode) {
                  if (msg['type'] == 'message') {
                    _instance._invokeEvent('incoming_message', msg);
                    
                    // Automatically send a "delivered" receipt
                    if (msg['id'] != null && msg['senderId'] != null) {
                      sendMessage({
                        'type': 'message_delivered',
                        'id': msg['id'],
                        'recipientId': msg['senderId'],
                      });
                    }

                    _instance._showNotification(
                      msg['senderName'] ?? 'Unknown',
                      msg['content'] ?? 'New Message',
                    );
                  } else if (msg['type'] == 'message_delivered' || msg['type'] == 'message_read') {
                    _instance._invokeEvent('message_status', msg);
                  } else if (msg['type'] == 'typing') {
                    _instance._invokeEvent('typing', msg);
                  } else if (msg['type'] == 'group_create' || 
                             msg['type'] == 'group_update' || 
                             msg['type'] == 'group_delete' || 
                             msg['type'] == 'group_member_add' || 
                             msg['type'] == 'group_member_remove') {
                    _instance._invokeEvent('group_management', msg);
                  } else if (msg['type'] == 'profile_sync') {
                    _instance._invokeEvent('profile_sync', msg);
                  } else if (msg['type'] == 'call' || 
                             msg['type'] == 'call_accepted' ||
                             msg['type'] == 'offer' || 
                             msg['type'] == 'answer' || 
                             msg['type'] == 'candidate' || 
                             msg['type'] == 'hangup' ||
                             msg['type'] == 'call_reject' ||
                             msg['type'] == 'call_end') {
                    _instance._invokeEvent('incoming_call', msg);
                    if (msg['type'] == 'call') {
                      final isVideo = msg['isVideo'] == true;
                      _instance._showNotification(
                        isVideo ? 'Incoming Video Call' : 'Incoming Call',
                        'From ${msg['fromName'] ?? msg['fromIp'] ?? 'Unknown'}',
                      );
                    }
                  }
                }
              } else {
                _onMessageHandler?.call({'type': 'raw', 'data': raw});
              }
            } catch (_) {
              _onMessageHandler?.call({'type': 'raw', 'data': raw});
            }

            // Re-broadcast to others in our mesh
            for (final other in _clients) {
              if (other != client) {
                other.write('$raw\n');
              }
            }
            if (_clientSocket != null && _clientSocket != client) {
              _clientSocket!.write('$raw\n');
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
        _instance._broadcastStateUpdate();
      },
      onDone: () {
        Logger.log("🔌 Disconnected: $addr");
        _clients.remove(client);
        _onPeerDisconnected?.call(addr);
        _instance._broadcastStateUpdate();
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Server Mode
  // ---------------------------------------------------------------------------

  Future<void> startServer() async {
    if (!_isServiceMode) {
      // In UI Mode, delegate to background service
      _instance._invokeEvent('start_server');
      return;
    }

    try {
      if (_server != null) {
        Logger.log("📡 Server already running.");
        _broadcastStateUpdate();
        return;
      }
      _server = await ServerSocket.bind(InternetAddress.anyIPv4, tcpPort);
      _hostIP = await getLocalIp(); // Use actual IP, not 0.0.0.0
      Logger.log("📡 Server started at $_hostIP:$tcpPort");

      _server!.listen((client) {
        final addr = client.remoteAddress.address;
        Logger.log("👥 Peer connected: $addr");
        _lastConnectedPeer = addr;
        _clients.add(client);
        _onPeerConnected?.call(addr);
        _connectionController.add('connected');
        _handleIncomingData2(client);
        _broadcastStateUpdate();
      });

      _connectionController.add('host_started');
      _broadcastStateUpdate();
    } catch (e) {
      Logger.log("❌ Server start error: $e");
      _onError?.call(e);
    }
  }

  /// Broadcast current connection state from background isolate to UI isolate.
  void _broadcastStateUpdate() {
    if (!_isServiceMode) return;
    _instance._invokeEvent('state_update', {
      'isHost': _server != null,
      'isConnected': _clients.isNotEmpty || _clientSocket != null,
      'lastPeer': _lastConnectedPeer,
      'connectedPeers': connectedPeers,
    });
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
      _instance._invokeEvent('connect_to_host', {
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
      _lastConnectedPeer = hostIp;
      Logger.log("✅ Connected to $hostIp");
      
      // Send a join message immediately after connecting
      sendMessage({'type': 'join', 'name': deviceName, 'avatar': deviceAvatarServedName, 'fromIp': _cachedLocalIp});

      _onClientConnected?.call(hostIp);
      _connectionController.add('connected');
      _handleIncomingData2(_clientSocket!);

      // Notify UI of success
      _instance._invokeEvent('connection_result', {
        'status': 'connected',
        'ip': hostIp,
      });
      _broadcastStateUpdate();
    } catch (e) {
      Logger.log("❌ Connection error: $e");
      _onError?.call(e);
      _connectionController.add('connect_failed');

      // Notify UI of failure
      _instance._invokeEvent('connection_result', {
        'status': 'failed',
        'ip': hostIp,
        'error': e.toString(),
      });
    }
  }

  // ---------------------------------------------------------------------------
  // Messaging (TCP)
  // ---------------------------------------------------------------------------

  static Future<void> sendMessage(Map<String, dynamic> payload) async {
    // Ensure every message has a unique identity for echo prevention
    payload['senderId'] ??= await _instance.getLocalIp() ?? 'unknown';
    payload['timestamp'] ??= DateTime.now().millisecondsSinceEpoch.toString();
    
    if (!_instance._isServiceMode) {
      _instance._invokeEvent('send_message', payload);
      return;
    }

    final data = '${jsonEncode(payload)}\n';
    try {
      // Remember we sent this so we don't echo it if it bounces back
      final msgId = "${payload['senderId'] ?? ''}_${payload['type']}_${payload['timestamp'] ?? ''}_${payload['content']?.hashCode ?? ''}";
      if (msgId.length > 10) _seenMessages.add(msgId);

      // Send to all connected sockets
      final Set<Socket> sentSockets = {};
      for (final client in _clients) {
        client.write(data);
        sentSockets.add(client);
      }
      if (_clientSocket != null && !sentSockets.contains(_clientSocket)) {
        _clientSocket!.write(data);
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
  // Voice Data (UDP) — uses udpPort (5051)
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
  // Discovery (UDP Broadcast) — uses separate udpDiscoveryPort (5052)
  // ---------------------------------------------------------------------------

  static const MethodChannel _networkChannel = MethodChannel('com.example.near_link/network');

  /// Acquires Android WifiManager.MulticastLock so the Wi-Fi chip does not filter incoming UDP broadcasts
  static Future<void> acquireMulticastLock() async {
    if (Platform.isAndroid) {
      try {
        await _networkChannel.invokeMethod('acquireMulticastLock');
        Logger.log("📶 Android MulticastLock acquired");
      } catch (e) {
        Logger.log("⚠️ Could not acquire MulticastLock: $e");
      }
    }
  }

  void startDiscovery() async {
    if (!_instance._isServiceMode) {
      _instance._invokeEvent('start_discovery');
      return;
    }

    try {
      // Cache local IP for self-filtering if not already set
      _cachedLocalIp ??= await getLocalIp();

      // Use a SEPARATE socket for discovery (not the voice UDP socket)
      if (_discoverySocket == null) {
        try {
          _discoverySocket = await RawDatagramSocket.bind(
            InternetAddress.anyIPv4,
            udpDiscoveryPort,
            reuseAddress: true,
            reusePort: true,
          );
        } catch (_) {
          // reusePort not supported on some Android versions
          _discoverySocket = await RawDatagramSocket.bind(
            InternetAddress.anyIPv4,
            udpDiscoveryPort,
            reuseAddress: true,
          );
        }
        _discoverySocket!.broadcastEnabled = true;

        // Join local SSDP/LAN multicast group for routers that filter standard 255.255.255.255
        try {
          _discoverySocket!.joinMulticast(InternetAddress("239.255.255.250"));
        } catch (e) {
          Logger.log("⚠️ Could not join multicast group: $e");
        }

        Logger.log("📡 Discovery started on UDP port $udpDiscoveryPort");

        // Listen for other peers' broadcasts
        _discoverySocket!.listen((event) {
          if (event == RawSocketEvent.read) {
            final dg = _discoverySocket!.receive();
            if (dg == null) return;
            try {
              final rawJson = utf8.decode(dg.data);
              final msg = jsonDecode(rawJson);
              if (msg is Map && (msg["type"] == "discovery" || msg["type"] == "discovery_reply" || msg["type"] == "profile_update")) {
                final senderIp = msg["ip"]?.toString() ?? dg.address.address;
                // Filter out our own broadcasts using actual local IP
                if (senderIp != _cachedLocalIp && senderIp != "127.0.0.1" && senderIp.isNotEmpty) {
                  final peerName = msg["name"]?.toString() ?? "Unknown";
                  final avatarName = msg["avatar"]?.toString();
                  _handlePeerProfileReceived(senderIp, peerName, avatarName);

                  // If this was an initial broadcast from peer, reply immediately with unicast discovery_reply
                  // Unicast UDP bypasses wireless AP broadcast filters!
                  if (msg["type"] == "discovery" && _cachedLocalIp != null) {
                    final replyPayload = jsonEncode({
                      "type": "discovery_reply",
                      "name": deviceName,
                      "ip": _cachedLocalIp,
                      "avatar": deviceAvatarServedName,
                      "time": DateTime.now().toIso8601String(),
                    });
                    try {
                      _discoverySocket!.send(
                        utf8.encode(replyPayload),
                        dg.address,
                        udpDiscoveryPort,
                      );
                    } catch (_) {}
                  }
                }
              }
            } catch (_) {}
          }
        });
      }

      // Broadcast our presence every 3 seconds
      _discoveryTimer?.cancel();
      _discoveryTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
        // Refresh cached IP periodically, BUT do not overwrite with null if lookup fails
        final freshIp = await getLocalIp();
        if (freshIp != null && freshIp.isNotEmpty) {
          _cachedLocalIp = freshIp;
        }

        // Can't broadcast if we don't have a local IP yet
        if (_cachedLocalIp == null) {
          Logger.log("⚠️ No local IP yet, skipping discovery broadcast.");
          return;
        }

        final payload = jsonEncode({
          "type": "discovery",
          "name": deviceName,
          "ip": _cachedLocalIp,
          "avatar": deviceAvatarServedName,
          "time": DateTime.now().toIso8601String(),
        });

        final data = utf8.encode(payload);

        // 1. Subnet Broadcast (most reliable on modern Wi-Fi routers)
        final subnetBroadcast = _getSubnetBroadcast(_cachedLocalIp!);
        if (subnetBroadcast != "255.255.255.255") {
          try {
            _discoverySocket!.send(
              data,
              InternetAddress(subnetBroadcast),
              udpDiscoveryPort,
            );
          } catch (e) {
            Logger.log("⚠️ Subnet broadcast failed: $e");
          }
        }

        // 2. Global Broadcast
        try {
          _discoverySocket!.send(
            data,
            InternetAddress("255.255.255.255"),
            udpDiscoveryPort,
          );
        } catch (e) {
          Logger.log("⚠️ Global broadcast failed: $e");
        }

        // 3. Local Multicast Group
        try {
          _discoverySocket!.send(
            data,
            InternetAddress("239.255.255.250"),
            udpDiscoveryPort,
          );
        } catch (_) {}
      });
    } catch (e) {
      Logger.log("❌ Discovery error: $e");
    }
  }

  void stopDiscovery() {
    if (!_instance._isServiceMode) {
      _instance._invokeEvent('stop_discovery');
      return;
    }

    _discoveryTimer?.cancel();
    _discoveryTimer = null;
    Logger.log("🛑 Discovery stopped.");
  }

  /// Calculates the subnet broadcast address (assuming a standard /24 home network)
  String _getSubnetBroadcast(String ip) {
    final parts = ip.split('.');
    if (parts.length == 4) {
      return '${parts[0]}.${parts[1]}.${parts[2]}.255';
    }
    return "255.255.255.255";
  }

  /// Called by the UI isolate to push the known local IP into the background isolate.
  void setLocalIp(String ip) {
    if (ip.isNotEmpty && ip != 'Unknown' && ip != 'Fetching IP...') {
      _cachedLocalIp = ip;
    }
  }

  /// Helper to get local IP — prefers WiFi/WLAN interfaces.
  /// Public so the UI isolate can call it and push the result to the background.
  Future<String?> getLocalIp() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      Logger.log("📶 Network interfaces: ${interfaces.map((i) => '${i.name}:${i.addresses.map((a) => a.address).join(',')}').join(' | ')}");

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
    } catch (e) {
      Logger.log("❌ Error getting local IP: $e");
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
      _lastConnectedPeer = null;

      Logger.log("🛑 All TCP connections closed.");
      _onDisconnected?.call();
      _instance._broadcastStateUpdate();
    } catch (e) {
      Logger.log("❌ Disconnect error: $e");
      _onError?.call(e);
    }
  }

  bool _isServiceMode = false;
  ServiceInstance? _serviceInstance;

  void _invokeEvent(String method, [Map<String, dynamic>? arg]) {
    if (_isServiceMode) {
      _serviceInstance?.invoke(method, arg);
    } else {
      FlutterBackgroundService().invoke(method, arg);
    }
  }

  Future<void> init({bool isServiceMode = false, ServiceInstance? serviceInstance}) async {
    if (_initialized) return;
    _initialized = true;
    _isServiceMode = isServiceMode;
    _serviceInstance = serviceInstance;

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
      _serviceInstance?.on('send_message').listen((event) {
        if (event != null) sendMessage(event);
      });
      _serviceInstance?.on('start_discovery').listen((_) => startDiscovery());
      _serviceInstance?.on('stop_discovery').listen((_) => stopDiscovery());
      _serviceInstance?.on('start_server').listen((_) => startServer());
      _serviceInstance?.on('broadcast_profile_update').listen((_) async {
        await broadcastProfileUpdate();
      });
    } else {
      // UI MODE (Proxy)
      await acquireMulticastLock();
      // Listen to Background -> UI Events
      final service = FlutterBackgroundService();

      service.on('incoming_message').listen((event) {
        if (event != null) {
          final msgMap = Map<String, dynamic>.from(event);
          _messageStreamController.add(MessageModel.fromJson(msgMap));
          _rawMessageStreamController.add(msgMap);
        }
      });

      service.on('incoming_call').listen((event) {
        if (event != null) {
          final callMap = Map<String, dynamic>.from(event);
          _callStreamController.add(callMap);
          _rawMessageStreamController.add(callMap);
        }
      });
      
      service.on('message_status').listen((event) {
        if (event != null) {
          _messageStatusStreamController.add(Map<String, dynamic>.from(event));
        }
      });

      service.on('typing').listen((event) {
        if (event != null) {
          _typingStreamController.add(Map<String, dynamic>.from(event));
        }
      });

      service.on('group_management').listen((event) {
        if (event != null) {
          _groupManagementStreamController.add(Map<String, dynamic>.from(event));
        }
      });

      service.on('profile_sync').listen((event) {
        if (event != null) {
          _profileSyncStreamController.add(Map<String, dynamic>.from(event));
        }
      });

      service.on('discovery_update').listen((event) {
        if (event != null) {
          _discoveredPeersController.add(Map<String, String>.from(event));
        }
      });

      service.on('profile_update').listen((event) {
        if (event != null) {
          _profileUpdateController.add(Map<String, dynamic>.from(event));
        }
      });

      // Listen for connection results from background
      service.on('connection_result').listen((event) {
        if (event != null) {
          final status = event['status'];
          if (status == 'connected') {
            _uiIsConnected = true;
            _uiLastPeer = event['ip']?.toString();
            _connectionController.add('connected');
          } else if (status == 'failed') {
            _uiIsConnected = false;
            _connectionController.add('connect_failed');
          }
        }
      });

      // Listen for state updates from background
      service.on('state_update').listen((event) {
        if (event != null) {
          _uiIsHost = event['isHost'] == true;
          _uiIsConnected = event['isConnected'] == true;
          _uiLastPeer = event['lastPeer']?.toString();
          if (event['connectedPeers'] != null) {
            _uiConnectedPeers = Map<String, String>.from(event['connectedPeers'] as Map);
          }

          if (_uiIsHost) {
            _connectionController.add('host_started');
          }
          if (_uiIsConnected) {
            _connectionController.add('connected');
          }
          if (!_uiIsConnected && !_uiIsHost) {
            _connectionController.add('disconnected');
          }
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

  static Future<void> stopServer() async {
    await disconnect();
    await _server?.close();
    _server = null;
    Logger.log("🛑 Server stopped.");
    _instance._broadcastStateUpdate();
  }

  static Future<void> shutdownDiscovery() async {
    _discoverySocket?.close();
    _discoverySocket = null;
    Logger.log("📡 Discovery socket closed.");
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
      await shutdownDiscovery();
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
