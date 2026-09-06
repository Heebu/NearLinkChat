import 'dart:async';
import 'dart:io';

import 'package:gal/gal.dart';
import 'package:stacked/stacked.dart';
import '../../../data/models/message_model.dart';
import '../../../data/models/chat_settings_model.dart';
import '../../../data/repositories/chat_repository.dart';
import '/core/services/socket_service.dart';
import '/core/services/file_server_service.dart';
import '/core/utils/logger.dart';
import '../../../data/sources/local_data_source.dart';

class ChatViewModel extends BaseViewModel {
  final SocketService _socketService = SocketService();
  final ChatRepository _chatRepository = ChatRepository();
  
  bool _isConnected = false;
  bool get isConnected => _isConnected;
  
  String _localIp = "Fetching IP...";
  String get localIp => _localIp;
  
  String _userName = "Me";
  late String _peerIp;
  String get peerIp => _peerIp;

  String _peerName = '';
  String get peerName => _peerName;

  String? _peerAvatar;
  String? get peerAvatar => _peerAvatar;

  StreamSubscription? _profileSubscription;

  final List<MessageModel> _messages = [];
  List<MessageModel> get messages => _messages;

  bool _isSearching = false;
  bool get isSearching => _isSearching;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  List<MessageModel> get displayedMessages {
    if (!_isSearching || _searchQuery.trim().isEmpty) {
      return _messages;
    }
    final q = _searchQuery.toLowerCase().trim();
    return _messages.where((m) =>
      m.content.toLowerCase().contains(q) ||
      (m.attachmentName?.toLowerCase().contains(q) ?? false)
    ).toList();
  }

  void toggleSearch() {
    _isSearching = !_isSearching;
    if (!_isSearching) {
      _searchQuery = '';
    }
    notifyListeners();
  }

  void updateSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  MessageModel? _replyingTo;
  MessageModel? get replyingTo => _replyingTo;

  ChatSettingsModel? _settings;
  ChatSettingsModel? get settings => _settings;
  bool get isBlocked => _settings?.isBlocked ?? false;

  Future<void> loadChatSettings() async {
    _settings = await _chatRepository.getChatSettings(_peerIp);
    notifyListeners();
  }

  Future<void> unblockContact() async {
    if (_settings != null) {
      _settings = _settings!.copyWith(isBlocked: false);
      await _chatRepository.saveChatSettings(_peerIp, _settings!);
      notifyListeners();
    }
  }

  StreamSubscription? _messageSubscription;
  StreamSubscription? _messageStatusSubscription;
  StreamSubscription? _typingSubscription;

  bool _isPeerTyping = false;
  bool get isPeerTyping => _isPeerTyping;
  Timer? _typingDebounceTimer;

  String? _sendError;
  String? get sendError => _sendError;

  Future<void> _fetchLocalIp() async {
    final ip = await SocketService().getLocalIp();
    _localIp = ip ?? 'Unknown IP';
    notifyListeners();
  }

  Future<void> _loadUserName() async {
    final name = await LocalDataSource().getUserName();
    if (name != null && name.isNotEmpty) {
      _userName = name;
    }
  }

  Future<void> _loadChatHistory() async {
    setBusy(true);
    final history = await _chatRepository.getChatHistory(_peerIp);
    _messages.clear();
    // SharedPreferences stores in chronological order, but UI uses reverse: true
    _messages.addAll(history.reversed);
    setBusy(false);
    notifyListeners();
  }

  Future<void> reloadChatHistory() => _loadChatHistory();

