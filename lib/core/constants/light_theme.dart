import 'package:flutter/material.dart';

import 'app_color.dart';

final ThemeData lightTheme = ThemeData(
  brightness: Brightness.light,
  colorScheme: ColorScheme.light(
    primary: AppColors.primary,
    secondary: AppColors.accent,
  ),
  scaffoldBackgroundColor: AppColors.lightBackground,
  useMaterial3: true,
);


final ThemeData darkTheme = ThemeData(
  brightness: Brightness.dark,
  colorScheme: ColorScheme.dark(
    primary: AppColors.primary,
    secondary: AppColors.accent,
  ),
  scaffoldBackgroundColor: AppColors.darkBackground,
  useMaterial3: true,
);