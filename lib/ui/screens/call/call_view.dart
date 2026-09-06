import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:stacked/stacked.dart';
import '../../../core/constants/app_color.dart';
import 'call_viewmodel.dart';

class CallView extends StatelessWidget {
  final String peerIp;
  final String? peerName;
  final bool isIncoming;
  final bool isVideo;

  const CallView({
    super.key,
    required this.peerIp,
    this.peerName,
    this.isIncoming = false,
    this.isVideo = false,
  });

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<CallViewModel>.reactive(
      viewModelBuilder: () => CallViewModel(),
      onViewModelReady: (model) {
        model.initConnection(
          peerIp,
          name: peerName,
          isIncoming: isIncoming,
          isVideo: isVideo,
          onCallEnded: () => Navigator.of(context).pop(),
        );
      },
      builder: (context, model, child) => Scaffold(
        backgroundColor: AppColors.darkBackground,
        body: SafeArea(
          child: model.isVideo
              ? _buildVideoCallUI(context, model)
              : _buildAudioCallUI(context, model),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // VIDEO CALL UI
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildVideoCallUI(BuildContext context, CallViewModel model) {
    if (model.permissionDenied) {
      return _buildPermissionDeniedUI(context, model);
    }
    return Stack(
      children: [
        // 1. Remote Video Stream (or full-screen placeholder)
        Positioned.fill(
          child: model.isInCall
              ? RTCVideoView(
                  model.remoteRenderer,
                  objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                )
              : RTCVideoView(
                  model.localRenderer,
                  mirror: true,
                  objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                ),
        ),

        // Gradient overlay for contrast
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.6),
                  Colors.transparent,
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.7),
                ],
                stops: const [0.0, 0.2, 0.7, 1.0],
              ),
            ),
          ),
        ),

        // 2. Picture-in-Picture Local Video (when in-call)
        if (model.isInCall)
          Positioned(
            top: 20,
            right: 16,
            width: 110,
            height: 160,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.darkElevated,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white24, width: 2),
                ),
                child: model.isVideoOff
                    ? const Center(
                        child: Icon(Icons.videocam_off, color: Colors.white54, size: 30),
                      )
                    : RTCVideoView(
                        model.localRenderer,
                        mirror: true,
                        objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                      ),
              ),
            ),
          ),

        // 3. Top Header: Caller info & duration
        Positioned(
          top: 16,
          left: 20,
          right: model.isInCall ? 140 : 20,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                model.peerName ?? peerName ?? peerIp,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  shadows: [const Shadow(blurRadius: 8, color: Colors.black)],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                model.isInCall ? model.callDuration : model.callStatus,
                style: GoogleFonts.poppins(
                  color: model.isInCall ? AppColors.online : Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  shadows: [const Shadow(blurRadius: 6, color: Colors.black)],
                ),
              ),
            ],
          ),
        ),

        // 4. Bottom Control Bar
        Positioned(
          bottom: 24,
          left: 16,
          right: 16,
          child: _buildVideoControls(context, model),
        ),
      ],
    );
  }

  Widget _buildVideoControls(BuildContext context, CallViewModel model) {
    if (model.isReceiving) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          FloatingActionButton(
            heroTag: 'video_reject',
            backgroundColor: AppColors.error,
            onPressed: model.rejectCall,
            child: const Icon(Icons.call_end, color: Colors.white, size: 28),
          ),
          FloatingActionButton(
            heroTag: 'video_accept',
            backgroundColor: AppColors.online,
            onPressed: model.acceptCall,
            child: const Icon(Icons.videocam, color: Colors.white, size: 28),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.darkElevated.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(36),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Mute Audio
          IconButton(
            icon: Icon(model.isMuted ? Icons.mic_off : Icons.mic),
            color: model.isMuted ? AppColors.error : Colors.white,
            iconSize: 26,
            onPressed: model.toggleMute,
          ),
          // Toggle Camera Off/On
          IconButton(
            icon: Icon(model.isVideoOff ? Icons.videocam_off : Icons.videocam),
            color: model.isVideoOff ? AppColors.error : Colors.white,
            iconSize: 26,
            onPressed: model.toggleVideo,
          ),
          // Flip Camera
          IconButton(
            icon: const Icon(Icons.cameraswitch),
            color: Colors.white,
            iconSize: 26,
            onPressed: model.switchCamera,
          ),
          // Speakerphone
          IconButton(
            icon: Icon(model.isSpeakerOn ? Icons.volume_up : Icons.volume_down),
            color: model.isSpeakerOn ? AppColors.primary : Colors.white70,
            iconSize: 26,
            onPressed: model.toggleSpeaker,
          ),
          // End Call
          FloatingActionButton.small(
            heroTag: 'video_end_btn',
            backgroundColor: AppColors.error,
            onPressed: model.endCall,
            child: const Icon(Icons.call_end, color: Colors.white, size: 22),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionDeniedUI(BuildContext context, CallViewModel model) {
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  model.deniedPermissionName == 'Microphone' ? Icons.mic_off : Icons.videocam_off,
                  color: AppColors.error,
                  size: 64,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                "${model.deniedPermissionName ?? 'Camera'} Permission Required",
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                "NearLink needs ${model.deniedPermissionName?.toLowerCase() ?? 'camera'} access to connect this call. Please enable permission in your device app settings.",
                style: GoogleFonts.poppins(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.settings, size: 20),
                  label: Text(
                    "Open Settings",
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 16),
                  ),
                  onPressed: model.openSettings,
                ),
              ),
              if (model.isVideo) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white24),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    icon: const Icon(Icons.call, size: 20),
                    label: Text(
                      "Continue with Voice Only",
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 15),
                    ),
                    onPressed: model.switchToAudioCall,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  "Cancel Call",
                  style: GoogleFonts.poppins(color: AppColors.error, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // AUDIO CALL UI
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildAudioCallUI(BuildContext context, CallViewModel model) {
    if (model.permissionDenied) {
      return _buildPermissionDeniedUI(context, model);
    }
    return Column(
      children: [
        // App Bar
        AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            "NearLink Call",
            style: GoogleFonts.poppins(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
          ),
          centerTitle: true,
        ),

        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: _buildAudioCallState(context, model),
            ),
          ),
        ),

        // Bottom Controls
        Padding(
          padding: const EdgeInsets.only(bottom: 40.0),
          child: _buildAudioControls(context, model),
        ),
      ],
    );
  }

  Widget _buildAudioCallState(BuildContext context, CallViewModel model) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _AnimatedPulseIcon(
          color: model.isInCall
              ? AppColors.online
              : model.isCalling
                  ? AppColors.primary
                  : Colors.orange,
          icon: model.isInCall
              ? Icons.phone_in_talk
              : model.isCalling
                  ? Icons.call_made
                  : Icons.ring_volume,
          avatarPath: model.peerAvatar,
          child: Column(
            children: [
              const SizedBox(height: 24),
              Text(
                model.peerName ?? peerName ?? peerIp,
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                peerIp,
                style: GoogleFonts.poppins(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              Text(
                model.isInCall ? model.callDuration : model.callStatus,
                style: GoogleFonts.poppins(
                  fontSize: model.isInCall ? 28 : 16,
                  fontWeight: model.isInCall ? FontWeight.bold : FontWeight.w500,
                  color: model.isInCall ? AppColors.online : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAudioControls(BuildContext context, CallViewModel model) {
    if (model.isReceiving) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FloatingActionButton.large(
            heroTag: 'audio_reject',
            backgroundColor: AppColors.error,
            onPressed: model.rejectCall,
            child: const Icon(Icons.call_end, color: Colors.white, size: 32),
          ),
          const SizedBox(width: 60),
          FloatingActionButton.large(
            heroTag: 'audio_accept',
            backgroundColor: AppColors.online,
            onPressed: model.acceptCall,
            child: const Icon(Icons.call, color: Colors.white, size: 32),
          ),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        FloatingActionButton(
          heroTag: 'audio_mute_btn',
          backgroundColor: model.isMuted ? AppColors.error : AppColors.darkElevated,
          onPressed: model.toggleMute,
          child: Icon(model.isMuted ? Icons.mic_off : Icons.mic, color: Colors.white, size: 28),
        ),
        FloatingActionButton(
          heroTag: 'audio_speaker_btn',
          backgroundColor: model.isSpeakerOn ? AppColors.primary : AppColors.darkElevated,
          onPressed: model.toggleSpeaker,
          child: Icon(model.isSpeakerOn ? Icons.volume_up : Icons.volume_down, color: Colors.white, size: 28),
        ),
        FloatingActionButton(
          heroTag: 'audio_end_btn',
          backgroundColor: AppColors.error,
          onPressed: model.endCall,
          child: const Icon(Icons.call_end, color: Colors.white, size: 28),
        ),
      ],
    );
  }
}

class _AnimatedPulseIcon extends StatefulWidget {
  final Color color;
  final IconData icon;
  final Widget child;
  final String? avatarPath;

  const _AnimatedPulseIcon({
    required this.color,
    required this.icon,
    required this.child,
    this.avatarPath,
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
            backgroundImage: widget.avatarPath != null && File(widget.avatarPath!).existsSync()
                ? FileImage(File(widget.avatarPath!))
                : null,
            child: (widget.avatarPath != null && File(widget.avatarPath!).existsSync())
                ? null
                : Icon(widget.icon, color: widget.color, size: 60),
          ),
        ),
        const SizedBox(height: 30),
        widget.child,
      ],
    );
  }
}