  Future<void> connectToPeer(String peerIp, {String? initialPeerName}) async {
    _peerIp = peerIp;
    SocketService.currentChatPeerIp = peerIp;
    Logger.log("Opening chat for $_peerIp...");

    if (initialPeerName != null && initialPeerName.isNotEmpty) {
      _peerName = initialPeerName;
    } else {
      final savedName = await LocalDataSource().getPeerName(peerIp);
      _peerName = (savedName != null && savedName.isNotEmpty) ? savedName : peerIp;
    }
    _peerAvatar = await LocalDataSource().getPeerAvatar(peerIp);
    notifyListeners();

    _profileSubscription?.cancel();
    _profileSubscription = _socketService.profileUpdateStream.listen((update) {
      if (update['ip'] == _peerIp) {
        if (update['name'] != null && (update['name'] as String).isNotEmpty) {
          _peerName = update['name'] as String;
        }
        if (update['avatarPath'] != null) {
          _peerAvatar = update['avatarPath'] as String;
        }
        notifyListeners();
      }
    });

    await _fetchLocalIp();
    await _loadUserName();
    await _loadChatHistory();
    await loadChatSettings();

    // Listen to messages from SocketService
    _messageSubscription = _socketService.messageStream.listen((msg) async {
      // Discard messages if this contact is blocked
      if (isBlocked) return;

      // STRICT ISOLATION: Discard any group or community messages in DMs
      if (msg.groupId != null) return;

      // STRICT ISOLATION: Only accept messages from this specific peer
      if (msg.senderId != _peerIp) return;

      // Skip our own messages echoed back by the server
      if (msg.senderId == _localIp) return;

      // Handle edit and delete commands
      if (msg.content == '[EDIT]' && msg.replyToId != null) {
        final targetId = msg.replyToId!;
        final index = _messages.indexWhere((m) => m.id == targetId);
        if (index != -1) {
          _messages[index].content = msg.replyToContent ?? '';
          _messages[index].isEdited = true;
          await _chatRepository.updateMessage(_peerIp, _messages[index]);
          notifyListeners();
        }
        return; // Don't add edit commands to chat history
      }

      if (msg.content == '[DELETE]' && msg.replyToId != null) {
        final targetId = msg.replyToId!;
        final index = _messages.indexWhere((m) => m.id == targetId);
        if (index != -1) {
          _messages[index].isDeletedForAll = true;
          await _chatRepository.updateMessage(_peerIp, _messages[index]);
          notifyListeners();
        }
        return; // Don't add delete commands to chat history
      }

      if (msg.content == '[VIEWED]' && msg.replyToId != null) {
        final targetId = msg.replyToId!;
        final index = _messages.indexWhere((m) => m.id == targetId);
        if (index != -1) {
          _messages[index].isViewed = true;
          await _chatRepository.updateMessage(_peerIp, _messages[index]);
          notifyListeners();
        }
        return; // Don't add viewed commands to chat history
      }

      // Save incoming message to local storage
      await _chatRepository.saveMessage(_peerIp, msg);
      
      // Check for attachments and download them
      if (msg.attachmentName != null && msg.attachmentLocalPath == null) {
        final downloadedPath = await FileServerService.downloadFile(msg.senderId, msg.attachmentName!);
        if (downloadedPath != null) {
           msg = MessageModel(
             id: msg.id,
             senderId: msg.senderId,
             senderName: msg.senderName,
             content: msg.content,
             timestamp: msg.timestamp,
             status: msg.status,
             replyToId: msg.replyToId,
             replyToContent: msg.replyToContent,
             replyToSender: msg.replyToSender,
             attachmentName: msg.attachmentName,
             attachmentType: msg.attachmentType,
             attachmentLocalPath: downloadedPath,
             isViewOnce: msg.isViewOnce,
             isViewed: msg.isViewed,
           );
           // Update message with downloaded path
           await _chatRepository.saveMessage(_peerIp, msg); // overwrite

           // Auto-save to device (skip voice notes and view-once)
           if (msg.attachmentType != 'audio' && !msg.isViewOnce) {
             try {
               if (msg.attachmentType == 'image') {
                 // Save images to gallery
                 await Gal.putImage(downloadedPath);
               } else {
                 // Copy other files to Downloads folder
                 final downloadsDir = Directory('/storage/emulated/0/Download');
                 if (await downloadsDir.exists()) {
                   final destPath = '${downloadsDir.path}/${msg.attachmentName}';
                   await File(downloadedPath).copy(destPath);
                 }
               }
             } catch (_) {}
           }
        }
      }

      _messages.insert(0, msg);
      
      // Auto-send read receipt because screen is active
      if (msg.id.isNotEmpty && msg.senderId != _localIp) {
        SocketService.sendMessage({
          'type': 'message_read',
          'id': msg.id,
          'recipientId': msg.senderId,
        });
        
        // Update local status to read
        msg.status = MessageStatus.read;
        _chatRepository.updateMessageStatus(_peerIp, msg.id, MessageStatus.read);
      }
      
      notifyListeners();
    });

    _messageStatusSubscription = _socketService.messageStatusStream.listen((event) {
      if (event['recipientId'] == _localIp) {
        final msgId = event['id'];
        final isRead = event['type'] == 'message_read';
        final newStatus = isRead ? MessageStatus.read : MessageStatus.delivered;

        final index = _messages.indexWhere((m) => m.id == msgId);
        if (index != -1) {
          _messages[index].status = newStatus;
          _chatRepository.updateMessageStatus(_peerIp, msgId, newStatus);
          notifyListeners();
        }
      }
    });

    _typingSubscription = _socketService.typingStream.listen((event) {
      if (event['senderId'] == _peerIp && event['recipientId'] == _localIp) {
        _isPeerTyping = event['isTyping'] == true;
        notifyListeners();
      }
    });

    // If not already connected, connect now
    if (!SocketService.isConnected) {
      try {
        await _socketService.connectToHost(peerIp);
        _isConnected = true;
        Logger.log("Connected to $_peerIp");
      } catch (e) {
        Logger.log("❌ Connection error: $e");
        _isConnected = false;
      }
    } else {
      _isConnected = true;
    }

    notifyListeners();
  }

