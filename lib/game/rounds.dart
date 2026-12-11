import 'dart:math';
import '../models/country.dart';
import 'daily_challenge.dart';
import '../models/game_config.dart';
import '../models/country_difficulty.dart';

class RoundData {
  final Country correctCountry;
  final List<Country> options; // Empty for practice mode or text mode

  RoundData({required this.correctCountry, required this.options});
}

class GameEngine {
  final List<Country> _allCountries;
  final GameConfig _config;
  final Random _rnd = Random();

  List<Country> _shuffledPool = [];
  int _currentIndex = 0;

  /// [fixedQuestions] pins the questions and their order — used by the Daily
  /// Challenge, where every player must get the same flags in the same
  /// sequence. Distractors still come from [_allCountries], so the wrong
  /// answers stay drawn from the whole world rather than from the ten
  /// questions.
  /// `2026-08-13` when this is the Daily Challenge. The answer options are then
  /// derived from the date too, so everyone competing on the day's board is
  /// picking from the *same four names* — otherwise one player gets Norway
  /// against three Pacific islands and another gets it against Iceland,
  /// Finland and Denmark, and the shared score means nothing.
  final String? _dailyDayId;

  GameEngine(
    this._allCountries,
    this._config, {
    List<Country>? fixedQuestions,
    String? dailyDayId,
  }) : _dailyDayId = dailyDayId {
    if (fixedQuestions != null && fixedQuestions.isNotEmpty) {
      _shuffledPool = List<Country>.from(fixedQuestions);
      return;
    }

    // A capitals question about a country with no capital has no answer, so
    // those countries never enter the pool.
    final base = _config.content == QuizContent.capitals
        ? _allCountries.where((c) => c.hasCapital).toList()
        : _allCountries;

    // Filter by difficulty before creating pool
    List<Country> filtered;
    switch (_config.difficulty) {
      case Difficulty.easy:
        filtered = base.where((c) => CountryDifficulty.isEasy(c.cca2)).toList();
        break;
      case Difficulty.medium:
        filtered = base.where((c) => CountryDifficulty.isMedium(c.cca2)).toList();
        break;
      case Difficulty.hard:
        filtered = base.where((c) => CountryDifficulty.isHard(c.cca2)).toList();
        break;
      case Difficulty.all:
        filtered = base;
        break;
    }
    // Fallback to all if filtered is empty
    if (filtered.isEmpty) filtered = base;
    _shuffledPool = List.from(filtered)..shuffle(_rnd);
    
    int limit = _config.questionCount;
    // Cap questions based on available pool
    if (limit > _shuffledPool.length) limit = _shuffledPool.length;
    _shuffledPool = _shuffledPool.take(limit).toList();
  }

  int get totalQuestions => _shuffledPool.length;

  RoundData? getNextRound() {
    if (_currentIndex >= _shuffledPool.length) return null;

    final correct = _shuffledPool[_currentIndex];
    List<Country> options = [];

    // Only generate options in Quiz Mode with at least 1 choice.
    // choices == 0 means Text Mode — skip this block, leaving options empty.
    if (_config.mode == GameMode.quiz && _config.choicesCount >= 1) {
      final dayId = _dailyDayId;
      if (dayId != null) {
        options = DailyChallenge.optionsFor(
          _allCountries,
          correct,
          dayId: dayId,
          count: _config.choicesCount,
        );
        _currentIndex++;
        return RoundData(correctCountry: correct, options: options);
      }

      final distractors = List<Country>.from(_allCountries)
        ..removeWhere((c) => c.cca2 == correct.cca2)
        ..shuffle(_rnd);

      // Safety check: Ensure we don't ask for more distractors than exist
      int countToTake = _config.choicesCount - 1;
      if (countToTake > distractors.length) countToTake = distractors.length;

      if (_config.content == QuizContent.capitals) {
        // Buttons show capital names, so two countries sharing one — Kingston
        // is both Jamaica's and Norfolk Island's — would paint the same answer
        // twice. Skip any country whose capital, in either language, is
        // already on offer.
        final used = <String>{correct.capital, correct.capitalAr};
        options = [];
        for (final c in distractors) {
          if (options.length >= countToTake) break;
          if (!c.hasCapital) continue;
          if (used.contains(c.capital) || used.contains(c.capitalAr)) continue;
          used.add(c.capital);
          used.add(c.capitalAr);
          options.add(c);
        }
      } else {
        options = distractors.take(countToTake).toList();
      }
      options.add(correct);
      options.shuffle(_rnd);
    }

    _currentIndex++;
    return RoundData(correctCountry: correct, options: options);
  }
}

/// How text mode forgives a typed answer: case, stray spaces, and the Arabic
/// letter variants (hamza forms, ta marbuta, alif maqsura) that no player
/// should lose a point over. Shared by the game page and the engine tests so
/// the two can never drift apart.
String normalizeTypedAnswer(String input) {
  String text = input.trim().toLowerCase();
  // Tashkeel is display sugar (عمّان) — mobile keyboards never emit it, so
  // stored data may carry it but a typed answer will not.
  text = text.replaceAll(RegExp(r'[ً-ْٰ]'), '');
  text = text.replaceAll(RegExp(r'[أإآ]'), 'ا');
  text = text.replaceAll('ة', 'ه');
  text = text.replaceAll('ى', 'ي');
  text = text.replaceAll(RegExp(r'\s+'), ' ');
  return text;
}

/// Text-mode check for a capitals question. Unlike country names, which are
/// matched only in the interface language, a typed capital is accepted in
/// either language — players often know "London" but play in Arabic.
bool typedCapitalMatches(Country country, String typed) {
  final input = normalizeTypedAnswer(typed);
  return input == normalizeTypedAnswer(country.capital) ||
      input == normalizeTypedAnswer(country.capitalAr);
}