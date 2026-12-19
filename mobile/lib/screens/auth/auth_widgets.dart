import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';

/// Shared responsive layout for authentication screens.
/// Includes subtle fitness-inspired decorative accents in the background.
class AuthPageLayout extends StatelessWidget {
  const AuthPageLayout({super.key, required this.children});

  final List<Widget> children;

  // Layout & spacing constants (safe to adjust)
  static const double _maxContentWidth = 460;
  static const double _horizontalPadding = 24;
  static const double _verticalPadding = 20;

  // Decorative background element constants (safe to adjust)
  static const double _topGlowSize = 260;
  static const double _topGlowOffsetTop = -90;
  static const double _topGlowOffsetRight = -70;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final glowOpacity = isLight ? 0.14 : 0.12;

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

/// Custom FitVision logo featuring a stylized athletic "F" emblem.
class FitVisionLogo extends StatelessWidget {
  const FitVisionLogo({super.key, this.size = _defaultSize});

  final double size;

  static const double _defaultSize = 44;
  static const double _borderRadius = 14;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.limeAccent,
        borderRadius: BorderRadius.circular(_borderRadius),
        boxShadow: [
          BoxShadow(
            color: AppColors.limeAccent.withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: CustomPaint(painter: _FitVisionMarkPainter()),
    );
  }
}

class _FitVisionMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.charcoalInk
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;

    // Stylized forward-leaning athletic "F"
    final path = Path()
      ..moveTo(w * 0.30, h * 0.22)
      ..lineTo(w * 0.74, h * 0.22)
      ..lineTo(w * 0.68, h * 0.36)
      ..lineTo(w * 0.43, h * 0.36)
      ..lineTo(w * 0.40, h * 0.46)
      ..lineTo(w * 0.62, h * 0.46)
      ..lineTo(w * 0.57, h * 0.59)
      ..lineTo(w * 0.37, h * 0.59)
      ..lineTo(w * 0.31, h * 0.78)
      ..lineTo(w * 0.19, h * 0.78)
      ..close();

    canvas.drawPath(path, paint);

    // Dynamic accent dot
    canvas.drawCircle(Offset(w * 0.71, h * 0.69), w * 0.065, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Top brand bar with FitVision logo and readable wordmark.
class FitVisionBrandBar extends StatelessWidget {
  const FitVisionBrandBar({super.key});

  static const double _logoSize = 40;
  static const double _logoWordmarkGap = 12;
  static const double _wordmarkSize = 20;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        const FitVisionLogo(size: _logoSize),
        const SizedBox(width: _logoWordmarkGap),
        Text(
          'FitVision',
          style: theme.textTheme.titleLarge?.copyWith(
            fontSize: _wordmarkSize,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
        ),
      ],
    );
  }
}

/// Prominent fitness illustration hero banner.
/// Adjust [_heroHeight] or [_heroRadius] to resize the illustration container.
class AuthHeroBanner extends StatelessWidget {
  const AuthHeroBanner({super.key});

  static const String _heroAssetPath = 'assets/images/login_hero.jpg';
  static const double _heroHeight = 190;
  static const double _heroRadius = 22;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final borderColor = isLight ? AppColors.lightBorder : AppColors.darkBorder;

    return Container(
      height: _heroHeight,
      decoration: BoxDecoration(
        color: AppColors.darkBackground,
        borderRadius: BorderRadius.circular(_heroRadius),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isLight ? 0.12 : 0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        _heroAssetPath,
        fit: BoxFit.cover,
        width: double.infinity,
        height: _heroHeight,
      ),
    );
  }
}

/// Branded header with bold headline and subtitle.
class AuthBrandHeader extends StatelessWidget {
  const AuthBrandHeader({
    super.key,
    required this.title,
    required this.message,
  });

  final String title;
  final String message;

  // Header typography & spacing constants (safe to adjust)
  static const double _afterTitleGap = 6;
  static const double _titleFontSize = 28;
  static const double _subtitleFontSize = 15;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontSize: _titleFontSize,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.4,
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

/// Shared elevated card container for authentication forms.
class AuthFormCard extends StatelessWidget {
  const AuthFormCard({super.key, required this.child});

  final Widget child;

  static const double _cardPadding = 20;
  static const double _cardRadius = 22;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;

    return Container(
      padding: const EdgeInsets.all(_cardPadding),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(_cardRadius),
        border: Border.all(
          color: isLight ? AppColors.lightBorder : AppColors.darkBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isLight ? 0.05 : 0.25),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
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
