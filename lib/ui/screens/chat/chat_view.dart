import 'package:flutter/material.dart';
import 'package:linkify/linkify.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_linkify/flutter_linkify.dart';

import 'package:url_launcher/url_launcher.dart';
import 'package:open_filex/open_filex.dart';
import 'package:any_link_preview/any_link_preview.dart';
import 'package:gal/gal.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart' as ep;
import 'package:intl/intl.dart';
import '../../widgets/audio_player_widget.dart';
import 'package:stacked/stacked.dart';
import '../../../core/constants/app_color.dart';
import '../../../data/models/message_model.dart';
import '../call/call_view.dart';
import 'chat_viewmodel.dart';
import 'chat_settings_view.dart';
import '../../widgets/forward_message_sheet.dart';

class ChatView extends StatelessWidget {
  final String peerIp;
  final String? peerName;
  const ChatView({super.key, required this.peerIp, this.peerName});

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<ChatViewModel>.reactive(
      viewModelBuilder: () => ChatViewModel(),
      onViewModelReady: (model) => model.connectToPeer(peerIp, initialPeerName: peerName),
      builder: (context, model, child) => Scaffold(
        backgroundColor: AppColors.darkBackground,
        appBar: model.isSearching
            ? AppBar(
                backgroundColor: AppColors.darkSurface,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: model.toggleSearch,
                ),
                title: TextField(
                  autofocus: true,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 16),
                  cursorColor: AppColors.primary,
                  decoration: InputDecoration(
                    hintText: 'Search messages...',
                    hintStyle: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 15),
                    border: InputBorder.none,
                  ),
                  onChanged: model.updateSearchQuery,
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.textSecondary),
                    onPressed: model.toggleSearch,
                  ),
                ],
              )
            : AppBar(
                backgroundColor: AppColors.darkSurface,
                elevation: 0,
                leadingWidth: 30,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                title: GestureDetector(
                  onTap: () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChatSettingsView(
                          peerIp: peerIp,
                          peerName: model.peerName.isNotEmpty ? model.peerName : (peerName ?? peerIp),
                        ),
                      ),
                    );
                    await model.loadChatSettings();
                    if (result == 'search') {
                      model.toggleSearch();
                    }
                  },
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                        backgroundImage: model.peerAvatar != null && File(model.peerAvatar!).existsSync()
                            ? FileImage(File(model.peerAvatar!))
                            : null,
                        child: (model.peerAvatar != null && File(model.peerAvatar!).existsSync())
                            ? null
                            : Text(
                                (model.peerName.isNotEmpty ? model.peerName : (peerName ?? peerIp)).isNotEmpty
                                    ? (model.peerName.isNotEmpty ? model.peerName : (peerName ?? peerIp))[0].toUpperCase()
                                    : '?',
                                style: GoogleFonts.poppins(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              model.peerName.isNotEmpty ? model.peerName : (peerName ?? peerIp),
                              style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 16),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              model.isPeerTyping
                                  ? "typing..."
                                  : model.isConnected
                                      ? "Online"
                                      : "Connecting...",
                              style: GoogleFonts.poppins(
                                color: model.isPeerTyping
                                    ? AppColors.primary
                                    : model.isConnected
                                        ? AppColors.online
                                        : AppColors.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.videocam, color: AppColors.primary, size: 24),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CallView(
                            peerIp: peerIp,
                            peerName: model.peerName.isNotEmpty ? model.peerName : peerName,
                            isVideo: true,
                          ),
                        ),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.call, color: AppColors.primary, size: 22),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CallView(
                            peerIp: peerIp,
                            peerName: model.peerName.isNotEmpty ? model.peerName : peerName,
                            isVideo: false,
                          ),
                        ),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.search, color: AppColors.textSecondary, size: 22),
                    onPressed: model.toggleSearch,
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
                    color: AppColors.darkElevated,
                    onSelected: (value) async {
                      if (value == 'clear') {
                        model.clearChat();
                      } else if (value == 'search') {
                        model.toggleSearch();
                      } else if (value == 'info') {
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatSettingsView(
                              peerIp: peerIp,
                              peerName: model.peerName.isNotEmpty ? model.peerName : (peerName ?? peerIp),
                            ),
                          ),
                        );
                        await model.loadChatSettings();
                        if (result == 'search') {
                          model.toggleSearch();
                        }
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'info',
                        child: Row(
                          children: [
                            Icon(Icons.info_outline, color: Colors.white70, size: 20),
                            SizedBox(width: 12),
                            Text('Contact Info', style: TextStyle(color: Colors.white)),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'search',
                        child: Row(
                          children: [
                            Icon(Icons.search, color: Colors.white70, size: 20),
                            SizedBox(width: 12),
                            Text('Search', style: TextStyle(color: Colors.white)),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'clear',
                        child: Row(
                          children: [
                            Icon(Icons.delete_sweep, color: AppColors.error, size: 20),
                            SizedBox(width: 12),
                            Text('Clear Chat', style: TextStyle(color: AppColors.error)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
        body: Column(
          children: [
            // Connection error banner
            if (model.sendError != null)
              Container(
                width: double.infinity,
                color: Colors.orange.shade900,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: [
                    const Icon(Icons.wifi_off, color: Colors.white, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        model.sendError!,
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: model.displayedMessages.isEmpty
                  ? (model.isSearching
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.search_off, size: 48, color: AppColors.textSecondary),
                              const SizedBox(height: 12),
                              Text(
                                "No messages matching \"${model.searchQuery}\"",
                                style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 14),
                              ),
                            ],
                          ),
                        )
                      : _buildEmptyChat())
                  : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      itemCount: model.displayedMessages.length,
                      itemBuilder: (context, index) {
                        final currentList = model.displayedMessages;
                        final msg = currentList[index];
                        final isMe = msg.senderId == model.localIp;
                        // Date separator
                        Widget? dateSeparator;
                        if (index == currentList.length - 1 ||
                            !_isSameDay(msg.timestamp, currentList[index + 1].timestamp)) {
                          dateSeparator = _buildDateSeparator(msg.timestamp);
                        }
                        return Column(
                          children: [
                            if (dateSeparator != null) dateSeparator,
                            _buildMessageBubble(context, msg, isMe, index, model),
                          ],
                        );
                      },
                    ),
            ),
            if (model.replyingTo != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: AppColors.darkSurface,
                child: Row(
                  children: [
                    Container(width: 3, height: 36, color: AppColors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            model.replyingTo!.senderName,
                            style: GoogleFonts.poppins(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                          Text(
                            model.replyingTo!.content,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: AppColors.textSecondary, size: 18),
                      onPressed: model.cancelReply,
                    ),
                  ],
                ),
              ),
            if (model.isBlocked)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                color: AppColors.darkSurface,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.block, color: AppColors.error, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      "You blocked this contact.",
                      style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 13),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => model.unblockContact(),
                      child: Text(
                        "Unblock",
                        style: GoogleFonts.poppins(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              )
            else
              _ChatInputArea(
                onSend: (text, {attachmentPath, attachmentType, isViewOnce = false}) =>
                    model.sendMessage(text, attachmentPath: attachmentPath, attachmentType: attachmentType, isViewOnce: isViewOnce),
                onTyping: model.onTyping,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyChat() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.chat_bubble_outline, size: 60, color: AppColors.textSecondary.withValues(alpha: 0.2)),
          const SizedBox(height: 16),
          Text(
            "No messages yet",
            style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            "Say hello! 👋",
            style: GoogleFonts.poppins(color: AppColors.textSecondary.withValues(alpha: 0.6), fontSize: 14),
          ),
        ],
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Widget _buildDateSeparator(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final msgDate = DateTime(date.year, date.month, date.day);
    
    String label;
    if (msgDate == today) {
      label = 'Today';
    } else if (msgDate == today.subtract(const Duration(days: 1))) {
      label = 'Yesterday';
    } else {
      label = DateFormat('MMM d, yyyy').format(date);
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.darkElevated,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w500),
          ),
        ),
      ),
    );
  }

  Widget _buildMessageBubble(BuildContext context, MessageModel msg, bool isMe, int index, ChatViewModel model) {
    if (msg.isDeletedForMe || msg.isDeletedForAll) {
      return Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 3),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.divider),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.block, color: AppColors.textSecondary, size: 14),
              const SizedBox(width: 6),
              Text("This message was deleted", style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 12, fontStyle: FontStyle.italic)),
            ],
          ),
        ),
      );
    }
    
    return GestureDetector(
      onLongPress: () => _showMessageMenu(context, model, msg, isMe),
      child: Dismissible(
        key: ValueKey(msg.id),
        direction: DismissDirection.startToEnd,
        confirmDismiss: (direction) async {
          model.startReply(msg);
          return false;
        },
        background: Container(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.only(left: 20),
          color: Colors.transparent,
          child: const Icon(Icons.reply, color: AppColors.primary),
        ),
        child: Align(
          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 2),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
            decoration: BoxDecoration(
              color: isMe ? AppColors.bubbleSent : AppColors.bubbleReceived,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: isMe ? const Radius.circular(16) : const Radius.circular(4),
                bottomRight: isMe ? const Radius.circular(4) : const Radius.circular(16),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Forwarded indicator
                if (msg.isForwarded)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.shortcut, size: 12, color: isMe ? Colors.white54 : AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text("Forwarded", style: GoogleFonts.poppins(color: isMe ? Colors.white54 : AppColors.textSecondary, fontSize: 10, fontStyle: FontStyle.italic)),
                      ],
                    ),
                  ),
                // Reply quote
                if (msg.replyToContent != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: const Border(left: BorderSide(color: AppColors.primary, width: 3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          msg.replyToSender ?? 'Unknown',
                          style: GoogleFonts.poppins(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 11),
                        ),
                        Text(
                          msg.replyToContent!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                // Content
                if (msg.content.isNotEmpty)
                  Linkify(
                    text: msg.content,
                    onOpen: (link) async {
                      final uri = Uri.parse(link.url);
                      if (await canLaunchUrl(uri)) await launchUrl(uri);
                    },
                    style: GoogleFonts.poppins(color: Colors.white, fontSize: 15),
                    linkStyle: const TextStyle(color: Colors.lightBlueAccent, decoration: TextDecoration.underline),
                  ),
                if (_extractFirstUrl(msg.content) != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: AnyLinkPreview(
                      link: _extractFirstUrl(msg.content)!,
                      displayDirection: UIDirection.uiDirectionHorizontal,
                      showMultimedia: true,
                      bodyMaxLines: 3,
                      bodyTextOverflow: TextOverflow.ellipsis,
                      titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                      bodyStyle: const TextStyle(color: Colors.white70, fontSize: 11),
                      errorWidget: const SizedBox.shrink(),
                      cache: const Duration(days: 7),
                      backgroundColor: Colors.black26,
                      borderRadius: 8,
                    ),
                  ),
                // Attachments
                if (msg.attachmentType == 'audio' && msg.attachmentLocalPath != null)
                  AudioPlayerWidget(audioPath: msg.attachmentLocalPath!, isMe: isMe)
                else if (msg.attachmentLocalPath != null && msg.attachmentType == 'image')
                  _buildImageAttachment(context, msg, isMe, model)
                else if (msg.attachmentLocalPath != null)
                  _buildFileAttachment(msg, isMe),
                // Footer: time, edited, star, ticks
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (msg.isStarred)
                      const Padding(
                        padding: EdgeInsets.only(right: 4),
                        child: Icon(Icons.star, size: 12, color: AppColors.starColor),
                      ),
                    Text(
                      msg.isEdited ? "Edited • ${_formatTime(msg.timestamp)}" : _formatTime(msg.timestamp),
                      style: GoogleFonts.poppins(fontSize: 10, color: isMe ? Colors.white60 : AppColors.textSecondary),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 4),
                      Icon(
                        msg.status == MessageStatus.sent ? Icons.check : Icons.done_all,
                        size: 14,
                        color: msg.status == MessageStatus.read ? AppColors.tickRead : AppColors.tickSent,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ).animate().fade(duration: 150.ms);
  }

  Widget _buildImageAttachment(BuildContext context, MessageModel msg, bool isMe, ChatViewModel model) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: msg.isViewOnce && !msg.isViewed && !isMe
          ? GestureDetector(
              onTap: () => _showViewOnceImage(context, model, msg),
              child: Container(
                width: 200, height: 200,
                decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(12)),
                child: const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.visibility, color: Colors.white, size: 40),
                      SizedBox(height: 8),
                      Text("Tap to view", style: TextStyle(color: Colors.white)),
                    ],
                  ),
                ),
              ),
            )
          : (msg.isViewOnce && (msg.isViewed || isMe)
              ? Container(
                  width: 200, height: 200,
                  decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(12)),
                  child: const Center(child: Icon(Icons.visibility_off, color: Colors.grey, size: 40)),
                )
              : GestureDetector(
                  onTap: () => _showFullScreenImage(context, msg.attachmentLocalPath!, isReceived: !isMe),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(msg.attachmentLocalPath!),
                      width: 200,
                      fit: BoxFit.cover,
                      errorBuilder: (c, e, s) => const SizedBox(
                        width: 200, height: 200,
                        child: Center(child: Icon(Icons.broken_image, color: Colors.grey, size: 40)),
                      ),
                    ),
                  ),
                )),
    );
  }

  Widget _buildFileAttachment(MessageModel msg, bool isMe) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: InkWell(
        onTap: () => OpenFilex.open(msg.attachmentLocalPath!),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.black26,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.insert_drive_file, color: isMe ? Colors.white : AppColors.primary, size: 22),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  msg.attachmentName ?? "Attachment",
                  style: TextStyle(color: isMe ? Colors.white : Colors.white70, fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime timestamp) {
    return DateFormat.Hm().format(timestamp);
  }

  void _showMessageMenu(BuildContext context, ChatViewModel model, MessageModel msg, bool isMe) {
    final canEditDelete = isMe && DateTime.now().difference(msg.timestamp).inMinutes <= 15;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.darkSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.textSecondary, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 12),
            // Quick actions row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _menuQuickAction(Icons.reply, 'Reply', () {
                    Navigator.pop(context);
                    model.startReply(msg);
                  }),
                  _menuQuickAction(Icons.content_copy, 'Copy', () {
                    Clipboard.setData(ClipboardData(text: msg.content));
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Copied to clipboard'), duration: Duration(seconds: 1)),
                    );
                  }),
                  _menuQuickAction(
                    msg.isStarred ? Icons.star : Icons.star_border,
                    msg.isStarred ? 'Unstar' : 'Star',
                    () {
                      Navigator.pop(context);
                      model.toggleStar(msg.id);
                    },
                  ),
                  _menuQuickAction(Icons.shortcut, 'Forward', () async {
                    Navigator.pop(context);
                    final didForward = await ForwardMessageSheet.show(context, msg);
                    if (didForward == true) {
                      model.reloadChatHistory();
                    }
                  }),
                ],
              ),
            ),
            const Divider(color: AppColors.divider),
            if (canEditDelete && msg.content.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.edit, color: Colors.white70),
                title: const Text("Edit", style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _showEditDialog(context, model, msg);
                },
              ),
            if (canEditDelete)
              ListTile(
                leading: const Icon(Icons.delete_forever, color: AppColors.error),
                title: const Text("Delete for everyone", style: TextStyle(color: AppColors.error)),
                onTap: () {
                  Navigator.pop(context);
                  model.deleteMessageForAll(msg.id);
                },
              ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.white70),
              title: const Text("Delete for me", style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                model.deleteMessageForMe(msg.id);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _menuQuickAction(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.darkElevated,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primary, size: 22),
          ),
          const SizedBox(height: 6),
          Text(label, style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 11)),
        ],
      ),
    );
  }

  void _showEditDialog(BuildContext context, ChatViewModel model, MessageModel msg) {
    final controller = TextEditingController(text: msg.content);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.darkSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Edit Message", style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          autofocus: true,
          decoration: InputDecoration(
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary.withValues(alpha: 0.5))),
            focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel', style: TextStyle(color: AppColors.textSecondary))),
          TextButton(
            onPressed: () {
              model.editMessage(msg.id, controller.text);
              Navigator.pop(context);
            },
            child: const Text("Save", style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
    );
  }

  String? _extractFirstUrl(String text) {
    final elements = linkify(text, options: const LinkifyOptions(humanize: false));
    for (var element in elements) {
      if (element is LinkableElement && (element.url.startsWith('http://') || element.url.startsWith('https://'))) {
        return element.url;
      }
    }
    return null;
  }

  void _showViewOnceImage(BuildContext context, ChatViewModel model, MessageModel msg) {
    final file = File(msg.attachmentLocalPath!);
    Uint8List? imageBytes;
    try { imageBytes = file.readAsBytesSync(); } catch (_) {}
    model.markAsViewed(msg.id);
    if (imageBytes == null) return;

    Navigator.push(context, MaterialPageRoute(
      builder: (_) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.black, elevation: 0, title: const Text('View Once', style: TextStyle(color: Colors.white70, fontSize: 14)), centerTitle: true),
        body: Center(child: InteractiveViewer(child: Image.memory(imageBytes!, errorBuilder: (c, e, s) => const Icon(Icons.broken_image, color: Colors.white, size: 64)))),
      ),
    ));
  }

  void _showFullScreenImage(BuildContext context, String path, {bool isReceived = false}) {
    Navigator.push(context, MaterialPageRoute(
      builder: (ctx) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black, elevation: 0,
          actions: [
            if (isReceived) IconButton(
              icon: const Icon(Icons.download, color: Colors.white),
              onPressed: () async {
                try {
                  await Gal.putImage(path);
                  if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Image saved to gallery'), backgroundColor: Colors.green, duration: Duration(seconds: 2)));
                } catch (e) {
                  if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('Failed to save: $e'), backgroundColor: Colors.red));
                }
              },
            ),
          ],
        ),
        body: Center(child: InteractiveViewer(child: Image.file(File(path), errorBuilder: (c, e, s) => const Icon(Icons.broken_image, color: Colors.white, size: 64)))),
      ),
    ));
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Chat Input Area with Emoji Keyboard
// ═══════════════════════════════════════════════════════════════════
class _ChatInputArea extends StatefulWidget {
  final void Function(String text, {String? attachmentPath, String? attachmentType, bool isViewOnce}) onSend;
  final void Function(String) onTyping;
  const _ChatInputArea({required this.onSend, required this.onTyping});

