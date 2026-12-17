import 'package:flutter/material.dart';

import 'auth_widgets.dart';
import 'registration_screen.dart';
import '../home/home_screen.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';

class LoginScreen extends StatefulWidget {
  LoginScreen({super.key, ApiService? api}) : api = api ?? ApiService();

  final ApiService api;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Spacing & card constants (easy to adjust during demo)
  static const double _afterHeaderGap = 28;
  static const double _cardPadding = 22;
  static const double _cardRadius = 24;
  static const double _fieldGap = 16;
  static const double _beforeButtonGap = 24;
  static const double _afterCardGap = 22;
  static const double _spinnerSize = 20;

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate() || _isSubmitting) {
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final session = await widget.api.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (context) => HomeScreen(
            api: widget.api,
            token: session.token,
            username: session.username,
          ),
        ),
      );
    } on ApiException catch (error) {
      _showError(error.message);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _openRegistration() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => RegistrationScreen(api: widget.api),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isLight = theme.brightness == Brightness.light;

    return AuthPageLayout(
      children: [
        const AuthBrandHeader(
          title: 'Welcome back',
          message: 'Sign in to continue building a stronger you.',
        ),
        const SizedBox(height: _afterHeaderGap),
        // Elevated form card for clean visual separation in both Light and Dark modes
        Container(
          padding: const EdgeInsets.all(_cardPadding),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(_cardRadius),
            border: Border.all(
              color: isLight ? AppColors.lightBorder : AppColors.darkBorder,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isLight ? 0.05 : 0.25),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AuthTextField(
                  controller: _emailController,
                  label: 'Email',
                  hint: 'you@example.com',
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: validateEmail,
                ),
                const SizedBox(height: _fieldGap),
                AuthTextField(
                  controller: _passwordController,
                  label: 'Password',
                  hint: 'At least 8 characters',
                  prefixIcon: Icons.lock_outline_rounded,
                  textInputAction: TextInputAction.done,
                  obscureText: !_isPasswordVisible,
                  onToggleVisibility: () {
                    setState(() {
                      _isPasswordVisible = !_isPasswordVisible;
                    });
                  },
                  validator: validatePassword,
                ),
                const SizedBox(height: _beforeButtonGap),
                FilledButton(
                  onPressed: _isSubmitting ? null : _signIn,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: _spinnerSize,
                          height: _spinnerSize,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppColors.charcoalInk,
                          ),
                        )
                      : const Text('Sign in'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: _afterCardGap),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text("Don't have an account? ", style: theme.textTheme.bodyMedium),
            TextButton(
              onPressed: _openRegistration,
              child: const Text('Create account'),
            ),
          ],
        ),
      ],
    );
  }
}
