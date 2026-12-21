/// Builds the page that shows a challenge and runs its checks. Must stay the
/// same as features/challenge-runner.js of the website.
///
/// A check is one JavaScript expression, or several lines that end in "return".
/// It passes when the result is true. Everything runs in the locked sandbox.
library;

import 'dart:convert';

import '../models/practice.dart';
import '../widgets/sandbox/sandbox_view.dart';
import 'highlight.dart';

/// With [runId] the page also runs the checks, and sends the results back.
String buildChallengePage(Challenge challenge, String code, [int? runId]) {
  final language = challenge.language;
  final html = language == CodeLanguage.html ? code : challenge.pageHtml;
  final css = language == CodeLanguage.css ? _escapeEnd(code, 'style') : '';
  final js = language == CodeLanguage.js ? _escapeEnd(code, 'script') : '';
  final tests = jsonEncode([for (final check in challenge.checks) check.test])
      .replaceAll('<', r'\u003c');

  // The checks are in the head, so broken student HTML can't swallow them.
  final checks = runId == null
      ? ''
      : '''
<script>
addEventListener("error", event => { window.koderzError ??= event.message; });
addEventListener("load", function run(event, tries = 40) {
    // A new frame can be loaded before it has a size, and then every element measures 0
    if (!document.documentElement.offsetWidth && tries) return setTimeout(run, 25, event, tries - 1);
    const prepare = test => {
        try { return new Function("return (" + test + "\\n);"); } catch { return new Function(test); }
    };
    const results = $tests.map(test => {
        try { return Boolean(prepare(test)()); } catch (error) { return false; }
    });
    parent.postMessage({ source: "koderz-checks", runId: $runId, results, error: window.koderzError }, "*");
});
</script>''';

  return '<!DOCTYPE html><html lang="en"><head><meta charset="UTF-8">$checks\n'
      '<style>body { font-family: Arial, sans-serif; padding: 16px; color: #14121a; }</style>\n'
      '</head><body>$html<style>$css</style>'
      '${js.isEmpty ? '' : '<script>$js</script>'}</body></html>';
}

/// Keeps a "</script>" inside the code of a student from ending our own tag.
String _escapeEnd(String code, String tag) => code.replaceAllMapped(
  RegExp('</$tag', caseSensitive: false),
  (_) => '<\\/$tag',
);

String escapeScript(String js) => _escapeEnd(js, 'script');

/// What the checks found.
class CheckResults {
  const CheckResults(this.passed, [this.error]);

  /// Reads a message of the page. Null when it is not from run [runId].
  static CheckResults? read(Object? message, Challenge challenge, int runId) {
    if (message is! Map ||
        message['source'] != 'koderz-checks' ||
        message['runId'] != runId) {
      return null;
    }
    final results = message['results'];
    return CheckResults([
      for (var i = 0; i < challenge.checks.length; i++)
        results is List && i < results.length && results[i] == true,
    ], message['error']?.toString());
  }

  /// True or false for each check.
  final List<bool> passed;
  final String? error;

  bool get isSolved => !passed.contains(false);
}

/// Runs the checks out of sight, for the admin page.
Future<List<bool>> runChecks(Challenge challenge, String code) async {
  final message = await runInSandbox(buildChallengePage(challenge, code, 1));
  return CheckResults.read(message, challenge, 1)?.passed ??
      List.filled(challenge.checks.length, false);
}
