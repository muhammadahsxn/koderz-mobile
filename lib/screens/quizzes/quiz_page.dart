/// One quiz and then its result. The server picks the questions and grades
/// them, see backend/routes/quizzes.js.
library;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../config/tones.dart';
import '../../models/learning.dart';
import '../../navigation.dart';
import '../../services/api_client.dart';
import '../../services/learning_service.dart';
import '../../state/auth_controller.dart';
import '../../utils/format.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_page.dart';
import '../../widgets/cards.dart';
import '../../widgets/form.dart';
import '../../widgets/page_loader.dart';
import '../../widgets/skeleton.dart';
import '../courses/course_page.dart';

class QuizPage extends StatelessWidget {
  const QuizPage(this.courseId, {super.key});

  final int courseId;

  @override
  Widget build(BuildContext context) {
    final service = LearningService(context.read<AuthController>().api);
    return PageLoader(
      load: () => service.quiz(courseId),
      refreshOnReturn: false,
      frame: (child) => AppPage(active: AppTab.quizzes, children: [child]),
      skeleton: const ListSkeleton(cardHeight: 300),
      builder: (context, quiz, _) => quiz.questions.isEmpty
          ? AppPage(
              active: AppTab.quizzes,
              children: [
                EmptyState(
                  title: 'No questions yet',
                  text: 'The ${quiz.course.title} quiz has no questions yet.',
                  action: AppButton(
                    'Back to quizzes',
                    onPressed: () => openTab(AppTab.quizzes),
                  ),
                ),
              ],
            )
          : _Questions(quiz, service),
    );
  }
}

class _Questions extends StatefulWidget {
  const _Questions(this.quiz, this.service);

  final Quiz quiz;
  final LearningService service;

  @override
  State<_Questions> createState() => _QuestionsState();
}

class _QuestionsState extends State<_Questions> {
  final _answers = <int, String>{};
  bool _isBusy = false;
  FormMessage? _message;
  QuizResult? _result;

  Future<void> _submit() async {
    final quiz = widget.quiz;
    final missing = quiz.questions.length - _answers.length;
    if (missing > 0) {
      setState(
        () => _message = FormMessage.error(
          'Please answer all questions ($missing left).',
        ),
      );
      return;
    }
    setState(() {
      _isBusy = true;
      _message = null;
    });
    QuizResult? result;
    FormMessage? problem;
    try {
      result = await widget.service.submit(quiz.course.id, _answers);
    } on ApiException catch (error) {
      problem = FormMessage.error(error.message);
    }
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _result = result;
      _message = problem;
    });
  }

  @override
  Widget build(BuildContext context) {
    final course = widget.quiz.course;
    final questions = widget.quiz.questions;
    final tone = Tone.of(course.slug);
    final result = _result;
    if (result != null) return _Result(course, result);

    return AppPage.pinned(
      active: AppTab.quizzes,
      pinned: Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            Text(
              '${_answers.length} of ${questions.length} answered',
              style: const TextStyle(fontSize: 14),
            ),
            ProgressBar(
              percentOf(_answers.length, questions.length),
              color: tone.deep,
            ),
          ],
        ),
      ),
      belowPinned: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, question) in questions.indexed)
            QuestionCard(
              number: index + 1,
              question: question.question,
              children: [
                for (final MapEntry(key: letter, value: text)
                    in question.options.entries)
                  AnswerOption(
                    letter: letter,
                    text: text,
                    isChosen: _answers[question.id] == letter,
                    chosenColor: tone.deep,
                    onTap: _isBusy
                        ? null
                        : () => setState(() => _answers[question.id] = letter),
                  ),
              ],
            ),
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 10,
            children: [
              if (_message != null) FormStatus(_message),
              AppButton(
                _isBusy ? 'Checking...' : 'Submit answers',
                onPressed: _isBusy ? null : _submit,
              ),
            ],
          ),
        ],
      ),
      children: [
        Breadcrumb(
          links: [('Quizzes', () => openTab(AppTab.quizzes))],
          current: course.title,
        ),
        PageHead(
          '${course.title} quiz',
          text: 'Choose one answer for each question.',
        ),
      ],
    );
  }
}

class _Result extends StatelessWidget {
  const _Result(this.course, this.result);

  final Course course;
  final QuizResult result;

