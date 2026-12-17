import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';

/// Shared responsive layout for authentication screens.
/// Includes subtle fitness-inspired decorative accents in the background.
class AuthPageLayout extends StatelessWidget {
  const AuthPageLayout({super.key, required this.children});

  final List<Widget> children;

  // Layout & spacing constants
  static const double _maxContentWidth = 460;
  static const double _horizontalPadding = 24;
  static const double _verticalPadding = 28;

  // Decorative background element constants (safe to adjust)
  static const double _topGlowSize = 260;
  static const double _topGlowOffsetTop = -90;
  static const double _topGlowOffsetRight = -70;
  static const double _bottomRingSize = 180;
  static const double _bottomRingOffsetBottom = -60;
  static const double _bottomRingOffsetLeft = -50;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final glowOpacity = isLight ? 0.16 : 0.12;
    final ringOpacity = isLight ? 0.12 : 0.08;

    return Scaffold(
      body: Stack(
        children: [
          // Top-right soft lime glow
          Positioned(
            top: _topGlowOffsetTop,
            right: _topGlowOffsetRight,
            child: IgnorePointer(
              child: Container(
                width: _topGlowSize,
                height: _topGlowSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.limeAccent.withValues(alpha: glowOpacity),
                      AppColors.limeAccent.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Bottom-left subtle athletic ring
          Positioned(
            bottom: _bottomRingOffsetBottom,
            left: _bottomRingOffsetLeft,
            child: IgnorePointer(
              child: Container(
                width: _bottomRingSize,
                height: _bottomRingSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.limeAccent.withValues(alpha: ringOpacity),
                    width: 24,
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: _horizontalPadding,
                  vertical: _verticalPadding,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxContentWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Branded header with FitVision badge, wordmark, headline, and subtitle.
class AuthBrandHeader extends StatelessWidget {
  const AuthBrandHeader({
    super.key,
    required this.title,
    required this.message,
  });

  final String title;
  final String message;

  // Header sizing & spacing constants
  static const double _badgeSize = 58;
  static const double _badgeRadius = 18;
  static const double _badgeIconSize = 28;
  static const double _afterBadgeGap = 24;
  static const double _afterWordmarkGap = 10;
  static const double _afterTitleGap = 8;
  static const double _titleFontSize = 30;
  static const double _subtitleFontSize = 15.5;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: _badgeSize,
              height: _badgeSize,
              decoration: BoxDecoration(
                color: AppColors.limeAccent,
                borderRadius: BorderRadius.circular(_badgeRadius),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.limeAccent.withValues(alpha: 0.25),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(
                Icons.fitness_center_rounded,
                color: AppColors.charcoalInk,
                size: _badgeIconSize,
              ),
            ),
          ],
        ),
        const SizedBox(height: _afterBadgeGap),
        Text(
          'FITVISION',
          style: theme.textTheme.labelLarge?.copyWith(
            color: colorScheme.secondary,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.4,
          ),
        ),
        const SizedBox(height: _afterWordmarkGap),
        Text(
          title,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontSize: _titleFontSize,
            fontWeight: FontWeight.w800,
            height: 1.15,
          ),
        ),
        const SizedBox(height: _afterTitleGap),
        Text(
          message,
          style: theme.textTheme.bodyLarge?.copyWith(
            fontSize: _subtitleFontSize,
          ),
        ),
      ],
    );
  }
}

/// Reusable rounded text field with icon, validation, and optional password toggle.
class AuthTextField extends StatelessWidget {
  const AuthTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.prefixIcon,
    required this.validator,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.onToggleVisibility,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData prefixIcon;
  final FormFieldValidator<String> validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final VoidCallback? onToggleVisibility;

  static const double _iconSize = 20;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      obscureText: obscureText,
      validator: validator,
      autocorrect: false,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(prefixIcon, size: _iconSize),
        suffixIcon: onToggleVisibility == null
            ? null
            : IconButton(
                onPressed: onToggleVisibility,
                tooltip: obscureText ? 'Show password' : 'Hide password',
                icon: Icon(
                  obscureText
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: _iconSize,
                ),
              ),
      ),
    );
  }
}

String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) {
    return 'Enter your email address.';
  }
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
    return 'Enter a valid email address.';
  }
  return null;
}

String? validatePassword(String? value) {
  if (value == null || value.isEmpty) {
    return 'Enter a password.';
  }
  if (value.length < 8) {
    return 'Use at least 8 characters.';
  }
  return null;
}
