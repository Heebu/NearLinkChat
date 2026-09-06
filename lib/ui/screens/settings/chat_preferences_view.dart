import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_color.dart';
import '../../../data/sources/local_data_source.dart';
import 'theme_settings_view.dart';

class ChatPreferencesView extends StatefulWidget {
  const ChatPreferencesView({super.key});

  @override
  State<ChatPreferencesView> createState() => _ChatPreferencesViewState();
}

class _ChatPreferencesViewState extends State<ChatPreferencesView> {
  final LocalDataSource _dataSource = LocalDataSource();
  String _fontSize = 'medium';
  bool _enterIsSend = false;
  bool _mediaVisibility = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final fs = await _dataSource.getFontSize();
    final eis = await _dataSource.getEnterIsSend();
    final mv = await _dataSource.getMediaVisibility();
    if (mounted) {
      setState(() {
        _fontSize = fs;
        _enterIsSend = eis;
        _mediaVisibility = mv;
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
          'chat_preferences'.tr,
          style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w600),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'chat_preferences_sub'.tr,
                  style: GoogleFonts.poppins(color: subColor, fontSize: 13),
                ),
                const SizedBox(height: 20),

                // Theme Quick Navigation
                Container(
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ListTile(
                    leading: const Icon(Icons.palette_outlined, color: AppColors.primary),
                    title: Text('theme'.tr, style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w500)),
                    subtitle: Text('theme_sub'.tr, style: TextStyle(color: subColor, fontSize: 12)),
                    trailing: Icon(Icons.chevron_right, color: subColor),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ThemeSettingsView())),
                  ),
                ),
                const SizedBox(height: 16),

                // Chat Settings
                Container(
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.format_size, color: AppColors.primary),
                        title: Text('Font Size', style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w500)),
                        subtitle: Text(_fontSize.capitalizeFirst ?? _fontSize, style: TextStyle(color: subColor, fontSize: 12)),
                        trailing: DropdownButton<String>(
                          value: _fontSize,
                          underline: const SizedBox(),
                          dropdownColor: surface,
                          style: GoogleFonts.poppins(color: textColor, fontSize: 13),
                          items: const [
                            DropdownMenuItem(value: 'small', child: Text('Small')),
                            DropdownMenuItem(value: 'medium', child: Text('Medium')),
                            DropdownMenuItem(value: 'large', child: Text('Large')),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _fontSize = val);
                              _dataSource.saveFontSize(val);
                            }
                          },
                        ),
                      ),
                      Divider(color: isDark ? Colors.white10 : Colors.grey.shade200, height: 1, indent: 56),
                      SwitchListTile(
                        secondary: const Icon(Icons.keyboard_return, color: AppColors.primary),
                        title: Text('Enter is Send', style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w500)),
                        subtitle: Text('Enter key will send your message', style: TextStyle(color: subColor, fontSize: 12)),
                        value: _enterIsSend,
                        activeThumbColor: AppColors.primary,
                        onChanged: (val) {
                          setState(() => _enterIsSend = val);
                          _dataSource.saveEnterIsSend(val);
                        },
                      ),
                      Divider(color: isDark ? Colors.white10 : Colors.grey.shade200, height: 1, indent: 56),
                      SwitchListTile(
                        secondary: const Icon(Icons.photo_library_outlined, color: AppColors.primary),
                        title: Text('Media Visibility', style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w500)),
                        subtitle: Text('Show newly downloaded media in device gallery', style: TextStyle(color: subColor, fontSize: 12)),
                        value: _mediaVisibility,
                        activeThumbColor: AppColors.primary,
                        onChanged: (val) {
                          setState(() => _mediaVisibility = val);
                          _dataSource.saveMediaVisibility(val);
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
