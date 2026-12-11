import 'package:geoguess_flags/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

class Achievement {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });

  /// Title in the player's language.
  ///
  /// The [title] field stays as the English source of truth and the fallback:
  /// a new entry added without a matching key still shows something readable
  /// instead of a blank row.
  String localizedTitle(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    switch (id) {
      case 'first_game': return l10n.achFirstGameTitle;
      case 'perfect_score': return l10n.achPerfectScoreTitle;
      case 'speed_demon': return l10n.achSpeedDemonTitle;
      case 'streak_3': return l10n.achStreak3Title;
      case 'streak_7': return l10n.achStreak7Title;
      case 'africa_expert': return l10n.achAfricaExpertTitle;
      case 'europe_expert': return l10n.achEuropeExpertTitle;
      case 'asia_expert': return l10n.achAsiaExpertTitle;
      case 'americas_expert': return l10n.achAmericasExpertTitle;
      case 'oceania_expert': return l10n.achOceaniaExpertTitle;
      case 'antarctic_expert': return l10n.achAntarcticExpertTitle;
      case 'world_master': return l10n.achWorldMasterTitle;
      case 'multiplayer_win': return l10n.achMultiplayerWinTitle;
      case 'quiz_master': return l10n.achQuizMasterTitle;
      case 'review_cleared': return l10n.achReviewClearedTitle;
      case 'streak30': return l10n.achStreak30Title;
      case 'games100': return l10n.achGames100Title;
      case 'capital_scholar': return l10n.achCapitalScholarTitle;
      case 'gold_rank': return l10n.achGoldRankTitle;
      case 'collector': return l10n.achCollectorTitle;
      case 'streak_master': return l10n.achStreakMasterTitle;
      default: return title;
    }
  }

  String localizedDescription(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    switch (id) {
      case 'first_game': return l10n.achFirstGameDesc;
      case 'perfect_score': return l10n.achPerfectScoreDesc;
      case 'speed_demon': return l10n.achSpeedDemonDesc;
      case 'streak_3': return l10n.achStreak3Desc;
      case 'streak_7': return l10n.achStreak7Desc;
      case 'africa_expert': return l10n.achAfricaExpertDesc;
      case 'europe_expert': return l10n.achEuropeExpertDesc;
      case 'asia_expert': return l10n.achAsiaExpertDesc;
      case 'americas_expert': return l10n.achAmericasExpertDesc;
      case 'oceania_expert': return l10n.achOceaniaExpertDesc;
      case 'antarctic_expert': return l10n.achAntarcticExpertDesc;
      case 'world_master': return l10n.achWorldMasterDesc;
      case 'multiplayer_win': return l10n.achMultiplayerWinDesc;
      case 'quiz_master': return l10n.achQuizMasterDesc;
      case 'review_cleared': return l10n.achReviewClearedDesc;
      case 'streak30': return l10n.achStreak30Desc;
      case 'games100': return l10n.achGames100Desc;
      case 'capital_scholar': return l10n.achCapitalScholarDesc;
      case 'gold_rank': return l10n.achGoldRankDesc;
      case 'collector': return l10n.achCollectorDesc;
      case 'streak_master': return l10n.achStreakMasterDesc;
      default: return description;
    }
  }
}

