import 'package:stacked/stacked.dart';
import '../../../data/models/chat_settings_model.dart';
import '../../../data/models/message_model.dart';
import '../../../data/repositories/chat_repository.dart';

class ChatSettingsViewModel extends BaseViewModel {
  final ChatRepository _chatRepository = ChatRepository();
  
  final String peerIp;
  final String peerName;
  late ChatSettingsModel settings;
  List<MessageModel> mediaMessages = [];

  ChatSettingsViewModel({required this.peerIp, required this.peerName});

  Future<void> init() async {
    setBusy(true);
    settings = await _chatRepository.getChatSettings(peerIp);
    
    // Fetch chat history to find media and docs
    final history = await _chatRepository.getChatHistory(peerIp);
    mediaMessages = history.where((m) => m.attachmentLocalPath != null && !m.isDeletedForAll && !m.isDeletedForMe).toList();
    
    setBusy(false);
  }

  Future<void> updateDisappearingTimer(int hours) async {
    settings = ChatSettingsModel(
      peerIp: settings.peerIp,
      disappearingTimerHours: hours,
      customName: settings.customName,
    );
    await _chatRepository.saveChatSettings(peerIp, settings);
    notifyListeners();
  }
}
