/// Who is logged in. Screens watch this with Provider and are drawn again when
/// it changes.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/profile.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/practice_service.dart';
import '../services/profile_service.dart';

class AuthController extends ChangeNotifier {
  AuthController({
    required AuthService auth,
    required String apiBaseUrl,
    http.Client? httpClient,
  }) : _auth = auth {
    api = ApiClient(
      baseUrl: apiBaseUrl,
      getToken: auth.getToken,
      onUnauthorized: _sessionRefused,
      httpClient: httpClient,
    );
    profiles = ProfileService(api);
    _isLoggedIn = auth.isLoggedIn;
    practice = PracticeService(api, userId: auth.userId);
    _recoveries = auth.recoveries.listen((_) {
      _isRecovering = true;
      notifyListeners();
    });
    _subscription = auth.loginChanges.listen(_loginChanged);
    if (_isLoggedIn) unawaited(loadProfile());
  }

  final AuthService _auth;

  /// For the other services, such as courses and quizzes.
  late final ApiClient api;

  late final ProfileService profiles;
  late final StreamSubscription<bool> _subscription;
  late final StreamSubscription<void> _recoveries;

  /// The stars of this user, or of a visitor.
  late PracticeService practice;

  /// True after opening a password reset link, until there is a new password.
  bool _isRecovering = false;
  bool get isRecovering => _isRecovering;

  bool _isLoggedIn = false;
  bool get isLoggedIn => _isLoggedIn;

  Profile? _profile;

  /// The profile from the server. Until it is there, or when the server can't
  /// be reached, the name and email from the login.
  Profile? get profile => _profile ?? _auth.basicProfile;

  String? _profileError;
  String? get profileError => _profileError;

  bool _isLoadingProfile = false;
  bool get isLoadingProfile => _isLoadingProfile;

  String? _notice;

  /// Why the user is back on the login screen, if they did not log out.
  String? get notice => _notice;

  Future<void> logIn({required String email, required String password}) =>
      _auth.logIn(email: email, password: password);

  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
  }) => _auth.signUp(fullName: fullName, email: email, password: password);

  Future<void> logOut() => _auth.logOut();

  Future<void> sendResetLink(String email) => _auth.sendResetLink(email);

  Future<void> changePassword(String password) =>
      _auth.changePassword(password);

  /// Closes the "new password" screen.
  void finishRecovery() {
    _isRecovering = false;
    notifyListeners();
  }

  /// Shows a changed name or picture everywhere.
  void updateProfile(Profile profile) {
    _profile = profile;
    notifyListeners();
  }

  // Goes up with every login and logout, so that a late answer for the
  // previous user is ignored.
  int _visit = 0;

  Future<void> loadProfile() async {
    final visit = _visit;
    _isLoadingProfile = true;
    _profileError = null;
    notifyListeners();

    Profile? profile;
    String? problem;
    try {
      profile = await profiles.fetchMine();
    } on ApiException catch (error) {
      problem = error.message;
    } catch (error) {
      debugPrint('Unexpected profile answer: $error');
      problem = 'Your profile could not be loaded.';
    }

    if (visit != _visit || _isDisposed) return;
    _isLoadingProfile = false;
    _profileError = problem;
    if (profile != null) _profile = profile;
    notifyListeners();
  }

  void _loginChanged(bool isLoggedIn) {
    // Supabase also reports refreshed tokens. Those change nothing here.
    if (isLoggedIn == _isLoggedIn) return;

    _visit++;
    _isLoggedIn = isLoggedIn;
    _profile = null;
    _profileError = null;
    _isLoadingProfile = false;
    practice = PracticeService(api, userId: _auth.userId);
    if (!isLoggedIn) _isRecovering = false;
    if (isLoggedIn) {
      _notice = null;
      unawaited(loadProfile());
    } else {
      notifyListeners();
    }
  }

  Future<void> _sessionRefused(String message) async {
    _notice = message;
    await _auth.logOut();
  }

  bool _isDisposed = false;

  @override
  void dispose() {
    _isDisposed = true;
    _subscription.cancel();
    _recoveries.cancel();
    super.dispose();
  }
}
