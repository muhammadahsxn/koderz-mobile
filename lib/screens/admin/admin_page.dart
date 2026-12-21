/// For admins: everything students learn from, and who signed up. Like
/// admin.html of the website.
///
/// The app only shows this page to admins, but the real protection is on the
/// server: every /api/admin address checks the role.
library;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../models/dashboard.dart';
import '../../models/learning.dart';
import '../../navigation.dart';
import '../../services/api_client.dart';
import '../../services/learning_service.dart';
import '../../state/auth_controller.dart';
import '../../utils/format.dart';
import '../../widgets/app_page.dart';
import '../../widgets/cards.dart';
import '../../widgets/form.dart';
import '../../widgets/page_loader.dart';
import '../../widgets/skeleton.dart';
import 'admin_editor.dart';
import 'admin_kinds.dart';
import 'admin_table.dart';

enum _Section {
  overview('Overview'),
  users('Users'),
  lessons('Lessons'),
  questions('Quiz questions'),
  challenges('Challenges'),
  levels('Game levels'),
  templates('Templates');

  const _Section(this.label);

  final String label;
}

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  late final ApiClient _api = context.read<AuthController>().api;
  late final Future<List<Course>> _courses = LearningService(_api).courses();

  _Section _section = _Section.overview;

  /// A section is built when it is first opened, and then keeps what was typed.
  final _opened = {_Section.overview};

  /// Counts up after every change, so that the numbers are loaded again.
  int _changes = 0;

  @override
  Widget build(BuildContext context) => AppPage(
    active: AppTab.admin,
    children: [
      const PageHead(
        'Admin',
        text:
            'Manage everything students learn from, and see who has signed up.',
      ),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final section in _Section.values)
            Pill(
              label: section.label,
              isActive: section == _section,
              onTap: () => setState(() {
                _section = section;
                _opened.add(section);
              }),
            ),
        ],
      ),
      const SizedBox(height: 24),
      for (final section in _Section.values)
        if (_opened.contains(section))
          Visibility(
            key: ValueKey(section),
            visible: section == _section,
            maintainState: true,
            child: _build(section),
          ),
    ],
  );

  Widget _build(_Section section) => switch (section) {
    _Section.overview => _Overview(key: ValueKey(_changes)),
    _Section.users => const _Users(),
    _Section.lessons => _withCourses(lessonKind),
    _Section.questions => _withCourses(questionKind),
    _Section.challenges => _editor(challengeKind),
    _Section.levels => _editor(levelKind),
    _Section.templates => _editor(templateKind),
  };

  Widget _editor(AdminKind kind, [List<Course> courses = const []]) =>
      AdminEditor(
        kind,
        courses: courses,
        onChanged: () => setState(() => _changes++),
      );

  Widget _withCourses(AdminKind Function(List<Course> courses) kind) =>
      FutureBuilder(
        future: _courses,
        builder: (context, snapshot) {
          if (snapshot.hasError) return ErrorAlert('${snapshot.error}');
          final courses = snapshot.data;
          return courses == null
              ? const Panel(child: RowsSkeleton())
              : _editor(kind(courses), courses);
        },
      );
}

class _Overview extends StatelessWidget {
  const _Overview({super.key});

  @override
  Widget build(BuildContext context) => PageLoader(
    load: () async =>
        (await context.read<AuthController>().api.get('/admin/stats'))['stats']
            as Json,
    skeleton: const ListSkeleton(cards: 4, cardHeight: 96),
    builder: (context, stats, _) => TwoColumns(
      children: [
        for (final (label, key) in const [
          ('Registered users', 'users'),
          ('Lessons', 'lessons'),
          ('Quiz questions', 'exercises'),
          ('Courses', 'courses'),
          ('Challenges', 'challenges'),
          ('Game levels', 'game_levels'),
          ('Templates', 'templates'),
          ('Lesson completions', 'lesson_completions'),
          ('Quiz attempts', 'quiz_attempts'),
        ])
          StatTile(value: '${stats[key] ?? '–'}', label: label),
      ],
    ),
  );
}

class _Users extends StatelessWidget {
  const _Users();

  @override
  Widget build(BuildContext context) => Panel(
    child: PageLoader(
      load: () async =>
          ((await context.read<AuthController>().api.get(
                    '/admin/users',
                  ))['users']
                  as List)
              .cast<Json>(),
      skeleton: const RowsSkeleton(),
      builder: (context, users, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PanelTitle(
            'Registered users',
            end: Text(
              '${users.length} total',
              style: const TextStyle(color: AppColors.muted),
            ),
          ),
          AdminTable(
            head: const [
              'Name',
              'Email',
              'Role',
              'Lessons done',
              'Quizzes',
              'Avg score',
              'Joined',
            ],
            rows: [
              for (final user in users)
                [
                  Text(
                    '${user['full_name'] ?? ''}'.isEmpty
                        ? '—'
                        : '${user['full_name']}',
                    style: TextStyle(
                      fontFamily: fontOf(FontWeight.w700),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text('${user['email']}'),
                  Tag(
                    '${user['role']}',
                    background: user['role'] == 'admin'
                        ? AppColors.lavender
                        : AppColors.sand,
                  ),
                  Text('${user['lessons_completed']}'),
                  Text('${user['quiz_attempts']}'),
                  Text(
                    user['average_score'] == null
                        ? '—'
                        : '${user['average_score']}%',
                  ),
                  Text(formatDate(DateTime.parse('${user['created_at']}'))),
                ],
            ],
          ),
        ],
      ),
    ),
  );
}
