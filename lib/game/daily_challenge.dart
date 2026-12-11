import 'dart:math';

import '../models/country.dart';

/// The same ten flags for every player, every day.
///
/// The set is derived from the UTC date, so it is identical on every device
/// without a server round-trip — the app can hand you today's challenge
/// offline, and two players comparing scores are always comparing the same
/// questions.
class DailyChallenge {
  static const int questionCount = 10;
  static const int choicesCount = 4;

  /// `2026-08-12` — the id used for streaks and for the online board document.
  static String idFor(DateTime date) {
    final utc = date.toUtc();
    final m = utc.month.toString().padLeft(2, '0');
    final d = utc.day.toString().padLeft(2, '0');
    return '${utc.year}-$m-$d';
  }

  static String todayId() => idFor(DateTime.now());

  static DateTime _dayOf(String id) => DateTime.parse('${id}T00:00:00Z');

  /// Calendar days from [previousId] to [currentId]: 1 means consecutive,
  /// 2 means one missed day, and so on. Streak freezes bridge exactly
  /// (gap - 1) missed days, so the logic needs the number, not just yes/no.
  static int daysBetween(String previousId, String currentId) =>
      _dayOf(currentId).difference(_dayOf(previousId)).inDays;

  /// True when [previousId] is the calendar day right before [currentId],
  /// which is what extends a streak rather than restarting it.
  static bool isConsecutive(String previousId, String currentId) =>
      daysBetween(previousId, currentId) == 1;

  /// Today's questions, in a fixed order.
  ///
  /// [all] is sorted by country code first so the result depends only on the
  /// date — never on the order the caller happened to load countries in.
  static List<Country> flagsFor(List<Country> all, {String? dayId}) {
    if (all.isEmpty) return const [];

    final id = dayId ?? todayId();
    final day = _dayOf(id);
    final seed = day.year * 10000 + day.month * 100 + day.day;

    final pool = List<Country>.from(all)
      ..sort((a, b) => a.cca2.compareTo(b.cca2))
      ..shuffle(Random(seed));

    return pool.take(min(questionCount, pool.length)).toList();
  }

  /// Distractors for a question, also seeded so everyone sees the same options.
  static List<Country> optionsFor(
    List<Country> all,
    Country answer, {
    String? dayId,
    int count = choicesCount,
  }) {
    final id = dayId ?? todayId();
    final day = _dayOf(id);
    final seed = day.year * 10000 +
        day.month * 100 +
        day.day +
        answer.cca2.codeUnits.fold<int>(0, (sum, unit) => sum + unit);

    final pool = List<Country>.from(all)
      ..removeWhere((c) => c.cca2 == answer.cca2)
      ..sort((a, b) => a.cca2.compareTo(b.cca2))
      ..shuffle(Random(seed));

    final options = pool.take(max(0, count - 1)).toList()..add(answer);
    options.shuffle(Random(seed));
    return options;
  }
}
