import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:near_link/ui/screens/chat/chat_view.dart';
import 'package:near_link/ui/screens/call/call_view.dart';
import 'package:stacked/stacked.dart';
import 'package:flutter/services.dart';

import '../../../core/services/socket_service.dart';
import '../../../data/sources/local_data-source.dart';
import '../../../data/repositories/chat_repository.dart';

class HomeViewModel extends BaseViewModel {
  final SocketService _socketService = SocketService();
  final ChatRepository _chatRepository = ChatRepository();
  bool hasCheckedProfile = false;

  List<Map<String, String>> _discoveredPeers = [];
  List<Map<String, String>> get discoveredPeers => _discoveredPeers;

  Map<String, int> _unreadCounts = {};
  int getUnreadCount(String peerIp) => _unreadCounts[peerIp] ?? 0;

  bool _isConnected = false;
  bool get isConnected => _isConnected;

  bool _isHosting = false;
  bool get isHosting => _isHosting;

  String _connectionStatus = "Scanning...";
  String get connectionStatus => _connectionStatus;

  String _localIp = "Fetching IP...";
  String get localIp => _localIp;

  StreamSubscription? _socketSubscription;
  StreamSubscription? _discoverySubscription;
  StreamSubscription? _messageSubscription;

  HomeViewModel() {
    _fetchLocalIp();
    _listenToSocketEvents();
  }

  Future<void> init(BuildContext context) async {
    final LocalDataSource dataSource = LocalDataSource();
    final name = await dataSource.getUserName();
    if (name == null || name.isEmpty) {
      if (!context.mounted) return;
      await _showNameDialog(context);
    }
    
    _socketService.startDiscovery();
    _discoverySubscription = _socketService.discoveredPeersStream.listen((peer) {
      if (!_discoveredPeers.any((p) => p["ip"] == peer["ip"])) {
        _discoveredPeers.add(peer);
        updateUnreadCounts();
      }
    });
    
    updateUnreadCounts();
  }

  Future<void> updateUnreadCounts() async {
    for (var peer in _discoveredPeers) {
      final ip = peer['ip'];
      if (ip != null) {
        _unreadCounts[ip] = await _chatRepository.getUnreadCount(ip, _localIp);
      }
    }
    notifyListeners();
  }

  Future<void> _showNameDialog(BuildContext context) async {
    final controller = TextEditingController();
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Welcome to NearLink'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Please enter your name to be visible to others on this Wi-Fi."),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                hintText: "Your Name",
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                await LocalDataSource().saveUserName(name);
                await _socketService.loadProfile();
                Navigator.pop(context);
              }
            },
            child: const Text("Get Started"),
          ),
        ],
      ),
    );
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

  void _listenToSocketEvents() {
    _socketSubscription = _socketService.connectionStream.listen((event) {
      if (event == 'connected' || event == 'host_started') {
        _isConnected = true;
        _isHosting = (event == 'host_started');
        _connectionStatus = _isHosting ? "Hosting" : "Connected";
      } else if (event == 'disconnected') {
        _isConnected = false;
        _isHosting = false;
        _connectionStatus = "Ready";
      }
      notifyListeners();
    });

    _messageSubscription = _socketService.rawMessageStream.listen((event) {
      if (event['type'] == 'message' || event['type'] == 'message_read') {
        updateUnreadCounts();
      }
    });
  }

  void connectToPeer(BuildContext context, String ip, [String? name]) async {
    _connectionStatus = "Connecting...";
    notifyListeners();
    try {
      await _socketService.connectToHost(ip);
      if (!context.mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => ChatView(peerIp: ip, peerName: name)),
      );
      updateUnreadCounts();
    } catch (e) {
      _connectionStatus = "Connection failed";
      notifyListeners();
    }
  }

  void startHosting() async {
    await _socketService.startServer();
    _isHosting = true;
    notifyListeners();
  }

  void copyLocalIp() {
    Clipboard.setData(ClipboardData(text: _localIp));
  }

  Future<void> goToChat(BuildContext context) async {
    final peerIp = SocketService.lastConnectedPeer;
    if (peerIp != null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => ChatView(peerIp: peerIp)),
      );
    }
  }

  Future<void> startVoiceCall(BuildContext context) async {
    final peerIp = SocketService.lastConnectedPeer;
    if (peerIp != null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => CallView(peerIp: peerIp)),
      );
    }
  }

  Future<void> disconnect() async {
    await SocketService.safeShutdown();
    notifyListeners();
  }

  @override
  void dispose() {
    _socketSubscription?.cancel();
    _discoverySubscription?.cancel();
    _messageSubscription?.cancel();
    _socketService.stopDiscovery();
    super.dispose();
  }
}
