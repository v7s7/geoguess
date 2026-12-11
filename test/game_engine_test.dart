// Exercises the engine that every mode runs on, against the real bundled
// country list rather than fixtures — a difficulty bucket that no longer
// matches any shipped country would pass a fixture test and break the game.

import 'package:flutter_test/flutter_test.dart';

import 'package:geoguess_flags/game/rounds.dart';
import 'package:geoguess_flags/models/country.dart';
import 'package:geoguess_flags/models/country_difficulty.dart';
import 'package:geoguess_flags/models/game_config.dart';
import 'package:geoguess_flags/services/country_api.dart';

Future<List<Country>> loadCountries() => CountryApi().fetchCountries();

List<Country> drain(GameEngine engine) {
  final rounds = <Country>[];
  for (var round = engine.getNextRound(); round != null; round = engine.getNextRound()) {
    rounds.add(round.correctCountry);
  }
  return rounds;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<Country> countries;

  setUpAll(() async {
    countries = await loadCountries();
  });

  group('question pool', () {
    test('never repeats a country inside one game', () {
      final engine = GameEngine(
        countries,
        GameConfig(mode: GameMode.quiz, questionCount: 60),
      );
      final asked = drain(engine);

      expect(asked, hasLength(60));
      expect(asked.map((c) => c.cca2).toSet(), hasLength(60));
    });

    test('caps the game at the pool size when asked for more', () {
      final engine = GameEngine(
        countries,
        GameConfig(mode: GameMode.quiz, questionCount: 10000),
      );

      expect(engine.totalQuestions, countries.length);
      expect(drain(engine), hasLength(countries.length));
    });

    test('runs dry rather than looping forever', () {
      final engine = GameEngine(
        countries,
        GameConfig(mode: GameMode.quiz, questionCount: 3),
      );
      drain(engine);

      expect(engine.getNextRound(), isNull);
    });
  });

  group('difficulty', () {
    test('easy asks only well-known flags', () {
      final engine = GameEngine(
        countries,
        GameConfig(
          mode: GameMode.quiz,
          questionCount: 500,
          difficulty: Difficulty.easy,
        ),
      );

      final asked = drain(engine);
      expect(asked, isNotEmpty);
      expect(asked.every((c) => CountryDifficulty.isEasy(c.cca2)), isTrue);
    });

    test('medium asks only medium flags', () {
      final engine = GameEngine(
        countries,
        GameConfig(
          mode: GameMode.quiz,
          questionCount: 500,
          difficulty: Difficulty.medium,
        ),
      );

      final asked = drain(engine);
      expect(asked, isNotEmpty);
      expect(asked.every((c) => CountryDifficulty.isMedium(c.cca2)), isTrue);
    });

    test('hard asks only flags outside the easy and medium sets', () {
      final engine = GameEngine(
        countries,
        GameConfig(
          mode: GameMode.quiz,
          questionCount: 500,
          difficulty: Difficulty.hard,
        ),
      );

      final asked = drain(engine);
      expect(asked, isNotEmpty);
      expect(asked.every((c) => CountryDifficulty.isHard(c.cca2)), isTrue);
    });

    test('every difficulty has enough countries to fill a 10-flag game', () {
      for (final difficulty in Difficulty.values) {
        final engine = GameEngine(
          countries,
          GameConfig(
            mode: GameMode.quiz,
            questionCount: 10,
            difficulty: difficulty,
          ),
        );
        expect(engine.totalQuestions, 10, reason: 'difficulty $difficulty');
      }
    });
  });

  group('answer options', () {
    test('always include the answer exactly once, with no duplicates', () {
      final engine = GameEngine(
        countries,
        GameConfig(mode: GameMode.quiz, questionCount: 80, choicesCount: 4),
      );

      for (var round = engine.getNextRound();
          round != null;
          round = engine.getNextRound()) {
        final codes = round.options.map((c) => c.cca2).toList();

        expect(codes, hasLength(4));
        expect(codes.toSet(), hasLength(4), reason: 'duplicate option offered');
        expect(codes.where((c) => c == round!.correctCountry.cca2), hasLength(1));
      }
    });

    test('honours a wider choice count', () {
      final engine = GameEngine(
        countries,
        GameConfig(mode: GameMode.quiz, questionCount: 20, choicesCount: 6),
      );

      final round = engine.getNextRound()!;
      expect(round.options, hasLength(6));
    });

    test('type mode and practice mode offer no options', () {
      final typing = GameEngine(
        countries,
        GameConfig(mode: GameMode.quiz, questionCount: 5, choicesCount: 0),
      );
      final practice = GameEngine(
        countries,
        GameConfig(mode: GameMode.practice, questionCount: 5),
      );

      expect(typing.getNextRound()!.options, isEmpty);
      expect(practice.getNextRound()!.options, isEmpty);
    });

    test('easy games still draw distractors from the whole world', () {
      // Regression guard: if distractors were ever filtered by difficulty, an
      // easy game would offer four famous flags and become guessable by
      // elimination.
      final engine = GameEngine(
        countries,
        GameConfig(
          mode: GameMode.quiz,
          questionCount: 40,
          choicesCount: 4,
          difficulty: Difficulty.easy,
        ),
      );

      var sawNonEasyDistractor = false;
      for (var round = engine.getNextRound();
          round != null;
          round = engine.getNextRound()) {
        if (round.options.any((c) =>
            c.cca2 != round!.correctCountry.cca2 &&
            !CountryDifficulty.isEasy(c.cca2))) {
          sawNonEasyDistractor = true;
          break;
        }
      }

      expect(sawNonEasyDistractor, isTrue);
    });
  });

  group('capitals content', () {
    test('a plain GameConfig still plays flags', () {
      final config = GameConfig(mode: GameMode.quiz, questionCount: 10);
      expect(config.content, QuizContent.flags);
    });

    test('the pool skips countries without a capital', () {
      final engine = GameEngine(
        countries,
        GameConfig(
          mode: GameMode.quiz,
          questionCount: 10000,
          content: QuizContent.capitals,
        ),
      );

      final withCapital = countries.where((c) => c.hasCapital).length;
      expect(withCapital, lessThan(countries.length),
          reason: 'the dataset should contain capital-less territories, '
              'or this test guards nothing');
      expect(engine.totalQuestions, withCapital);
      expect(drain(engine).every((c) => c.hasCapital), isTrue);
    });

    test('options never show the same capital twice, in either language', () {
      final engine = GameEngine(
        countries,
        GameConfig(
          mode: GameMode.quiz,
          questionCount: 10000,
          choicesCount: 6,
          content: QuizContent.capitals,
        ),
      );

      for (var round = engine.getNextRound();
          round != null;
          round = engine.getNextRound()) {
        expect(round.options, hasLength(6));
        expect(round.options.every((c) => c.hasCapital), isTrue);
        expect(round.options.map((c) => c.capital).toSet(), hasLength(6),
            reason: 'duplicate English capital among the options');
        expect(round.options.map((c) => c.capitalAr).toSet(), hasLength(6),
            reason: 'duplicate Arabic capital among the options');
        expect(
            round.options
                .where((c) => c.cca2 == round!.correctCountry.cca2),
            hasLength(1));
      }
    });

    test('typed capitals are accepted in English and in Arabic', () {
      final france = countries.firstWhere((c) => c.cca2 == 'FR');
      expect(typedCapitalMatches(france, '  paris '), isTrue);
      expect(typedCapitalMatches(france, 'باريس'), isTrue);
      expect(typedCapitalMatches(france, 'London'), isFalse);

      // The Arabic normalization rules apply to capitals too — a dropped
      // ta marbuta must not cost the point.
      final egypt = countries.firstWhere((c) => c.cca2 == 'EG');
      expect(typedCapitalMatches(egypt, 'القاهره'), isTrue);
      expect(typedCapitalMatches(egypt, 'Cairo'), isTrue);

      // Stored spellings may carry tashkeel (عمّان) but typed answers never
      // do — the diacritics must not cost the point either.
      final jordan = countries.firstWhere((c) => c.cca2 == 'JO');
      expect(typedCapitalMatches(jordan, 'عمان'), isTrue);
    });
  });

  group('review mode', () {
    test('asks exactly the mistaken countries', () {
      final mistakes = countries.take(7).toList();
      final engine = GameEngine(
        mistakes,
        GameConfig(
          mode: GameMode.quiz,
          questionCount: mistakes.length,
          isReviewMode: true,
        ),
      );

      final asked = drain(engine).map((c) => c.cca2).toSet();
      expect(asked, mistakes.map((c) => c.cca2).toSet());
    });
  });
}
