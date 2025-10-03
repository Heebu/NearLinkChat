import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';
import 'home_viewmodel.dart';

class HomeView extends StackedView<HomeViewModel> {
  const HomeView({super.key});

  @override
  Widget builder(BuildContext context, HomeViewModel viewModel, Widget? child) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("NearLink"),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '',
              // viewModel.connectionStatus,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                color: viewModel.isConnected ? Colors.green : Colors.red,
              ),
            ),
            const SizedBox(height: 20),

            // Host mode
            ElevatedButton.icon(
              icon: const Icon(Icons.wifi_tethering),
              label: const Text("Start Hosting"),
              onPressed: (){
              //   viewModel.isHosting ? null : viewModel.startHosting,
              }
            ),
            const SizedBox(height: 10),

            // Connect to host
            ElevatedButton.icon(
              icon: const Icon(Icons.link),
              label: const Text("Connect to Peer"),
              onPressed: viewModel.isConnected ? null : () async {
                final controller = TextEditingController();
                final ip = await showDialog<String>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text("Connect to Peer"),
                    content: TextField(
                      controller: controller,
                      decoration: const InputDecoration(
                        labelText: "Enter Host IP Address",
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text("Cancel"),
                      ),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(ctx, controller.text),
                        child: const Text("Connect"),
                      ),
                    ],
                  ),
                );
                if (ip != null && ip.isNotEmpty) {
                  // viewModel.connectToPeer(ip);
                }
              },
            ),
            const SizedBox(height: 20),

            // Navigation options
            if (viewModel.isConnected) ...[
              ElevatedButton.icon(
                icon: const Icon(Icons.chat),
                label: const Text("Go to Chat"),
                onPressed: (){
                  // viewModel.goToChat(context);
                  },
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                icon: const Icon(Icons.call),
                label: const Text("Voice Call"),
                onPressed: (){
                  // viewModel.startVoiceCall(context);
                  },
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  HomeViewModel viewModelBuilder(BuildContext context) => HomeViewModel();
}