  @override
  Widget build(BuildContext context) {
    final message = switch (result.percent) {
      >= 80 => 'Excellent work!',
      >= 50 => 'Good effort, keep practising.',
      _ => 'Review the lessons and try again.',
    };
    return AppPage(
      active: AppTab.quizzes,
      children: [
        Breadcrumb(
          links: [('Quizzes', () => openTab(AppTab.quizzes))],
          current: '${course.title} / Results',
        ),
        ToneCard(
          tone: Tone.of(course.slug),
          progress: result.percent,
          minHeight: 230,
          padding: 22,
          top: [
            RoundIcon(courseIcon(course.slug)),
            Text('${course.title} quiz result'),
            CardBadge('${result.percent}%'),
          ],
          bottom: [
            Text(
              '${result.score} of ${result.total} correct',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            Text(
              '$message Your score is saved to your dashboard.',
              style: const TextStyle(color: AppColors.ink, fontSize: 15),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                AppButton(
                  'Try again',
                  // The key starts a new quiz instead of keeping this result.
                  onPressed: () =>
                      replacePage(QuizPage(course.id, key: UniqueKey())),
                ),
                AppButton(
                  'Review lessons',
                  kind: ButtonKind.outline,
                  onPressed: () => openPage(CoursePage(course.id)),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
        for (final (index, graded) in result.questions.indexed)
          QuestionCard(
            number: index + 1,
            question: graded.question,
            isCorrect: graded.isCorrect,
            explanation: graded.explanation,
            children: [
              for (final letter in answerLetters)
                AnswerOption(
                  letter: letter,
                  text: graded.options[letter] ?? '',
                  background: letter == graded.correctAnswer
                      ? AppColors.mint
                      : letter == graded.selected
                      ? AppColors.pink
                      : AppColors.sand,
                  tag: letter == graded.selected ? 'Your answer' : null,
                ),
            ],
          ),
      ],
    );
  }
}

class QuestionCard extends StatelessWidget {
  const QuestionCard({
    super.key,
    required this.number,
    required this.question,
    required this.children,
    this.isCorrect,
    this.explanation = '',
  });

  final int number;
  final String question;
  final List<Widget> children;

  /// Null while the quiz is not graded.
  final bool? isCorrect;
  final String explanation;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final isCorrect = this.isCorrect;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Question $number', style: text.bodySmall),
            const SizedBox(height: 4),
            if (isCorrect != null) ...[
              Text(
                isCorrect ? '✓ Correct' : '✗ Incorrect',
                style: text.labelMedium?.copyWith(
                  color: isCorrect ? AppColors.success : AppColors.danger,
                ),
              ),
              const SizedBox(height: 10),
            ],
            Text(question, style: text.titleLarge?.copyWith(height: 1.35)),
            const SizedBox(height: 16),
            Column(spacing: 10, children: children),
            if (explanation.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 14),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: AppColors.window,
                  borderRadius: BorderRadius.circular(AppRadius.small),
                ),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Why: ',
                        style: TextStyle(
                          fontFamily: fontOf(FontWeight.w700),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextSpan(text: explanation),
                    ],
                  ),
                  style: const TextStyle(fontSize: 15),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class AnswerOption extends StatelessWidget {
  const AnswerOption({
    super.key,
    required this.letter,
    required this.text,
    this.isChosen = false,
    this.chosenColor = AppColors.sandDeep,
    this.background = AppColors.sand,
    this.tag,
    this.onTap,
  });

  final String letter;
  final String text;
  final bool isChosen;
  final Color chosenColor;
  final Color background;
  final String? tag;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tag = this.tag;
    return Semantics(
      inMutuallyExclusiveGroup: onTap != null,
      checked: onTap == null ? null : isChosen,
      child: Material(
        color: isChosen ? chosenColor : background,
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          hoverColor: AppColors.sandDeep.withValues(alpha: 0.6),
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.fromLTRB(8, 8, 18, 8),
            child: Row(
              spacing: 12,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isChosen ? AppColors.ink : AppColors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    letter,
                    style: TextStyle(
                      color: isChosen ? AppColors.white : AppColors.ink,
                      fontSize: 15,
                      fontFamily: fontOf(FontWeight.w600),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 15,
                      fontFamily: fontOf(FontWeight.w500),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (tag != null) CardBadge(tag),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
