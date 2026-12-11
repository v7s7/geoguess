class UserProfile {
  final String uid;
  final String username;

  /// Only ever populated from profiles written before the field was dropped.
  ///
  /// Emails are no longer stored in Firestore: every signed-in player can read
  /// every profile (friends lists and challenge cards need the usernames), so
  /// keeping addresses here would hand the whole user list to any account. The
  /// signed-in player's own address comes from FirebaseAuth instead.
  final String email;
  final int totalScore;
  final int gamesPlayed;
  final int gamesWon;
  final int streak;
  final String? lastPlayedDate; // YYYY-MM-DD
  final int speedHighScore;
  final int capitalsGames;
  final List<String> achievements;
  final Map<String, int> continentStars; // {Africa: 3, Europe: 2, ...}
  final List<Map<String, String>> friends; // [{uid, username}, ...]
  // ELO
  final int eloRating;
  // GeoCoins & Quests
  final int geoCoins;
  final String? lastQuestDate; // YYYY-MM-DD
  final Map<String, int> questProgress; // {questId: progress}
  // Cosmetics
  final List<String> ownedCosmetics;
  final String? activeAvatarBorder;

  /// Whether this account owns the premium unlock.
  ///
  /// Kept on the account rather than only in device storage so the purchase
  /// follows the player to a new phone and survives a reinstall. Local storage
  /// stays as the offline cache, not the source of truth.
  final bool isPremium;

  const UserProfile({
    required this.uid,
    required this.username,
    this.email = '',
    this.totalScore = 0,
    this.gamesPlayed = 0,
    this.gamesWon = 0,
    this.streak = 0,
    this.lastPlayedDate,
    this.speedHighScore = 0,
    this.capitalsGames = 0,
    this.achievements = const [],
    this.continentStars = const {},
    this.friends = const [],
    this.eloRating = 1000,
    this.geoCoins = 0,
    this.lastQuestDate,
    this.questProgress = const {},
    this.ownedCosmetics = const [],
    this.activeAvatarBorder,
    this.isPremium = false,
  });

  factory UserProfile.fromMap(String uid, Map<String, dynamic> data) {
    return UserProfile(
      uid: uid,
      username: data['username'] ?? 'Player',
      // Still parsed so profiles written before the field was dropped keep
      // working; new profiles never store it.
      email: data['email'] ?? '',
      totalScore: (data['totalScore'] ?? 0) as int,
      gamesPlayed: (data['gamesPlayed'] ?? 0) as int,
      gamesWon: (data['gamesWon'] ?? 0) as int,
      streak: (data['streak'] ?? 0) as int,
      lastPlayedDate: data['lastPlayedDate'] as String?,
      speedHighScore: (data['speedHighScore'] ?? 0) as int,
      capitalsGames: (data['capitalsGames'] ?? 0) as int,
      achievements: List<String>.from(data['achievements'] ?? []),
      continentStars: {
        for (final e in ((data['continentStars'] as Map<String, dynamic>?) ?? {}).entries)
          e.key: (e.value as num).toInt()
      },
      friends: (data['friends'] as List<dynamic>? ?? []).map((f) {
        final m = f as Map<String, dynamic>;
        return {
          'uid': (m['uid'] ?? '') as String,
          'username': (m['username'] ?? '') as String,
        };
      }).toList(),
      eloRating: (data['eloRating'] ?? 1000) as int,
      geoCoins: (data['geoCoins'] ?? 0) as int,
      lastQuestDate: data['lastQuestDate'] as String?,
      questProgress: {
        for (final e in ((data['questProgress'] as Map<String, dynamic>?) ?? {}).entries)
          e.key: (e.value as num).toInt()
      },
      ownedCosmetics: List<String>.from(data['ownedCosmetics'] ?? []),
      activeAvatarBorder: data['activeAvatarBorder'] as String?,
      isPremium: data['isPremium'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
        'username': username,
        'usernameLower': username.toLowerCase(),
        'totalScore': totalScore,
        'gamesPlayed': gamesPlayed,
        'gamesWon': gamesWon,
        'streak': streak,
        'lastPlayedDate': lastPlayedDate,
        'speedHighScore': speedHighScore,
        'capitalsGames': capitalsGames,
        'achievements': achievements,
        'continentStars': continentStars,
        'friends': friends,
        'eloRating': eloRating,
        'geoCoins': geoCoins,
        'lastQuestDate': lastQuestDate,
        'questProgress': questProgress,
        'ownedCosmetics': ownedCosmetics,
        'activeAvatarBorder': activeAvatarBorder,
        'isPremium': isPremium,
      };

  UserProfile copyWith({
    String? username,
    int? totalScore,
    int? gamesPlayed,
    int? gamesWon,
    int? streak,
    String? lastPlayedDate,
    int? speedHighScore,
    int? capitalsGames,
    List<String>? achievements,
    Map<String, int>? continentStars,
    List<Map<String, String>>? friends,
    int? eloRating,
    int? geoCoins,
    String? lastQuestDate,
    Map<String, int>? questProgress,
    List<String>? ownedCosmetics,
    String? activeAvatarBorder,
    bool? isPremium,
  }) =>
      UserProfile(
        uid: uid,
        username: username ?? this.username,
        email: email,
        totalScore: totalScore ?? this.totalScore,
        gamesPlayed: gamesPlayed ?? this.gamesPlayed,
        gamesWon: gamesWon ?? this.gamesWon,
        streak: streak ?? this.streak,
        lastPlayedDate: lastPlayedDate ?? this.lastPlayedDate,
        speedHighScore: speedHighScore ?? this.speedHighScore,
        capitalsGames: capitalsGames ?? this.capitalsGames,
        achievements: achievements ?? this.achievements,
        continentStars: continentStars ?? this.continentStars,
        friends: friends ?? this.friends,
        eloRating: eloRating ?? this.eloRating,
        geoCoins: geoCoins ?? this.geoCoins,
        lastQuestDate: lastQuestDate ?? this.lastQuestDate,
        questProgress: questProgress ?? this.questProgress,
        ownedCosmetics: ownedCosmetics ?? this.ownedCosmetics,
        activeAvatarBorder: activeAvatarBorder ?? this.activeAvatarBorder,
        isPremium: isPremium ?? this.isPremium,
      );
}
