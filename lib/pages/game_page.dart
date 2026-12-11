import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:geoguess_flags/l10n/app_localizations.dart';
import '../game/rounds.dart';
import '../game/scoring.dart';
import '../models/country.dart';
import '../models/game_config.dart';
import '../models/daily_quest.dart';
import '../services/analytics_service.dart';
import '../services/auth_service.dart';
import '../services/daily_challenge_service.dart';
import '../services/mistakes_provider.dart';
import '../services/haptics_service.dart';
import '../services/user_service.dart';
import '../theme/app_theme.dart';
import '../widgets/flag_box.dart';
import '../widgets/quest_popup.dart';
import 'result_page.dart';
import '../theme/app_icons.dart';

class GamePage extends StatefulWidget {
  final List<Country> countries;
  final GameConfig config;
  /// Optional callback invoked with the final score and correct answer count when the game ends.
  final void Function(int score, int correctAnswers)? onFinished;
  /// When set (e.g. 'Africa'), ResultPage shows continent star rating.
  final String? continentName;

  /// Pins the questions and their order. Set by the Daily Challenge so every
  /// player answers the same flags; distractors still come from [countries].
  final List<Country>? fixedQuestions;

  /// `2026-08-12` when this run is today's Daily Challenge. Switches the header
  /// and turns the result screen into the daily recap (streak, rank, no replay).
  final String? dailyDayId;

