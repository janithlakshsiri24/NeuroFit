import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/neurofit_theme.dart';
import '../../providers/auth_provider.dart';
import 'widgets/auth_layout.dart';
import 'widgets/auth_widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    final authProvider = context.read<AuthProvider>();
    await authProvider.signInWithEmail(
      _emailController.text.trim(),
      _passwordController.text,
    );
    if (authProvider.error == null && authProvider.isAuthenticated && mounted) {
      _goAfterAuth(authProvider);
    }
  }

  Future<void> _handleOfflineDemo() async {
    final authProvider = context.read<AuthProvider>();
    await authProvider.continueAsOfflineDemo(_emailController.text);
    if (authProvider.error == null && authProvider.isAuthenticated && mounted) {
      _goAfterAuth(authProvider);
    }
  }

  void _goAfterAuth(AuthProvider authProvider) {
    final user = authProvider.user;
    if (user != null && user.hasCompleteProfile) {
      Navigator.pushReplacementNamed(context, '/home');
    } else {
      Navigator.pushReplacementNamed(context, '/onboarding');
    }
  }

  Future<void> _handleGoogleSignIn() async {
    final authProvider = context.read<AuthProvider>();
    await authProvider.signInWithGoogle();
    if (authProvider.error == null && authProvider.isAuthenticated && mounted) {
      _goAfterAuth(authProvider);
    }
  }

  Future<void> _handleAppleSignIn() async {
    final authProvider = context.read<AuthProvider>();
    await authProvider.signInWithApple();
    if (authProvider.error == null && authProvider.isAuthenticated && mounted) {
      _goAfterAuth(authProvider);
    }
  }

  Future<void> _handleFacebookSignIn() async {
    final authProvider = context.read<AuthProvider>();
    await authProvider.signInWithFacebook();
    if (authProvider.error == null && authProvider.isAuthenticated && mounted) {
      _goAfterAuth(authProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    return AuthLayout(
      title: 'Nice to see you again',
      subtitle: 'Enter your credentials to continue your fitness journey.',
      onGoogleSignIn: _handleGoogleSignIn,
      onAppleSignIn: _handleAppleSignIn,
      onFacebookSignIn: _handleFacebookSignIn,
      googleLoading: authProvider.isLoading,
      appleLoading: authProvider.isLoading,
      facebookLoading: authProvider.isLoading,
      primaryAction: AuthPrimaryButton(
        label: 'Sign In',
        loading: authProvider.isLoading,
        onPressed: _handleLogin,
      ),
      footer: AuthFooter(
        prompt: "Don't have an account?",
        actionLabel: 'Sign Up',
        onAction: () => Navigator.pushReplacementNamed(context, '/register'),
      ),
      form: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (authProvider.isDemoMode) _demoBanner(authProvider),
            if (authProvider.isDemoMode) const SizedBox(height: 20),
            if (authProvider.error != null) _errorBanner(authProvider.error!),
            AuthTextField(
              controller: _emailController,
              label: 'Email Address',
              prefixIcon: Icons.mail_outline,
              keyboardType: TextInputType.emailAddress,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter your email' : null,
            ),
            const SizedBox(height: 18),
            AuthTextField(
              controller: _passwordController,
              label: 'Password',
              prefixIcon: Icons.lock_outline,
              obscure: _obscurePassword,
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Enter your password' : null,
              onToggleObscure: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: authProvider.isLoading
                    ? null
                    : () async {
                        final email = _emailController.text.trim();
                        if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                            .hasMatch(email)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content:
                                      Text('Enter your email address first')));
                          return;
                        }
                        final sent = await authProvider.resetPassword(email);
                        if (mounted && sent) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                              content: Text(
                                  'If this email has an account, a password reset link will be sent.')));
                        }
                      },
                child: const Text('Forgot password?',
                    style: TextStyle(color: NeuroFitTokens.cyan)),
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: authProvider.isLoading
                  ? null
                  : () async {
                      await authProvider.signInWithPasskey();
                      if (mounted &&
                          authProvider.error == null &&
                          authProvider.isAuthenticated) {
                        _goAfterAuth(authProvider);
                      }
                    },
              icon: const Icon(Icons.key, size: 18),
              label: const Text('Sign in with a passkey'),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 52,
              child: OutlinedButton.icon(
                onPressed: authProvider.isLoading ? null : _handleOfflineDemo,
                icon: const Icon(Icons.phone_android_rounded, size: 18),
                label: const Text(
                  'Continue in Offline Demo',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: NeuroFitTokens.cyan,
                  side: const BorderSide(color: NeuroFitTokens.borderTop),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _demoBanner(AuthProvider authProvider) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: NeuroFitTokens.cyan.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: NeuroFitTokens.borderTop),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: NeuroFitTokens.cyan, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Firebase is unavailable. You can still try NeuroFit in offline demo mode.',
              style: TextStyle(
                fontSize: 12.5,
                color: NeuroFitTokens.textSecondary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorBanner(String message) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: NeuroFitTokens.alert.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: NeuroFitTokens.alert.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline,
              color: NeuroFitTokens.alert, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12.5,
                color: NeuroFitTokens.alert,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
