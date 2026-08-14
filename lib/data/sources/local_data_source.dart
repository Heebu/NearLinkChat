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
}
