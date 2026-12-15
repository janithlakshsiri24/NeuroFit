import 'package:flutter/material.dart';
import '../../../theme/neurofit_theme.dart';
import '../../../widgets/bento_card.dart';

class AuthLayout extends StatelessWidget {
  const AuthLayout(
      {super.key,
      required this.title,
      required this.subtitle,
      required this.form,
      this.onGoogleSignIn,
      this.onAppleSignIn,
      this.onFacebookSignIn,
      this.primaryAction,
      this.footer,
      this.googleLoading = false,
      this.appleLoading = false,
      this.facebookLoading = false});
  final String title, subtitle;
  final Widget form;
  final VoidCallback? onGoogleSignIn, onAppleSignIn, onFacebookSignIn;
  final Widget? primaryAction, footer;
  final bool googleLoading, appleLoading, facebookLoading;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: NeuroFitTokens.canvas,
        body: SafeArea(
            child: Center(
                child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _BrandHeader(),
                    const SizedBox(height: 32),
                    Text(title,
                        style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            color: NeuroFitTokens.textPrimary)),
                    const SizedBox(height: 8),
                    Text(subtitle,
                        style: const TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: NeuroFitTokens.textSecondary)),
                    const SizedBox(height: 24),
                    BentoCard(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                          form,
                          if (primaryAction != null) ...[
                            const SizedBox(height: 20),
                            primaryAction!,
                          ]
                        ])),
                    const SizedBox(height: 20),
                    if (onGoogleSignIn != null ||
                        onAppleSignIn != null ||
                        onFacebookSignIn != null) ...[
                      const _Divider(),
                      const SizedBox(height: 18),
                      if (onGoogleSignIn != null)
                        _SocialButton(
                            label: 'Continue with Google',
                            icon: Icons.g_mobiledata,
                            loading: googleLoading,
                            onPressed: onGoogleSignIn),
                      if (onAppleSignIn != null) ...[
                        const SizedBox(height: 10),
                        _SocialButton(
                            label: 'Continue with Apple',
                            icon: Icons.apple,
                            loading: appleLoading,
                            onPressed: onAppleSignIn)
                      ],
                      if (onFacebookSignIn != null) ...[
                        const SizedBox(height: 10),
                        _SocialButton(
                            label: 'Continue with Facebook',
                            icon: Icons.facebook,
                            loading: facebookLoading,
                            onPressed: onFacebookSignIn)
                      ],
                    ],
                    if (footer != null) ...[
                      const SizedBox(height: 20),
                      footer!
                    ],
                  ])),
        ))),
      );
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();
  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                gradient: NeuroFitTokens.dataGradient,
                borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.monitor_heart_outlined,
                color: NeuroFitTokens.canvas, size: 27)),
        const SizedBox(width: 12),
        const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('NeuroFit',
              style: TextStyle(
                  color: NeuroFitTokens.textPrimary,
                  fontSize: 23,
                  fontWeight: FontWeight.w800)),
          Text('TRAIN WITH INTELLIGENCE',
              style: TextStyle(
                  color: NeuroFitTokens.cyan,
                  fontSize: 9,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700)),
        ]),
      ]);
}

class _SocialButton extends StatelessWidget {
  const _SocialButton(
      {required this.label,
      required this.icon,
      required this.loading,
      required this.onPressed});
  final String label;
  final IconData icon;
  final bool loading;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        onPressed: loading ? null : onPressed,
        icon: loading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2))
            : Icon(icon, size: 20),
        label: Text(label),
        style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 52),
            foregroundColor: NeuroFitTokens.textPrimary,
            backgroundColor: NeuroFitTokens.card,
            side: const BorderSide(color: NeuroFitTokens.borderTop),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16))),
      );
}

class _Divider extends StatelessWidget {
  const _Divider();
  @override
  Widget build(BuildContext context) => const Row(children: [
        Expanded(child: Divider(color: NeuroFitTokens.borderTop)),
        Padding(
            padding: EdgeInsets.symmetric(horizontal: 14),
            child: Text('OR CONTINUE WITH',
                style: TextStyle(
                    color: NeuroFitTokens.textSecondary,
                    fontSize: 10,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700))),
        Expanded(child: Divider(color: NeuroFitTokens.borderTop)),
      ]);
}
