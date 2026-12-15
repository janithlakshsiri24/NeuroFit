import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/neurofit_theme.dart';
import '../../widgets/bento_card.dart';
import '../../providers/auth_provider.dart';
import '../neurofit_shell.dart';
import '../onboarding/onboarding_screen.dart';
import '../onboarding/welcome_screen.dart';
import 'login_screen.dart';

class RequireAccount extends StatelessWidget {
  final Widget child;
  const RequireAccount({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.restoring) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return auth.isAuthenticated ? child : const LoginScreen();
  }
}

class SessionGate extends StatelessWidget {
  const SessionGate({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.restoring) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!auth.isAuthenticated) return const WelcomeScreen();
    return auth.user!.hasCompleteProfile
        ? const NeuroFitShell()
        : const OnboardingScreen();
  }
}

class AccountSecurityScreen extends StatefulWidget {
  const AccountSecurityScreen({super.key});
  @override
  State<AccountSecurityScreen> createState() => _AccountSecurityScreenState();
}

class _AccountSecurityScreenState extends State<AccountSecurityScreen> {
  bool busy = false;
  Future<void> run(Future<bool> Function() action, String message) async {
    setState(() => busy = true);
    try {
      final ok = await action();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(ok
                ? message
                : context.read<AuthProvider>().error ??
                    'Unable to complete this action')));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Account security')),
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(padding: const EdgeInsets.all(16), children: [
                BentoCard(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      const Text('SIGNED IN AS',
                          style: TextStyle(
                              fontSize: 11,
                              letterSpacing: 1.2,
                              color: NeuroFitTokens.textSecondary)),
                      const SizedBox(height: 6),
                      Text(auth.user?.email ?? '',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Text(
                          auth.isDemoMode
                              ? 'Offline local mode'
                              : auth.emailVerified
                                  ? 'Email verified'
                                  : 'Email verification pending',
                          style: const TextStyle(color: NeuroFitTokens.cyan)),
                    ])),
                if (busy)
                  const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: LinearProgressIndicator()),
                const SizedBox(height: 12),
                if (auth.isDemoMode)
                  const BentoCard(
                      child: Text(
                          'Account security actions need a cloud account.',
                          style:
                              TextStyle(color: NeuroFitTokens.textSecondary)))
                else
                  BentoCard(
                      child: Column(children: [
                    ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Send verification email'),
                        trailing: const Icon(Icons.chevron_right,
                            color: NeuroFitTokens.cyan),
                        onTap: busy
                            ? null
                            : () => run(auth.sendVerification,
                                'Verification email sent. Open its link, then sign in again.')),
                    const Divider(color: NeuroFitTokens.borderTop),
                    ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Reset password by email'),
                        trailing: const Icon(Icons.chevron_right,
                            color: NeuroFitTokens.cyan),
                        onTap: busy
                            ? null
                            : () => run(
                                () => auth.resetPassword(auth.user!.email),
                                'If this email has a password account, a reset link will be sent.')),
                    const Divider(color: NeuroFitTokens.borderTop),
                    ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Connect Facebook'),
                        subtitle: Text(auth.isFacebookLinked
                            ? 'Facebook login is connected'
                            : 'Link Facebook to this account'),
                        trailing: Icon(
                            auth.isFacebookLinked
                                ? Icons.check_circle_outline
                                : Icons.chevron_right,
                            color: NeuroFitTokens.cyan),
                        onTap: busy || auth.isFacebookLinked
                            ? null
                            : () => run(auth.linkFacebook,
                                'Facebook linked to your account.')),
                    const Divider(color: NeuroFitTokens.borderTop),
                    ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Add a passkey'),
                        trailing: const Icon(Icons.chevron_right,
                            color: NeuroFitTokens.cyan),
                        onTap: busy
                            ? null
                            : () => run(
                                auth.registerPasskey, 'Passkey registered')),
                  ])),
              ]))),
    );
  }
}
