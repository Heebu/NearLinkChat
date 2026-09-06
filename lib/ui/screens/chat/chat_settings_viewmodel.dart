import 'dart:async';
import 'package:stacked/stacked.dart';
import '../../../data/models/chat_settings_model.dart';
import '../../../data/models/message_model.dart';
import '../../../data/repositories/chat_repository.dart';
import '../../../data/sources/local_data_source.dart';
import '../../../core/services/socket_service.dart';

class ChatSettingsViewModel extends BaseViewModel {
  final ChatRepository _chatRepository = ChatRepository();
  
  final String peerIp;
  final String peerName;
  late String currentPeerName;
  String? peerAvatar;
  StreamSubscription? _profileSubscription;
  late ChatSettingsModel settings;
  List<MessageModel> mediaMessages = [];
  List<MessageModel> starredMessages = [];
  int starredCount = 0;

  ChatSettingsViewModel({required this.peerIp, required this.peerName}) {
    currentPeerName = peerName;
  }

  Future<void> init() async {
    setBusy(true);
    settings = await _chatRepository.getChatSettings(peerIp);

    final savedName = await LocalDataSource().getPeerName(peerIp);
    if (savedName != null && savedName.isNotEmpty) {
      currentPeerName = savedName;
    }
    peerAvatar = await LocalDataSource().getPeerAvatar(peerIp);

    _profileSubscription = SocketService().profileUpdateStream.listen((update) {
      if (update['ip'] == peerIp) {
        if (update['name'] != null && (update['name'] as String).isNotEmpty) {
          currentPeerName = update['name'] as String;
        }
        if (update['avatarPath'] != null) {
          peerAvatar = update['avatarPath'] as String;
        }
        notifyListeners();
      }
    });
    
    // Fetch chat history to find media and starred messages
    final history = await _chatRepository.getChatHistory(peerIp);
    mediaMessages = history.where((m) => m.attachmentLocalPath != null && !m.isDeletedForAll && !m.isDeletedForMe).toList();
    starredMessages = history.where((m) => m.isStarred && !m.isDeletedForAll && !m.isDeletedForMe).toList();
    starredCount = starredMessages.length;
    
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

  Future<void> toggleBlock() async {
    settings = settings.copyWith(isBlocked: !settings.isBlocked);
    await _chatRepository.saveChatSettings(peerIp, settings);
    notifyListeners();
  }

  Future<void> unstarMessage(MessageModel message) async {
    message.isStarred = false;
    await _chatRepository.updateMessage(peerIp, message);
    starredMessages.removeWhere((m) => m.id == message.id);
    starredCount = starredMessages.length;
    notifyListeners();
  }

  Future<void> clearChat() async {
    await _chatRepository.clearChat(peerIp);
    mediaMessages.clear();
    starredMessages.clear();
    starredCount = 0;
    notifyListeners();
  }

  @override
  void dispose() {
    _profileSubscription?.cancel();
    super.dispose();
  }
}
