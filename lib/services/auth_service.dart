import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'base_service.dart';
import 'notification_service.dart';

class AuthService extends BaseService {
  // ── Init ───────────────────────────────────────────────────────────────────

  /// Call once at app startup (after Supabase.initialize).
  /// Safe to call multiple times — no-ops after first call.
  static bool _googleInitialized = false;
  static Future<void> initGoogleSignIn() async {
    if (_googleInitialized) return;
    // Use the Web OAuth Client ID from Google Cloud Console (same one
    // configured in Supabase → Auth → Providers → Google).
    // Android does NOT need a separate SHA-1 fingerprint for this flow.
    await GoogleSignIn.instance.initialize(
      serverClientId: '765542453469-fv63omsie4opjnb6ki7175bmijpjnp97.apps.googleusercontent.com',
      clientId: kIsWeb ? '765542453469-fv63omsie4opjnb6ki7175bmijpjnp97.apps.googleusercontent.com' : null,
    );
    _googleInitialized = true;
  }

  // ── Getters ────────────────────────────────────────────────────────────────

  Future<String> getCurrentUserId() async {
    final user = supabase.auth.currentUser;
    if (user != null) return user.id;
    throw Exception('No authenticated user found');
  }

  User? getCurrentUser() => supabase.auth.currentUser;

  // ── Email auth ─────────────────────────────────────────────────────────────

  Future<User> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final res = await supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
    if (res.user == null) throw Exception('Sign-in failed');
    return res.user!;
  }

  Future<User?> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    final res = await supabase.auth.signUp(
      email: email,
      password: password,
    );
    return res.user;
  }

  Future<void> resetPassword(String email) async {
    await supabase.auth.resetPasswordForEmail(email);
  }

  // ── Google auth ────────────────────────────────────────────────────────────

  /// Full interactive Google sign-in → Supabase session.
  Future<User> signInWithGoogle() async {
    await initGoogleSignIn();

    // Trigger the Google account picker
    final googleAccount = await GoogleSignIn.instance.authenticate();

    final idToken = googleAccount.authentication.idToken;
    if (idToken == null) throw Exception('Google id token is null');

    final res = await supabase.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
    );

    if (res.user == null) throw Exception('Supabase Google sign-in failed');
    return res.user!;
  }

  // ── Sign out ───────────────────────────────────────────────────────────────

  Future<void> signOut() async {
    await NotificationService().unsubscribeOnSignOut();
    await GoogleSignIn.instance.signOut();
    await supabase.auth.signOut();
  }
}
