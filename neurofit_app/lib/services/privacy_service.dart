import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/biometric_data.dart';
import '../models/user_profile.dart';
import '../training/training_store.dart';
import 'api_service.dart';
import 'workout_session_store.dart';

class PrivacyService {
  static const policyVersion = 'neurofit-privacy-v1';
  static const _healthConsentPrefix = 'neurofit_health_data_consent_';
  final ApiService _api = ApiService();

  User? get _currentUser {
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
  }

  Future<bool> localHealthConsent(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('$_healthConsentPrefix$uid') ?? false;
  }

  Future<bool> loadHealthConsent(String uid) async {
    final user = _currentUser;
    if (user == null) {
      if (uid.startsWith('offline_demo_')) {
        return await localHealthConsent(uid);
      }
      return false;
    }
    if (user.uid != uid) return false;
    try {
      final token = await user.getIdToken();
      if (token == null) {
        await _saveLocalConsent(uid, false);
        return false;
      }
      _api.setAuthToken(token);
      final remote = await _api.getPrivacyConsent();
      final consent = remote['health_data_processing'] == true;
      await _saveLocalConsent(uid, consent);
      return consent;
    } catch (_) {
      // Cloud accounts fail closed if revocation state cannot be refreshed.
      await _saveLocalConsent(uid, false);
      return false;
    }
  }

  Future<void> saveHealthConsent(String uid, bool accepted) async {
    final user = _currentUser;
    if (user != null && user.uid != uid) {
      throw StateError('Sign in to the account whose consent you are changing');
    }
    if (user != null) {
      final token = await user.getIdToken();
      if (token == null) throw StateError('Could not get an account token');
      _api.setAuthToken(token);
      await _api.savePrivacyConsent(
        healthDataProcessing: accepted,
        policyVersion: policyVersion,
      );
    } else if (!uid.startsWith('offline_demo_')) {
      throw StateError('A cloud account is required to change this consent');
    }
    await _saveLocalConsent(uid, accepted);
  }

  Future<void> _saveLocalConsent(String uid, bool accepted) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$_healthConsentPrefix$uid', accepted);
  }

  Future<Map<String, dynamic>> exportAccount({
    required UserProfile profile,
    required TrainingStore trainingStore,
    required WorkoutSessionStore sessionStore,
    required List<BiometricData> biometricHistory,
  }) async {
    final uid = profile.id;
    final user = _currentUser;
    Map<String, dynamic>? cloud;
    if (user != null && user.uid != uid) {
      throw StateError('Sign in to the account you want to export');
    }
    if (user != null) {
      final token = await user.getIdToken();
      if (token == null) throw StateError('Could not get an account token');
      _api.setAuthToken(token);
      cloud = await _api.exportAccountData();
    } else if (!uid.startsWith('offline_demo_')) {
      throw StateError('Sign in to the account you want to export');
    }
    if (!trainingStore.ready || trainingStore.uid != uid) {
      await trainingStore.initialize(uid);
    }
    final prefs = await SharedPreferences.getInstance();
    return {
      'format': 'neurofit-complete-account-export',
      'version': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'cloud': cloud,
      'local': {
        'profileCache': profile.toJson(),
        'healthDataConsent': await localHealthConsent(uid),
        'recentBiometricReadingsInMemory':
            biometricHistory.map((reading) => reading.toJson()).toList(),
        'training': trainingStore.export(),
        'legacyWorkouts': await sessionStore.exportLocalFor(uid),
        'preferences': {
          for (final key in prefs.getKeys().where((key) =>
              key == 'neurofit_profile_$uid' ||
              key == '$_healthConsentPrefix$uid' ||
              key == 'trainingCursor:$uid' ||
              key == 'trainingMigrated:$uid'))
            key: prefs.get(key),
        },
      },
    };
  }

  Future<void> eraseLocalAccount({
    required String uid,
    required TrainingStore trainingStore,
    required WorkoutSessionStore sessionStore,
  }) async {
    await trainingStore.deleteLocalFor(uid);
    await sessionStore.deleteLocalFor(uid);
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs
        .getKeys()
        .where((key) =>
            key == 'neurofit_profile_$uid' ||
            key == '$_healthConsentPrefix$uid' ||
            key == 'trainingCursor:$uid' ||
            key == 'trainingMigrated:$uid')
        .toList()) {
      await prefs.remove(key);
    }
  }

  Future<void> eraseCloudAccount(String uid) async {
    final user = _currentUser;
    if (user == null || user.uid != uid) {
      throw StateError('Sign in to the account you want to delete');
    }
    final token = await user.getIdToken();
    if (token == null) throw StateError('Could not get an account token');
    _api.setAuthToken(token);
    await _api.deleteAccount();
  }
}
