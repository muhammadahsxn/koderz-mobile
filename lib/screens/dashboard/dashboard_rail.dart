/// The sand-coloured panel of the dashboard: level, streak, activity chart and
/// courses. Beside the page on a wide website, below it on a phone.
library;

import 'package:material_ui/material_ui.dart';

import '../../config/theme.dart';
import '../../config/tones.dart';
import '../../models/dashboard.dart';
import '../../models/profile.dart';
import '../../navigation.dart';
import '../../utils/format.dart';
import '../../utils/rewards.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_page.dart';
import '../../widgets/cards.dart';
import '../../widgets/user_avatar.dart';
import '../courses/course_page.dart';

class DashboardRail extends StatelessWidget {
  const DashboardRail({
    super.key,
    required this.data,
    required this.rewards,
    required this.practiceTimes,
    required this.profile,
  });

  final Dashboard data;
  final Rewards rewards;
  final List<DateTime> practiceTimes;
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final bold = TextStyle(
      fontFamily: fontOf(FontWeight.w700),
      fontWeight: FontWeight.w700,
    );
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.sand,
        borderRadius: BorderRadius.circular(AppRadius.normal),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          Center(child: UserAvatar(profile: profile, size: 68)),
          const SizedBox(height: 10),
          Text(
            profile.displayName,
            style: text.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 22),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Level ${rewards.level}', style: text.titleLarge),
                    Text(
                      '${rewards.xp} XP',
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                ),
                ProgressBar(rewards.levelProgress),
                Text(
                  '${rewards.nextLevelAt - rewards.xp} XP to level ${rewards.level + 1}',
                  style: text.bodySmall?.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _RailRow(
            icon: 'flame',
            label: rewards.streak > 0
                ? TextSpan(
                    children: [
                      TextSpan(text: '${rewards.streak}', style: bold),
                      TextSpan(
                        text: ' day${rewards.streak == 1 ? '' : 's'} in a row',
                      ),
                    ],
                  )
                : const TextSpan(text: 'Learn today to start a streak'),
          ),
          _RailRow(
            icon: 'courses',
            label: TextSpan(
              children: [
                TextSpan(
                  text: '${data.totalLessons - data.completedLessons}',
                  style: bold,
                ),
                const TextSpan(text: ' lessons to go'),
              ],
            ),
            onTap: () => openTab(AppTab.courses),
          ),
          Panel(
            child: ActivityChart(
              lessons: data.lessonTimes,
              quizzes: data.quizTimes,
              practice: practiceTimes,
            ),
          ),
          const SectionTitle('My courses', top: 22, bottom: 12),
          for (final (index, course) in data.courses.indexed) ...[
            if (index > 0) const SizedBox(height: 10),
            ToneCard(
              tone: Tone.of(course.slug),
              progress: course.progress,
              minHeight: 140,
              top: [
                RoundIcon(courseIcon(course.slug)),
                Text(
                  '${course.completedCount} of ${course.lessonCount} lessons',
                ),
                CardBadge('${course.progress}%'),
              ],
              bottom: [Text(course.title, style: text.titleLarge)],
              onTap: () => openPage(CoursePage(course.id)),
            ),
          ],
        ],
      ),
    );
  }
}

class _RailRow extends StatelessWidget {
  const _RailRow({required this.icon, required this.label, this.onTap});

  final String icon;
  final TextSpan label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: AppColors.white,
      shape: const StadiumBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 18, 6),
          child: Row(
            spacing: 12,
            children: [
              RoundIcon(icon, background: AppColors.sand),
              Expanded(
                child: Text.rich(
                  label,
                  style: const TextStyle(color: AppColors.ink, fontSize: 14),
                ),
              ),
              if (onTap != null) const AppIcon('next', size: 16),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Seven small stacked bars: lessons, quizzes and practice per day. Hover or
/// hold a day to see its numbers.
class ActivityChart extends StatelessWidget {
  const ActivityChart({
    super.key,
    required this.lessons,
    required this.quizzes,
    required this.practice,
  });

  final List<DateTime> lessons;
  final List<DateTime> quizzes;
  final List<DateTime> practice;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    final days = [
      for (var ago = 6; ago >= 0; ago--)
        DateTime(now.year, now.month, now.day - ago),
    ];
    final counts = [
      for (final day in days)
        [
          for (final times in [lessons, quizzes, practice])
            times.where((time) => isSameDay(time, day)).length,
        ],
    ];
    final totals = [for (final day in counts) day.reduce((a, b) => a + b)];
    final total = totals.reduce((a, b) => a + b);
    final highest = totals.fold(4, (a, b) => a > b ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Last 7 days', style: text.bodySmall),
        Text.rich(
          TextSpan(
            text: '$total ',
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 28,
              height: 1.3,
            ),
            children: [
              TextSpan(
                text: total == 1 ? 'activity' : 'activities',
                style: const TextStyle(color: AppColors.muted, fontSize: 14),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          spacing: 4,
          children: [
            for (final (index, day) in days.indexed)
              Expanded(
                child: _Day(
                  name: weekday(day),
                  counts: counts[index],
                  highest: highest,
                  isToday: index == 6,
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: [
            for (final (color, label) in const [
              (AppColors.lessons, 'Lessons'),
              (AppColors.quizzes, 'Quizzes'),
              (AppColors.practice, 'Practice'),
            ])
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  Text(label, style: const TextStyle(fontSize: 13)),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({
    required this.name,
    required this.counts,
    required this.highest,
    required this.isToday,
  });

  final String name;

  /// Lessons, quizzes, practice.
  final List<int> counts;
  final int highest;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final [lessons, quizzes, practice] = counts;
    final label =
        '${plural(lessons, 'lesson')}, ${plural(quizzes, 'quiz', 'quizzes')}, $practice practice';
    final parts = [
      (practice, AppColors.practice),
      (quizzes, AppColors.quizzes),
      (lessons, AppColors.lessons),
    ].where((part) => part.$1 > 0).toList();

    return Tooltip(
      message: label,
      triggerMode: TooltipTriggerMode.tap,
      preferBelow: false,
      child: Semantics(
        label: '$name: $label',
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              width: 2,
              color: isToday ? AppColors.ink : Colors.transparent,
            ),
          ),
          child: Column(
            children: [
              Container(
                height: 96,
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppColors.sandDeep)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  spacing: 2,
                  children: [
                    for (final (index, (count, color)) in parts.indexed)
                      Container(
                        height: count / highest * 90,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: index == 0
                              ? const BorderRadius.vertical(
                                  top: Radius.circular(4),
                                )
                              : null,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                name,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  color: isToday ? AppColors.ink : AppColors.muted,
                  fontSize: 12,
                  fontFamily: isToday ? fontOf(FontWeight.w700) : null,
                  fontWeight: isToday ? FontWeight.w700 : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
