import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  static final ThemeData lightTheme = _buildTheme(Brightness.light);
  static final ThemeData darkTheme = _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final backgroundColor = isLight
        ? AppColors.lightBackground
        : AppColors.darkBackground;
    final surfaceColor = isLight
        ? AppColors.lightSurface
        : AppColors.darkSurface;
    final textColor = isLight ? AppColors.lightText : AppColors.darkText;

    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.brandBlue,
          brightness: brightness,
          surface: surfaceColor,
        ).copyWith(
          primary: AppColors.deepNavy,
          onPrimary: AppColors.white,
          secondary: AppColors.accentGreen,
          onSecondary: AppColors.deepNavy,
          surface: surfaceColor,
          onSurface: textColor,
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: backgroundColor,
      appBarTheme: AppBarTheme(
        backgroundColor: surfaceColor,
        foregroundColor: textColor,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accentGreen,
          foregroundColor: AppColors.deepNavy,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
