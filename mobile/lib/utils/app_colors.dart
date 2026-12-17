import 'package:flutter/material.dart';

/// Centralized color palette for FitVision.
/// Adjust these constants to update Light and Dark mode colors app-wide.
class AppColors {
  // Brand & Accent Colors
  static const Color limeAccent = Color(0xFFB4F000);
  static const Color limeAccentDark = Color(0xFF8CC400);
  static const Color charcoalInk = Color(0xFF121417);
  static const Color white = Color(0xFFFFFFFF);
  static const Color errorRed = Color(0xFFD9383A);
  static const Color errorRedDark = Color(0xFFFF6B6B);

  // Legacy aliases kept so other screens continue to compile without changes.
  static const Color deepNavy = charcoalInk;
  static const Color brandBlue = limeAccentDark;
  static const Color accentGreen = limeAccent;

  // Light Mode Palette (warm off-white & crisp surfaces)
  static const Color lightBackground = Color(0xFFF7F6F2);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightInputFill = Color(0xFFFDFCF9);
  static const Color lightBorder = Color(0xFFE2E0D8);
  static const Color lightText = Color(0xFF16181A);
  static const Color lightMutedText = Color(0xFF5E646C);

  // Dark Mode Palette (deep charcoal & elevated surfaces)
  static const Color darkBackground = Color(0xFF101214);
  static const Color darkSurface = Color(0xFF181B1F);
  static const Color darkInputFill = Color(0xFF1E2228);
  static const Color darkBorder = Color(0xFF2B3038);
  static const Color darkText = Color(0xFFF5F7F5);
  static const Color darkMutedText = Color(0xFF9AA1A9);
}
