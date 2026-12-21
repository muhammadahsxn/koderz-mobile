/// All quizzes and the latest scores, like quizzes.html of the website.
library;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../config/tones.dart';
import '../../models/dashboard.dart';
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
import '../../widgets/quiz_results.dart';
import '../../widgets/skeleton.dart';
import 'quiz_page.dart';

class QuizzesPage extends StatelessWidget {
  const QuizzesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final service = LearningService(context.read<AuthController>().api);
    return AppPage(
      active: AppTab.quizzes,
      children: [
        PageLoader(
          load: () async {
            final attempts = service.attempts()..ignore();
            return (await service.courses(), await attempts);
          },
          skeleton: const ListSkeleton(cardHeight: 170),
          builder: (context, loaded, _) {
            final (courses, attempts) = loaded;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const PageHead(
                  'Test your knowledge',
                  text:
                      'Every quiz is multiple choice, and each try brings other '
                      "questions. You'll see the correct answers and why after "
                      'you submit.',
                ),
                for (final course in courses)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _QuizCard(
                      course,
                      attempts.where((a) => a.courseId == course.id).toList(),
                    ),
                  ),
                if (attempts.isNotEmpty) ...[
                  const SectionTitle('Your latest attempts', top: 20),
                  Panel(child: QuizResults(attempts.take(10).toList())),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _QuizCard extends StatelessWidget {
  const _QuizCard(this.course, this.attempts);

  final Course course;
  final List<QuizAttempt> attempts;

  @override
  Widget build(BuildContext context) {
    final isTried = attempts.isNotEmpty;
    final best = attempts.fold(0, (b, a) => a.percent > b ? a.percent : b);
    return ToneCard(
      tone: Tone.of(course.slug),
      minHeight: 170,
      top: [
        RoundIcon(courseIcon(course.slug)),
        Text('${course.questionCount} questions'),
        if (isTried) CardBadge('Best $best%'),
      ],
      bottom: [
        Text(
          '${course.title} quiz',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                isTried ? plural(attempts.length, 'attempt') : 'Not tried yet',
                style: const TextStyle(color: AppColors.ink, fontSize: 14),
              ),
            ),
            if (course.questionCount > 0)
              AppButton(
                isTried ? 'Try again' : 'Start quiz',
                small: true,
                onPressed: () => openPage(QuizPage(course.id)),
              )
            else
              const CardBadge('No questions yet'),
          ],
        ),
      ],
    );
  }
}
