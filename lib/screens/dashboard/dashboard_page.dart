/// The student's overview, like dashboard.html of the website.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../config/tones.dart';
import '../../models/dashboard.dart';
import '../../models/profile.dart';
import '../../navigation.dart';
import '../../state/auth_controller.dart';
import '../../utils/format.dart';
import '../../utils/rewards.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_page.dart';
import '../../widgets/cards.dart';
import '../../widgets/page_loader.dart';
import '../../widgets/quiz_results.dart';
import '../../widgets/skeleton.dart';
import '../certificate_page.dart';
import '../courses/lesson_page.dart';
import 'dashboard_rail.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  Future<(Dashboard, Rewards)> _load(AuthController auth) async {
    final (json, _) = await (auth.api.get('/dashboard'), auth.practice.load())
        .wait
        .onError<ParallelWaitError<dynamic, dynamic>>(
          // The stars never fail, so this is the error of the dashboard itself.
          (error, _) =>
              throw (error.errors as (AsyncError?, AsyncError?)).$1!.error,
        );
    final data = Dashboard.fromJson(json);
    return (data, Rewards.from(data, auth.practice.stars, auth.practice.times));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthController>();
    final profile = context.select((AuthController c) => c.profile);
    final name = profile?.fullName.trim().split(RegExp(r'\s+')).first ?? '';

    return AppPage(
      active: AppTab.home,
      children: [
        PageHead('Keep building,\n${name.isEmpty ? 'friend' : name}'),
        PageLoader(
          load: () => _load(auth),
          skeleton: const _DashboardSkeleton(),
          builder: (context, loaded, _) {
            final (data, rewards) = loaded;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _UpNext(data),
                const SectionTitle('Your progress'),
                TwoColumns(
                  children: [
                    StatTile(
                      value: '${data.completedLessons}/${data.totalLessons}',
                      label: 'lessons done',
                    ),
                    StatTile(
                      value: '${data.overallProgress}%',
                      label: 'of all courses',
                    ),
                    StatTile(
                      value: '${data.quizAttempts}',
                      label: 'quizzes taken',
                    ),
                    StatTile(
                      value: data.quizAttempts > 0
                          ? '${data.averageScore}%'
                          : '–',
                      label: 'average score',
                    ),
                  ],
                ),
                const SectionTitle('Practice'),
                ..._practice(context, rewards),
                const SectionTitle('Badges', top: 20),
                for (final badge in rewards.badges) _BadgeItem(badge),
                const SectionTitle('Recent quiz results', top: 22),
                _recentQuizzes(data.recentQuizzes),
                const SizedBox(height: 28),
                DashboardRail(
                  data: data,
                  rewards: rewards,
                  practiceTimes: auth.practice.times,
                  profile: profile ?? const Profile(fullName: '', email: ''),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  List<Widget> _practice(BuildContext context, Rewards rewards) {
    String label(int done, int total, String word) =>
        total > 0 ? '$done of $total $word' : '$done $word';
    final title = Theme.of(context).textTheme.titleLarge;
    return [
      ToneCard(
        tone: Tone.javascript,
        minHeight: 170,
        progress: percentOf(rewards.levels, rewards.levelTotal),
        top: [
          const RoundIcon('play'),
          Text(label(rewards.levels, rewards.levelTotal, 'levels')),
          Tag(
            '${rewards.gameStars} stars',
            background: AppColors.white,
            color: AppColors.success,
          ),
        ],
        bottom: [Text('Beeline game', style: title)],
        onTap: () => openTab(AppTab.play),
      ),
      const SizedBox(height: 12),
      ToneCard(
        tone: Tone.css,
        minHeight: 170,
        progress: percentOf(rewards.challenges, rewards.challengeTotal),
        top: [
          const RoundIcon('challenges'),
          Text(label(rewards.challenges, rewards.challengeTotal, 'solved')),
        ],
        bottom: [Text('Code challenges', style: title)],
        onTap: () => openTab(AppTab.challenges),
      ),
    ];
  }

  Widget _recentQuizzes(List<QuizAttempt> quizzes) => Panel(
    child: quizzes.isEmpty
        ? ResultRow(
            title: '',
            subtitle: 'No quizzes yet. Your scores will show up here.',
            isFirst: true,
            trailing: AppButton(
              'Take a quiz',
              kind: ButtonKind.outline,
              small: true,
              onPressed: () => openTab(AppTab.quizzes),
            ),
          )
        : QuizResults(quizzes),
  );
}

/// The next lessons, for all courses or one of them.
class _UpNext extends StatefulWidget {
  const _UpNext(this.data);

  final Dashboard data;

  @override
  State<_UpNext> createState() => _UpNextState();
}

class _UpNextState extends State<_UpNext> {
  int? _courseId;

  /// One course: its next four lessons.
  /// All courses: the lesson to continue with, then one from each other course.
  List<(CourseProgress, UpcomingLesson)> _pick() {
    final data = widget.data;
    final courses = _courseId == null
        ? [
            ...data.courses.where((c) => c.id == data.currentCourseId),
            ...data.courses.where((c) => c.id != data.currentCourseId),
          ]
        : data.courses.where((c) => c.id == _courseId).toList();
    return [
      for (var round = 0; round < 4; round++)
        for (final course in courses)
          if (round < course.upcoming.length) (course, course.upcoming[round]),
    ].take(4).toList();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final title = Theme.of(context).textTheme.titleLarge;
    final lessons = _pick();
    final hasLessons = data.totalLessons > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            Pill(
              label: 'All',
              icon: 'all',
              isActive: _courseId == null,
              onTap: () => setState(() => _courseId = null),
            ),
            for (final course in data.courses)
              Pill(
                label: course.title,
                icon: courseIcon(course.slug),
                isActive: _courseId == course.id,
                onTap: () => setState(() => _courseId = course.id),
              ),
          ],
        ),
        const SectionTitle('Up next', top: 24),
        if (lessons.isEmpty)
          ToneCard(
            tone: Tone.other,
            top: const [RoundIcon('check')],
            bottom: [
              Text(
                hasLessons
                    ? 'All lessons done. Try a quiz next'
                    : 'No lessons yet. Try the playground',
                style: title,
              ),
            ],
            onTap: () =>
                openTab(hasLessons ? AppTab.quizzes : AppTab.playground),
          ),
        for (final (index, (course, lesson)) in lessons.indexed) ...[
          if (index > 0) const SizedBox(height: 12),
          ToneCard(
            tone: Tone.of(course.slug),
            top: [
              RoundIcon(courseIcon(course.slug)),
              Text(course.title),
              if (lesson.id == data.currentLessonId)
                CardBadge(
                  data.completedLessons > 0 ? 'Continue' : 'Start here',
                ),
            ],
            bottom: [
              Text(lesson.title, style: title),
              Text(
                'Lesson ${lesson.number} of ${course.lessonCount}',
                style: const TextStyle(color: AppColors.ink, fontSize: 14),
              ),
            ],
            onTap: () => openPage(LessonPage(lesson.id)),
          ),
        ],
      ],
    );
  }
}

