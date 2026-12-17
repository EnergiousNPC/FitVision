import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'auth_widgets.dart';
import 'registration_screen.dart';
import '../home/home_screen.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';

class LoginScreen extends StatefulWidget {
  LoginScreen({
    super.key,
    ApiService? api,
    this.googleIdTokenProvider,
  }) : api = api ?? ApiService();

  final ApiService api;

  /// Optional override used in widget tests to mock native Google Sign-In.
  final Future<String?> Function()? googleIdTokenProvider;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Spacing constants (easy to adjust during demo)
  static const double _afterBrandGap = 18;
  static const double _afterHeroGap = 20;
  static const double _afterHeaderGap = 20;
  static const double _fieldGap = 14;
  static const double _beforeButtonGap = 22;
  static const double _afterCardGap = 18;
  static const double _spinnerSize = 20;

  static const String _googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );
  static bool _googleInitialized = false;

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

  Future<String?> _fetchGoogleIdToken() async {
    if (widget.googleIdTokenProvider != null) {
      debugPrint('[GoogleSignIn] Using test googleIdTokenProvider');
      return widget.googleIdTokenProvider!();
    }
    debugPrint(
      '[GoogleSignIn] Starting native flow. serverClientId configured: ${_googleServerClientId.isNotEmpty}',
    );
    if (_googleServerClientId.isEmpty) {
      throw const ApiException('Google Sign-In is not configured.');
    }
    if (!_googleInitialized) {
      debugPrint('[GoogleSignIn] Calling GoogleSignIn.instance.initialize()');
      await GoogleSignIn.instance.initialize(
        serverClientId: _googleServerClientId,
      );
      _googleInitialized = true;
      debugPrint('[GoogleSignIn] initialize() completed');
    }
    debugPrint('[GoogleSignIn] Calling GoogleSignIn.instance.authenticate()');
    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;
    debugPrint(
      '[GoogleSignIn] authenticate() succeeded. idToken present: ${idToken != null && idToken.isNotEmpty}',
    );
    return idToken;
  }

  Future<void> _signInWithGoogle() async {
    if (_isSubmitting) {
      debugPrint('[GoogleSignIn] Ignored tap: submission already in progress');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final idToken = await _fetchGoogleIdToken();
      if (idToken == null || idToken.isEmpty) {
        debugPrint('[GoogleSignIn] Aborting: idToken is null or empty');
        if (mounted) {
          _showError('Google Sign-In did not return an ID token.');
        }
        return;
      }

      debugPrint('[GoogleSignIn] Sending POST /api/auth/google');
      final session = await widget.api.loginWithGoogle(idToken: idToken);
      debugPrint('[GoogleSignIn] Backend auth succeeded, navigating to HomeScreen');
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
    } on GoogleSignInException catch (error, stackTrace) {
      debugPrint(
        '[GoogleSignIn] GoogleSignInException: code=${error.code}, description=${error.description}',
      );
      debugPrint('[GoogleSignIn] StackTrace: $stackTrace');
      if (error.code != GoogleSignInExceptionCode.canceled && mounted) {
        _showError('Google Sign-In failed. Please try again.');
      }
    } on ApiException catch (error, stackTrace) {
      debugPrint('[GoogleSignIn] ApiException: ${error.message}');
      debugPrint('[GoogleSignIn] StackTrace: $stackTrace');
      if (mounted) {
        _showError(error.message);
      }
    } catch (error, stackTrace) {
      debugPrint(
        '[GoogleSignIn] Unexpected ${error.runtimeType}: $error',
      );
      debugPrint('[GoogleSignIn] StackTrace: $stackTrace');
      if (mounted) {
        _showError('Unable to sign in with Google.');
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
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

    return AuthPageLayout(
      children: [
        const FitVisionBrandBar(),
        const SizedBox(height: _afterBrandGap),
        const AuthHeroBanner(),
        const SizedBox(height: _afterHeroGap),
        const AuthBrandHeader(
          title: 'BUILD A STRONGER YOU.',
          message: 'Your fitness journey starts here.',
        ),
        const SizedBox(height: _afterHeaderGap),
        AuthFormCard(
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
                      : const Text('LOG IN'),
                ),
                const SizedBox(height: _fieldGap),
                Row(
                  children: [
                    const Expanded(child: Divider()),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'OR',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.6,
                          ),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: _fieldGap),
                OutlinedButton.icon(
                  onPressed: _isSubmitting ? null : _signInWithGoogle,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.g_mobiledata_rounded, size: 26),
                  label: const Text('Continue with Google'),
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
              child: const Text('Sign up'),
            ),
          ],
        ),
      ],
    );
  }
}
