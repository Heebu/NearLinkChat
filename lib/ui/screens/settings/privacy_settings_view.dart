import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_color.dart';
import '../../../data/sources/local_data_source.dart';

class PrivacySettingsView extends StatefulWidget {
  const PrivacySettingsView({super.key});

  @override
  State<PrivacySettingsView> createState() => _PrivacySettingsViewState();
}

class _PrivacySettingsViewState extends State<PrivacySettingsView> {
  final LocalDataSource _dataSource = LocalDataSource();
  bool _lastSeen = true;
  bool _readReceipts = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ls = await _dataSource.getLastSeenVisible();
    final rr = await _dataSource.getReadReceipts();
    if (mounted) {
      setState(() {
        _lastSeen = ls;
        _readReceipts = rr;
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
          'privacy'.tr,
          style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w600),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Manage your visibility and privacy settings across the local network.',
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
                        secondary: const Icon(Icons.visibility_outlined, color: AppColors.primary),
                        title: Text('Last Seen', style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w500)),
                        subtitle: Text('Broadcast your last active status to peers', style: TextStyle(color: subColor, fontSize: 12)),
                        value: _lastSeen,
                        activeThumbColor: AppColors.primary,
                        onChanged: (val) {
                          setState(() => _lastSeen = val);
                          _dataSource.saveLastSeenVisible(val);
                        },
                      ),
                      Divider(color: isDark ? Colors.white10 : Colors.grey.shade200, height: 1, indent: 56),
                      SwitchListTile(
                        secondary: const Icon(Icons.done_all, color: AppColors.primary),
                        title: Text('Read Receipts', style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w500)),
                        subtitle: Text('If turned off, you won\'t send or see read receipts', style: TextStyle(color: subColor, fontSize: 12)),
                        value: _readReceipts,
                        activeThumbColor: AppColors.primary,
                        onChanged: (val) {
                          setState(() => _readReceipts = val);
                          _dataSource.saveReadReceipts(val);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.security, color: AppColors.primary, size: 24),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Local Mesh Encryption',
                              style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w600, fontSize: 14),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'NearLink connects directly peer-to-peer over your local Wi-Fi or hotspot. No traffic ever leaves your local network.',
                              style: GoogleFonts.poppins(color: subColor, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