  void sendMessage(String text, {String? attachmentPath, String? attachmentType, bool isViewOnce = false}) async {
    if (text.isEmpty && attachmentPath == null) return;

    if (isBlocked) {
      _sendError = "Cannot send message to a blocked contact.";
      notifyListeners();
      return;
    }

    // Auto-reconnect if needed before sending
    if (!_isConnected) {
      Logger.log("🔄 Not connected, attempting reconnect to $_peerIp...");
      try {
        await _socketService.connectToHost(_peerIp);
        _isConnected = true;
      } catch (e) {
        Logger.log("❌ Reconnect failed: $e");
        // Still add message to local storage with pending status so user doesn't lose it
        _sendError = "Not connected. Message saved locally.";
        notifyListeners();
        return;
      }
    }

    _sendError = null;

    String? servedFileName;
    if (attachmentPath != null) {
      servedFileName = await FileServerService.prepareFileForSending(attachmentPath);
    }

    final messageModel = MessageModel(
      id: DateTime.now().millisecondsSinceEpoch.toString() + _localIp.hashCode.toString(),
      senderId: _localIp,
      senderName: _userName,
      content: text,
      timestamp: DateTime.now(),
      replyToId: _replyingTo?.id,
      replyToContent: _replyingTo?.content,
      replyToSender: _replyingTo?.senderName,
      attachmentName: servedFileName,
      attachmentType: attachmentType,
      attachmentLocalPath: attachmentPath, // local sender path
      isViewOnce: isViewOnce,
    );

    // Save to local storage
    await _chatRepository.saveMessage(_peerIp, messageModel);

    // Add to local list immediately
    _messages.insert(0, messageModel);
    _replyingTo = null;
    notifyListeners();

    // Send to peer
    final payload = messageModel.toJson();
    payload.remove('attachmentLocalPath');
    SocketService.sendMessage(payload);

    Logger.log("Message sent: $text");
  }

  void startReply(MessageModel msg) {
    _replyingTo = msg;
    notifyListeners();
  }

  void cancelReply() {
    _replyingTo = null;
    notifyListeners();
  }

