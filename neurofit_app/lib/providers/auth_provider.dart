import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  late final AuthService _authService;
  UserProfile? _user;
  bool _isLoading = false, _restoring = true, _isOfflineDemo = false;
  String? _error;
  AuthProvider({bool firebaseAvailable = true}) {
    _authService = AuthService(firebaseAvailable: firebaseAvailable);
    restoreSession();
  }
  UserProfile? get user => _user;
  bool get isLoading => _isLoading || _restoring;
  bool get restoring => _restoring;
  bool get isAuthenticated => _user != null;
  bool get isDemoMode => _isOfflineDemo || _authService.isDemoMode;
  bool get emailVerified => !isDemoMode && _authService.emailVerified;
  String? get error => _error;
  String message(Object e) {
    if (e is PlatformException &&
        e.code == 'sign_in_failed' &&
        (e.message ?? '').contains('10:')) {
      return 'Google sign-in configuration is incomplete. Register this Android app’s debug SHA-1 in Firebase and update google-services.json.';
    }
    if (e is FirebaseAuthException) {
      return switch (e.code) {
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' =>
          'Email or password is incorrect.',
        'invalid-email' => 'Enter a valid email address.',
        'email-already-in-use' =>
          'This email already has an account. Sign in or reset your password.',
        'weak-password' => 'Choose a stronger password.',
        'operation-not-allowed' =>
          'This sign-in method must be enabled in Firebase Authentication.',
        'account-exists-with-different-credential' =>
          'Use your existing sign-in method for this email.',
        'credential-already-in-use' =>
          'This Facebook account is linked to another NeuroFit account. Sign in with that account’s existing method.',
        'provider-already-linked' =>
          'Facebook is already linked to this account.',
        'network-request-failed' =>
          'Unable to connect. Check your internet connection.',
        'too-many-requests' => 'Too many attempts. Please try again later.',
        'user-disabled' => 'This account has been disabled.',
        'popup-closed-by-user' ||
        'web-context-cancelled' =>
          'Sign-in was cancelled.',
        _ => e.message ?? 'Sign-in could not be completed.',
      };
    }
    return e
        .toString()
        .replaceFirst('Exception: ', '')
        .replaceFirst('Bad state: ', '');
  }

  Future<void> restoreSession() async {
    try {
      _user = await _authService.restoreSession();
    } catch (_) {
      _user = null;
    }
    _restoring = false;
    notifyListeners();
  }

  Future<void> authenticate(Future<UserProfile> Function() action,
      {bool offline = false}) async {
    if (isLoading) return;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final user = await action();
      _user = user;
      _isOfflineDemo = offline;
    } catch (e) {
      _error = message(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signInWithEmail(String email, String password) =>
      authenticate(() => _authService.signInWithEmail(email, password));
  Future<void> signInWithGoogle() =>
      authenticate(_authService.signInWithGoogle);
  Future<void> signInWithApple() => authenticate(_authService.signInWithApple);
  Future<void> signInWithFacebook() =>
      authenticate(_authService.signInWithFacebook);
  bool get isFacebookLinked => _authService.isFacebookLinked;
  Future<bool> linkFacebook() => accountAction(() async {
        _user = await _authService.linkFacebookToCurrentAccount();
      });
  Future<void> signInWithPasskey() =>
      authenticate(_authService.signInWithPasskey);
  Future<void> signUpWithEmail(String email, String password, String name) =>
      authenticate(() => _authService.signUpWithEmail(email, password, name));
  Future<void> continueAsOfflineDemo(String email) => authenticate(() async {
        await _authService.signOut();
        return _authService.continueAsOfflineDemo(email);
      }, offline: true);
  Future<bool> accountAction(Future<void> Function() action) async {
    if (isLoading) return false;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (e) {
      _error = message(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> resetPassword(String email) =>
      accountAction(() => _authService.resetPassword(email));
  Future<bool> sendVerification() =>
      accountAction(_authService.sendVerification);
  Future<bool> registerPasskey() => accountAction(_authService.registerPasskey);
  Future<void> signOut() async {
    await _authService.signOut();
    _isOfflineDemo = false;
    _user = null;
    _error = null;
    notifyListeners();
  }

  Future<void> updateProfile(UserProfile profile) async {
    if (profile.id != _user?.id) throw StateError('Profile account mismatch');
    _user = profile;
    _error = null;
    notifyListeners();
    try {
      await _authService.updateProfile(profile);
    } catch (e) {
      _error = 'Could not cache profile: ${message(e)}';
      notifyListeners();
    }
  }

  Future<void> completeOnboarding(UserProfile profile) =>
      updateProfile(profile);
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
