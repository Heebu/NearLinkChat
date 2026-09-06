import 'dart:async';
import 'dart:io';

import 'package:stacked/stacked.dart';
import '../../../data/models/group_model.dart';
import '../../../data/models/message_model.dart';
import '../../../data/repositories/chat_repository.dart';
import '/core/services/socket_service.dart';
import '/core/services/file_server_service.dart';
import '/core/utils/logger.dart';
import '../../../data/sources/local_data_source.dart';

class GroupChatViewModel extends BaseViewModel {
  final SocketService _socketService = SocketService();
  final ChatRepository _chatRepository = ChatRepository();
  
  bool _isConnected = false;
  bool get isConnected => _isConnected;
  
  String _localIp = "Fetching IP...";
  String get localIp => _localIp;
  
  String _userName = "Me";
  late String _groupId;
  String get groupId => _groupId;

  GroupModel? _group;
  GroupModel? get group => _group;

  final List<MessageModel> _messages = [];
  List<MessageModel> get messages => _messages;

  MessageModel? _replyingTo;
  MessageModel? get replyingTo => _replyingTo;

  StreamSubscription? _messageSubscription;
  StreamSubscription? _groupSubscription;

  Future<void> _fetchLocalIp() async {
    try {
      final ip = await _socketService.getLocalIp();
      _localIp = ip ?? "Unknown IP";
    } catch (e) {
      _localIp = "Error: $e";
    }
    notifyListeners();
  }

  Future<void> _loadUserName() async {
    final name = await LocalDataSource().getUserName();
    if (name != null && name.isNotEmpty) {
      _userName = name;
    }
  }

  Future<void> _loadGroup() async {
    _group = await _chatRepository.getGroup(_groupId);
    notifyListeners();
  }

  Future<void> _loadChatHistory() async {
    setBusy(true);
    final history = await _chatRepository.getGroupChatHistory(_groupId);
    _messages.clear();
    // SharedPreferences stores in chronological order, but UI uses reverse: true
    _messages.addAll(history.reversed);
    setBusy(false);
    notifyListeners();
  }

  Future<void> reloadChatHistory() => _loadChatHistory();

  Future<void> openGroup(String groupId) async {
    _groupId = groupId;
    SocketService.currentChatPeerIp = groupId; // Reuse to suppress notification
    Logger.log("Opening group chat for $_groupId...");

    await _fetchLocalIp();
    await _loadUserName();
    await _loadGroup();
    await _loadChatHistory();

    _messageSubscription = _socketService.messageStream.listen((msg) async {
      // Ignore if not for this group
      if (msg.groupId != _groupId) return;
      
      // Skip our own messages echoed back by the server
      if (msg.senderId == _localIp) return;

      // Handle commands (EDIT, DELETE, VIEWED) - same logic as chat_viewmodel
      if (msg.content == '[EDIT]' && msg.replyToId != null) {
        final targetId = msg.replyToId!;
        final index = _messages.indexWhere((m) => m.id == targetId);
        if (index != -1) {
          _messages[index].content = msg.replyToContent ?? '';
          _messages[index].isEdited = true;
          await _chatRepository.updateGroupMessage(_groupId, _messages[index]);
          notifyListeners();
        }
        return;
      }
      
      // Save incoming message to local storage
      await _chatRepository.saveGroupMessage(_groupId, msg);
      
      // Handle attachments
      if (msg.attachmentName != null && msg.attachmentLocalPath == null) {
        final downloadedPath = await FileServerService.downloadFile(msg.senderId, msg.attachmentName!);
        if (downloadedPath != null) {
           msg = msg.copyWith(attachmentLocalPath: downloadedPath);
           // Update message with downloaded path
           // In future, a real DB would be better here. For now we save another copy to end of list which is bad.
        }
      }

      _messages.insert(0, msg);
      notifyListeners();
    });

    _groupSubscription = _socketService.groupManagementStream.listen((event) {
      if (event['type'] == 'group_update' && event['group'] != null) {
        final updatedGroup = GroupModel.fromJson(event['group']);
        if (updatedGroup.id == _groupId) {
          _group = updatedGroup;
          _chatRepository.saveGroup(updatedGroup);
          notifyListeners();
        }
      }
    });

    _isConnected = SocketService.isConnected || SocketService.isHost;
    notifyListeners();
  }

  void sendMessage(String text, {String? attachmentPath, String? attachmentType, bool isViewOnce = false}) async {
    if ((text.isEmpty && attachmentPath == null) || !_isConnected) return;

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
      attachmentLocalPath: attachmentPath,
      isViewOnce: isViewOnce,
      groupId: _groupId, // Important: Mark as group message
    );

