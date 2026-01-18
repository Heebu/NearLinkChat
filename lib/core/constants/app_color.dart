import 'package:flutter/material.dart';

class AppColors {
  // Primary Palette (Modern Teal/Emerald)
  static const Color primary = Color(0xFF00D2A0); // Vibrant Mint/Teal
  static const Color secondary = Color(0xFF005F56);
  static const Color accent = Color(0xFF66FFC7); // Bright highlight

  // Backgrounds
  static const Color darkBackground = Color(0xFF0A0E11); // Very Dark Blue/Grey
  static const Color darkSurface = Color(
    0xFF161B22,
  ); // Slightly lighter for cards
  static const Color lightBackground = Color(0xFFF0F2F5);
  static const Color lightSurface = Colors.white;

  // Text
  static const Color textDark = Color(0xFFECEDEE);
  static const Color textLight = Color(0xFF1A1A1A);

  // Status
  static const Color success = Color(0xFF00C853);
  static const Color error = Color(0xFFFF5252);
  static const Color warning = Color(0xFFFFAB40);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF00D2A0), Color(0xFF00A896)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient glassGradient = LinearGradient(
    colors: [Colors.white24, Colors.white10],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