class _BadgeItem extends StatelessWidget {
  const _BadgeItem(this.badge);

  final RewardBadge badge;

  @override
  Widget build(BuildContext context) {
    final courseId = badge.certificateCourseId;
    final color = badge.isEarned ? AppColors.ink : AppColors.muted;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: badge.isEarned ? badge.tone.color : AppColors.sand,
        borderRadius: BorderRadius.circular(AppRadius.normal),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          hoverColor: badge.tone.deep,
          onTap: courseId == null
              ? null
              : () => openPage(CertificatePage(courseId)),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              spacing: 12,
              children: [
                RoundIcon(
                  badge.icon,
                  color: badge.isEarned
                      ? AppColors.ink
                      : const Color(0xFF8D848C),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        badge.name,
                        style: TextStyle(
                          color: color,
                          fontSize: 15,
                          fontFamily: fontOf(FontWeight.w600),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        badge.isEarned && courseId == null
                            ? 'Earned'
                            : badge.about,
                        style: TextStyle(color: color, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) => const Skeleton(
    children: [
      Bone(0.9, height: 48),
      Bone(0.5, height: 48),
      SizedBox(height: 20),
      BoneCard(),
      BoneCard(),
      BoneCard(),
      BoneCard(),
      BoneCard(height: 90),
      BoneCard(height: 90),
    ],
  );
}
