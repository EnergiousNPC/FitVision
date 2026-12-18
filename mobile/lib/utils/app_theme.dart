import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_colors.dart';

/// Persists and notifies listeners of the user's selected [ThemeMode].
class ThemeController extends ValueNotifier<ThemeMode> {
  ThemeController._() : super(ThemeMode.system);

  static final ThemeController instance = ThemeController._();
  static const String _prefKey = 'app_theme_mode';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefKey);
    value = switch (saved) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (value == mode) {
      return;
    }
    value = mode;
    final prefs = await SharedPreferences.getInstance();
    final serialized = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await prefs.setString(_prefKey, serialized);
  }
}

/// Builds Light and Dark ThemeData using the FitVision athletic palette.
class AppTheme {
  static final ThemeData lightTheme = _buildTheme(Brightness.light);
  static final ThemeData darkTheme = _buildTheme(Brightness.dark);

  // Adjustable component dimensions
  static const double _buttonHeight = 54;
  static const double _buttonRadius = 16;
  static const double _inputRadius = 16;
  static const double _focusedBorderWidth = 1.8;

  static ThemeData _buildTheme(Brightness brightness) {
    final isLight = brightness == Brightness.light;

    final backgroundColor = isLight
        ? AppColors.lightBackground
        : AppColors.darkBackground;
    final surfaceColor = isLight
        ? AppColors.lightSurface
        : AppColors.darkSurface;
    final inputFillColor = isLight
        ? AppColors.lightInputFill
        : AppColors.darkInputFill;
    final borderColor = isLight ? AppColors.lightBorder : AppColors.darkBorder;
    final textColor = isLight ? AppColors.lightText : AppColors.darkText;
    final mutedTextColor = isLight
        ? AppColors.lightMutedText
        : AppColors.darkMutedText;
    final errorColor = isLight ? AppColors.errorRed : AppColors.errorRedDark;

    // Light mode uses a slightly deeper lime for legible text/icons on white.
    final accentColor = isLight
        ? AppColors.limeAccentDark
        : AppColors.limeAccent;

    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.limeAccent,
          brightness: brightness,
          surface: surfaceColor,
        ).copyWith(
          primary: AppColors.limeAccent,
          onPrimary: AppColors.charcoalInk,
          secondary: accentColor,
          onSecondary: AppColors.charcoalInk,
          surface: surfaceColor,
          onSurface: textColor,
          outline: borderColor,
          error: errorColor,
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
      cardTheme: CardThemeData(
        color: surfaceColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceColor,
        indicatorColor: AppColors.limeAccent.withValues(
          alpha: isLight ? 0.28 : 0.22,
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: isLight ? AppColors.charcoalInk : AppColors.limeAccent);
          }
          return IconThemeData(color: mutedTextColor);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TextStyle(
              color: textColor,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            );
          }
          return TextStyle(
            color: mutedTextColor,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          );
        }),
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          color: textColor,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
        bodyLarge: TextStyle(color: mutedTextColor, height: 1.5),
        bodyMedium: TextStyle(color: textColor),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFillColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        hintStyle: TextStyle(color: mutedTextColor.withValues(alpha: 0.7)),
        labelStyle: TextStyle(color: mutedTextColor),
        prefixIconColor: mutedTextColor,
        suffixIconColor: mutedTextColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_inputRadius),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_inputRadius),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_inputRadius),
          borderSide: BorderSide(
            color: accentColor,
            width: _focusedBorderWidth,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_inputRadius),
          borderSide: BorderSide(color: errorColor),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_inputRadius),
          borderSide: BorderSide(color: errorColor, width: _focusedBorderWidth),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.limeAccent,
          foregroundColor: AppColors.charcoalInk,
          minimumSize: const Size.fromHeight(_buttonHeight),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_buttonRadius),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.limeAccent,
          foregroundColor: AppColors.charcoalInk,
          minimumSize: const Size.fromHeight(_buttonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_buttonRadius),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accentColor,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
