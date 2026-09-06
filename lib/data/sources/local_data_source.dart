import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';

class LocalDataSource {
  static const String keyUserName = 'user_name';
  static const String keyProfileImage = 'profile_image_path';
  static const String keyAbout = 'user_about';
  static const String keyThemeMode = 'theme_mode'; // 'light', 'dark', 'system'
  static const String keyFontSize = 'font_size'; // 'small', 'medium', 'large'
  static const String keyNotificationsEnabled = 'notifications_enabled';
  static const String keyLastSeenVisible = 'last_seen_visible';
  static const String keyReadReceipts = 'read_receipts';

  // --- User Profile ---

  Future<void> saveUserName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyUserName, name);
  }

  Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyUserName);
  }

  Future<void> saveProfileImage(String path) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyProfileImage, path);
  }

  Future<String?> getProfileImage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyProfileImage);
  }

  Future<void> saveAbout(String about) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyAbout, about);
  }

  Future<String> getAbout() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyAbout) ?? 'Hey there! I am using NearLink';
  }

  // --- Peer Profiles ---

  Future<void> savePeerProfile(String peerIp, {String? name, String? avatarPath}) async {
    final prefs = await SharedPreferences.getInstance();
    if (name != null && name.isNotEmpty) {
      await prefs.setString('peer_name_$peerIp', name);
    }
    if (avatarPath != null) {
      await prefs.setString('peer_avatar_$peerIp', avatarPath);
    }
  }

  Future<String?> getPeerName(String peerIp) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('peer_name_$peerIp');
  }

  Future<String?> getPeerAvatar(String peerIp) async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString('peer_avatar_$peerIp');
    if (path != null && path.isNotEmpty && File(path).existsSync()) {
      return path;
    }
    return null;
  }

  // --- App Settings ---

  Future<void> saveThemeMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyThemeMode, mode);
  }

  Future<String> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyThemeMode) ?? 'system';
  }

  Future<void> saveFontSize(String size) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyFontSize, size);
  }

  Future<String> getFontSize() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyFontSize) ?? 'medium';
  }

  Future<void> saveNotificationsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyNotificationsEnabled, enabled);
  }

  Future<bool> getNotificationsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(keyNotificationsEnabled) ?? true;
  }

  Future<void> saveLastSeenVisible(bool visible) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyLastSeenVisible, visible);
  }

  Future<bool> getLastSeenVisible() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(keyLastSeenVisible) ?? true;
  }

  Future<void> saveReadReceipts(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyReadReceipts, enabled);
  }

  Future<bool> getReadReceipts() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(keyReadReceipts) ?? true;
  }

  // --- Language Settings ---
  static const String keyLanguage = 'app_language'; // 'en', 'fr', 'pcm'

  Future<void> saveLanguage(String langCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyLanguage, langCode);
  }

  Future<String> getLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyLanguage) ?? 'en';
  }

  // --- Storage & Media Auto-Download ---
  static const String keyAutoDownloadPhotos = 'auto_download_photos';
  static const String keyAutoDownloadAudio = 'auto_download_audio';
  static const String keyAutoDownloadDocs = 'auto_download_docs';

  Future<void> saveAutoDownload(String type, bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auto_download_$type', enabled);
  }

  Future<bool> getAutoDownload(String type) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('auto_download_$type') ?? true;
  }

  // --- Chat Preferences ---
  static const String keyEnterIsSend = 'enter_is_send';
  static const String keyMediaVisibility = 'media_visibility';

  Future<void> saveEnterIsSend(bool val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyEnterIsSend, val);
  }

  Future<bool> getEnterIsSend() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(keyEnterIsSend) ?? false;
  }

  Future<void> saveMediaVisibility(bool val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyMediaVisibility, val);
  }

  Future<bool> getMediaVisibility() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(keyMediaVisibility) ?? true;
  }

  // --- Notification Preferences ---
  static const String keySoundEnabled = 'notif_sound';
  static const String keyVibrationEnabled = 'notif_vibration';

  Future<void> saveNotificationSound(bool val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keySoundEnabled, val);
  }

  Future<bool> getNotificationSound() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(keySoundEnabled) ?? true;
  }

  Future<void> saveNotificationVibration(bool val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyVibrationEnabled, val);
  }

  Future<bool> getNotificationVibration() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(keyVibrationEnabled) ?? true;
  }
}
