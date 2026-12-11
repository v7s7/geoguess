import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/daily_challenge.dart';

/// One player's finished run of a day's challenge.
class DailyResult {
  const DailyResult({
    required this.dayId,
    required this.score,
    required this.correct,
    required this.total,
    required this.elapsedMs,
    this.results = const [],
  });

  final String dayId;
  final int score;
  final int correct;
  final int total;
  final int elapsedMs;

  /// One entry per question, in order. Drives the shareable grid.
  final List<bool> results;

  /// 🟩/⬜ per question — the thing people actually paste into a chat.
  String get grid => results.map((ok) => ok ? '🟩' : '⬜').join();
}

/// A row on the day's board.
class DailyBoardEntry {
  const DailyBoardEntry({
    required this.uid,
    required this.username,
    required this.score,
    required this.correct,
    required this.elapsedMs,
  });

  final String uid;
  final String username;
  final int score;
  final int correct;
  final int elapsedMs;
}

/// Tracks the daily challenge: whether today is done, the streak, and the
/// optional online board.
///
/// Everything a player needs to *play* lives in SharedPreferences, so the
/// challenge and the streak work signed out and offline. Firestore is only ever
/// an enhancement: if a submit or fetch fails the player still keeps their
/// score and streak, and the UI just doesn't show a rank.
class DailyChallengeService extends ChangeNotifier {
  /// The most streak freezes an account can hold at once.
  static const int maxFreezes = 2;

  // Keys are namespaced per account. They used to be device-wide, so two
  // players sharing a phone shared one streak, and signing in as someone else
  // inherited their "already played today".
  String _scope = '';

  String get _kLastPlayedId => 'daily_last_played_id$_scope';
  String get _kLastScore => 'daily_last_score$_scope';
  String get _kLastCorrect => 'daily_last_correct$_scope';
  String get _kStreak => 'daily_streak$_scope';
  String get _kBestStreak => 'daily_best_streak$_scope';
  String get _kPlayedCount => 'daily_played_count$_scope';
  String get _kStartedId => 'daily_started_id$_scope';
  String get _kLastGrid => 'daily_last_grid$_scope';
  String get _kFreezes => 'daily_freezes$_scope';

  /// Points the service at one account's data (or the signed-out device slot).
  ///
  /// Signed-out play keeps the original unsuffixed keys, so an existing streak
  /// survives this change.
  Future<void> setAccount(String? uid) async {
    final next = uid == null ? '' : '_$uid';
    if (next == _scope) return;
    _scope = next;
    _loaded = false;
    await load();
  }

  String? _lastPlayedId;
  int _lastScore = 0;
  int _lastCorrect = 0;
  String _lastGrid = '';
  int _streak = 0;
  int _bestStreak = 0;
  int _playedCount = 0;
  int _freezes = 0;
  bool _loaded = false;

  /// Rank on today's board, once a submit has come back. Null when signed out,
  /// offline, or still in flight.
  int? _todayRank;

  bool get isLoaded => _loaded;
  int get streak => _streak;
  int get bestStreak => _bestStreak;
  int get playedCount => _playedCount;
  int get lastScore => _lastScore;
  int get lastCorrect => _lastCorrect;

  /// Streak freezes held, each able to bridge one missed day.
  int get freezes => _freezes;

  /// The 🟩/⬜ grid from the most recent completed day.
  String get lastGrid => _lastGrid;
  int? get todayRank => _todayRank;

  /// True once today's run is finished — the challenge is one attempt a day.
  bool get playedToday => _lastPlayedId == DailyChallenge.todayId();

  /// The streak as it will read *after* today is played, used for the
  /// "keep your streak" nudge on the home screen.
  int get streakIfPlayedToday => playedToday ? _streak : _streak + 1;

  /// True when the player has a live streak that needs today's play — or a
  /// freeze — to survive.
  bool get streakAtRisk =>
      !playedToday &&
      _streak > 0 &&
      (_yesterdayWasPlayed || _freezesCanBridgeToToday);

