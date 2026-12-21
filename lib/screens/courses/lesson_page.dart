/// One lesson with its running example, and the list of the other lessons. Like
/// lesson.html of the website.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../config/tones.dart';
import '../../models/learning.dart';
import '../../navigation.dart';
import '../../services/api_client.dart';
import '../../services/learning_service.dart';
import '../../state/auth_controller.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_page.dart';
import '../../widgets/example_code.dart';
import '../../widgets/lesson_text.dart';
import '../../widgets/page_loader.dart';
import '../../widgets/sandbox/sandbox_view.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/toast.dart';
import '../playground/playground_page.dart';
import '../quizzes/quiz_page.dart';
import 'course_page.dart';

class LessonPage extends StatelessWidget {
  const LessonPage(this.lessonId, {super.key});

  final int lessonId;

  @override
  Widget build(BuildContext context) {
    final service = LearningService(context.read<AuthController>().api);
    return AppPage(
      active: AppTab.courses,
      children: [
        PageLoader(
          load: () => service.lesson(lessonId),
          skeleton: const TextSkeleton(),
          builder: (context, lesson, _) => _Lesson(lesson, service),
        ),
      ],
    );
  }
}

class _Lesson extends StatefulWidget {
  const _Lesson(this.data, this.service);

  final LessonDetail data;
  final LearningService service;

  @override
  State<_Lesson> createState() => _LessonState();
}

class _LessonState extends State<_Lesson> {
  late bool _isCompleted = widget.data.isCompleted;
  bool _isSaving = false;

  @override
  void didUpdateWidget(_Lesson old) {
    super.didUpdateWidget(old);
    if (old.data != widget.data) _isCompleted = widget.data.isCompleted;
  }

  Future<void> _toggleCompleted() async {
    final data = widget.data;
    final wanted = !_isCompleted;
    setState(() => _isSaving = true);
    try {
      await widget.service.setCompleted(data.id, wanted);
      showToast(
        wanted ? 'Lesson completed. Nice work!' : 'Marked as not completed.',
      );
      // The list below shows the tick too.
      data.lessons.firstWhere((item) => item.id == data.id).isCompleted =
          wanted;
      _isCompleted = wanted;
    } on ApiException catch (error) {
      showToast(error.message, isError: true);
    }
    if (mounted) setState(() => _isSaving = false);
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final course = data.course;
    final previousId = data.previousId;
    final nextId = data.nextId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Breadcrumb(
          links: [
            ('Courses', () => openTab(AppTab.courses)),
            (course.title, () => openPage(CoursePage(course.id))),
          ],
          current: data.title,
        ),
        Text(
          'Lesson ${data.position} of ${data.lessons.length}',
          style: const TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: 12),
        Text(data.title, style: Theme.of(context).textTheme.headlineLarge),
        const SizedBox(height: 24),
        LessonText(data.content),
        if (data.codeExample.isNotEmpty) _Example(data),
        const SizedBox(height: 30),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          children: [
            AppButton(
              _isCompleted ? '✓ Completed (undo)' : 'Mark as complete',
              kind: _isCompleted ? ButtonKind.success : ButtonKind.mint,
              onPressed: _isSaving ? null : _toggleCompleted,
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (previousId != null)
                  AppButton(
                    'Previous',
                    kind: ButtonKind.outline,
                    onPressed: () => replacePage(LessonPage(previousId)),
                  ),
                if (nextId != null)
                  AppButton(
                    'Next lesson',
                    onPressed: () => replacePage(LessonPage(nextId)),
                  )
                else
                  AppButton(
                    'Take the ${course.title} quiz',
                    onPressed: () => openPage(QuizPage(course.id)),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 24),
        _LessonList(data),
      ],
    );
  }
}

class _Example extends StatelessWidget {
  const _Example(this.lesson);

  final LessonDetail lesson;

  Future<void> _copy() async {
    try {
      await Clipboard.setData(ClipboardData(text: lesson.codeExample));
      showToast('Code copied to clipboard.');
    } catch (_) {
      showToast(
        'Could not copy. Select the code and copy it manually.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = Theme.of(context).textTheme.labelMedium;
    return Container(
      margin: const EdgeInsets.only(top: 14),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.normal),
      ),
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: AppColors.sandDeep),
        borderRadius: BorderRadius.circular(AppRadius.normal),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: AppColors.codePanel,
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: [
                Text(
                  'Example',
                  style: label?.copyWith(color: AppColors.codeText),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    AppButton(
                      'Copy',
                      kind: ButtonKind.ghostDark,
                      small: true,
                      onPressed: _copy,
                    ),
                    AppButton(
                      'Try it yourself',
                      kind: ButtonKind.mint,
                      small: true,
                      onPressed: () => openPage(
                        PlaygroundPage(
                          example: (lesson.title, lesson.codeExample),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          ExampleCode(lesson.codeExample),
          Container(
            color: AppColors.sand,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Text('Output', style: label),
          ),
          SizedBox(
            height: 240,
            child: SandboxView(html: lesson.codeExample, allowModals: true),
          ),
        ],
      ),
    );
  }
}

/// All lessons of the course, in folding groups. Beside the lesson on a wide
/// website, below it on a phone.
class _LessonList extends StatelessWidget {
  const _LessonList(this.data);

  final LessonDetail data;

  @override
  Widget build(BuildContext context) {
    final course = data.course;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.sand,
        borderRadius: BorderRadius.circular(AppRadius.normal),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 12,
            children: [
              RoundIcon(courseIcon(course.slug)),
              Expanded(
                child: Text(
                  course.title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final level in groupByLevel(data.lessons))
            Disclosure(
              key: ValueKey(level.name),
              boxed: false,
              isOpen: level.lessons.any((item) => item.$2.id == data.id),
              title: Text.rich(
                TextSpan(
                  text: '${level.name} ',
                  children: [
                    TextSpan(
                      text: '${level.done}/${level.lessons.length}',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontFamily: fontOf(FontWeight.w400),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              child: Column(
                spacing: 4,
                children: [
                  for (final (number, lesson) in level.lessons)
                    _row(lesson, number, Tone.of(course.slug)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _row(LessonItem lesson, int number, Tone tone) {
    final isCurrent = lesson.id == data.id;
    return Semantics(
      selected: isCurrent,
      child: Material(
        color: isCurrent ? AppColors.ink : Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          hoverColor: AppColors.sandDeep,
          onTap: isCurrent ? null : () => replacePage(LessonPage(lesson.id)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
            child: Row(
              spacing: 10,
              children: [
                LessonNumber(
                  number: number,
                  isDone: lesson.isCompleted,
                  tone: tone,
                  size: 32,
                  background: AppColors.white,
                ),
                Expanded(
                  child: Text(
                    lesson.title,
                    style: TextStyle(
                      color: isCurrent ? AppColors.white : AppColors.ink,
                      fontSize: 14,
                    ),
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