  const GamePage({
    super.key,
    required this.countries,
    required this.config,
    this.onFinished,
    this.continentName,
    this.fixedQuestions,
    this.dailyDayId,
  });

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> with SingleTickerProviderStateMixin {
  late GameEngine _engine;
  RoundData? _currentRound;

  int _score = 0;
  int _questionIndex = 0;
  int _correctCount = 0;
  int _streak = 0;
  int _maxStreak = 0;

  bool _answered = false;
  Country? _selectedOption;
  bool _isCorrect = false;
  String? _feedbackMessage;

  // Points pop-up
  int? _lastPoints;
  bool _showPointsPop = false;

  // Timer
  Timer? _timer;
  int _timeLeft = 0;

  // Auto-advance after answer
  Timer? _advanceTimer;

  final TextEditingController _typeController = TextEditingController();

  /// Wall-clock start, used as the Daily Challenge tie-breaker.
  final Stopwatch _elapsed = Stopwatch();

  /// _finishGame can be entered twice — the close button while a question timer
  /// is about to fire, or a double-tap on the confirm dialog. Without this the
  /// game is recorded twice: doubled score, two games played, quest progress
  /// counted twice, and two result screens pushed.
  bool _finishing = false;

  /// Per-question outcome, in order — becomes the shareable 🟩/⬜ grid.
  final List<bool> _outcomes = [];

  @override
  void initState() {
    super.initState();
    _engine = GameEngine(
      widget.countries,
      widget.config,
      fixedQuestions: widget.fixedQuestions,
      dailyDayId: widget.dailyDayId,
    );
    _elapsed.start();
    unawaited(AnalyticsService().gameStarted(
      mode: widget.config.mode.name,
      questionCount: widget.config.questionCount,
    ));
    _nextRound();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _advanceTimer?.cancel();
    _typeController.dispose();
    super.dispose();
  }

  void _nextRound() {
    _timer?.cancel();
    _advanceTimer?.cancel();
    _typeController.clear();
    setState(() {
      _currentRound = _engine.getNextRound();
      _answered = false;
      _feedbackMessage = null;
      _selectedOption = null;
      _lastPoints = null;
      _showPointsPop = false;
      _questionIndex++;

      if (_currentRound == null) {
        _finishGame(); // async, fire-and-forget is fine here
      } else if (widget.config.timerSeconds != null) {
        _timeLeft = widget.config.timerSeconds!;
        _startTimer();
      }
    });
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_timeLeft > 0) {
        setState(() => _timeLeft--);
      } else {
        _submitAnswer(timeOut: true);
      }
    });
  }

  bool get _isCapitals => widget.config.content == QuizContent.capitals;

  void _submitAnswer({
    bool? known,
    Country? selected,
    String? typedText,
    bool timeOut = false,
  }) {
    if (_answered) return;
    _timer?.cancel();

    final mistakesProv = Provider.of<MistakesProvider>(context, listen: false);
    final l10n = AppLocalizations.of(context)!;
    final haptics = HapticsService();

    bool correct = false;
    if (timeOut) {
      correct = false;
    } else if (widget.config.mode == GameMode.practice) {
      correct = known == true;
    } else if (widget.config.choicesCount == 0 && typedText != null) {
      if (_isCapitals) {
        correct = typedCapitalMatches(_currentRound!.correctCountry, typedText);
      } else {
        final userInput = normalizeTypedAnswer(typedText);
        final answer = normalizeTypedAnswer(
            _currentRound!.correctCountry.localizedName(context));
        correct = userInput == answer;
      }
    } else {
      correct = selected!.cca2 == _currentRound!.correctCountry.cca2;
    }

    _outcomes.add(correct);

    // Calculate points
    int points = 0;
    if (correct) {
      haptics.correct();
      points = Scoring.calculate(
        streak: _streak,
        secondsLeft: _timeLeft,
        hasTimer: widget.config.timerSeconds != null,
      );
      _streak++;
      if (_streak > _maxStreak) _maxStreak = _streak;
      _correctCount++;
      _score += points;
    } else {
      haptics.wrong();
      _streak = 0;
    }

    // Mistakes tracking
    if (!correct) {
      mistakesProv.addMistake(_currentRound!.correctCountry.cca2);
    } else if (correct && widget.config.isReviewMode) {
      mistakesProv.removeMistake(_currentRound!.correctCountry.cca2);
    }

    setState(() {
      _answered = true;
      _isCorrect = correct;
      _selectedOption = selected;
      _lastPoints = correct ? points : null;
      _showPointsPop = correct;

      // In a capitals game the missed answer is the capital, not the country —
      // the country was the question.
      final correctName = _isCapitals
          ? _currentRound!.correctCountry.localizedCapital(context)
          : _currentRound!.correctCountry.localizedName(context);
      if (!correct && !timeOut) {
        _feedbackMessage = '${l10n.correctAnswerIs} $correctName';
      } else if (timeOut) {
        _feedbackMessage = '${l10n.timesUp} — $correctName';
      } else if (widget.config.isReviewMode) {
        _feedbackMessage = l10n.mistakesCleared;
      }
    });

    // Auto-advance after 1.4 s
    _advanceTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) _nextRound();
    });
  }

  /// [quit] marks an early exit via the close button rather than answering the
  /// last question. It matters for the Daily Challenge: recording a quit would
  /// consume the player's single attempt for the day and hand them a streak for
  /// a game they never played.
  Future<void> _finishGame({bool quit = false}) async {
    if (_finishing) return;
    _finishing = true;

    // Stop anything that could re-enter while the async recording runs.
    _timer?.cancel();
    _advanceTimer?.cancel();
    final played = _questionIndex > _engine.totalQuestions
        ? _engine.totalQuestions
        : _questionIndex - 1;
    HapticsService().success();

    // Calculate continent stars BEFORE async work, so we can pass to ResultPage
    int? continentStars;
    if (widget.continentName != null && played > 0) {
      final accuracy = _correctCount / played;
      continentStars = accuracy >= 0.9 ? 3 : accuracy >= 0.7 ? 2 : accuracy >= 0.5 ? 1 : 0;
    }

    _elapsed.stop();
    // A game abandoned before a single answer is not a game: recording it
    // handed out quest progress and counted toward the 50-game achievement,
    // which made both farmable by starting and quitting on repeat.
    final newAchievements =
        played > 0 ? await _recordGameAchievements(played) : <String>[];
    if (!quit) {
      unawaited(AnalyticsService().gameFinished(
        mode: widget.config.mode.name,
        score: _score,
        correct: _correctCount,
        total: _engine.totalQuestions,
      ));
    }
    widget.onFinished?.call(_score, _correctCount);

    final daily = quit ? null : await _recordDailyResult(played);

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ResultPage(
          score: _score,
          totalQuestions: _engine.totalQuestions,
          playedQuestions: played,
          correctAnswers: _correctCount,
          maxStreak: _maxStreak,
          newlyUnlockedAchievements: newAchievements,
          continentName: widget.continentName,
          continentEarnedStars: continentStars,
          dailyStreak: daily?.streak,
          dailyRank: daily?.rank,
          // The daily challenge is one attempt a day, so there is nothing to
          // replay — the result screen shows the board instead.
          onPlayAgain: widget.dailyDayId != null
              ? null
              : (ctx) => Navigator.pushReplacement(
                    ctx,
                    MaterialPageRoute(
                      builder: (_) => GamePage(
                        countries: widget.countries,
                        config: widget.config,
                        continentName: widget.continentName,
                        onFinished: widget.onFinished,
                      ),
                    ),
                  ),
        ),
      ),
    );
  }

  /// Saves a Daily Challenge run and, when signed in, publishes it to the day's
  /// board. Returns null for ordinary games.
  /// [rank] is null when the player is signed out — the result screen shows
  /// the sign-in prompt for that case, and a resolved-null Future instead
  /// silently rendered "saved on this device" and hid the best sign-up ask in
  /// the app.
  Future<({int streak, Future<int?>? rank})?> _recordDailyResult(int played) async {
    final dayId = widget.dailyDayId;
    if (dayId == null) return null;

    final service = context.read<DailyChallengeService>();
    final result = DailyResult(
      dayId: dayId,
      score: _score,
      correct: _correctCount,
      total: _engine.totalQuestions,
      elapsedMs: _elapsed.elapsedMilliseconds,
      results: List.unmodifiable(_outcomes),
    );

    final streak = await service.recordResult(result);

    if (!mounted) return (streak: streak, rank: null);

    final auth = context.read<AuthService>();
    final uid = auth.uid;
    if (uid == null) return (streak: streak, rank: null);

    // The streak lives on the Daily Challenge, so this is the only place that
    // advances the stored streak and the streak badges. Ordinary quizzes,
    // Speed and Continent battles deliberately do not.
    final userSvc = UserService();
    final serverStreak = await userSvc.updateStreak(uid);
    // The local streak knows about purchased freezes bridging missed days;
    // the Firestore one does not and resets. Badges must honor the bridge
    // the player paid for, so gate on whichever streak is longer.
    final badgeStreak = streak > serverStreak ? streak : serverStreak;
    if (badgeStreak >= 3) await userSvc.unlockAchievement(uid, 'streak_3');
    if (badgeStreak >= 7) await userSvc.unlockAchievement(uid, 'streak_7');
    if (badgeStreak >= 30) await userSvc.unlockAchievement(uid, 'streak30');

    final dailyDone =
        await userSvc.updateQuestProgress(uid, QuestType.dailyChallenge, 1);
    if (dailyDone.isNotEmpty && mounted) {
      final todayQuests = QuestDefinitions.getForToday();
      QuestPopup.showAll(
          context, todayQuests.where((q) => dailyDone.contains(q.id)).toList());
    }
    if (!mounted) return (streak: streak, rank: null);

    // Deliberately not awaited: the result screen shows immediately and fills
    // the rank in when the network answers.
    final rank = service.submitToBoard(
      result: result,
      uid: uid,
      username: auth.displayName ?? 'Player',
    );
    return (streak: streak, rank: rank);
  }

  /// Records game result and achievements, returns list of newly unlocked achievement IDs.
  Future<List<String>> _recordGameAchievements(int played) async {
    final uid = context.read<AuthService>().uid;
    if (uid == null) return [];
    final userSvc = UserService();
    final unlocked = <String>[];

    // Count as "won" if the player answered at least 60% correctly (2+ stars)
    final won = played > 0 && (_correctCount / played) >= 0.6;
    await userSvc.recordGameResult(uid: uid, score: _score, won: won);
    // No streak here: the streak belongs to the Daily Challenge alone, so an
    // ordinary quiz must not extend it. See _recordDailyResult.
    // Quest updates
    final completedQuests = <DailyQuest>[];

    final playCompleted = await userSvc.updateQuestProgress(uid, QuestType.playGames, 1);
    if (playCompleted.isNotEmpty) {
      final todayQuests = QuestDefinitions.getForToday();
      completedQuests.addAll(
        todayQuests.where((q) => playCompleted.contains(q.id)));
    }
    if (_correctCount > 0) {
      final answerCompleted = await userSvc.updateQuestProgress(uid, QuestType.correctAnswers, _correctCount);
      if (answerCompleted.isNotEmpty) {
        final todayQuests = QuestDefinitions.getForToday();
        completedQuests.addAll(
          todayQuests.where((q) => answerCompleted.contains(q.id)));
      }
    }
    if (_maxStreak >= 10) {
      final streakCompleted =
          await userSvc.updateQuestProgress(uid, QuestType.answerStreak, 1);
      if (streakCompleted.isNotEmpty) {
        final todayQuests = QuestDefinitions.getForToday();
        completedQuests.addAll(
            todayQuests.where((q) => streakCompleted.contains(q.id)));
      }
    }
    if (_score >= 800) {
      final scoreCompleted =
          await userSvc.updateQuestProgress(uid, QuestType.scoreInGame, 1);
      if (scoreCompleted.isNotEmpty) {
        final todayQuests = QuestDefinitions.getForToday();
        completedQuests.addAll(
            todayQuests.where((q) => scoreCompleted.contains(q.id)));
      }
    }
    if (_isCapitals) {
      final capitalsCompleted =
          await userSvc.updateQuestProgress(uid, QuestType.capitalsGames, 1);
      if (capitalsCompleted.isNotEmpty) {
        final todayQuests = QuestDefinitions.getForToday();
        completedQuests.addAll(
            todayQuests.where((q) => capitalsCompleted.contains(q.id)));
      }
    }

    // Show quest completion popups after all async work, before returning
    if (completedQuests.isNotEmpty && mounted) {
      QuestPopup.showAll(context, completedQuests);
    }

    Future<void> tryUnlock(String id) async {
      if (await userSvc.unlockAchievement(uid, id)) unlocked.add(id);
    }

    await tryUnlock('first_game');

    // Perfect score — every question answered correctly
    if (played > 0 && _correctCount == played) await tryUnlock('perfect_score');

    if (_maxStreak >= 15) await tryUnlock('streak_master');

    if (_isCapitals) {
      final capitalsTotal = await userSvc.incrementCapitalsGames(uid);
      if (capitalsTotal >= 10) await tryUnlock('capital_scholar');
    }

    // World master
    if (_engine.totalQuestions >= widget.countries.length && widget.countries.length > 200) {
      await tryUnlock('world_master');
    }

    // Quiz master: 50 games played
    final profile = await userSvc.getProfile(uid);
    if ((profile?.gamesPlayed ?? 0) >= 50) await tryUnlock('quiz_master');
    if ((profile?.gamesPlayed ?? 0) >= 100) await tryUnlock('games100');

    // Review cleared
    if (widget.config.isReviewMode) {
      if (!mounted) return unlocked;
      final mp = context.read<MistakesProvider>();
      if (mp.mistakenCca2s.isEmpty) await tryUnlock('review_cleared');
    }

    return unlocked;
  }

  Future<bool> _onWillPop() async {
    final l10n = AppLocalizations.of(context)!;

    // Freeze the clock while the dialog is up: it used to keep ticking, so a
    // question could time out and advance underneath the confirmation. It is
    // restarted below if the player decides to carry on.
    final wasRunning = _timer?.isActive ?? false;
    _timer?.cancel();

    final quit = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(l10n.endGame),
            content: Text(l10n.endGameConfirm),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(l10n.yes),
              ),
            ],
          ),
        ) ??
        false;

    // Carrying on: give the question its clock back, or it would sit at the
    // frozen number forever and never time out.
    if (!quit && wasRunning && mounted && !_answered) _startTimer();
    return quit;
  }

  double get _timerProgress {
    if (widget.config.timerSeconds == null) return 1.0;
    return _timeLeft / widget.config.timerSeconds!;
  }

  Color get _timerColor {
    if (_timerProgress > 0.5) return AppColors.success;
    if (_timerProgress > 0.25) return AppColors.warning;
    return AppColors.error;
  }

  @override
  Widget build(BuildContext context) {
    if (_currentRound == null) return const Scaffold();
    final l10n = AppLocalizations.of(context)!;
    final hasTimer = widget.config.timerSeconds != null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _onWillPop() && context.mounted) {
          _finishGame(quit: true);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.bgOf(context),
        body: Column(
          children: [
            // ── Timer bar (full width, very top) ─────────────
            if (hasTimer)
              AnimatedContainer(
                duration: const Duration(milliseconds: 100),
                height: 4,
                child: LinearProgressIndicator(
                  value: _timerProgress,
                  backgroundColor: AppColors.borderOf(context),
                  valueColor: AlwaysStoppedAnimation<Color>(_timerColor),
                  minHeight: 4,
                ),
              ),

            // ── Header ──────────────────────────────────────
            SafeArea(
              bottom: false,
              top: !hasTimer,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
                child: Row(
                  children: [
                    // Back / close
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 22),
                      color: AppColors.inkSoftOf(context),
                      onPressed: () async {
                        if (await _onWillPop() && context.mounted) {
                          _finishGame(quit: true);
                        }
                      },
                    ),

                    // Progress
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            '${_questionIndex > _engine.totalQuestions ? _engine.totalQuestions : _questionIndex} / ${_engine.totalQuestions}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.inkSoftOf(context),
                            ),
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: (_questionIndex - 1) / _engine.totalQuestions,
                              backgroundColor: AppColors.borderOf(context),
                              valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                              minHeight: 4,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 8),

                    // Streak
                    if (_streak >= 2)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(AppIcons.streak, size: 13, color: AppColors.warning),
                            const SizedBox(width: 3),
                            Text(
                              '$_streak',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppColors.warning,
                              ),
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(width: 8),

                    // Score
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.star_rounded,
                              color: AppColors.primary, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            '$_score',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Game content ────────────────────────────────
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  children: [
                    // Timer countdown (shown inline when < 10s)
                    if (hasTimer && _timeLeft <= 10 && !_answered)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          '${_timeLeft}s',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: _timerColor,
                          ),
                        ).animate(key: ValueKey(_timeLeft)).scale(
                          begin: const Offset(1.3, 1.3),
                          end: const Offset(1.0, 1.0),
                          duration: 200.ms,
                          curve: Curves.easeOut,
                        ),
                      ),

                    // Flag
                    _FlagCard(
                      asset: _currentRound!.correctCountry.flagAsset,
                      url: _currentRound!.correctCountry.flagUrl,
                      countryKey: _currentRound!.correctCountry.cca2,
                      pointsPop: _showPointsPop ? _lastPoints : null,
                      streakLabel: _showPointsPop && _streak >= 3
                          ? Scoring.streakLabel(_streak - 1)
                          : null,
                    ),

                    const SizedBox(height: 14),

                    // Capitals prompt: the flag alone is ambiguous when the
                    // answer is a city, so the country is named outright.
                    if (_isCapitals)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Column(
                          children: [
                            Text(
                              _currentRound!.correctCountry
                                  .localizedName(context),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppColors.inkOf(context),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l10n.capitalQuestion(_currentRound!
                                  .correctCountry
                                  .localizedName(context)),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.inkSoftOf(context),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Hints. The capital hint would BE the answer in a
                    // capitals game, so it only shows for flags.
                    if (widget.config.showRegionHint ||
                        (widget.config.showCapitalHint && !_isCapitals))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (widget.config.showRegionHint)
                              _HintPill(
                                icon: Icons.public_rounded,
                                value: _currentRound!.correctCountry.localizedRegion(context),
                              ),
                            if (widget.config.showRegionHint &&
                                widget.config.showCapitalHint &&
                                !_isCapitals)
                              const SizedBox(width: 8),
                            if (widget.config.showCapitalHint && !_isCapitals)
                              _HintPill(
                                icon: Icons.location_city_rounded,
                                value: _currentRound!.correctCountry
                                    .localizedCapital(context),
                              ),
                          ],
                        ),
                      ),

                    // ── Input ────────────────────────────────
                    if (widget.config.mode == GameMode.practice)
                      _PracticeButtons(
                        answered: _answered,
                        l10n: l10n,
                        onKnow: () => _submitAnswer(known: true),
                        onDontKnow: () => _submitAnswer(known: false),
                      )
                    else if (widget.config.choicesCount == 0)
                      _TypeInput(
                        controller: _typeController,
                        answered: _answered,
                        l10n: l10n,
                        hint: _isCapitals ? l10n.typeCapitalAnswer : l10n.typeAnswer,
                        onSubmit: (val) => _submitAnswer(typedText: val),
                      )
                    else
                      _ChoiceGrid(
                        options: _currentRound!.options,
                        correct: _currentRound!.correctCountry,
                        answered: _answered,
                        selected: _selectedOption,
                        showCapitals: _isCapitals,
                        onTap: (opt) => _submitAnswer(selected: opt),
                      ),

                    // ── Wrong answer / timeout fact card ──
                    if (_answered && (_feedbackMessage != null) && (!_isCorrect)) ...[
                      const SizedBox(height: 12),
                      _FactCard(country: _currentRound!.correctCountry)
                          .animate()
                          .fadeIn(duration: 300.ms)
                          .slideY(begin: 0.2, end: 0),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Flag Card with points pop ────────────────────────────────────────────────

class _FlagCard extends StatelessWidget {
  /// The bundled image. Every other screen already paints from the bundle; this
  /// one was still going to the CDN, so the main quiz was the one place that
  /// needed a connection and flashed a spinner between questions.
  final String asset;

  /// Kept only as the fallback for a country whose asset is missing.
  final String url;
  final String countryKey;
  final int? pointsPop;
  final String? streakLabel;

  const _FlagCard({
    required this.asset,
    required this.url,
    required this.countryKey,
    this.pointsPop,
    this.streakLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.topRight,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: FlagBox(
              asset: asset,
              url: url,
              height: 190,
              semanticLabel: AppLocalizations.of(context)!.flagToIdentify,
            ),
          ),
        )
            .animate(key: ValueKey(countryKey))
            .fadeIn(duration: 350.ms)
            .scale(
              begin: const Offset(0.92, 0.92),
              end: const Offset(1, 1),
              curve: Curves.easeOut,
            ),

        // Points pop
        if (pointsPop != null)
          Positioned(
            top: 10,
            right: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.success,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.success.withOpacity(0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Text(
                '+$pointsPop${streakLabel != null ? ' $streakLabel' : ''}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                ),
              ),
            )
                .animate()
                .fadeIn(duration: 200.ms)
                .slideY(begin: 0.3, end: 0)
                .then(delay: 1000.ms)
                .fadeOut(),
          ),
      ],
    );
  }
}

