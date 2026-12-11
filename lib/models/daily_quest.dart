import 'package:flutter/material.dart';
import 'package:geoguess_flags/l10n/app_localizations.dart';
import 'dart:math';

enum QuestType {
  playGames,
  correctAnswers,
  winMultiplayer,
  speedMode,
  continentBattle,
  dailyChallenge,
  answerStreak,
  scoreInGame,
  capitalsGames,
}

class DailyQuest {
  final String id;
  final QuestType type;
  final String title;
  final String description;
  final int target;
  final int rewardCoins;

  const DailyQuest({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.target,
    required this.rewardCoins,
  });

  /// Title in the player's language.
  ///
  /// The [title] field stays as the English source of truth and the fallback:
  /// a new entry added without a matching key still shows something readable
  /// instead of a blank row.
  String localizedTitle(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    switch (id) {
      case 'play5': return l10n.questPlay5Title;
      case 'correct50': return l10n.questCorrect50Title;
      case 'win_mp': return l10n.questWinMpTitle;
      case 'speed1': return l10n.questSpeed1Title;
      case 'correct100': return l10n.questCorrect100Title;
      case 'play10': return l10n.questPlay10Title;
      case 'battle1': return l10n.questBattle1Title;
      case 'daily1': return l10n.questDaily1Title;
      case 'streak10': return l10n.questStreak10Title;
      case 'score800': return l10n.questScore800Title;
      case 'capitals3': return l10n.questCapitals3Title;
      default: return title;
    }
  }

  String localizedDescription(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    switch (id) {
      case 'play5': return l10n.questPlay5Desc;
      case 'correct50': return l10n.questCorrect50Desc;
      case 'win_mp': return l10n.questWinMpDesc;
      case 'speed1': return l10n.questSpeed1Desc;
      case 'correct100': return l10n.questCorrect100Desc;
      case 'play10': return l10n.questPlay10Desc;
      case 'battle1': return l10n.questBattle1Desc;
      case 'daily1': return l10n.questDaily1Desc;
      case 'streak10': return l10n.questStreak10Desc;
      case 'score800': return l10n.questScore800Desc;
      case 'capitals3': return l10n.questCapitals3Desc;
      default: return description;
    }
  }
}

class QuestDefinitions {
  static const all = [
    DailyQuest(
      id: 'play5',
      type: QuestType.playGames,
      title: 'Flag Explorer',
      description: 'Play 5 games',
      target: 5,
      rewardCoins: 50,
    ),
    DailyQuest(
      id: 'correct50',
      type: QuestType.correctAnswers,
      title: 'Sharp Eye',
      description: 'Get 50 correct answers',
      target: 50,
      rewardCoins: 75,
    ),
    DailyQuest(
      id: 'win_mp',
      type: QuestType.winMultiplayer,
      title: 'Online Warrior',
      description: 'Win 1 multiplayer match',
      target: 1,
      rewardCoins: 100,
    ),
    DailyQuest(
      id: 'speed1',
      type: QuestType.speedMode,
      title: 'Speed Runner',
      description: 'Complete Speed Mode once',
      target: 1,
      rewardCoins: 60,
    ),
    DailyQuest(
      id: 'correct100',
      type: QuestType.correctAnswers,
      title: 'Flag Master',
      description: 'Get 100 correct answers',
      target: 100,
      rewardCoins: 120,
    ),
    DailyQuest(
      id: 'play10',
      type: QuestType.playGames,
      title: 'Dedicated Player',
      description: 'Play 10 games',
      target: 10,
      rewardCoins: 80,
    ),
    DailyQuest(
      id: 'battle1',
      type: QuestType.continentBattle,
      title: 'Continent Conqueror',
      description: 'Complete a Continent Battle',
      target: 1,
      rewardCoins: 90,
    ),
    DailyQuest(
      id: 'daily1',
      type: QuestType.dailyChallenge,
      title: 'Daily Devotee',
      description: "Complete today's Daily Challenge",
      target: 1,
      rewardCoins: 70,
    ),
    DailyQuest(
      id: 'streak10',
      type: QuestType.answerStreak,
      title: 'On Fire',
      description: 'Reach a 10-answer streak in a single game',
      target: 1,
      rewardCoins: 80,
    ),
    DailyQuest(
      id: 'score800',
      type: QuestType.scoreInGame,
      title: 'Point Hunter',
      description: 'Score 800 points in a single game',
      target: 1,
      rewardCoins: 100,
    ),
    DailyQuest(
      id: 'capitals3',
      type: QuestType.capitalsGames,
      title: 'Capital Scholar',
      description: 'Finish 3 capitals games',
      target: 3,
      rewardCoins: 75,
    ),
  ];

  /// Returns 3 deterministic quests for today based on date seed
  static List<DailyQuest> getForToday() {
    final now = DateTime.now();
    final seed = now.year * 10000 + now.month * 100 + now.day;
    final rnd = Random(seed);
    final shuffled = List<DailyQuest>.from(all)..shuffle(rnd);
    return shuffled.take(3).toList();
  }
}
