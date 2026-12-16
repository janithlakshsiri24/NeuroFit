import 'package:firebase_auth/firebase_auth.dart';

/// Single place the app obtains a Firebase ID token for backend calls.
///
/// Services used to decide individually whether to attach a token, and
/// [ApiService] only sent one if `setAuthToken` happened to have been called,
/// which it never was. Routes that verify identity were therefore requested
/// anonymously. Going through here means a signed-in user's calls always carry
/// a current token, refreshed by the Firebase SDK as needed.
class AuthToken {
  const AuthToken._();

  /// The current user's ID token, or null when nobody is signed in
  /// (offline demo mode) or the token cannot be obtained.
  static Future<String?> current() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    try {
      return await user.getIdToken();
    } on FirebaseAuthException {
      return null;
    }
  }

  /// Request headers including the bearer token when one is available.
  static Future<Map<String, String>> headers({bool json = true}) async {
    final token = await current();
    return {
      if (json) 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }
}
