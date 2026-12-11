import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/country.dart';
import '../../models/daily_quest.dart';
import '../../services/auth_service.dart';
import '../../services/multiplayer_service.dart';
import '../../services/haptics_service.dart';
import '../../services/user_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/flag_box.dart';
import '../../widgets/quest_popup.dart';
import 'multiplayer_lobby_page.dart';
import '../../theme/app_icons.dart';

class MultiplayerGamePage extends StatefulWidget {
  final List<Country> countries;
  final String roomId;
  final bool isPlayer1;

  const MultiplayerGamePage({
    super.key,
    required this.countries,
    required this.roomId,
    required this.isPlayer1,
  });

  @override
  State<MultiplayerGamePage> createState() => _MultiplayerGamePageState();
}

class _MultiplayerGamePageState extends State<MultiplayerGamePage> {
  final _service = MultiplayerService();
  final _haptics = HapticsService();
  final _rnd = Random();

  StreamSubscription? _roomSub;
  GameRoom? _room;

  int _myScore = 0;
  int _myIndex = 0;
  bool _answered = false;
  bool _gameFinished = false;
  bool _resultFinalized = false; // prevents double _finishGame calls
  Country? _selectedOption;
  bool? _lastCorrect;

  Country? _currentFlag;
  List<Country> _options = [];

  Map<String, Country> _cca2Map = {};

  // ── Timer (2 minutes for 20 flags) ───────────────────────────────────────────
  static const _totalSeconds = 120;
  Timer? _gameTimer;
  int _secondsLeft = _totalSeconds;
  bool _timedOut = false;

  // ── Result screen state ───────────────────────────────────────────────────────
  bool _showResult = false;
  bool _iWon = false;
  int _myFinalScore = 0;
  int _oppFinalScore = 0;
  String _myName = '';
  String _oppName = '';

  @override
  void initState() {
    super.initState();
    _cca2Map = {for (final c in widget.countries) c.cca2: c};
    _roomSub = _service.watchRoom(widget.roomId).listen(_onRoomUpdate);
    // Start timer immediately — both players start at roughly the same time
    _startGameTimer();
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    _roomSub?.cancel();
    super.dispose();
  }

  // ── Timer ─────────────────────────────────────────────────────────────────────

