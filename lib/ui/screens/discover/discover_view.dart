import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';
import 'discover_viewmodel.dart';
import '../chat/chat_view.dart';

class DiscoveryView extends StatelessWidget {
  const DiscoveryView({super.key});

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<DiscoveryViewModel>.reactive(
      viewModelBuilder: () => DiscoveryViewModel(),
      onViewModelReady: (model) => model.init(),
      builder: (context, model, _) => Scaffold(
        appBar: AppBar(title: const Text('Nearby Devices')),
        body: model.peers.isEmpty
            ? const Center(child: Text("🔍 Scanning for peers..."))
            : ListView.builder(
          itemCount: model.peers.length,
          itemBuilder: (context, index) {
            final peer = model.peers[index];
            return Card(
              child: ListTile(
                title: Text(peer["name"] ?? "Unknown"),
                subtitle: Text(peer["ip"] ?? ""),
                trailing: IconButton(
                  icon: const Icon(Icons.chat),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChatView(peerIp: peer["ip"]!),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
