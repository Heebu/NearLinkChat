import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:stacked/stacked.dart';
import '../../../core/services/socket_service.dart';
import '../../../data/sources/local_data_source.dart';

class StorageSettingsViewModel extends BaseViewModel {
  final LocalDataSource _dataSource = LocalDataSource();

  double _attachmentsSizeMb = 0.0;
  double get attachmentsSizeMb => _attachmentsSizeMb;

  double _cacheSizeMb = 0.0;
  double get cacheSizeMb => _cacheSizeMb;

  double _totalSizeMb = 0.0;
  double get totalSizeMb => _totalSizeMb;

  int _photoCount = 0;
  int get photoCount => _photoCount;
  double _photoSizeMb = 0.0;
  double get photoSizeMb => _photoSizeMb;

  int _audioCount = 0;
  int get audioCount => _audioCount;
  double _audioSizeMb = 0.0;
  double get audioSizeMb => _audioSizeMb;

  int _docCount = 0;
  int get docCount => _docCount;
  double _docSizeMb = 0.0;
  double get docSizeMb => _docSizeMb;

  bool _autoDownloadPhotos = true;
  bool get autoDownloadPhotos => _autoDownloadPhotos;

  bool _autoDownloadAudio = true;
  bool get autoDownloadAudio => _autoDownloadAudio;

  bool _autoDownloadDocs = true;
  bool get autoDownloadDocs => _autoDownloadDocs;

  String _localIp = 'Unknown';
  String get localIp => _localIp;

  int get connectedPeersCount => SocketService.connectedPeers.length;

  Future<void> init() async {
    setBusy(true);
    _localIp = await SocketService().getLocalIp() ?? 'Unknown';

    _autoDownloadPhotos = await _dataSource.getAutoDownload(LocalDataSource.keyAutoDownloadPhotos);
    _autoDownloadAudio = await _dataSource.getAutoDownload(LocalDataSource.keyAutoDownloadAudio);
    _autoDownloadDocs = await _dataSource.getAutoDownload(LocalDataSource.keyAutoDownloadDocs);

    await _calculateStorage();
    setBusy(false);
  }

  Future<void> _calculateStorage() async {
    double attachSize = 0.0;
    double cacheSize = 0.0;
    int photos = 0;
    double photosMb = 0.0;
    int audios = 0;
    double audiosMb = 0.0;
    int docs = 0;
    double docsMb = 0.0;

    try {
      final docDir = await getApplicationDocumentsDirectory();
      final attachDir = Directory('${docDir.path}/attachments');
      if (attachDir.existsSync()) {
        final files = attachDir.listSync(recursive: true);
        for (final entity in files) {
          if (entity is File) {
            final len = entity.lengthSync();
            final mb = len / (1024 * 1024);
            attachSize += mb;

            final ext = entity.path.split('.').last.toLowerCase();
            if (['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext)) {
              photos++;
              photosMb += mb;
            } else if (['m4a', 'aac', 'mp3', 'wav', 'ogg'].contains(ext)) {
              audios++;
              audiosMb += mb;
            } else {
              docs++;
              docsMb += mb;
            }
          }
        }
      }
    } catch (_) {}

    try {
      final tempDir = await getTemporaryDirectory();
      if (tempDir.existsSync()) {
        final files = tempDir.listSync(recursive: true);
        for (final entity in files) {
          if (entity is File) {
            cacheSize += entity.lengthSync() / (1024 * 1024);
          }
        }
      }
    } catch (_) {}

    _attachmentsSizeMb = attachSize;
    _cacheSizeMb = cacheSize;
    _totalSizeMb = attachSize + cacheSize;
    _photoCount = photos;
    _photoSizeMb = photosMb;
    _audioCount = audios;
    _audioSizeMb = audiosMb;
    _docCount = docs;
    _docSizeMb = docsMb;

    notifyListeners();
  }

  Future<void> clearCache() async {
    try {
      final tempDir = await getTemporaryDirectory();
      if (tempDir.existsSync()) {
        final entities = tempDir.listSync();
        for (final entity in entities) {
          try {
            entity.deleteSync(recursive: true);
          } catch (_) {}
        }
      }
      await _calculateStorage();
      Get.snackbar(
        'cache_cleared'.tr,
        'Temporary cache files have been safely removed.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.black87,
        colorText: Colors.white,
        margin: const EdgeInsets.all(12),
        borderRadius: 12,
        icon: const Icon(Icons.check_circle, color: Colors.greenAccent),
      );
    } catch (e) {
      Get.snackbar('Error', 'Could not clear cache: $e');
    }
  }

  void toggleAutoDownload(String type, bool value) {
    if (type == LocalDataSource.keyAutoDownloadPhotos) _autoDownloadPhotos = value;
    if (type == LocalDataSource.keyAutoDownloadAudio) _autoDownloadAudio = value;
    if (type == LocalDataSource.keyAutoDownloadDocs) _autoDownloadDocs = value;

    _dataSource.saveAutoDownload(type, value);
    notifyListeners();
  }
}
