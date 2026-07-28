import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import '../../widgets/audio_player_widget.dart';
import 'package:stacked/stacked.dart';
import '../../../core/constants/app_color.dart';
import '../../../data/models/message_model.dart';
import '../call/call_view.dart';
import 'chat_viewmodel.dart';

class ChatView extends StatelessWidget {
  final String peerIp;
  final String? peerName;
  const ChatView({super.key, required this.peerIp, this.peerName});

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<ChatViewModel>.reactive(
      viewModelBuilder: () => ChatViewModel(),
      onViewModelReady: (model) => model.connectToPeer(peerIp),
      builder: (context, model, child) => Scaffold(
        backgroundColor: AppColors.darkBackground,
        appBar: AppBar(
          backgroundColor: AppColors.darkSurface,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
            onPressed: () {
              Navigator.of(context).pop();
            },
          ),
          title: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                peerName ?? peerIp,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              Text(
                model.isConnected ? "Online" : "Connecting...",
                style: GoogleFonts.poppins(
                  color: model.isConnected ? AppColors.success : Colors.grey,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        actions: [
            IconButton(
              icon: const Icon(Icons.call, color: AppColors.primary),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CallView(peerIp: peerIp, peerName: peerName),
                  ),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.more_vert, color: Colors.white),
              onPressed: () {},
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: model.messages.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.chat_bubble_outline,
                            size: 60,
                            color: Colors.white10,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            "No messages yet",
                            style: GoogleFonts.poppins(color: Colors.white38),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 20,
                      ),
                      itemCount: model.messages.length,
                      itemBuilder: (context, index) {
                        final msg = model.messages[index];
                        final isMe = msg.senderId == model.localIp;
                        return _buildMessageBubble(context, msg, isMe, index, model);
                      },
                    ),
            ),
            if (model.isPeerTyping)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "${peerName ?? peerIp} is typing...",
                    style: GoogleFonts.poppins(color: Colors.grey, fontSize: 12, fontStyle: FontStyle.italic),
                  ).animate().fade().slideX(begin: -0.1, end: 0, duration: 200.ms),
                ),
              ),
            if (model.replyingTo != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: AppColors.darkSurface.withOpacity(0.9),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Replying to ${model.replyingTo!.senderName}",
                            style: GoogleFonts.poppins(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                          Text(
                            model.replyingTo!.content,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.grey, size: 20),
                      onPressed: model.cancelReply,
                    ),
                  ],
                ),
              ),
            _buildInputArea(context, model),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(BuildContext context, MessageModel msg, bool isMe, int index, ChatViewModel model) {
    return Dismissible(
      key: ValueKey(msg.id),
      direction: DismissDirection.startToEnd,
      confirmDismiss: (direction) async {
        model.startReply(msg);
        return false; // Don't actually dismiss the bubble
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
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isMe ? AppColors.primary : AppColors.darkSurface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: isMe
                ? const Radius.circular(20)
                : const Radius.circular(5),
            bottomRight: isMe
                ? const Radius.circular(5)
                : const Radius.circular(20),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (msg.replyToContent != null)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.2),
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
            if (msg.content.isNotEmpty)
              Text(
                msg.content,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 15,
                ),
              ),
            if (msg.attachmentType == 'audio' && msg.attachmentLocalPath != null)
              AudioPlayerWidget(audioPath: msg.attachmentLocalPath!, isMe: isMe)
            else if (msg.attachmentLocalPath != null)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.insert_drive_file, color: isMe ? Colors.white : AppColors.primary),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(msg.attachmentName ?? "Attachment", 
                        style: TextStyle(color: isMe ? Colors.white : Colors.white70),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _formatTime(msg.timestamp),
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: isMe ? Colors.white70 : Colors.grey,
                  ),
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
      ),
    ).animate().fade().slideY(begin: 0.2, end: 0, duration: 300.ms);
  }

  Widget _buildInputArea(BuildContext context, ChatViewModel model) {
    return _ChatInputArea(
      onSend: (text, {attachmentPath, attachmentType}) => 
          model.sendMessage(text, attachmentPath: attachmentPath, attachmentType: attachmentType),
      onTyping: model.onTyping,
    );
  }

  String _formatTime(DateTime timestamp) {
    final h = timestamp.hour.toString().padLeft(2, '0');
    final m = timestamp.minute.toString().padLeft(2, '0');
    return "$h:$m";
  }
}

class _ChatInputArea extends StatefulWidget {
  final void Function(String text, {String? attachmentPath, String? attachmentType}) onSend;
  final void Function(String) onTyping;
  const _ChatInputArea({required this.onSend, required this.onTyping});

  @override
  State<_ChatInputArea> createState() => _ChatInputAreaState();
}

class _ChatInputAreaState extends State<_ChatInputArea> {
  final _controller = TextEditingController();
  final _audioRecorder = AudioRecorder();
  bool _isRecording = false;

  @override
  void dispose() {
    _controller.dispose();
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

  Future<void> _pickFile() async {
    FilePickerResult? result = await FilePicker.pickFiles();
    if (result != null && result.files.single.path != null) {
      widget.onSend("", attachmentPath: result.files.single.path, attachmentType: 'file');
    }
  }

  Future<void> _startRecording() async {
    if (await _audioRecorder.hasPermission()) {
      final dir = await getApplicationDocumentsDirectory();
      final path = '${dir.path}/audio_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _audioRecorder.start(const RecordConfig(), path: path);
      setState(() {
        _isRecording = true;
      });
    }
  }

  Future<void> _stopRecording() async {
    if (_isRecording) {
      final path = await _audioRecorder.stop();
      setState(() {
        _isRecording = false;
      });
      if (path != null) {
        widget.onSend("", attachmentPath: path, attachmentType: 'audio');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: AppColors.darkSurface,
      child: SafeArea(
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.attach_file, color: AppColors.primary),
              onPressed: _pickFile,
            ),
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
                  decoration: InputDecoration(
                    hintText: "Type a message...",
                    hintStyle: TextStyle(color: Colors.grey.shade600),
                    border: InputBorder.none,
                  ),
                  onChanged: widget.onTyping,
                  onSubmitted: (_) => _send(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              decoration: BoxDecoration(
                color: _isRecording ? Colors.red : AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: GestureDetector(
                onLongPress: _startRecording,
                onLongPressUp: _stopRecording,
                child: IconButton(
                  icon: Icon(
                    _isRecording ? Icons.mic : Icons.send, 
                    color: Colors.white, size: 20
                  ),
                  onPressed: _isRecording ? null : _send,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
