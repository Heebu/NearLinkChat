import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:get/get.dart';
import '../../core/constants/app_color.dart';
import '../../core/services/socket_service.dart';
import '../../data/models/message_model.dart';
import '../../data/repositories/chat_repository.dart';
import '../../data/sources/local_data_source.dart';

class ForwardTarget {
  final String id;
  final String title;
  final String subtitle;
  final String? avatar;
  final bool isGroup;
  final bool isCommunity;
  final bool isOnline;

  ForwardTarget({
    required this.id,
    required this.title,
    required this.subtitle,
    this.avatar,
    this.isGroup = false,
    this.isCommunity = false,
    this.isOnline = false,
  });
}

class ForwardMessageSheet extends StatefulWidget {
  final MessageModel message;

  const ForwardMessageSheet({super.key, required this.message});

  static Future<bool?> show(BuildContext context, MessageModel message) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => ForwardMessageSheet(message: message),
    );
  }

  @override
  State<ForwardMessageSheet> createState() => _ForwardMessageSheetState();
}

class _ForwardMessageSheetState extends State<ForwardMessageSheet> {
  final ChatRepository _chatRepo = ChatRepository();
  final TextEditingController _searchController = TextEditingController();

  List<ForwardTarget> _allTargets = [];
  List<ForwardTarget> _filteredTargets = [];
  bool _isLoading = true;
  String _sendingToId = '';

