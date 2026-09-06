import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_color.dart';
import '../../../data/sources/local_data_source.dart';

class NotificationSettingsView extends StatefulWidget {
  const NotificationSettingsView({super.key});

  @override
  State<NotificationSettingsView> createState() => _NotificationSettingsViewState();
}

class _NotificationSettingsViewState extends State<NotificationSettingsView> {
  final LocalDataSource _dataSource = LocalDataSource();
  bool _enabled = true;
  bool _sound = true;
  bool _vibration = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final e = await _dataSource.getNotificationsEnabled();
    final s = await _dataSource.getNotificationSound();
    final v = await _dataSource.getNotificationVibration();
    if (mounted) {
      setState(() {
        _enabled = e;
        _sound = s;
        _vibration = v;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
          'notifications'.tr,
          style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w600),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'notifications_sub'.tr,
                  style: GoogleFonts.poppins(color: subColor, fontSize: 13),
                ),
                const SizedBox(height: 20),
                Container(
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        secondary: const Icon(Icons.notifications_active_outlined, color: AppColors.primary),
                        title: Text('Message Notifications', style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w500)),
                        subtitle: Text('Show pop-up banner when new messages arrive', style: TextStyle(color: subColor, fontSize: 12)),
                        value: _enabled,
                        activeThumbColor: AppColors.primary,
                        onChanged: (val) {
                          setState(() => _enabled = val);
                          _dataSource.saveNotificationsEnabled(val);
                        },
                      ),
                      Divider(color: isDark ? Colors.white10 : Colors.grey.shade200, height: 1, indent: 56),
                      SwitchListTile(
                        secondary: const Icon(Icons.volume_up_outlined, color: AppColors.primary),
                        title: Text('Notification Tone', style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w500)),
                        subtitle: Text('Play sound for incoming messages and calls', style: TextStyle(color: subColor, fontSize: 12)),
                        value: _sound,
                        activeThumbColor: AppColors.primary,
                        onChanged: (val) {
                          setState(() => _sound = val);
                          _dataSource.saveNotificationSound(val);
                        },
                      ),
                      Divider(color: isDark ? Colors.white10 : Colors.grey.shade200, height: 1, indent: 56),
                      SwitchListTile(
                        secondary: const Icon(Icons.vibration_outlined, color: AppColors.primary),
                        title: Text('Vibrate', style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w500)),
                        subtitle: Text('Vibrate on incoming messages', style: TextStyle(color: subColor, fontSize: 12)),
                        value: _vibration,
                        activeThumbColor: AppColors.primary,
                        onChanged: (val) {
                          setState(() => _vibration = val);
                          _dataSource.saveNotificationVibration(val);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