  void _startGameTimer() {
    _gameTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      if (_secondsLeft > 0) {
        setState(() => _secondsLeft--);
      } else {
        t.cancel();
        _onTimerTimeout();
      }
    });
  }

  Future<void> _onTimerTimeout() async {
    if (_timedOut || _resultFinalized) return;
    _timedOut = true;
    // Mark this player as finished with current score
    setState(() => _gameFinished = true);
    await _service.submitAnswer(
      roomId: widget.roomId,
      isPlayer1: widget.isPlayer1,
      newScore: _myScore,
      newIndex: _myIndex,
      finished: true,
    );
    // Safety: if opponent hasn't finished in 20 s, force show result anyway
    Future.delayed(const Duration(seconds: 20), () {
      if (mounted && !_resultFinalized && _room != null) {
        _finalizeResult(_room!);
      }
    });
  }

  String get _timerLabel {
    final m = _secondsLeft ~/ 60;
    final s = _secondsLeft % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Color get _timerColor {
    if (_secondsLeft > 60) return Colors.white;
    if (_secondsLeft > 30) return Colors.amber;
    return Colors.redAccent;
  }

  // ── Room updates ──────────────────────────────────────────────────────────────

  void _onRoomUpdate(GameRoom? room) {
    if (room == null || !mounted) return;
    setState(() {
      _room = room;
      if (_currentFlag == null && room.flagCodes.isNotEmpty) {
        final flag = _cca2Map[room.flagCodes[0]];
        if (flag != null) {
          _currentFlag = flag;
          _generateOptions(flag);
        }
      }
    });
    if (room.bothFinished && !_resultFinalized) {
      _gameTimer?.cancel();
      _finalizeResult(room);
    }
  }

  void _generateOptions(Country correct) {
    final others = widget.countries
        .where((c) => c.cca2 != correct.cca2)
        .toList()
      ..shuffle(_rnd);
    _options = [correct, ...others.take(9)]..shuffle(_rnd);
  }

  Country? get _myCurrentFlag {
    if (_room == null || _myIndex >= _room!.flagCodes.length) return null;
    return _cca2Map[_room!.flagCodes[_myIndex]];
  }

  /// How many questions this room actually holds. Challenges and quick
  /// matches each build their own flag list, so the room is the only
  /// authority — trusting the service constant risks running off the end.
  int get _totalQuestions =>
      _room?.flagCodes.length ?? MultiplayerService.questionCount;

  // ── Answer logic ──────────────────────────────────────────────────────────────

  Future<void> _answer(Country selected) async {
    if (_answered || _gameFinished || _timedOut) return;
    final correct = _myCurrentFlag;
    if (correct == null) return;

    final isCorrect = selected.cca2 == correct.cca2;
    final newScore = _myScore + (isCorrect ? 100 : 0);
    final newIndex = _myIndex + 1;
    final finished = newIndex >= _totalQuestions;

    setState(() {
      _answered = true;
      _selectedOption = selected;
      _lastCorrect = isCorrect;
      _myScore = newScore;
      _myIndex = newIndex;
    });

    if (isCorrect) _haptics.correct(); else _haptics.wrong();

    await _service.submitAnswer(
      roomId: widget.roomId,
      isPlayer1: widget.isPlayer1,
      newScore: newScore,
      newIndex: newIndex,
      finished: finished,
    );

    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;

    if (finished) {
      // The clock is the only escape if the opponent never finishes, so it
      // keeps running after you do. Cancelling it here stranded the winner on
      // "waiting for opponent" with no way out but killing the app.
      setState(() => _gameFinished = true);
    } else {
      final next = newIndex < _room!.flagCodes.length
          ? _cca2Map[_room!.flagCodes[newIndex]]
          : null;
      if (next != null) {
        setState(() {
          _answered = false;
          _selectedOption = null;
          _lastCorrect = null;
          _currentFlag = next;
          _generateOptions(next);
        });
      }
    }
  }

  // ── Game completion ───────────────────────────────────────────────────────────

  Future<void> _finalizeResult(GameRoom room) async {
    if (_resultFinalized) return;
    _resultFinalized = true;
    _gameTimer?.cancel();

    final auth = context.read<AuthService>();
    final uid = auth.uid;
    final myName = widget.isPlayer1 ? room.player1Name : (room.player2Name ?? 'You');
    final oppName = widget.isPlayer1 ? (room.player2Name ?? AppLocalizations.of(context)!.opponentLabel) : room.player1Name;
    final myScore = widget.isPlayer1 ? room.player1Score : room.player2Score;
    final oppScore = widget.isPlayer1 ? room.player2Score : room.player1Score;
    final won = myScore > oppScore;

    if (uid != null) {
      final userSvc = UserService();
      await userSvc.recordGameResult(uid: uid, score: myScore, won: won);
      if (won) await userSvc.unlockAchievement(uid, 'multiplayer_win');
      // ELO update
      final isDraw = myScore == oppScore;
      final newElo = await userSvc.updateElo(uid, won, isDraw);
      // 1300 is the Gold threshold in EloTier.
      if (newElo >= 1300) await userSvc.unlockAchievement(uid, 'gold_rank');
      // Quest updates — always count the game, only count win when won
      final completedQuests = <DailyQuest>[];
      final todayQuests = QuestDefinitions.getForToday();

      final playDone = await userSvc.updateQuestProgress(uid, QuestType.playGames, 1);
      completedQuests.addAll(todayQuests.where((q) => playDone.contains(q.id)));

      if (won) {
        final winDone = await userSvc.updateQuestProgress(uid, QuestType.winMultiplayer, 1);
        completedQuests.addAll(todayQuests.where((q) => winDone.contains(q.id)));
      }

      if (completedQuests.isNotEmpty && mounted) {
        QuestPopup.showAll(context, completedQuests);
      }
    }

    if (mounted) {
      setState(() {
        _showResult = true;
        _iWon = won;
        _myFinalScore = myScore;
        _oppFinalScore = oppScore;
        _myName = myName;
        _oppName = oppName;
      });
      if (won) _haptics.success();
    }
  }

  // ── Navigation ────────────────────────────────────────────────────────────────

  void _goHome() {
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  void _rematch() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => MultiplayerLobbyPage(countries: widget.countries),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_showResult) return _buildResultScreen();

    final l10n = AppLocalizations.of(context)!;
    final opponentScore = widget.isPlayer1
        ? (_room?.player2Score ?? 0)
        : (_room?.player1Score ?? 0);
    final opponentName = widget.isPlayer1
        ? (_room?.player2Name ?? l10n.opponent)
        : _room?.player1Name ?? l10n.opponent;
    final opponentIndex = widget.isPlayer1
        ? (_room?.player2Index ?? 0)
        : (_room?.player1Index ?? 0);

    return Scaffold(
      body: Column(
        children: [
          // ── Header ─────────────────────────────────────────────
          Container(
            decoration: const BoxDecoration(gradient: AppColors.gradientPrimary),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _PlayerScoreBox(
                            name: l10n.youLabel,
                            score: _myScore,
                            index: _myIndex,
                            total: _totalQuestions,
                            isMe: true,
                          ),
                        ),
                        // Timer in center
                        _TimerBadge(label: _timerLabel, color: _timerColor),
                        Expanded(
                          child: _PlayerScoreBox(
                            name: opponentName,
                            score: opponentScore,
                            index: opponentIndex,
                            total: _totalQuestions,
                            isMe: false,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: _totalQuestions == 0
                            ? 0
                            : (_myIndex / _totalQuestions).clamp(0.0, 1.0),
                        backgroundColor: Colors.white.withOpacity(0.2),
                        valueColor: const AlwaysStoppedAnimation(Colors.white),
                        minHeight: 4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      // _myIndex jumps to the total the instant the last answer
                      // lands, and the result screen only replaces this 600ms
                      // later. Unclamped, that window renders "Question 21 / 20".
                      '${l10n.question} '
                      '${(_myIndex + 1).clamp(1, _totalQuestions)} / $_totalQuestions',
                      style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Game area ───────────────────────────────────────────
          Expanded(
            child: _gameFinished && !(_room?.bothFinished ?? false)
                ? _buildWaitingForOpponent(l10n)
                : _currentFlag == null
                    ? const Center(child: CircularProgressIndicator())
                    : _buildQuestion(l10n),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestion(AppLocalizations l10n) {
    final flag = _currentFlag!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 16, offset: const Offset(0, 6))],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: FlagBox(
                asset: flag.flagAsset,
                height: 160,
                semanticLabel: AppLocalizations.of(context)!.flagToIdentify,
              ),
            ),
          ).animate(key: ValueKey(flag.cca2)).fadeIn(duration: 300.ms).scale(begin: const Offset(0.95, 0.95), end: const Offset(1, 1)),

          const SizedBox(height: 16),

          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            childAspectRatio: 3.0,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            children: _options.asMap().entries.map((e) {
              final i = e.key;
              final opt = e.value;
              Color bg = AppColors.surfaceOf(context);
              Color border = AppColors.borderOf(context);

              if (_answered) {
                if (opt.cca2 == flag.cca2) { bg = AppColors.successLight; border = AppColors.success; }
                else if (opt.cca2 == _selectedOption?.cca2 && !(_lastCorrect ?? true)) {
                  bg = AppColors.errorLight; border = AppColors.error;
                }
              }

              return GestureDetector(
                onTap: _answered ? null : () => _answer(opt),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: border, width: 1.5),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 4)],
                  ),
                  child: Center(
                    child: Text(
                      opt.localizedName(context),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                        color: AppColors.onColor(bg),
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ).animate().fadeIn(delay: Duration(milliseconds: 30 + i * 20), duration: 200.ms);
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildWaitingForOpponent(AppLocalizations l10n) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(width: 48, height: 48, child: CircularProgressIndicator()),
            const SizedBox(height: 20),
            Text(
              _timedOut
                  ? AppLocalizations.of(context)!.timesUpWaiting
                  : l10n.waitingForOpponentFinish,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text('${l10n.score}: $_myScore',
                style: TextStyle(fontSize: 16, color: AppColors.inkSoftOf(context))),

            // Says how long the wait can still last, so it does not read as a
            // hang. Without this the screen looks identical whether the
            // opponent is mid-question or has closed the app.
            if (!_timedOut && _secondsLeft > 0) ...[
              const SizedBox(height: 6),
              Text(
                l10n.opponentHasLeft(_timerLabel),
                style: TextStyle(fontSize: 13, color: AppColors.inkSoftOf(context)),
                textAlign: TextAlign.center,
              ),
            ],

            const SizedBox(height: 28),

            // The only way out used to be the clock, or killing the app. An
            // opponent who quits mid-match should not be able to hold someone
            // hostage for two minutes.
            OutlinedButton.icon(
              onPressed: _resultFinalized ? null : _endWaitingNow,
              icon: const Icon(Icons.flag_rounded, size: 18),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: BorderSide(color: AppColors.primary.withOpacity(0.5)),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              label: Text(l10n.endMatchNow,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  /// Ends the wait and scores the match as it stands.
  ///
  /// Same path the two-minute clock takes, just triggered by the player. The
  /// opponent's score is whatever they have banked so far, which is the honest
  /// result when someone walks away mid-match.
  Future<void> _endWaitingNow() async {
    if (_resultFinalized) return;
    _gameTimer?.cancel();
    final room = _room;
    if (room == null) {
      // No room means nothing to score against; leaving is the only sane exit.
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
      return;
    }
    await _finalizeResult(room);
  }

  // ── Result Screen ─────────────────────────────────────────────────────────────

  Widget _buildResultScreen() {
    final isDraw = _myFinalScore == _oppFinalScore;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1E1B4B), Color(0xFF312E81), Color(0xFF4F46E5)],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
              const SizedBox(height: 32),

              // Trophy / emoji
              Icon(
                isDraw ? AppIcons.draw : (_iWon ? AppIcons.win : AppIcons.loss),
                size: 84,
                color: isDraw
                    ? const Color(0xFF94A3B8)
                    : (_iWon ? const Color(0xFFF59E0B) : const Color(0xFF94A3B8)),
              ).animate().scale(duration: 600.ms, curve: Curves.elasticOut),

              const SizedBox(height: 12),

              Text(
                isDraw ? AppLocalizations.of(context)!.itsADraw : (_iWon ? AppLocalizations.of(context)!.youWon : AppLocalizations.of(context)!.youLost),
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: isDraw ? Colors.amber : (_iWon ? Colors.greenAccent : Colors.redAccent),
                ),
              ).animate().fadeIn(delay: 200.ms),

              const SizedBox(height: 32),

              // Score comparison
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _ResultPillar(name: _myName, score: _myFinalScore, isWinner: _iWon || isDraw, isMe: true),
                    Text('VS',
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.5),
                            fontSize: 18,
                            fontWeight: FontWeight.bold)),
                    _ResultPillar(name: _oppName, score: _oppFinalScore, isWinner: !_iWon || isDraw, isMe: false),
                  ],
                ),
              ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.1, end: 0),

              if (_timedOut) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.amber.withOpacity(0.4)),
                  ),
                  child: Text(
                    '⏱ ${AppLocalizations.of(context)!.timeRanOut}',
                    style: TextStyle(color: Colors.amber, fontWeight: FontWeight.w600),
                  ),
                ),
              ],

                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),

              // Buttons
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton.icon(
                        onPressed: _rematch,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4F46E5),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        icon: const Icon(Icons.replay_rounded),
                        label: Text(AppLocalizations.of(context)!.rematch, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                      ),
                    ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.2, end: 0),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton.icon(
                        onPressed: _goHome,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white70,
                          side: const BorderSide(color: Colors.white30),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        icon: const Icon(Icons.home_rounded),
                        label: Text(AppLocalizations.of(context)!.goHome, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      ),
                    ).animate().fadeIn(delay: 600.ms).slideY(begin: 0.2, end: 0),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Widgets ───────────────────────────────────────────────────────────────────

