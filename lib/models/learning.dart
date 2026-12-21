/// Courses, lessons and quizzes, as the API sends them.
library;

import 'dashboard.dart';

class Course {
  Course.fromJson(Json json)
    : id = json['id'] as int,
      slug = json['slug'] as String,
      title = json['title'] as String,
      description = json['description'] as String? ?? '',
      lessonCount = json['lesson_count'] as int? ?? 0,
      completedCount = json['completed_count'] as int? ?? 0,
      questionCount = json['question_count'] as int? ?? 0,
      progress = json['progress'] as int? ?? 0;

  final int id;
  final String slug;
  final String title;
  final String description;
  final int lessonCount;
  final int completedCount;
  final int questionCount;
  final int progress;
}

/// A lesson in a list, without its text.
class LessonItem {
  LessonItem.fromJson(Json json)
    : id = json['id'] as int,
      title = json['title'] as String,
      order = json['lesson_order'] as int? ?? 1,
      isCompleted = json['completed'] as bool? ?? false;

  final int id;
  final String title;
  final int order;
  bool isCompleted;
}

class CourseDetail {
  CourseDetail.fromJson(Json json)
    : course = Course.fromJson(json['course'] as Json),
      lessons = listOf(json['lessons'], LessonItem.fromJson),
      questionCount = json['question_count'] as int? ?? 0;

  final Course course;
  final List<LessonItem> lessons;
  final int questionCount;
}

class LessonDetail {
  LessonDetail.fromJson(Json json)
    : id = (json['lesson'] as Json)['id'] as int,
      title = (json['lesson'] as Json)['title'] as String,
      content = (json['lesson'] as Json)['content'] as String,
      codeExample = (json['lesson'] as Json)['code_example'] as String? ?? '',
      isCompleted = (json['lesson'] as Json)['completed'] as bool,
      course = Course.fromJson(json['course'] as Json),
      lessons = listOf(json['lessons'], LessonItem.fromJson),
      position = json['position'] as int,
      previousId = (json['previous'] as Json?)?['id'] as int?,
      nextId = (json['next'] as Json?)?['id'] as int?;

  final int id;
  final String title;
  final String content;
  final String codeExample;
  final bool isCompleted;
  final Course course;
  final List<LessonItem> lessons;
  final int position;
  final int? previousId;
  final int? nextId;
}

/// The lessons of one level, each with its number in the whole course.
class LessonLevel {
  const LessonLevel(this.name, this.lessons);

  final String name;
  final List<(int number, LessonItem lesson)> lessons;

  int get done => lessons.where((l) => l.$2.isCompleted).length;
}

/// The order number of a lesson also sets its level. Returns only the levels
/// that have lessons.
List<LessonLevel> groupByLevel(List<LessonItem> lessons) {
  const levels = [
    ('Beginner', 1, 99),
    ('Intermediate', 100, 199),
    ('Advanced', 200, 1 << 31),
  ];
  return [
    for (final (name, from, to) in levels)
      LessonLevel(name, [
        for (final (index, lesson) in lessons.indexed)
          if (lesson.order >= from && lesson.order <= to) (index + 1, lesson),
      ]),
  ].where((level) => level.lessons.isNotEmpty).toList();
}

const answerLetters = ['A', 'B', 'C', 'D'];

class QuizQuestion {
  QuizQuestion.fromJson(Json json)
    : id = json['id'] as int,
      question = json['question'] as String,
      options = {
        for (final letter in answerLetters)
          letter: json['option_${letter.toLowerCase()}'] as String? ?? '',
      };

  final int id;
  final String question;
  final Map<String, String> options;
}

class Quiz {
  Quiz.fromJson(Json json)
    : course = Course.fromJson(json['course'] as Json),
      questions = listOf(json['questions'], QuizQuestion.fromJson);

  final Course course;
  final List<QuizQuestion> questions;
}

class GradedQuestion {
  GradedQuestion.fromJson(Json json)
    : question = json['question'] as String,
      options = (json['options'] as Json).cast<String, String>(),
      selected = json['selected'] as String?,
      correctAnswer = json['correct_answer'] as String,
      isCorrect = json['is_correct'] as bool,
      explanation = json['explanation'] as String? ?? '';

  final String question;
  final Map<String, String> options;
  final String? selected;
  final String correctAnswer;
  final bool isCorrect;
  final String explanation;
}

class QuizResult {
  QuizResult.fromJson(Json json)
    : score = json['score'] as int,
      total = json['total_questions'] as int,
      percent = json['percentage'] as int,
      questions = listOf(json['results'], GradedQuestion.fromJson);

  final int score;
  final int total;
  final int percent;
  final List<GradedQuestion> questions;
}
