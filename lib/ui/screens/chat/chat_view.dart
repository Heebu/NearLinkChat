import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

import 'chat_viewmodel.dart';

class ChatView extends StatelessWidget {
  final String peerIp;
  const ChatView({super.key, required this.peerIp});

  @override
  Widget build(BuildContext context) {
    final messageController = TextEditingController();

    return ViewModelBuilder<ChatViewModel>.reactive(
      viewModelBuilder: () => ChatViewModel(),
      onViewModelReady: (model) {
        model.connectToPeer(peerIp);
      },
      builder: (context, model, child) => Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () {
              model.closeConnection();
              Navigator.of(context).pop();
            },
          ),
          title: Text(model.isConnected
              ? "Chat with ${peerIp}"
              : "Connecting..."),
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView.builder(
                itemCount: model.messages.length,
                itemBuilder: (context, index) {
                  final msg = model.messages[index];
                  final isMe = msg["sender"] == "me";
                  return Align(
                    alignment:
                    isMe ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(
                          vertical: 4, horizontal: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isMe
                            ? Colors.greenAccent.shade100
                            : Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(msg["text"] ?? ""),
                    ),
                  );
                },
              ),
            ),
            SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: messageController,
                      decoration: const InputDecoration(
                        hintText: "Type a message...",
                        contentPadding: EdgeInsets.symmetric(horizontal: 12),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.send),
                    onPressed: () {
                      model.sendMessage(messageController.text.trim());
                      messageController.clear();
                    },
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}
