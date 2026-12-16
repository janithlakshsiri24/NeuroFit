import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';
import 'api_service.dart';
import 'package:passkeys/authenticator.dart';
import 'package:passkeys/types.dart';
import '../training/training_store.dart';

class AuthService {
  final bool firebaseAvailable;
  FirebaseAuth? _firebaseAuth;

  // Storage key prefix for persisted user profiles
  static const String _profileKeyPrefix = 'neurofit_profile_';
  final ApiService _apiService = ApiService();

  // Force account picker every time
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
  );

  AuthService({required this.firebaseAvailable});

  FirebaseAuth get _auth {
    _firebaseAuth ??= FirebaseAuth.instance;
    return _firebaseAuth!;
  }

  bool get isDemoMode => !firebaseAvailable;

  // ── Persistence helpers ───────────────────────────────────────────────────

  /// Save a UserProfile to SharedPreferences keyed by Firebase UID.
  Future<void> _saveProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    final encodedProfile = json.encode(profile.toJson());
    await prefs.setString('$_profileKeyPrefix${profile.id}', encodedProfile);

    final user = currentUser;
    if (firebaseAvailable && user?.uid == profile.id) {
      try {
        _apiService.setAuthToken((await user!.getIdToken())!);
        await _apiService
            .saveProfile(profile)
            .timeout(const Duration(seconds: 8));
      } catch (_) {
        // Keep profile edits available offline; SharedPreferences is the cache.
      }
    }
  }

  /// Load a UserProfile from SharedPreferences by Firebase UID.
  Future<UserProfile?> _loadProfile(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_profileKeyPrefix$uid');
    UserProfile? localProfile;
    if (raw != null) {
      try {
        localProfile = UserProfile.fromJson(json.decode(raw));
      } catch (_) {
        // Try the cloud copy if the local cache cannot be decoded.
      }
    }

    final user = currentUser;
    if (!firebaseAvailable || user?.uid != uid) return localProfile;
    try {
      _apiService.setAuthToken((await user!.getIdToken())!);
      final profile = await _apiService
          .fetchProfile(uid)
          .timeout(const Duration(seconds: 8));
      await prefs.setString(
        '$_profileKeyPrefix$uid',
        json.encode(profile.toJson()),
      );
      return profile;
    } catch (_) {
      return localProfile;
    }
  }

  // ── Auth methods ──────────────────────────────────────────────────────────

  Future<UserProfile> _accept(UserCredential result) async {
    final user = result.user;
    if (user == null) throw StateError('Sign-in did not return an account');
    final profile = await _loadProfile(user.uid) ?? _buildUserProfile(user);
    await _saveProfile(profile);
    return profile;
  }

  void _requireFirebase() {
    if (!firebaseAvailable)
      throw StateError(
          'Authentication is unavailable. Use the explicit offline demo or configure Firebase.');
  }

  Future<UserProfile> signInWithGoogle() async {
    _requireFirebase();
    if (kIsWeb) {
      return _accept(await _auth.signInWithPopup(GoogleAuthProvider()
        ..setCustomParameters({'prompt': 'select_account'})));
    }
    final account = await _googleSignIn.signIn();
    if (account == null) throw StateError('Google sign-in was cancelled');
    final tokens = await account.authentication;
    return _accept(await _auth.signInWithCredential(
        GoogleAuthProvider.credential(
            accessToken: tokens.accessToken, idToken: tokens.idToken)));
  }

  /// Creates a local-only account for demos that must work without network or
  /// Firebase authentication. No password or biometric data is stored.
  Future<UserProfile> continueAsOfflineDemo(String email) async {
    final normalizedEmail = email.trim().toLowerCase();
    final safeId = normalizedEmail.isEmpty
        ? 'offline_demo_user'
        : 'offline_demo_${normalizedEmail.replaceAll(RegExp(r'[^a-z0-9]'), '_')}';
    final saved = await _loadProfile(safeId);
    if (saved != null) return saved;

    final profile = UserProfile(
      id: safeId,
      email: normalizedEmail.isEmpty ? 'demo@neurofit.local' : normalizedEmail,
      displayName: normalizedEmail.contains('@')
          ? normalizedEmail.split('@').first
          : 'Demo Athlete',
      age: 0,
      gender: '',
      heightCm: 0,
      weightKg: 0,
      fitnessGoal: '',
      workoutDaysPerWeek: 3,
      activityLevel: 'moderate',
      experienceLevel: 'beginner',
      isOnboardingComplete: false,
      createdAt: DateTime.now(),
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_profileKeyPrefix${profile.id}',
      json.encode(profile.toJson()),
    );
    return profile;
  }

  Future<UserProfile> signInWithApple() async {
    _requireFirebase();
    final provider = OAuthProvider('apple.com')
      ..addScope('email')
      ..addScope('name');
    return _accept(kIsWeb
        ? await _auth.signInWithPopup(provider)
        : await _auth.signInWithProvider(provider));
  }

  Future<UserProfile> signInWithFacebook() async {
    _requireFirebase();
    if (kIsWeb) {
      final provider = FacebookAuthProvider()..addScope('email');
      return _accept(await _auth.signInWithPopup(provider));
    }

    return _accept(
        await _auth.signInWithCredential(await _facebookCredential()));
  }

  /// Adds Facebook as another sign-in provider for the currently signed-in
  /// Firebase account. This preserves the account UID and existing data.
  Future<UserProfile> linkFacebookToCurrentAccount() async {
    _requireFirebase();
    final user = _auth.currentUser;
    if (user == null)
      throw StateError('Sign in with your existing method first');
    if (isFacebookLinked) {
      return await _loadProfile(user.uid) ?? _buildUserProfile(user);
    }

    if (kIsWeb) {
      final provider = FacebookAuthProvider()..addScope('email');
      return _accept(await user.linkWithPopup(provider));
    }

    return _accept(await user.linkWithCredential(await _facebookCredential()));
  }

  Future<OAuthCredential> _facebookCredential() async {
    final result = await FacebookAuth.instance.login(permissions: ['email']);
    if (result.status == LoginStatus.cancelled) {
      throw StateError('Facebook sign-in was cancelled');
    }
    if (result.status != LoginStatus.success || result.accessToken == null) {
      throw StateError(result.message ?? 'Facebook sign-in failed');
    }

    final token = result.accessToken!;
    final OAuthCredential credential = token is LimitedToken
        ? OAuthProvider('facebook.com').credential(
            idToken: token.tokenString,
            rawNonce: token.nonce,
          )
        : FacebookAuthProvider.credential(token.tokenString);
    return credential;
  }

  bool get isFacebookLinked =>
      _auth.currentUser?.providerData
          .any((info) => info.providerId == FacebookAuthProvider.PROVIDER_ID) ??
      false;

  Future<UserProfile?> restoreSession() async {
    if (!firebaseAvailable) return null;
    final user = await _auth.authStateChanges().first;
    if (user == null) return null;
    return await _loadProfile(user.uid) ?? _buildUserProfile(user);
  }

  Future<void> resetPassword(String email) async {
    _requireFirebase();
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<UserProfile> signInWithPasskey() async {
    _requireFirebase();
    final api = TrainingStore();
    try {
      final options = await api.request('/passkeys/login/options',
          body: {}, authenticated: false);
      final response = await PasskeyAuthenticator().authenticate(
          AuthenticateRequestType.fromJson(
              Map<String, dynamic>.from(options['options'])));
      final verified = await api.request('/passkeys/login/verify',
          authenticated: false,
          body: {
            'requestId': options['requestId'],
            'credential': response.toJson()
          });
      return _accept(
          await _auth.signInWithCustomToken(verified['token'] as String));
    } finally {
      api.dispose();
    }
  }

  Future<void> registerPasskey() async {
    _requireFirebase();
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in first');
    final api = TrainingStore()..uid = user.uid;
    try {
      final options = await api.request('/passkeys/register/options', body: {});
      final response = await PasskeyAuthenticator().register(
          RegisterRequestType.fromJson(
              Map<String, dynamic>.from(options['options'])));
      await api.request('/passkeys/register/verify', body: {
        'requestId': options['requestId'],
        'credential': response.toJson()
      });
    } finally {
      api.dispose();
    }
  }

  Future<void> sendVerification() async {
    _requireFirebase();
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in first');
    if (!user.emailVerified) await user.sendEmailVerification();
  }

  bool get emailVerified =>
      firebaseAvailable && _auth.currentUser?.emailVerified == true;

  User? get currentUser {
    if (isDemoMode) return null;
    try {
      return _auth.currentUser;
    } catch (_) {
      return null;
    }
  }

  bool get isAuthenticated => currentUser != null;

  Stream<User?> get authStateChanges {
    if (isDemoMode) return Stream.value(null);
    try {
      return _auth.authStateChanges();
    } catch (_) {
      return Stream.value(null);
    }
  }

  Future<UserProfile> signInWithEmail(String email, String password) async {
    if (isDemoMode) {
      throw Exception('No account found for $email. Please sign up first.');
    }
    final result = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return _accept(result);
  }

  Future<UserProfile> signUpWithEmail(
      String email, String password, String displayName) async {
    if (isDemoMode) {
      throw Exception(
          'Sign-up requires a real Firebase project. Run `flutterfire configure`.');
    }
    final result = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await result.user!.updateDisplayName(displayName);
    final profile = _buildUserProfile(result.user!);
    await _saveProfile(profile);
    try {
      await result.user!.sendEmailVerification();
    } catch (_) {/* Retry from Account security. */}
    return profile;
  }

  /// Persists the updated profile to SharedPreferences so it
  /// survives logout and app restarts.
  Future<UserProfile> updateProfile(UserProfile profile) async {
    await _saveProfile(profile);
    return profile;
  }

  /// Fully clears the Google OAuth session so the account picker
  /// appears on the next login attempt.
  Future<void> signOut() async {
    if (isDemoMode) return;
    // Firebase sign-out must run even when a provider session cannot be cleared.
    await _auth.signOut();
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    try {
      await FacebookAuth.instance.logOut();
    } catch (_) {}
  }

  UserProfile _buildUserProfile(User user) {
    return UserProfile(
      id: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? '',
      age: 0,
      gender: '',
      heightCm: 0,
      weightKg: 0,
      fitnessGoal: '',
      workoutDaysPerWeek: 3,
      activityLevel: 'moderate',
      experienceLevel: 'beginner',
      isOnboardingComplete: false,
      createdAt: user.metadata.creationTime ?? DateTime.now(),
    );
  }
}
