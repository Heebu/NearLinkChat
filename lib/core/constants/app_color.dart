import 'package:flutter/material.dart';

class AppColors {
  // Primary Palette (WhatsApp-inspired Teal/Emerald)
  static const Color primary = Color(0xFF00D2A0); // Vibrant Mint/Teal
  static const Color primaryDark = Color(0xFF00A884);
  static const Color secondary = Color(0xFF005F56);
  static const Color accent = Color(0xFF66FFC7); // Bright highlight

  // Backgrounds
  static const Color darkBackground = Color(0xFF0B141A); // WhatsApp dark bg
  static const Color darkSurface = Color(0xFF1F2C34); // WhatsApp dark surface
  static const Color darkElevated = Color(0xFF233138); // Slightly elevated
  static const Color lightBackground = Color(0xFFF0F2F5);
  static const Color lightSurface = Colors.white;

  // Chat Bubbles
  static const Color bubbleSent = Color(0xFF005C4B); // WhatsApp sent bubble (dark)
  static const Color bubbleSentLight = Color(0xFFD9FDD3); // WhatsApp sent bubble (light)
  static const Color bubbleReceived = Color(0xFF1F2C34); // WhatsApp received bubble (dark)
  static const Color bubbleReceivedLight = Colors.white;

  // Text
  static const Color textDark = Color(0xFFECEDEE);
  static const Color textLight = Color(0xFF1A1A1A);
  static const Color lightTextPrimary = Color(0xFF111B21);
  static const Color lightTextSecondary = Color(0xFF667781);
  static const Color textSecondary = Color(0xFF8696A0);

  // Status
  static const Color success = Color(0xFF00C853);
  static const Color error = Color(0xFFFF5252);
  static const Color warning = Color(0xFFFFAB40);
  static const Color online = Color(0xFF25D366); // WhatsApp green

  // Message Status
  static const Color tickSent = Color(0xFF8696A0);
  static const Color tickDelivered = Color(0xFF8696A0);
  static const Color tickRead = Color(0xFF53BDEB); // WhatsApp blue tick

  // Misc
  static const Color divider = Color(0xFF233138);
  static const Color unreadBadge = Color(0xFF25D366);
  static const Color starColor = Color(0xFFFFD700);

  // Theme-aware Context Helpers
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color background(BuildContext context) =>
      isDark(context) ? darkBackground : lightBackground;

  static Color surface(BuildContext context) =>
      isDark(context) ? darkSurface : lightSurface;

  static Color elevated(BuildContext context) =>
      isDark(context) ? darkElevated : Colors.white;

  static Color text(BuildContext context) =>
      isDark(context) ? textDark : lightTextPrimary;

  static Color textSub(BuildContext context) =>
      isDark(context) ? textSecondary : lightTextSecondary;

  static Color border(BuildContext context) =>
      isDark(context) ? Colors.white12 : Colors.grey.shade300;

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF00D2A0), Color(0xFF00A896)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient headerGradient = LinearGradient(
    colors: [Color(0xFF1F2C34), Color(0xFF0B141A)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient glassGradient = LinearGradient(
    colors: [Colors.white24, Colors.white10],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
