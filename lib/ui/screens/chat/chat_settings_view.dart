import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:stacked/stacked.dart';
import '../../../core/constants/app_color.dart';
import 'chat_settings_viewmodel.dart';

class ChatSettingsView extends StatelessWidget {
  final String peerIp;
  final String peerName;

  const ChatSettingsView({super.key, required this.peerIp, required this.peerName});

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<ChatSettingsViewModel>.reactive(
      viewModelBuilder: () => ChatSettingsViewModel(peerIp: peerIp, peerName: peerName),
      onViewModelReady: (model) => model.init(),
      builder: (context, model, child) {
        return Scaffold(
          backgroundColor: AppColors.darkBackground,
          appBar: AppBar(
            backgroundColor: AppColors.darkSurface,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text("Contact Info", style: GoogleFonts.poppins(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
          ),
          body: model.isBusy
              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
              : SingleChildScrollView(
                  child: Column(
                    children: [
                      const SizedBox(height: 24),
                      CircleAvatar(
                        radius: 60,
                        backgroundColor: AppColors.primary,
                        child: Text(
                          peerName.isNotEmpty ? peerName[0].toUpperCase() : '?',
                          style: const TextStyle(fontSize: 48, color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        peerName,
                        style: GoogleFonts.poppins(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        peerIp,
                        style: const TextStyle(color: Colors.grey, fontSize: 14),
                      ),
                      const SizedBox(height: 32),
                      Container(
                        color: AppColors.darkSurface,
                        child: Column(
                          children: [
                            ListTile(
                              leading: const Icon(Icons.timer, color: AppColors.primary),
                              title: const Text("Disappearing Messages", style: TextStyle(color: Colors.white)),
                              subtitle: Text(
                                _getTimerText(model.settings.disappearingTimerHours),
                                style: const TextStyle(color: Colors.grey),
                              ),
                              onTap: () => _showDisappearingTimerDialog(context, model),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        color: AppColors.darkSurface,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text("Media, Links, and Docs", style: TextStyle(color: Colors.white, fontSize: 16)),
                                Text("${model.mediaMessages.length} >", style: const TextStyle(color: Colors.grey)),
                              ],
                            ),
                            const SizedBox(height: 16),
                            if (model.mediaMessages.isEmpty)
                              const Text("No media shared yet.", style: TextStyle(color: Colors.grey))
                            else
                              SizedBox(
                                height: 80,
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: model.mediaMessages.length,
                                  itemBuilder: (context, index) {
                                    final msg = model.mediaMessages[index];
                                    if (msg.isViewOnce) {
                                       return Container(
                                        width: 80,
                                        margin: const EdgeInsets.only(right: 8),
                                        color: Colors.black26,
                                        child: const Center(child: Icon(Icons.one_x_mobiledata, color: Colors.grey, size: 36)),
                                      );
                                    }
                                    if (msg.attachmentType == 'image') {
                                      return Container(
                                        width: 80,
                                        margin: const EdgeInsets.only(right: 8),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: Image.file(
                                            File(msg.attachmentLocalPath!),
                                            fit: BoxFit.cover,
                                            errorBuilder: (context, error, stackTrace) => Container(
                                              color: Colors.black26,
                                              child: const Icon(Icons.broken_image, color: Colors.grey),
                                            ),
                                          ),
                                        ),
                                      );
                                    } else {
                                      return Container(
                                        width: 80,
                                        margin: const EdgeInsets.only(right: 8),
                                        decoration: BoxDecoration(
                                          color: Colors.black26,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Icon(
                                          msg.attachmentType == 'audio' ? Icons.audiotrack : Icons.insert_drive_file,
                                          color: Colors.white54,
                                        ),
                                      );
                                    }
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }

  String _getTimerText(int hours) {
    if (hours == 0) return "Off";
    if (hours == 24) return "24 hours";
    if (hours == 168) return "7 days";
    if (hours == 2160) return "90 days";
    return "$hours hours";
  }

  void _showDisappearingTimerDialog(BuildContext context, ChatSettingsViewModel model) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.darkSurface,
          title: const Text("Message Timer", style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _timerOption(context, model, "Off", 0),
              _timerOption(context, model, "24 hours", 24),
              _timerOption(context, model, "7 days", 168),
              _timerOption(context, model, "90 days", 2160),
            ],
          ),
        );
      },
    );
  }

  Widget _timerOption(BuildContext context, ChatSettingsViewModel model, String label, int hours) {
    return RadioListTile<int>(
      title: Text(label, style: const TextStyle(color: Colors.white)),
      value: hours,
      groupValue: model.settings.disappearingTimerHours,
      activeColor: AppColors.primary,
      onChanged: (val) {
        if (val != null) {
          model.updateDisappearingTimer(val);
          Navigator.pop(context);
        }
      },
    );
  }
}
