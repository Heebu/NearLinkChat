import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';
import '../discover/discover_view.dart';
import 'home_viewmodel.dart';

class HomeView extends StackedView<HomeViewModel> {
  const HomeView({super.key});

  @override
  Widget builder(BuildContext context, HomeViewModel viewModel, Widget? child) {
    // Check for user name on load
    if (!viewModel.hasCheckedProfile) {
      viewModel.hasCheckedProfile = true;
      // Post frame to avoid during build
      WidgetsBinding.instance.addPostFrameCallback((_) {
        viewModel.init(context);
      });
    }

    return Scaffold(
      appBar: AppBar(title: const Text("NearLink"), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Local IP section
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    "Your IP: ${viewModel.localIp}",
                    style: const TextStyle(fontSize: 16),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.copy),
                  onPressed: viewModel.localIp.contains("Error")
                      ? null
                      : viewModel.copyLocalIp,
                  tooltip: "Copy IP",
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              viewModel.connectionStatus,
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
              onPressed: viewModel.isHosting
                  ? null
                  : () => viewModel.startHosting(),
            ),
            const SizedBox(height: 10),

            // Connect to host
            ElevatedButton.icon(
              icon: const Icon(Icons.link),
              label: const Text("Connect to Peer"),
              onPressed: viewModel.isConnected
                  ? null
                  : () async {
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
                            keyboardType: TextInputType.number,
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text("Cancel"),
                            ),
                            ElevatedButton(
                              onPressed: () =>
                                  Navigator.pop(ctx, controller.text.trim()),
                              child: const Text("Connect"),
                            ),
                          ],
                        ),
                      );
                      if (ip != null && ip.isNotEmpty) {
                        viewModel.connectToPeer(context, ip);
                      }
                    },
            ),
            const SizedBox(height: 20),
            if (!viewModel.isConnected)
              ElevatedButton.icon(
                icon: const Icon(Icons.wifi_tethering),
                label: const Text("Scan Nearby Devices"),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const DiscoveryView()),
                  );
                },
              ),

            // Navigation options
            if (viewModel.isConnected) ...[
              ElevatedButton.icon(
                icon: const Icon(Icons.chat),
                label: const Text("Go to Chat"),
                onPressed: () => viewModel.goToChat(context, "192.168.0.103"),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                icon: const Icon(Icons.call),
                label: const Text("Voice Call"),
                onPressed: () => viewModel.startVoiceCall(context),
              ),
            ],

            if (viewModel.isConnected) ...[
              ElevatedButton.icon(
                icon: const Icon(Icons.cancel),
                label: const Text("Disconnect"),
                onPressed: viewModel.disconnect,
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  HomeViewModel viewModelBuilder(BuildContext context) => HomeViewModel();

  @override
  void onViewModelReady(HomeViewModel viewModel) {
    super.onViewModelReady(viewModel);
  }
}