// ─── Choice Grid ──────────────────────────────────────────────────────────────

class _ChoiceGrid extends StatelessWidget {
  final List<Country> options;
  final Country correct;
  final bool answered;
  final Country? selected;

  /// Capitals games label the same tiles with capital names instead of
  /// country names — everything else about the grid is identical.
  final bool showCapitals;
  final void Function(Country) onTap;

  const _ChoiceGrid({
    required this.options,
    required this.correct,
    required this.answered,
    required this.selected,
    this.showCapitals = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Five or more answers stacked full-width run off the bottom of the screen,
    // so wider sets pair up two to a row. Four or fewer stay full-width, where
    // the longer names ("Saint Vincent and the Grenadines") still fit on one line.
    final twoPerRow = options.length > 4;

    final tiles = options.asMap().entries.map((e) {
      final tile = _buildOption(context, e.key, e.value);
      return twoPerRow ? tile : SizedBox(width: double.infinity, child: tile);
    }).toList();

    if (!twoPerRow) {
      return Column(children: tiles);
    }

    final rows = <Widget>[];
    for (var i = 0; i < tiles.length; i += 2) {
      // IntrinsicHeight, not a bare stretch: the row sits inside a scrollable
      // column, so `stretch` alone asks for infinite height and trips a
      // BoxConstraints assertion the moment a game uses more than 4 choices.
      rows.add(IntrinsicHeight(
        child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: tiles[i]),
          const SizedBox(width: 10),
          if (i + 1 < tiles.length)
            Expanded(child: tiles[i + 1])
          else
            const Expanded(child: SizedBox.shrink()),
        ],
      )));
    }
    return Column(children: rows);
  }

  Widget _buildOption(BuildContext context, int i, Country opt) {
    final twoPerRow = options.length > 4;

    Color bg = AppColors.surfaceOf(context);
    Color border = AppColors.borderOf(context);
    Color textColor = AppColors.inkOf(context);
    Widget? trailingIcon;

    if (answered) {
      if (opt.cca2 == correct.cca2) {
        bg = AppColors.successLight;
        border = AppColors.success;
        textColor = AppColors.success;
        trailingIcon = const Icon(Icons.check_circle_rounded,
            color: AppColors.success, size: 20);
      } else if (opt.cca2 == selected?.cca2) {
        bg = AppColors.errorLight;
        border = AppColors.error;
        textColor = AppColors.error;
        trailingIcon = const Icon(Icons.cancel_rounded,
            color: AppColors.error, size: 20);
      } else {
        bg = AppColors.surfaceVariantOf(context);
        border = AppColors.borderOf(context);
        textColor = AppColors.inkSoftOf(context);
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: answered ? null : () => onTap(opt),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: EdgeInsets.symmetric(
            horizontal: twoPerRow ? 12 : 18,
            vertical: 15,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border, width: answered ? 1.5 : 1),
            boxShadow: answered
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  showCapitals
                      ? opt.localizedCapital(context)
                      : opt.localizedName(context),
                  // Paired tiles are half as wide, so a long country name gets
                  // a second line rather than being clipped.
                  maxLines: twoPerRow ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.fit(
                    context,
                    TextStyle(
                      fontSize: twoPerRow ? 14 : 15,
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                ),
              ),
              if (trailingIcon != null) trailingIcon,
            ],
          ),
        ),
      )
          .animate()
          .fadeIn(
            delay: Duration(milliseconds: answered ? 0 : 40 + i * 55),
            duration: 280.ms,
          )
          .slideY(
            begin: answered ? 0 : 0.12,
            end: 0,
            delay: Duration(milliseconds: answered ? 0 : 40 + i * 55),
          ),
    );
  }
}

