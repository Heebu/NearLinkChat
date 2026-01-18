import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:near_link/ui/screens/chat/chat_view.dart';
import 'package:stacked/stacked.dart';
import 'package:flutter/services.dart';

import '../../../core/services/socket_service.dart'; // for Clipboard
import '../../../data/sources/local_data-source.dart';

class HomeViewModel extends BaseViewModel {
  final SocketService _socketService = SocketService();
  bool hasCheckedProfile = false;

  bool _isConnected = false;
  bool get isConnected => _isConnected;

  bool _isHosting = false;
  bool get isHosting => _isHosting;

  String _connectionStatus = "Not connected";
  String get connectionStatus => _connectionStatus;

  String _localIp = "Fetching IP...";
  String get localIp => _localIp;

  StreamSubscription? _socketSubscription;

  HomeViewModel() {
    _fetchLocalIp();
    _listenToSocketEvents();
  }

  Future<void> init(BuildContext context) async {
    final LocalDataSource dataSource = LocalDataSource();
    final name = await dataSource.getUserName();
    if (name == null || name.isEmpty) {
      if (!context.mounted) return;
      _showNameDialog(context);
    }
  }

  Future<void> _showNameDialog(BuildContext context) async {
    final controller = TextEditingController();
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Enter Your Name'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: "Display Name"),
        ),
        actions: [
          ElevatedButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                await LocalDataSource().saveUserName(name);
                await _socketService.loadProfile(); // Refresh socket
                Navigator.pop(context);
              }
            },
            child: const Text("Save"),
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
      _handleSocketEvent(event);
    });
  }

  void _handleSocketEvent(String event) {
    if (event == 'connected') {
      _isConnected = true;
      _connectionStatus = "Connected";
    } else if (event == 'disconnected') {
      _isConnected = false;
      _connectionStatus = "Disconnected";
    } else if (event == 'host_started') {
      _isHosting = true;
      _connectionStatus = "Hosting session started";
    }
    notifyListeners();
  }

  Future<void> startHosting() async {
    _connectionStatus = "Starting host...";
    notifyListeners();

    try {
      await _socketService.startServer();
      _isHosting = true;
      _connectionStatus = "Hosting. Waiting for peers...";
    } catch (e) {
      _connectionStatus = "Failed to start host: $e";
    }
    notifyListeners();
  }

  // Future<void> connectToPeer(String hostIp) async {
  //   if (!_isValidIp(hostIp)) {
  //     _connectionStatus = "Invalid IP Address";
  //     notifyListeners();
  //     return;
  //   }
  //
  //   _connectionStatus = "Connecting to $hostIp...";
  //   notifyListeners();
  //
  //   try {
  //     await _socketService.connectToHost(hostIp);
  //     _isConnected = true;
  //     _connectionStatus = "Connected to $hostIp";
  //   } catch (e) {
  //     _isConnected = false;
  //     _connectionStatus = "Connection failed: $e";
  //   }
  //   notifyListeners();
  // }

  bool _isValidIp(String ip) {
    final regex = RegExp(
      r'^((25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.){3}(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)$',
    );
    return regex.hasMatch(ip);
  }

  Future<void> connectToPeer(BuildContext context, String hostIp) async {
    if (_isConnected || _isHosting) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Already connected or hosting.')),
      );
      return;
    }

    _connectionStatus = "Checking network reachability...";
    notifyListeners();

    if (hostIp == _localIp) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You can not use your own IP address')),
      );
      return;
    }

    if (!_isValidIp(hostIp)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Invalid IP Address: $hostIp')));
      return;
    }

    final reachable = await isHostReachable(hostIp);

    if (!context.mounted) return;

    if (!reachable) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Device $hostIp is not reachable.')),
      );
      return;
    }

    _connectionStatus = "Connecting to $hostIp...";
    notifyListeners();

    try {
      await _socketService.connectToHost(hostIp);
      _isConnected = true;
      _connectionStatus = "Connected to $hostIp";
    } catch (e) {
      _isConnected = false;
      _connectionStatus = "Connection failed: $e";
    }
    notifyListeners();
  }

  Future<bool> isHostReachable(String hostIp) async {
    try {
      final socket = await Socket.connect(
        hostIp,
        SocketService.tcpPort,
        timeout: const Duration(seconds: 2),
      );
      socket.destroy();
      return true;
    } catch (_) {
      return false;
    }
  }

  void copyLocalIp() {
    Clipboard.setData(ClipboardData(text: _localIp));
  }

  void goToChat(BuildContext context, String peerIp) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ChatView(peerIp: peerIp)),
    );
  }

  void startVoiceCall(BuildContext context) {
    Navigator.of(context).pushNamed('/voice_call');
  }

  Future<void> disconnect() async {
    _connectionStatus = "Disconnecting...";
    notifyListeners();
    await SocketService.safeShutdown();
    _isConnected = false;
    _isHosting = false;
    _connectionStatus = "Disconnected.";
    notifyListeners();
  }

  @override
  void dispose() {
    _socketSubscription?.cancel();
    _socketService.disconnectConnection();
    super.dispose();
  }
}
