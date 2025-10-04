import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';
import 'call_viewmodel.dart';

class CallView extends StatelessWidget {
  final String peerIp;
  const CallView({super.key, required this.peerIp});

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<CallViewModel>.reactive(
      viewModelBuilder: () => CallViewModel(),
      onViewModelReady: (model) {
        model.initConnection(peerIp);
      },
      builder: (context, model, child) => Scaffold(
        appBar: AppBar(
          title: Text(
            model.isInCall
                ? "In Call with $peerIp"
                : model.isCalling
                ? "Calling $peerIp..."
                : model.isReceiving
                ? "Incoming Call"
                : "Connecting...",
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.call_end, color: Colors.red),
              onPressed: model.endCall,
            ),
          ],
        ),
        body: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: _buildCallStateUI(context, model),
          ),
        ),
      ),
    );
  }

  Widget _buildCallStateUI(BuildContext context, CallViewModel model) {
    if (model.isInCall) {
      return _AnimatedPulseIcon(
        color: Colors.green,
        icon: Icons.call,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            Text(
              "In Call with ${model.peerIp ?? 'Peer'}",
              style: const TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 10),
            Text(
              model.callDuration,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              icon: const Icon(Icons.call_end),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                padding:
                const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              ),
              onPressed: model.endCall,
              label: const Text("End Call"),
            ),
          ],
        ),
      );
    } else if (model.isReceiving) {
      return _AnimatedPulseIcon(
        color: Colors.orange,
        icon: Icons.ring_volume,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            Text(
              "${model.peerIp ?? 'Peer'} is calling you...",
              style: const TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  icon: const Icon(Icons.call),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 12),
                  ),
                  onPressed: model.acceptCall,
                  label: const Text("Accept"),
                ),
                const SizedBox(width: 20),
                ElevatedButton.icon(
                  icon: const Icon(Icons.call_end),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 12),
                  ),
                  onPressed: model.rejectCall,
                  label: const Text("Reject"),
                ),
              ],
            ),
          ],
        ),
      );
    } else if (model.isCalling) {
      return _AnimatedPulseIcon(
        color: Colors.blue,
        icon: Icons.phone_in_talk,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            Text("Calling ${model.peerIp ?? 'Peer'}...",
                style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              icon: const Icon(Icons.call_end),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                padding:
                const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              onPressed: model.endCall,
              label: const Text("Cancel"),
            ),
          ],
        ),
      );
    } else {
      return const CircularProgressIndicator();
    }
  }
}

class _AnimatedPulseIcon extends StatefulWidget {
  final Color color;
  final IconData icon;
  final Widget child;

  const _AnimatedPulseIcon({
    required this.color,
    required this.icon,
    required this.child,
  });

  @override
  State<_AnimatedPulseIcon> createState() => _AnimatedPulseIconState();
}

class _AnimatedPulseIconState extends State<_AnimatedPulseIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _scale = Tween<double>(begin: 0.9, end: 1.2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 60,
            backgroundColor: widget.color.withOpacity(0.2),
            child: Icon(widget.icon, color: widget.color, size: 60),
          ),
          const SizedBox(height: 30),
          widget.child,
        ],
      ),
    );
  }
}
