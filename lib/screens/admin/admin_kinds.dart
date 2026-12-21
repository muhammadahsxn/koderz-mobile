/// Describes everything that an admin can edit: the columns of the table, the
/// fields of the form, and how to test an item. admin_editor.dart builds the
/// tabs from this. The server checks everything again.
library;

import '../../models/dashboard.dart';
import '../../models/learning.dart';
import '../../models/practice.dart';
import '../../navigation.dart';
import '../../utils/challenge_runner.dart';
import '../../utils/game_runner.dart';
import '../challenges/challenge_page.dart';
import '../courses/lesson_page.dart';

enum FieldKind { text, number, code, checks }

class AdminField {
  const AdminField(
    this.name,
    this.label, {
    this.kind = FieldKind.text,
    this.lines = 1,
    this.note,
    this.placeholder,
    this.initial = '',
    this.options,
    this.show,
    this.read,
    this.maxLength,
  });

  final String name;
  final String label;
  final FieldKind kind;
  final int lines;

  /// Small text under the field.
  final String? note;
  final String? placeholder;
  final String initial;

  /// A list to choose from, as value: text.
  final Map<String, String>? options;

  /// From the value of the API to text, and back.
  final String Function(Object value)? show;
  final Object? Function(String text)? read;
  final int? maxLength;

  Object? parse(String text) {
    if (read != null) return read!(text);
    return switch (kind) {
      FieldKind.number => num.tryParse(text.trim()),
      FieldKind.code => text,
      _ => text.trim(),
    };
  }
}

class AdminColumn {
  const AdminColumn(
    this.label,
    this.value, {
    this.detail,
    this.isTag = false,
    this.isLink = false,
  });

  final String label;
  final String Function(Json item) value;

  /// A small second line.
  final String Function(Json item)? detail;
  final bool isTag;
  final bool isLink;
}

class AdminKind {
  const AdminKind({
    required this.title,
    required this.one,
    required this.path,
    required this.listKey,
    required this.columns,
    required this.fields,
    this.hasCourseFilter = false,
    this.emptyText,
    this.open,
    this.findMistake,
    this.test,
    this.deleteTitle,
    this.deleteText,
    this.deletedText,
  });

  final String title;
  final String one;
  final String path;

  /// The name of the list in the answer of the API.
  final String listKey;
  final List<AdminColumn> columns;
  final List<AdminField> fields;
  final bool hasCourseFilter;
  final String? emptyText;

  /// Shows an item to the admin as students see it.
  final void Function(Json item)? open;

  /// Checks the form before it is sent. Returns null when it is fine.
  final String? Function(Json item)? findMistake;

  /// Runs the solution and the starter code. Returns what is wrong, or ''.
  final Future<String> Function(Json item)? test;
  final String Function(Json item)? deleteTitle;
  final String Function(Json item)? deleteText;

  /// Null shows the message of the server.
  final String? deletedText;

  bool get hasOrder => fields.any((field) => field.name == 'sort_order');
}

String _courseOf(Json item) => (item['courses'] as Json?)?['title'] ?? '';

Map<String, String> _courseOptions(List<Course> courses) => {
  for (final course in courses) '${course.id}': course.title,
};

AdminKind lessonKind(List<Course> courses) => AdminKind(
  title: 'Lessons',
  one: 'lesson',
  path: '/admin/lessons',
  listKey: 'lessons',
  hasCourseFilter: true,
  emptyText: 'No lessons yet. Add one with the form.',
  columns: [
    AdminColumn('#', (item) => '${item['lesson_order']}'),
    AdminColumn('Title', (item) => item['title'], isLink: true),
    const AdminColumn('Course', _courseOf),
  ],
  fields: [
    AdminField(
      'course_id',
      'Course',
      kind: FieldKind.number,
      options: _courseOptions(courses),
    ),
    const AdminField(
      'lesson_order',
      'Order',
      kind: FieldKind.number,
      initial: '1',
      note: '1-99 Beginner, 100-199 Intermediate, 200+ Advanced',
    ),
    const AdminField('title', 'Title', maxLength: 150),
    const AdminField(
      'content',
      'Content',
      lines: 9,
      placeholder:
          'Blank line = new paragraph. ## Heading. - bullet. `code` for '
          'inline code.',
    ),
    const AdminField(
      'code_example',
      'Code example (optional)',
      kind: FieldKind.code,
      lines: 7,
    ),
  ],
  open: (item) => openPage(LessonPage(item['id'] as int)),
  findMistake: (item) {
    final order = item['lesson_order'];
    return switch (item) {
      _ when item['course_id'] == null => 'Please choose a course.',
      _ when order is! int || order < 1 => 'Order must be 1 or more.',
      _ when (item['title'] as String).length < 3 =>
        'Title must be at least 3 characters.',
      _ when (item['content'] as String).length < 10 =>
        'Content must be at least 10 characters.',
      _ => null,
    };
  },
  deleteTitle: (item) => 'Delete the lesson "${item['title']}"?',
  deleteText: (_) => 'Student progress for it will also be removed.',
  deletedText: 'Lesson deleted.',
);

