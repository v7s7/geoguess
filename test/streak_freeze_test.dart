// A missed day used to be the end of the streak, full stop. Streak freezes
// soften that: each held freeze bridges exactly one missed day, and a freeze
// is only ever spent when the bridge actually saves a live streak — never on
// one that is already lost.

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:geoguess_flags/game/daily_challenge.dart';
import 'package:geoguess_flags/services/daily_challenge_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  DailyResult play(String dayId) => DailyResult(
        dayId: dayId,
        score: 100,
        correct: 8,
        total: 10,
        elapsedMs: 60000,
      );

  String daysAgo(int n) =>
      DailyChallenge.idFor(DateTime.now().toUtc().subtract(Duration(days: n)));

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('gap between two days', () {
    test('counts calendar days, across month and year boundaries', () {
      expect(DailyChallenge.daysBetween('2026-08-11', '2026-08-12'), 1);
      expect(DailyChallenge.daysBetween('2026-08-10', '2026-08-12'), 2);
      expect(DailyChallenge.daysBetween('2026-12-31', '2027-01-02'), 2);
      expect(DailyChallenge.daysBetween('2026-08-12', '2026-08-12'), 0);
    });
  });

  group('holding freezes', () {
    test('the count is capped at two', () async {
      final service = DailyChallengeService();
      await service.load();

      expect(await service.addFreeze(), isTrue);
      expect(await service.addFreeze(), isTrue);
      expect(await service.addFreeze(), isFalse);
      expect(service.freezes, 2);
    });

    test('each account holds its own freezes', () async {
      final service = DailyChallengeService();
      await service.load();
      await service.addFreeze();

      await service.setAccount('alice');
      expect(service.freezes, 0);
      await service.addFreeze();
      await service.addFreeze();

      await service.setAccount(null);
      expect(service.freezes, 1);

      await service.setAccount('alice');
      expect(service.freezes, 2);
    });

    test('the count survives a restart', () async {
      final first = DailyChallengeService();
      await first.load();
      await first.addFreeze();

      final second = DailyChallengeService();
      await second.load();
      expect(second.freezes, 1);
    });
  });

  group('spending freezes', () {
    test('consecutive days spend nothing', () async {
      final service = DailyChallengeService();
      await service.load();
      await service.addFreeze();

      await service.recordResult(play('2026-08-10'));
      await service.recordResult(play('2026-08-11'));

      expect(service.streak, 2);
      expect(service.freezes, 1);
    });

    test('one freeze bridges one missed day', () async {
      final service = DailyChallengeService();
      await service.load();
      await service.addFreeze();

      await service.recordResult(play('2026-08-10'));
      await service.recordResult(play('2026-08-12'));

      expect(service.streak, 2);
      expect(service.freezes, 0);
    });

    test('two freezes bridge two missed days', () async {
      final service = DailyChallengeService();
      await service.load();
      await service.addFreeze();
      await service.addFreeze();

      await service.recordResult(play('2026-08-10'));
      await service.recordResult(play('2026-08-13'));

      expect(service.streak, 2);
      expect(service.freezes, 0);
    });

    test('too few freezes reset the streak and are all kept', () async {
      final service = DailyChallengeService();
      await service.load();
      await service.addFreeze();

      await service.recordResult(play('2026-08-10'));
      // Two missed days, one freeze: the streak is lost either way, so the
      // freeze must not be burned on it.
      await service.recordResult(play('2026-08-13'));

      expect(service.streak, 1);
      expect(service.freezes, 1);
    });
  });

  group('loading with freezes in hand', () {
    test('a bridgeable streak survives load and the freeze is spent on play',
        () async {
      SharedPreferences.setMockInitialValues({
        'daily_last_played_id': daysAgo(2),
        'daily_streak': 4,
        'daily_best_streak': 4,
        'daily_freezes': 1,
      });
      final service = DailyChallengeService();
      await service.load();

      expect(service.streak, 4);
      expect(service.streakAtRisk, isTrue);
      expect(service.streakIfPlayedToday, 5);

      await service.recordResult(play(DailyChallenge.todayId()));
      expect(service.streak, 5);
      expect(service.freezes, 0);
    });

    test('an unbridgeable streak still dies at load, freezes kept', () async {
      SharedPreferences.setMockInitialValues({
        'daily_last_played_id': daysAgo(3),
        'daily_streak': 4,
        'daily_freezes': 1, // two missed days, one freeze
      });
      final service = DailyChallengeService();
      await service.load();

      expect(service.streak, 0);
      expect(service.streakAtRisk, isFalse);
      expect(service.freezes, 1);
    });

    test('an abandoned run zeroes the streak without touching freezes',
        () async {
      SharedPreferences.setMockInitialValues({
        'daily_last_played_id': daysAgo(1),
        'daily_started_id': DailyChallenge.todayId(),
        'daily_streak': 5,
        'daily_freezes': 2,
      });
      final service = DailyChallengeService();
      await service.load();

      expect(service.playedToday, isTrue);
      expect(service.streak, 0);
      expect(service.freezes, 2);
    });
  });
}
