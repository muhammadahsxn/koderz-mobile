/// What GET /api/dashboard sends.
library;

typedef Json = Map<String, dynamic>;

List<T> listOf<T>(Object? json, T Function(Json) read) => [
  for (final item in json as List? ?? const []) read(item as Json),
];

List<DateTime> _dates(Object? json) => [
  for (final item in json as List? ?? const [])
    DateTime.parse(item as String).toLocal(),
];

class UpcomingLesson {
  UpcomingLesson.fromJson(Json json)
    : id = json['id'] as int,
      title = json['title'] as String,
      number = json['number'] as int;

  final int id;
  final String title;
  final int number;
}

class CourseProgress {
  CourseProgress.fromJson(Json json)
    : id = json['id'] as int,
      slug = json['slug'] as String,
      title = json['title'] as String,
      lessonCount = json['lesson_count'] as int,
      completedCount = json['completed_count'] as int,
      progress = json['progress'] as int,
      bestQuizScore = json['best_quiz_score'] as int?,
      certificateDate = DateTime.tryParse(
        json['certificate_date'] as String? ?? '',
      ),
      upcoming = listOf(json['upcoming'], UpcomingLesson.fromJson);

  final int id;
  final String slug;
  final String title;
  final int lessonCount;
  final int completedCount;
  final int progress;
  final int? bestQuizScore;

  /// The day the certificate was earned, or null.
  final DateTime? certificateDate;
  final List<UpcomingLesson> upcoming;
}

class QuizAttempt {
  QuizAttempt.fromJson(Json json)
    : courseId = json['course_id'] as int,
      courseTitle =
          json['course_title'] as String? ??
          (json['courses'] as Json?)?['title'] as String? ??
          'Course',
      score = json['score'] as int,
      total = json['total_questions'] as int,
      date = DateTime.parse(json['attempted_at'] as String);

  final int courseId;
  final String courseTitle;
  final int score;
  final int total;
  final DateTime date;

  int get percent => (score / total * 100).round();
}

class Dashboard {
  Dashboard.fromJson(Json json)
    : fullName = (json['profile'] as Json?)?['full_name'] as String? ?? '',
      completedLessons = (json['stats'] as Json)['completed_lessons'] as int,
      totalLessons = (json['stats'] as Json)['total_lessons'] as int,
      overallProgress = (json['stats'] as Json)['overall_progress'] as int,
      quizAttempts = (json['stats'] as Json)['quiz_attempts'] as int,
      averageScore = (json['stats'] as Json)['average_score'] as int? ?? 0,
      courses = listOf(json['courses'], CourseProgress.fromJson),
      levelIds = _ids((json['practice'] as Json?)?['level_ids']),
      challengeIds = _ids((json['practice'] as Json?)?['challenge_ids']),
      lessonTimes = _dates((json['activity'] as Json?)?['lessons']),
      quizTimes = _dates((json['activity'] as Json?)?['quizzes']),
      currentCourseId =
          (json['continue_learning'] as Json?)?['course_id'] as int?,
      currentLessonId =
          ((json['continue_learning'] as Json?)?['lesson'] as Json?)?['id']
              as int?,
      recentQuizzes = listOf(json['recent_quizzes'], QuizAttempt.fromJson);

  static Set<int>? _ids(Object? json) => (json as List?)?.cast<int>().toSet();

  final String fullName;
  final int completedLessons;
  final int totalLessons;
  final int overallProgress;
  final int quizAttempts;
  final int averageScore;
  final List<CourseProgress> courses;

  /// Levels and challenges that exist, or null when their table is missing.
  final Set<int>? levelIds;
  final Set<int>? challengeIds;

  final List<DateTime> lessonTimes;
  final List<DateTime> quizTimes;
  final int? currentCourseId;
  final int? currentLessonId;
  final List<QuizAttempt> recentQuizzes;
}
