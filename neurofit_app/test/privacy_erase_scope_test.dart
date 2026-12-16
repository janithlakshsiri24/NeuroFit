import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:neurofit_app/services/privacy_service.dart';
import 'package:neurofit_app/services/workout_session_store.dart';
import 'package:neurofit_app/training/training_store.dart';

class _Training extends TrainingStore {
  @override
  Future<void> deleteLocalFor(String userId) async {}
}

class _Sessions extends WorkoutSessionStore {
  @override
  Future<void> deleteLocalFor(String userId) async {}
}

void main() {
  test('offline mode cannot record consent for a cloud account', () async {
    SharedPreferences.setMockInitialValues({});
    final privacy = PrivacyService();
    await expectLater(
      privacy.saveHealthConsent('firebase_user', true),
      throwsStateError,
    );
    expect(await privacy.localHealthConsent('firebase_user'), isFalse);
  });

  test('offline health consent is account scoped', () async {
    SharedPreferences.setMockInitialValues({});
    final privacy = PrivacyService();
    await privacy.saveHealthConsent('offline_demo_alice', true);
    expect(await privacy.localHealthConsent('offline_demo_alice'), isTrue);
    expect(await privacy.localHealthConsent('offline_demo_bob'), isFalse);
    await privacy.saveHealthConsent('offline_demo_alice', false);
    expect(await privacy.localHealthConsent('offline_demo_alice'), isFalse);
  });

  test('local erase leaves another account and shared preferences intact',
      () async {
    SharedPreferences.setMockInitialValues({
      'neurofit_profile_alice': 'a',
      'neurofit_profile_bob': 'b',
      'neurofit_health_data_consent_alice': true,
      'neurofit_health_data_consent_bob': true,
      'tutorial_squat': 'shared',
    });
    final training = _Training();
    await PrivacyService().eraseLocalAccount(
        uid: 'alice', trainingStore: training, sessionStore: _Sessions());
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('neurofit_profile_alice'), isNull);
    expect(prefs.getBool('neurofit_health_data_consent_alice'), isNull);
    expect(prefs.getString('neurofit_profile_bob'), 'b');
    expect(prefs.getBool('neurofit_health_data_consent_bob'), isTrue);
    expect(prefs.getString('tutorial_squat'), 'shared');
    training.dispose();
  });
}
