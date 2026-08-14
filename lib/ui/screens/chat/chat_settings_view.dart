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
          body: model.isBusy
              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
              : CustomScrollView(
                  slivers: [
                    // Profile Header
                    SliverAppBar(
                      expandedHeight: 260,
                      pinned: true,
                      backgroundColor: AppColors.darkSurface,
                      leading: IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                      flexibleSpace: FlexibleSpaceBar(
                        background: Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [AppColors.darkSurface, AppColors.darkBackground],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(height: 60),
                              CircleAvatar(
                                radius: 56,
                                backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                                child: Text(
                                  peerName.isNotEmpty ? peerName[0].toUpperCase() : '?',
                                  style: GoogleFonts.poppins(fontSize: 40, color: AppColors.primary, fontWeight: FontWeight.bold),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                peerName,
                                style: GoogleFonts.poppins(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                peerIp,
                                style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Quick Actions
                    SliverToBoxAdapter(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: AppColors.darkSurface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _quickAction(Icons.call, 'Call', AppColors.primary),
                            _quickAction(Icons.videocam, 'Video', AppColors.primary),
                            _quickAction(Icons.search, 'Search', AppColors.primary),
                            _quickAction(
                              model.settings.isMuted ? Icons.volume_off : Icons.volume_up,
                              model.settings.isMuted ? 'Unmute' : 'Mute',
                              model.settings.isMuted ? AppColors.error : AppColors.primary,
                              onTap: () => model.toggleMute(),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Disappearing Messages
                    SliverToBoxAdapter(
                      child: _buildSection(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.timer_outlined, color: AppColors.textSecondary),
                            title: Text("Disappearing Messages", style: GoogleFonts.poppins(color: Colors.white, fontSize: 15)),
                            subtitle: Text(
                              _getTimerText(model.settings.disappearingTimerHours),
                              style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 12),
                            ),
                            trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                            onTap: () => _showDisappearingTimerDialog(context, model),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                          ),
                        ],
                      ),
                    ),

                    // Media Gallery
                    SliverToBoxAdapter(
                      child: _buildSection(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "Media, Links, and Docs",
                                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500),
                                ),
                                Text(
                                  "${model.mediaMessages.length} >",
                                  style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                          if (model.mediaMessages.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(left: 16, bottom: 16),
                              child: Text("No media shared yet", style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 13)),
                            )
                          else
                            SizedBox(
                              height: 90,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                itemCount: model.mediaMessages.length,
                                itemBuilder: (context, index) {
                                  final msg = model.mediaMessages[index];
                                  if (msg.isViewOnce) {
                                    return Container(
                                      width: 90, height: 90,
                                      margin: const EdgeInsets.only(right: 8),
                                      decoration: BoxDecoration(
                                        color: AppColors.darkElevated,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Center(child: Icon(Icons.visibility_off, color: AppColors.textSecondary, size: 30)),
                                    );
                                  }
                                  if (msg.attachmentType == 'image' && msg.attachmentLocalPath != null) {
                                    return Container(
                                      width: 90, height: 90,
                                      margin: const EdgeInsets.only(right: 8),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Image.file(
                                          File(msg.attachmentLocalPath!),
                                          fit: BoxFit.cover,
                                          errorBuilder: (c, e, s) => Container(
                                            color: AppColors.darkElevated,
                                            child: const Icon(Icons.broken_image, color: AppColors.textSecondary),
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                  return Container(
                                    width: 90, height: 90,
                                    margin: const EdgeInsets.only(right: 8),
                                    decoration: BoxDecoration(
                                      color: AppColors.darkElevated,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      msg.attachmentType == 'audio' ? Icons.audiotrack : Icons.insert_drive_file,
                                      color: AppColors.textSecondary, size: 30,
                                    ),
                                  );
                                },
                              ),
                            ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),

                    // Starred Messages
                    SliverToBoxAdapter(
                      child: _buildSection(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.star, color: AppColors.starColor),
                            title: Text("Starred Messages", style: GoogleFonts.poppins(color: Colors.white, fontSize: 15)),
                            subtitle: Text(
                              "${model.starredCount} starred",
                              style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 12),
                            ),
                            trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                            onTap: () {
                              // TODO: show starred messages list
                            },
                          ),
                        ],
                      ),
                    ),

                    // Danger Zone
                    SliverToBoxAdapter(
                      child: _buildSection(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.delete_sweep, color: AppColors.error),
                            title: Text("Clear Chat", style: GoogleFonts.poppins(color: AppColors.error, fontSize: 15)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                            onTap: () => _showClearConfirmation(context, model),
                          ),
                          const Divider(color: AppColors.divider, height: 1, indent: 56),
                          ListTile(
                            leading: const Icon(Icons.block, color: AppColors.error),
                            title: Text("Block", style: GoogleFonts.poppins(color: AppColors.error, fontSize: 15)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                            onTap: () {
                              // TODO: implement block
                            },
                          ),
                        ],
                      ),
                    ),

                    const SliverToBoxAdapter(child: SizedBox(height: 40)),
                  ],
                ),
        );
      },
    );
  }

  Widget _quickAction(IconData icon, String label, Color color, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 6),
          Text(label, style: GoogleFonts.poppins(color: color, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildSection({required List<Widget> children}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(children: children),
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
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.darkSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text("Disappearing Messages", style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Messages will be deleted after the selected time",
              style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 16),
            _timerOption(context, model, "Off", 0),
            _timerOption(context, model, "24 hours", 24),
            _timerOption(context, model, "7 days", 168),
            _timerOption(context, model, "90 days", 2160),
          ],
        ),
      ),
    );
  }

  Widget _timerOption(BuildContext context, ChatSettingsViewModel model, String label, int hours) {
    final isSelected = model.settings.disappearingTimerHours == hours;
    return ListTile(
      title: Text(label, style: GoogleFonts.poppins(color: Colors.white)),
      trailing: Icon(
        isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        color: isSelected ? AppColors.primary : Colors.grey,
      ),
      onTap: () {
        model.updateDisappearingTimer(hours);
        Navigator.pop(context);
      },
    );
  }

  void _showClearConfirmation(BuildContext context, ChatSettingsViewModel model) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.darkSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text("Clear Chat", style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
        content: Text(
          "Are you sure you want to delete all messages in this chat?",
          style: GoogleFonts.poppins(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              model.clearChat();
              Navigator.pop(context);
            },
            child: const Text('Clear', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}
