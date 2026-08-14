import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';
import 'package:uuid/uuid.dart';
import '../../../core/services/socket_service.dart';
import '../../../data/models/group_model.dart';
import '../../../data/repositories/chat_repository.dart';

class CreateGroupViewModel extends BaseViewModel {
  final ChatRepository _chatRepository = ChatRepository();
  final SocketService _socketService = SocketService();
  
  final TextEditingController nameController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  
  final List<String> selectedPeers = [];
  Map<String, String> availablePeers = {};

  CreateGroupViewModel() {
    _loadPeers();
  }

  void _loadPeers() {
    availablePeers = SocketService.connectedPeers;
    notifyListeners();
  }

  void togglePeer(String ip) {
    if (selectedPeers.contains(ip)) {
      selectedPeers.remove(ip);
    } else {
      selectedPeers.add(ip);
    }
    notifyListeners();
  }

  Future<void> createGroup(BuildContext context) async {
    if (nameController.text.trim().isEmpty) return;
    if (selectedPeers.isEmpty) return;

    setBusy(true);

    final String localIp = await _socketService.getLocalIp() ?? 'unknown';
    final String groupId = const Uuid().v4();
    
    // Create member list including self
    final members = List<String>.from(selectedPeers)..add(localIp);

    final group = GroupModel(
      id: groupId,
      name: nameController.text.trim(),
      description: descriptionController.text.trim(),
      creatorId: localIp,
      createdAt: DateTime.now(),
      memberIps: members,
    );

    // Save locally
    await _chatRepository.saveGroup(group);

    // Broadcast to all members
    SocketService.sendMessage({
      'type': 'group_create',
      'group': group.toJson(),
    });

    setBusy(false);
    if (!context.mounted) return;
    Navigator.pop(context, true); // true indicates success
  }

  @override
  void dispose() {
    nameController.dispose();
    descriptionController.dispose();
    super.dispose();
  }
}
