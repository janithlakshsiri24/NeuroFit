import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../providers/auth_provider.dart';
import '../../providers/health_provider.dart';
import '../../services/privacy_service.dart';
import '../../services/workout_session_store.dart';
import '../../theme/neurofit_theme.dart';
import '../../training/training_store.dart';
import '../../widgets/bento_card.dart';

class PrivacyControlsScreen extends StatefulWidget {
  const PrivacyControlsScreen({super.key});

  @override
  State<PrivacyControlsScreen> createState() => _PrivacyControlsScreenState();
}

class _PrivacyControlsScreenState extends State<PrivacyControlsScreen> {
  final PrivacyService _privacy = PrivacyService();
  final WorkoutSessionStore _sessions = WorkoutSessionStore();
  bool _healthConsent = false;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final uid = context.read<AuthProvider>().user?.id;
    if (uid != null) {
      final consent = await _privacy.loadHealthConsent(uid);
      if (mounted) {
        setState(() => _healthConsent = consent);
        await context.read<HealthProvider>().setHealthDataConsent(consent,
            userId: uid, requestPermissions: false);
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _setHealthConsent(bool accepted) async {
    final uid = context.read<AuthProvider>().user!.id;
    setState(() => _busy = true);
    try {
      await _privacy.saveHealthConsent(uid, accepted);
      if (!mounted) return;
      setState(() => _healthConsent = accepted);
      await context.read<HealthProvider>().setHealthDataConsent(accepted,
          userId: uid, requestPermissions: accepted);
      if (mounted && accepted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Consent saved. Check Health Connect permissions if needed.')));
      }
    } catch (error) {
      if (mounted) _message('Could not update consent: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _export() async {
    final auth = context.read<AuthProvider>();
    final profile = auth.user;
    if (profile == null) return;
    setState(() => _busy = true);
    File? exportFile;
    try {
      final data = await _privacy.exportAccount(
        profile: profile,
        trainingStore: context.read<TrainingStore>(),
        sessionStore: _sessions,
        biometricHistory: context.read<HealthProvider>().biometricHistory,
      );
      final directory = await getTemporaryDirectory();
      final file = File(
          '${directory.path}/neurofit-account-${DateTime.now().millisecondsSinceEpoch}.json');
      exportFile = file;
      await file.writeAsString(const JsonEncoder.withIndent('  ').convert(data),
          flush: true);
      await Share.shareXFiles([XFile(file.path)],
          text: 'NeuroFit complete account data export');
    } catch (error) {
      if (mounted) _message('Export could not be completed: $error');
    } finally {
      try {
        if (exportFile != null && await exportFile.exists()) {
          await exportFile.delete();
        }
      } catch (_) {}
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteAccount() async {
    final controller = TextEditingController();
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: const Text('Delete NeuroFit account?'),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text(
                  'This permanently deletes your cloud profile, workouts, readiness history, training edits, consent record, passkeys, and local account data. Export your data first if you want a copy.'),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                onChanged: (_) => setDialogState(() {}),
                decoration: const InputDecoration(labelText: 'Type DELETE'),
              ),
            ]),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel')),
              FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: NeuroFitTokens.alert),
                onPressed: controller.text == 'DELETE'
                    ? () => Navigator.pop(dialogContext, true)
                    : null,
                child: const Text('Delete account'),
              ),
            ],
          ),
        ),
      );
      if (confirmed != true || !mounted) return;
      final auth = context.read<AuthProvider>();
      final profile = auth.user;
      if (profile == null) return;
      setState(() => _busy = true);
      await _privacy.saveHealthConsent(profile.id, false);
      if (mounted) setState(() => _healthConsent = false);
      await context
          .read<HealthProvider>()
          .setHealthDataConsent(false, userId: profile.id);
      if (!auth.isDemoMode) await _privacy.eraseCloudAccount(profile.id);
      await _privacy.eraseLocalAccount(
        uid: profile.id,
        trainingStore: context.read<TrainingStore>(),
        sessionStore: _sessions,
      );
      await auth.signOut();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
      }
    } catch (error) {
      if (mounted) _message('Account deletion did not finish: $error');
    } finally {
      controller.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final health = context.watch<HealthProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy & data')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(padding: const EdgeInsets.all(16), children: [
            if (_loading || _busy) const LinearProgressIndicator(),
            const BentoCard(
              child: Text(
                  'NeuroFit uses your account profile and training history to provide app features. Health Connect is optional. If enabled, NeuroFit reads HRV, resting heart rate, and sleep to calculate readiness. Saved readiness scores may sync to the NeuroFit service. You can withdraw health-data consent at any time; this stops future Health Connect reads and readiness API processing.'),
            ),
            const SizedBox(height: 12),
            BentoCard(
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Allow health-data processing'),
                subtitle: Text(
                  _healthConsent
                      ? 'Consent is on. ${health.connectionStatus}'
                      : 'Off. No Health Connect readings are accessed. Turn this on to request Android Health Connect permissions.',
                  style: const TextStyle(
                      color: NeuroFitTokens.textSecondary, fontSize: 12),
                ),
                value: _healthConsent,
                onChanged: _busy || _loading || auth.user == null
                    ? null
                    : _setHealthConsent,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _busy || _loading ? null : _export,
              icon: const Icon(Icons.download_outlined),
              label: const Text('Export all my data'),
              style: FilledButton.styleFrom(minimumSize: const Size(48, 52)),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _busy || _loading ? null : _deleteAccount,
              icon: const Icon(Icons.delete_forever_outlined),
              label: const Text('Delete account and data'),
              style: OutlinedButton.styleFrom(
                foregroundColor: NeuroFitTokens.alert,
                side: const BorderSide(color: NeuroFitTokens.alert),
                minimumSize: const Size(48, 52),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
