import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../models/country.dart' show kContinents, localizedRegionName;
import '../models/elo_tier.dart';
import '../services/auth_service.dart';
import '../services/leaderboard_service.dart';
import '../services/user_service.dart';
import '../theme/app_theme.dart';
import 'package:geoguess_flags/l10n/app_localizations.dart';
import '../theme/app_icons.dart';

class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({super.key});

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage>
    with SingleTickerProviderStateMixin {
  final _service = LeaderboardService();
  late TabController _tabController;

  List<LeaderboardEntry> _scoreEntries = [];
  List<LeaderboardEntry> _eloEntries = [];
  int _myRank = 0;
  int _myEloRank = 0;
  int _myElo = 1000;
  bool _loading = true;
  String? _error;

  /// Which continent the third tab is ranking. Asia is only the opening pick;
  /// the chips switch it.
  String _continent = 'Asia';
  List<LeaderboardEntry> _continentEntries = [];
  int _myContinentRank = 0;
  bool _continentLoading = false;
  String? _continentError;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    // The rank badge shows whichever ranking the visible tab is about, so it
    // has to rebuild when the tab changes.
    _tabController.addListener(_onTabChanged);
    _load();
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    setState(() {});
    // Six continents is six queries, so the boards are fetched on arrival
    // rather than up front with the other two tabs.
    if (_tabController.index == 2 &&
        _continentEntries.isEmpty &&
        !_continentLoading) {
      _loadContinent(_continent);
    }
  }

  Future<void> _loadContinent(String continent) async {
    setState(() {
      _continent = continent;
      _continentLoading = true;
      _continentError = null;
    });
    try {
      final uid = context.read<AuthService>().uid;
      // Brings a pre-existing player's stars onto their leaderboard row before
      // the board is read, so they are not missing from their own ranking.
      if (uid != null) {
        await UserService().syncContinentStarsToLeaderboard(uid);
      }
      final entries = await _service.getTopPlayersByContinent(continent);
      final rank =
          uid != null ? await _service.getMyContinentRank(uid, continent) : 0;
      if (!mounted) return;
      // A slow query for a continent the user already tapped away from must not
      // overwrite the one now on screen.
      if (continent != _continent) return;
      setState(() {
        _continentEntries = entries;
        _myContinentRank = rank;
        _continentLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      // Same guard as the success path: a failure for a continent the user has
      // already tapped away from must not blank the board they are looking at.
      if (continent != _continent) return;
      setState(() {
        _continentError = e.toString();
        _continentLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  /// Rank for the ranking currently on screen — the ELO tab was showing the
  /// global-score rank, which is a different number entirely.
  int get _visibleRank => switch (_tabController.index) {
        0 => _myRank,
        1 => _myEloRank,
        _ => _myContinentRank,
      };

  Future<void> _load() async {
    try {
      final uid = context.read<AuthService>().uid;
      final scoreEntries = await _service.getTopPlayers();
      final eloEntries = await _service.getTopPlayersByElo();
      final rank = uid != null ? await _service.getMyRank(uid) : 0;
      final eloRank = uid != null ? await _service.getMyEloRank(uid) : 0;
      // Get my ELO from profile
      int myElo = 1000;
      if (uid != null) {
        final profile = await UserService().getProfile(uid);
        myElo = profile?.eloRating ?? 1000;
      }
      if (mounted) {
        setState(() {
          _scoreEntries = scoreEntries;
          _eloEntries = eloEntries;
          _myRank = rank;
          _myEloRank = eloRank;
          _myElo = myElo;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final myUid = context.read<AuthService>().uid;

    return Scaffold(
      body: Column(
        children: [
          // ── Header ─────────────────────────────────────────────
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [Color(0xFFD97706), Color(0xFFF59E0B)]),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                        Expanded(
                          child: Row(
                            children: [
                              const Icon(AppIcons.trophy, color: Colors.white, size: 22),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(AppLocalizations.of(context)!.leaderboard,
                                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                                    overflow: TextOverflow.ellipsis),
                              ),
                            ],
                          ),
                        ),
                        // My rank badge
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (_visibleRank > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(AppLocalizations.of(context)!.rankNumber(_visibleRank),
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                              ),
                            const SizedBox(height: 2),
                            // ELO tier badge
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${EloTier.getLabel(_myElo)} · $_myElo ELO',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 11),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Tab bar
                    TabBar(
                      controller: _tabController,
                      indicator: BoxDecoration(
                        color: Colors.white.withOpacity(0.25),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      labelColor: Colors.white,
                      unselectedLabelColor: Colors.white60,
                      labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      tabs: [
                        Tab(text: AppLocalizations.of(context)!.globalScore),
                        Tab(text: AppLocalizations.of(context)!.eloRank),
                        Tab(text: AppLocalizations.of(context)!.continentsTab),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Content
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text('${AppLocalizations.of(context)!.failedToLoad}: $_error'))
                    : TabBarView(
                        controller: _tabController,
                        children: [
                          _buildScoreTab(myUid),
                          _buildEloTab(myUid),
                          _buildContinentTab(myUid),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildScoreTab(String? myUid) {
    if (_scoreEntries.isEmpty) {
      return Center(child: Text(AppLocalizations.of(context)!.noPlayersYet));
    }
    return Column(
      children: [
        if (_scoreEntries.length >= 3)
          _buildPodium(_scoreEntries),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: _scoreEntries.length,
            itemBuilder: (context, i) {
              final e = _scoreEntries[i];
              final isMe = e.uid == myUid;
              return _EntryTile(entry: e, isMe: isMe, delay: i * 30, showElo: false);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEloTab(String? myUid) {
    if (_eloEntries.isEmpty) {
      return Center(child: Text(AppLocalizations.of(context)!.noEloDataYet));
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: _eloEntries.length,
      itemBuilder: (context, i) {
        final e = _eloEntries[i];
        final isMe = e.uid == myUid;
        return _EloEntryTile(entry: e, isMe: isMe, delay: i * 30);
      },
    );
  }

  Widget _buildContinentTab(String? myUid) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      children: [
        // Continent picker
        SizedBox(
          height: 56,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            itemCount: kContinents.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final continent = kContinents[i];
              final selected = continent == _continent;
              return ChoiceChip(
                label: Text(localizedRegionName(context, continent)),
                selected: selected,
                // Re-tapping the current chip would refetch for nothing.
                onSelected: (_) => selected ? null : _loadContinent(continent),
                labelStyle: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: selected ? Colors.white : AppColors.inkOf(context),
                ),
                selectedColor: AppColors.primary,
                backgroundColor: AppColors.surfaceOf(context),
                showCheckmark: false,
              );
            },
          ),
        ),
        // "King of Asia" — names the board so the ranking is not ambiguous.
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
          child: Row(
            children: [
              const Icon(AppIcons.crown, size: 18, color: Color(0xFFF59E0B)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.kingOf(localizedRegionName(context, _continent)),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.inkOf(context),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _continentLoading
              ? const Center(child: CircularProgressIndicator())
              : _continentError != null
                  ? Center(child: Text('${l10n.failedToLoad}: $_continentError'))
                  : _continentEntries.isEmpty
                      ? Center(child: Text(l10n.noContinentChampionsYet))
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 4),
                          itemCount: _continentEntries.length,
                          itemBuilder: (context, i) {
                            final e = _continentEntries[i];
                            return _ContinentEntryTile(
                              entry: e,
                              continent: _continent,
                              isMe: e.uid == myUid,
                              delay: i * 30,
                            );
                          },
                        ),
        ),
      ],
    );
  }

  Widget _buildPodium(List<LeaderboardEntry> entries) {
    final top3 = entries.take(3).toList();
    return Container(
      color: AppColors.bgOf(context),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _PodiumItem(entry: top3[1], rank: 2, height: 70),
          const SizedBox(width: 8),
          _PodiumItem(entry: top3[0], rank: 1, height: 100),
          const SizedBox(width: 8),
          _PodiumItem(entry: top3[2], rank: 3, height: 55),
        ],
      ),
    ).animate().fadeIn(duration: 500.ms);
  }
}

class _PodiumItem extends StatelessWidget {
  final LeaderboardEntry entry;
  final int rank;
  final double height;
  const _PodiumItem({required this.entry, required this.rank, required this.height});

  Color get _color => rank == 1 ? Colors.amber : rank == 2 ? Colors.grey.shade400 : const Color(0xFFCD7F32);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Icon(AppIcons.podium(rank), size: 26, color: AppIcons.podiumColor(rank)),
          const SizedBox(height: 4),
          Text(entry.username, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.inkOf(context)), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text('${entry.totalScore}', style: TextStyle(fontSize: 11, color: AppColors.inkSoftOf(context))),
          const SizedBox(height: 6),
          Container(
            height: height,
            decoration: BoxDecoration(
              color: _color.withOpacity(0.15),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
              border: Border.all(color: _color.withOpacity(0.4)),
            ),
            child: Center(
              child: Text('#$rank', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _color)),
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  final LeaderboardEntry entry;
  final bool isMe;
  final int delay;
  final bool showElo;
  const _EntryTile({required this.entry, required this.isMe, required this.delay, this.showElo = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isMe ? AppColors.primary.withOpacity(0.08) : AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isMe ? AppColors.primary.withOpacity(0.4) : AppColors.borderOf(context),
          width: isMe ? 2 : 1,
        ),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6)],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(
              '#${entry.rank}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: entry.rank <= 3 ? Colors.amber.shade700 : AppColors.inkSoftOf(context),
              ),
            ),
          ),
          CircleAvatar(
            radius: 18,
            backgroundColor: isMe ? AppColors.primary : AppColors.borderOf(context),
            child: Text(
              entry.username.isNotEmpty ? entry.username[0].toUpperCase() : '?',
              style: TextStyle(fontWeight: FontWeight.bold, color: isMe ? Colors.white : AppColors.inkOf(context)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(entry.username, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.inkOf(context))),
                    if (isMe) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(8)),
                        child: Text(AppLocalizations.of(context)!.youLabel, style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ],
                ),
                Text('${entry.gamesPlayed} games · ${entry.gamesWon} wins',
                    style: TextStyle(fontSize: 11, color: AppColors.inkSoftOf(context))),
              ],
            ),
          ),
          Text(
            '${entry.totalScore}',
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.primary),
          ),
        ],
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: delay), duration: 300.ms).slideX(begin: 0.1, end: 0);
  }
}

/// A row on a per-continent board: rank, player, and their stars for that
/// continent out of three.
class _ContinentEntryTile extends StatelessWidget {
  final LeaderboardEntry entry;
  final String continent;
  final bool isMe;
  final int delay;
  const _ContinentEntryTile({
    required this.entry,
    required this.continent,
    required this.isMe,
    required this.delay,
  });

  @override
  Widget build(BuildContext context) {
    final stars = entry.starsFor(continent);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isMe
            ? AppColors.primary.withOpacity(0.08)
            : AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isMe
              ? AppColors.primary.withOpacity(0.4)
              : AppColors.borderOf(context),
          width: isMe ? 2 : 1,
        ),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6)],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(
              '#${entry.rank}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: entry.rank <= 3
                    ? Colors.amber.shade700
                    : AppColors.inkSoftOf(context),
              ),
            ),
          ),
          CircleAvatar(
            radius: 18,
            backgroundColor:
                isMe ? AppColors.primary : AppColors.borderOf(context),
            child: Text(
              entry.username.isNotEmpty ? entry.username[0].toUpperCase() : '?',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isMe ? Colors.white : AppColors.inkOf(context),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    entry.username,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppColors.inkOf(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isMe) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      AppLocalizations.of(context)!.youLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Three stars is the ceiling, so showing the empty ones tells a
          // player how much headroom is left rather than just a number.
          Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(
              3,
              (i) => Icon(
                i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                size: 18,
                color: i < stars
                    ? Colors.amber.shade600
                    : AppColors.borderOf(context),
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: delay), duration: 300.ms).slideX(begin: 0.1, end: 0);
  }
}

