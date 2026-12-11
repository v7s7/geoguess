enum GameMode { practice, quiz }

enum Difficulty { easy, medium, hard, all }

/// What a question asks about. Flags is the default so every existing call
/// site and saved preference keeps starting the classic game.
enum QuizContent { flags, capitals }

class GameConfig {
  final GameMode mode;
  final int questionCount;
  final int choicesCount;
  final int? timerSeconds;
  final bool isReviewMode;
  // NEW FIELDS
  final bool showRegionHint;
  final bool showCapitalHint;
  final Difficulty difficulty;
  final QuizContent content;

  GameConfig({
    required this.mode,
    required this.questionCount,
    this.choicesCount = 4,
    this.timerSeconds,
    this.isReviewMode = false,
    this.showRegionHint = false, // Default off
    this.showCapitalHint = false, // Default off
    this.difficulty = Difficulty.all,
    this.content = QuizContent.flags,
  });
}
