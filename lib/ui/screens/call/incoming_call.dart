import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:near_link/core/constants/app_color.dart';
import 'package:near_link/core/services/socket_service.dart';
import 'call_view.dart';

class IncomingCallScreen extends StatelessWidget {
  final String callerName;
  final String callerIp;
  final String callId;
  final bool isVideo;
  final String? callerAvatar;

  const IncomingCallScreen({
    super.key,
    required this.callerName,
    required this.callerIp,
    required this.callId,
    this.isVideo = false,
    this.callerAvatar,
  });

  @override
  Widget build(BuildContext context) {
    final hasAvatar = callerAvatar != null && File(callerAvatar!).existsSync();

    return Scaffold(
      backgroundColor: Colors.black87,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (hasAvatar)
              CircleAvatar(
                radius: 54,
                backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                backgroundImage: FileImage(File(callerAvatar!)),
              )
            else
              CircleAvatar(
                radius: 54,
                backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                child: Icon(
                  isVideo ? Icons.videocam : Icons.call,
                  color: AppColors.primary,
                  size: 48,
                ),
              ),
            const SizedBox(height: 24),
            Text(
              isVideo ? 'Incoming Video Call' : 'Incoming Call',
              style: GoogleFonts.poppins(color: Colors.white70, fontSize: 16),
            ),
            const SizedBox(height: 12),
            Text(
              callerName,
              style: GoogleFonts.poppins(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              callerIp,
              style: GoogleFonts.poppins(color: Colors.white38, fontSize: 14),
            ),
            const SizedBox(height: 48),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FloatingActionButton.large(
                  heroTag: 'decline',
                  backgroundColor: AppColors.error,
                  onPressed: () {
                    SocketService().rejectCall();
                    Navigator.pop(context);
                  },
                  child: const Icon(Icons.call_end, color: Colors.white, size: 32),
                ),
                const SizedBox(width: 50),
                FloatingActionButton.large(
                  heroTag: 'accept',
                  backgroundColor: AppColors.online,
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CallView(
                          peerIp: callerIp,
                          peerName: callerName,
                          isIncoming: true,
                          isVideo: isVideo,
                        ),
                      ),
                    );
                  },
                  child: Icon(isVideo ? Icons.videocam : Icons.call, color: Colors.white, size: 32),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
