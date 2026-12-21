/// Works out XP, level, streak and badges from real activity. Nothing is
/// stored. Must stay the same as features/rewards.js of the website.
///
///   XP:    10 per lesson, up to 50 per course quiz (best score), 5 per star
///   Level: 2 starts at 50 XP, 3 at 200, 4 at 450, 5 at 800 ...
library;

import 'dart:math';

import '../config/tones.dart';
import '../models/dashboard.dart';

class RewardBadge {
  const RewardBadge(
    this.name,
    this.about,
    this.icon,
    this.tone, {
    required this.isEarned,
    this.certificateCourseId,
  });

  final String name;
  final String about;
  final String icon;
  final Tone tone;
  final bool isEarned;

  /// Set when the badge opens a certificate.
  final int? certificateCourseId;
}

class Rewards {
  Rewards._({
    required this.xp,
    required this.streak,
    required this.levels,
    required this.levelTotal,
    required this.gameStars,
    required this.challenges,
    required this.challengeTotal,
    required this.badges,
  });

  factory Rewards.from(
    Dashboard data,
    Map<String, int> stars,
    List<DateTime> practiceTimes, {
    DateTime? now,
  }) {
    // Stars of one kind, without items that an admin has deleted since.
    List<int> starsFor(String kind, Set<int>? ids) => [
      for (final MapEntry(:key, :value) in stars.entries)
        if (value > 0 &&
            key.startsWith('$kind-') &&
            (ids?.contains(int.tryParse(key.split('-')[1])) ?? true))
          value,
    ];
    int sum(Iterable<int> list) => list.fold(0, (a, b) => a + b);

    final game = starsFor('game', data.levelIds);
    final solved = starsFor('challenge', data.challengeIds);
    final levelTotal = data.levelIds?.length ?? 0;
    final best = [for (final c in data.courses) c.bestQuizScore ?? 0];
    final streak = countStreak([
      ...data.lessonTimes,
      ...data.quizTimes,
      ...practiceTimes,
    ], now ?? DateTime.now());

    return Rewards._(
      xp:
          data.completedLessons * 10 +
          sum(best.map((score) => (score / 2).round())) +
          (sum(game) + sum(solved)) * 5,
      streak: streak,
      levels: game.length,
      levelTotal: levelTotal,
      gameStars: sum(game),
      challenges: solved.length,
      challengeTotal: data.challengeIds?.length ?? 0,
      badges: [
        RewardBadge(
          'First steps',
          'Finish a lesson',
          'courses',
          Tone.html,
          isEarned: data.completedLessons > 0,
        ),
        RewardBadge(
          'On a roll',
          'Learn 3 days in a row',
          'flame',
          Tone.javascript,
          isEarned: streak >= 3,
        ),
        RewardBadge(
          'Quiz ace',
          'Score 100% on a quiz',
          'quizzes',
          Tone.css,
          isEarned: best.contains(100),
        ),
        RewardBadge(
          'Problem solver',
          'Solve 5 challenges',
          'challenges',
          Tone.css,
          isEarned: solved.length >= 5,
        ),
        RewardBadge(
          'Beekeeper',
          'Finish every Beeline level',
          'play',
          Tone.javascript,
          isEarned: levelTotal > 0 && game.length >= levelTotal,
        ),
        for (final course in data.courses)
          RewardBadge(
            '${course.title} certificate',
            course.certificateDate == null
                ? 'All lessons, and 70% on the quiz'
                : 'View and print it',
            courseIcon(course.slug),
            Tone.of(course.slug),
            isEarned: course.certificateDate != null,
            certificateCourseId: course.certificateDate == null
                ? null
                : course.id,
          ),
      ],
    );
  }

  final int xp;
  final int streak;
  final int levels;
  final int levelTotal;
  final int gameStars;
  final int challenges;
  final int challengeTotal;
  final List<RewardBadge> badges;

  int get level => sqrt(xp / 50).floor() + 1;
  int get nextLevelAt => _xpFor(level + 1);
  int get levelProgress =>
      ((xp - _xpFor(level)) / (nextLevelAt - _xpFor(level)) * 100).round();

  static int _xpFor(int level) => 50 * (level - 1) * (level - 1);
}

/// Days in a row with activity, ending today (or yesterday, so that it isn't
/// lost at midnight).
int countStreak(List<DateTime> times, DateTime now) {
  // Noon, so that a change to summer time never skips a day.
  DateTime dayOf(DateTime time) =>
      DateTime(time.year, time.month, time.day, 12);
  final days = times.map(dayOf).toSet();
  var day = dayOf(now);
  DateTime before(DateTime d) => DateTime(d.year, d.month, d.day - 1, 12);
  if (!days.contains(day)) day = before(day);
  var streak = 0;
  while (days.contains(day)) {
    streak++;
    day = before(day);
  }
  return streak;
}
