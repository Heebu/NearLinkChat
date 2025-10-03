import 'dart:io';
import 'package:stacked/stacked.dart';
import '../../../core/services/peer_discovery_helper.dart';
import '/core/utils/logger.dart';

class ChatViewModel extends BaseViewModel {
  final List<Map<String, String>> _messages = [];
  List<Map<String, String>> get messages => _messages;

  List<String> _availablePeers = [];
  List<String> get availablePeers => _availablePeers;

  Socket? _peerSocket;
  bool _isConnected = false;

  bool get isConnected => _isConnected;

  Future<void> connectToPeer(String ipAddress) async {
    setBusy(true);
    try {
      Logger.log("Connecting to peer at $ipAddress:5050 ...");
      _peerSocket = await Socket.connect(ipAddress, 5050);
      _isConnected = true;
      _listenToPeer(_peerSocket!);
      Logger.log("Connected to peer: $ipAddress");
      notifyListeners();
    } catch (e) {
      Logger.log("Error connecting to peer: $e");
    } finally {
      setBusy(false);
    }
  }

  void _listenToPeer(Socket socket) {
    socket.listen((data) {
      final message = String.fromCharCodes(data).trim();
      _messages.add({"sender": "peer", "text": message});
      Logger.log("Received: $message");
      notifyListeners();
    }, onError: (error) {
      Logger.log("Socket error: $error");
    }, onDone: () {
      Logger.log("Peer disconnected.");
      _isConnected = false;
      notifyListeners();
    });
  }

  void sendMessage(String text) {
    if (text.isEmpty) return;
    if (_peerSocket != null && _isConnected) {
      _peerSocket!.write(text + "\n");
      _messages.add({"sender": "me", "text": text});
      Logger.log("Sent: $text");
      notifyListeners();
    } else {
      Logger.log("Not connected to any peer.");
    }
  }

  Future<void> scanForPeers() async {
    setBusy(true);
    final peers = await PeerDiscoveryHelper.discoverPeers();
    _availablePeers = peers;
    notifyListeners();
    setBusy(false);
  }

  void closeConnection() {
    _peerSocket?.close();
    _peerSocket = null;
    _isConnected = false;
    notifyListeners();
  }
}
