import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:stacked/stacked.dart';
import '../../../core/constants/app_color.dart';
import '../../../data/models/message_model.dart';
import '../call/call_view.dart';
import 'chat_settings_viewmodel.dart';

class ChatSettingsView extends StatelessWidget {
  final String peerIp;
  final String peerName;

  const ChatSettingsView({super.key, required this.peerIp, required this.peerName});

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<ChatSettingsViewModel>.reactive(
      viewModelBuilder: () => ChatSettingsViewModel(peerIp: peerIp, peerName: peerName),
      onViewModelReady: (model) => model.init(),
      builder: (context, model, child) {
        return Scaffold(
          backgroundColor: AppColors.darkBackground,
          body: model.isBusy
              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
              : CustomScrollView(
                  slivers: [
                    // Profile Header
                    SliverAppBar(
                      expandedHeight: 260,
                      pinned: true,
                      backgroundColor: AppColors.darkSurface,
                      leading: IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                      flexibleSpace: FlexibleSpaceBar(
                        background: Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [AppColors.darkSurface, AppColors.darkBackground],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(height: 60),
                              CircleAvatar(
                                radius: 56,
                                backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                                backgroundImage: model.peerAvatar != null && File(model.peerAvatar!).existsSync()
                                    ? FileImage(File(model.peerAvatar!))
                                    : null,
                                child: (model.peerAvatar != null && File(model.peerAvatar!).existsSync())
                                    ? null
                                    : Text(
                                        model.currentPeerName.isNotEmpty ? model.currentPeerName[0].toUpperCase() : '?',
                                        style: GoogleFonts.poppins(fontSize: 40, color: AppColors.primary, fontWeight: FontWeight.bold),
                                      ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                model.currentPeerName,
                                style: GoogleFonts.poppins(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                peerIp,
                                style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Quick Actions
                    SliverToBoxAdapter(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: AppColors.darkSurface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _quickAction(
                              Icons.call,
                              'Call',
                              AppColors.primary,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => CallView(
                                      peerIp: peerIp,
                                      peerName: model.currentPeerName,
                                      isVideo: false,
                                    ),
                                  ),
                                );
                              },
                            ),
                            _quickAction(
                              Icons.videocam,
                              'Video',
                              AppColors.primary,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => CallView(
                                      peerIp: peerIp,
                                      peerName: model.currentPeerName,
                                      isVideo: true,
                                    ),
                                  ),
                                );
                              },
                            ),
                            _quickAction(
                              Icons.search,
                              'Search',
                              AppColors.primary,
                              onTap: () => Navigator.pop(context, 'search'),
                            ),
                            _quickAction(
                              model.settings.isMuted ? Icons.volume_off : Icons.volume_up,
                              model.settings.isMuted ? 'Unmute' : 'Mute',
                              model.settings.isMuted ? AppColors.error : AppColors.primary,
                              onTap: () async {
                                await model.toggleMute();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(model.settings.isMuted ? 'Notifications muted for this chat' : 'Notifications unmuted'),
                                      duration: const Duration(seconds: 2),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Disappearing Messages
                    SliverToBoxAdapter(
                      child: _buildSection(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.timer_outlined, color: AppColors.textSecondary),
                            title: Text("Disappearing Messages", style: GoogleFonts.poppins(color: Colors.white, fontSize: 15)),
                            subtitle: Text(
                              _getTimerText(model.settings.disappearingTimerHours),
                              style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 12),
                            ),
                            trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                            onTap: () => _showDisappearingTimerDialog(context, model),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                          ),
                        ],
                      ),
                    ),

                    // Media Gallery
                    SliverToBoxAdapter(
                      child: _buildSection(
                        children: [
                          InkWell(
                            onTap: () => _showAllMediaDialog(context, model),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    "Media, Links, and Docs",
                                    style: GoogleFonts.poppins(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        "${model.mediaMessages.length}",
                                        style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 13),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(Icons.chevron_right, color: AppColors.textSecondary, size: 18),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (model.mediaMessages.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(left: 16, bottom: 16),
                              child: Text("No media shared yet", style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 13)),
                            )
                          else
                            SizedBox(
                              height: 90,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                itemCount: model.mediaMessages.length,
                                itemBuilder: (context, index) {
                                  final msg = model.mediaMessages[index];
                                  return GestureDetector(
                                    onTap: () => _openMediaPreview(context, msg),
                                    child: _buildMediaThumbnail(msg),
                                  );
                                },
                              ),
                            ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),

                    // Starred Messages
                    SliverToBoxAdapter(
                      child: _buildSection(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.star, color: AppColors.starColor),
                            title: Text("Starred Messages", style: GoogleFonts.poppins(color: Colors.white, fontSize: 15)),
                            subtitle: Text(
                              "${model.starredCount} starred",
                              style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 12),
                            ),
                            trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                            onTap: () => _showStarredMessagesDialog(context, model),
                          ),
                        ],
                      ),
                    ),

                    // Danger Zone
                    SliverToBoxAdapter(
                      child: _buildSection(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.delete_sweep, color: AppColors.error),
                            title: Text("Clear Chat", style: GoogleFonts.poppins(color: AppColors.error, fontSize: 15)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                            onTap: () => _showClearConfirmation(context, model),
                          ),
                          const Divider(color: AppColors.divider, height: 1, indent: 56),
                          ListTile(
                            leading: Icon(
                              model.settings.isBlocked ? Icons.check_circle_outline : Icons.block,
                              color: model.settings.isBlocked ? AppColors.online : AppColors.error,
                            ),
                            title: Text(
                              model.settings.isBlocked ? "Unblock Contact" : "Block Contact",
                              style: GoogleFonts.poppins(
                                color: model.settings.isBlocked ? AppColors.online : AppColors.error,
                                fontSize: 15,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                            onTap: () => _showBlockConfirmation(context, model),
                          ),
                        ],
                      ),
                    ),

                    const SliverToBoxAdapter(child: SizedBox(height: 40)),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildMediaThumbnail(MessageModel msg) {
    if (msg.isViewOnce) {
      return Container(
        width: 90,
        height: 90,
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          color: AppColors.darkElevated,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(child: Icon(Icons.visibility_off, color: AppColors.textSecondary, size: 30)),
      );
    }
    if (msg.attachmentType == 'image' && msg.attachmentLocalPath != null) {
      return Container(
        width: 90,
        height: 90,
        margin: const EdgeInsets.only(right: 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(
            File(msg.attachmentLocalPath!),
            fit: BoxFit.cover,
            errorBuilder: (c, e, s) => Container(
              color: AppColors.darkElevated,
              child: const Icon(Icons.broken_image, color: AppColors.textSecondary),
            ),
          ),
        ),
      );
    }
    return Container(
      width: 90,
      height: 90,
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.darkElevated,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            msg.attachmentType == 'audio' ? Icons.audiotrack : Icons.insert_drive_file,
            color: AppColors.primary,
            size: 28,
          ),
          const SizedBox(height: 4),
          Text(
            msg.attachmentName ?? 'File',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(color: Colors.white, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _quickAction(IconData icon, String label, Color color, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 6),
          Text(label, style: GoogleFonts.poppins(color: color, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildSection({required List<Widget> children}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Material(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Column(children: children),
      ),
    );
  }

  String _getTimerText(int hours) {
    if (hours == 0) return "Off";
    if (hours == 24) return "24 hours";
    if (hours == 168) return "7 days";
    if (hours == 2160) return "90 days";
    return "$hours hours";
  }

  void _showDisappearingTimerDialog(BuildContext context, ChatSettingsViewModel model) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.darkSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text("Disappearing Messages", style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Messages will be deleted after the selected time",
              style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 16),
            _timerOption(context, model, "Off", 0),
            _timerOption(context, model, "24 hours", 24),
            _timerOption(context, model, "7 days", 168),
            _timerOption(context, model, "90 days", 2160),
          ],
        ),
      ),
    );
  }