  @override
  State<_ChatInputArea> createState() => _ChatInputAreaState();
}

class _ChatInputAreaState extends State<_ChatInputArea> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final _audioRecorder = AudioRecorder();
  bool _isRecording = false;
  bool _showEmoji = false;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final hasText = _controller.text.trim().isNotEmpty;
      if (hasText != _hasText) {
        setState(() { _hasText = hasText; });
      }
    });
    _focusNode.addListener(() {
      if (_focusNode.hasFocus && _showEmoji) {
        setState(() { _showEmoji = false; });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _audioRecorder.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isNotEmpty) {
      widget.onSend(text);
      _controller.clear();
    }
  }

  void _toggleEmoji() {
    if (_showEmoji) {
      _focusNode.requestFocus();
    } else {
      _focusNode.unfocus();
    }
    setState(() { _showEmoji = !_showEmoji; });
  }

  Future<void> _showAttachmentSheet() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.darkSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.textSecondary, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _attachOption(Icons.camera_alt, 'Camera', Colors.pink, () async {
                  Navigator.pop(context);
                  final picker = ImagePicker();
                  final XFile? photo = await picker.pickImage(source: ImageSource.camera);
                  if (photo != null) _showImagePreview(photo.path);
                }),
                _attachOption(Icons.photo, 'Gallery', Colors.purple, () async {
                  Navigator.pop(context);
                  final picker = ImagePicker();
                  final XFile? photo = await picker.pickImage(source: ImageSource.gallery);
                  if (photo != null) _showImagePreview(photo.path);
                }),
                _attachOption(Icons.insert_drive_file, 'Document', Colors.indigo, () async {
                  Navigator.pop(context);
                  FilePickerResult? result = await FilePicker.pickFiles();
                  if (result != null && result.files.single.path != null) {
                    final ext = result.files.single.extension?.toLowerCase() ?? '';
                    final isImage = ['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext);
                    if (isImage) {
                      _showImagePreview(result.files.single.path!);
                    } else {
                      widget.onSend("", attachmentPath: result.files.single.path, attachmentType: 'file', isViewOnce: false);
                    }
                  }
                }),
                _attachOption(Icons.audiotrack, 'Audio', Colors.orange, () async {
                  Navigator.pop(context);
                  FilePickerResult? result = await FilePicker.pickFiles(type: FileType.audio);
                  if (result != null && result.files.single.path != null) {
                    widget.onSend("", attachmentPath: result.files.single.path, attachmentType: 'audio', isViewOnce: false);
                  }
                }),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _attachOption(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.15), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 8),
          Text(label, style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 11)),
        ],
      ),
    );
  }

  void _showImagePreview(String path) {
    bool isViewOnce = false;
    final captionController = TextEditingController();

    Navigator.push(context, MaterialPageRoute(
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(backgroundColor: Colors.black, iconTheme: const IconThemeData(color: Colors.white)),
          body: Column(
            children: [
              Expanded(child: InteractiveViewer(child: Image.file(File(path), fit: BoxFit.contain, errorBuilder: (c, e, s) => const Center(child: Icon(Icons.broken_image, color: Colors.grey, size: 64))))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                color: Colors.black,
                child: SafeArea(
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => setState(() { isViewOnce = !isViewOnce; }),
                        icon: Icon(isViewOnce ? Icons.looks_one : Icons.looks_one_outlined, color: isViewOnce ? AppColors.primary : Colors.white),
                        tooltip: "View Once",
                      ),
                      Expanded(
                        child: TextField(
                          controller: captionController,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: "Add a caption...",
                            hintStyle: const TextStyle(color: Colors.white54),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                            filled: true,
                            fillColor: AppColors.darkSurface,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      CircleAvatar(
                        backgroundColor: AppColors.primary,
                        child: IconButton(
                          icon: const Icon(Icons.send, color: Colors.white, size: 20),
                          onPressed: () {
                            widget.onSend(captionController.text.trim(), attachmentPath: path, attachmentType: 'image', isViewOnce: isViewOnce);
                            Navigator.pop(context);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ));
  }

  Future<void> _startRecording() async {
    if (await _audioRecorder.hasPermission()) {
      final dir = await getApplicationDocumentsDirectory();
      final path = '${dir.path}/audio_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _audioRecorder.start(const RecordConfig(), path: path);
      setState(() { _isRecording = true; });
    }
  }

  Future<void> _stopRecording() async {
    if (_isRecording) {
      final path = await _audioRecorder.stop();
      setState(() { _isRecording = false; });
      if (path != null) widget.onSend("", attachmentPath: path, attachmentType: 'audio');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          color: AppColors.darkSurface,
          child: SafeArea(
            child: Row(
              children: [
                // Emoji toggle
                IconButton(
                  icon: Icon(_showEmoji ? Icons.keyboard : Icons.emoji_emotions_outlined, color: AppColors.textSecondary, size: 24),
                  onPressed: _toggleEmoji,
                ),
                // Text field
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            focusNode: _focusNode,
                            style: const TextStyle(color: Colors.white),
                            decoration: const InputDecoration(
                              hintText: "Message",
                              hintStyle: TextStyle(color: AppColors.textSecondary),
                              border: InputBorder.none,
                              filled: true,
                              fillColor: Colors.transparent,
                            ),

                            onChanged: widget.onTyping,
                            onSubmitted: (_) => _send(),
                            minLines: 1,
                            maxLines: 4,
                          ),
                        ),
                        GestureDetector(
                          onTap: _showAttachmentSheet,
                          child: const Icon(Icons.attach_file, color: AppColors.textSecondary, size: 22),
                        ),
                        const SizedBox(width: 4),
                        if (!_hasText)
                          GestureDetector(
                            onTap: () async {
                              final picker = ImagePicker();
                              final XFile? photo = await picker.pickImage(source: ImageSource.camera);
                              if (photo != null) _showImagePreview(photo.path);
                            },
                            child: const Icon(Icons.camera_alt, color: AppColors.textSecondary, size: 22),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                // Send / Voice
                GestureDetector(
                  onLongPress: _startRecording,
                  onLongPressUp: _stopRecording,
                  onTap: _hasText ? _send : null,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _isRecording ? AppColors.error : AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _hasText ? Icons.send : (_isRecording ? Icons.mic : Icons.mic_none),
                      color: Colors.white,
                      size: 22,
                    ),
                  ).animate(
                    target: _isRecording ? 1 : 0,
                  ).scale(end: const Offset(1.15, 1.15), duration: 300.ms),
                ),
              ],
            ),
          ),
        ),
        // Emoji Picker
        if (_showEmoji)
          SizedBox(
            height: 260,
            child: ep.EmojiPicker(
              onEmojiSelected: (category, emoji) {
                _controller.text += emoji.emoji;
                _controller.selection = TextSelection.fromPosition(TextPosition(offset: _controller.text.length));
              },
              config: ep.Config(
                height: 260,
                emojiViewConfig: ep.EmojiViewConfig(
                  columns: 7,
                  emojiSizeMax: 28,
                  backgroundColor: AppColors.darkSurface,
                ),
                categoryViewConfig: const ep.CategoryViewConfig(
                  backgroundColor: AppColors.darkSurface,
                  iconColorSelected: AppColors.primary,
                  indicatorColor: AppColors.primary,
                ),
                bottomActionBarConfig: const ep.BottomActionBarConfig(
                  backgroundColor: AppColors.darkSurface,
                  buttonColor: AppColors.primary,
                ),
                searchViewConfig: ep.SearchViewConfig(
                  backgroundColor: AppColors.darkSurface,
                  buttonIconColor: Colors.white,
                  hintText: 'Search emoji...',
                ),
              ),
            ),
          ),
      ],
    );
  }
}
