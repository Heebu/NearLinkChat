import 'dart:convert';
import 'package:stacked/stacked.dart';
import '../../../core/services/socket_service.dart';
import '../../../data/models/message_model.dart';
import '../../../data/models/user_model.dart';


class HomeViewModel extends BaseViewModel {
  final SocketService _socketService = SocketService();

  bool _isConnected = false;
  bool get isConnected => _isConnected;

  List<UserModel> _connectedUsers = [];
  List<UserModel> get connectedUsers => _connectedUsers;

  List<MessageModel> _messages = [];
  List<MessageModel> get messages => _messages;

  Future<void> initSocket() async {
    setBusy(true);
    try {
      await SocketService.startUDP();

      SocketService.setOnMessageHandler(_onSocketMessage);
      SocketService.setOnDisconnectHandler(_onDisconnected);

      _isConnected = true;
      notifyListeners();
    } catch (e) {
      print('Socket connection error: $e');
    }
    setBusy(false);
  }

  void _onSocketMessage(dynamic data) {
    try {
      final decoded = jsonDecode(data);

      switch (decoded['type']) {
        case 'users':
          _connectedUsers = (decoded['data'] as List)
              .map((u) => UserModel.fromJson(u))
              .toList();
          break;

        case 'message':
          _messages.add(MessageModel.fromJson(decoded['data']));
          break;

        case 'update':
        // Optional updates — e.g., status, typing, etc.
          break;
      }

      notifyListeners();
    } catch (e) {
      print('Error handling socket message: $e');
    }
  }

  void sendMessage(String message, {String? to}) {
    final payload = {
      'type': 'message',
      'data': {
        'content': message,
        'to': to,
        'timestamp': DateTime.now().toIso8601String(),
      },
    };
    SocketService.sendMessage(payload);
  }

  void _onDisconnected() {
    _isConnected = false;
    notifyListeners();
  }

  @override
  void dispose() {
    SocketService.disconnect();
    super.dispose();
  }
}
