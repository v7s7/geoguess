import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:geoguess_flags/l10n/app_localizations.dart';
import '../app.dart';
import '../game/daily_challenge.dart';
import '../models/country.dart';
import '../models/daily_quest.dart';
import '../models/game_config.dart';
import '../models/elo_tier.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/country_api.dart';
import '../services/daily_challenge_service.dart';
import '../services/friends_service.dart';
import '../services/mistakes_provider.dart';
import '../services/user_service.dart';
import '../theme/app_theme.dart';
import '../widgets/chunky_button.dart';
import 'play_setup_page.dart';
import 'daily_board_page.dart';
import 'game_page.dart';
import 'learn_page.dart';
import 'speed_mode_page.dart';
import 'continent_battle_page.dart';
import 'leaderboard_page.dart';
import 'achievements_page.dart';
import 'profile_page.dart';
import 'auth/login_page.dart';
import 'online/multiplayer_lobby_page.dart';
import 'online/friends_page.dart';
import 'online/multiplayer_game_page.dart';
import '../theme/app_icons.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Country> _allCountries = [];
  bool _isLoading = true;
  bool _loadFailed = false;

  // Challenge listener
  StreamSubscription<List<GameChallenge>>? _challengeSub;
  String? _listeningUid;
  final Set<String> _shownChallengeIds = {};

  // Daily quests
  UserProfile? _userProfile;
  StreamSubscription<UserProfile?>? _profileSub;
  final List<DailyQuest> _todayQuests = QuestDefinitions.getForToday();

  /// True while a challenge dialog is on screen. Firestore re-emits the same
  /// pending challenge on every snapshot, which used to stack a new dialog on
  /// top of the last one.
  bool _challengeDialogOpen = false;

  /// How many people finished today's challenge. Null while loading or when
  /// the board is unreachable — the card just omits the line.
  int? _playersToday;

  @override
  void initState() {
    super.initState();
    _preloadData();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AuthService>().addListener(_onAuthChanged);
      _setupChallengeListener();
      _setupProfileListener();
      _loadDailyState();
    });
  }

  Future<void> _loadDailyState() async {
    final service = context.read<DailyChallengeService>();
    await service.setAccount(context.read<AuthService>().uid);
    await service.load();
    final count = await service.playersToday();
    if (mounted) setState(() => _playersToday = count);
  }

  /// Opens today's challenge — the same ten flags everyone else is playing.
  void _startDailyChallenge() {
    if (_allCountries.isEmpty) return;
    final dayId = DailyChallenge.todayId();
    final questions = DailyChallenge.flagsFor(_allCountries, dayId: dayId);
    if (questions.isEmpty) return;

    // Recorded before the first flag is shown: a force-quit halfway through
    // must not hand back a fresh attempt at questions already seen.
    unawaited(context.read<DailyChallengeService>().markStarted(dayId));

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GamePage(
          countries: _allCountries,
          fixedQuestions: questions,
          dailyDayId: dayId,
          config: GameConfig(
            mode: GameMode.quiz,
            questionCount: questions.length,
            choicesCount: DailyChallenge.choicesCount,
            difficulty: Difficulty.all,
          ),
        ),
      ),
    ).then((_) => _loadDailyState());
  }

  @override
  void dispose() {
    context.read<AuthService>().removeListener(_onAuthChanged);
    _challengeSub?.cancel();
    _profileSub?.cancel();
    super.dispose();
  }

  void _onAuthChanged() {
    _setupChallengeListener();
    _setupProfileListener();
    // Streak and "played today" follow the account, not the handset.
    final uid = context.read<AuthService>().uid;
    unawaited(context.read<DailyChallengeService>().setAccount(uid));
  }

  void _setupProfileListener() {
    if (!mounted) return;
    final uid = context.read<AuthService>().uid;

    if (uid == null) {
      // Signing out used to leave the stream and the cached profile in place,
      // so the previous account's coins and rank stayed on screen — and were
      // still showing when the next person signed in.
      _profileSub?.cancel();
      _profileSub = null;
      if (_userProfile != null) setState(() => _userProfile = null);
      return;
    }

    _profileSub?.cancel();
    _profileSub = UserService().watchProfile(uid).listen(
      (p) { if (mounted) setState(() => _userProfile = p); },
      onError: (_) {}, // ignore transient Firestore errors; retried automatically
    );
  }

  void _setupChallengeListener() {
    if (!mounted) return;
    final auth = context.read<AuthService>();
    final uid = auth.uid;
    if (uid == _listeningUid) return;
    _challengeSub?.cancel();
    _listeningUid = uid;
    if (uid == null) return;
    _challengeSub = FriendsService().watchIncomingChallenges(uid).listen(
      (challenges) {
        if (_challengeDialogOpen) return;
        for (final c in challenges) {
          if (_shownChallengeIds.contains(c.id)) continue;
          if (!mounted) return;
          // One at a time, and awaited: several dialogs used to stack on top
          // of each other when a snapshot arrived while one was already open.
          _showChallengeDialog(c);
          break;
        }
      },
      onError: (_) {}, // challenges index may not be deployed yet; fail silently
    );
  }

  Future<void> _showChallengeDialog(GameChallenge challenge) async {
    if (!mounted || _challengeDialogOpen) return;

    // A challenge without a loaded country list produces an unplayable game,
    // so wait rather than opening one.
    if (_allCountries.isEmpty) return;

    _challengeDialogOpen = true;
    _shownChallengeIds.add(challenge.id);

    final accepted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ChallengeDialog(challengerName: challenge.fromUsername),
    );
    _challengeDialogOpen = false;

    final service = FriendsService();
    if (accepted == true && mounted) {
      final auth = context.read<AuthService>();
      final uid = auth.uid;
      if (uid == null) return;
      try {
        final roomId = await service.acceptChallenge(
          challengeId: challenge.id,
          challengerUid: challenge.fromUid,
          challengerName: challenge.fromUsername,
          acceptorUid: uid,
          acceptorName: auth.displayName ?? 'Player',
          flagCodes: challenge.flagCodes,
        );
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => MultiplayerGamePage(
                countries: _allCountries,
                roomId: roomId,
                isPlayer1: false,
              ),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${AppLocalizations.of(context)!.failedToStartGame}: $e'), behavior: SnackBarBehavior.floating),
          );
        }
      }
    } else if (accepted == false) {
      service.declineChallenge(challenge.id);
    }
  }

  Future<void> _preloadData() async {
    setState(() { _isLoading = true; _loadFailed = false; });
    try {
      final countries = await CountryApi().fetchCountries();
      if (mounted) {
        setState(() {
          _allCountries = countries;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() { _isLoading = false; _loadFailed = true; });
    }
  }

  void _startReview(BuildContext context, MistakesProvider mp) {
    final l10n = AppLocalizations.of(context)!;
    final list = _allCountries.where((c) => mp.mistakenCca2s.contains(c.cca2)).toList();
    if (list.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(l10n.noMistakes),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GamePage(
          countries: list,
          config: GameConfig(
            mode: GameMode.quiz,
            questionCount: list.length,
            choicesCount: 4,
            isReviewMode: true,
          ),
        ),
      ),
    );
  }

  /// Opens a signed-in-only screen, sending the player through sign-in first
  /// if they need it — and then on to the screen they actually asked for.
  ///
  /// Previously this pushed the login page and returned, so tapping
  /// Leaderboard and signing up landed you back on Home with the leaderboard
  /// never opened, and no hint that you had to tap it again.
  Future<void> _requireAuth(
    BuildContext context,
    Widget Function() builder, {
    String? reason,
  }) async {
    final auth = context.read<AuthService>();

    if (!auth.isSignedIn) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => LoginPage(reason: reason)),
      );
      if (!context.mounted || !context.read<AuthService>().isSignedIn) return;
    }

    if (!context.mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => builder()));
  }

  /// The avatar opens settings, not a login wall.
  ///
  /// Dark mode used to live only on the profile screen, which is behind
  /// sign-in — so a signed-out player could not turn it on at all.
  void _openSettings(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceOf(sheetContext),
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
        child: _SettingsSheet(
          onProfile: () {
            Navigator.pop(sheetContext);
            _openProfile(context);
          },
        ),
      ),
    );
  }

  void _openProfile(BuildContext context) {
    final auth = context.read<AuthService>();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => auth.isSignedIn ? const ProfilePage() : const LoginPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    debugPrint('[GeoGuess][HomePage] build called, l10n=${l10n != null ? "OK" : "NULL"}');
    if (l10n == null) {
      return Scaffold(
        backgroundColor: AppColors.bgOf(context),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final localeProv = Provider.of<LocaleProvider>(context);
    final mp = Provider.of<MistakesProvider>(context);
    final auth = Provider.of<AuthService>(context);
    final daily = Provider.of<DailyChallengeService>(context);

    return Scaffold(
      backgroundColor: AppColors.bgOf(context),
      body: KeyedSubtree(
        key: ValueKey(localeProv.locale.languageCode),
        child: CustomScrollView(
        slivers: [
          // ── Gradient hero header ──────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                gradient: AppColors.gradientHero,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
              ),
              clipBehavior: Clip.antiAlias,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  child: Column(
                    children: [
                      // Top bar
                      Row(
                        children: [
                          const Icon(Icons.public_rounded, color: Colors.white, size: 24),
                          const SizedBox(width: 8),
                          const Text(
                            'GeoGuess',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                            ),
                          ),
                          const Spacer(),
                          // Streak — the thing we want people protecting.
                          if (daily.streak > 0) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpace.s, vertical: AppSpace.xs),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(AppRadius.s),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.local_fire_department_rounded,
                                      color: AppColors.streak, size: 14),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${daily.streak}',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          // GeoCoins balance (shown when signed in)
                          if (auth.isSignedIn && _userProfile != null) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(AppIcons.coins, size: 13, color: Colors.white),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${_userProfile!.geoCoins}',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          // Language switcher
                          _LanguageToggle(
                            current: localeProv.locale.languageCode,
                            onChanged: (code) =>
                                localeProv.setLocale(Locale(code)),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () => _openSettings(context),
                            child: CircleAvatar(
                              radius: 18,
                              backgroundColor: Colors.white.withOpacity(0.15),
                              child: auth.isSignedIn
                                  ? Text(
                                      (auth.displayName?.isNotEmpty == true
                                              ? auth.displayName![0]
                                              : '?')
                                          .toUpperCase(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    )
                                  : const Icon(Icons.person_outline_rounded,
                                      color: Colors.white70, size: 18),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: AppSpace.xl),

                      // ── Today's challenge — the reason to come back ──
                      _DailyChallengeCard(
                        onOpenBoard: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const DailyBoardPage()),
                        ),
                        played: daily.playedToday,
                        streak: daily.streak,
                        freezes: daily.freezes,
                        lastScore: daily.lastScore,
                        lastCorrect: daily.lastCorrect,
                        playersToday: _playersToday,
                        enabled: !_isLoading && !_loadFailed,
                        onPlay: _startDailyChallenge,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── Quick Play — one tap into a game, no setup ───────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, AppSpace.xl, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Play opens the options rather than launching straight in:
                  // starting a game the player never configured is confusing,
                  // and the setup screen already carries their last choices, so
                  // a repeat game is still just two taps.
                  ChunkyButton(
                    label: l10n.play,
                    icon: Icons.play_arrow_rounded,
                    subtitle: l10n.playTagline,
                    height: 64,
                    fontSize: 19,
                    onPressed: (_isLoading || _loadFailed)
                        ? null
                        : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const PlaySetupPage()),
                            ),
                  ),
                  // Practising your own misses belongs beside Play, not
                  // stranded between two unrelated sections.
                  if (mp.hasMistakes && !_isLoading) ...[
                    const SizedBox(height: AppSpace.m),
                    _ReviewBanner(
                      count: mp.mistakenCca2s.length,
                      onTap: () => _startReview(context, mp),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // ── Other games ──────────────────────────────────────
          // Full-width rows with a plain description of what each mode is.
          // Squeezed into a three-across grid the subtitles had room for only
          // "60s", "6 ★" and "249" — numbers that tell a new player nothing
          // about what they are choosing.
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, AppSpace.xl, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionLabel(l10n.otherGames),
                  const SizedBox(height: AppSpace.m),
                  ChunkyTile(
                    icon: Icons.bolt_rounded,
                    title: l10n.speedMode,
                    subtitle: l10n.speedTagline,
                    accent: AppColors.speed,
                    height: 68,
                    row: true,
                    onPressed: (_isLoading || _loadFailed)
                        ? null
                        : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    SpeedModePage(countries: _allCountries),
                              ),
                            ),
                  ),
                  const SizedBox(height: AppSpace.m),
                  ChunkyTile(
                    icon: Icons.map_rounded,
                    title: l10n.continentsMode,
                    subtitle: l10n.battleTagline,
                    accent: AppColors.battle,
                    height: 68,
                    row: true,
                    onPressed: (_isLoading || _loadFailed)
                        ? null
                        : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ContinentBattlePage(
                                    countries: _allCountries),
                              ),
                            ),
                  ),
                  const SizedBox(height: AppSpace.m),
                  ChunkyTile(
                    icon: Icons.auto_stories_rounded,
                    title: l10n.learnMode,
                    subtitle: l10n.learnTagline,
                    accent: AppColors.learn,
                    height: 68,
                    row: true,
                    onPressed: (_isLoading || _loadFailed)
                        ? null
                        : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    LearnPage(countries: _allCountries),
                              ),
                            ),
                  ),
                ],
              ),
            ),
          ),

          // ── Retry banner (shown when countries failed to load) ──
          if (_loadFailed)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.errorLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.error.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.wifi_off_rounded, color: AppColors.error, size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.error,
                          style: const TextStyle(color: AppColors.error, fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _preloadData,
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: Text(l10n.retry),
                        style: TextButton.styleFrom(foregroundColor: AppColors.error),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // ── Where you stand ─────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, AppSpace.xl, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionLabel(l10n.compete),
                  const SizedBox(height: AppSpace.m),
                  if (auth.isSignedIn)
                    _RankStrip(profile: _userProfile, dailyStreak: daily.streak)
                  else
                    ChunkyButton(
                      label: l10n.signInToCompete,
                      icon: Icons.emoji_events_rounded,
                      color: AppColors.brand,
                      edgeColor: AppColors.brandEdge,
                      height: 56,
                      fontSize: 15,
                      onPressed: () => _openProfile(context),
                    ),
                  const SizedBox(height: AppSpace.m),
                  // Two per row: full labels, nothing truncated.
                  Row(
                    children: [
                      Expanded(
                        child: ChunkyTile(
                          icon: Icons.leaderboard_rounded,
                          title: l10n.leaderboard,
                          accent: AppColors.coin,
                          height: 64,
                          row: true,
                          onPressed: () =>
                              _requireAuth(context, () => const LeaderboardPage(),
                              reason: l10n.signInForLeaderboard),
                        ),
                      ),
                      const SizedBox(width: AppSpace.m),
                      Expanded(
                        child: ChunkyTile(
                          icon: Icons.military_tech_rounded,
                          title: l10n.achievements,
                          accent: AppColors.learn,
                          height: 64,
                          row: true,
                          onPressed: () =>
                              _requireAuth(context, () => const AchievementsPage(),
                              reason: l10n.signInForAchievements),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.m),
                  Row(
                    children: [
                      Expanded(
                        child: ChunkyTile(
                          icon: Icons.people_rounded,
                          title: l10n.friends,
                          accent: AppColors.brand,
                          height: 64,
                          row: true,
                          // Disabled until the countries are loaded: a
                          // challenge sent from an empty list produces a room
                          // with no flags in it.
                          onPressed: (_isLoading || _loadFailed)
                              ? null
                              : () => _requireAuth(
                                    context,
                                    () => FriendsPage(countries: _allCountries),
                                    reason: l10n.signInForFriends,
                                  ),
                        ),
                      ),
                      const SizedBox(width: AppSpace.m),
                      Expanded(
                        child: ChunkyTile(
                          icon: Icons.wifi_rounded,
                          title: l10n.online,
                          accent: AppColors.action,
                          height: 64,
                          row: true,
                          onPressed: (_isLoading || _loadFailed)
                              ? null
                              : () => _requireAuth(
                                    context,
                                    () => MultiplayerLobbyPage(
                                        countries: _allCountries),
                                    reason: l10n.signInForOnline,
                                  ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── Daily Quests section ─────────────────────────────
          if (auth.isSignedIn)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: _DailyQuestsCard(
                  quests: _todayQuests,
                  profile: _userProfile,
                ),
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
      ),
    );
  }
}

// ─── Daily Challenge card ─────────────────────────────────────────────────────

/// The home screen's headline: today's ten flags, the same for everybody.
///
/// Before playing it is a call to action; after playing it turns into a recap
/// so the card never goes dead — it still shows the streak the player is
/// protecting and what they scored.
class _DailyChallengeCard extends StatelessWidget {
  const _DailyChallengeCard({
    required this.onOpenBoard,
    required this.played,
    required this.streak,
    required this.freezes,
    required this.lastScore,
    required this.lastCorrect,
    required this.playersToday,
    required this.enabled,
    required this.onPlay,
  });

  final VoidCallback onOpenBoard;
  final bool played;
  final int streak;
  final int freezes;
  final int lastScore;
  final int lastCorrect;
  final int? playersToday;
  final bool enabled;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpace.l),
      decoration: BoxDecoration(
        // A dark scrim rather than a white one: white-on-blue washed out
        // against the brighter sky header and the card stopped reading as a
        // card at all.
        color: Colors.black.withOpacity(0.10),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: Colors.white.withOpacity(0.35), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.calendar_today_rounded,
                  color: Colors.white, size: 18),
              const SizedBox(width: AppSpace.s),
              Expanded(
                child: Text(
                  l10n.dailyChallenge,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (streak > 0)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.local_fire_department_rounded,
                        color: AppColors.streak, size: 18),
                    const SizedBox(width: 3),
                    Text(
                      '$streak',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              // Freezes in reserve, next to the flame they protect.
              if (freezes > 0) ...[
                const SizedBox(width: AppSpace.s),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.ac_unit_rounded,
                        color: Color(0xFF7DD3FC), size: 14),
                    const SizedBox(width: 2),
                    Text(
                      '$freezes',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            played
                ? '${l10n.yourBest}: $lastCorrect/${DailyChallenge.questionCount} · $lastScore'
                : l10n.dailyChallengeTagline,
            style: TextStyle(
              color: Colors.white.withOpacity(0.75),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpace.l),
          ChunkyButton(
            label: played ? l10n.todayBoard : l10n.startShort,
            icon: played
                ? Icons.check_circle_rounded
                : Icons.calendar_today_rounded,
            color: played ? AppColors.brand : AppColors.coin,
            edgeColor: played ? AppColors.brandEdge : AppColors.coinEdge,
            height: 54,
            fontSize: 16,
            // Once today is done the button becomes the way to the board,
            // rather than a dead "Done today" with nothing behind it.
            onPressed: played ? onOpenBoard : (enabled ? onPlay : null),
          ),
          if (playersToday != null && playersToday! > 0) ...[
            const SizedBox(height: AppSpace.m),
            Text(
              '$playersToday ${l10n.playedToday}',
              style: TextStyle(
                color: Colors.white.withOpacity(0.6),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Section label ────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.0,
        color: AppColors.inkSoftOf(context),
      ),
    );
  }
}

// ─── Rank strip ───────────────────────────────────────────────────────────────

/// Three numbers that answer "where do I stand?" without opening a page.
class _RankStrip extends StatelessWidget {
  const _RankStrip({required this.profile, required this.dailyStreak});

  final UserProfile? profile;
  final int dailyStreak;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final elo = profile?.eloRating ?? 1000;

    return Row(
      children: [
        _RankChip(
          icon: Icons.emoji_events_rounded,
          value: EloTier.getTierName(elo),
          label: '$elo ${l10n.eloRank}',
          color: AppColors.coin,
        ),
        // Only once a day has actually been completed — before that a "0 day
        // streak" chip is noise, and the streak is earned in the Daily
        // Challenge alone.
        if (dailyStreak > 0) ...[
          const SizedBox(width: AppSpace.m),
          _RankChip(
            icon: Icons.local_fire_department_rounded,
            value: '$dailyStreak',
            label: l10n.dayStreak,
            color: AppColors.streak,
          ),
        ],
        const SizedBox(width: AppSpace.m),
        _RankChip(
          icon: Icons.stars_rounded,
          value: '${profile?.totalScore ?? 0}',
          label: l10n.globalScore,
          color: AppColors.brand,
        ),
      ],
    );
  }
}

class _RankChip extends StatelessWidget {
  const _RankChip({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.m, vertical: AppSpace.m),
        decoration: BoxDecoration(
          color: AppColors.surfaceOf(context),
          borderRadius: BorderRadius.circular(AppRadius.m),
          border: Border.all(color: AppColors.borderOf(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: AppSpace.s),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.inkOf(context),
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: AppColors.inkSoftOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


// ─── Challenge Dialog ─────────────────────────────────────────────────────────

class _ChallengeDialog extends StatelessWidget {
  final String challengerName;
  const _ChallengeDialog({required this.challengerName});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: const Color(0xFF1E1B4B),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                ),
              ),
              child: const Icon(Icons.sports_esports_rounded, color: Colors.white, size: 36),
            ),
            const SizedBox(height: 16),
            const Text(
              'Challenge!',
              style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 14, height: 1.5),
                children: [
                  TextSpan(
                    text: challengerName,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  const TextSpan(text: ' is challenging you to a 20-flag showdown!'),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white60,
                      side: const BorderSide(color: Colors.white24),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(AppLocalizations.of(context)!.decline, style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4F46E5),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                    ),
                    child: Text(AppLocalizations.of(context)!.accept, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Daily Quests Card ────────────────────────────────────────────────────────

class _DailyQuestsCard extends StatelessWidget {
  final List<DailyQuest> quests;
  final UserProfile? profile;

  const _DailyQuestsCard({required this.quests, required this.profile});

  @override
  Widget build(BuildContext context) {
    final questProgress = profile?.questProgress ?? {};

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Row(
              children: [
                Container(
                  width: 32, height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Center(child: Icon(AppIcons.quest, size: 17, color: Color(0xFFF59E0B))),
                ),
                const SizedBox(width: 10),
                Text(AppLocalizations.of(context)!.dailyQuests, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(AppLocalizations.of(context)!.today, style: TextStyle(fontSize: 11, color: Color(0xFFF59E0B), fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Quest items
          ...quests.asMap().entries.map((e) {
            final quest = e.value;
            final progress = questProgress[quest.id] ?? 0;
            final isCompleted = progress >= quest.target;
            final pct = (progress / quest.target).clamp(0.0, 1.0);

            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(quest.localizedTitle(context), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            Text(quest.localizedDescription(context), style: TextStyle(fontSize: 11, color: AppColors.inkSoftOf(context))),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Coins reward
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isCompleted
                              ? AppColors.success.withOpacity(0.1)
                              : const Color(0xFFF59E0B).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(AppIcons.coins, size: 12, color: Color(0xFFF59E0B)),
                            const SizedBox(width: 3),
                            Text(
                              '${quest.rewardCoins}',
                              style: TextStyle(
                                color: isCompleted ? AppColors.success : const Color(0xFFF59E0B),
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                            if (isCompleted) ...[
                              const SizedBox(width: 3),
                              Icon(Icons.check_circle_rounded, color: AppColors.success, size: 12),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  // Progress bar
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: pct,
                            backgroundColor: AppColors.surfaceVariantOf(context),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isCompleted ? AppColors.success : AppColors.primary,
                            ),
                            minHeight: 6,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$progress/${quest.target}',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.inkSoftOf(context)),
                      ),
                    ],
                  ),
                  if (e.key < quests.length - 1)
                    const Padding(padding: EdgeInsets.only(top: 8), child: Divider(height: 1)),
                ],
              ),
            );
          }),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

// ─── Review Banner ────────────────────────────────────────────────────────────

class _ReviewBanner extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  const _ReviewBanner({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.warning.withOpacity(0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.warning.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.refresh_rounded, color: AppColors.warning, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${AppLocalizations.of(context)!.reviewMistakes} ($count)',
                style: const TextStyle(
                  color: AppColors.warning,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                color: AppColors.warning, size: 13),
          ],
        ),
      ),
    );
  }
}


// ─── Language toggle ──────────────────────────────────────────────────────────

/// Both languages visible at once, the active one filled.
///
/// A dropdown made you tap, read a menu, then tap again — and a single "EN"
/// label is ambiguous about whether it names the current language or the one
/// you would switch to. With exactly two languages, showing both and
/// highlighting the active one answers that at a glance and switches in one tap.
class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle({
    required this.current,
    required this.onChanged,
    this.onDark = false,
  });

  final String current;
  final ValueChanged<String> onChanged;

  /// True when the toggle sits on a neutral sheet rather than the blue header,
  /// where the unselected label needs theme ink instead of translucent white.
  final bool onDark;

  static const _languages = [('en', 'EN'), ('ar', 'ع')];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppLocalizations.of(context)!.language,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: onDark
              ? AppColors.surfaceVariantOf(context)
              : Colors.black.withOpacity(0.16),
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: _languages.map((language) {
            final (code, label) = language;
            final selected = current == code;
            return GestureDetector(
              onTap: selected
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      onChanged(code);
                    },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: selected
                      ? (onDark ? AppColors.primary : Colors.white)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: selected
                        ? (onDark
                            ? AppColors.onColor(AppColors.primary)
                            : AppColors.primaryDark)
                        : (onDark
                            ? AppColors.inkSoftOf(context)
                            : Colors.white70),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

// ─── Settings sheet ───────────────────────────────────────────────────────────

/// Appearance and language, reachable with or without an account.
class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet({required this.onProfile});

  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final auth = context.watch<AuthService>();
    final localeProv = context.watch<LocaleProvider>();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpace.xl,
          AppSpace.xl,
          AppSpace.xl,
          AppSpace.xl + MediaQuery.of(context).padding.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.settings,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.inkOf(context),
              ),
            ),
            const SizedBox(height: AppSpace.xl),

            // ── Appearance ──
            Consumer<ThemeProvider>(
              builder: (context, themeProv, _) => Row(
                children: [
                  Icon(
                    themeProv.isDark
                        ? Icons.dark_mode_rounded
                        : Icons.light_mode_rounded,
                    color: AppColors.inkSoftOf(context),
                  ),
                  const SizedBox(width: AppSpace.m),
                  Expanded(
                    child: Text(
                      l10n.darkMode,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkOf(context),
                      ),
                    ),
                  ),
                  Switch(
                    value: themeProv.isDark,
                    onChanged: themeProv.setDark,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.l),

            // ── Language ──
            Row(
              children: [
                Icon(Icons.translate_rounded,
                    color: AppColors.inkSoftOf(context)),
                const SizedBox(width: AppSpace.m),
                Expanded(
                  child: Text(
                    l10n.language,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkOf(context),
                    ),
                  ),
                ),
                _LanguageToggle(
                  current: localeProv.locale.languageCode,
                  onChanged: (code) => localeProv.setLocale(Locale(code)),
                  onDark: true,
                ),
              ],
            ),
            const SizedBox(height: AppSpace.xl),

            ChunkyButton(
              label: auth.isSignedIn ? l10n.viewProfile : l10n.signIn,
              icon: auth.isSignedIn
                  ? Icons.person_rounded
                  : Icons.login_rounded,
              color: AppColors.brand,
              edgeColor: AppColors.brandEdge,
              height: 54,
              fontSize: 16,
              onPressed: onProfile,
            ),
          ],
        ),
      ),
    );
  }
}
