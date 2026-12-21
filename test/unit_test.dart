/// The parts without a screen: form rules, start-up settings and API errors.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:koderz_mobile/config/app_config.dart';
import 'package:koderz_mobile/models/profile.dart';
import 'package:koderz_mobile/services/api_client.dart';
import 'package:koderz_mobile/utils/highlight.dart';
import 'package:koderz_mobile/utils/picture.dart';
import 'package:koderz_mobile/utils/rewards.dart';
import 'package:koderz_mobile/utils/validators.dart';
import 'package:koderz_mobile/models/dashboard.dart';
import 'package:koderz_mobile/widgets/lesson_text.dart';
import 'package:image/image.dart' as img;

import 'dart:convert';
import 'dart:typed_data';

import 'helpers.dart';

void main() {
  test('form rules match the website', () {
    expect(checkFullName(' A '), isNotNull);
    expect(checkFullName('Al'), isNull);
    expect(checkEmail('sara@example'), isNotNull);
    expect(checkEmail(' sara@example.com '), isNull);
    expect(checkPassword('abc123'), contains('8 characters'));
    expect(checkPassword('abcdefgh'), contains('one number'));
    expect(checkPassword('12345678'), contains('one letter'));
    expect(checkPassword('abcdefg1'), isNull);
  });

  test('rewards count like the website', () async {
    final request = http.Request(
      'GET',
      Uri.parse('http://server/api/dashboard'),
    );
    final json = jsonDecode((await answer(request)).body) as Json;
    final rewards = Rewards.from(
      Dashboard.fromJson(json),
      // Level 9 was deleted by an admin, so its stars don't count.
      {'game-1': 3, 'challenge-1': 2, 'game-9': 3},
      [DateTime.now().subtract(const Duration(days: 1))],
    );
    // 1 lesson (10), a quiz of 80% (40) and 5 stars (25)
    expect(rewards.xp, 75);
    expect(rewards.level, 2);
    expect(rewards.nextLevelAt, 200);
    expect(rewards.levelProgress, 17);
    expect(rewards.streak, 2);
    expect(rewards.levels, 1);
    expect(
      [
        for (final badge in rewards.badges)
          if (badge.isEarned) badge.name,
      ],
      ['First steps'],
    );
  });

  test('a streak survives until the end of the next day', () {
    final now = DateTime(2026, 12, 20, 9);
    expect(countStreak([], now), 0);
    expect(
      countStreak([DateTime(2026, 12, 19), DateTime(2026, 12, 18)], now),
      2,
    );
    expect(countStreak([DateTime(2026, 12, 18)], now), 0);
  });

  test('lesson text is split like on the website', () {
    final blocks = parseLessonText('One\r\ntwo\n\n## Title\n- a\n- b\nend');
    expect(
      [for (final block in blocks) '${block.kind.name}: ${block.text}'],
      [
        'paragraph: One two',
        'heading: Title',
        'bullet: a',
        'bullet: b',
        'paragraph: end',
      ],
    );
  });

  test('highlighting never changes the code', () {
    const code = {
      CodeLanguage.html: '<!-- x --><a href="#">Hi</a>\n',
      CodeLanguage.css: '/* x */ .a:hover { color: #fff; width: 10px }',
      CodeLanguage.js: 'const a = "x"; // note\nif (a) { run(`${1}`); }',
    };
    code.forEach((language, text) {
      final spans = highlight(text, language);
      expect(spans.map((span) => span.text).join(), text);
      expect(spans.length, greaterThan(3));
    });
  });

  test('a profile picture becomes a small square JPEG', () async {
    final photo = img.encodePng(img.Image(width: 900, height: 500));
    final result = img.decodeJpg((await makeProfilePicture(photo))!)!;
    expect((result.width, result.height), (400, 400));
    expect(await makeProfilePicture(Uint8List.fromList([1, 2, 3])), isNull);
  });

  test('a profile without a name shows the email', () {
    final profile = Profile.fromJson({'full_name': '', 'email': 'a@b.co'});
    expect(profile.displayName, 'a@b.co');
    expect(profile.initial, 'A');
    expect(profile.isAdmin, isFalse);
  });

  group('loadSupabaseSettings', () {
    Future<SupabaseSettings> load(MockClientHandler server) =>
        AppConfig.loadSupabaseSettings(MockClient(server));

    test('reads the public settings from the server', () async {
      final settings = await load(
        (_) async => jsonResponse({
          'supabaseUrl': 'https://x.example',
          'supabasePublishableKey': 'public',
        }),
      );
      expect(settings.url, 'https://x.example');
      expect(settings.publishableKey, 'public');
    });

    test('explains a server that is off or not set up', () async {
      await expectLater(
        load((_) async => throw http.ClientException('offline')),
        throwsA(isA<ConfigException>()),
      );
      await expectLater(
        load((_) async => jsonResponse({})),
        throwsA(isA<ConfigException>()),
      );
    });
  });

  group('ApiClient', () {
    ApiClient client(http.Response response) => ApiClient(
      baseUrl: 'http://server',
      getToken: () async => null,
      onUnauthorized: (_) async {},
      httpClient: MockClient((_) async => response),
    );

    test('passes on the message and status of the server', () async {
      await expectLater(
        client(jsonResponse({'message': 'Lesson not found.'}, 404)).get('/x'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.message, 'message', 'Lesson not found.')
              .having((e) => e.status, 'status', 404),
        ),
      );
    });

    test('copes with an error page that is not JSON', () async {
      await expectLater(
        client(http.Response('<html>', 502)).get('/x'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Request failed (502).',
          ),
        ),
      );
    });
  });
}
