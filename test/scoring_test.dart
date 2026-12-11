import 'package:flutter_test/flutter_test.dart';

import 'package:geoguess_flags/game/scoring.dart';

void main() {
  group('streak multiplier', () {
    test('steps at 3, 6 and 10 correct in a row', () {
      expect(Scoring.streakMultiplier(0), 1.0);
      expect(Scoring.streakMultiplier(2), 1.0);
      expect(Scoring.streakMultiplier(3), 1.2);
      expect(Scoring.streakMultiplier(5), 1.2);
      expect(Scoring.streakMultiplier(6), 1.5);
      expect(Scoring.streakMultiplier(9), 1.5);
      expect(Scoring.streakMultiplier(10), 2.0);
      expect(Scoring.streakMultiplier(99), 2.0);
    });

    test('label is empty below the first step and formatted above it', () {
      expect(Scoring.streakLabel(2), '');
      expect(Scoring.streakLabel(3), '×1.2');
      expect(Scoring.streakLabel(6), '×1.5');
      expect(Scoring.streakLabel(10), '×2');
    });
  });

  group('points', () {
    test('a plain correct answer is worth the base', () {
      expect(Scoring.calculate(streak: 0), Scoring.basePoints);
    });

    test('the clock only pays out when a timer is running', () {
      expect(Scoring.calculate(streak: 0, secondsLeft: 9), 100);
      expect(Scoring.calculate(streak: 0, secondsLeft: 9, hasTimer: true), 145);
    });

    test('multiplier applies to base plus time bonus', () {
      // (100 + 10*5) * 1.5
      expect(
        Scoring.calculate(streak: 6, secondsLeft: 10, hasTimer: true),
        225,
      );
    });

    test('never awards negative or fractional points', () {
      for (var streak = 0; streak < 15; streak++) {
        for (var seconds = 0; seconds < 60; seconds += 7) {
          final points =
              Scoring.calculate(streak: streak, secondsLeft: seconds, hasTimer: true);
          expect(points, greaterThanOrEqualTo(Scoring.basePoints));
          expect(points, isA<int>());
        }
      }
    });

    test('answering faster is always worth at least as much', () {
      var previous = 0;
      for (var seconds = 0; seconds <= 30; seconds++) {
        final points =
            Scoring.calculate(streak: 4, secondsLeft: seconds, hasTimer: true);
        expect(points, greaterThanOrEqualTo(previous));
        previous = points;
      }
    });
  });
}
