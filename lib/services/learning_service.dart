/// Courses, lessons and quizzes: /api/courses, /api/lessons, /api/quizzes.
library;

import '../models/dashboard.dart';
import '../models/learning.dart';
import 'api_client.dart';

class LearningService {
  const LearningService(this._api);

  final ApiClient _api;

  Future<List<Course>> courses() async =>
      listOf((await _api.get('/courses'))['courses'], Course.fromJson);

  Future<CourseDetail> course(int id) async =>
      CourseDetail.fromJson(await _api.get('/courses/$id'));

  Future<LessonDetail> lesson(int id) async =>
      LessonDetail.fromJson(await _api.get('/lessons/$id'));

  Future<void> setCompleted(int lessonId, bool isCompleted) => isCompleted
      ? _api.post('/lessons/$lessonId/complete')
      : _api.delete('/lessons/$lessonId/complete');

  Future<List<QuizAttempt>> attempts() async => listOf(
    (await _api.get('/quizzes/attempts/me'))['attempts'],
    QuizAttempt.fromJson,
  );

  Future<Quiz> quiz(int courseId) async =>
      Quiz.fromJson(await _api.get('/quizzes/$courseId'));

  /// [answers] has the chosen letter for each question id.
  Future<QuizResult> submit(int courseId, Map<int, String> answers) async =>
      QuizResult.fromJson(
        await _api.post('/quizzes/$courseId/submit', {
          'answers': {
            for (final MapEntry(:key, :value) in answers.entries) '$key': value,
          },
        }),
      );
}
