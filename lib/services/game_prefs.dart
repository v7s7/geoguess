import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_config.dart';

/// Remembers how the player likes to play, so Quick Play can start a game in
/// one tap instead of asking the same six questions every time.
class GamePrefs {
  static const _kQuestionCount = 'quick_question_count';
  static const _kChoicesCount = 'quick_choices_count';
  static const _kTimerSeconds = 'quick_timer_seconds';
  static const _kDifficulty = 'quick_difficulty';
  static const _kRegionHint = 'quick_region_hint';
  static const _kCapitalHint = 'quick_capital_hint';
  static const _kMode = 'quick_mode';
  static const _kContent = 'quick_content';

  /// Sensible first-run defaults: short enough to finish, four choices, no
  /// clock, every country in play.
  static GameConfig get defaults => GameConfig(
        mode: GameMode.quiz,
        questionCount: 10,
        choicesCount: 4,
        difficulty: Difficulty.all,
      );

  static Future<GameConfig> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!prefs.containsKey(_kQuestionCount)) return defaults;

      final timer = prefs.getInt(_kTimerSeconds) ?? 0;
      return GameConfig(
        mode: GameMode.values[
            (prefs.getInt(_kMode) ?? GameMode.quiz.index).clamp(0, GameMode.values.length - 1)],
        questionCount: prefs.getInt(_kQuestionCount) ?? 10,
        choicesCount: prefs.getInt(_kChoicesCount) ?? 4,
        timerSeconds: timer > 0 ? timer : null,
        difficulty: Difficulty.values[(prefs.getInt(_kDifficulty) ?? Difficulty.all.index)
            .clamp(0, Difficulty.values.length - 1)],
        showRegionHint: prefs.getBool(_kRegionHint) ?? false,
        showCapitalHint: prefs.getBool(_kCapitalHint) ?? false,
        content: QuizContent.values[
            (prefs.getInt(_kContent) ?? QuizContent.flags.index)
                .clamp(0, QuizContent.values.length - 1)],
      );
    } catch (_) {
      return defaults;
    }
  }

  static Future<void> save(GameConfig config) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kMode, config.mode.index);
      await prefs.setInt(_kQuestionCount, config.questionCount);
      await prefs.setInt(_kChoicesCount, config.choicesCount);
      await prefs.setInt(_kTimerSeconds, config.timerSeconds ?? 0);
      await prefs.setInt(_kDifficulty, config.difficulty.index);
      await prefs.setBool(_kRegionHint, config.showRegionHint);
      await prefs.setBool(_kCapitalHint, config.showCapitalHint);
      await prefs.setInt(_kContent, config.content.index);
    } catch (_) {
      // Not being able to remember the settings is not worth failing a game
      // start over — the player just sees defaults next time.
    }
  }
}