AdminKind questionKind(List<Course> courses) => AdminKind(
  title: 'Quiz questions',
  one: 'question',
  path: '/admin/exercises',
  listKey: 'exercises',
  hasCourseFilter: true,
  emptyText: 'No questions yet. Add one with the form.',
  columns: [
    AdminColumn(
      'Question',
      (item) => item['question'],
      detail: (item) =>
          item['option_${(item['correct_answer'] as String).toLowerCase()}'],
    ),
    const AdminColumn('Course', _courseOf),
    AdminColumn('Answer', (item) => item['correct_answer'], isTag: true),
  ],
  fields: [
    AdminField(
      'course_id',
      'Course',
      kind: FieldKind.number,
      options: _courseOptions(courses),
    ),
    const AdminField('question', 'Question', lines: 3, maxLength: 500),
    for (final letter in ['A', 'B', 'C', 'D'])
      AdminField(
        'option_${letter.toLowerCase()}',
        'Option $letter',
        maxLength: 200,
      ),
    const AdminField(
      'correct_answer',
      'Correct answer',
      options: {'A': 'A', 'B': 'B', 'C': 'C', 'D': 'D'},
    ),
    const AdminField(
      'explanation',
      'Explanation (shown after submitting)',
      lines: 3,
      maxLength: 1000,
    ),
  ],
  findMistake: (item) => switch (item) {
    _ when (item['question'] as String).length < 5 =>
      'Question must be at least 5 characters.',
    _
        when [
          'option_a',
          'option_b',
          'option_c',
          'option_d',
        ].any((option) => item[option] == '') =>
      'Please fill in all four options.',
    _ => null,
  },
  deleteTitle: (_) => 'Delete this question?',
  deleteText: (item) => item['question'],
  deletedText: 'Question deleted.',
);

const _languages = {'html': 'HTML', 'css': 'CSS', 'js': 'JavaScript'};
const _starsAreLost = 'The stars students earned with it will also be removed.';

AdminField _order([String note = 'Lower numbers come first.']) => AdminField(
  'sort_order',
  'Order',
  kind: FieldKind.number,
  initial: '10',
  note: note,
);

final challengeKind = AdminKind(
  title: 'Code challenges',
  one: 'challenge',
  path: '/admin/content/challenges',
  listKey: 'items',
  columns: [
    AdminColumn('#', (item) => '${item['sort_order']}'),
    AdminColumn('Title', (item) => item['title'], isLink: true),
    AdminColumn('Language', (item) => _languages[item['language']] ?? ''),
    AdminColumn('Checks', (item) => '${(item['checks'] as List).length}'),
  ],
  fields: [
    const AdminField('language', 'The student writes', options: _languages),
    const AdminField(
      'difficulty',
      'Difficulty',
      kind: FieldKind.number,
      options: {
        '1': 'Easy (1 star)',
        '2': 'Medium (2 stars)',
        '3': 'Hard (3 stars)',
      },
    ),
    _order(),
    const AdminField('title', 'Title'),
    const AdminField('task', 'Task', lines: 3),
    const AdminField('hint', 'Hint (optional)', lines: 2),
    const AdminField(
      'page_html',
      'The page (CSS and JavaScript challenges)',
      kind: FieldKind.code,
      lines: 6,
      note:
          "The HTML that the student's code works on. Leave empty for HTML "
          'challenges.',
    ),
    const AdminField(
      'starter',
      'Starter code (optional)',
      kind: FieldKind.code,
      lines: 6,
    ),
    const AdminField(
      'solution',
      'Solution',
      kind: FieldKind.code,
      lines: 6,
      note: 'Only admins see this. It is used to test the checks.',
    ),
    const AdminField(
      'checks',
      'Checks',
      kind: FieldKind.checks,
      note:
          'A test is JavaScript that is true when the student got it right, '
          'like: document.querySelectorAll("h1").length === 1',
    ),
  ],
  open: (item) => openPage(ChallengePage(item['id'] as int)),
  test: (item) async {
    final challenge = Challenge.fromJson(item);
    final solved = await runChecks(challenge, item['solution'] as String);
    final failed = [
      for (final (index, check) in challenge.checks.indexed)
        if (!solved[index]) check.text,
    ];
    if (failed.isNotEmpty) {
      return 'The solution does not pass: ${failed.join('; ')}.';
    }
    final started = await runChecks(challenge, challenge.starter);
    return started.contains(false)
        ? ''
        : 'The starter code already passes every check.';
  },
  deleteText: (_) => _starsAreLost,
);

