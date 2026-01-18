import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_color.dart';

final ThemeData lightTheme = ThemeData(
  brightness: Brightness.light,
  colorScheme: ColorScheme.light(
    primary: AppColors.primary,
    secondary: AppColors.secondary,
    surface: AppColors.lightSurface,
  ),
  scaffoldBackgroundColor: AppColors.lightBackground,
  textTheme: GoogleFonts.poppinsTextTheme(ThemeData.light().textTheme),
  useMaterial3: true,
  appBarTheme: AppBarTheme(
    backgroundColor: AppColors.lightBackground,
    elevation: 0,
    titleTextStyle: GoogleFonts.poppins(
      color: AppColors.textLight,
      fontSize: 20,
      fontWeight: FontWeight.bold,
    ),
    iconTheme: const IconThemeData(color: AppColors.textLight),
  ),
);

final ThemeData darkTheme = ThemeData(
  brightness: Brightness.dark,
  colorScheme: ColorScheme.dark(
    primary: AppColors.primary,
    secondary: AppColors.secondary,
    surface: AppColors.darkSurface,
  ),
  scaffoldBackgroundColor: AppColors.darkBackground,
  textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme),
  useMaterial3: true,
  appBarTheme: AppBarTheme(
    backgroundColor: AppColors.darkBackground,
    elevation: 0,
    titleTextStyle: GoogleFonts.poppins(
      color: AppColors.textDark,
      fontSize: 20,
      fontWeight: FontWeight.bold,
    ),
    iconTheme: const IconThemeData(color: AppColors.textDark),
  ),
);
