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
  int starredCount = 0;

  ChatSettingsViewModel({required this.peerIp, required this.peerName});

  Future<void> init() async {
    setBusy(true);
    settings = await _chatRepository.getChatSettings(peerIp);
    
    // Fetch chat history to find media and starred messages
    final history = await _chatRepository.getChatHistory(peerIp);
    mediaMessages = history.where((m) => m.attachmentLocalPath != null && !m.isDeletedForAll && !m.isDeletedForMe).toList();
    starredCount = history.where((m) => m.isStarred).length;
    
    setBusy(false);
  }

  Future<void> updateDisappearingTimer(int hours) async {
    settings = settings.copyWith(disappearingTimerHours: hours);
    await _chatRepository.saveChatSettings(peerIp, settings);
    notifyListeners();
  }

  Future<void> toggleMute() async {
    settings = settings.copyWith(isMuted: !settings.isMuted);
    await _chatRepository.saveChatSettings(peerIp, settings);
    notifyListeners();
  }

  Future<void> clearChat() async {
    await _chatRepository.clearChat(peerIp);
    mediaMessages.clear();
    starredCount = 0;
    notifyListeners();
  }
}