  bool get _yesterdayWasPlayed {
    final last = _lastPlayedId;
    if (last == null) return false;
    return DailyChallenge.isConsecutive(last, DailyChallenge.todayId());
  }

  /// True when the held freezes cover every day missed since the last play,
  /// so playing today would still extend the streak rather than restart it.
  bool get _freezesCanBridgeToToday {
    final last = _lastPlayedId;
    if (last == null || _streak == 0) return false;
    final gap = DailyChallenge.daysBetween(last, DailyChallenge.todayId());
    return gap >= 2 && gap - 1 <= _freezes;
  }

  /// Marks today's challenge as begun, so force-quitting mid-run cannot be
  /// used to replay the same ten flags with the answers already known.
  Future<void> markStarted(String dayId) async {
    if (_lastPlayedId == dayId) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kStartedId, dayId);
    } catch (_) {
      // Losing the marker only costs the anti-replay guard, not the game.
    }
  }

  Future<void> load() async {
    if (_loaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _lastPlayedId = prefs.getString(_kLastPlayedId);
      _lastScore = prefs.getInt(_kLastScore) ?? 0;
      _lastCorrect = prefs.getInt(_kLastCorrect) ?? 0;
      _lastGrid = prefs.getString(_kLastGrid) ?? '';
      _streak = prefs.getInt(_kStreak) ?? 0;
      _bestStreak = prefs.getInt(_kBestStreak) ?? 0;
      _playedCount = prefs.getInt(_kPlayedCount) ?? 0;
      _freezes = prefs.getInt(_kFreezes) ?? 0;

      // Started but never finished — a force-quit. Count it as played with a
      // zero score rather than handing back a fresh attempt at a set of flags
      // the player has already seen. Applied after the reads above, or the
      // stored values would overwrite it straight back.
      final started = prefs.getString(_kStartedId);
      if (started != null &&
          started != _lastPlayedId &&
          started == DailyChallenge.todayId()) {
        _lastPlayedId = started;
        _lastScore = 0;
        _lastCorrect = 0;
        _playedCount += 1;
        // An abandoned run does not extend a streak, but it must not silently
        // preserve yesterday's either — recordResult never ran for it.
        _streak = 0;
        await prefs.setString(_kLastPlayedId, started);
        await prefs.setInt(_kLastScore, 0);
        await prefs.setInt(_kLastCorrect, 0);
        await prefs.setInt(_kPlayedCount, _playedCount);
        await prefs.setInt(_kStreak, 0);
      }

      // A streak only survives if the last play was today or yesterday — or
      // if the held freezes could still bridge every missed day. Freezes are
      // spent in recordResult, never here: until today is actually played the
      // streak is merely at risk, not dead.
      final last = _lastPlayedId;
      if (last != null &&
          !playedToday &&
          !_yesterdayWasPlayed &&
          !_freezesCanBridgeToToday) {
        _streak = 0;
        await prefs.setInt(_kStreak, 0);
      }
    } catch (_) {
      // Prefs unavailable — fall back to a clean slate rather than blocking.
    } finally {
      _loaded = true;
      notifyListeners();
    }
  }

  /// Records a finished run locally and returns the new streak.
  Future<int> recordResult(DailyResult result) async {
    final alreadyPlayed = _lastPlayedId == result.dayId;

    if (!alreadyPlayed) {
      final last = _lastPlayedId;
      final gap = last == null ? -1 : DailyChallenge.daysBetween(last, result.dayId);
      final missed = gap - 1;
      if (gap == 1) {
        _streak += 1;
      } else if (_streak > 0 && gap >= 2 && missed <= _freezes) {
        // One freeze per missed day. A gap the freezes cannot fully cover
        // resets the streak and spends nothing — they would be wasted on a
        // streak that is already lost.
        _freezes -= missed;
        _streak += 1;
      } else {
        _streak = 1;
      }
      _playedCount += 1;
    }

    _lastPlayedId = result.dayId;
    _lastScore = result.score;
    _lastCorrect = result.correct;
    _lastGrid = result.grid;
    if (_streak > _bestStreak) _bestStreak = _streak;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLastPlayedId, result.dayId);
      await prefs.setInt(_kLastScore, result.score);
      await prefs.setInt(_kLastCorrect, result.correct);
      await prefs.setString(_kLastGrid, result.grid);
      await prefs.setInt(_kStreak, _streak);
      await prefs.setInt(_kBestStreak, _bestStreak);
      await prefs.setInt(_kPlayedCount, _playedCount);
      await prefs.setInt(_kFreezes, _freezes);
    } catch (_) {
      // The in-memory values still drive this session's UI.
    }

    return _streak;
  }

  /// Grants one purchased streak freeze. Returns false at the [maxFreezes]
  /// cap, in which case nothing changes and nothing should have been charged.
  Future<bool> addFreeze() async {
    if (_freezes >= maxFreezes) return false;
    _freezes += 1;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kFreezes, _freezes);
    } catch (_) {
      // The in-memory count still protects this session's streak.
    }
    return true;
  }

  CollectionReference<Map<String, dynamic>> _entries(String dayId) =>
      FirebaseFirestore.instance
          .collection('dailyChallenges')
          .doc(dayId)
          .collection('entries');

  /// Publishes a score to the day's board and resolves the player's rank.
  ///
  /// Returns null when the board is unreachable (signed out, offline, or rules
  /// not deployed yet) — callers show the local result and nothing else.
  Future<int?> submitToBoard({
    required DailyResult result,
    required String uid,
    required String username,
  }) async {
    try {
      // Never let a later, worse run replace a better one. The daily is one
      // attempt, but a retry after a crash or a second device could otherwise
      // demote a score that is already on the board.
      final existing = await _entries(result.dayId).doc(uid).get();
      if (existing.exists) {
        final prev = (existing.data()?['score'] as num?)?.toInt() ?? -1;
        if (prev > result.score) {
          final ahead = await _entries(result.dayId)
              .where('score', isGreaterThan: prev)
              .count()
              .get();
          _todayRank = (ahead.count ?? 0) + 1;
          notifyListeners();
          return _todayRank;
        }
      }

      await _entries(result.dayId).doc(uid).set({
        'uid': uid,
        'username': username,
        'score': result.score,
        'correct': result.correct,
        'total': result.total,
        'elapsedMs': result.elapsedMs,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Rank = everyone strictly ahead of you, plus one.
      final ahead = await _entries(result.dayId)
          .where('score', isGreaterThan: result.score)
          .count()
          .get();

      _todayRank = (ahead.count ?? 0) + 1;
      notifyListeners();
      return _todayRank;
    } catch (_) {
      return null;
    }
  }

  /// How many people have finished today. Null when unavailable.
  Future<int?> playersToday() async {
    try {
      final snap = await _entries(DailyChallenge.todayId()).count().get();
      return snap.count;
    } catch (_) {
      return null;
    }
  }

  /// Top scores for a day, best first. Empty when unavailable.
  Future<List<DailyBoardEntry>> topEntries({String? dayId, int limit = 50}) async {
    try {
      final snap = await _entries(dayId ?? DailyChallenge.todayId())
          .orderBy('score', descending: true)
          .orderBy('elapsedMs')
          .limit(limit)
          .get();

      return snap.docs.map((doc) {
        final data = doc.data();
        return DailyBoardEntry(
          uid: (data['uid'] as String?) ?? doc.id,
          username: (data['username'] as String?) ?? 'Player',
          score: (data['score'] as num?)?.toInt() ?? 0,
          correct: (data['correct'] as num?)?.toInt() ?? 0,
          elapsedMs: (data['elapsedMs'] as num?)?.toInt() ?? 0,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }
}