  @override
  void initState() {
    super.initState();
    _loadTargets();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) {
      setState(() => _filteredTargets = List.from(_allTargets));
    } else {
      setState(() {
        _filteredTargets = _allTargets.where((t) {
          return t.title.toLowerCase().contains(query) ||
              t.subtitle.toLowerCase().contains(query);
        }).toList();
      });
    }
  }

  Future<void> _loadTargets() async {
    setState(() => _isLoading = true);
    final targets = <ForwardTarget>[];

    // 1. Community Room
    targets.add(ForwardTarget(
      id: 'COMMUNITY_ROOM',
      title: 'Community Room',
      subtitle: 'Public Channel',
      isCommunity: true,
    ));

    // 2. Custom Groups
    try {
      final groups = await _chatRepo.getGroups();
      for (final g in groups) {
        targets.add(ForwardTarget(
          id: g.id,
          title: g.name,
          subtitle: '${g.memberIps.length} members',
          avatar: g.avatarPath,
          isGroup: true,
        ));
      }
    } catch (_) {}

    // 3. Direct contacts (connected peers + recent chat history)
    try {
      final connected = SocketService.connectedPeers;
      final recentIps = await _chatRepo.getRecentPeers();
      final peerIps = <String>{...connected.keys, ...recentIps};

      final localIp = await SocketService().getLocalIp();

      for (final ip in peerIps) {
        if (ip == localIp || ip == 'COMMUNITY_ROOM') continue;
        final savedName = await LocalDataSource().getPeerName(ip);
        final name = connected[ip] ?? savedName ?? ip;
        final avatar = await LocalDataSource().getPeerAvatar(ip);
        final isOnline = connected.containsKey(ip);

        targets.add(ForwardTarget(
          id: ip,
          title: name,
          subtitle: isOnline ? 'Online • $ip' : ip,
          avatar: avatar,
          isOnline: isOnline,
        ));
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _allTargets = targets;
        _filteredTargets = targets;
        _isLoading = false;
      });
    }
  }

  Future<void> _forwardTo(ForwardTarget target) async {
    if (_sendingToId.isNotEmpty) return;
    setState(() => _sendingToId = target.id);

    try {
      final localIp = await SocketService().getLocalIp() ?? 'Me';
      final userName = await LocalDataSource().getUserName() ?? 'Me';
      final forwardId = '${DateTime.now().millisecondsSinceEpoch}_${localIp.hashCode}';

      final forwardedMsg = MessageModel(
        id: forwardId,
        senderId: localIp,
        senderName: userName,
        content: widget.message.content,
        timestamp: DateTime.now(),
        status: MessageStatus.sent,
        attachmentName: widget.message.attachmentName,
        attachmentType: widget.message.attachmentType,
        attachmentLocalPath: widget.message.attachmentLocalPath,
        isForwarded: true,
        groupId: target.isCommunity ? 'COMMUNITY_ROOM' : (target.isGroup ? target.id : null),
      );

      final payload = forwardedMsg.toJson();
      payload.remove('attachmentLocalPath');

      if (target.isCommunity) {
        await _chatRepo.saveMessage('COMMUNITY_ROOM', forwardedMsg);
        await SocketService.sendMessage(payload);
      } else if (target.isGroup) {
        await _chatRepo.saveGroupMessage(target.id, forwardedMsg);
        await SocketService.sendMessage(payload);
      } else {
        await _chatRepo.saveMessage(target.id, forwardedMsg);
        payload['recipientId'] = target.id;
        await SocketService.sendMessage(payload);
      }

      if (mounted) {
        Navigator.pop(context, true);
        Get.snackbar(
          'Forwarded',
          'Message forwarded to ${target.title}',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.black87,
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
          margin: const EdgeInsets.all(12),
          borderRadius: 12,
          icon: const Icon(Icons.check_circle, color: AppColors.primary),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _sendingToId = '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to forward: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.lightTextPrimary;
    final subColor = isDark ? AppColors.textSecondary : AppColors.lightTextSecondary;

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.grey.shade400,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Row(
                children: [
                  const Icon(Icons.shortcut_rounded, color: AppColors.primary, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Forward Message',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: subColor),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkBackground : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark ? Colors.white10 : Colors.grey.shade300,
                  ),
                ),
                child: TextField(
                  controller: _searchController,
                  style: GoogleFonts.poppins(color: textColor, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Search people or groups...',
                    hintStyle: GoogleFonts.poppins(color: subColor, fontSize: 14),
                    prefixIcon: Icon(Icons.search, color: subColor, size: 20),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _filteredTargets.isEmpty
                      ? Center(
                          child: Text(
                            'No recipients found',
                            style: GoogleFonts.poppins(color: subColor, fontSize: 14),
                          ),
                        )
                      : ListView.separated(
                          controller: scrollController,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: _filteredTargets.length,
                          separatorBuilder: (_, __) => Divider(
                            color: isDark ? Colors.white10 : Colors.grey.shade200,
                            height: 1,
                            indent: 72,
                          ),
                          itemBuilder: (context, index) {
                            final target = _filteredTargets[index];
                            final isSending = _sendingToId == target.id;

                            Widget leadingWidget;
                            if (target.isCommunity) {
                              leadingWidget = CircleAvatar(
                                radius: 22,
                                backgroundColor: AppColors.primary.withValues(alpha: 0.18),
                                child: const Icon(Icons.public_rounded, color: AppColors.primary, size: 24),
                              );
                            } else if (target.isGroup) {
                              leadingWidget = CircleAvatar(
                                radius: 22,
                                backgroundColor: Colors.orange.withValues(alpha: 0.18),
                                backgroundImage: (target.avatar != null && target.avatar!.isNotEmpty)
                                    ? FileImage(File(target.avatar!))
                                    : null,
                                child: (target.avatar == null || target.avatar!.isEmpty)
                                    ? const Icon(Icons.groups_rounded, color: Colors.orange, size: 24)
                                    : null,
                              );
                            } else {
                              leadingWidget = Stack(
                                children: [
                                  CircleAvatar(
                                    radius: 22,
                                    backgroundColor: isDark ? Colors.white12 : Colors.grey.shade300,
                                    backgroundImage: (target.avatar != null && target.avatar!.isNotEmpty)
                                        ? FileImage(File(target.avatar!))
                                        : null,
                                    child: (target.avatar == null || target.avatar!.isEmpty)
                                        ? Text(
                                            target.title.isNotEmpty ? target.title[0].toUpperCase() : '?',
                                            style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
                                          )
                                        : null,
                                  ),
                                  if (target.isOnline)
                                    Positioned(
                                      bottom: 0,
                                      right: 0,
                                      child: Container(
                                        width: 12,
                                        height: 12,
                                        decoration: BoxDecoration(
                                          color: Colors.greenAccent.shade700,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: isDark ? AppColors.darkSurface : Colors.white,
                                            width: 2,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            }

                            return ListTile(
                              leading: leadingWidget,
                              title: Text(
                                target.title,
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w600,
                                  color: textColor,
                                  fontSize: 15,
                                ),
                              ),
                              subtitle: Text(
                                target.subtitle,
                                style: GoogleFonts.poppins(
                                  color: subColor,
                                  fontSize: 12,
                                ),
                              ),
                              trailing: isSending
                                  ? const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Text(
                                        'Send',
                                        style: GoogleFonts.poppins(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                              onTap: isSending ? null : () => _forwardTo(target),
                            );
                          },
                        ),
            ),
          ],
        );
      },
    );
  }
}
