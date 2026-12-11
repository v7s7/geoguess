import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'GeoGuess Flags'**
  String get appTitle;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @learn.
  ///
  /// In en, this message translates to:
  /// **'Learn & Explore'**
  String get learn;

  /// No description provided for @region.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get region;

  /// No description provided for @capital.
  ///
  /// In en, this message translates to:
  /// **'Capital'**
  String get capital;

  /// No description provided for @population.
  ///
  /// In en, this message translates to:
  /// **'Population'**
  String get population;

  /// No description provided for @asia.
  ///
  /// In en, this message translates to:
  /// **'Asia'**
  String get asia;

  /// No description provided for @europe.
  ///
  /// In en, this message translates to:
  /// **'Europe'**
  String get europe;

  /// No description provided for @africa.
  ///
  /// In en, this message translates to:
  /// **'Africa'**
  String get africa;

  /// No description provided for @oceania.
  ///
  /// In en, this message translates to:
  /// **'Oceania'**
  String get oceania;

  /// No description provided for @americas.
  ///
  /// In en, this message translates to:
  /// **'Americas'**
  String get americas;

  /// No description provided for @antarctic.
  ///
  /// In en, this message translates to:
  /// **'Antarctic'**
  String get antarctic;

  /// No description provided for @filterByRegion.
  ///
  /// In en, this message translates to:
  /// **'Filter by Region'**
  String get filterByRegion;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search Country...'**
  String get search;

  /// No description provided for @tapToReveal.
  ///
  /// In en, this message translates to:
  /// **'Tap to reveal details'**
  String get tapToReveal;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @practiceMode.
  ///
  /// In en, this message translates to:
  /// **'Practice Mode'**
  String get practiceMode;

  /// No description provided for @quizMode.
  ///
  /// In en, this message translates to:
  /// **'Quiz Mode'**
  String get quizMode;

  /// No description provided for @gameMode.
  ///
  /// In en, this message translates to:
  /// **'Game Mode'**
  String get gameMode;

  /// No description provided for @questionsCount.
  ///
  /// In en, this message translates to:
  /// **'Number of Questions'**
  String get questionsCount;

  /// No description provided for @choicesCount.
  ///
  /// In en, this message translates to:
  /// **'Number of Choices'**
  String get choicesCount;

  /// No description provided for @timer.
  ///
  /// In en, this message translates to:
  /// **'Timer'**
  String get timer;

  /// No description provided for @seconds.
  ///
  /// In en, this message translates to:
  /// **'seconds'**
  String get seconds;

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get off;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start Game'**
  String get start;

  /// No description provided for @score.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get score;

  /// No description provided for @question.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get question;

  /// No description provided for @endGame.
  ///
  /// In en, this message translates to:
  /// **'End Game'**
  String get endGame;

  /// No description provided for @endGameConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to end the game?'**
  String get endGameConfirm;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @iKnowIt.
  ///
  /// In en, this message translates to:
  /// **'I know it'**
  String get iKnowIt;

  /// No description provided for @iDontKnowIt.
  ///
  /// In en, this message translates to:
  /// **'I don\'t know it'**
  String get iDontKnowIt;

  /// No description provided for @correctAnswerIs.
  ///
  /// In en, this message translates to:
  /// **'The correct answer is:'**
  String get correctAnswerIs;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @gameOver.
  ///
  /// In en, this message translates to:
  /// **'Game Over'**
  String get gameOver;

  /// No description provided for @finalScore.
  ///
  /// In en, this message translates to:
  /// **'Final Score'**
  String get finalScore;

  /// No description provided for @outOf.
  ///
  /// In en, this message translates to:
  /// **'out of'**
  String get outOf;

  /// No description provided for @backToHome.
  ///
  /// In en, this message translates to:
  /// **'Back to Home'**
  String get backToHome;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading countries...'**
  String get loading;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Failed to load data'**
  String get error;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @whatCountry.
  ///
  /// In en, this message translates to:
  /// **'What country is this flag?'**
  String get whatCountry;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @reviewMistakes.
  ///
  /// In en, this message translates to:
  /// **'Review Mistakes'**
  String get reviewMistakes;

  /// No description provided for @noMistakes.
  ///
  /// In en, this message translates to:
  /// **'Great job! No mistakes to review yet.'**
  String get noMistakes;

  /// No description provided for @mistakesCleared.
  ///
  /// In en, this message translates to:
  /// **'Mistake corrected!'**
  String get mistakesCleared;

  /// No description provided for @gameSetup.
  ///
  /// In en, this message translates to:
  /// **'Game Setup'**
  String get gameSetup;

  /// No description provided for @enableHints.
  ///
  /// In en, this message translates to:
  /// **'Enable Hints'**
  String get enableHints;

  /// No description provided for @showContinentHint.
  ///
  /// In en, this message translates to:
  /// **'Show Continent'**
  String get showContinentHint;

  /// No description provided for @showCapitalHint.
  ///
  /// In en, this message translates to:
  /// **'Show Capital City'**
  String get showCapitalHint;

  /// No description provided for @hint.
  ///
  /// In en, this message translates to:
  /// **'Hint'**
  String get hint;

  /// No description provided for @tapForHint.
  ///
  /// In en, this message translates to:
  /// **'Tap for Hint'**
  String get tapForHint;

  /// No description provided for @typeAnswer.
  ///
  /// In en, this message translates to:
  /// **'Type the country name'**
  String get typeAnswer;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @typeMode.
  ///
  /// In en, this message translates to:
  /// **'Typing Mode (No Choices)'**
  String get typeMode;

  /// No description provided for @onlineMatch.
  ///
  /// In en, this message translates to:
  /// **'Online Match'**
  String get onlineMatch;

  /// No description provided for @onlineMatchDesc.
  ///
  /// In en, this message translates to:
  /// **'Play 20 flags vs a random player\n10 choices per question'**
  String get onlineMatchDesc;

  /// No description provided for @findMatch.
  ///
  /// In en, this message translates to:
  /// **'Find Match'**
  String get findMatch;

  /// No description provided for @searchingOpponent.
  ///
  /// In en, this message translates to:
  /// **'Searching for opponent...'**
  String get searchingOpponent;

  /// No description provided for @findingBestMatch.
  ///
  /// In en, this message translates to:
  /// **'Finding the best match for you'**
  String get findingBestMatch;

  /// No description provided for @waitingForPlayer.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a player...'**
  String get waitingForPlayer;

  /// No description provided for @roomCreated.
  ///
  /// In en, this message translates to:
  /// **'Room created! Hang tight.'**
  String get roomCreated;

  /// No description provided for @youWon.
  ///
  /// In en, this message translates to:
  /// **'You Won!'**
  String get youWon;

  /// No description provided for @youLost.
  ///
  /// In en, this message translates to:
  /// **'You Lost'**
  String get youLost;

  /// No description provided for @waitingForOpponentFinish.
  ///
  /// In en, this message translates to:
  /// **'Waiting for opponent to finish...'**
  String get waitingForOpponentFinish;

  /// No description provided for @youLabel.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get youLabel;

  /// No description provided for @opponent.
  ///
  /// In en, this message translates to:
  /// **'Opponent'**
  String get opponent;

  /// No description provided for @connectionError.
  ///
  /// In en, this message translates to:
  /// **'Connection error. Check your internet and try again.'**
  String get connectionError;

  /// No description provided for @gameModes.
  ///
  /// In en, this message translates to:
  /// **'GAME MODES'**
  String get gameModes;

  /// No description provided for @speedMode.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get speedMode;

  /// No description provided for @battleMode.
  ///
  /// In en, this message translates to:
  /// **'Battle'**
  String get battleMode;

  /// No description provided for @leaderboard.
  ///
  /// In en, this message translates to:
  /// **'Leaderboard'**
  String get leaderboard;

  /// No description provided for @achievements.
  ///
  /// In en, this message translates to:
  /// **'Achievements'**
  String get achievements;

  /// No description provided for @online.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get online;

  /// No description provided for @unlockAllFlags.
  ///
  /// In en, this message translates to:
  /// **'Unlock All 250+ Flags'**
  String get unlockAllFlags;

  /// No description provided for @oneTimePurchase.
  ///
  /// In en, this message translates to:
  /// **'One-time purchase'**
  String oneTimePurchase(String price);

  /// No description provided for @timesUp.
  ///
  /// In en, this message translates to:
  /// **'⏱ Time\'s up!'**
  String get timesUp;

  /// No description provided for @playAgain.
  ///
  /// In en, this message translates to:
  /// **'Play Again'**
  String get playAgain;

  /// No description provided for @correct.
  ///
  /// In en, this message translates to:
  /// **'Correct'**
  String get correct;

  /// No description provided for @bestStreak.
  ///
  /// In en, this message translates to:
  /// **'Best Streak'**
  String get bestStreak;

  /// No description provided for @accuracy.
  ///
  /// In en, this message translates to:
  /// **'Accuracy'**
  String get accuracy;

  /// No description provided for @outstanding.
  ///
  /// In en, this message translates to:
  /// **'Outstanding!'**
  String get outstanding;

  /// No description provided for @greatJob.
  ///
  /// In en, this message translates to:
  /// **'Great job!'**
  String get greatJob;

  /// No description provided for @goodEffort.
  ///
  /// In en, this message translates to:
  /// **'Good effort!'**
  String get goodEffort;

  /// No description provided for @keepPracticing.
  ///
  /// In en, this message translates to:
  /// **'Keep practicing!'**
  String get keepPracticing;

  /// No description provided for @speedModeDesc.
  ///
  /// In en, this message translates to:
  /// **'Answer as many flags as possible in 60 seconds!'**
  String get speedModeDesc;

  /// No description provided for @speedModeHint.
  ///
  /// In en, this message translates to:
  /// **'4 choices · instant feedback · no waiting'**
  String get speedModeHint;

  /// No description provided for @dailyQuests.
  ///
  /// In en, this message translates to:
  /// **'Daily Quests'**
  String get dailyQuests;

  /// No description provided for @shop.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get shop;

  /// No description provided for @eloRank.
  ///
  /// In en, this message translates to:
  /// **'ELO Rank'**
  String get eloRank;

  /// No description provided for @globalScore.
  ///
  /// In en, this message translates to:
  /// **'Global Score'**
  String get globalScore;

  /// No description provided for @difficulty.
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get difficulty;

  /// No description provided for @questComplete.
  ///
  /// In en, this message translates to:
  /// **'Quest Complete!'**
  String get questComplete;

  /// No description provided for @coinsEarned.
  ///
  /// In en, this message translates to:
  /// **'coins earned'**
  String get coinsEarned;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark Mode'**
  String get darkMode;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @equipped.
  ///
  /// In en, this message translates to:
  /// **'Equipped'**
  String get equipped;

  /// No description provided for @notEnoughCoins.
  ///
  /// In en, this message translates to:
  /// **'Not enough coins'**
  String get notEnoughCoins;

  /// No description provided for @eloTitle.
  ///
  /// In en, this message translates to:
  /// **'ELO Rating'**
  String get eloTitle;

  /// No description provided for @compete.
  ///
  /// In en, this message translates to:
  /// **'Compete'**
  String get compete;

  /// No description provided for @friends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get friends;

  /// No description provided for @signInToCompete.
  ///
  /// In en, this message translates to:
  /// **'Sign in to compete'**
  String get signInToCompete;

  /// No description provided for @dailyChallenge.
  ///
  /// In en, this message translates to:
  /// **'Daily Challenge'**
  String get dailyChallenge;

  /// No description provided for @dailyChallengeTagline.
  ///
  /// In en, this message translates to:
  /// **'Same 10 flags for everyone · one try a day'**
  String get dailyChallengeTagline;

  /// No description provided for @playToday.
  ///
  /// In en, this message translates to:
  /// **'Play today'**
  String get playToday;

  /// No description provided for @doneToday.
  ///
  /// In en, this message translates to:
  /// **'Done today'**
  String get doneToday;

  /// No description provided for @dayStreak.
  ///
  /// In en, this message translates to:
  /// **'day streak'**
  String get dayStreak;

  /// No description provided for @playedToday.
  ///
  /// In en, this message translates to:
  /// **'played today'**
  String get playedToday;

  /// No description provided for @yourBest.
  ///
  /// In en, this message translates to:
  /// **'Your best'**
  String get yourBest;

  /// No description provided for @flags.
  ///
  /// In en, this message translates to:
  /// **'flags'**
  String get flags;

  /// No description provided for @noTimer.
  ///
  /// In en, this message translates to:
  /// **'No timer'**
  String get noTimer;

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get moreOptions;

  /// No description provided for @quickPlayHint.
  ///
  /// In en, this message translates to:
  /// **'Starts with your last settings'**
  String get quickPlayHint;

  /// No description provided for @easy.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get easy;

  /// No description provided for @medium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get medium;

  /// No description provided for @hard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get hard;

  /// No description provided for @quizModeHint.
  ///
  /// In en, this message translates to:
  /// **'Pick the right flag'**
  String get quizModeHint;

  /// No description provided for @practiceModeHint.
  ///
  /// In en, this message translates to:
  /// **'Learn at your pace'**
  String get practiceModeHint;

  /// No description provided for @easyHint.
  ///
  /// In en, this message translates to:
  /// **'Well-known flags'**
  String get easyHint;

  /// No description provided for @mediumHint.
  ///
  /// In en, this message translates to:
  /// **'Moderate challenge'**
  String get mediumHint;

  /// No description provided for @hardHint.
  ///
  /// In en, this message translates to:
  /// **'Obscure flags'**
  String get hardHint;

  /// No description provided for @allHint.
  ///
  /// In en, this message translates to:
  /// **'Every country'**
  String get allHint;

  /// No description provided for @poolLabel.
  ///
  /// In en, this message translates to:
  /// **'in this pool'**
  String get poolLabel;

  /// No description provided for @answerStyle.
  ///
  /// In en, this message translates to:
  /// **'Answer style'**
  String get answerStyle;

  /// No description provided for @multipleChoice.
  ///
  /// In en, this message translates to:
  /// **'Multiple choice'**
  String get multipleChoice;

  /// No description provided for @typeTheName.
  ///
  /// In en, this message translates to:
  /// **'Type the name'**
  String get typeTheName;

  /// No description provided for @typeTheNameHint.
  ///
  /// In en, this message translates to:
  /// **'You\'ll type the country name'**
  String get typeTheNameHint;

  /// No description provided for @quizContent.
  ///
  /// In en, this message translates to:
  /// **'Quiz type'**
  String get quizContent;

  /// No description provided for @contentFlags.
  ///
  /// In en, this message translates to:
  /// **'Flags'**
  String get contentFlags;

  /// No description provided for @contentCapitals.
  ///
  /// In en, this message translates to:
  /// **'Capitals'**
  String get contentCapitals;

  /// No description provided for @capitalQuestion.
  ///
  /// In en, this message translates to:
  /// **'What is the capital of {country}?'**
  String capitalQuestion(String country);

  /// No description provided for @typeCapitalAnswer.
  ///
  /// In en, this message translates to:
  /// **'Type the capital city'**
  String get typeCapitalAnswer;

  /// No description provided for @length.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get length;

  /// No description provided for @todaysChallenge.
  ///
  /// In en, this message translates to:
  /// **'Today\'s challenge'**
  String get todaysChallenge;

  /// No description provided for @secondsShort.
  ///
  /// In en, this message translates to:
  /// **'s'**
  String get secondsShort;

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// No description provided for @decline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get decline;

  /// No description provided for @addFriend.
  ///
  /// In en, this message translates to:
  /// **'Add Friend'**
  String get addFriend;

  /// No description provided for @challenge.
  ///
  /// In en, this message translates to:
  /// **'Challenge'**
  String get challenge;

  /// No description provided for @challengeAFriend.
  ///
  /// In en, this message translates to:
  /// **'Challenge a Friend'**
  String get challengeAFriend;

  /// No description provided for @continentBattles.
  ///
  /// In en, this message translates to:
  /// **'Continent Battles'**
  String get continentBattles;

  /// No description provided for @masterEveryRegion.
  ///
  /// In en, this message translates to:
  /// **'Master every region!'**
  String get masterEveryRegion;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get createAccount;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signIn;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOut;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @equip.
  ///
  /// In en, this message translates to:
  /// **'Equip'**
  String get equip;

  /// No description provided for @goHome.
  ///
  /// In en, this message translates to:
  /// **'Go Home'**
  String get goHome;

  /// No description provided for @rematch.
  ///
  /// In en, this message translates to:
  /// **'Rematch'**
  String get rematch;

  /// No description provided for @pending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pending;

  /// No description provided for @requests.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get requests;

  /// No description provided for @progress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progress;

  /// No description provided for @soundEffects.
  ///
  /// In en, this message translates to:
  /// **'Sound Effects'**
  String get soundEffects;

  /// No description provided for @hapticFeedback.
  ///
  /// In en, this message translates to:
  /// **'Haptic Feedback'**
  String get hapticFeedback;

  /// No description provided for @unlockedExclaim.
  ///
  /// In en, this message translates to:
  /// **'Unlocked!'**
  String get unlockedExclaim;

  /// No description provided for @enterExactUsername.
  ///
  /// In en, this message translates to:
  /// **'Enter exact username…'**
  String get enterExactUsername;

  /// No description provided for @noPlayersYet.
  ///
  /// In en, this message translates to:
  /// **'No players yet. Be the first!'**
  String get noPlayersYet;

  /// No description provided for @noEloDataYet.
  ///
  /// In en, this message translates to:
  /// **'No ELO data yet.'**
  String get noEloDataYet;

  /// No description provided for @wantsToBeFriends.
  ///
  /// In en, this message translates to:
  /// **'wants to be friends'**
  String get wantsToBeFriends;

  /// No description provided for @premiumWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Premium! All flags unlocked!'**
  String get premiumWelcome;

  /// No description provided for @points.
  ///
  /// In en, this message translates to:
  /// **'pts'**
  String get points;

  /// No description provided for @games.
  ///
  /// In en, this message translates to:
  /// **'games'**
  String get games;

  /// No description provided for @wins.
  ///
  /// In en, this message translates to:
  /// **'wins'**
  String get wins;

  /// No description provided for @rankNumber.
  ///
  /// In en, this message translates to:
  /// **'Rank #{rank}'**
  String rankNumber(int rank);

  /// No description provided for @questionShort.
  ///
  /// In en, this message translates to:
  /// **'Q'**
  String get questionShort;

  /// No description provided for @failedToLoad.
  ///
  /// In en, this message translates to:
  /// **'Failed to load'**
  String get failedToLoad;

  /// No description provided for @failedToStartGame.
  ///
  /// In en, this message translates to:
  /// **'Failed to start game'**
  String get failedToStartGame;

  /// No description provided for @failedToSendChallenge.
  ///
  /// In en, this message translates to:
  /// **'Failed to send challenge'**
  String get failedToSendChallenge;

  /// No description provided for @achievementUnlocked.
  ///
  /// In en, this message translates to:
  /// **'Achievement unlocked: {title}'**
  String achievementUnlocked(String title);

  /// No description provided for @itemEquipped.
  ///
  /// In en, this message translates to:
  /// **'{item} equipped'**
  String itemEquipped(String item);

  /// No description provided for @itemPurchased.
  ///
  /// In en, this message translates to:
  /// **'{item} purchased'**
  String itemPurchased(String item);

  /// No description provided for @notEnoughCoinsFor.
  ///
  /// In en, this message translates to:
  /// **'Not enough coins! You need {price} coins.'**
  String notEnoughCoinsFor(int price);

  /// No description provided for @declinedYourChallenge.
  ///
  /// In en, this message translates to:
  /// **'{name} declined your challenge.'**
  String declinedYourChallenge(String name);

  /// No description provided for @lastUsed.
  ///
  /// In en, this message translates to:
  /// **'Last used'**
  String get lastUsed;

  /// No description provided for @flagsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 flag} other{{count} flags}}'**
  String flagsCount(int count);

  /// No description provided for @quizQuestionsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 question} other{{count} questions}}'**
  String quizQuestionsCount(int count);

  /// No description provided for @achievementsUnlockedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Achievement Unlocked!} other{Achievements Unlocked!}}'**
  String achievementsUnlockedCount(int count);

  /// No description provided for @playTagline.
  ///
  /// In en, this message translates to:
  /// **'Pick how many flags and how hard'**
  String get playTagline;

  /// No description provided for @speedTagline.
  ///
  /// In en, this message translates to:
  /// **'Guess as many as you can in 60 seconds'**
  String get speedTagline;

  /// No description provided for @battleTagline.
  ///
  /// In en, this message translates to:
  /// **'Finish one continent at a time'**
  String get battleTagline;

  /// No description provided for @learnTagline.
  ///
  /// In en, this message translates to:
  /// **'See every flag with its country'**
  String get learnTagline;

  /// No description provided for @moreModes.
  ///
  /// In en, this message translates to:
  /// **'More modes'**
  String get moreModes;

  /// No description provided for @startShort.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startShort;

  /// No description provided for @otherGames.
  ///
  /// In en, this message translates to:
  /// **'Other games'**
  String get otherGames;

  /// No description provided for @continentsMode.
  ///
  /// In en, this message translates to:
  /// **'Continents'**
  String get continentsMode;

  /// No description provided for @learnMode.
  ///
  /// In en, this message translates to:
  /// **'Learn'**
  String get learnMode;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome Back!'**
  String get welcomeBack;

  /// No description provided for @signInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to track your progress'**
  String get signInSubtitle;

  /// No description provided for @noAccountYet.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get noAccountYet;

  /// No description provided for @signUp.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get signUp;

  /// No description provided for @joinCommunity.
  ///
  /// In en, this message translates to:
  /// **'Join the GeoGuess community'**
  String get joinCommunity;

  /// No description provided for @enterValidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get enterValidEmail;

  /// No description provided for @minChars6.
  ///
  /// In en, this message translates to:
  /// **'Min 6 characters'**
  String get minChars6;

  /// No description provided for @minChars3.
  ///
  /// In en, this message translates to:
  /// **'Min 3 characters'**
  String get minChars3;

  /// No description provided for @maxChars20.
  ///
  /// In en, this message translates to:
  /// **'Max 20 characters'**
  String get maxChars20;

  /// No description provided for @usernameCharsOnly.
  ///
  /// In en, this message translates to:
  /// **'Letters, numbers, underscores only'**
  String get usernameCharsOnly;

  /// No description provided for @usernameAvailable.
  ///
  /// In en, this message translates to:
  /// **'Username available'**
  String get usernameAvailable;

  /// No description provided for @usernameTaken.
  ///
  /// In en, this message translates to:
  /// **'Username already taken'**
  String get usernameTaken;

  /// No description provided for @passwordMin6.
  ///
  /// In en, this message translates to:
  /// **'Password (min 6 chars)'**
  String get passwordMin6;

  /// No description provided for @errEmailInUse.
  ///
  /// In en, this message translates to:
  /// **'This email is already registered. Please sign in instead.'**
  String get errEmailInUse;

  /// No description provided for @errInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address.'**
  String get errInvalidEmail;

  /// No description provided for @errWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters.'**
  String get errWeakPassword;

  /// No description provided for @errWrongCredentials.
  ///
  /// In en, this message translates to:
  /// **'Invalid email or password.'**
  String get errWrongCredentials;

  /// No description provided for @errTooManyRequests.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please try again later.'**
  String get errTooManyRequests;

  /// No description provided for @errNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network error. Check your connection and try again.'**
  String get errNetwork;

  /// No description provided for @errAuthGeneric.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed. Please try again.'**
  String get errAuthGeneric;

  /// No description provided for @errAuthUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Authentication is unavailable right now.'**
  String get errAuthUnavailable;

  /// No description provided for @errUsernameTakenPickAnother.
  ///
  /// In en, this message translates to:
  /// **'This username is already taken. Please choose another.'**
  String get errUsernameTakenPickAnother;

  /// No description provided for @errUsernameJustTaken.
  ///
  /// In en, this message translates to:
  /// **'That username was just taken. You are signed in — pick a new name from your profile.'**
  String get errUsernameJustTaken;

  /// No description provided for @findPlayers.
  ///
  /// In en, this message translates to:
  /// **'Find Players'**
  String get findPlayers;

  /// No description provided for @noFriendsYet.
  ///
  /// In en, this message translates to:
  /// **'No friends yet'**
  String get noFriendsYet;

  /// No description provided for @noFriendsHint.
  ///
  /// In en, this message translates to:
  /// **'Use Find Players to add friends'**
  String get noFriendsHint;

  /// No description provided for @waitingForResponse.
  ///
  /// In en, this message translates to:
  /// **'Waiting for response…'**
  String get waitingForResponse;

  /// No description provided for @challengeSent.
  ///
  /// In en, this message translates to:
  /// **'Your challenge has been sent'**
  String get challengeSent;

  /// No description provided for @removeFriend.
  ///
  /// In en, this message translates to:
  /// **'Remove friend'**
  String get removeFriend;

  /// No description provided for @noUserFound.
  ///
  /// In en, this message translates to:
  /// **'No user found with that username.'**
  String get noUserFound;

  /// No description provided for @thatsYou.
  ///
  /// In en, this message translates to:
  /// **'That\'s you!'**
  String get thatsYou;

  /// No description provided for @alreadyFriends.
  ///
  /// In en, this message translates to:
  /// **'Already friends'**
  String get alreadyFriends;

  /// No description provided for @requestSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get requestSent;

  /// No description provided for @geoGuessPlayer.
  ///
  /// In en, this message translates to:
  /// **'GeoGuess player'**
  String get geoGuessPlayer;

  /// No description provided for @noPendingRequests.
  ///
  /// In en, this message translates to:
  /// **'No pending requests'**
  String get noPendingRequests;

  /// No description provided for @requestsAppearHere.
  ///
  /// In en, this message translates to:
  /// **'Friend requests will appear here'**
  String get requestsAppearHere;

  /// No description provided for @itsADraw.
  ///
  /// In en, this message translates to:
  /// **'It\'s a Draw!'**
  String get itsADraw;

  /// No description provided for @timeRanOut.
  ///
  /// In en, this message translates to:
  /// **'Time ran out!'**
  String get timeRanOut;

  /// No description provided for @timesUpWaiting.
  ///
  /// In en, this message translates to:
  /// **'Time\'s up! Waiting for opponent…'**
  String get timesUpWaiting;

  /// No description provided for @challengingYou.
  ///
  /// In en, this message translates to:
  /// **'is challenging you to a 20-flag showdown!'**
  String get challengingYou;

  /// No description provided for @streakStarted.
  ///
  /// In en, this message translates to:
  /// **'Streak started'**
  String get streakStarted;

  /// No description provided for @dayStreakCount.
  ///
  /// In en, this message translates to:
  /// **'{count} day streak'**
  String dayStreakCount(int count);

  /// No description provided for @signInToCompare.
  ///
  /// In en, this message translates to:
  /// **'Sign in to compare with everyone else'**
  String get signInToCompare;

  /// No description provided for @findingYourPlace.
  ///
  /// In en, this message translates to:
  /// **'Finding your place…'**
  String get findingYourPlace;

  /// No description provided for @scoreSavedLocally.
  ///
  /// In en, this message translates to:
  /// **'Score saved on this device'**
  String get scoreSavedLocally;

  /// No description provided for @youPlacedToday.
  ///
  /// In en, this message translates to:
  /// **'You placed #{rank} today'**
  String youPlacedToday(int rank);

  /// No description provided for @mastered.
  ///
  /// In en, this message translates to:
  /// **'Mastered!'**
  String get mastered;

  /// No description provided for @goodJob.
  ///
  /// In en, this message translates to:
  /// **'Good job!'**
  String get goodJob;

  /// No description provided for @keepGoing.
  ///
  /// In en, this message translates to:
  /// **'Keep going!'**
  String get keepGoing;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @battleResult.
  ///
  /// In en, this message translates to:
  /// **'{continent} Battle Result'**
  String battleResult(String continent);

  /// No description provided for @correctOfTotalFlags.
  ///
  /// In en, this message translates to:
  /// **'{correct} / {total} flags'**
  String correctOfTotalFlags(int correct, int total);

  /// No description provided for @cosmeticShop.
  ///
  /// In en, this message translates to:
  /// **'Cosmetic Shop'**
  String get cosmeticShop;

  /// No description provided for @shopHint.
  ///
  /// In en, this message translates to:
  /// **'Use GeoCoins to unlock avatar borders'**
  String get shopHint;

  /// No description provided for @powerUps.
  ///
  /// In en, this message translates to:
  /// **'Power-Ups'**
  String get powerUps;

  /// No description provided for @streakFreeze.
  ///
  /// In en, this message translates to:
  /// **'Streak Freeze'**
  String get streakFreeze;

  /// No description provided for @streakFreezeDesc.
  ///
  /// In en, this message translates to:
  /// **'Protects your daily streak for one missed day'**
  String get streakFreezeDesc;

  /// No description provided for @freezeOwnedCount.
  ///
  /// In en, this message translates to:
  /// **'Owned {count}/{max}'**
  String freezeOwnedCount(int count, int max);

  /// No description provided for @purchaseFailed.
  ///
  /// In en, this message translates to:
  /// **'Purchase failed. Check your connection and try again.'**
  String get purchaseFailed;

  /// No description provided for @restorePurchase.
  ///
  /// In en, this message translates to:
  /// **'Restore Purchase'**
  String get restorePurchase;

  /// No description provided for @noSubscription.
  ///
  /// In en, this message translates to:
  /// **'No subscription. Pay once, own forever.'**
  String get noSubscription;

  /// No description provided for @speedHighScore.
  ///
  /// In en, this message translates to:
  /// **'Speed best'**
  String get speedHighScore;

  /// No description provided for @coinsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} coins'**
  String coinsCount(int count);

  /// No description provided for @productNotFound.
  ///
  /// In en, this message translates to:
  /// **'Product not found. Please contact support.'**
  String get productNotFound;

  /// No description provided for @iapUnavailable.
  ///
  /// In en, this message translates to:
  /// **'In-app purchases are not available on this device.'**
  String get iapUnavailable;

  /// No description provided for @storeUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Store services are temporarily unavailable.'**
  String get storeUnavailable;

  /// No description provided for @custom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get custom;

  /// No description provided for @customCountHint.
  ///
  /// In en, this message translates to:
  /// **'Your number'**
  String get customCountHint;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @viewProfile.
  ///
  /// In en, this message translates to:
  /// **'View profile'**
  String get viewProfile;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @signInForLeaderboard.
  ///
  /// In en, this message translates to:
  /// **'Sign in to appear on the leaderboard'**
  String get signInForLeaderboard;

  /// No description provided for @signInForAchievements.
  ///
  /// In en, this message translates to:
  /// **'Sign in to save your badges'**
  String get signInForAchievements;

  /// No description provided for @signInForFriends.
  ///
  /// In en, this message translates to:
  /// **'Sign in to add friends'**
  String get signInForFriends;

  /// No description provided for @signInForOnline.
  ///
  /// In en, this message translates to:
  /// **'Sign in to play 1v1'**
  String get signInForOnline;

  /// No description provided for @todayBoard.
  ///
  /// In en, this message translates to:
  /// **'Today\'s board'**
  String get todayBoard;

  /// No description provided for @shareResult.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get shareResult;

  /// No description provided for @playersToday.
  ///
  /// In en, this message translates to:
  /// **'played today'**
  String get playersToday;

  /// No description provided for @yourRank.
  ///
  /// In en, this message translates to:
  /// **'Your rank'**
  String get yourRank;

  /// No description provided for @noEntriesYet.
  ///
  /// In en, this message translates to:
  /// **'Nobody has finished today yet — be first.'**
  String get noEntriesYet;

  /// No description provided for @shareText.
  ///
  /// In en, this message translates to:
  /// **'GeoGuess Daily {day}\n{grid}\n{correct}/{total} · {streak} day streak'**
  String shareText(String day, String grid, int correct, int total, int streak);

  /// No description provided for @continentsTab.
  ///
  /// In en, this message translates to:
  /// **'Continents'**
  String get continentsTab;

  /// No description provided for @kingOf.
  ///
  /// In en, this message translates to:
  /// **'King of {continent}'**
  String kingOf(String continent);

  /// No description provided for @noContinentChampionsYet.
  ///
  /// In en, this message translates to:
  /// **'No one has conquered this continent yet'**
  String get noContinentChampionsYet;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountWarning.
  ///
  /// In en, this message translates to:
  /// **'This permanently removes your profile, scores, friends and unlocked items. It cannot be undone, and your username becomes available to someone else.'**
  String get deleteAccountWarning;

  /// No description provided for @deleteAccountPasswordPrompt.
  ///
  /// In en, this message translates to:
  /// **'Enter your password to confirm.'**
  String get deleteAccountPasswordPrompt;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete forever'**
  String get deleteAccountConfirm;

  /// No description provided for @deleteAccountDeleting.
  ///
  /// In en, this message translates to:
  /// **'Deleting your account…'**
  String get deleteAccountDeleting;

  /// No description provided for @errDeleteAccountFailed.
  ///
  /// In en, this message translates to:
  /// **'Your data could not be removed, so nothing was deleted. Check your connection and try again.'**
  String get errDeleteAccountFailed;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @termsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms of service'**
  String get termsOfService;

  /// No description provided for @couldNotOpenLink.
  ///
  /// In en, this message translates to:
  /// **'Could not open the link.'**
  String get couldNotOpenLink;

  /// No description provided for @flagToIdentify.
  ///
  /// In en, this message translates to:
  /// **'Flag to identify'**
  String get flagToIdentify;

  /// No description provided for @flagOfCountry.
  ///
  /// In en, this message translates to:
  /// **'Flag of {country}'**
  String flagOfCountry(String country);

  /// No description provided for @goPremium.
  ///
  /// In en, this message translates to:
  /// **'Unlock everything'**
  String get goPremium;

  /// No description provided for @achFirstGameTitle.
  ///
  /// In en, this message translates to:
  /// **'First Steps'**
  String get achFirstGameTitle;

  /// No description provided for @achFirstGameDesc.
  ///
  /// In en, this message translates to:
  /// **'Complete your first quiz'**
  String get achFirstGameDesc;

  /// No description provided for @achPerfectScoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Perfect Score'**
  String get achPerfectScoreTitle;

  /// No description provided for @achPerfectScoreDesc.
  ///
  /// In en, this message translates to:
  /// **'Get 100% accuracy in a quiz'**
  String get achPerfectScoreDesc;

  /// No description provided for @achSpeedDemonTitle.
  ///
  /// In en, this message translates to:
  /// **'Speed Demon'**
  String get achSpeedDemonTitle;

  /// No description provided for @achSpeedDemonDesc.
  ///
  /// In en, this message translates to:
  /// **'Answer 30+ flags correctly in Speed Mode'**
  String get achSpeedDemonDesc;

  /// No description provided for @achStreak3Title.
  ///
  /// In en, this message translates to:
  /// **'On a Roll'**
  String get achStreak3Title;

  /// No description provided for @achStreak3Desc.
  ///
  /// In en, this message translates to:
  /// **'Maintain a 3-day play streak'**
  String get achStreak3Desc;

  /// No description provided for @achStreak7Title.
  ///
  /// In en, this message translates to:
  /// **'Streak Champion'**
  String get achStreak7Title;

  /// No description provided for @achStreak7Desc.
  ///
  /// In en, this message translates to:
  /// **'Maintain a 7-day play streak'**
  String get achStreak7Desc;

  /// No description provided for @achAfricaExpertTitle.
  ///
  /// In en, this message translates to:
  /// **'Africa Expert'**
  String get achAfricaExpertTitle;

  /// No description provided for @achAfricaExpertDesc.
  ///
  /// In en, this message translates to:
  /// **'Earn 3 stars on the Africa Continent Battle'**
  String get achAfricaExpertDesc;

  /// No description provided for @achEuropeExpertTitle.
  ///
  /// In en, this message translates to:
  /// **'Europe Expert'**
  String get achEuropeExpertTitle;

  /// No description provided for @achEuropeExpertDesc.
  ///
  /// In en, this message translates to:
  /// **'Earn 3 stars on the Europe Continent Battle'**
  String get achEuropeExpertDesc;

  /// No description provided for @achAsiaExpertTitle.
  ///
  /// In en, this message translates to:
  /// **'Asia Expert'**
  String get achAsiaExpertTitle;

  /// No description provided for @achAsiaExpertDesc.
  ///
  /// In en, this message translates to:
  /// **'Earn 3 stars on the Asia Continent Battle'**
  String get achAsiaExpertDesc;

  /// No description provided for @achAmericasExpertTitle.
  ///
  /// In en, this message translates to:
  /// **'Americas Expert'**
  String get achAmericasExpertTitle;

  /// No description provided for @achAmericasExpertDesc.
  ///
  /// In en, this message translates to:
  /// **'Earn 3 stars on the Americas Continent Battle'**
  String get achAmericasExpertDesc;

  /// No description provided for @achOceaniaExpertTitle.
  ///
  /// In en, this message translates to:
  /// **'Oceania Expert'**
  String get achOceaniaExpertTitle;

  /// No description provided for @achOceaniaExpertDesc.
  ///
  /// In en, this message translates to:
  /// **'Earn 3 stars on the Oceania Continent Battle'**
  String get achOceaniaExpertDesc;

  /// No description provided for @achAntarcticExpertTitle.
  ///
  /// In en, this message translates to:
  /// **'Antarctic Expert'**
  String get achAntarcticExpertTitle;

  /// No description provided for @achAntarcticExpertDesc.
  ///
  /// In en, this message translates to:
  /// **'Earn 3 stars on the Antarctic Continent Battle'**
  String get achAntarcticExpertDesc;

  /// No description provided for @achWorldMasterTitle.
  ///
  /// In en, this message translates to:
  /// **'World Master'**
  String get achWorldMasterTitle;

  /// No description provided for @achWorldMasterDesc.
  ///
  /// In en, this message translates to:
  /// **'Complete the ALL flags quiz (254 countries)'**
  String get achWorldMasterDesc;

  /// No description provided for @achMultiplayerWinTitle.
  ///
  /// In en, this message translates to:
  /// **'Online Champion'**
  String get achMultiplayerWinTitle;

  /// No description provided for @achMultiplayerWinDesc.
  ///
  /// In en, this message translates to:
  /// **'Win an online multiplayer match'**
  String get achMultiplayerWinDesc;

  /// No description provided for @achQuizMasterTitle.
  ///
  /// In en, this message translates to:
  /// **'Quiz Master'**
  String get achQuizMasterTitle;

  /// No description provided for @achQuizMasterDesc.
  ///
  /// In en, this message translates to:
  /// **'Play 50 quiz games'**
  String get achQuizMasterDesc;

  /// No description provided for @achReviewClearedTitle.
  ///
  /// In en, this message translates to:
  /// **'No More Mistakes'**
  String get achReviewClearedTitle;

  /// No description provided for @achReviewClearedDesc.
  ///
  /// In en, this message translates to:
  /// **'Clear all mistakes in Review Mode'**
  String get achReviewClearedDesc;

  /// No description provided for @achStreak30Title.
  ///
  /// In en, this message translates to:
  /// **'Streak Legend'**
  String get achStreak30Title;

  /// No description provided for @achStreak30Desc.
  ///
  /// In en, this message translates to:
  /// **'Maintain a 30-day play streak'**
  String get achStreak30Desc;

  /// No description provided for @achGames100Title.
  ///
  /// In en, this message translates to:
  /// **'Veteran'**
  String get achGames100Title;

  /// No description provided for @achGames100Desc.
  ///
  /// In en, this message translates to:
  /// **'Play 100 games'**
  String get achGames100Desc;

  /// No description provided for @achCapitalScholarTitle.
  ///
  /// In en, this message translates to:
  /// **'Capital Expert'**
  String get achCapitalScholarTitle;

  /// No description provided for @achCapitalScholarDesc.
  ///
  /// In en, this message translates to:
  /// **'Finish 10 capitals games'**
  String get achCapitalScholarDesc;

  /// No description provided for @achGoldRankTitle.
  ///
  /// In en, this message translates to:
  /// **'Gold Rank'**
  String get achGoldRankTitle;

  /// No description provided for @achGoldRankDesc.
  ///
  /// In en, this message translates to:
  /// **'Reach the Gold tier in ranked play'**
  String get achGoldRankDesc;

  /// No description provided for @achCollectorTitle.
  ///
  /// In en, this message translates to:
  /// **'Collector'**
  String get achCollectorTitle;

  /// No description provided for @achCollectorDesc.
  ///
  /// In en, this message translates to:
  /// **'Own 3 shop cosmetics'**
  String get achCollectorDesc;

  /// No description provided for @achStreakMasterTitle.
  ///
  /// In en, this message translates to:
  /// **'Streak Master'**
  String get achStreakMasterTitle;

  /// No description provided for @achStreakMasterDesc.
  ///
  /// In en, this message translates to:
  /// **'Reach a 15-answer streak in a single game'**
  String get achStreakMasterDesc;

  /// No description provided for @questPlay5Title.
  ///
  /// In en, this message translates to:
  /// **'Flag Explorer'**
  String get questPlay5Title;

  /// No description provided for @questPlay5Desc.
  ///
  /// In en, this message translates to:
  /// **'Play 5 games'**
  String get questPlay5Desc;

  /// No description provided for @questCorrect50Title.
  ///
  /// In en, this message translates to:
  /// **'Sharp Eye'**
  String get questCorrect50Title;

  /// No description provided for @questCorrect50Desc.
  ///
  /// In en, this message translates to:
  /// **'Get 50 correct answers'**
  String get questCorrect50Desc;

  /// No description provided for @questWinMpTitle.
  ///
  /// In en, this message translates to:
  /// **'Online Warrior'**
  String get questWinMpTitle;

  /// No description provided for @questWinMpDesc.
  ///
  /// In en, this message translates to:
  /// **'Win 1 multiplayer match'**
  String get questWinMpDesc;

  /// No description provided for @questSpeed1Title.
  ///
  /// In en, this message translates to:
  /// **'Speed Runner'**
  String get questSpeed1Title;

  /// No description provided for @questSpeed1Desc.
  ///
  /// In en, this message translates to:
  /// **'Complete Speed Mode once'**
  String get questSpeed1Desc;

  /// No description provided for @questCorrect100Title.
  ///
  /// In en, this message translates to:
  /// **'Flag Master'**
  String get questCorrect100Title;

  /// No description provided for @questCorrect100Desc.
  ///
  /// In en, this message translates to:
  /// **'Get 100 correct answers'**
  String get questCorrect100Desc;

  /// No description provided for @questPlay10Title.
  ///
  /// In en, this message translates to:
  /// **'Dedicated Player'**
  String get questPlay10Title;

  /// No description provided for @questPlay10Desc.
  ///
  /// In en, this message translates to:
  /// **'Play 10 games'**
  String get questPlay10Desc;

  /// No description provided for @questBattle1Title.
  ///
  /// In en, this message translates to:
  /// **'Continent Conqueror'**
  String get questBattle1Title;

  /// No description provided for @questBattle1Desc.
  ///
  /// In en, this message translates to:
  /// **'Complete a Continent Battle'**
  String get questBattle1Desc;

  /// No description provided for @questDaily1Title.
  ///
  /// In en, this message translates to:
  /// **'Daily Devotee'**
  String get questDaily1Title;

  /// No description provided for @questDaily1Desc.
  ///
  /// In en, this message translates to:
  /// **'Complete today\'s Daily Challenge'**
  String get questDaily1Desc;

  /// No description provided for @questStreak10Title.
  ///
  /// In en, this message translates to:
  /// **'On Fire'**
  String get questStreak10Title;

  /// No description provided for @questStreak10Desc.
  ///
  /// In en, this message translates to:
  /// **'Reach a 10-answer streak in a single game'**
  String get questStreak10Desc;

  /// No description provided for @questScore800Title.
  ///
  /// In en, this message translates to:
  /// **'Point Hunter'**
  String get questScore800Title;

  /// No description provided for @questScore800Desc.
  ///
  /// In en, this message translates to:
  /// **'Score 800 points in a single game'**
  String get questScore800Desc;

  /// No description provided for @questCapitals3Title.
  ///
  /// In en, this message translates to:
  /// **'Capital Scholar'**
  String get questCapitals3Title;

  /// No description provided for @questCapitals3Desc.
  ///
  /// In en, this message translates to:
  /// **'Finish 3 capitals games'**
  String get questCapitals3Desc;

  /// No description provided for @tierMaster.
  ///
  /// In en, this message translates to:
  /// **'Master'**
  String get tierMaster;

  /// No description provided for @tierDiamond.
  ///
  /// In en, this message translates to:
  /// **'Diamond'**
  String get tierDiamond;

  /// No description provided for @tierPlatinum.
  ///
  /// In en, this message translates to:
  /// **'Platinum'**
  String get tierPlatinum;

  /// No description provided for @tierGold.
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get tierGold;

  /// No description provided for @tierSilver.
  ///
  /// In en, this message translates to:
  /// **'Silver'**
  String get tierSilver;

  /// No description provided for @tierBronze.
  ///
  /// In en, this message translates to:
  /// **'Bronze'**
  String get tierBronze;

  /// No description provided for @cosmeticGoldChampion.
  ///
  /// In en, this message translates to:
  /// **'Gold Champion'**
  String get cosmeticGoldChampion;

  /// No description provided for @cosmeticFireLegend.
  ///
  /// In en, this message translates to:
  /// **'Fire Legend'**
  String get cosmeticFireLegend;

  /// No description provided for @cosmeticGalaxy.
  ///
  /// In en, this message translates to:
  /// **'Galaxy'**
  String get cosmeticGalaxy;

  /// No description provided for @cosmeticOcean.
  ///
  /// In en, this message translates to:
  /// **'Ocean'**
  String get cosmeticOcean;

  /// No description provided for @cosmeticEmerald.
  ///
  /// In en, this message translates to:
  /// **'Emerald'**
  String get cosmeticEmerald;

  /// No description provided for @cosmeticDesert.
  ///
  /// In en, this message translates to:
  /// **'Desert'**
  String get cosmeticDesert;

  /// No description provided for @cosmeticRose.
  ///
  /// In en, this message translates to:
  /// **'Rose'**
  String get cosmeticRose;

  /// No description provided for @cosmeticMidnight.
  ///
  /// In en, this message translates to:
  /// **'Midnight'**
  String get cosmeticMidnight;

  /// No description provided for @cosmeticRoyal.
  ///
  /// In en, this message translates to:
  /// **'Royal'**
  String get cosmeticRoyal;

  /// No description provided for @statGames.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get statGames;

  /// No description provided for @statWins.
  ///
  /// In en, this message translates to:
  /// **'Wins'**
  String get statWins;

  /// No description provided for @statScore.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get statScore;

  /// No description provided for @statBadges.
  ///
  /// In en, this message translates to:
  /// **'Badges'**
  String get statBadges;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @achievementsTitle.
  ///
  /// In en, this message translates to:
  /// **'Achievements'**
  String get achievementsTitle;

  /// No description provided for @unlockedLabel.
  ///
  /// In en, this message translates to:
  /// **'Unlocked'**
  String get unlockedLabel;

  /// No description provided for @lockedLabel.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get lockedLabel;

  /// No description provided for @masteredLabel.
  ///
  /// In en, this message translates to:
  /// **'Mastered!'**
  String get masteredLabel;

  /// No description provided for @goodLabel.
  ///
  /// In en, this message translates to:
  /// **'Good!'**
  String get goodLabel;

  /// No description provided for @startedLabel.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get startedLabel;

  /// No description provided for @equippedLabel.
  ///
  /// In en, this message translates to:
  /// **'Equipped'**
  String get equippedLabel;

  /// No description provided for @questCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Quest Complete!'**
  String get questCompleteTitle;

  /// No description provided for @opponentLabel.
  ///
  /// In en, this message translates to:
  /// **'Opponent'**
  String get opponentLabel;

  /// No description provided for @perkUnlimitedQuestions.
  ///
  /// In en, this message translates to:
  /// **'Unlimited Questions'**
  String get perkUnlimitedQuestions;

  /// No description provided for @perkWorldMasterMode.
  ///
  /// In en, this message translates to:
  /// **'World Master Mode'**
  String get perkWorldMasterMode;

  /// No description provided for @perkSupportDev.
  ///
  /// In en, this message translates to:
  /// **'Support the Dev'**
  String get perkSupportDev;

  /// No description provided for @paywallTagline.
  ///
  /// In en, this message translates to:
  /// **'Master every flag in the world'**
  String get paywallTagline;

  /// No description provided for @perkAllFlags.
  ///
  /// In en, this message translates to:
  /// **'All 250+ World Flags'**
  String get perkAllFlags;

  /// No description provided for @perkAllFlagsDesc.
  ///
  /// In en, this message translates to:
  /// **'Every country on Earth, unlocked'**
  String get perkAllFlagsDesc;

  /// No description provided for @perkUnlimitedQuestionsDesc.
  ///
  /// In en, this message translates to:
  /// **'Play full 254-flag marathons'**
  String get perkUnlimitedQuestionsDesc;

  /// No description provided for @perkWorldMasterModeDesc.
  ///
  /// In en, this message translates to:
  /// **'Exclusive challenge for true experts'**
  String get perkWorldMasterModeDesc;

  /// No description provided for @perkSupportDevDesc.
  ///
  /// In en, this message translates to:
  /// **'Help keep the app ad-free and growing'**
  String get perkSupportDevDesc;

  /// No description provided for @endMatchNow.
  ///
  /// In en, this message translates to:
  /// **'End match now'**
  String get endMatchNow;

  /// No description provided for @opponentHasLeft.
  ///
  /// In en, this message translates to:
  /// **'Ends automatically in {time}'**
  String opponentHasLeft(String time);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