  Widget _timerOption(BuildContext context, ChatSettingsViewModel model, String label, int hours) {
    final isSelected = model.settings.disappearingTimerHours == hours;
    return ListTile(
      title: Text(label, style: GoogleFonts.poppins(color: Colors.white)),
      trailing: Icon(
        isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        color: isSelected ? AppColors.primary : Colors.grey,
      ),
      onTap: () {
        model.updateDisappearingTimer(hours);
        Navigator.pop(context);
      },
    );
  }

  void _showClearConfirmation(BuildContext context, ChatSettingsViewModel model) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.darkSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text("Clear Chat", style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
        content: Text(
          "Are you sure you want to delete all messages in this chat? This action cannot be undone.",
          style: GoogleFonts.poppins(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () async {
              await model.clearChat();
              if (dialogCtx.mounted) {
                Navigator.pop(dialogCtx);
              }
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Chat cleared'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            child: const Text('Clear', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  void _showBlockConfirmation(BuildContext context, ChatSettingsViewModel model) {
    final willBlock = !model.settings.isBlocked;
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.darkSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          willBlock ? "Block $peerName?" : "Unblock $peerName?",
          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        content: Text(
          willBlock
              ? "Blocked contacts will no longer be able to send you messages or call you."
              : "You will be able to send and receive messages and calls with $peerName again.",
          style: GoogleFonts.poppins(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () async {
              await model.toggleBlock();
              if (dialogCtx.mounted) {
                Navigator.pop(dialogCtx);
              }
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(willBlock ? '$peerName blocked' : '$peerName unblocked'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            child: Text(
              willBlock ? 'Block' : 'Unblock',
              style: TextStyle(color: willBlock ? AppColors.error : AppColors.online),
            ),
          ),
        ],
      ),
    );
  }

  void _openMediaPreview(BuildContext context, MessageModel msg) {
    showDialog(
      context: context,
      builder: (previewCtx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black.withValues(alpha: 0.7),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(previewCtx),
            ),
            title: Text(
              msg.attachmentName ?? (msg.attachmentType == 'image' ? 'Photo' : 'Attachment'),
              style: GoogleFonts.poppins(color: Colors.white, fontSize: 16),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Text(
                    DateFormat.yMMMd().add_jm().format(msg.timestamp),
                    style: GoogleFonts.poppins(color: Colors.white70, fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
          body: Center(
            child: msg.attachmentType == 'image' &&
                    msg.attachmentLocalPath != null &&
                    File(msg.attachmentLocalPath!).existsSync()
                ? InteractiveViewer(
                    panEnabled: true,
                    minScale: 0.5,
                    maxScale: 4.0,
                    child: Image.file(File(msg.attachmentLocalPath!), fit: BoxFit.contain),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        msg.attachmentType == 'audio' ? Icons.audiotrack : Icons.insert_drive_file,
                        size: 72,
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Text(
                          msg.attachmentName ?? 'File',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      ),
                      if (msg.attachmentLocalPath != null) ...[
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Text(
                            msg.attachmentLocalPath!,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 12),
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  void _showAllMediaDialog(BuildContext context, ChatSettingsViewModel model) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.darkSurface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.65,
          minChildSize: 0.35,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) {
            return Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Media, Links, and Docs (${model.mediaMessages.length})",
                        style: GoogleFonts.poppins(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: AppColors.textSecondary),
                        onPressed: () => Navigator.pop(sheetCtx),
                      ),
                    ],
                  ),
                ),
                const Divider(color: AppColors.divider, height: 1),
                Expanded(
                  child: model.mediaMessages.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.perm_media_outlined, color: AppColors.textSecondary, size: 48),
                              const SizedBox(height: 12),
                              Text(
                                "No media shared yet",
                                style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 14),
                              ),
                            ],
                          ),
                        )
                      : GridView.builder(
                          controller: scrollController,
                          padding: const EdgeInsets.all(12),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                          itemCount: model.mediaMessages.length,
                          itemBuilder: (context, index) {
                            final msg = model.mediaMessages[index];
                            return GestureDetector(
                              onTap: () => _openMediaPreview(context, msg),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  color: AppColors.darkElevated,
                                  child: msg.attachmentType == 'image' &&
                                          msg.attachmentLocalPath != null &&
                                          File(msg.attachmentLocalPath!).existsSync()
                                      ? Image.file(
                                          File(msg.attachmentLocalPath!),
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => const Center(
                                            child: Icon(Icons.broken_image, color: AppColors.textSecondary),
                                          ),
                                        )
                                      : Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              msg.attachmentType == 'audio' ? Icons.audiotrack : Icons.insert_drive_file,
                                              color: AppColors.primary,
                                              size: 32,
                                            ),
                                            const SizedBox(height: 4),
                                            Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 4),
                                              child: Text(
                                                msg.attachmentName ?? 'File',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                textAlign: TextAlign.center,
                                                style: GoogleFonts.poppins(color: Colors.white, fontSize: 10),
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showStarredMessagesDialog(BuildContext context, ChatSettingsViewModel model) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.darkSurface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          return DraggableScrollableSheet(
            initialChildSize: 0.65,
            minChildSize: 0.35,
            maxChildSize: 0.95,
            expand: false,
            builder: (context, scrollController) {
              return Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 12, bottom: 8),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Starred Messages (${model.starredMessages.length})",
                          style: GoogleFonts.poppins(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: AppColors.textSecondary),
                          onPressed: () => Navigator.pop(sheetContext),
                        ),
                      ],
                    ),
                  ),
                  const Divider(color: AppColors.divider, height: 1),
                  Expanded(
                    child: model.starredMessages.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.star_border, color: AppColors.textSecondary, size: 48),
                                const SizedBox(height: 12),
                                Text(
                                  "No starred messages",
                                  style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 14),
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            controller: scrollController,
                            itemCount: model.starredMessages.length,
                            separatorBuilder: (_, __) => const Divider(color: AppColors.divider, height: 1, indent: 16),
                            itemBuilder: (context, index) {
                              final msg = model.starredMessages[index];
                              final timeStr = DateFormat.yMMMd().add_jm().format(
                                msg.timestamp,
                              );
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                title: Text(
                                  msg.senderName,
                                  style: GoogleFonts.poppins(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 2),
                                    Text(
                                      msg.content.isNotEmpty ? msg.content : (msg.attachmentName ?? '[Attachment]'),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      timeStr,
                                      style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 11),
                                    ),
                                  ],
                                ),
                                trailing: IconButton(
                                  icon: const Icon(Icons.star, color: AppColors.starColor),
                                  tooltip: "Unstar",
                                  onPressed: () async {
                                    await model.unstarMessage(msg);
                                    setSheetState(() {});
                                  },
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
