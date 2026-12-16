import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:neurofit_app/services/auth_service.dart';

void main() {
  test('offline demo normalizes identity and restores its local profile', () async {
    SharedPreferences.setMockInitialValues({});
    final auth = AuthService(firebaseAvailable: false);
    final first = await auth.continueAsOfflineDemo('  Athlete@Example.com ');
    expect(first.id, 'offline_demo_athlete_example_com');
    expect(first.email, 'athlete@example.com');
    expect(first.isOnboardingComplete, isFalse);
    final second = await auth.continueAsOfflineDemo('athlete@example.com');
    expect(second.id, first.id);
    expect(second.createdAt, first.createdAt);
    expect(await auth.restoreSession(), isNull);
  });

  test('offline demo cannot silently use cloud sign-in methods', () async {
    final auth = AuthService(firebaseAvailable: false);
    await expectLater(auth.signInWithGoogle(), throwsStateError);
    await expectLater(auth.signInWithApple(), throwsStateError);
    await expectLater(auth.signInWithFacebook(), throwsStateError);
  });
}
