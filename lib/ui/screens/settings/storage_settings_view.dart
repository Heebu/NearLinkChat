import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:stacked/stacked.dart';
import '../../../core/constants/app_color.dart';
import 'storage_settings_viewmodel.dart';

class StorageSettingsView extends StatelessWidget {
  const StorageSettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<StorageSettingsViewModel>.reactive(
      viewModelBuilder: () => StorageSettingsViewModel(),
      onViewModelReady: (model) => model.init(),
      builder: (context, model, child) {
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
              'storage_and_data'.tr,
              style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w600),
            ),
          ),
          body: model.isBusy
              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Storage Overview Card
                    _buildStorageOverviewCard(context, model, surface, textColor, subColor),
                    const SizedBox(height: 20),

                    // Storage Breakdown Section
                    _buildSectionHeader('storage_breakdown'.tr, textColor),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          _buildStorageItem(
                            icon: Icons.image_rounded,
                            iconColor: Colors.blueAccent,
                            title: 'photos'.tr,
                            subtitle: '${model.photoCount} files',
                            sizeMb: model.photoSizeMb,
                            textColor: textColor,
                            subColor: subColor,
                          ),
                          Divider(color: isDark ? Colors.white10 : Colors.grey.shade200, height: 1, indent: 56),
                          _buildStorageItem(
                            icon: Icons.mic_rounded,
                            iconColor: Colors.orangeAccent,
                            title: 'audio'.tr,
                            subtitle: '${model.audioCount} recordings',
                            sizeMb: model.audioSizeMb,
                            textColor: textColor,
                            subColor: subColor,
                          ),
                          Divider(color: isDark ? Colors.white10 : Colors.grey.shade200, height: 1, indent: 56),
                          _buildStorageItem(
                            icon: Icons.insert_drive_file_rounded,
                            iconColor: Colors.greenAccent,
                            title: 'documents'.tr,
                            subtitle: '${model.docCount} files',
                            sizeMb: model.docSizeMb,
                            textColor: textColor,
                            subColor: subColor,
                          ),
                          Divider(color: isDark ? Colors.white10 : Colors.grey.shade200, height: 1, indent: 56),
                          _buildStorageItem(
                            icon: Icons.cached_rounded,
                            iconColor: Colors.purpleAccent,
                            title: 'Cache',
                            subtitle: 'Temporary files',
                            sizeMb: model.cacheSizeMb,
                            textColor: textColor,
                            subColor: subColor,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Clear Cache Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.cleaning_services_rounded, color: Colors.white, size: 20),
                        label: Text(
                          'clear_cache'.tr,
                          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent.shade700,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: model.clearCache,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Media Auto-Download Section
                    _buildSectionHeader('media_auto_download'.tr, textColor),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          SwitchListTile(
                            secondary: const Icon(Icons.photo, color: AppColors.primary),
                            title: Text('photos'.tr, style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w500)),
                            subtitle: Text('Download photos automatically over local Wi-Fi', style: TextStyle(color: subColor, fontSize: 12)),
                            value: model.autoDownloadPhotos,
                            activeThumbColor: AppColors.primary,
                            onChanged: (v) => model.toggleAutoDownload('auto_download_photos', v),
                          ),
                          Divider(color: isDark ? Colors.white10 : Colors.grey.shade200, height: 1, indent: 56),
                          SwitchListTile(
                            secondary: const Icon(Icons.audiotrack, color: AppColors.primary),
                            title: Text('audio'.tr, style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w500)),
                            subtitle: Text('Download voice notes automatically', style: TextStyle(color: subColor, fontSize: 12)),
                            value: model.autoDownloadAudio,
                            activeThumbColor: AppColors.primary,
                            onChanged: (v) => model.toggleAutoDownload('auto_download_audio', v),
                          ),
                          Divider(color: isDark ? Colors.white10 : Colors.grey.shade200, height: 1, indent: 56),
                          SwitchListTile(
                            secondary: const Icon(Icons.attach_file, color: AppColors.primary),
                            title: Text('documents'.tr, style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w500)),
                            subtitle: Text('Download PDFs and documents automatically', style: TextStyle(color: subColor, fontSize: 12)),
                            value: model.autoDownloadDocs,
                            activeThumbColor: AppColors.primary,
                            onChanged: (v) => model.toggleAutoDownload('auto_download_docs', v),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Network Stats
                    _buildSectionHeader('network_stats'.tr, textColor),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          _buildNetworkRow('Local Mesh IP', model.localIp, textColor, subColor),
                          const SizedBox(height: 12),
                          _buildNetworkRow('Connected Peers', '${model.connectedPeersCount} active', textColor, subColor),
                          const SizedBox(height: 12),
                          _buildNetworkRow('Socket Port', '8888 (P2P)', textColor, subColor),
                          const SizedBox(height: 12),
                          _buildNetworkRow('File Server Port', '8889 (HTTP Stream)', textColor, subColor),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildStorageOverviewCard(BuildContext context, StorageSettingsViewModel model, Color surface, Color textColor, Color subColor) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total App Storage',
                style: GoogleFonts.poppins(color: subColor, fontSize: 13, fontWeight: FontWeight.w500),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${model.totalSizeMb.toStringAsFixed(2)} MB',
                  style: GoogleFonts.poppins(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Visual Multi-Color Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 12,
              child: Row(
                children: [
                  if (model.totalSizeMb > 0) ...[
                    Expanded(
                      flex: (model.photoSizeMb * 100).toInt().clamp(1, 100),
                      child: Container(color: Colors.blueAccent),
                    ),
                    Expanded(
                      flex: (model.audioSizeMb * 100).toInt().clamp(1, 100),
                      child: Container(color: Colors.orangeAccent),
                    ),
                    Expanded(
                      flex: (model.docSizeMb * 100).toInt().clamp(1, 100),
                      child: Container(color: Colors.greenAccent),
                    ),
                    Expanded(
                      flex: (model.cacheSizeMb * 100).toInt().clamp(1, 100),
                      child: Container(color: Colors.purpleAccent),
                    ),
                  ] else
                    Expanded(child: Container(color: Colors.grey.withValues(alpha: 0.2))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildLegend('Photos', Colors.blueAccent, subColor),
              _buildLegend('Audio', Colors.orangeAccent, subColor),
              _buildLegend('Docs', Colors.greenAccent, subColor),
              _buildLegend('Cache', Colors.purpleAccent, subColor),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegend(String label, Color color, Color subColor) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: GoogleFonts.poppins(color: subColor, fontSize: 11)),
      ],
    );
  }

  Widget _buildStorageItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required double sizeMb,
    required Color textColor,
    required Color subColor,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(title, style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w600, fontSize: 14)),
      subtitle: Text(subtitle, style: GoogleFonts.poppins(color: subColor, fontSize: 12)),
      trailing: Text(
        '${sizeMb.toStringAsFixed(2)} MB',
        style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w600, fontSize: 13),
      ),
    );
  }

  Widget _buildNetworkRow(String label, String value, Color textColor, Color subColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: GoogleFonts.poppins(color: subColor, fontSize: 13)),
        Text(value, style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w600, fontSize: 13)),
      ],
    );
  }

  Widget _buildSectionHeader(String title, Color textColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        title,
        style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.w600, fontSize: 14),
      ),
    );
  }
}
