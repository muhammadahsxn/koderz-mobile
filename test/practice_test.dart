/// Challenges, the playground, Beeline and the admin page.
library;

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:koderz_mobile/models/practice.dart';
import 'package:koderz_mobile/screens/play/garden.dart';
import 'package:koderz_mobile/screens/play/sound.dart';
import 'package:koderz_mobile/screens/playground/playground_code.dart';
import 'package:koderz_mobile/utils/challenge_runner.dart';
import 'package:koderz_mobile/utils/game_runner.dart';
import 'package:koderz_mobile/widgets/code_editor.dart';
import 'package:koderz_mobile/widgets/sandbox/sandbox_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

const _challenge = {
  'id': 1,
  'language': 'html',
  'difficulty': 2,
  'title': 'Say hello',
  'task': 'Write a heading.',
  'hint': 'Use h1.',
  'page_html': '',
  'starter': '<p>Hi</p>',
  'checks': [
    {'text': 'There is one h1', 'test': 'document.querySelector("h1")'},
    {'text': 'It is short', 'test': 'return true;'},
  ],
};
const _level = {
  'id': 1,
  'title': 'First flight',
  'teaches': 'Calling functions',
  'goal': 'Fly to the flower.',
  'starter': 'forward(1);\n',
  'start_x': 0,
  'start_y': 0,
  'direction': 1,
  'par': 2,
  'maps': [
    ['..2', '#~.'],
  ],
};
const _template = {
  'id': 1,
  'name': 'Clean start',
  'about': 'An almost empty page.',
  'tone': 'other',
  'html': '<h1>Hi</h1>',
  'css': '',
  'js': 'console.log(1);',
};

Future<http.Response> _answer(http.Request request) async =>
    switch ('${request.method} ${request.url.path}') {
      'GET /api/content/challenges' => jsonResponse({
        'challenges': [
          _challenge,
          {..._challenge, 'id': 2, 'language': 'css', 'title': 'Paint it'},
        ],
      }),
      'GET /api/content/challenges/1' => jsonResponse({
        'challenge': _challenge,
        'next_id': 2,
      }),
      'GET /api/content/game-levels' => jsonResponse({
        'levels': [
          _level,
          {..._level, 'id': 2, 'title': 'Corner flower'},
        ],
      }),
      'GET /api/content/templates' => jsonResponse({
        'templates': [_template],
      }),
      'PUT /api/practice/challenge-1' => jsonResponse({'message': 'ok'}),
      _ => answer(request),
    };

Finder _bar(String label) => find.byTooltip(label);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump(const Duration(milliseconds: 600));
}

/// Types [typed] at the | in [text].
String _type(String text, String typed) {
  final at = text.indexOf('|');
  final old = TextEditingValue(
    text: text.replaceFirst('|', ''),
    selection: TextSelection.collapsed(offset: at),
  );
  final result = CodeTypingHelp().formatEditUpdate(
    old,
    TextEditingValue(
      text: old.text.replaceRange(at, at, typed),
      selection: TextSelection.collapsed(offset: at + 1),
    ),
  );
  return result.text.replaceRange(
    result.selection.start,
    result.selection.start,
    '|',
  );
}

