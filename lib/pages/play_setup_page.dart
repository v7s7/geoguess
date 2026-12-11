import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:geoguess_flags/l10n/app_localizations.dart';
import '../models/country.dart';
import '../models/country_difficulty.dart';
import '../models/game_config.dart';
import '../services/country_api.dart';
import '../services/game_prefs.dart';
import '../theme/app_theme.dart';
import '../widgets/chunky_button.dart';
import 'game_page.dart';

class PlaySetupPage extends StatefulWidget {
  const PlaySetupPage({super.key});

  @override
  State<PlaySetupPage> createState() => _PlaySetupPageState();
}

class _PlaySetupPageState extends State<PlaySetupPage> {
  GameMode _mode = GameMode.quiz;
  int _questionCount = 10;
  int _choicesCount = 4;
  int? _timerSeconds;
  bool _useRegionHint = false;
  bool _useCapitalHint = false;
  Difficulty _difficulty = Difficulty.all;
  QuizContent _content = QuizContent.flags;

  bool _isLoading = true;
  List<Country> _countries = [];
  String? _error;

  /// Collapsed by default — mode, choice count and hints are set-once tastes.
  bool _showAdvanced = false;

  /// Backs the "Custom" length box, so a player who wants 37 flags can have 37
  /// rather than being held to the preset chips.
  final TextEditingController _customCount = TextEditingController();
  final FocusNode _customFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _customCount.dispose();
    _customFocus.dispose();
    super.dispose();
  }

  /// True when the current length came from the text box rather than a chip.
  bool get _isCustomCount => !_countOptions.contains(_questionCount);

  void _applyCustomCount(String raw) {
    final text = raw.trim();
    if (text.isEmpty) {
      // Emptying the box falls back to a preset rather than silently keeping
      // the number the player just deleted.
      setState(() => _questionCount = 10 > _poolSize ? _poolSize : 10);
      return;
    }
    final parsed = int.tryParse(text);
    if (parsed == null) return;
    // Clamped to something playable: at least one flag, never more than the
    // difficulty's pool can supply.
    final clamped = parsed.clamp(1, _poolSize);
    setState(() => _questionCount = clamped);
    if (clamped != parsed) _customCount.text = '$clamped';
  }

  Future<void> _loadData() async {
    try {
      final countries = await CountryApi().fetchCountries();
      // Reopen on the settings the player last started a game with, so a
      // repeat game is Play → Start rather than re-picking everything.
      final saved = await GamePrefs.load();
      if (!mounted) return;
      setState(() {
        _countries = countries;
        _mode = saved.mode;
        _choicesCount = saved.choicesCount;
        _timerSeconds = saved.timerSeconds;
        _difficulty = saved.difficulty;
        _content = saved.content;
        _useRegionHint = saved.showRegionHint;
        _useCapitalHint = saved.showCapitalHint;
        // Clamp last: a saved length can exceed the saved difficulty's pool if
        // the country list ever shrinks.
        _questionCount =
            saved.questionCount > _poolSize ? _poolSize : saved.questionCount;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  void _onQuestionCountTap(int count) {
    setState(() => _questionCount = count);
  }

  void _startGame() {
    final config = GameConfig(
      mode: _mode,
      questionCount: _questionCount,
      choicesCount: _choicesCount,
      timerSeconds: _timerSeconds,
      showRegionHint: _useRegionHint,
      showCapitalHint: _useCapitalHint,
      difficulty: _difficulty,
      content: _content,
    );
    // Remember the choices so the home screen's Play button can start this
    // exact game next time without asking again.
    unawaited(GamePrefs.save(config));
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => GamePage(countries: _countries, config: config),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.wifi_off_rounded, size: 48, color: AppColors.error),
                const SizedBox(height: 16),
                Text(l10n.error, style: const TextStyle(color: AppColors.error, fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () {
                    setState(() { _error = null; _isLoading = true; });
                    _loadData();
                  },
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(l10n.retry),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_isLoading) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: AppColors.gradientHero),
          child: const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bgOf(context),
      body: Column(
        children: [
          // ── Header ─────────────────────────────────────
          ClipRRect(
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
            child: DecoratedBox(
              decoration: const BoxDecoration(gradient: AppColors.gradientPrimary),
              child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 16, 20),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          color: Colors.white, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Text(
                        l10n.gameSetup,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          ),

          // ── Content ────────────────────────────────────
          // Three decisions up front — difficulty, length, clock. Everything
          // else is a preference most players set once, so it lives behind
          // "More options" instead of standing between them and a game.
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, AppSpace.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Label(l10n.quizContent),
                  _buildContentSelector(l10n),

                  const SizedBox(height: AppSpace.xl),

                  _Label(l10n.difficulty),
                  _buildDifficultySelector(l10n),

                  const SizedBox(height: AppSpace.xl),

                  _Label(l10n.length),
                  _buildQuestionChips(l10n),

                  const SizedBox(height: AppSpace.xl),

                  _Label(l10n.timer),
                  _buildTimerChips(l10n),

                  const SizedBox(height: AppSpace.l),

                  // ── More options ───────────────────────
                  TextButton.icon(
                    onPressed: () =>
                        setState(() => _showAdvanced = !_showAdvanced),
                    icon: Icon(
                      _showAdvanced
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      size: 20,
                    ),
                    label: Text(l10n.moreOptions),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.inkSoft,
                      padding: EdgeInsets.zero,
                      textStyle: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                  ),

                  AnimatedCrossFade(
                    duration: const Duration(milliseconds: 180),
                    crossFadeState: _showAdvanced
                        ? CrossFadeState.showFirst
                        : CrossFadeState.showSecond,
                    firstChild: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: AppSpace.m),
                        _Label(l10n.gameMode),
                        Row(
                          children: [
                            Expanded(
                              child: _ModeCard(
                                icon: Icons.quiz_rounded,
                                title: l10n.quizMode,
                                subtitle: l10n.quizModeHint,
                                selected: _mode == GameMode.quiz,
                                color: AppColors.primary,
                                onTap: () =>
                                    setState(() => _mode = GameMode.quiz),
                              ),
                            ),
                            const SizedBox(width: AppSpace.m),
                            Expanded(
                              child: _ModeCard(
                                icon: Icons.school_rounded,
                                title: l10n.practiceMode,
                                subtitle: l10n.practiceModeHint,
                                selected: _mode == GameMode.practice,
                                color: AppColors.action,
                                onTap: () =>
                                    setState(() => _mode = GameMode.practice),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpace.xl),
                        if (_mode == GameMode.quiz) ...[
                          _Label(l10n.answerStyle),
                          _buildAnswerStyle(l10n),
                          const SizedBox(height: AppSpace.xl),
                        ],
                        _Label(l10n.enableHints),
                        _buildHintsCard(l10n),
                      ],
                    ),
                    secondChild: const SizedBox(width: double.infinity),
                  ),
                ],
              ),
            ),
          ),

          // ── Start bar ─────────────────────────────────
          // A real bar rather than a floating button, so it can never sit on
          // top of the last option on the page.
          Container(
            padding: EdgeInsets.fromLTRB(
              20,
              AppSpace.m,
              20,
              AppSpace.m + MediaQuery.of(context).padding.bottom,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: ChunkyButton(
              label: l10n.start,
              icon: Icons.play_arrow_rounded,
              subtitle: _summary(l10n),
              height: 62,
              fontSize: 18,
              onPressed: _startGame,
            ),
          ),
        ],
      ),
    );
  }

  /// The pool the chosen difficulty actually draws from.
  ///
  /// Mirrors GameEngine's filter — including the capitals mode's skip of
  /// capital-less territories. Without this the length chips offered
  /// "All (249)" on Easy and then quietly played 49 questions, because the
  /// engine caps the game at the filtered pool.
  int get _poolSize {
    final base = _content == QuizContent.capitals
        ? _countries.where((c) => c.hasCapital).toList()
        : _countries;
    switch (_difficulty) {
      case Difficulty.easy:
        return base.where((c) => CountryDifficulty.isEasy(c.cca2)).length;
      case Difficulty.medium:
        return base.where((c) => CountryDifficulty.isMedium(c.cca2)).length;
      case Difficulty.hard:
        return base.where((c) => CountryDifficulty.isHard(c.cca2)).length;
      case Difficulty.all:
        return base.length;
    }
  }

  /// Lengths that this difficulty can actually deliver, always ending in the
  /// whole pool.
  List<int> get _countOptions {
    final pool = _poolSize;
    final options = [5, 10, 20, 50, 100].where((c) => c < pool).toList();
    options.add(pool);
    return options;
  }

  void _selectDifficulty(Difficulty difficulty) {
    setState(() {
      _difficulty = difficulty;
      // A shorter pool must not leave a longer selection stranded.
      if (_questionCount > _poolSize) {
        _questionCount = _poolSize;
        // Keep the box honest: it was still showing the pre-clamp number.
        if (_customCount.text.isNotEmpty) _customCount.text = '$_questionCount';
      }
    });
  }

  void _selectContent(QuizContent content) {
    setState(() {
      _content = content;
      // Capitals has a slightly smaller pool (a few territories have no
      // capital), so the same clamp as a difficulty change applies.
      if (_questionCount > _poolSize) {
        _questionCount = _poolSize;
        if (_customCount.text.isNotEmpty) _customCount.text = '$_questionCount';
      }
    });
  }

  Widget _buildContentSelector(AppLocalizations l10n) {
    return _SegmentedRow(
      children: [
        _Segment(
          label: l10n.contentFlags,
          selected: _content == QuizContent.flags,
          onTap: () => _selectContent(QuizContent.flags),
        ),
        _Segment(
          label: l10n.contentCapitals,
          selected: _content == QuizContent.capitals,
          onTap: () => _selectContent(QuizContent.capitals),
        ),
      ],
    ).animate().fadeIn(delay: 50.ms).slideY(begin: 0.08, end: 0);
  }

  String _difficultyHint(AppLocalizations l10n) {
    switch (_difficulty) {
      case Difficulty.easy:
        return l10n.easyHint;
      case Difficulty.medium:
        return l10n.mediumHint;
      case Difficulty.hard:
        return l10n.hardHint;
      case Difficulty.all:
        return l10n.allHint;
    }
  }

  /// Mirrors the home screen's Quick Play line so the player can see exactly
  /// what pressing Start will give them.
  String _summary(AppLocalizations l10n) {
    final parts = <String>[
      if (_content == QuizContent.capitals) l10n.contentCapitals,
      // Capitals questions are not flags, so the count keeps a neutral noun.
      _content == QuizContent.capitals
          ? l10n.quizQuestionsCount(_questionCount)
          : l10n.flagsCount(_questionCount),
      switch (_difficulty) {
        Difficulty.easy => l10n.easy,
        Difficulty.medium => l10n.medium,
        Difficulty.hard => l10n.hard,
        Difficulty.all => l10n.all,
      },
      if (_choicesCount == 0) l10n.typeTheName,
      _timerSeconds == null ? l10n.noTimer : '$_timerSeconds${l10n.secondsShort}',
    ];
    return parts.join(' · ');
  }

  Widget _buildDifficultySelector(AppLocalizations l10n) {
    final items = <(Difficulty, String)>[
      (Difficulty.easy, l10n.easy),
      (Difficulty.medium, l10n.medium),
      (Difficulty.hard, l10n.hard),
      (Difficulty.all, l10n.all),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SegmentedRow(
          children: items
              .map((item) => _Segment(
                    label: item.$2,
                    selected: _difficulty == item.$1,
                    onTap: () => _selectDifficulty(item.$1),
                  ))
              .toList(),
        ),
        const SizedBox(height: AppSpace.s),
        // The one genuinely useful number on this screen: how many flags the
        // choice actually puts in play.
        Text(
          '${_content == QuizContent.capitals ? l10n.quizQuestionsCount(_poolSize) : l10n.flagsCount(_poolSize)} ${l10n.poolLabel} · ${_difficultyHint(l10n)}',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.55),
          ),
        ),
      ],
    ).animate().fadeIn(delay: 75.ms).slideY(begin: 0.08, end: 0);
  }

  Widget _buildQuestionChips(AppLocalizations l10n) {
    final pool = _poolSize;
    return Wrap(
      spacing: AppSpace.s,
      runSpacing: AppSpace.s,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ..._countOptions.map((count) {
          return _ChoicePill(
            label: count == pool ? '${l10n.all} ($pool)' : '$count',
            selected: _questionCount == count && !_isCustomCount,
            onTap: () {
              _customFocus.unfocus();
              _customCount.clear();
              _onQuestionCountTap(count);
            },
          );
        }),
        _CustomCountBox(
          controller: _customCount,
          focusNode: _customFocus,
          selected: _isCustomCount,
          hint: l10n.custom,
          max: pool,
          onChanged: _applyCustomCount,
        ),
      ],
    ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.08, end: 0);
  }

  Widget _buildTimerChips(AppLocalizations l10n) {
    // Short labels so every option fits one row — "10 seconds" wrapped the
    // list onto two ragged lines.
    const options = <int?>[null, 10, 15, 30, 60];
    return Wrap(
      spacing: AppSpace.s,
      runSpacing: AppSpace.s,
      children: options.map((seconds) {
        return _ChoicePill(
          label: seconds == null ? l10n.off : '$seconds${l10n.secondsShort}',
          selected: _timerSeconds == seconds,
          onTap: () => setState(() => _timerSeconds = seconds),
        );
      }).toList(),
    ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.08, end: 0);
  }

  /// Answer style used to be a 0–15 slider where 0 silently meant "type the
  /// name" — a slider position that swapped the whole game. It is now two
  /// plain choices, with the option count only shown when it applies.
  Widget _buildAnswerStyle(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SegmentedRow(
          children: [
            _Segment(
              label: l10n.multipleChoice,
              selected: _choicesCount > 0,
              onTap: () => setState(() {
                if (_choicesCount == 0) _choicesCount = 4;
              }),
            ),
            _Segment(
              label: l10n.typeTheName,
              selected: _choicesCount == 0,
              onTap: () => setState(() => _choicesCount = 0),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.m),
        if (_choicesCount > 0)
          // Wrap, not Row: label + four pills overflowed the screen and left
          // the 6 and 8 options off-screen and untappable.
          Wrap(
            spacing: AppSpace.s,
            runSpacing: AppSpace.s,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '${l10n.choicesCount}:',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkOf(context),
                ),
              ),
              ...[2, 4, 6, 8].map((n) => _ChoicePill(
                    label: '$n',
                    selected: _choicesCount == n,
                    onTap: () => setState(() => _choicesCount = n),
                  )),
            ],
          )
        else
          Row(
            children: [
              const Icon(Icons.keyboard_alt_outlined,
                  size: 15, color: AppColors.inkSoft),
              const SizedBox(width: AppSpace.s),
              Text(
                l10n.typeTheNameHint,
                style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
              ),
            ],
          ),
      ],
    ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.08, end: 0);
  }

  Widget _buildHintsCard(AppLocalizations l10n) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          SwitchListTile(
            value: _useRegionHint,
            onChanged: (v) => setState(() => _useRegionHint = v),
            title: Text(l10n.showContinentHint,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            secondary: _HintIcon(icon: Icons.public_rounded),
            activeColor: AppColors.primary,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          ),
          const Divider(height: 1, indent: 14),
          SwitchListTile(
            value: _useCapitalHint,
            onChanged: (v) => setState(() => _useCapitalHint = v),
            title: Text(l10n.showCapitalHint,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            secondary: _HintIcon(icon: Icons.location_city_rounded),
            activeColor: AppColors.primary,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 250.ms).slideY(begin: 0.08, end: 0);
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      );
}

