import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';
import '../../../data/models/group_model.dart';
import '../../../data/repositories/chat_repository.dart';
import '../../../core/services/socket_service.dart';

class GroupInfoViewModel extends BaseViewModel {
  final ChatRepository _chatRepository = ChatRepository();
  final SocketService _socketService = SocketService();

  GroupModel? _group;
  GroupModel? get group => _group;

  String _localIp = '';
  String get localIp => _localIp;

  bool get isAdmin => _group?.isAdmin(localIp) ?? false;
  bool get isCreator => _group?.isCreator(localIp) ?? false;

  final Map<String, String> _availablePeers = {};
  Map<String, String> get availablePeers => _availablePeers;

  Future<void> init(String groupId) async {
    setBusy(true);
    _localIp = await _socketService.getLocalIp() ?? '';
    _group = await _chatRepository.getGroup(groupId);
    
    // Subscribe to group updates to keep UI synced
    _socketService.groupManagementStream.listen((event) async {
      if ((event['type'] == 'group_update' || event['type'] == 'group_create') && event['group'] != null) {
        final updatedGroup = GroupModel.fromJson(event['group']);
        if (updatedGroup.id == groupId) {
          _group = updatedGroup;
          notifyListeners();
        }
      }
    });

    _socketService.discoveredPeersStream.listen((peer) {
      if (peer['ip'] != null) {
        _availablePeers[peer['ip']!] = peer['name'] ?? peer['ip']!;
        notifyListeners();
      }
    });
    
    setBusy(false);
  }

  Future<void> updateGroupInfo(String name, String description) async {
    if (_group == null || !isAdmin) return;
    
    final updatedGroup = _group!.copyWith(
      name: name,
      description: description,
    );
    
    await _chatRepository.saveGroup(updatedGroup);
    _group = updatedGroup;
    notifyListeners();

    SocketService.sendMessage({'type': 'group_update', 'group': updatedGroup.toJson()});
  }

  Future<void> addMember(String ip) async {
    if (_group == null || !isAdmin || _group!.memberIps.contains(ip)) return;

    final updatedMembers = List<String>.from(_group!.memberIps)..add(ip);
    final updatedGroup = _group!.copyWith(memberIps: updatedMembers);

    await _chatRepository.saveGroup(updatedGroup);
    _group = updatedGroup;
    notifyListeners();

    SocketService.sendMessage({'type': 'group_update', 'group': updatedGroup.toJson()});
  }

  Future<void> removeMember(String ip) async {
    if (_group == null || !isAdmin || !_group!.memberIps.contains(ip)) return;

    final updatedMembers = List<String>.from(_group!.memberIps)..remove(ip);
    final updatedAdmins = List<String>.from(_group!.adminIps)..remove(ip);
    
    final updatedGroup = _group!.copyWith(
      memberIps: updatedMembers,
      adminIps: updatedAdmins,
    );

    await _chatRepository.saveGroup(updatedGroup);
    _group = updatedGroup;
    notifyListeners();

    SocketService.sendMessage({'type': 'group_update', 'group': updatedGroup.toJson()});
  }

  Future<void> leaveGroup(BuildContext context) async {
    if (_group == null) return;
    
    // Optional: Prompt if creator, transfer ownership? For simplicity just leave.
    final updatedMembers = List<String>.from(_group!.memberIps)..remove(localIp);
    final updatedAdmins = List<String>.from(_group!.adminIps)..remove(localIp);
    
    final updatedGroup = _group!.copyWith(
      memberIps: updatedMembers,
      adminIps: updatedAdmins,
    );

    // Broadcast that we left, so others update their DB
    SocketService.sendMessage({'type': 'group_update', 'group': updatedGroup.toJson()});
    
    // Local DB cleanup
    await _chatRepository.deleteGroup(_group!.id);
    
    if (context.mounted) {
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  }

  Future<void> deleteGroup(BuildContext context) async {
    if (_group == null || !isCreator) return;
    
    SocketService.sendMessage({'type': 'group_delete', 'groupId': _group!.id});
    await _chatRepository.deleteGroup(_group!.id);
    
    if (context.mounted) {
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  }
}
