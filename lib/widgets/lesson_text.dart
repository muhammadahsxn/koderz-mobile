/// Shows the plain text of a lesson. The format, as in ui/lesson-text.js of the
/// website:
///   blank line -> new paragraph      "## Title" -> sub-heading
///   "- item"   -> bullet list        `code`     -> inline code
library;

import 'package:material_ui/material_ui.dart';

import '../config/theme.dart';

enum LessonBlockKind { heading, bullet, paragraph }

typedef LessonBlock = ({LessonBlockKind kind, String text});

List<LessonBlock> parseLessonText(String text) {
  final blocks = <LessonBlock>[];
  final paragraph = <String>[];
  void endParagraph() {
    if (paragraph.isNotEmpty) {
      blocks.add((kind: LessonBlockKind.paragraph, text: paragraph.join(' ')));
    }
    paragraph.clear();
  }

  for (final raw in text.replaceAll('\r\n', '\n').split('\n')) {
    final line = raw.trim();
    if (line.isEmpty) {
      endParagraph();
    } else if (line.startsWith('## ')) {
      endParagraph();
      blocks.add((kind: LessonBlockKind.heading, text: line.substring(3)));
    } else if (line.startsWith('- ')) {
      endParagraph();
      blocks.add((kind: LessonBlockKind.bullet, text: line.substring(2)));
    } else {
      paragraph.add(line);
    }
  }
  endParagraph();
  return blocks;
}

class LessonText extends StatelessWidget {
  const LessonText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    const body = TextStyle(color: AppColors.text, fontSize: 17, height: 1.7);
    final blocks = parseLessonText(text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, block) in blocks.indexed)
          switch (block.kind) {
            LessonBlockKind.heading => Padding(
              padding: EdgeInsets.only(top: index == 0 ? 0 : 12, bottom: 10),
              child: Semantics(
                header: true,
                child: Text.rich(
                  _inline(block.text, 23),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
            ),
            LessonBlockKind.paragraph => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text.rich(_inline(block.text, 17), style: body),
            ),
            LessonBlockKind.bullet => Padding(
              padding: EdgeInsets.only(
                left: 6,
                bottom:
                    index + 1 < blocks.length &&
                        blocks[index + 1].kind == LessonBlockKind.bullet
                    ? 6
                    : 18,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  const Text('•', style: body),
                  Expanded(
                    child: Text.rich(_inline(block.text, 17), style: body),
                  ),
                ],
              ),
            ),
          },
      ],
    );
  }

  static final _code = RegExp('`([^`]+)`');

  TextSpan _inline(String text, double size) {
    final spans = <InlineSpan>[];
    var last = 0;
    for (final match in _code.allMatches(text)) {
      spans.add(TextSpan(text: text.substring(last, match.start)));
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
            decoration: BoxDecoration(
              color: AppColors.sand,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              match.group(1)!,
              style: codeStyle(
                size: size * 0.88,
                height: 1.5,
                color: AppColors.ink,
              ),
            ),
          ),
        ),
      );
      last = match.end;
    }
    spans.add(TextSpan(text: text.substring(last)));
    return TextSpan(children: spans);
  }
}
