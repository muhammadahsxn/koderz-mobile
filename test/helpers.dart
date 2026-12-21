/// A pretend login and a pretend Koderz server, so that the tests need no
/// internet and never touch real data.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:koderz_mobile/app.dart';
import 'package:koderz_mobile/config/theme.dart';
import 'package:koderz_mobile/models/profile.dart';
import 'package:koderz_mobile/services/auth_service.dart';
import 'package:koderz_mobile/state/auth_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeAuthService implements AuthService {
  FakeAuthService({this.isLoggedIn = false, this.mustConfirmEmail = false});

  static const password = 'secret123';

  final bool mustConfirmEmail;
  final _changes = StreamController<bool>.broadcast();
  final _recoveries = StreamController<void>.broadcast();
  String? signedUpName;
  String? resetEmail;
  String? newPassword;

  @override
  bool isLoggedIn;

  @override
  Stream<bool> get loginChanges => _changes.stream;

  @override
  Profile? get basicProfile => isLoggedIn
      ? const Profile(fullName: 'Login Name', email: 'sara@example.com')
      : null;

  @override
  String? get userId => isLoggedIn ? 'user-1' : null;

  @override
  Stream<void> get recoveries => _recoveries.stream;

  /// As if the user tapped the link in the email.
  void openResetLink() {
    _set(true);
    _recoveries.add(null);
  }

  @override
  Future<void> sendResetLink(String email) async => resetEmail = email;

  @override
  Future<void> changePassword(String password) async => newPassword = password;

  @override
  Future<String?> getToken() async => isLoggedIn ? 'test-token' : null;

  @override
  Future<void> logIn({required String email, required String password}) async {
    if (password != FakeAuthService.password) {
      throw const AuthFailure('Invalid login credentials');
    }
    _set(true);
  }

  @override
  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    signedUpName = fullName;
    if (mustConfirmEmail) return false;
    _set(true);
    return true;
  }

  @override
  Future<void> logOut() async => _set(false);

  void _set(bool value) {
    isLoggedIn = value;
    _changes.add(value);
  }
}

http.Response jsonResponse(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

http.Response profileResponse() => jsonResponse({
  'profile': {
    'id': '1',
    'full_name': 'Sara Khan',
    'email': 'sara@example.com',
    'avatar_url': null,
    'role': 'student',
    'created_at': '2026-12-01T12:00:00Z',
  },
});

const _course = {
  'id': 1,
  'slug': 'html',
  'title': 'HTML',
  'description': 'Structure pages.',
  'lesson_count': 2,
  'completed_count': 1,
  'question_count': 1,
  'progress': 50,
};
const _lessons = [
  {'id': 11, 'title': 'Tags', 'lesson_order': 1, 'completed': true},
  {'id': 12, 'title': 'Links', 'lesson_order': 100, 'completed': false},
];

/// The answers of the pretend server: one course with two lessons and a quiz.
Future<http.Response> answer(http.Request request) async {
  final path = request.url.path.replaceFirst('/api', '');
  return switch ('${request.method} $path') {
    'GET /profile/me' => profileResponse(),
    'PUT /profile/me' => jsonResponse({
      'profile': {
        ...(jsonDecode(profileResponse().body) as Map)['profile'] as Map,
        'full_name': (jsonDecode(request.body) as Map)['full_name'],
      },
    }),
    'GET /dashboard' => jsonResponse({
      'profile': {'full_name': 'Sara Khan', 'avatar_url': null},
      'stats': {
        'completed_lessons': 1,
        'total_lessons': 2,
        'overall_progress': 50,
        'quiz_attempts': 1,
        'average_score': 80,
      },
      'courses': [
        {
          ..._course,
          'best_quiz_score': 80,
          'certificate_date': null,
          'upcoming': [
            {'id': 12, 'title': 'Links', 'number': 2},
          ],
        },
      ],
      'practice': {
        'level_ids': [1, 2],
        'challenge_ids': [1],
      },
      'activity': {
        'lessons': [DateTime.now().toUtc().toIso8601String()],
        'quizzes': <String>[],
      },
      'continue_learning': {
        'course_id': 1,
        'lesson': {'id': 12},
      },
      'recent_quizzes': [
        {
          'id': 1,
          'course_id': 1,
          'course_title': 'HTML',
          'score': 8,
          'total_questions': 10,
          'attempted_at': '2026-12-10T12:00:00Z',
        },
      ],
    }),
    'GET /practice' => jsonResponse({'progress': <Object>[]}),
    'GET /courses' => jsonResponse({
      'courses': [_course],
    }),
    'GET /courses/1' => jsonResponse({
      'course': _course,
      'lessons': _lessons,
      'question_count': 1,
    }),
    'GET /lessons/12' => jsonResponse({
      'lesson': {
        'id': 12,
        'title': 'Links',
        'content': 'Use `<a>` for a link.\n\n## Try it\n- one\n- two',
        'code_example': '<a href="#">Hi</a>',
        'completed': false,
      },
      'course': _course,
      'lessons': _lessons,
      'position': 2,
      'previous': {'id': 11, 'title': 'Tags'},
      'next': null,
    }),
    'POST /lessons/12/complete' => jsonResponse({'message': 'ok'}, 201),
    'GET /quizzes/attempts/me' => jsonResponse({'attempts': <Object>[]}),
    'GET /quizzes/1' => jsonResponse({
      'course': _course,
      'questions': [
        {
          'id': 5,
          'question': 'Which tag makes a link?',
          'option_a': 'a',
          'option_b': 'b',
          'option_c': 'i',
          'option_d': 'p',
        },
      ],
    }),
    'POST /quizzes/1/submit' => jsonResponse({
      'score': 1,
      'total_questions': 1,
      'percentage': 100,
      'results': [
        {
          'question': 'Which tag makes a link?',
          'options': {'A': 'a', 'B': 'b', 'C': 'i', 'D': 'p'},
          'selected': (jsonDecode(request.body) as Map)['answers']['5'],
          'correct_answer': 'A',
          'is_correct': true,
          'explanation': 'It is short for anchor.',
        },
      ],
    }, 201),
    final other => jsonResponse({'message': 'No answer for $other'}, 404),
  };
}

/// Opens the app on a phone-sized screen. A bit wide, because the letters of the
/// test font are wider than the real ones. [server] answers the API calls.
Future<AuthController> openApp(
  WidgetTester tester,
  FakeAuthService auth, {
  MockClientHandler? server,
  Map<String, Object> stars = const {},
}) async {
  SharedPreferences.setMockInitialValues(stars);
  tester.view.physicalSize = const Size(440, 812);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final controller = AuthController(
    auth: auth,
    apiBaseUrl: 'http://server',
    httpClient: MockClient(server ?? answer),
  );
  addTearDown(controller.dispose);

  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: controller,
      child: KoderzApp(theme: buildTheme(downloadFonts: false)),
    ),
  );
  await tester.pumpAndSettle();
  return controller;
}