class _EloEntryTile extends StatelessWidget {
  final LeaderboardEntry entry;
  final bool isMe;
  final int delay;
  const _EloEntryTile({required this.entry, required this.isMe, required this.delay});

  @override
  Widget build(BuildContext context) {
    final tierLabel = EloTier.getLabel(entry.eloRating);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isMe ? AppColors.primary.withOpacity(0.08) : AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isMe ? AppColors.primary.withOpacity(0.4) : AppColors.borderOf(context),
          width: isMe ? 2 : 1,
        ),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6)],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(
              '#${entry.rank}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: entry.rank <= 3 ? Colors.amber.shade700 : AppColors.inkSoftOf(context),
              ),
            ),
          ),
          CircleAvatar(
            radius: 18,
            backgroundColor: isMe ? AppColors.primary : AppColors.borderOf(context),
            child: Text(
              entry.username.isNotEmpty ? entry.username[0].toUpperCase() : '?',
              style: TextStyle(fontWeight: FontWeight.bold, color: isMe ? Colors.white : AppColors.inkOf(context)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(entry.username, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.inkOf(context))),
                    if (isMe) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(8)),
                        child: Text(AppLocalizations.of(context)!.youLabel, style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ],
                ),
                // Tier badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    tierLabel,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.amber),
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${entry.eloRating}',
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.secondary),
          ),
        ],
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: delay), duration: 300.ms).slideX(begin: 0.1, end: 0);
  }
}
