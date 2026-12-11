import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../startup_logger.dart';

/// The handful of events that answer the questions worth asking after launch:
/// do people finish a first game, which modes get played, and does the paywall
/// convert.
///
/// Deliberately small. A wide event surface costs more to maintain than it
/// returns, and Firebase caps custom events at 500 names anyway. Add an event
/// when there is a decision waiting on it, not before.
///
/// Every call is fire-and-forget and swallows its own failures — analytics must
/// never be the reason a game does not start. Disabled in debug so local play
/// does not skew the numbers, and skipped entirely when Firebase failed to come
/// up.
class AnalyticsService {
  static final AnalyticsService _instance = AnalyticsService._internal();
  factory AnalyticsService() => _instance;
  AnalyticsService._internal();

  FirebaseAnalytics? _analytics;

  bool get _available => _analytics != null;

  void initialize() {
    if (kDebugMode || Firebase.apps.isEmpty) return;
    try {
      _analytics = FirebaseAnalytics.instance;
      startupLog('Analytics ready');
    } catch (e) {
      startupLog('Analytics unavailable: $e');
    }
  }

  Future<void> _log(String name, [Map<String, Object>? params]) async {
    if (!_available) return;
    try {
      await _analytics!.logEvent(name: name, parameters: params);
    } catch (_) {
      // Never surfaced: a dropped metric is not worth interrupting play.
    }
  }

  /// [mode] is the GameMode name; [questionCount] separates a quick 10 from a
  /// full run when reading drop-off.
  Future<void> gameStarted({
    required String mode,
    required int questionCount,
  }) =>
      _log('game_started', {'mode': mode, 'question_count': questionCount});

  /// Logged only on a real finish, never on quit — otherwise completion rate
  /// counts abandoned games as successes and the funnel means nothing.
  Future<void> gameFinished({
    required String mode,
    required int score,
    required int correct,
    required int total,
  }) =>
      _log('game_finished', {
        'mode': mode,
        'score': score,
        'correct': correct,
        'total': total,
      });

  /// [source] records which screen sent the player to the paywall, which is
  /// what tells you where an upgrade prompt actually works.
  Future<void> paywallShown({required String source}) =>
      _log('paywall_shown', {'source': source});

  Future<void> purchaseCompleted({required String productId}) =>
      _log('purchase_completed', {'product_id': productId});

  Future<void> dailyChallengeCompleted({required int streak}) =>
      _log('daily_challenge_completed', {'streak': streak});
}
