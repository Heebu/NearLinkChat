import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_color.dart';

class HelpSettingsView extends StatelessWidget {
  const HelpSettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final bg = AppColors.background(context);
    final surface = AppColors.surface(context);
    final textColor = AppColors.text(context);
    final subColor = AppColors.textSub(context);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: textColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'help'.tr,
          style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w600),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildFaqItem(
            question: 'How does NearLink work without internet?',
            answer:
                'NearLink communicates directly peer-to-peer using your local Wi-Fi or device personal hotspot. As long as devices are on the same Wi-Fi network, they can message, transfer files, and make audio/video calls with zero internet data usage.',
            textColor: textColor,
            subColor: subColor,
            surface: surface,
          ),
          const SizedBox(height: 12),
          _buildFaqItem(
            question: 'Why can\'t I see other peers on my network?',
            answer:
                'Make sure:\n1. Both devices are connected to the exact same Wi-Fi router or one device is connected to the other\'s Hotspot.\n2. AP/Client Isolation is turned off in the Wi-Fi router settings.\n3. Location/Nearby Devices permissions are granted on both devices.',
            textColor: textColor,
            subColor: subColor,
            surface: surface,
          ),
          const SizedBox(height: 12),
          _buildFaqItem(
            question: 'How do video & voice calls work?',
            answer:
                'NearLink uses direct WebRTC peer connections. When a call is placed, audio and video streams travel over high-speed local UDP without passing through any external servers.',
            textColor: textColor,
            subColor: subColor,
            surface: surface,
          ),
          const SizedBox(height: 12),
          _buildFaqItem(
            question: 'Are my messages secure and isolated?',
            answer:
                'Yes. Messages are saved strictly in local device storage. Direct messages (DMs), custom groups, and the Community Room maintain strict data isolation and never leak into each other.',
            textColor: textColor,
            subColor: subColor,
            surface: surface,
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              'NearLink v1.0.0 • Local Mesh Messenger',
              style: GoogleFonts.poppins(color: subColor, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFaqItem({
    required String question,
    required String answer,
    required Color textColor,
    required Color subColor,
    required Color surface,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        title: Text(
          question,
          style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w600, fontSize: 14),
        ),
        iconColor: AppColors.primary,
        collapsedIconColor: subColor,
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Text(
            answer,
            style: GoogleFonts.poppins(color: subColor, fontSize: 13, height: 1.5),
          ),
        ],
      ),
    );
  }
}
