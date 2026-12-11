import 'package:cloud_firestore/cloud_firestore.dart';

class LeaderboardEntry {
  final String uid;
  final String username;
  final int totalScore;
  final int gamesPlayed;
  final int gamesWon;
  final int eloRating;

  /// Best stars per continent, e.g. `{Asia: 3, Europe: 2}`. Only continents the
  /// player has actually cleared appear here.
  final Map<String, int> continentStars;

  int rank;

  LeaderboardEntry({
    required this.uid,
    required this.username,
    required this.totalScore,
    required this.gamesPlayed,
    required this.gamesWon,
    this.eloRating = 1000,
    this.continentStars = const {},
    this.rank = 0,
  });

  /// Stars earned on [continent], or 0 if it has never been played.
  int starsFor(String continent) => continentStars[continent] ?? 0;

  factory LeaderboardEntry.fromDoc(String uid, Map<String, dynamic> data) =>
      LeaderboardEntry(
        uid: uid,
        username: data['username'] ?? 'Player',
        totalScore: (data['totalScore'] ?? 0) as int,
        gamesPlayed: (data['gamesPlayed'] ?? 0) as int,
        gamesWon: (data['gamesWon'] ?? 0) as int,
        eloRating: (data['eloRating'] ?? 1000) as int,
        continentStars: {
          for (final e
              in ((data['continentStars'] as Map<String, dynamic>?) ?? {})
                  .entries)
            // Firestore hands back num for whole numbers written from other
            // clients, so this cannot assume int.
            e.key: (e.value as num?)?.toInt() ?? 0,
        },
      );
}

class LeaderboardService {
  final _db = FirebaseFirestore.instance;

  Future<List<LeaderboardEntry>> getTopPlayers({int limit = 50}) async {
    final snap = await _db
        .collection('leaderboard')
        .orderBy('totalScore', descending: true)
        .limit(limit)
        .get();

    final entries = snap.docs
        .map((d) => LeaderboardEntry.fromDoc(d.id, d.data()))
        .toList();

    for (int i = 0; i < entries.length; i++) {
      entries[i].rank = i + 1;
    }
    return entries;
  }

  Future<List<LeaderboardEntry>> getTopPlayersByElo({int limit = 50}) async {
    final snap = await _db
        .collection('leaderboard')
        .orderBy('eloRating', descending: true)
        .limit(limit)
        .get();

    final entries = snap.docs
        .map((d) => LeaderboardEntry.fromDoc(d.id, d.data()))
        .toList();

    for (int i = 0; i < entries.length; i++) {
      entries[i].rank = i + 1;
    }
    return entries;
  }

  /// The "King of Asia" board — top players by stars on one continent.
  ///
  /// Ties on stars are common (three stars is the ceiling), so `totalScore`
  /// breaks them and the board is not a coin flip between equal players. That
  /// second sort key is what makes this the one query here needing a composite
  /// index; see firestore.indexes.json.
  Future<List<LeaderboardEntry>> getTopPlayersByContinent(
    String continent, {
    int limit = 50,
  }) async {
    final snap = await _db
        .collection('leaderboard')
        .orderBy('continentStars.$continent', descending: true)
        .orderBy('totalScore', descending: true)
        .limit(limit)
        .get();

    final entries = snap.docs
        .map((d) => LeaderboardEntry.fromDoc(d.id, d.data()))
        .toList();

    for (int i = 0; i < entries.length; i++) {
      entries[i].rank = i + 1;
    }
    return entries;
  }

  /// 0 when the player has never cleared [continent], which the UI reads as
  /// "unranked" rather than showing a misleading position.
  Future<int> getMyContinentRank(String uid, String continent) async {
    final myDoc = await _db.collection('leaderboard').doc(uid).get();
    if (!myDoc.exists) return 0;

    final stars = (myDoc.data()?['continentStars']
        as Map<String, dynamic>?)?[continent] as num?;
    if (stars == null || stars == 0) return 0;

    final above = await _db
        .collection('leaderboard')
        .where('continentStars.$continent', isGreaterThan: stars)
        .count()
        .get();

    return (above.count ?? 0) + 1;
  }

  Future<int> getMyRank(String uid) async {
    final myDoc = await _db.collection('leaderboard').doc(uid).get();
    if (!myDoc.exists) return 0;
    final myScore = (myDoc.data()?['totalScore'] ?? 0) as int;

    final above = await _db
        .collection('leaderboard')
        .where('totalScore', isGreaterThan: myScore)
        .count()
        .get();

    return (above.count ?? 0) + 1;
  }

  Future<int> getMyEloRank(String uid) async {
    final myDoc = await _db.collection('leaderboard').doc(uid).get();
    if (!myDoc.exists) return 0;
    final myElo = (myDoc.data()?['eloRating'] ?? 1000) as int;

    final above = await _db
        .collection('leaderboard')
        .where('eloRating', isGreaterThan: myElo)
        .count()
        .get();

    return (above.count ?? 0) + 1;
  }
}
