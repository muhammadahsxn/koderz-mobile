/// All courses, like courses.html of the website.
library;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../config/tones.dart';
import '../../navigation.dart';
import '../../services/learning_service.dart';
import '../../state/auth_controller.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_page.dart';
import '../../widgets/cards.dart';
import '../../widgets/page_loader.dart';
import '../../widgets/skeleton.dart';
import '../quizzes/quiz_page.dart';
import 'course_page.dart';

class CoursesPage extends StatelessWidget {
  const CoursesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final service = LearningService(context.read<AuthController>().api);
    return AppPage(
      active: AppTab.courses,
      children: [
        PageLoader(
          load: service.courses,
          skeleton: const ListSkeleton(),
          builder: (context, courses, _) => courses.isEmpty
              ? const EmptyState(
                  title: 'No courses yet',
                  text: 'Check back soon.',
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const PageHead(
                      'Choose what to learn',
                      text:
                          'Work through the lessons in order, then test '
                          'yourself with the quiz.',
                    ),
                    for (final course in courses)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: ToneCard(
                          tone: Tone.of(course.slug),
                          minHeight: 290,
                          progress: course.progress,
                          top: [
                            RoundIcon(courseIcon(course.slug)),
                            Text(
                              '${course.completedCount} of ${course.lessonCount} lessons',
                            ),
                            CardBadge('${course.progress}%'),
                          ],
                          middle: [
                            Text(
                              course.title,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            Text(
                              course.description,
                              style: const TextStyle(
                                color: AppColors.ink,
                                fontSize: 15,
                              ),
                            ),
                          ],
                          bottom: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                AppButton(
                                  course.progress == 100
                                      ? 'Review'
                                      : course.completedCount > 0
                                      ? 'Continue'
                                      : 'Start course',
                                  small: true,
                                  onPressed: () =>
                                      openPage(CoursePage(course.id)),
                                ),
                                if (course.questionCount > 0)
                                  AppButton(
                                    'Take quiz',
                                    kind: ButtonKind.outline,
                                    small: true,
                                    onPressed: () =>
                                        openPage(QuizPage(course.id)),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