class _HintIcon extends StatelessWidget {
  final IconData icon;
  const _HintIcon({required this.icon});
  @override
  Widget build(BuildContext context) => Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.09),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppColors.primary, size: 18),
      );
}

class _ModeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _ModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: 200.ms,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(0.08) : AppColors.surfaceOf(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? color : Theme.of(context).colorScheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 26, color: selected ? color : AppColors.inkSoftOf(context)),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: selected ? color : Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(subtitle, style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.55))),
          ],
        ),
      ),
    );
  }
}

// ─── Choosing controls ────────────────────────────────────────────────────────

/// A row of equal-width segments in one recessed track. Used for choices that
/// are mutually exclusive and few — difficulty, answer style — where a row of
/// separate cards wastes half the screen.
class _SegmentedRow extends StatelessWidget {
  const _SegmentedRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? Colors.white.withOpacity(0.05)
            : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppRadius.m),
        border: Border.all(
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.white.withOpacity(0.08)
              : AppColors.neutralEdge,
        ),
      ),
      child: Row(
        children: children.map((child) => Expanded(child: child)).toList(),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.s),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.fit(
            context,
            TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: selected
                  ? AppColors.onColor(AppColors.primary)
                  : Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
        ),
      ),
    );
  }
}

/// One tappable value in a wrapping set — question counts, timer lengths,
/// number of choices. Same shape everywhere so the screen reads as one set of
/// controls rather than three different ones.
class _ChoicePill extends StatelessWidget {
  const _ChoicePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        constraints: const BoxConstraints(minWidth: 56),
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.l, vertical: AppSpace.m),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.m),
          border: Border.all(
            color: selected
                ? AppColors.primary
                : Theme.of(context).brightness == Brightness.dark
                    ? Colors.white.withOpacity(0.1)
                    : AppColors.neutralEdge,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTheme.fit(
            context,
            TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: selected
                  ? AppColors.onColor(AppColors.primary)
                  : Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

/// A short number field that sits in the same row as the preset length chips.
///
/// The presets cover the common cases; this covers everyone else, so the
/// choice is genuinely the player's rather than one of five fixed answers.
class _CustomCountBox extends StatelessWidget {
  const _CustomCountBox({
    required this.controller,
    required this.focusNode,
    required this.selected,
    required this.hint,
    required this.max,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool selected;
  final String hint;
  final int max;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 116,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: 2),
      decoration: BoxDecoration(
        color: selected ? AppColors.primary : AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(AppRadius.m),
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.borderOf(context),
        ),
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        maxLength: 3,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: onChanged,
        onTapOutside: (_) => focusNode.unfocus(),
        decoration: InputDecoration(
          counterText: '',
          border: InputBorder.none,
          focusedBorder: InputBorder.none,
          enabledBorder: InputBorder.none,
          isDense: true,
          // The global inputDecorationTheme fills fields with a light colour;
          // inside this pill the container already paints the background, and
          // the inherited fill hid the digits entirely.
          filled: false,
          fillColor: Colors.transparent,
          contentPadding: EdgeInsets.zero,
          hintText: hint,
          hintStyle: AppTheme.fit(
            context,
            TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected
                  ? AppColors.onColor(AppColors.primary).withOpacity(0.7)
                  : AppColors.inkSoftOf(context),
            ),
          ),
        ),
        style: AppTheme.fit(
          context,
          TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: selected
                ? AppColors.onColor(AppColors.primary)
                : AppColors.inkOf(context),
          ),
        ),
      ),
    );
  }
}
