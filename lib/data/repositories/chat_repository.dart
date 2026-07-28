import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/message_model.dart';
import '../models/call_log_model.dart';
import '../models/chat_settings_model.dart';

class ChatRepository {
  static const String _messageKeyPrefix = 'messages_';
  static const String _callHistoryKey = 'call_history';

  // --- Messages ---

  Future<void> saveMessage(String peerIp, MessageModel message) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_messageKeyPrefix$peerIp';
    
    List<String> history = prefs.getStringList(key) ?? [];
    history.add(jsonEncode(message.toJson()));
    
    // Limit history to last 100 messages for performance if using SharedPreferences
    if (history.length > 100) {
      history = history.sublist(history.length - 100);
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
        break; // Assume IDs are unique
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
        // It's unread if sent by them and we haven't marked it read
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
          // Note: if there's an attachment, we should physically delete it. 
          // However, for simplicity here we just drop it from history.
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

  Future<List<String>> getRecentPeers() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();
    return keys
        .where((k) => k.startsWith(_messageKeyPrefix))
        .map((k) => k.replaceFirst(_messageKeyPrefix, ''))
        .toList();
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
