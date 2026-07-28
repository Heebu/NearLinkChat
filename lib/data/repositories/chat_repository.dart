import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/message_model.dart';
import '../models/call_log_model.dart';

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

  Future<List<MessageModel>> getChatHistory(String peerIp) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_messageKeyPrefix$peerIp';
    
    final history = prefs.getStringList(key) ?? [];
    return history.map((m) => MessageModel.fromJson(jsonDecode(m))).toList();
  }

  Future<List<String>> getRecentPeers() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();
    return keys
        .where((k) => k.startsWith(_messageKeyPrefix))
        .map((k) => k.replaceFirst(_messageKeyPrefix, ''))
        .toList();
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
