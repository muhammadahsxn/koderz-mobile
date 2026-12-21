/// The last quizzes with their scores, for the dashboard and the quizzes page.
library;

import 'package:material_ui/material_ui.dart';

import '../models/dashboard.dart';
import '../utils/format.dart';
import 'cards.dart';

class QuizResults extends StatelessWidget {
  const QuizResults(this.attempts, {super.key});

  final List<QuizAttempt> attempts;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (index, quiz) in attempts.indexed)
        ResultRow(
          title: '${quiz.courseTitle} quiz',
          subtitle:
              '${formatDate(quiz.date)} · ${quiz.score} of ${quiz.total} correct',
          trailing: ScorePill(quiz.percent),
          isFirst: index == 0,
        ),
    ],
  );
}
