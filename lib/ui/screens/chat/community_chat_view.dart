import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:stacked/stacked.dart';
import '../../../core/constants/app_color.dart';
import '../../../data/models/message_model.dart';
import 'community_chat_viewmodel.dart';

class CommunityChatView extends StatelessWidget {
  const CommunityChatView({super.key});

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<CommunityChatViewModel>.reactive(
      viewModelBuilder: () => CommunityChatViewModel(),
      onViewModelReady: (model) => model.init(),
      builder: (context, model, child) => Scaffold(
        backgroundColor: AppColors.darkBackground,
        appBar: AppBar(
          backgroundColor: AppColors.darkSurface,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Community Room",
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 18,
                  ),
                ),
                Text(
                  model.isConnected ? "Everyone on Wi-Fi" : "Offline",
                  style: GoogleFonts.poppins(
                    color: model.isConnected ? AppColors.success : Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                icon: const Icon(Icons.people_outline, color: Colors.white70),
                onPressed: () => _showOnlineUsers(context, model),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            if (!model.isConnected)
              Container(
                width: double.infinity,
                color: AppColors.error.withOpacity(0.1),
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: const Text(
                  "Join or Start a Host to chat with others",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.error, fontSize: 12),
                ),
              ),
            Expanded(
              child: model.messages.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                      itemCount: model.messages.length,
                      itemBuilder: (context, index) {
                        final msg = model.messages[index];
                        final isMe = msg.senderId == model.localIp;
                        return _buildGroupMessageBubble(context, msg, isMe, index);
                      },
                    ),
            ),
            if (model.typingUsers.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "${model.typingUsers.length == 1 ? model.typingUsers.first : 'Several people'} ${model.typingUsers.length == 1 ? 'is' : 'are'} typing...",
                    style: GoogleFonts.poppins(color: Colors.grey, fontSize: 12, fontStyle: FontStyle.italic),
                  ).animate().fade().slideX(begin: -0.1, end: 0, duration: 200.ms),
                ),
              ),
            _buildInputArea(context, model),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.forum_outlined, size: 60, color: Colors.white10),
          const SizedBox(height: 16),
          Text(
            "Start the conversation!\nAnything you say is seen by everyone.",
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(color: Colors.white38),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupMessageBubble(BuildContext context, MessageModel msg, bool isMe, int index) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (!isMe)
              Padding(
                padding: const EdgeInsets.only(left: 8, bottom: 4),
                child: Text(
                  msg.senderName,
                  style: GoogleFonts.poppins(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w500),
                ),
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
              decoration: BoxDecoration(
                color: isMe ? AppColors.primary : AppColors.darkSurface,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(20),
                  topRight: const Radius.circular(20),
                  bottomLeft: isMe ? const Radius.circular(20) : const Radius.circular(5),
                  bottomRight: isMe ? const Radius.circular(5) : const Radius.circular(20),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    msg.content,
                    style: GoogleFonts.poppins(color: Colors.white, fontSize: 15),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _formatTime(msg.timestamp),
                        style: GoogleFonts.poppins(fontSize: 10, color: isMe ? Colors.white70 : Colors.grey),
                      ),
                      if (isMe) ...[
                        const SizedBox(width: 4),
                        Icon(
                          msg.status == MessageStatus.sent
                              ? Icons.check
                              : Icons.done_all,
                          size: 14,
                          color: msg.status == MessageStatus.read
                              ? Colors.blue
                              : (isMe ? Colors.white70 : Colors.grey),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ).animate().fade().slideY(begin: 0.1, end: 0);
  }

  Widget _buildInputArea(BuildContext context, CommunityChatViewModel model) {
    return _CommunityInputArea(
      onSend: model.sendMessage,
      onTyping: model.onTyping,
    );
  }

  String _formatTime(DateTime dt) => "${dt.hour}:${dt.minute.toString().padLeft(2, '0')}";

  void _showOnlineUsers(BuildContext context, CommunityChatViewModel model) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.darkSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final peers = model.connectedPeers;
        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Online Users (${peers.length})",
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 16),
              if (peers.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(20.0),
                  child: Text(
                    "No one is online right now.",
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  itemCount: peers.length,
                  itemBuilder: (context, index) {
                    final ip = peers.keys.elementAt(index);
                    final name = peers[ip];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.primary,
                        child: Text(
                          name != null && name.isNotEmpty ? name[0].toUpperCase() : '?',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      title: Text(name ?? 'Unknown', style: const TextStyle(color: Colors.white)),
                      subtitle: Text(ip, style: const TextStyle(color: Colors.grey)),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}

class _CommunityInputArea extends StatefulWidget {
  final void Function(String) onSend;
  final void Function(String) onTyping;
  const _CommunityInputArea({required this.onSend, required this.onTyping});

  @override
  State<_CommunityInputArea> createState() => _CommunityInputAreaState();
}

class _CommunityInputAreaState extends State<_CommunityInputArea> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isNotEmpty) {
      widget.onSend(text);
      _controller.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: AppColors.darkSurface,
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: AppColors.darkBackground,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TextField(
                  controller: _controller,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: "Message the community...",
                    hintStyle: TextStyle(color: Colors.grey),
                    border: InputBorder.none,
                  ),
                  onChanged: widget.onTyping,
                  onSubmitted: (_) => _send(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.send, color: AppColors.primary),
              onPressed: _send,
            ),
          ],
        ),
      ),
    );
  }
}
