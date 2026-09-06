import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:file_picker/file_picker.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/services.dart';
import '../../widgets/audio_player_widget.dart';
import '../../widgets/forward_message_sheet.dart';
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
                color: AppColors.error.withValues(alpha: 0.1),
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
                        return _buildGroupMessageBubble(context, msg, isMe, index, model);
                      },
                    ),
            ),
            if (model.replyingTo != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: AppColors.darkSurface.withValues(alpha: 0.9),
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

  Widget _buildGroupMessageBubble(BuildContext context, MessageModel msg, bool isMe, int index, CommunityChatViewModel model) {
    return Dismissible(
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
        child: GestureDetector(
          onLongPress: () => _showMessageMenu(context, model, msg),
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
                  if (msg.content.isNotEmpty)
                    _buildMessageText(msg.content),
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
      ),
      ),
    ).animate().fade().slideY(begin: 0.1, end: 0);
  }

  void _showMessageMenu(BuildContext context, CommunityChatViewModel model, MessageModel msg) {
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
                  _menuQuickAction(Icons.shortcut, 'Forward', () async {
                    Navigator.pop(context);
                    await ForwardMessageSheet.show(context, msg);
                  }),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _menuQuickAction(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.primary, size: 24),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageText(String content) {
    final words = content.split(' ');
    return RichText(
      text: TextSpan(
        style: GoogleFonts.poppins(color: Colors.white, fontSize: 15),
        children: words.map((word) {
          if (word.startsWith('@') && word.length > 1) {
            return TextSpan(
              text: '$word ',
              style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
            );
          }
          return TextSpan(text: '$word ');
        }).toList(),
      ),
    );
  }

  Widget _buildInputArea(BuildContext context, CommunityChatViewModel model) {
    return _CommunityInputArea(
      onSend: (text, {attachmentPath, attachmentType}) => 
          model.sendMessage(text, attachmentPath: attachmentPath, attachmentType: attachmentType),
      onTyping: model.onTyping,
      onlineUsers: model.connectedPeers,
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
  final void Function(String text, {String? attachmentPath, String? attachmentType}) onSend;
  final void Function(String) onTyping;
  final Map<String, String> onlineUsers;
  const _CommunityInputArea({required this.onSend, required this.onTyping, required this.onlineUsers});

  @override
  State<_CommunityInputArea> createState() => _CommunityInputAreaState();
}

class _CommunityInputAreaState extends State<_CommunityInputArea> {
  final _controller = TextEditingController();
  final _audioRecorder = AudioRecorder();
  bool _isRecording = false;
  
  String? _mentionQuery;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    final text = _controller.text;
    final selection = _controller.selection;
    if (selection.isValid && selection.baseOffset > 0) {
      final textBeforeCursor = text.substring(0, selection.baseOffset);
      final words = textBeforeCursor.split(' ');
      final lastWord = words.last;
      
      if (lastWord.startsWith('@')) {
        setState(() {
          _mentionQuery = lastWord.substring(1).toLowerCase();
        });
        return;
      }
    }
    if (_mentionQuery != null) {
      setState(() {
        _mentionQuery = null;
      });
    }
  }

  void _insertMention(String name) {
    final text = _controller.text;
    final selection = _controller.selection;
    if (!selection.isValid || selection.baseOffset <= 0) return;
    
    final textBeforeCursor = text.substring(0, selection.baseOffset);
    final textAfterCursor = text.substring(selection.baseOffset);
    
    final words = textBeforeCursor.split(' ');
    words.removeLast();
    
    final newTextBeforeCursor = '${words.join(' ')} @$name ';
    _controller.value = TextEditingValue(
      text: newTextBeforeCursor + textAfterCursor,
      selection: TextSelection.collapsed(offset: newTextBeforeCursor.length),
    );
    setState(() {
      _mentionQuery = null;
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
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
    List<String> suggestedUsers = [];
    if (_mentionQuery != null) {
      final allNames = widget.onlineUsers.values.where((n) => n.isNotEmpty).toSet().toList();
      suggestedUsers = allNames.where((n) => n.toLowerCase().contains(_mentionQuery!)).toList();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (suggestedUsers.isNotEmpty)
          Container(
            color: AppColors.darkSurface,
            constraints: const BoxConstraints(maxHeight: 150),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: suggestedUsers.length,
              itemBuilder: (context, index) {
                final name = suggestedUsers[index];
                return ListTile(
                  leading: CircleAvatar(
                    radius: 12,
                    backgroundColor: AppColors.primary,
                    child: Text(name[0].toUpperCase(), style: const TextStyle(fontSize: 12, color: Colors.white)),
                  ),
                  title: Text(name, style: const TextStyle(color: Colors.white, fontSize: 14)),
                  onTap: () => _insertMention(name),
                );
              },
            ),
          ),
        Container(
          padding: const EdgeInsets.all(16),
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
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TextField(
                  controller: _controller,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: "Message the community...",
                    hintStyle: TextStyle(color: Colors.grey),
                    border: InputBorder.none,
                    filled: true,
                    fillColor: Colors.transparent,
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
      ),
      ],
    );
  }
}
