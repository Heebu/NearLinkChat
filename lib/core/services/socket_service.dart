import 'dart:async';
import 'dart:convert';
import 'dart:io';
import '/core/utils/logger.dart';

typedef MessageHandler = void Function(Map<String, dynamic> message);
typedef ConnectionHandler = void Function(String peerAddress);
typedef ErrorHandler = void Function(Object error);
typedef OnMessageHandler = void Function(Map<String, dynamic> msg);

/// Socket service for LAN-based peer-to-peer chat and signaling.
/// Works over Wi-Fi without internet access. One device acts as host.
class SocketService {
  static const int tcpPort = 5050;
  static const int udpPort = 5051; // reserved for voice streaming (UDP)
  static OnMessageHandler? _onMessageHandler;
  static ServerSocket? _server;
  static Socket? _clientSocket;
  static final List<Socket> _clients = [];
  static RawDatagramSocket? _udpSocket;

  static MessageHandler? _onMessage;
  static ConnectionHandler? _onPeerConnected;
  static ConnectionHandler? _onPeerDisconnected;
  static ErrorHandler? _onError;
  static bool get isServer => _server != null;
  static bool get hasActiveConnections =>
      _clients != null || _clients.isNotEmpty;

  static String? _hostIP;

  /// Whether this device is acting as the host
  static bool get isHost => _server != null;

  /// Whether connected to any peer(s)
  static bool get isConnected =>
      _clients.isNotEmpty || _clientSocket != null;

  /// Return current host IP (if known)
  static String? get hostIP => _hostIP;

  // ---------------------------------------------------------------------------
  // Initialization
  // ---------------------------------------------------------------------------


  static Future<void> initializeServer({int port = 5050}) async {
    try {
      _server = await ServerSocket.bind(InternetAddress.anyIPv4, port);
      _server!.listen((client) {
        Logger.log("New peer connected: ${client.remoteAddress.address}");
        _clients.add(client);

        // listen for messages
        client.listen((data) {
          final msg = utf8.decode(data);
          _handleIncomingMessage(msg);
        });
      });
      Logger.log("Socket server started on port $port.");
    } catch (e) {
      Logger.log("SocketService server init error: $e");
    }
  }

  // ---------------------------------------------------------------------------
  // Server Mode
  // ---------------------------------------------------------------------------

  static Future<void> startServer({
    MessageHandler? onMessage,
    ConnectionHandler? onPeerConnected,
    ConnectionHandler? onPeerDisconnected,
    ErrorHandler? onError,
  }) async {
    try {
      _onMessage = onMessage;
      _onPeerConnected = onPeerConnected;
      _onPeerDisconnected = onPeerDisconnected;
      _onError = onError;

      _server = await ServerSocket.bind(InternetAddress.anyIPv4, tcpPort);
      Logger.log("📡 Host started on ${_server!.address.address}:$tcpPort");

      _server!.listen((client) {
        final addr = client.remoteAddress.address;
        Logger.log("👥 Peer connected: $addr");
        _clients.add(client);
        _onPeerConnected?.call(addr);
        _handleIncomingData(client);
      });
    } catch (e) {
      Logger.log("❌ Server start error: $e");
      _onError?.call(e);
    }
  }

  /// Register callback for incoming signaling messages
  static void setOnMessageHandler(OnMessageHandler handler) {
    _onMessageHandler = handler;
    Logger.log("SocketService message handler registered.");
  }

  // ---------------------------------------------------------------------------
  // Client Mode
  // ---------------------------------------------------------------------------

  static Future<void> connectToHost(
      String hostIP, {
        MessageHandler? onMessage,
        int port = 5050,
        ErrorHandler? onError,
      }) async {
    try {
      _onMessage = onMessage;
      _onError = onError;
      _hostIP = hostIP;

      _clientSocket = await Socket.connect(
        hostIP,
        tcpPort,
        timeout: const Duration(seconds: 5),
      );

      Logger.log("🔗 Connected to host: $hostIP");
      _handleIncomingData(_clientSocket!);
    } catch (e) {
      Logger.log("❌ Failed to connect to host: $e");
      _onError?.call(e);
      rethrow;
    }
  }

  // ---------------------------------------------------------------------------
  // Messaging (TCP)
  // ---------------------------------------------------------------------------

  static Future<void> sendMessage(Map<String, dynamic> payload) async {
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

  // ---------------------------------------------------------------------------
  // Voice Data (UDP)
  // ---------------------------------------------------------------------------

  static Future<void> startUDP() async {
    try {
      _udpSocket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, udpPort);
      Logger.log("🎧 UDP socket bound on port $udpPort");

      _udpSocket!.listen((RawSocketEvent event) {
        if (event == RawSocketEvent.read) {
          final dg = _udpSocket!.receive();
          if (dg != null) {
            // handle incoming voice packet (PCM or Opus-encoded)
            // Future: Forward to audio player or decode stream
          }
        }
      });
    } catch (e) {
      Logger.log("❌ UDP setup error: $e");
    }
  }

  static void sendUDP(List<int> data, InternetAddress target) {
    if (_udpSocket == null) return;
    _udpSocket!.send(data, target, udpPort);
  }

  // ---------------------------------------------------------------------------
  // Internal: Data Handling
  // ---------------------------------------------------------------------------

  static void _handleIncomingData(Socket client) {
    final addr = client.remoteAddress.address;
    final buffer = StringBuffer();

    client.listen(
          (data) {
        buffer.write(utf8.decode(data));

        // Handle potential multi-packet messages separated by '\n'
        while (buffer.toString().contains('\n')) {
          final parts = buffer.toString().split('\n');
          for (int i = 0; i < parts.length - 1; i++) {
            final raw = parts[i].trim();
            if (raw.isEmpty) continue;

            try {
              final msg = jsonDecode(raw);
              if (msg is Map<String, dynamic>) {
                _onMessage?.call(msg);
              } else {
                _onMessage?.call({'type': 'raw', 'data': raw});
              }
            } catch (_) {
              _onMessage?.call({'type': 'raw', 'data': raw});
            }

            // Re-broadcast if host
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

  /// Send a signaling message (JSON payload)
  static void sendSignalingMessage(String jsonPayload) {
    Logger.log("Sending signaling message: $jsonPayload");
    sendMessage(jsonPayload as Map<String, dynamic>);
  }

  /// Internal decode and dispatch logic
  static void _handleIncomingMessage(String msg) {
    try {
      final parsed = jsonDecode(msg);
      if (parsed is Map<String, dynamic>) {
        _onMessageHandler?.call(parsed);
      } else {
        Logger.log("Received non-map message: $msg");
      }
    } catch (e) {
      Logger.log("Failed to parse message: $e");
    }
  }

  // ---------------------------------------------------------------------------
  // Teardown
  // ---------------------------------------------------------------------------

  static Future<void> disconnect() async {
    try {
      _clientSocket?.destroy();
      _clientSocket = null;

      for (final c in _clients) {
        c.destroy();
      }
      _clients.clear();
      Logger.log("🛑 All TCP connections closed.");
    } catch (e) {
      Logger.log("❌ Disconnect error: $e");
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
      for (var c in _clients) {
        await c.close();
      }
      _clients.clear();

      await _server?.close();
      _server = null;

      await _clientSocket?.close();
      _clientSocket = null;

      _onMessageHandler = null;
      Logger.log("SocketService disposed.");
    } catch (e) {
      Logger.log("Error disposing SocketService: $e");
    }
  }
}
