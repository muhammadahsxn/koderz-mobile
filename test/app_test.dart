/// Walks through the app like a user: login, dashboard, lessons and a quiz.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:koderz_mobile/widgets/app_button.dart';
import 'package:koderz_mobile/widgets/user_avatar.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

Finder button(String label) => find.widgetWithText(AppButton, label);

/// A round button of the bottom bar.
Finder bar(String label) => find.byTooltip(label);

Future<void> tapOn(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> fill(WidgetTester tester, List<String> values) async {
  for (final (index, value) in values.indexed) {
    await tester.enterText(find.byType(TextField).at(index), value);
  }
}

/// The messages close by themselves after a few seconds.
Future<void> waitForToast(WidgetTester tester) =>
    tester.pump(const Duration(seconds: 4));

const heading = 'Keep building,\nSara';

void main() {
  group('login', () {
    Future<void> openLogin(WidgetTester tester, FakeAuthService auth) async {
      await openApp(tester, auth);
      await tapOn(tester, find.text('Log in'));
    }

    testWidgets('checks the form before it asks Supabase', (tester) async {
      await openLogin(tester, FakeAuthService());
      await tapOn(tester, button('Log in'));
      expect(find.text('Please enter a valid email address.'), findsOneWidget);

      await fill(tester, ['sara@example.com']);
      await tapOn(tester, button('Log in'));
      expect(find.text('Please enter your password.'), findsOneWidget);
    });

    testWidgets('a wrong password shows the message of Supabase', (
      tester,
    ) async {
      await openLogin(tester, FakeAuthService());
      await fill(tester, ['sara@example.com', 'wrong']);
      await tapOn(tester, button('Log in'));
      expect(find.text('Invalid login credentials'), findsOneWidget);
    });

    testWidgets('opens the dashboard', (tester) async {
      await openLogin(tester, FakeAuthService());
      await fill(tester, ['sara@example.com', FakeAuthService.password]);
      await tapOn(tester, button('Log in'));
      expect(find.text(heading), findsOneWidget);
    });

    testWidgets('a forgotten password sends a link', (tester) async {
      final auth = FakeAuthService();
      await openLogin(tester, auth);
      await fill(tester, ['sara@example.com']);
      await tapOn(tester, find.text('Forgot password?'));
      await tapOn(tester, button('Send reset link'));
      expect(auth.resetEmail, 'sara@example.com');
      expect(find.text('Send again in 60s'), findsOneWidget);
      await tester.pump(const Duration(seconds: 61));
      expect(button('Send again'), findsOneWidget);
    });

    testWidgets('the link in the email asks for a new password', (
      tester,
    ) async {
      final auth = FakeAuthService();
      await openApp(tester, auth);
      auth.openResetLink();
      await tester.pumpAndSettle();
      expect(find.text('Choose a new password'), findsOneWidget);

      await fill(tester, ['newsecret1', 'newsecret1']);
      await tapOn(tester, button('Save new password'));
      expect(auth.newPassword, 'newsecret1');
      expect(find.text(heading), findsOneWidget);
      await waitForToast(tester);
    });
  });

  group('signup', () {
    const values = ['Sara Khan', 'sara@example.com', 'secret123', 'secret123'];

    testWidgets('checks the passwords, then opens the dashboard', (
      tester,
    ) async {
      final auth = FakeAuthService();
      await openApp(tester, auth);
      await tapOn(tester, button('Sign up'));
      await fill(tester, [...values.take(3), 'other']);
      await tapOn(tester, button('Create account'));
      expect(find.text('Passwords do not match.'), findsOneWidget);
      expect(auth.signedUpName, isNull);

      await fill(tester, values);
      await tapOn(tester, button('Create account'));
      expect(auth.signedUpName, 'Sara Khan');
      expect(find.text(heading), findsOneWidget);
    });

    testWidgets('says so when the email must be confirmed', (tester) async {
      await openApp(tester, FakeAuthService(mustConfirmEmail: true));
      await tapOn(tester, button('Sign up'));
      await fill(tester, values);
      await tapOn(tester, button('Create account'));
      expect(find.textContaining('Check your email'), findsOneWidget);
    });
  });

  group('session', () {
    testWidgets('a refused token leads back to login with the reason', (
      tester,
    ) async {
      await openApp(
        tester,
        FakeAuthService(isLoggedIn: true),
        server: (_) async =>
            jsonResponse({'message': 'Your session has expired.'}, 401),
      );
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Your session has expired.'), findsOneWidget);
    });

    testWidgets('without the server the app opens, and can try again', (
      tester,
    ) async {
      var isOnline = false;
      await openApp(
        tester,
        FakeAuthService(isLoggedIn: true),
        server: (request) async => isOnline
            ? await answer(request)
            : throw http.ClientException('offline'),
      );
      expect(
        find.textContaining('Cannot reach the Koderz server'),
        findsOneWidget,
      );
      isOnline = true;
      await tapOn(tester, button('Try again'));
      expect(find.text('Up next'), findsOneWidget);
    });

    testWidgets('logging out returns to the login', (tester) async {
      await openApp(tester, FakeAuthService(isLoggedIn: true));
      await tapOn(tester, bar('My profile'));
      await tapOn(tester, button('Log out'));
      expect(find.text('Welcome back'), findsOneWidget);
    });
  });

  testWidgets('the dashboard shows real progress', (tester) async {
    await openApp(tester, FakeAuthService(isLoggedIn: true));
    expect(find.text(heading), findsOneWidget);
    for (final text in ['1/2', 'Level 2', 'HTML quiz', 'First steps']) {
      expect(find.text(text), findsOneWidget);
    }
  });

  testWidgets('the profile can be renamed', (tester) async {
    await openApp(tester, FakeAuthService(isLoggedIn: true));
    await tapOn(tester, bar('My profile'));
    expect(find.text('Student'), findsOneWidget);
    expect(find.text('Member since Dec 1, 2026'), findsOneWidget);

    await fill(tester, ['Zara Khan']);
    await tapOn(tester, button('Save changes'));
    expect(find.text('Profile updated successfully.'), findsOneWidget);
    expect(
      tester.widget<UserAvatar>(find.byType(UserAvatar).first).profile.initial,
      'Z',
    );
  });

  testWidgets('a lesson can be read and completed', (tester) async {
    final calls = <String>[];
    await openApp(
      tester,
      FakeAuthService(isLoggedIn: true),
      server: (request) {
        calls.add('${request.method} ${request.url.path}');
        return answer(request);
      },
    );
    await tapOn(tester, bar('Courses'));
    await tapOn(tester, button('Continue'));
    expect(find.text('Intermediate'), findsOneWidget);
    await tapOn(tester, find.text('Links'));

    expect(find.text('Lesson 2 of 2'), findsOneWidget);
    expect(find.text('Try it'), findsOneWidget);
    await tapOn(tester, button('Mark as complete'));
    expect(calls, contains('POST /api/lessons/12/complete'));
    expect(button('✓ Completed (undo)'), findsOneWidget);
    await waitForToast(tester);
  });

  testWidgets('a quiz needs all answers, then shows the result', (
    tester,
  ) async {
    await openApp(tester, FakeAuthService(isLoggedIn: true));
    await tapOn(tester, bar('Quizzes'));
    await tapOn(tester, button('Start quiz'));
    await tapOn(tester, button('Submit answers'));
    expect(find.text('Please answer all questions (1 left).'), findsOneWidget);

    await tapOn(tester, find.text('a'));
    expect(find.text('1 of 1 answered'), findsOneWidget);
    await tapOn(tester, button('Submit answers'));
    expect(find.text('1 of 1 correct'), findsOneWidget);
    expect(find.text('Your answer'), findsOneWidget);
  });
}
