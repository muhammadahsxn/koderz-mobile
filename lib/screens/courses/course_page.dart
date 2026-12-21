/// One course with its lessons, like courses.html?id=1 of the website.
library;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../config/tones.dart';
import '../../models/learning.dart';
import '../../navigation.dart';
import '../../services/learning_service.dart';
import '../../state/auth_controller.dart';
import '../../utils/format.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_page.dart';
import '../../widgets/cards.dart';
import '../../widgets/page_loader.dart';
import '../../widgets/skeleton.dart';
import '../quizzes/quiz_page.dart';
import 'lesson_page.dart';

class CoursePage extends StatelessWidget {
  const CoursePage(this.courseId, {super.key});

  final int courseId;

  @override
  Widget build(BuildContext context) {
    final service = LearningService(context.read<AuthController>().api);
    return AppPage(
      active: AppTab.courses,
      children: [
        PageLoader(
          load: () => service.course(courseId),
          skeleton: const RowsSkeleton(),
          builder: (context, detail, _) => _content(context, detail),
        ),
      ],
    );
  }

  Widget _content(BuildContext context, CourseDetail detail) {
    final course = detail.course;
    final lessons = detail.lessons;
    final tone = Tone.of(course.slug);
    final text = Theme.of(context).textTheme;
    final done = lessons.where((lesson) => lesson.isCompleted).length;
    final percent = percentOf(done, lessons.length);
    final next =
        lessons.where((lesson) => !lesson.isCompleted).firstOrNull ??
        lessons.firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Breadcrumb(
          links: [('Courses', () => openTab(AppTab.courses))],
          current: course.title,
        ),
        ToneCard(
          tone: tone,
          minHeight: 230,
          padding: 22,
          progress: percent,
          top: [
            RoundIcon(courseIcon(course.slug)),
            Text('$done of ${lessons.length} lessons done'),
            CardBadge('$percent%'),
          ],
          bottom: [
            Text(course.title, style: text.headlineLarge),
            Text(
              course.description,
              style: const TextStyle(color: AppColors.ink, fontSize: 15),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (next != null)
                  AppButton(
                    percent == 100
                        ? 'Review lessons'
                        : done > 0
                        ? 'Continue'
                        : 'Start first lesson',
                    onPressed: () => openPage(LessonPage(next.id)),
                  ),
                if (detail.questionCount > 0)
                  AppButton(
                    'Take quiz',
                    kind: ButtonKind.outline,
                    onPressed: () => openPage(QuizPage(course.id)),
                  ),
              ],
            ),
          ],
        ),
        if (lessons.isEmpty)
          const Panel(
            child: Text(
              'No lessons in this course yet.',
              style: TextStyle(color: AppColors.muted),
            ),
          ),
        for (final level in groupByLevel(lessons)) ...[
          Padding(
            padding: const EdgeInsets.only(top: 28, bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    level.name,
                    style: text.titleLarge?.copyWith(fontSize: 22),
                  ),
                ),
                Text(
                  '${level.done} of ${level.lessons.length} done',
                  style: const TextStyle(color: AppColors.muted),
                ),
              ],
            ),
          ),
          Panel(
            child: Column(
              children: [
                for (final (index, (number, lesson)) in level.lessons.indexed)
                  Container(
                    decoration: BoxDecoration(
                      border: index == 0
                          ? null
                          : const Border(
                              top: BorderSide(color: AppColors.sand),
                            ),
                    ),
                    child: _LessonRow(lesson, number, tone),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _LessonRow extends StatelessWidget {
  const _LessonRow(this.lesson, this.number, this.tone);

  final LessonItem lesson;
  final int number;
  final Tone tone;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => openPage(LessonPage(lesson.id)),
    borderRadius: BorderRadius.circular(AppRadius.small),
    hoverColor: AppColors.window,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Row(
        spacing: 14,
        children: [
          LessonNumber(number: number, isDone: lesson.isCompleted, tone: tone),
          Expanded(
            child: Text(
              lesson.title,
              style: TextStyle(
                color: AppColors.ink,
                fontFamily: fontOf(FontWeight.w500),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (lesson.isCompleted) const Tag.success('Done'),
        ],
      ),
    ),
  );
}

/// Round number of a lesson, or a tick when it is done.
class LessonNumber extends StatelessWidget {
  const LessonNumber({
    super.key,
    required this.number,
    required this.isDone,
    required this.tone,
    this.size = 38,
    this.background = AppColors.sand,
  });

  final int number;
  final bool isDone;
  final Tone tone;
  final double size;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: isDone ? tone.color : background,
      shape: BoxShape.circle,
    ),
    child: Text(
      isDone ? '✓' : '$number',
      style: Theme.of(context).textTheme.labelMedium,
    ),
  );
}
