/// Colours HTML, CSS and JavaScript, with the same rules and colours as the
/// website (features/code-editor.js and css/components/editor.css).
library;

import 'package:flutter/painting.dart';

enum CodeLanguage { html, css, js }

const _tag = Color(0xFFBDF0DA);
const _attribute = Color(0xFFFCDEB8);
const _string = Color(0xFFF5C8C9);
const _keyword = Color(0xFFCDC6FF);
const _number = Color(0xFFFFD27A);
const _comment = Color(0xFFA79FB8);

const _jsWords =
    'const|let|var|function|return|if|else|for|while|do|break|continue|switch|case|default|new|class|extends|this|typeof|instanceof|of|in|try|catch|finally|throw|async|await|true|false|null|undefined';

/// For each language: colour and pattern. The first pattern that matches wins.
const _rules = {
  CodeLanguage.js: [
    (_comment, r'//[^\n]*|/\*[\s\S]*?(?:\*/|$)'),
    (
      _string,
      r'''"(?:\\.|[^"\\\n])*"?|'(?:\\.|[^'\\\n])*'?|`(?:\\[\s\S]|[^`\\])*`?''',
    ),
    (_keyword, '\\b(?:$_jsWords)\\b'),
    (_number, r'\b\d+(?:\.\d+)?\b'),
    (_tag, r'\b[A-Za-z_$][\w$]*(?=\s*\()'),
  ],
  CodeLanguage.css: [
    (_comment, r'/\*[\s\S]*?(?:\*/|$)'),
    (_string, r'''"[^"\n]*"?|'[^'\n]*'?'''),
    (_keyword, r'@[\w-]+'),
    (_attribute, r'[\w-]+(?=\s*:[^:{}]*[;}])'),
    (
      _number,
      r'#[\da-fA-F]{3,8}\b|-?\b\d+(?:\.\d+)?(?:px|rem|em|%|vh|vw|fr|s|ms|deg)?',
    ),
    (_tag, r'[.#]?[A-Za-z][\w-]*(?=[^{};]*\{)'),
  ],
  CodeLanguage.html: [
    (_comment, r'<!--[\s\S]*?(?:-->|$)'),
    (_tag, r'</?[A-Za-z][\w-]*|<!DOCTYPE|/?>'),
    (_string, r'"[^"<>]*"'),
    (_attribute, r'\b[\w-]+(?==")'),
  ],
};

final _patterns = {
  for (final MapEntry(:key, :value) in _rules.entries)
    key: RegExp(value.map((rule) => '(${rule.$2})').join('|')),
};

List<TextSpan> highlight(String code, CodeLanguage language) {
  final rules = _rules[language]!;
  final spans = <TextSpan>[];
  var last = 0;
  for (final match in _patterns[language]!.allMatches(code)) {
    if (match.end == match.start) continue;
    if (match.start > last) {
      spans.add(TextSpan(text: code.substring(last, match.start)));
    }
    final rule = [
      for (var i = 0; i < rules.length; i++)
        if (match.group(i + 1) != null) rules[i],
    ].first;
    spans.add(
      TextSpan(
        text: match.group(0),
        style: TextStyle(color: rule.$1),
      ),
    );
    last = match.end;
  }
  if (last < code.length) spans.add(TextSpan(text: code.substring(last)));
  return spans;
}