final levelKind = AdminKind(
  title: 'Beeline levels',
  one: 'level',
  path: '/admin/content/game-levels',
  listKey: 'items',
  columns: [
    AdminColumn('#', (item) => '${item['sort_order']}'),
    AdminColumn('Title', (item) => item['title'], isLink: true),
    AdminColumn('Teaches', (item) => item['teaches']),
    AdminColumn('Gardens', (item) => '${(item['maps'] as List).length}'),
  ],
  fields: [
    const AdminField('title', 'Title'),
    const AdminField('teaches', 'Teaches', note: 'For example: for loops'),
    const AdminField('goal', 'Goal', lines: 3),
    _order(),
    AdminField(
      'maps',
      'Gardens',
      kind: FieldKind.code,
      lines: 6,
      note:
          '. grass, # hedge, ~ pond, 1-9 a flower that needs that many '
          'pollinate(). Put an empty line between gardens. The program must '
          'work in all of them.',
      show: (maps) =>
          (maps as List).map((map) => (map as List).join('\n')).join('\n\n'),
      read: (text) => [
        for (final map in text.trim().split(RegExp(r'\n\s*\n')))
          [for (final row in map.split('\n')) row.trim()],
      ],
    ),
    const AdminField(
      'start_x',
      'Start column (0 is the left one)',
      kind: FieldKind.number,
      initial: '0',
    ),
    const AdminField(
      'start_y',
      'Start row (0 is the top one)',
      kind: FieldKind.number,
      initial: '0',
    ),
    const AdminField(
      'direction',
      'The bee looks',
      kind: FieldKind.number,
      initial: '1',
      options: {'0': 'Up', '1': 'Right', '2': 'Down', '3': 'Left'},
    ),
    const AdminField(
      'par',
      'Blocks for three stars',
      kind: FieldKind.number,
      initial: '5',
    ),
    const AdminField(
      'starter',
      'Starter code (optional)',
      kind: FieldKind.code,
      lines: 6,
    ),
    const AdminField(
      'solution',
      'Solution',
      kind: FieldKind.code,
      lines: 6,
      note: 'Only admins see this. It is used to test the level.',
    ),
  ],
  open: (_) => openTab(AppTab.play),
  test: (item) async {
    final level = GameLevel.fromJson(item);
    final solution = item['solution'] as String;
    final (:results, :error) = await runProgram(solution, level);
    if (error != null) return error;
    final lost = results.indexWhere((result) => !result.won);
    if (lost >= 0) {
      return 'The solution does not work in garden ${lost + 1}: '
          '${results[lost].message}';
    }
    final blocks = countBlocks(solution);
    if (blocks > level.par) {
      return 'The solution uses $blocks blocks, but three stars needs '
          '${level.par} or fewer.';
    }
    final started = await runProgram(level.starter, level);
    return started.error == null && started.results.every((run) => run.won)
        ? 'The starter code already solves this level.'
        : '';
  },
  deleteText: (_) => _starsAreLost,
);

final templateKind = AdminKind(
  title: 'Playground templates',
  one: 'template',
  path: '/admin/content/templates',
  listKey: 'items',
  columns: [
    AdminColumn('#', (item) => '${item['sort_order']}'),
    AdminColumn('Name', (item) => item['name'], isLink: true),
    AdminColumn('Description', (item) => item['about']),
  ],
  fields: [
    const AdminField('name', 'Name'),
    const AdminField('about', 'Description', lines: 2),
    const AdminField(
      'tone',
      'Card color',
      options: {
        'html': 'Pink',
        'css': 'Lavender',
        'javascript': 'Peach',
        'other': 'Mint',
      },
    ),
    _order('The first template is what new visitors see in the playground.'),
    const AdminField('html', 'HTML', kind: FieldKind.code, lines: 6),
    const AdminField('css', 'CSS', kind: FieldKind.code, lines: 6),
    const AdminField('js', 'JavaScript', kind: FieldKind.code, lines: 6),
  ],
  open: (_) => openTab(AppTab.playground),
);