class _TimerBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _TimerBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: color == Colors.redAccent
            ? Colors.redAccent.withOpacity(0.25)
            : Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.6), width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer_outlined, color: color, size: 14),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 15)),
        ],
      ),
    );
  }
}

class _PlayerScoreBox extends StatelessWidget {
  final String name;
  final int score;
  final int index;
  final int total;
  final bool isMe;
  const _PlayerScoreBox({required this.name, required this.score, required this.index, required this.total, required this.isMe});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: isMe ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      children: [
        Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13), overflow: TextOverflow.ellipsis),
        Text('$score pts', style: TextStyle(color: Colors.white.withOpacity(0.9), fontWeight: FontWeight.w900, fontSize: 18)),
        Text('${AppLocalizations.of(context)!.questionShort}$index/$total', style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 11)),
      ],
    );
  }
}

class _ResultPillar extends StatelessWidget {
  final String name;
  final int score;
  final bool isWinner;
  final bool isMe;
  const _ResultPillar({required this.name, required this.score, required this.isWinner, required this.isMe});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (isWinner) const Icon(AppIcons.win, size: 26, color: Color(0xFFF59E0B)),
        CircleAvatar(
          radius: 30,
          backgroundColor: isMe
              ? AppColors.primary.withOpacity(0.4)
              : Colors.white.withOpacity(0.15),
          child: Text(
            name.isNotEmpty ? name[0].toUpperCase() : '?',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 22),
          ),
        ),
        const SizedBox(height: 8),
        Text(name,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
            overflow: TextOverflow.ellipsis),
        const SizedBox(height: 4),
        Text(
          '$score',
          style: TextStyle(
            fontSize: 30,
            height: 1.05,
            fontWeight: FontWeight.w900,
            color: isWinner ? Colors.greenAccent : Colors.redAccent.shade100,
          ),
        ),
        Text(
          AppLocalizations.of(context)!.points,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.white.withOpacity(0.55),
          ),
        ),
      ],
    );
  }
}
