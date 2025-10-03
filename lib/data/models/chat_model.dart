import 'message_model.dart';
import 'device_model.dart';

class ChatModel {
  final DeviceModel peer;
  final List<MessageModel> messages;

  ChatModel({
    required this.peer,
    required this.messages,
  });
}
