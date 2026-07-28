import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_linkify/flutter_linkify.dart';
import 'package:linkify/linkify.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:open_filex/open_filex.dart';
import 'package:any_link_preview/any_link_preview.dart';
import 'package:gal/gal.dart';
import '../../widgets/audio_player_widget.dart';
import 'package:stacked/stacked.dart';
import '../../../core/constants/app_color.dart';
import '../../../data/models/message_model.dart';
import '../call/call_view.dart';
import 'chat_viewmodel.dart';
import 'chat_settings_view.dart';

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
          title: GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ChatSettingsView(peerIp: peerIp, peerName: peerName ?? peerIp)),
              );
            },
            child: FittedBox(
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
    if (msg.isDeletedForMe || msg.isDeletedForAll) {
      return Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.transparent,
            border: Border.all(color: Colors.grey.withOpacity(0.3)),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.block, color: Colors.grey, size: 16),
              const SizedBox(width: 8),
              Text("This message was deleted", style: GoogleFonts.poppins(color: Colors.grey, fontSize: 12, fontStyle: FontStyle.italic)),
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
              Linkify(
                text: msg.content,
                onOpen: (link) async {
                  final uri = Uri.parse(link.url);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri);
                  }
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
                  titleStyle: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                  bodyStyle: const TextStyle(color: Colors.white70, fontSize: 11),
                  errorBody: 'Could not preview link',
                  errorTitle: 'Link Preview',
                  errorWidget: const SizedBox.shrink(),
                  errorImage: "https://via.placeholder.com/150",
                  cache: const Duration(days: 7),
                  backgroundColor: Colors.black26,
                  borderRadius: 8,
                ),
              ),
            if (msg.attachmentType == 'audio' && msg.attachmentLocalPath != null)
              AudioPlayerWidget(audioPath: msg.attachmentLocalPath!, isMe: isMe)
            else if (msg.attachmentLocalPath != null && msg.attachmentType == 'image')
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: msg.isViewOnce && !msg.isViewed && !isMe
                    ? GestureDetector(
                        onTap: () {
                          _showViewOnceImage(context, model, msg);
                        },
                        child: Container(
                          width: 200,
                          height: 200,
                          decoration: BoxDecoration(
                            color: Colors.black45,
                            borderRadius: BorderRadius.circular(12),
                          ),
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
                            width: 200,
                            height: 200,
                            decoration: BoxDecoration(
                              color: Colors.black45,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Center(
                              child: Icon(Icons.visibility_off, color: Colors.grey, size: 40),
                            ),
                          )
                        : GestureDetector(
                            onTap: () => _showFullScreenImage(context, msg.attachmentLocalPath!, isReceived: !isMe),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(
                                File(msg.attachmentLocalPath!),
                                width: 200,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => const SizedBox(
                                  width: 200, 
                                  height: 200, 
                                  child: Center(child: Icon(Icons.broken_image, color: Colors.grey, size: 40)),
                                ),
                              ),
                            ),
                          )),
              )
            else if (msg.attachmentLocalPath != null)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: InkWell(
                  onTap: () => OpenFilex.open(msg.attachmentLocalPath!),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black26,
                      borderRadius: BorderRadius.circular(8),
                    ),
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
                ),
              ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  msg.isEdited ? "Edited • ${_formatTime(msg.timestamp)}" : _formatTime(msg.timestamp),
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
    )).animate().fade().slideY(begin: 0.2, end: 0, duration: 300.ms);
  }

  Widget _buildInputArea(BuildContext context, ChatViewModel model) {
    return _ChatInputArea(
      onSend: (text, {attachmentPath, attachmentType, isViewOnce = false}) => 
          model.sendMessage(text, attachmentPath: attachmentPath, attachmentType: attachmentType, isViewOnce: isViewOnce),
      onTyping: model.onTyping,
    );
  }

  String _formatTime(DateTime timestamp) {
    final h = timestamp.hour.toString().padLeft(2, '0');
    final m = timestamp.minute.toString().padLeft(2, '0');
    return "$h:$m";
  }
  void _showMessageMenu(BuildContext context, ChatViewModel model, MessageModel msg, bool isMe) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.darkSurface,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isMe && DateTime.now().difference(msg.timestamp).inMinutes <= 5 && msg.content.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.edit, color: Colors.white),
              title: const Text("Edit", style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                _showEditDialog(context, model, msg);
              },
            ),
          if (isMe && DateTime.now().difference(msg.timestamp).inMinutes <= 5)
            ListTile(
              leading: const Icon(Icons.delete_forever, color: Colors.red),
              title: const Text("Delete for everyone", style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                model.deleteMessageForAll(msg.id);
              },
            ),
          ListTile(
            leading: const Icon(Icons.delete, color: Colors.white),
            title: const Text("Delete for me", style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              model.deleteMessageForMe(msg.id);
            },
          ),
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
        title: const Text("Edit Message", style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () {
              model.editMessage(msg.id, controller.text);
              Navigator.pop(context);
            },
            child: const Text("Save", style: TextStyle(color: Colors.white)),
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
    // Read file bytes BEFORE navigating so we can delete immediately
    final file = File(msg.attachmentLocalPath!);
    Uint8List? imageBytes;
    try {
      imageBytes = file.readAsBytesSync();
    } catch (_) {}

    // Mark as viewed immediately (deletes the file)
    model.markAsViewed(msg.id);

    if (imageBytes == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            elevation: 0,
            title: const Text('View Once', style: TextStyle(color: Colors.white70, fontSize: 14)),
            centerTitle: true,
          ),
          body: Center(
            child: InteractiveViewer(
              child: Image.memory(
                imageBytes!,
                errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image, color: Colors.white, size: 64),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showFullScreenImage(BuildContext context, String path, {bool isReceived = false}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            elevation: 0,
            actions: [
              if (isReceived)
                IconButton(
                  icon: const Icon(Icons.download, color: Colors.white),
                  onPressed: () async {
                    try {
                      await Gal.putImage(path);
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                            content: Text('Image saved to gallery'),
                            backgroundColor: Colors.green,
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                    } catch (e) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(
                            content: Text('Failed to save: $e'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    }
                  },
                ),
            ],
          ),
          body: Center(
            child: InteractiveViewer(
              child: Image.file(
                File(path),
                errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image, color: Colors.white, size: 64),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChatInputArea extends StatefulWidget {
  final void Function(String text, {String? attachmentPath, String? attachmentType, bool isViewOnce}) onSend;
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
      final ext = result.files.single.extension?.toLowerCase() ?? '';
      final isImage = ['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext);
      
      if (isImage) {
        _showImagePreview(result.files.single.path!);
      } else {
        widget.onSend("", attachmentPath: result.files.single.path, attachmentType: 'file', isViewOnce: false);
      }
    }
  }

  void _showImagePreview(String path) {
    bool isViewOnce = false;
    final TextEditingController captionController = TextEditingController();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StatefulBuilder(
          builder: (context, setState) => Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
              backgroundColor: Colors.black,
              iconTheme: const IconThemeData(color: Colors.white),
            ),
            body: Column(
              children: [
                Expanded(
                  child: InteractiveViewer(
                    child: Image.file(
                      File(path),
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => const Center(
                        child: Icon(Icons.broken_image, color: Colors.grey, size: 64),
                      ),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  color: Colors.black,
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          setState(() {
                            isViewOnce = !isViewOnce;
                          });
                        },
                        icon: Icon(
                          isViewOnce ? Icons.looks_one : Icons.looks_one_outlined,
                          color: isViewOnce ? AppColors.primary : Colors.white,
                        ),
                        tooltip: "View Once",
                      ),
                      Expanded(
                        child: TextField(
                          controller: captionController,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: "Add a caption...",
                            hintStyle: const TextStyle(color: Colors.white54),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none,
                            ),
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
                            widget.onSend(
                              captionController.text.trim(),
                              attachmentPath: path,
                              attachmentType: 'image',
                              isViewOnce: isViewOnce,
                            );
                            Navigator.pop(context);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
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
