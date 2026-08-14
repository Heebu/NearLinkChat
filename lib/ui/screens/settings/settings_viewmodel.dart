import 'package:stacked/stacked.dart';
import '../../../data/sources/local_data_source.dart';

class SettingsViewModel extends BaseViewModel {
  final LocalDataSource _dataSource = LocalDataSource();

  String _userName = '';
  String get userName => _userName;

  String _about = 'Hey there! I am using NearLink';
  String get about => _about;

  bool _lastSeenVisible = true;
  bool get lastSeenVisible => _lastSeenVisible;

  bool _readReceipts = true;
  bool get readReceipts => _readReceipts;

  bool _notificationsEnabled = true;
  bool get notificationsEnabled => _notificationsEnabled;

  String _themeMode = 'system';
  String get themeMode => _themeMode;

  String _fontSize = 'medium';
  String get fontSize => _fontSize;

  Future<void> init() async {
    setBusy(true);
    _userName = await _dataSource.getUserName() ?? '';
    _about = await _dataSource.getAbout();
    _lastSeenVisible = await _dataSource.getLastSeenVisible();
    _readReceipts = await _dataSource.getReadReceipts();
    _notificationsEnabled = await _dataSource.getNotificationsEnabled();
    _themeMode = await _dataSource.getThemeMode();
    _fontSize = await _dataSource.getFontSize();
    setBusy(false);
  }

  void toggleLastSeen(bool value) {
    _lastSeenVisible = value;
    _dataSource.saveLastSeenVisible(value);
    notifyListeners();
  }

  void toggleReadReceipts(bool value) {
    _readReceipts = value;
    _dataSource.saveReadReceipts(value);
    notifyListeners();
  }

  void toggleNotifications(bool value) {
    _notificationsEnabled = value;
    _dataSource.saveNotificationsEnabled(value);
    notifyListeners();
  }

  void setThemeMode(String mode) {
    _themeMode = mode;
    _dataSource.saveThemeMode(mode);
    notifyListeners();
  }

  void setFontSize(String size) {
    _fontSize = size;
    _dataSource.saveFontSize(size);
    notifyListeners();
  }
}
