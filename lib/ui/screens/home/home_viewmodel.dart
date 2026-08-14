import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:near_link/ui/screens/chat/chat_view.dart';
import 'package:near_link/ui/screens/call/call_view.dart';
import 'package:stacked/stacked.dart';
import 'package:intl/intl.dart';

import '../../../core/services/socket_service.dart';
import '../../../data/sources/local_data_source.dart';
import '../../../data/repositories/chat_repository.dart';
import '../../../data/models/message_model.dart';
import '../../../data/models/group_model.dart';

/// Represents a chat conversation in the list
class ChatListItem {
  final String peerIp;
  final String peerName;
  final String? lastMessage;
  final DateTime? lastMessageTime;
  final int unreadCount;
  final bool isOnline;

  ChatListItem({
    required this.peerIp,
    required this.peerName,
    this.lastMessage,
    this.lastMessageTime,
    this.unreadCount = 0,
    this.isOnline = false,
  });
}

class HomeViewModel extends BaseViewModel {
  final SocketService _socketService = SocketService();
  final ChatRepository _chatRepository = ChatRepository();
  bool hasCheckedProfile = false;

  // Tab index
  int _currentTab = 0;
  int get currentTab => _currentTab;
  void setTab(int index) {
    _currentTab = index;
    notifyListeners();
  }

  // Discovered peers
  final List<Map<String, String>> _discoveredPeers = [];
  List<Map<String, String>> get discoveredPeers => _discoveredPeers;

  // Chat list (conversations with messages)
  List<ChatListItem> _chatList = [];
  List<ChatListItem> get chatList => _chatList;

  // Group list
  List<GroupModel> _groups = [];
  List<GroupModel> get groups => _groups;

  // Unread counts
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

  // Search
  bool _isSearching = false;
  bool get isSearching => _isSearching;
  String _searchQuery = '';
  String get searchQuery => _searchQuery;
  List<MessageModel> _searchResults = [];
  List<MessageModel> get searchResults => _searchResults;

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
        _refreshChatList();
      }
    });
    
    await _refreshChatList();
    await _loadGroups();
  }

  Future<void> _refreshChatList() async {
    // Get all peers we have chat history with
    final recentPeers = await _chatRepository.getRecentPeers();
    final allPeerIps = <String>{};
    
    // Add recent chat peers
    allPeerIps.addAll(recentPeers);
    
    // Add currently discovered peers
    for (var peer in _discoveredPeers) {
      if (peer['ip'] != null) allPeerIps.add(peer['ip']!);
    }
    
    final items = <ChatListItem>[];
    for (final ip in allPeerIps) {
      final lastMsg = await _chatRepository.getLastMessage(ip);
      final unread = await _chatRepository.getUnreadCount(ip, _localIp);
      final peerName = _discoveredPeers.firstWhere(
        (p) => p['ip'] == ip,
        orElse: () => {'name': ip},
      )['name'] ?? ip;
      
      final isOnline = _discoveredPeers.any((p) => p['ip'] == ip);
      
      items.add(ChatListItem(
        peerIp: ip,
        peerName: peerName,
        lastMessage: lastMsg?.isDeletedForAll == true 
            ? '🚫 This message was deleted'
            : lastMsg?.attachmentType != null && (lastMsg?.content.isEmpty ?? true)
                ? '📎 ${lastMsg!.attachmentType}'
                : lastMsg?.content,
        lastMessageTime: lastMsg?.timestamp,
        unreadCount: unread,
        isOnline: isOnline,
      ));
    }
    
    // Sort by most recent message
    items.sort((a, b) {
      final timeA = a.lastMessageTime ?? DateTime(2000);
      final timeB = b.lastMessageTime ?? DateTime(2000);
      return timeB.compareTo(timeA);
    });
    
    _chatList = items;
    _unreadCounts = {for (var item in items) item.peerIp: item.unreadCount};
    notifyListeners();
  }

  Future<void> _loadGroups() async {
    _groups = await _chatRepository.getGroups();
    notifyListeners();
  }

  String formatTime(DateTime? dateTime) {
    if (dateTime == null) return '';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(dateTime.year, dateTime.month, dateTime.day);
    
    if (messageDate == today) {
      return DateFormat.Hm().format(dateTime);
    } else if (messageDate == today.subtract(const Duration(days: 1))) {
      return 'Yesterday';
    } else if (now.difference(messageDate).inDays < 7) {
      return DateFormat.E().format(dateTime); // Mon, Tue, etc.
    } else {
      return DateFormat('dd/MM/yy').format(dateTime);
    }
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
                if (context.mounted) Navigator.pop(context);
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

    _messageSubscription = _socketService.rawMessageStream.listen((event) async {
      if (event['type'] == 'message') {
        final msg = MessageModel.fromJson(event);
        if (msg.senderId != _localIp) {
          if (msg.groupId != null) {
            await _chatRepository.saveGroupMessage(msg.groupId!, msg);
          } else {
            await _chatRepository.saveMessage(msg.senderId, msg);
          }
        }
        _refreshChatList();
      } else if (event['type'] == 'message_read') {
        _refreshChatList();
      }
    });

    _socketService.groupManagementStream.listen((event) async {
      if (event['type'] == 'group_create' || event['type'] == 'group_update') {
        if (event['group'] != null) {
          final group = GroupModel.fromJson(event['group']);
          await _chatRepository.saveGroup(group);
          _loadGroups();
        }
      } else if (event['type'] == 'group_delete') {
        final groupId = event['groupId'];
        if (groupId != null) {
          await _chatRepository.deleteGroup(groupId);
          _loadGroups();
        }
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
      _refreshChatList();
    } catch (e) {
      _connectionStatus = "Connection failed";
      notifyListeners();
    }
  }

  void openChat(BuildContext context, String ip, String name) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ChatView(peerIp: ip, peerName: name)),
    );
    _refreshChatList();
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

  // Search
  void toggleSearch() {
    _isSearching = !_isSearching;
    if (!_isSearching) {
      _searchQuery = '';
      _searchResults = [];
    }
    notifyListeners();
  }

  Future<void> search(String query) async {
    _searchQuery = query;
    if (query.isEmpty) {
      _searchResults = [];
    } else {
      _searchResults = await _chatRepository.searchMessages(query);
    }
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
