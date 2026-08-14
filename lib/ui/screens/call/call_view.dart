import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';
import 'call_viewmodel.dart';

class CallView extends StatelessWidget {
  final String peerIp;
  final String? peerName;
  final bool isIncoming;

  const CallView({super.key, required this.peerIp, this.peerName, this.isIncoming = false});

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<CallViewModel>.reactive(
      viewModelBuilder: () => CallViewModel(),
      onViewModelReady: (model) {
        model.initConnection(peerIp, isIncoming: isIncoming, onCallEnded: () => Navigator.of(context).pop());
      },
      builder: (context, model, child) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: Text(
            model.isInCall
                ? "In Call with ${peerName ?? peerIp}"
                : model.isCalling
                ? "Calling ${peerName ?? peerIp}..."
                : model.isReceiving
                ? "Incoming Call"
                : "Initializing...",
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: _buildCallStateUI(context, model),
            ),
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
              "Connected",
              style: TextStyle(fontSize: 18, color: Colors.grey[600]),
            ),
            const SizedBox(height: 10),
            Text(
              model.callDuration,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: Icon(model.isMuted ? Icons.mic_off : Icons.mic),
                  color: model.isMuted ? Colors.red : Colors.grey[700],
                  iconSize: 32,
                  onPressed: model.toggleMute,
                ),
                const SizedBox(width: 20),
                ElevatedButton.icon(
                  icon: const Icon(Icons.call_end),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                  onPressed: model.endCall,
                  label: const Text("End Call", style: TextStyle(fontSize: 18, color: Colors.white)),
                ),
                const SizedBox(width: 20),
                IconButton(
                  icon: Icon(model.isSpeakerOn ? Icons.volume_up : Icons.volume_down),
                  color: model.isSpeakerOn ? Colors.blue : Colors.grey[700],
                  iconSize: 32,
                  onPressed: model.toggleSpeaker,
                ),
              ],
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
            Text("Calling $peerIp...",
                style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 10),
            Text(model.callStatus, style: TextStyle(color: Colors.grey[500])),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              icon: const Icon(Icons.call_end),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                padding:
                const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              ),
              onPressed: model.endCall,
              label: const Text("Cancel"),
            ),
          ],
        ),
      );
    } else {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 20),
          Text(model.callStatus),
        ],
      );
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
    _scale = Tween<double>(begin: 0.9, end: 1.1).animate(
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
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ScaleTransition(
          scale: _scale,
          child: CircleAvatar(
            radius: 60,
            backgroundColor: widget.color.withValues(alpha: 0.1),
            child: Icon(widget.icon, color: widget.color, size: 60),
          ),
        ),
        const SizedBox(height: 30),
        widget.child,
      ],
    );
  }
}