// ─── Practice Buttons ─────────────────────────────────────────────────────────

class _PracticeButtons extends StatelessWidget {
  final bool answered;
  final AppLocalizations l10n;
  final VoidCallback onKnow;
  final VoidCallback onDontKnow;

  const _PracticeButtons({
    required this.answered,
    required this.l10n,
    required this.onKnow,
    required this.onDontKnow,
  });

  @override
  Widget build(BuildContext context) {
    if (answered) return const SizedBox.shrink();
    return Row(
      children: [
        Expanded(
          child: _PracticeBtn(
            label: l10n.iDontKnowIt,
            icon: Icons.close_rounded,
            color: AppColors.error,
            onTap: onDontKnow,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _PracticeBtn(
            label: l10n.iKnowIt,
            icon: Icons.check_rounded,
            color: AppColors.success,
            onTap: onKnow,
          ),
        ),
      ],
    );
  }
}

class _PracticeBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _PracticeBtn({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.35)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Type Input ───────────────────────────────────────────────────────────────

class _TypeInput extends StatelessWidget {
  final TextEditingController controller;
  final bool answered;
  final AppLocalizations l10n;
  final String hint;
  final void Function(String) onSubmit;

  const _TypeInput({
    required this.controller,
    required this.answered,
    required this.l10n,
    required this.hint,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    if (answered) return const SizedBox.shrink();
    return Column(
      children: [
        TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: const Icon(Icons.keyboard_alt_outlined, color: AppColors.primary),
            suffixIcon: IconButton(
              icon: const Icon(Icons.send_rounded, color: AppColors.primary),
              onPressed: () => onSubmit(controller.text),
            ),
          ),
          onSubmitted: onSubmit,
          textInputAction: TextInputAction.done,
          autofocus: true,
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: DecoratedBox(
              decoration: const BoxDecoration(gradient: AppColors.gradientPrimary),
              child: ElevatedButton(
              onPressed: () => onSubmit(controller.text),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(l10n.submit,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ),
        ),
      ),
      ],
    );
  }
}

// ─── Fact Card (shown on wrong answer / timeout) ──────────────────────────────

class _FactCard extends StatelessWidget {
  final Country country;
  const _FactCard({required this.country});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.error.withOpacity(0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Small flag thumbnail
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: FlagBox(
              asset: country.flagAsset,
              height: 40,
              width: 60,
              semanticLabel: AppLocalizations.of(context)!
                  .flagOfCountry(country.localizedName(context)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  country.localizedName(context),
                  style: const TextStyle(
                    color: AppColors.error,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.public_rounded, size: 13, color: AppColors.error),
                    const SizedBox(width: 4),
                    Text(
                      country.localizedRegion(context),
                      style: TextStyle(
                        color: AppColors.error.withOpacity(0.8),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Icon(Icons.location_city_rounded, size: 13, color: AppColors.error),
                    const SizedBox(width: 4),
                    Text(
                      country.localizedCapital(context),
                      style: TextStyle(
                        color: AppColors.error.withOpacity(0.8),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Hint Pill ────────────────────────────────────────────────────────────────

class _HintPill extends StatelessWidget {
  final IconData icon;
  final String value;
  const _HintPill({required this.icon, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.07),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.primary),
          const SizedBox(width: 5),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}