void main() {
  test('the editor helps while typing', () {
    expect(_type('f|', '('), 'f(|)');
    expect(_type('f(|)', ')'), 'f()|');
    expect(_type('don|', "'"), "don'|");
    expect(_type('x = |', '"'), 'x = "|"');
    expect(_type('|abc', '('), '(|abc');
    expect(_type('  if (a) {|}', '\n'), '  if (a) {\n      |\n  }');
    expect(_type('  a;|', '\n'), '  a;\n  |');
  });

  test('blocks are counted without comments and texts', () {
    const code = '''
// forward() in a comment
for (let i = 0; i < 3; i++) { forward(1); }
if (blocked()) left(); else right(); /* while */
const text = "pollinate()" + 'if';
''';
    expect(countBlocks(code), 6);
    expect([2, 3, 4].map((blocks) => starsFor(blocks, 2)), [3, 2, 1]);
  });

  test('code of a student cannot end our own tags', () {
    final challenge = Challenge.fromJson({..._challenge, 'language': 'js'});
    final page = buildChallengePage(challenge, 'a("</script>")', 7);
    expect(page, contains(r'a("<\/script>")'));
    expect(page, contains('runId: 7'));

    const code = WebCode(html: '<p>', css: 'p{}', js: '"</script>"');
    expect(buildPreview(code).html, contains(r'"<\/script>"'));
    expect(buildDownload('A & B', code), contains('<title>A &amp; B</title>'));
    expect(downloadName('My page!'), 'my-page-.html');
  });

  test('an error of the output points to the JavaScript line', () {
    const code = WebCode(html: '<p>\n</p>', js: 'a;\nboom();');
    final (:html, :jsStart) = buildPreview(code);
    final line = html
        .split('\n')
        .indexWhere((line) => line == 'boom();</script>');
    final message = {
      'source': 'koderz-preview',
      'level': 'error',
      'text': 'boom is not defined',
      'line': line + 1,
    };
    expect(LogLine.read(message, jsStart)?.jsLine, 2);
    expect(LogLine.read({'source': 'other'}, jsStart), isNull);
  });

  test('a tone is a WAV file', () {
    final tone = makeTone(440, 0.1);
    expect(ascii.decode(tone.sublist(0, 4)), 'RIFF');
    expect(tone.length, 44 + 2205 * 2);
  });

  testWidgets('a student can open and solve a challenge', (tester) async {
    await openApp(tester, FakeAuthService(isLoggedIn: true), server: _answer);
    await _tap(tester, _bar('Challenges'));
    expect(find.textContaining('0 of 2 solved'), findsOneWidget);
    await _tap(tester, find.text('Say hello'));
    expect(find.text('There is one h1'), findsOneWidget);

    await _tap(tester, find.text('Check my code'));
    SandboxView view() => tester.widget(find.byType(SandboxView));
    view().onMessage!({
      'source': 'koderz-checks',
      'runId': 1,
      'results': [false, true],
    });
    await tester.pump();
    expect(find.text('1 of 2 checks pass.'), findsOneWidget);

    await _tap(tester, find.text('Check my code'));
    view().onMessage!({
      'source': 'koderz-checks',
      'runId': 2,
      'results': [true, true],
    });
    await tester.pump();
    expect(find.text('Solved! Every check passes.'), findsOneWidget);
    expect(find.text('Next challenge'), findsOneWidget);
    await _tap(tester, find.text('All challenges'));
    expect(find.textContaining('1 of 2 solved'), findsOneWidget);
  });

  testWidgets('a challenge says it when the checks never finish', (
    tester,
  ) async {
    await openApp(tester, FakeAuthService(isLoggedIn: true), server: _answer);
    await _tap(tester, _bar('Challenges'));
    await _tap(tester, find.text('Say hello'));
    await _tap(tester, find.text('Check my code'));
    await tester.pump(const Duration(seconds: 4));
    expect(find.textContaining('The checks did not finish'), findsOneWidget);
  });

  testWidgets('the playground runs, saves and opens code', (tester) async {
    await openApp(tester, FakeAuthService(isLoggedIn: true), server: _answer);
    await _tap(tester, _bar('Playground'));
    CodeController editor() =>
        tester.widget<CodeEditor>(find.byType(CodeEditor)).controller;
    expect(editor().text, '<h1>Hi</h1>');

    await tester.enterText(find.byType(EditableText), '<h1>Mine</h1>');
    await _tap(tester, find.text('Run'));
    expect(
      tester.widget<SandboxView>(find.byType(SandboxView)).html,
      contains('<h1>Mine</h1>'),
    );
    tester.widget<SandboxView>(find.byType(SandboxView)).onMessage!({
      'source': 'koderz-preview',
      'level': 'log',
      'text': 'hello',
    });
    await tester.pump();
    expect(find.text('hello'), findsOneWidget);

    // Ctrl + Enter runs too, and Tab indents
    await _tap(tester, find.text('HTML'));
    await tester.showKeyboard(find.byType(EditableText));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    expect(editor().text, contains('    '));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(find.byType(SandboxView), findsOneWidget);

    await _tap(tester, find.text('Save'));
    await _tap(tester, find.text('Save').last);
    final store = await SharedPreferences.getInstance();
    expect(store.getString('koderz-projects'), contains('My project'));

    await _tap(tester, find.text('Templates and projects'));
    expect(find.text('Clean start'), findsOneWidget);
    await _tap(tester, find.text('Clean start'));
    expect(editor().text, '<h1>Hi</h1>');
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('Beeline opens the first level and keeps later ones locked', (
    tester,
  ) async {
    await openApp(tester, FakeAuthService(isLoggedIn: true), server: _answer);
    await _tap(tester, _bar('Beeline game'));
    expect(find.text('1. First flight'), findsOneWidget);
    expect(find.text('0 of 6 stars'), findsOneWidget);
    expect(find.text('1 block'), findsOneWidget);

    await _tap(tester, find.text('left()'));
    expect(find.text('2 blocks'), findsOneWidget);
    await _tap(tester, find.text('2')); // locked
    expect(find.text('1. First flight'), findsOneWidget);
  });

  test('the bee plays the steps, and can be stopped', () async {
    final sounds = <double>[];
    final garden = Garden(
      beep: (frequency, [length = 0]) => sounds.add(frequency),
    )..show(GameLevel.fromJson(_level), 0);
    var time = Duration.zero;
    Future<void> frames(int count) async {
      for (var i = 0; i < count; i++) {
        garden.tick(time += const Duration(milliseconds: 16));
        await Future<void>.delayed(Duration.zero);
      }
    }

    BeeStep step(String type, int x, [int left = 0]) =>
        BeeStep.fromJson({'type': type, 'x': x, 'y': 0, 'left': left});
    final steps = [
      step('move', 1),
      step('move', 2),
      step('pollinate', 2, 1),
      step('pollinate', 2),
    ];
    final played = garden.play(steps, garden.newRun());
    await frames(100);
    expect(await played, isTrue);
    expect(sounds, [440, 660]);

    final stopped = garden.play(steps, garden.newRun());
    await frames(5);
    garden.newRun();
    expect(await stopped, isFalse);
  });
}
