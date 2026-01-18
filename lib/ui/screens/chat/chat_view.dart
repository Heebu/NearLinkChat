import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';
import '../../../data/models/message_model.dart';
import 'chat_viewmodel.dart';

class ChatView extends StatelessWidget {
  final String peerIp;
  const ChatView({super.key, required this.peerIp});

  @override
  Widget build(BuildContext context) {
    final messageController = TextEditingController();

    return ViewModelBuilder<ChatViewModel>.reactive(
      viewModelBuilder: () => ChatViewModel(),
      onViewModelReady: (model) => model.connectToPeer(peerIp),
      builder: (context, model, child) => Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () {
              model.closeConnection();
              Navigator.of(context).pop();
            },
          ),
          title: Text(
            model.isConnected ? "Chat with $peerIp" : "Connecting...",
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: StreamBuilder<MessageModel>(
                stream: model.messages,
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: Text("No messages yet."));
                  }

                  // We'll buffer messages locally for display
                  final messages = <MessageModel>[];
                  if (snapshot.data != null) {
                    messages.add(snapshot.data!);
                  }

                  return ListView.builder(
                    reverse: true,
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      final isMe = msg.senderId == model.localIp;

                      return Align(
                        alignment: isMe
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(
                            vertical: 4,
                            horizontal: 8,
                          ),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: isMe
                                ? Colors.greenAccent.shade100
                                : Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                msg.content,
                                style: const TextStyle(fontSize: 15),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _formatTime(msg.timestamp),
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8.0,
                  vertical: 6.0,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: messageController,
                        decoration: InputDecoration(
                          hintText: "Type a message...",
                          filled: true,
                          fillColor: Colors.grey.shade100,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        onSubmitted: (_) {
                          _sendMessage(model, messageController);
                        },
                      ),
                    ),

                    IconButton(
                      icon: const Icon(Icons.attach_file),
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("File sharing coming soon!"),
                          ),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.send),
                      color: Colors.green,
                      onPressed: () {
                        _sendMessage(model, messageController);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _sendMessage(ChatViewModel model, TextEditingController controller) {
    final text = controller.text.trim();
    if (text.isNotEmpty) {
      model.sendMessage(text);
      controller.clear();
    }
  }

  String _formatTime(DateTime timestamp) {
    final h = timestamp.hour.toString().padLeft(2, '0');
    final m = timestamp.minute.toString().padLeft(2, '0');
    return "$h:$m";
  }
}