    // Save locally
    await _chatRepository.saveGroupMessage(_groupId, messageModel);

    // Update UI
    _messages.insert(0, messageModel);
    _replyingTo = null;
    notifyListeners();

    // Broadcast
    final payload = messageModel.toJson();
    payload.remove('attachmentLocalPath');
    SocketService.sendMessage(payload);

    Logger.log("Group Message sent: $text");
  }

  void startReply(MessageModel msg) {
    _replyingTo = msg;
    notifyListeners();
  }

  void cancelReply() {
    _replyingTo = null;
    notifyListeners();
  }

  Timer? _typingDebounceTimer;
  final bool _isPeerTyping = false;
  bool get isPeerTyping => _isPeerTyping;

  Future<void> editMessage(String messageId, String newContent) async {
    final index = _messages.indexWhere((m) => m.id == messageId);
    if (index == -1 || !_isConnected) return;

    final msg = _messages[index];
    if (DateTime.now().difference(msg.timestamp).inMinutes > 15) return;

    msg.content = newContent;
    msg.isEdited = true;
    
    await _chatRepository.updateGroupMessage(_groupId, msg);
    notifyListeners();

    final editCmd = MessageModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      senderId: _localIp,
      senderName: _userName,
      content: '[EDIT]',
      timestamp: DateTime.now(),
      replyToId: msg.id,
      replyToContent: newContent,
      groupId: _groupId,
    );
    SocketService.sendMessage(editCmd.toJson());
  }

  Future<void> deleteMessageForMe(String messageId) async {
    final index = _messages.indexWhere((m) => m.id == messageId);
    if (index == -1) return;

    _messages[index].isDeletedForMe = true;
    await _chatRepository.updateGroupMessage(_groupId, _messages[index]);
    notifyListeners();
  }

  Future<void> deleteMessageForAll(String messageId) async {
    final index = _messages.indexWhere((m) => m.id == messageId);
    if (index == -1 || !_isConnected) return;

    final msg = _messages[index];
    msg.isDeletedForAll = true;
    
    await _chatRepository.updateGroupMessage(_groupId, msg);
    notifyListeners();

    final delCmd = MessageModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      senderId: _localIp,
      senderName: _userName,
      content: '[DELETE]',
      timestamp: DateTime.now(),
      replyToId: msg.id,
      groupId: _groupId,
    );
    SocketService.sendMessage(delCmd.toJson());
  }

  Future<void> markAsViewed(String messageId) async {
    final index = _messages.indexWhere((m) => m.id == messageId);
    if (index == -1) return;

    final msg = _messages[index];
    msg.isViewed = true;
    
    if (msg.attachmentLocalPath != null) {
      try {
        final f = File(msg.attachmentLocalPath!);
        if (f.existsSync()) f.deleteSync();
      } catch (_) {}
    }
    
    await _chatRepository.updateGroupMessage(_groupId, msg);
    notifyListeners();

    if (_isConnected) {
      final viewedCmd = MessageModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        senderId: _localIp,
        senderName: _userName,
        content: '[VIEWED]',
        timestamp: DateTime.now(),
        replyToId: msg.id,
        groupId: _groupId,
      );
      SocketService.sendMessage(viewedCmd.toJson());
    }
  }

  void onTyping(String text) {
    if (!_isConnected) return;
    
    SocketService.sendMessage({
      'type': 'typing',
      'senderId': _localIp,
      'groupId': _groupId,
      'isTyping': true,
    });

    if (_typingDebounceTimer?.isActive ?? false) _typingDebounceTimer!.cancel();
    _typingDebounceTimer = Timer(const Duration(seconds: 2), () {
      SocketService.sendMessage({
        'type': 'typing',
        'senderId': _localIp,
        'groupId': _groupId,
        'isTyping': false,
      });
    });
  }

  Future<void> toggleStar(String messageId) async {
    final index = _messages.indexWhere((m) => m.id == messageId);
    if (index == -1) return;

    _messages[index].isStarred = !_messages[index].isStarred;
    await _chatRepository.updateMessage(_groupId, _messages[index]);
    notifyListeners();
  }

  void forwardMessage(MessageModel msg) {
    sendMessage(msg.content, attachmentPath: msg.attachmentLocalPath, attachmentType: msg.attachmentType);
  }

  Future<void> clearChat() async {
    await _chatRepository.clearChat(_groupId);
    _messages.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    SocketService.currentChatPeerIp = null;
    _messageSubscription?.cancel();
    _groupSubscription?.cancel();
    _typingDebounceTimer?.cancel();
    super.dispose();
  }
}
