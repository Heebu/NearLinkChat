import 'dart:async';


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
  final String? peerAvatar;
  final String? lastMessage;
  final DateTime? lastMessageTime;
  final int unreadCount;
  final bool isOnline;

  ChatListItem({
    required this.peerIp,
    required this.peerName,
    this.peerAvatar,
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

  // Local user profile
  String _localName = 'You';
  String get localName => _localName;
  String? _localAvatar;
  String? get localAvatar => _localAvatar;
  String _localAbout = 'Hey there! I am using NearLink';
  String get localAbout => _localAbout;

  String _currentTheme = 'System';
  String get currentTheme => _currentTheme;

  String _currentLanguage = 'English';
  String get currentLanguage => _currentLanguage;

  Future<void> refreshProfile() async {
    final dataSource = LocalDataSource();
    _localName = await dataSource.getUserName() ?? 'You';
    _localAvatar = await dataSource.getProfileImage();
    _localAbout = await dataSource.getAbout();

    final tm = await dataSource.getThemeMode();
    _currentTheme = tm == 'dark' ? 'Dark' : (tm == 'light' ? 'Light' : 'System default');

    final lang = await dataSource.getLanguage();
    if (lang == 'fr') {
      _currentLanguage = 'Français';
    } else if (lang == 'pcm') {
      _currentLanguage = 'Naija Pidgin';
    } else {
      _currentLanguage = 'English';
    }

    notifyListeners();
  }

  // Tab index
  int _currentTab = 0;
  int get currentTab => _currentTab;
  void setTab(int index) {
    _currentTab = index;
    notifyListeners();
  }

  // Discovered peers — keyed by IP, value includes name + avatar + lastSeen timestamp
  final Map<String, Map<String, dynamic>> _discoveredPeerMap = {};
  List<Map<String, String>> get discoveredPeers => _discoveredPeerMap.values
      .map((p) => {
            'ip': p['ip'] as String,
            'name': p['name'] as String,
            'avatar': (p['avatar'] as String?) ?? '',
          })
      .toList();

  // Chat list (conversations with messages)
  List<ChatListItem> _chatList = [];
  List<ChatListItem> get chatList => _chatList;

  List<ChatListItem> get filteredChatList {
    if (!_isSearching || _searchQuery.trim().isEmpty) {
      return _chatList;
    }
    final q = _searchQuery.toLowerCase().trim();
    return _chatList.where((chat) {
      return chat.peerName.toLowerCase().contains(q) ||
          chat.peerIp.contains(q) ||
          (chat.lastMessage?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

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
  StreamSubscription? _profileSubscription;
  StreamSubscription? _messageSubscription;
  Timer? _peerExpiryTimer;

  HomeViewModel() {
    _fetchLocalIp();
    _listenToSocketEvents();
    // Remove peers that haven't broadcast in 30 seconds (tolerates Wi-Fi packet drops)
    _peerExpiryTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      final cutoff = DateTime.now().subtract(const Duration(seconds: 30));
      final staleIps = _discoveredPeerMap.entries
          .where((e) => (e.value['lastSeen'] as DateTime).isBefore(cutoff))
          .map((e) => e.key)
          .toList();
      if (staleIps.isNotEmpty) {
        for (final ip in staleIps) {
          _discoveredPeerMap.remove(ip);
        }
        _refreshChatList();
        notifyListeners();
      }
    });

    // Re-assert discovery periodically to ensure it stays active
    Timer.periodic(const Duration(seconds: 15), (_) {
      _socketService.startDiscovery();
    });
  }

  Future<void> init(BuildContext context) async {
    final LocalDataSource dataSource = LocalDataSource();
    final name = await dataSource.getUserName();
    if (name == null || name.isEmpty) {
      if (!context.mounted) return;
      await _showNameDialog(context);
    }
    await refreshProfile();
    
    _socketService.startDiscovery();
    _discoverySubscription = _socketService.discoveredPeersStream.listen((peer) {
      final ip = peer['ip'];
      final peerName = peer['name'] ?? 'Unknown';
      final avatar = peer['avatar'];
      if (ip == null || ip == _localIp) return;
      final oldEntry = _discoveredPeerMap[ip];
      final isNew = oldEntry == null;
      final nameChanged = oldEntry != null && oldEntry['name'] != peerName;
      final avatarChanged = oldEntry != null && oldEntry['avatar'] != avatar;

      _discoveredPeerMap[ip] = {
        'ip': ip,
        'name': peerName,
        if (avatar != null && avatar.isNotEmpty) 'avatar': avatar,
        'lastSeen': DateTime.now(),
      };
      if (isNew || nameChanged || avatarChanged) {
        _refreshChatList();
      }
      notifyListeners();
    });

    _profileSubscription = _socketService.profileUpdateStream.listen((update) {
      if (update['isSelf'] == true) {
        refreshProfile();
      } else {
        final ip = update['ip'] as String?;
        final peerName = update['name'] as String? ?? 'Unknown';
        final avatar = update['avatar'] as String?;
        if (ip != null && ip != _localIp) {
          _discoveredPeerMap[ip] = {
            'ip': ip,
            'name': peerName,
            if (avatar != null && avatar.isNotEmpty) 'avatar': avatar,
            'lastSeen': DateTime.now(),
          };
          _refreshChatList();
          notifyListeners();
        }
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
    allPeerIps.addAll(_discoveredPeerMap.keys);
    
    final items = <ChatListItem>[];
    for (final ip in allPeerIps) {
      final lastMsg = await _chatRepository.getLastMessage(ip);
      final unread = await _chatRepository.getUnreadCount(ip, _localIp);
      final discovered = _discoveredPeerMap[ip];
      final savedName = await LocalDataSource().getPeerName(ip);
      final savedAvatar = await LocalDataSource().getPeerAvatar(ip);
      final peerName = discovered?['name'] as String? ?? savedName ?? ip;
      final peerAvatar = discovered?['avatar'] as String? ?? savedAvatar;
      final isOnline = _discoveredPeerMap.containsKey(ip);
      
      items.add(ChatListItem(
        peerIp: ip,
        peerName: peerName,
        peerAvatar: peerAvatar,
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
    final ip = await SocketService().getLocalIp();
    _localIp = ip ?? 'Unknown IP';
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
    // Navigate directly — ChatViewModel will handle the connection
    // The server is always running so the peer can accept our connection
    if (!context.mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ChatView(peerIp: ip, peerName: name)),
    );
    _refreshChatList();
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
    _profileSubscription?.cancel();
    _messageSubscription?.cancel();
    _peerExpiryTimer?.cancel();
    _socketService.stopDiscovery();
    super.dispose();
  }
}
