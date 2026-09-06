import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/message_model.dart';
import '../models/call_log_model.dart';
import '../models/chat_settings_model.dart';
import '../models/group_model.dart';

class ChatRepository {
  static const String _messageKeyPrefix = 'messages_';
  static const String _callHistoryKey = 'call_history';
  static const String _groupsKey = 'groups_list';
  static const String _groupMessageKeyPrefix = 'group_messages_';
  static const int _maxMessages = 500;

  // --- Messages ---

  Future<void> saveMessage(String peerIp, MessageModel message) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_messageKeyPrefix$peerIp';
    
    List<String> history = prefs.getStringList(key) ?? [];
    
    // Check if message already exists (prevent duplicates)
    final existingIndex = history.indexWhere((m) {
      try {
        final decoded = jsonDecode(m);
        return decoded['id'] == message.id;
      } catch (_) {
        return false;
      }
    });
    
    if (existingIndex != -1) {
      // Update existing message
      history[existingIndex] = jsonEncode(message.toJson());
    } else {
      history.add(jsonEncode(message.toJson()));
    }
    
    if (history.length > _maxMessages) {
      history = history.sublist(history.length - _maxMessages);
    }
    
    await prefs.setStringList(key, history);
  }

  Future<void> updateMessage(String peerIp, MessageModel updatedMessage) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_messageKeyPrefix$peerIp';
    
    List<String> history = prefs.getStringList(key) ?? [];
    bool updated = false;

    for (int i = 0; i < history.length; i++) {
      final msgMap = jsonDecode(history[i]);
      if (msgMap['id'] == updatedMessage.id) {
        history[i] = jsonEncode(updatedMessage.toJson());
        updated = true;
        break;
      }
    }
    
    if (updated) {
      await prefs.setStringList(key, history);
    }
  }

  Future<void> updateMessageStatus(String peerIp, String messageId, MessageStatus status) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_messageKeyPrefix$peerIp';
    
    List<String> history = prefs.getStringList(key) ?? [];
    bool updated = false;

    for (int i = 0; i < history.length; i++) {
      final msgMap = jsonDecode(history[i]);
      if (msgMap['id'] == messageId) {
        msgMap['status'] = status.name;
        history[i] = jsonEncode(msgMap);
        updated = true;
        break;
      }
    }
    
    if (updated) {
      await prefs.setStringList(key, history);
    }
  }

  Future<int> getUnreadCount(String peerIp, String localIp) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_messageKeyPrefix$peerIp';
    
    final history = prefs.getStringList(key) ?? [];
    int count = 0;
    for (var m in history) {
      try {
        final msgMap = jsonDecode(m);
        if (msgMap['senderId'] != localIp && msgMap['status'] != 'read') {
          count++;
        }
      } catch (_) {}
    }
    return count;
  }

  Future<List<MessageModel>> getChatHistory(String peerIp) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_messageKeyPrefix$peerIp';
    final settings = await getChatSettings(peerIp);
    
    final history = prefs.getStringList(key) ?? [];
    List<MessageModel> messages = history.map((m) => MessageModel.fromJson(jsonDecode(m))).toList();
    
    if (settings.disappearingTimerHours > 0) {
      final now = DateTime.now();
      final filteredMessages = <MessageModel>[];
      bool changed = false;
      
      for (var msg in messages) {
        final diff = now.difference(msg.timestamp).inHours;
        if (diff >= settings.disappearingTimerHours) {
          changed = true;
          if (msg.attachmentLocalPath != null) {
            try {
              final file = File(msg.attachmentLocalPath!);
              if (file.existsSync()) file.deleteSync();
            } catch (_) {}
          }
        } else {
          filteredMessages.add(msg);
        }
      }
      
      if (changed) {
        messages = filteredMessages;
        await prefs.setStringList(key, messages.map((m) => jsonEncode(m.toJson())).toList());
      }
    }
    
    return messages;
  }

  Future<MessageModel?> getLastMessage(String peerIp) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_messageKeyPrefix$peerIp';
    final history = prefs.getStringList(key) ?? [];
    if (history.isEmpty) return null;
    try {
      return MessageModel.fromJson(jsonDecode(history.last));
    } catch (_) {
      return null;
    }
  }

  Future<List<String>> getRecentPeers() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();
    return keys
        .where((k) => k.startsWith(_messageKeyPrefix) && !k.startsWith(_groupMessageKeyPrefix))
        .map((k) => k.replaceFirst(_messageKeyPrefix, ''))
        .where((k) => k != 'COMMUNITY_ROOM')
        .toList();
  }

  // --- Search ---

  Future<List<MessageModel>> searchMessages(String query) async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();
    final results = <MessageModel>[];
    final lowerQuery = query.toLowerCase();
    
    for (final key in keys) {
      if (!key.startsWith(_messageKeyPrefix)) continue;
      final history = prefs.getStringList(key) ?? [];
      for (final m in history) {
        try {
          final msg = MessageModel.fromJson(jsonDecode(m));
          if (msg.content.toLowerCase().contains(lowerQuery) && 
              !msg.isDeletedForMe && !msg.isDeletedForAll) {
            results.add(msg);
          }
        } catch (_) {}
      }
    }
    return results;
  }

  // --- Starred Messages ---

  Future<List<MessageModel>> getStarredMessages() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();
    final starred = <MessageModel>[];
    
    for (final key in keys) {
      if (!key.startsWith(_messageKeyPrefix)) continue;
      final history = prefs.getStringList(key) ?? [];
      for (final m in history) {
        try {
          final msg = MessageModel.fromJson(jsonDecode(m));
          if (msg.isStarred && !msg.isDeletedForMe && !msg.isDeletedForAll) {
            starred.add(msg);
          }
        } catch (_) {}
      }
    }
    
    starred.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return starred;
  }

  // --- Clear Chat ---

  Future<void> clearChat(String peerIp) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_messageKeyPrefix$peerIp';
    await prefs.remove(key);
  }

  // --- Chat Settings ---

  Future<void> saveChatSettings(String peerIp, ChatSettingsModel settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('chat_settings_$peerIp', jsonEncode(settings.toJson()));
  }

  Future<ChatSettingsModel> getChatSettings(String peerIp) async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('chat_settings_$peerIp');
    if (data != null) {
      return ChatSettingsModel.fromJson(jsonDecode(data));
    }
    return ChatSettingsModel(peerIp: peerIp);
  }

  // --- Groups ---

  Future<void> saveGroup(GroupModel group) async {
    final prefs = await SharedPreferences.getInstance();
    final groups = await getGroups();
    final existingIndex = groups.indexWhere((g) => g.id == group.id);
    if (existingIndex != -1) {
      groups[existingIndex] = group;
    } else {
      groups.add(group);
    }
    await prefs.setStringList(
      _groupsKey,
      groups.map((g) => jsonEncode(g.toJson())).toList(),
    );
  }

  Future<List<GroupModel>> getGroups() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_groupsKey) ?? [];
    return list.map((g) => GroupModel.fromJson(jsonDecode(g))).toList();
  }

  Future<GroupModel?> getGroup(String groupId) async {
    final groups = await getGroups();
    try {
      return groups.firstWhere((g) => g.id == groupId);
    } catch (_) {
      return null;
    }
  }

  Future<void> updateGroup(GroupModel group) async {
    await saveGroup(group);
  }

  Future<void> deleteGroup(String groupId) async {
    final prefs = await SharedPreferences.getInstance();
    final groups = await getGroups();
    groups.removeWhere((g) => g.id == groupId);
    await prefs.setStringList(
      _groupsKey,
      groups.map((g) => jsonEncode(g.toJson())).toList(),
    );
    // Also delete group messages
    await prefs.remove('$_groupMessageKeyPrefix$groupId');
  }

  // --- Group Messages ---

  Future<void> saveGroupMessage(String groupId, MessageModel message) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_groupMessageKeyPrefix$groupId';
    
    List<String> history = prefs.getStringList(key) ?? [];
    history.add(jsonEncode(message.toJson()));
    
    if (history.length > _maxMessages) {
      history = history.sublist(history.length - _maxMessages);
    }
    
    await prefs.setStringList(key, history);
  }

  Future<void> updateGroupMessage(String groupId, MessageModel updatedMessage) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_groupMessageKeyPrefix$groupId';
    
    List<String> history = prefs.getStringList(key) ?? [];
    bool updated = false;

    for (int i = 0; i < history.length; i++) {
      final msgMap = jsonDecode(history[i]);
      if (msgMap['id'] == updatedMessage.id) {
        history[i] = jsonEncode(updatedMessage.toJson());
        updated = true;
        break;
      }
    }
    
    if (updated) {
      await prefs.setStringList(key, history);
    }
  }

  Future<List<MessageModel>> getGroupChatHistory(String groupId) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_groupMessageKeyPrefix$groupId';
    final history = prefs.getStringList(key) ?? [];
    return history.map((m) => MessageModel.fromJson(jsonDecode(m))).toList();
  }

  Future<MessageModel?> getLastGroupMessage(String groupId) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_groupMessageKeyPrefix$groupId';
    final history = prefs.getStringList(key) ?? [];
    if (history.isEmpty) return null;
    try {
      return MessageModel.fromJson(jsonDecode(history.last));
    } catch (_) {
      return null;
    }
  }

  // --- Call History ---

  Future<void> saveCallLog(CallLogModel log) async {
    final prefs = await SharedPreferences.getInstance();
    
    List<String> history = prefs.getStringList(_callHistoryKey) ?? [];
    history.add(jsonEncode(log.toJson()));
    
    if (history.length > 50) {
      history = history.sublist(history.length - 50);
    }
    
    await prefs.setStringList(_callHistoryKey, history);
  }

  Future<List<CallLogModel>> getCallHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final history = prefs.getStringList(_callHistoryKey) ?? [];
    return history.map((l) => CallLogModel.fromJson(jsonDecode(l))).toList();
  }
}
