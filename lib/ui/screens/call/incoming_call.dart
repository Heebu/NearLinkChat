import 'package:flutter/material.dart';
import 'package:near_link/core/services/socket_service.dart';
import 'call_view.dart';

class IncomingCallScreen extends StatelessWidget {
  final String callerName;
  final String callerIp;
  final String callId;

  const IncomingCallScreen({
    super.key,
    required this.callerName,
    required this.callerIp,
    required this.callId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black87,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Incoming Call', style: TextStyle(color: Colors.white70, fontSize: 18)),
            const SizedBox(height: 12),
            Text(callerName, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FloatingActionButton(
                  heroTag: 'decline',
                  backgroundColor: Colors.red,
                  onPressed: () {
                    SocketService().rejectCall();
                    Navigator.pop(context);
                  },
                  child: const Icon(Icons.call_end),
                ),
                const SizedBox(width: 40),
                FloatingActionButton(
                  heroTag: 'accept',
                  backgroundColor: Colors.green,
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CallView(peerIp: callerIp, peerName: callerName, isIncoming: true),
                      ),
                    );
                  },
                  child: const Icon(Icons.call),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
