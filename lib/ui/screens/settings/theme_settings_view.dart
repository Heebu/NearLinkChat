import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:stacked/stacked.dart';
import '../../../core/constants/app_color.dart';
import 'theme_settings_viewmodel.dart';

class ThemeSettingsView extends StatelessWidget {
  const ThemeSettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<ThemeSettingsViewModel>.reactive(
      viewModelBuilder: () => ThemeSettingsViewModel(),
      onViewModelReady: (model) => model.init(),
      builder: (context, model, child) {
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
              'theme'.tr,
              style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w600),
            ),
          ),
          body: model.isBusy
              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(
                      'Choose how NearLink looks to you. Select a theme below to apply immediately in real time.',
                      style: GoogleFonts.poppins(color: subColor, fontSize: 13),
                    ),
                    const SizedBox(height: 24),
                    _buildThemeCard(
                      context: context,
                      title: 'dark_theme'.tr,
                      subtitle: 'Low light, high contrast, saves battery',
                      icon: Icons.dark_mode_rounded,
                      iconColor: Colors.deepPurpleAccent,
                      modeKey: 'dark',
                      isSelected: model.currentTheme == 'dark',
                      onTap: () => model.setTheme('dark'),
                      textColor: textColor,
                      subColor: subColor,
                      surface: surface,
                    ),
                    const SizedBox(height: 16),
                    _buildThemeCard(
                      context: context,
                      title: 'light_theme'.tr,
                      subtitle: 'Bright, clean, and vibrant daytime appearance',
                      icon: Icons.light_mode_rounded,
                      iconColor: Colors.amber,
                      modeKey: 'light',
                      isSelected: model.currentTheme == 'light',
                      onTap: () => model.setTheme('light'),
                      textColor: textColor,
                      subColor: subColor,
                      surface: surface,
                    ),
                    const SizedBox(height: 16),
                    _buildThemeCard(
                      context: context,
                      title: 'system_default'.tr,
                      subtitle: 'Automatically matches your system display settings',
                      icon: Icons.brightness_auto_rounded,
                      iconColor: AppColors.primary,
                      modeKey: 'system',
                      isSelected: model.currentTheme == 'system',
                      onTap: () => model.setTheme('system'),
                      textColor: textColor,
                      subColor: subColor,
                      surface: surface,
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildThemeCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required String modeKey,
    required bool isSelected,
    required VoidCallback onTap,
    required Color textColor,
    required Color subColor,
    required Color surface,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.transparent,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      color: textColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      color: subColor,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? AppColors.primary : subColor,
                  width: 2,
                ),
                color: isSelected ? AppColors.primary : Colors.transparent,
              ),
              child: isSelected
                  ? const Icon(Icons.check, size: 14, color: Colors.white)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
