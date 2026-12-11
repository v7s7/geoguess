// The Daily Challenge only means anything if two people on two devices get
// byte-identical questions from the date alone. These tests pin that down.

import 'package:flutter_test/flutter_test.dart';

import 'package:geoguess_flags/game/daily_challenge.dart';
import 'package:geoguess_flags/game/rounds.dart';
import 'package:geoguess_flags/models/country.dart';
import 'package:geoguess_flags/models/game_config.dart';
import 'package:geoguess_flags/services/country_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<Country> countries;

  setUpAll(() async {
    countries = await CountryApi().fetchCountries();
  });

  group('the day it belongs to', () {
    test('formats the id from the UTC date', () {
      expect(DailyChallenge.idFor(DateTime.utc(2026, 8, 12)), '2026-08-12');
      expect(DailyChallenge.idFor(DateTime.utc(2026, 1, 5)), '2026-01-05');
    });

    test('uses UTC so a device timezone cannot shift the challenge', () {
      // 01:30 on the 13th in a +04:00 zone is still the 12th in UTC, which is
      // what every other player is playing.
      final local = DateTime.parse('2026-08-13T01:30:00+04:00');
      expect(DailyChallenge.idFor(local), '2026-08-12');
    });

    test('recognises consecutive days across month and year boundaries', () {
      expect(DailyChallenge.isConsecutive('2026-08-11', '2026-08-12'), isTrue);
      expect(DailyChallenge.isConsecutive('2026-01-31', '2026-02-01'), isTrue);
      expect(DailyChallenge.isConsecutive('2026-12-31', '2027-01-01'), isTrue);
      expect(DailyChallenge.isConsecutive('2026-02-28', '2026-03-01'), isTrue);
    });

    test('a skipped day is not consecutive', () {
      expect(DailyChallenge.isConsecutive('2026-08-10', '2026-08-12'), isFalse);
      expect(DailyChallenge.isConsecutive('2026-08-12', '2026-08-12'), isFalse);
    });

    test('a leap day is handled', () {
      expect(DailyChallenge.isConsecutive('2028-02-28', '2028-02-29'), isTrue);
      expect(DailyChallenge.isConsecutive('2028-02-29', '2028-03-01'), isTrue);
    });
  });

  group('question set', () {
    test('is identical for the same day', () {
      final first = DailyChallenge.flagsFor(countries, dayId: '2026-08-12');
      final second = DailyChallenge.flagsFor(countries, dayId: '2026-08-12');

      expect(first.map((c) => c.cca2).toList(),
          second.map((c) => c.cca2).toList());
    });

    test('does not depend on the order countries were loaded in', () {
      // A second device could hold the list in any order; the challenge must
      // not.
      final shuffled = List<Country>.from(countries.reversed);
      final fromSorted = DailyChallenge.flagsFor(countries, dayId: '2026-08-12');
      final fromShuffled = DailyChallenge.flagsFor(shuffled, dayId: '2026-08-12');

      expect(fromShuffled.map((c) => c.cca2).toList(),
          fromSorted.map((c) => c.cca2).toList());
    });

    test('changes from day to day', () {
      final days = ['2026-08-10', '2026-08-11', '2026-08-12', '2026-08-13'];
      final sets = days
          .map((d) => DailyChallenge.flagsFor(countries, dayId: d)
              .map((c) => c.cca2)
              .join(','))
          .toSet();

      expect(sets, hasLength(days.length));
    });

    test('is ten distinct flags', () {
      final flags = DailyChallenge.flagsFor(countries, dayId: '2026-08-12');

      expect(flags, hasLength(DailyChallenge.questionCount));
      expect(flags.map((c) => c.cca2).toSet(), hasLength(flags.length));
    });

    test('survives a country list smaller than the challenge', () {
      final tiny = countries.take(3).toList();
      expect(DailyChallenge.flagsFor(tiny, dayId: '2026-08-12'), hasLength(3));
      expect(DailyChallenge.flagsFor(const [], dayId: '2026-08-12'), isEmpty);
    });
  });

  group('options', () {
    test('are identical for the same day and answer', () {
      final answer = countries.firstWhere((c) => c.cca2 == 'FR');
      final first = DailyChallenge.optionsFor(countries, answer, dayId: '2026-08-12');
      final second = DailyChallenge.optionsFor(countries, answer, dayId: '2026-08-12');

      expect(first.map((c) => c.cca2).toList(),
          second.map((c) => c.cca2).toList());
    });

    test('contain the answer exactly once and no duplicates', () {
      for (final answer in DailyChallenge.flagsFor(countries, dayId: '2026-08-12')) {
        final options =
            DailyChallenge.optionsFor(countries, answer, dayId: '2026-08-12');
        final codes = options.map((c) => c.cca2).toList();

        expect(codes, hasLength(DailyChallenge.choicesCount));
        expect(codes.toSet(), hasLength(DailyChallenge.choicesCount));
        expect(codes.where((c) => c == answer.cca2), hasLength(1));
      }
    });
  });

  group('played through the engine', () {
    test('asks the day\'s flags in the day\'s order', () {
      final questions = DailyChallenge.flagsFor(countries, dayId: '2026-08-12');
      final engine = GameEngine(
        countries,
        GameConfig(
          mode: GameMode.quiz,
          questionCount: questions.length,
          choicesCount: DailyChallenge.choicesCount,
        ),
        fixedQuestions: questions,
      );

      final asked = <String>[];
      for (var round = engine.getNextRound();
          round != null;
          round = engine.getNextRound()) {
        asked.add(round.correctCountry.cca2);
      }

      expect(asked, questions.map((c) => c.cca2).toList());
    });

    test('serves the same answer options on every device', () {
      final questions = DailyChallenge.flagsFor(countries, dayId: '2026-08-12');

      List<List<String>> optionsFromAFreshEngine() {
        final engine = GameEngine(
          // Deliberately a different input order, as another device might hold.
          List.of(countries.reversed),
          GameConfig(
            mode: GameMode.quiz,
            questionCount: questions.length,
            choicesCount: DailyChallenge.choicesCount,
          ),
          fixedQuestions: questions,
          dailyDayId: '2026-08-12',
        );
        final all = <List<String>>[];
        for (var r = engine.getNextRound(); r != null; r = engine.getNextRound()) {
          all.add(r.options.map((c) => c.cca2).toList());
        }
        return all;
      }

      expect(optionsFromAFreshEngine(), optionsFromAFreshEngine());
    });

    test('ignores difficulty — everyone gets the same flags', () {
      final questions = DailyChallenge.flagsFor(countries, dayId: '2026-08-12');
      final engine = GameEngine(
        countries,
        GameConfig(
          mode: GameMode.quiz,
          questionCount: questions.length,
          difficulty: Difficulty.easy,
        ),
        fixedQuestions: questions,
      );

      expect(engine.totalQuestions, questions.length);
      expect(engine.getNextRound()!.correctCountry.cca2, questions.first.cca2);
    });
  });
}
