import 'package:flutter/material.dart';
import '../../../logic/managers/connection_manager.dart';

class ConnectView extends StatefulWidget {
  const ConnectView({Key? key}) : super(key: key);

  @override
  State<ConnectView> createState() => _ConnectViewState();
}

class _ConnectViewState extends State<ConnectView> {
  final TextEditingController _ipController = TextEditingController();
  bool _isHosting = false;
  String _status = "Not connected";

  @override
  void initState() {
    super.initState();
    ConnectionManager.onStatusChanged = (status) {
      setState(() => _status = status);
    };
  }

  void _startHost() async {
    await ConnectionManager.startServer();
    setState(() => _isHosting = true);
  }

  void _connectToHost() async {
    if (_ipController.text.isEmpty) return;
    await ConnectionManager.connectToServer(_ipController.text);
  }

  void _disconnect() async {
    await ConnectionManager.disconnect();
    setState(() {
      _isHosting = false;
      _status = "Disconnected";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Connect Devices"),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text("Status: $_status",
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 20),

            // Host Section
            ElevatedButton.icon(
              onPressed: _isHosting ? null : _startHost,
              icon: const Icon(Icons.wifi_tethering),
              label: const Text("Host a Session"),
            ),
            const SizedBox(height: 10),

            // Connect Section
            TextField(
              controller: _ipController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: "Enter Host IP Address",
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: _connectToHost,
              icon: const Icon(Icons.link),
              label: const Text("Connect to Host"),
            ),

            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: _disconnect,
              icon: const Icon(Icons.close),
              label: const Text("Disconnect"),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            ),

            const Spacer(),
            const Divider(),
            Text(
              "Tip:\n• The host device must start a session first.\n"
                  "• The other device connects using the host's IP.\n"
                  "• Both devices must be on the same Wi-Fi or hotspot.",
              style: TextStyle(color: Colors.grey[700]),
            ),
          ],
        ),
      ),
    );
  }
}
