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