class Achievements {
  static const all = [
    Achievement(
      id: 'first_game',
      title: 'First Steps',
      description: 'Complete your first quiz',
      icon: Icons.star_rounded,
      color: Color(0xFF4F46E5),
    ),
    Achievement(
      id: 'perfect_score',
      title: 'Perfect Score',
      description: 'Get 100% accuracy in a quiz',
      icon: Icons.workspace_premium,
      color: Color(0xFFF59E0B),
    ),
    Achievement(
      id: 'speed_demon',
      title: 'Speed Demon',
      description: 'Answer 30+ flags correctly in Speed Mode',
      icon: Icons.bolt,
      color: Color(0xFFEF4444),
    ),
    Achievement(
      id: 'streak_3',
      title: 'On a Roll',
      description: 'Maintain a 3-day play streak',
      icon: Icons.local_fire_department_rounded,
      color: Color(0xFFF97316),
    ),
    Achievement(
      id: 'streak_7',
      title: 'Streak Champion',
      description: 'Maintain a 7-day play streak',
      icon: Icons.whatshot_rounded,
      color: Color(0xFFDC2626),
    ),
    Achievement(
      id: 'africa_expert',
      title: 'Africa Expert',
      description: 'Earn 3 stars on the Africa Continent Battle',
      icon: Icons.public_rounded,
      color: Color(0xFF10B981),
    ),
    Achievement(
      id: 'europe_expert',
      title: 'Europe Expert',
      description: 'Earn 3 stars on the Europe Continent Battle',
      icon: Icons.euro_rounded,
      color: Color(0xFF3B82F6),
    ),
    Achievement(
      id: 'asia_expert',
      title: 'Asia Expert',
      description: 'Earn 3 stars on the Asia Continent Battle',
      icon: Icons.temple_buddhist_rounded,
      color: Color(0xFFEC4899),
    ),
    Achievement(
      id: 'americas_expert',
      title: 'Americas Expert',
      description: 'Earn 3 stars on the Americas Continent Battle',
      icon: Icons.landscape_rounded,
      color: Color(0xFF3B82F6),
    ),
    Achievement(
      id: 'oceania_expert',
      title: 'Oceania Expert',
      description: 'Earn 3 stars on the Oceania Continent Battle',
      icon: Icons.waves_rounded,
      color: Color(0xFF06B6D4),
    ),
    Achievement(
      id: 'antarctic_expert',
      title: 'Antarctic Expert',
      description: 'Earn 3 stars on the Antarctic Continent Battle',
      icon: Icons.ac_unit_rounded,
      color: Color(0xFF64748B),
    ),
    Achievement(
      id: 'world_master',
      title: 'World Master',
      description: 'Complete the ALL flags quiz (254 countries)',
      icon: Icons.language_rounded,
      color: Color(0xFF7C3AED),
    ),
    Achievement(
      id: 'multiplayer_win',
      title: 'Online Champion',
      description: 'Win an online multiplayer match',
      icon: Icons.emoji_events_rounded,
      color: Color(0xFFF59E0B),
    ),
    Achievement(
      id: 'quiz_master',
      title: 'Quiz Master',
      description: 'Play 50 quiz games',
      icon: Icons.military_tech_rounded,
      color: Color(0xFF0891B2),
    ),
    Achievement(
      id: 'review_cleared',
      title: 'No More Mistakes',
      description: 'Clear all mistakes in Review Mode',
      icon: Icons.check_circle_rounded,
      color: Color(0xFF10B981),
    ),
    Achievement(
      id: 'streak30',
      title: 'Streak Legend',
      description: 'Maintain a 30-day play streak',
      icon: Icons.local_fire_department_rounded,
      color: Color(0xFFB91C1C),
    ),
    Achievement(
      id: 'games100',
      title: 'Veteran',
      description: 'Play 100 games',
      icon: Icons.shield_rounded,
      color: Color(0xFF4F46E5),
    ),
    Achievement(
      id: 'capital_scholar',
      title: 'Capital Expert',
      description: 'Finish 10 capitals games',
      icon: Icons.location_city_rounded,
      color: Color(0xFF0891B2),
    ),
    Achievement(
      id: 'gold_rank',
      title: 'Gold Rank',
      description: 'Reach the Gold tier in ranked play',
      icon: Icons.workspace_premium_rounded,
      color: Color(0xFFF59E0B),
    ),
    Achievement(
      id: 'collector',
      title: 'Collector',
      description: 'Own 3 shop cosmetics',
      icon: Icons.shopping_bag_rounded,
      color: Color(0xFF7C3AED),
    ),
    Achievement(
      id: 'streak_master',
      title: 'Streak Master',
      description: 'Reach a 15-answer streak in a single game',
      icon: Icons.bolt_rounded,
      color: Color(0xFFF97316),
    ),
  ];

  static Achievement? findById(String id) {
    try {
      return all.firstWhere((a) => a.id == id);
    } catch (_) {
      return null;
    }
  }
}
