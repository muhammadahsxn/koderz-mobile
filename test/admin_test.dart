/// The admin page, with a pretend admin and a pretend server.
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:koderz_mobile/widgets/app_button.dart';
import 'package:koderz_mobile/widgets/form.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  late List<Map<String, dynamic>> templates;
  late List<String> calls;

  setUp(() {
    calls = [];
    templates = [
      {
        'id': 1,
        'name': 'Clean start',
        'about': 'An empty page.',
        'tone': 'other',
        'sort_order': 10,
        'html': '<p>',
        'css': '',
        'js': '',
      },
    ];
  });

  Future<http.Response> server(http.Request request) async {
    final call = '${request.method} ${request.url.path.substring(4)}';
    calls.add(call);
    return switch (call) {
      'GET /profile/me' => jsonResponse({
        'profile': {
          ...(jsonDecode(profileResponse().body) as Map)['profile'] as Map,
          'role': 'admin',
        },
      }),
      'GET /admin/stats' => jsonResponse({
        'stats': {'users': 41, 'templates': templates.length},
      }),
      'GET /admin/users' => jsonResponse({
        'users': [
          {
            'full_name': 'Sara Khan',
            'email': 'sara@example.com',
            'role': 'student',
            'lessons_completed': 3,
            'quiz_attempts': 1,
            'average_score': null,
            'created_at': '2026-12-01T12:00:00Z',
          },
        ],
      }),
      'GET /admin/lessons' => jsonResponse({'lessons': <Object>[]}),
      'GET /admin/content/templates' => jsonResponse({'items': templates}),
      'POST /admin/content/templates' => () {
        templates.add({
          ...jsonDecode(request.body) as Map<String, dynamic>,
          'id': 2,
        });
        return jsonResponse({'message': 'Template created.'}, 201);
      }(),
      'DELETE /admin/content/templates/1' => () {
        templates.removeAt(0);
        return jsonResponse({'message': 'Template deleted.'});
      }(),
      _ => answer(request),
    };
  }

  Finder button(String label) => find.widgetWithText(AppButton, label);
  Future<void> tapOn(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> openAdmin(WidgetTester tester) async {
    await openApp(tester, FakeAuthService(isLoggedIn: true), server: server);
    await tapOn(tester, find.byTooltip('Admin'));
  }

  Finder field(String label) => find.descendant(
    of: find.byWidgetPredicate(
      (widget) => widget is LabeledField && widget.label == label,
    ),
    matching: find.byType(TextField),
  );

  testWidgets('students have no admin button', (tester) async {
    await openApp(tester, FakeAuthService(isLoggedIn: true));
    expect(find.byTooltip('Admin'), findsNothing);
  });

  testWidgets('shows the numbers and the users', (tester) async {
    await openAdmin(tester);
    expect(find.text('41'), findsOneWidget);
    await tapOn(tester, find.text('Users'));
    expect(find.text('sara@example.com'), findsOneWidget);
    expect(find.text('1 total'), findsOneWidget);
  });

  testWidgets('a template can be added and deleted', (tester) async {
    await openAdmin(tester);
    await tapOn(tester, find.text('Templates').first);
    expect(find.text('Clean start'), findsOneWidget);

    await tester.enterText(field('Name'), 'My template');
    await tester.enterText(field('HTML'), '<h1>Hi</h1>');
    await tapOn(tester, button('Add template'));
    expect(find.text('Template created.'), findsOneWidget);
    expect(templates.last, containsPair('sort_order', 20));
    expect(templates.last, containsPair('tone', 'html'));
    expect(find.text('2 total'), findsOneWidget);

    await tapOn(tester, button('Delete').first);
    expect(find.text('Delete "Clean start"?'), findsOneWidget);
    await tapOn(tester, button('Delete').last);
    expect(find.text('Clean start'), findsNothing);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('editing fills the form, and can be cancelled', (tester) async {
    await openAdmin(tester);
    await tapOn(tester, find.text('Templates').first);
    await tapOn(tester, button('Edit'));
    expect(find.text('Edit template'), findsOneWidget);
    expect(
      tester.widget<TextField>(field('Name')).controller!.text,
      'Clean start',
    );
    await tapOn(tester, button('Cancel edit'));
    expect(find.text('Edit template'), findsNothing);
    expect(tester.widget<TextField>(field('Order')).controller!.text, '20');
  });

  testWidgets('a lesson is checked before it is sent', (tester) async {
    await openAdmin(tester);
    await tapOn(tester, find.text('Lessons').first);
    expect(find.text('No lessons yet. Add one with the form.'), findsOneWidget);
    await tapOn(tester, button('Add lesson'));
    expect(find.text('Title must be at least 3 characters.'), findsOneWidget);
    expect(calls, isNot(contains('POST /admin/lessons')));
  });
}
