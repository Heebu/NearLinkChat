import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_color.dart';
import '../../../core/localization/app_translations.dart';
import '../../../data/sources/local_data_source.dart';

class LanguageSettingsView extends StatefulWidget {
  const LanguageSettingsView({super.key});

  @override
  State<LanguageSettingsView> createState() => _LanguageSettingsViewState();
}

class _LanguageSettingsViewState extends State<LanguageSettingsView> {
  final LocalDataSource _dataSource = LocalDataSource();
  String _selectedLangCode = 'en';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    final lang = await _dataSource.getLanguage();
    if (mounted) {
      setState(() {
        _selectedLangCode = lang;
        _isLoading = false;
      });
    }
  }

  Future<void> _selectLanguage(String code, Locale locale) async {
    setState(() => _selectedLangCode = code);
    await _dataSource.saveLanguage(code);

    // Apply real-time language update app-wide
    Get.updateLocale(locale);

    Get.snackbar(
      'app_language'.tr,
      'Language updated successfully',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.black87,
      colorText: Colors.white,
      margin: const EdgeInsets.all(12),
      borderRadius: 12,
      duration: const Duration(seconds: 2),
      icon: const Icon(Icons.check_circle, color: AppColors.primary),
    );
  }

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
          'app_language'.tr,
          style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w600),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Choose your preferred language for the NearLink interface. Changes take effect immediately across all chats and menus.',
                  style: GoogleFonts.poppins(color: subColor, fontSize: 13),
                ),
                const SizedBox(height: 20),
                Container(
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: AppTranslations.supportedLanguages.asMap().entries.map((entry) {
                      final index = entry.key;
                      final lang = entry.value;
                      final isSelected = _selectedLangCode == lang['code'];
                      final isLast = index == AppTranslations.supportedLanguages.length - 1;

                      return Column(
                        children: [
                          ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            leading: Container(
                              width: 44,
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primary.withValues(alpha: 0.15)
                                    : (Theme.of(context).brightness == Brightness.dark ? Colors.white10 : Colors.grey.shade100),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                lang['flag'] as String,
                                style: const TextStyle(fontSize: 22),
                              ),
                            ),
                            title: Text(
                              lang['name'] as String,
                              style: GoogleFonts.poppins(
                                color: textColor,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                            subtitle: Text(
                              lang['nativeName'] as String,
                              style: GoogleFonts.poppins(
                                color: subColor,
                                fontSize: 13,
                              ),
                            ),
                            trailing: isSelected
                                ? const Icon(Icons.check_circle, color: AppColors.primary, size: 24)
                                : Icon(Icons.circle_outlined, color: subColor, size: 24),
                            onTap: () => _selectLanguage(lang['code'] as String, lang['locale'] as Locale),
                          ),
                          if (!isLast)
                            Divider(
                              color: Theme.of(context).brightness == Brightness.dark ? Colors.white10 : Colors.grey.shade200,
                              height: 1,
                              indent: 72,
                            ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
    );
  }
}
