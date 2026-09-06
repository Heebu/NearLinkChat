import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:stacked/stacked.dart';
import '../../../data/sources/local_data_source.dart';

class ThemeSettingsViewModel extends BaseViewModel {
  final LocalDataSource _dataSource = LocalDataSource();

  String _currentTheme = 'system';
  String get currentTheme => _currentTheme;

  Future<void> init() async {
    setBusy(true);
    _currentTheme = await _dataSource.getThemeMode();
    setBusy(false);
  }

  void setTheme(String mode) {
    _currentTheme = mode;
    _dataSource.saveThemeMode(mode);

    // Apply real-time app-wide theme change immediately
    ThemeMode themeMode = ThemeMode.system;
    if (mode == 'dark') themeMode = ThemeMode.dark;
    if (mode == 'light') themeMode = ThemeMode.light;
    Get.changeThemeMode(themeMode);

    notifyListeners();
  }
}
