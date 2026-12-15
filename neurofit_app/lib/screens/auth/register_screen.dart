import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../theme/neurofit_theme.dart';
import 'widgets/auth_layout.dart';
import 'widgets/auth_widgets.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _acceptTerms = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignUp() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_acceptTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please accept the Terms & Conditions to continue'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final authProvider = context.read<AuthProvider>();
    await authProvider.signUpWithEmail(
      _emailController.text.trim(),
      _passwordController.text,
      _nameController.text.trim(),
    );
    if (authProvider.error == null && authProvider.isAuthenticated && mounted) {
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

  void _goAfterAuth(AuthProvider authProvider) {
    final user = authProvider.user;
    if (user != null && user.hasCompleteProfile) {
      Navigator.pushReplacementNamed(context, '/home');
    } else {
      Navigator.pushReplacementNamed(context, '/onboarding');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    return AuthLayout(
      title: 'Create your account',
      subtitle: 'Join NeuroFit and start your journey to a healthier you.',
      onGoogleSignIn: _handleGoogleSignIn,
      onAppleSignIn: _handleAppleSignIn,
      onFacebookSignIn: _handleFacebookSignIn,
      googleLoading: authProvider.isLoading,
      appleLoading: authProvider.isLoading,
      facebookLoading: authProvider.isLoading,
      primaryAction: AuthPrimaryButton(
        label: 'Sign Up',
        loading: authProvider.isLoading,
        onPressed: _handleSignUp,
      ),
      footer: AuthFooter(
        prompt: 'Already have an account?',
        actionLabel: 'Sign In',
        onAction: () => Navigator.pushReplacementNamed(context, '/login'),
      ),
      form: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (authProvider.isDemoMode) _demoBanner(),
            if (authProvider.isDemoMode) const SizedBox(height: 20),
            if (authProvider.error != null) _errorBanner(authProvider.error!),
            AuthTextField(
              controller: _nameController,
              label: 'Full Name',
              prefixIcon: Icons.person_outline,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter your name' : null,
            ),
            const SizedBox(height: 18),
            AuthTextField(
              controller: _emailController,
              label: 'Email Address',
              prefixIcon: Icons.mail_outline,
              keyboardType: TextInputType.emailAddress,
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Enter your email';
                if (!RegExp(r'^[\w\.-]+@[\w\.-]+\.\w+$').hasMatch(v.trim())) {
                  return 'Enter a valid email';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            AuthTextField(
              controller: _passwordController,
              label: 'Password',
              prefixIcon: Icons.lock_outline,
              obscure: _obscurePassword,
              validator: (v) {
                if (v == null || v.isEmpty) return 'Enter a password';
                if (v.length < 6) return 'At least 6 characters';
                return null;
              },
              onToggleObscure: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
            const SizedBox(height: 18),
            AuthTextField(
              controller: _confirmPasswordController,
              label: 'Confirm Password',
              prefixIcon: Icons.lock_outline,
              obscure: true,
              validator: (v) => (v != _passwordController.text)
                  ? 'Passwords do not match'
                  : null,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Checkbox(
                    value: _acceptTerms,
                    onChanged: (value) =>
                        setState(() => _acceptTerms = value ?? false),
                    activeColor: NeuroFitTokens.cyan,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'I agree to the Terms & Conditions and Privacy Policy',
                    style: TextStyle(
                      fontSize: 13,
                      color: NeuroFitTokens.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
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

  Widget _demoBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: NeuroFitTokens.cyan.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: NeuroFitTokens.borderTop),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: NeuroFitTokens.cyan, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Firebase is unavailable. Use the offline demo on the sign-in screen; your progress stays on this device.',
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
}
