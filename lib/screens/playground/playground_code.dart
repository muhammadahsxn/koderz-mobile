/// The output page, the download file and the saved projects of the playground.
/// See pages/playground/preview.js and projects.js of the website.
library;

import 'dart:convert';

import '../../models/dashboard.dart';
import '../../models/practice.dart';
import '../../services/local_store.dart';
import '../../utils/challenge_runner.dart';

// Sends the messages of console.log() and the errors to the app.
const _consoleBridge = '''
<script>
(function () {
    function send(level, args) {
        var text = Array.prototype.map.call(args, function (value) {
            if (typeof value === "string") return value;
            try { return JSON.stringify(value); } catch (e) { return String(value); }
        }).join(" ");
        parent.postMessage({ source: "koderz-preview", level: level, text: text }, "*");
    }
    ["log", "info", "warn", "error"].forEach(function (level) {
        var original = console[level];
        console[level] = function () { send(level, arguments); original.apply(console, arguments); };
    });
    window.addEventListener("error", function (e) {
        parent.postMessage({ source: "koderz-preview", level: "error", text: e.message, line: e.lineno }, "*");
    });
})();
</script>''';

/// The page for the output, and the line on which the JavaScript starts.
({String html, int jsStart}) buildPreview(WebCode code) {
  final beforeJs =
      '''
<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
$_consoleBridge
<style>${code.css}</style>
</head>
<body>
${code.html}
<script>''';
  return (
    html: '$beforeJs${escapeScript(code.js)}</script>\n</body>\n</html>',
    jsStart: beforeJs.split('\n').length,
  );
}

/// The code as one HTML file.
String buildDownload(String name, WebCode code) =>
    '''
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>${const HtmlEscape().convert(name)}</title>
<style>
${code.css}
</style>
</head>
<body>
${code.html}
<script>
${escapeScript(code.js)}
</script>
</body>
</html>''';

String downloadName(String name) =>
    '${name.replaceAll(RegExp(r'[^\w-]+'), '-').toLowerCase()}.html';

/// One message in the console.
class LogLine {
  const LogLine(this.level, this.text, [this.jsLine = 0]);

  /// Null when the message is not from our page.
  static LogLine? read(Object? message, int jsStart) {
    if (message is! Map || message['source'] != 'koderz-preview') return null;
    final text = '${message['text']}';
    final level = '${message['level']}';
    final line = message['line'];
    return LogLine(
      const ['log', 'info', 'warn', 'error'].contains(level) ? level : 'log',
      text.length > 2000 ? text.substring(0, 2000) : text,
      line is num && line > 0 ? line.toInt() - jsStart + 1 : 0,
    );
  }

  final String level;
  final String text;

  /// The line in the JavaScript editor, or 0.
  final int jsLine;
}

class Project {
  const Project({
    required this.id,
    required this.name,
    required this.code,
    required this.updated,
  });

  Project.fromJson(Json json)
    : id = json['id'] as String,
      name = json['name'] as String,
      code = WebCode.fromJson(json),
      updated = DateTime.fromMillisecondsSinceEpoch(json['updated'] as int);

  final String id;
  final String name;
  final WebCode code;
  final DateTime updated;

  Json toJson() => {
    'id': id,
    'name': name,
    ...code.toJson(),
    'updated': updated.millisecondsSinceEpoch,
  };
}

/// Projects are kept on this device only.
class ProjectStore {
  const ProjectStore(this._store);

  static const _key = 'koderz-projects';

  final LocalStore _store;

  List<Project> all() {
    try {
      return listOf(jsonDecode(_store.read(_key) ?? '[]'), Project.fromJson);
    } catch (_) {
      return [];
    }
  }

  Project? find(String? id) =>
      all().where((project) => project.id == id).firstOrNull;

  void save(Project project) =>
      _write([project, ...all().where((item) => item.id != project.id)]);

  void delete(String id) => _write([...all().where((item) => item.id != id)]);

  void _write(List<Project> projects) => _store.write(
    _key,
    jsonEncode([for (final project in projects) project.toJson()]),
  );
}
