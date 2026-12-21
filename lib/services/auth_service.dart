/// Login, signup and logout with Supabase Auth. This is the only file that
/// talks to Supabase; all other data comes from the Koderz server.
///
/// The rest of the app uses the AuthService interface, so that the tests can
/// use a pretend one.
library;

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import '../models/profile.dart';
import 'api_client.dart';

/// A login problem, with a message that can be shown to the user.
class AuthFailure implements Exception {
  const AuthFailure(this.message, {this.isTooMany = false});

  final String message;

  /// Supabase allows only a few emails per hour.
  final bool isTooMany;

  @override
  String toString() => message;
}

abstract interface class AuthService {
  bool get isLoggedIn;

  /// Sends true after a login and false after a logout.
  Stream<bool> get loginChanges;

  /// Name and email from the login itself, for when the server can't be reached.
  Profile? get basicProfile;

  String? get userId;

  /// Sends an event when the user opened a password reset link.
  Stream<void> get recoveries;

  Future<String?> getToken();

  Future<void> logIn({required String email, required String password});

  /// True when the user is logged in right away, false when they first have to
  /// confirm their email.
  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
  });

  /// Emails a link to choose a new password.
  Future<void> sendResetLink(String email);

  Future<void> changePassword(String password);

  Future<void> logOut();
}

class SupabaseAuthService implements AuthService {
  SupabaseAuthService._(this._auth);

  /// Connects to Supabase, which also restores the saved session.
  static Future<SupabaseAuthService> connect(SupabaseSettings settings) async {
    final supabase = await Supabase.initialize(
      url: settings.url,
      publishableKey: settings.publishableKey,
    );
    return SupabaseAuthService._(supabase.client.auth);
  }

  final GoTrueClient _auth;

  @override
  bool get isLoggedIn => _auth.currentSession != null;

  @override
  Stream<bool> get loginChanges => _auth.onAuthStateChange
      .map((state) => state.session != null)
      // A failed background refresh is not a logout. Supabase tries again.
      .handleError((Object error) => debugPrint('Session problem: $error'));

  @override
  Profile? get basicProfile {
    final user = _auth.currentUser;
    if (user == null) return null;
    return Profile(
      fullName: user.userMetadata?['full_name'] as String? ?? '',
      email: user.email ?? '',
    );
  }

  @override
  String? get userId => _auth.currentUser?.id;

  @override
  Stream<void> get recoveries => _auth.onAuthStateChange
      .where((state) => state.event == AuthChangeEvent.passwordRecovery)
      .handleError((Object _) {}); // loginChanges reports it

  @override
  Future<String?> getToken() async {
    try {
      // Also refreshes a token that has expired.
      return (await _auth.getSession())?.accessToken;
    } on AuthRetryableFetchException {
      throw const ApiException('No connection. Check your internet.');
    } on AuthException {
      throw const ApiException(
        'Your session has expired. Please log in again.',
      );
    }
  }

  @override
  Future<void> logIn({required String email, required String password}) =>
      _readable(
        () => _auth.signInWithPassword(email: email, password: password),
      );

  @override
  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
  }) => _readable(() async {
    final result = await _auth.signUp(
      email: email,
      password: password,
      // A database trigger copies this name to the profile.
      data: {'full_name': fullName},
    );
    return result.session != null;
  });

  /// The link in the email opens this app again. Supabase only allows addresses
  /// from its list of Redirect URLs, see README.md.
  @override
  Future<void> sendResetLink(String email) => _readable(
    () => _auth.resetPasswordForEmail(
      email,
      redirectTo: kIsWeb ? Uri.base.origin : 'koderz://reset-password',
    ),
  );

  @override
  Future<void> changePassword(String password) => _readable(() async {
    await _auth.updateUser(UserAttributes(password: password));
    // Log out every other device, in case someone else knew the old password.
    await _auth.signOut(scope: SignOutScope.others);
  });

  @override
  Future<void> logOut() async {
    try {
      await _auth.signOut();
    } on AuthException catch (error) {
      // Supabase removes the session from this device first, so the user is
      // logged out here even without internet.
      debugPrint('Logout did not reach Supabase: ${error.message}');
    }
  }

  Future<T> _readable<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthRetryableFetchException {
      throw const AuthFailure('No connection. Check your internet.');
    } on AuthException catch (error) {
      throw AuthFailure(error.message, isTooMany: error.statusCode == '429');
    }
  }
}