  Future<void> editMessage(String messageId, String newContent) async {
    final index = _messages.indexWhere((m) => m.id == messageId);
    if (index == -1 || !_isConnected) return;

    final msg = _messages[index];
    
    // Enforce 5 min rule
    if (DateTime.now().difference(msg.timestamp).inMinutes > 5) return;

    msg.content = newContent;
    msg.isEdited = true;
    
    await _chatRepository.updateMessage(_peerIp, msg);
    notifyListeners();

    // Send edit command to peer
    final editCmd = MessageModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      senderId: _localIp,
      senderName: _userName,
      content: '[EDIT]',
      timestamp: DateTime.now(),
      replyToId: msg.id,
      replyToContent: newContent,
    );
    SocketService.sendMessage(editCmd.toJson()..['recipientId'] = _peerIp);
  }

  Future<void> deleteMessageForMe(String messageId) async {
    final index = _messages.indexWhere((m) => m.id == messageId);
    if (index == -1) return;

    _messages[index].isDeletedForMe = true;
    await _chatRepository.updateMessage(_peerIp, _messages[index]);
    notifyListeners();
  }

  Future<void> deleteMessageForAll(String messageId) async {
    final index = _messages.indexWhere((m) => m.id == messageId);
    if (index == -1 || !_isConnected) return;

    final msg = _messages[index];
    msg.isDeletedForAll = true;
    
    await _chatRepository.updateMessage(_peerIp, msg);
    notifyListeners();

    // Send delete command to peer
    final delCmd = MessageModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      senderId: _localIp,
      senderName: _userName,
      content: '[DELETE]',
      timestamp: DateTime.now(),
      replyToId: msg.id,
    );
    SocketService.sendMessage(delCmd.toJson()..['recipientId'] = _peerIp);
  }

  Future<void> markAsViewed(String messageId) async {
    final index = _messages.indexWhere((m) => m.id == messageId);
    if (index == -1) return;

    final msg = _messages[index];
    msg.isViewed = true;
    
    // physically delete file
    if (msg.attachmentLocalPath != null) {
      try {
        final f = File(msg.attachmentLocalPath!);
        if (f.existsSync()) f.deleteSync();
      } catch (_) {}
    }
    
    await _chatRepository.updateMessage(_peerIp, msg);
    notifyListeners();

    if (_isConnected) {
      final viewedCmd = MessageModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        senderId: _localIp,
        senderName: _userName,
        content: '[VIEWED]',
        timestamp: DateTime.now(),
        replyToId: msg.id,
      );
      SocketService.sendMessage(viewedCmd.toJson()..['recipientId'] = _peerIp);
    }
  }

  void onTyping(String text) {
    if (!_isConnected) return;
    
    // Send typing = true
    SocketService.sendMessage({
      'type': 'typing',
      'senderId': _localIp,
      'recipientId': _peerIp,
      'isTyping': true,
    });

    // Debounce to send typing = false after 2 seconds of inactivity
    if (_typingDebounceTimer?.isActive ?? false) _typingDebounceTimer!.cancel();
    _typingDebounceTimer = Timer(const Duration(seconds: 2), () {
      SocketService.sendMessage({
        'type': 'typing',
        'senderId': _localIp,
        'recipientId': _peerIp,
        'isTyping': false,
      });
    });
  }

  // --- Star ---
  Future<void> toggleStar(String messageId) async {
    final index = _messages.indexWhere((m) => m.id == messageId);
    if (index == -1) return;

    _messages[index].isStarred = !_messages[index].isStarred;
    await _chatRepository.updateMessage(_peerIp, _messages[index]);
    notifyListeners();
  }

  // --- Forward ---
  void forwardMessage(MessageModel msg) {
    // For now, forward creates a copy in a "forwarded" state
    // In Phase 2, this will open a peer/group picker sheet
    final forwardedMsg = MessageModel(
      id: DateTime.now().millisecondsSinceEpoch.toString() + _localIp.hashCode.toString(),
      senderId: _localIp,
      senderName: _userName,
      content: msg.content,
      timestamp: DateTime.now(),
      attachmentName: msg.attachmentName,
      attachmentType: msg.attachmentType,
      attachmentLocalPath: msg.attachmentLocalPath,
      isForwarded: true,
    );

    _messages.insert(0, forwardedMsg);
    _chatRepository.saveMessage(_peerIp, forwardedMsg);

    final payload = forwardedMsg.toJson();
    payload.remove('attachmentLocalPath');
    SocketService.sendMessage(payload);

    notifyListeners();
  }

  // --- Clear Chat ---
  Future<void> clearChat() async {
    await _chatRepository.clearChat(_peerIp);
    _messages.clear();
    notifyListeners();
  }

  void closeConnection() {
    _isConnected = false;
    notifyListeners();
  }

  @override
  void dispose() {
    SocketService.currentChatPeerIp = null;
    _typingDebounceTimer?.cancel();
    _messageSubscription?.cancel();
    _messageStatusSubscription?.cancel();
    _typingSubscription?.cancel();
    _profileSubscription?.cancel();
    super.dispose();
  }
}
