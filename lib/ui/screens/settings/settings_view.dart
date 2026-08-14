import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:stacked/stacked.dart';
import '../../../core/constants/app_color.dart';
import 'settings_viewmodel.dart';
import '../profile/profile_view.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<SettingsViewModel>.reactive(
      viewModelBuilder: () => SettingsViewModel(),
      onViewModelReady: (model) => model.init(),
      builder: (context, model, child) => Scaffold(
        backgroundColor: AppColors.darkBackground,
        appBar: AppBar(
          backgroundColor: AppColors.darkSurface,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            "Settings",
            style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ),
        body: model.isBusy
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Profile Card
                  _buildProfileCard(context, model),
                  const SizedBox(height: 24),

                  // Privacy
                  _buildSection(
                    title: 'Privacy',
                    children: [
                      _buildSwitchTile(
                        icon: Icons.visibility,
                        title: 'Last Seen',
                        subtitle: 'Show when you were last online',
                        value: model.lastSeenVisible,
                        onChanged: model.toggleLastSeen,
                      ),
                      const Divider(color: AppColors.divider, height: 1, indent: 56),
                      _buildSwitchTile(
                        icon: Icons.done_all,
                        title: 'Read Receipts',
                        subtitle: 'Show blue ticks when messages are read',
                        value: model.readReceipts,
                        onChanged: model.toggleReadReceipts,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Notifications
                  _buildSection(
                    title: 'Notifications',
                    children: [
                      _buildSwitchTile(
                        icon: Icons.notifications,
                        title: 'Message Notifications',
                        subtitle: 'Show notifications for new messages',
                        value: model.notificationsEnabled,
                        onChanged: model.toggleNotifications,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Appearance
                  _buildSection(
                    title: 'Appearance',
                    children: [
                      _buildDropdownTile(
                        icon: Icons.palette,
                        title: 'Theme',
                        value: model.themeMode,
                        options: ['system', 'dark', 'light'],
                        labels: ['System', 'Dark', 'Light'],
                        onChanged: model.setThemeMode,
                      ),
                      const Divider(color: AppColors.divider, height: 1, indent: 56),
                      _buildDropdownTile(
                        icon: Icons.text_fields,
                        title: 'Font Size',
                        value: model.fontSize,
                        options: ['small', 'medium', 'large'],
                        labels: ['Small', 'Medium', 'Large'],
                        onChanged: model.setFontSize,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // About
                  _buildSection(
                    title: 'About',
                    children: [
                      _buildInfoTile(Icons.info_outline, 'Version', '1.0.0'),
                      const Divider(color: AppColors.divider, height: 1, indent: 56),
                      _buildInfoTile(Icons.wifi, 'Connection', 'Wi-Fi LAN / Hotspot'),
                    ],
                  ),
                  const SizedBox(height: 32),
                ],
              ),
      ),
    );
  }

  Widget _buildProfileCard(BuildContext context, SettingsViewModel model) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ProfileView()),
          );
          model.init(); // refresh after profile edit
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.darkSurface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                child: Text(
                  model.userName.isNotEmpty ? model.userName[0].toUpperCase() : '?',
                  style: GoogleFonts.poppins(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 24,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      model.userName.isNotEmpty ? model.userName : 'Set your name',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      model.about,
                      style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection({required String title, required List<Widget> children}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, bottom: 8),
          child: Text(
            title,
            style: GoogleFonts.poppins(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppColors.darkSurface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.textSecondary),
      title: Text(title, style: GoogleFonts.poppins(color: Colors.white, fontSize: 15)),
      subtitle: Text(subtitle, style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 12)),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: AppColors.primary,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    );
  }

  Widget _buildDropdownTile({
    required IconData icon,
    required String title,
    required String value,
    required List<String> options,
    required List<String> labels,
    required Function(String) onChanged,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.textSecondary),
      title: Text(title, style: GoogleFonts.poppins(color: Colors.white, fontSize: 15)),
      trailing: DropdownButton<String>(
        value: value,
        dropdownColor: AppColors.darkElevated,
        style: GoogleFonts.poppins(color: AppColors.primary, fontSize: 14),
        underline: const SizedBox.shrink(),
        items: List.generate(options.length, (i) {
          return DropdownMenuItem(
            value: options[i],
            child: Text(labels[i]),
          );
        }),
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    );
  }

  Widget _buildInfoTile(IconData icon, String title, String value) {
    return ListTile(
      leading: Icon(icon, color: AppColors.textSecondary),
      title: Text(title, style: GoogleFonts.poppins(color: Colors.white, fontSize: 15)),
      trailing: Text(value, style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 13)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    );
  }
}
