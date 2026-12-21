/// Challenges, game levels and playground templates, as the API sends them.
library;

import '../config/tones.dart';
import '../utils/highlight.dart';
import 'dashboard.dart';

const difficulties = {1: 'Easy', 2: 'Medium', 3: 'Hard'};

extension CodeLanguageInfo on CodeLanguage {
  String get label => switch (this) {
    CodeLanguage.html => 'HTML',
    CodeLanguage.css => 'CSS',
    CodeLanguage.js => 'JavaScript',
  };

  /// The slug of the course in this language.
  String get slug => switch (this) {
    CodeLanguage.js => 'javascript',
    _ => name,
  };

  Tone get tone => Tone.of(slug);
}

class ChallengeCheck {
  const ChallengeCheck(this.text, this.test);

  ChallengeCheck.fromJson(Json json)
    : this(json['text'] as String, json['test'] as String);

  final String text;

  /// JavaScript that is true when the student got it right.
  final String test;
}

/// The list only has the first four fields; the rest is empty there.
class Challenge {
  Challenge.fromJson(Json json)
    : id = json['id'] as int? ?? 0,
      language = CodeLanguage.values.byName(json['language'] as String),
      difficulty = json['difficulty'] as int,
      title = json['title'] as String,
      task = json['task'] as String? ?? '',
      hint = json['hint'] as String? ?? '',
      pageHtml = json['page_html'] as String? ?? '',
      starter = json['starter'] as String? ?? '',
      checks = listOf(json['checks'], ChallengeCheck.fromJson);

  final int id;
  final CodeLanguage language;
  final int difficulty;
  final String title;
  final String task;
  final String hint;
  final String pageHtml;
  final String starter;
  final List<ChallengeCheck> checks;
}

class GameLevel {
  GameLevel.fromJson(Json json)
    : id = json['id'] as int? ?? 0,
      title = json['title'] as String,
      teaches = json['teaches'] as String? ?? '',
      goal = json['goal'] as String,
      starter = json['starter'] as String? ?? '',
      startX = json['start_x'] as int,
      startY = json['start_y'] as int,
      direction = json['direction'] as int,
      par = json['par'] as int,
      maps = [
        for (final map in json['maps'] as List) (map as List).cast<String>(),
      ];

  final int id;
  final String title;
  final String teaches;
  final String goal;
  final String starter;
  final int startX;
  final int startY;

  /// 0 up, 1 right, 2 down, 3 left.
  final int direction;

  /// The most blocks for three stars.
  final int par;

  /// The gardens, each a list of rows.
  final List<List<String>> maps;
}

/// The code of the three editors.
class WebCode {
  const WebCode({this.html = '', this.css = '', this.js = ''});

  WebCode.fromJson(Json json)
    : html = json['html'] as String? ?? '',
      css = json['css'] as String? ?? '',
      js = json['js'] as String? ?? '';

  final String html;
  final String css;
  final String js;

  bool get isEmpty => '$html$css$js'.trim().isEmpty;

  Json toJson() => {'html': html, 'css': css, 'js': js};

  @override
  bool operator ==(Object other) =>
      other is WebCode &&
      other.html == html &&
      other.css == css &&
      other.js == js;

  @override
  int get hashCode => Object.hash(html, css, js);
}

class PlaygroundTemplate {
  PlaygroundTemplate.fromJson(Json json)
    : name = json['name'] as String,
      about = json['about'] as String? ?? '',
      tone = Tone.of(json['tone'] as String),
      code = WebCode.fromJson(json);

  final String name;
  final String about;
  final Tone tone;
  final WebCode code;
}
