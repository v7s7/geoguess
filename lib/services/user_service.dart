import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_profile.dart';
import '../models/daily_quest.dart';

/// Raised when a username was claimed between the availability check and the
/// write. The account already exists at that point, so the caller should ask
/// for a different name rather than restarting sign-up.
class UsernameTakenException implements Exception {
  const UsernameTakenException(this.username);

  final String username;

  @override
  String toString() => 'Username "$username" is already taken';
}

class UserService {
  final _db = FirebaseFirestore.instance;

  CollectionReference get _users => _db.collection('users');
  CollectionReference get _leaderboard => _db.collection('leaderboard');
  CollectionReference get _usernames => _db.collection('usernames');

  // ── Username uniqueness ────────────────────────────────────────────────────────

  /// Returns true if [username] has not been taken yet (case-insensitive).
  ///
  /// Reads the `usernames` ledger rather than querying `users`. A query across
  /// `users` cannot be allowed by any safe rule — and this check runs *before*
  /// the account exists, so it has to work with no signed-in user at all. The
  /// ledger document holds nothing but a uid, so exposing it reveals only that
  /// a name is taken.
  Future<bool> isUsernameAvailable(String username) async {
    final lower = username.trim().toLowerCase();
    if (lower.isEmpty) return false;
    final doc = await _usernames.doc(lower).get();
    return !doc.exists;
  }

  /// Resolves a username to its owner's uid, or null when nobody holds it.
  Future<String?> uidForUsername(String username) async {
    final lower = username.trim().toLowerCase();
    if (lower.isEmpty) return null;
    final doc = await _usernames.doc(lower).get();
    if (!doc.exists) return null;
    return (doc.data() as Map<String, dynamic>?)?['uid'] as String?;
  }

  // ── Create ──────────────────────────────────────────────────────────────────

  /// Creates the profile, the leaderboard row and the username claim as one
  /// batch, so a lost race on the username leaves nothing half-written.
  ///
  /// Throws [UsernameTakenException] when someone claimed the name in the gap
  /// between the availability check and here.
  Future<void> createProfile({
    required String uid,
    required String username,
  }) async {
    final trimmed = username.trim();
    final lower = trimmed.toLowerCase();
    final data = UserProfile(uid: uid, username: trimmed).toMap();

    final batch = _db.batch();
    batch.set(_users.doc(uid), data);
    batch.set(_leaderboard.doc(uid), {
      'username': trimmed,
      'totalScore': 0,
      'gamesPlayed': 0,
      'gamesWon': 0,
      'eloRating': 1000,
      // Left empty on purpose. The per-continent boards order by
      // `continentStars.<Continent>`, and Firestore drops documents that lack
      // the ordered field — so a player appears on a continent's board only
      // once they have actually played it, rather than sitting at zero.
      'continentStars': <String, int>{},
    });
    // A plain create: the rules reject it if the name is already held, which
    // is what makes the claim atomic rather than "checked a moment ago".
    batch.set(_usernames.doc(lower), {'uid': uid});

    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        // The only write in the batch that a signed-in owner can be refused is
        // the username claim, and only because someone else holds it.
        throw UsernameTakenException(trimmed);
      }
      rethrow;
    }
  }

  /// Creates the profile if it is missing, and returns true if it now exists.
  ///
  /// Sign-up writes the profile straight after creating the Auth account, but
  /// those are two separate network calls. If the second one fails — the
  /// display-name update throws `network-request-failed`, a write quota is hit,
  /// App Check rejects — the account exists with no `users/{uid}` document, and
  /// every stat write afterwards silently no-ops because each transaction
  /// starts with `if (!snap.exists) return;`. Nothing surfaced that, and
  /// nothing repaired it: the player could grind fifty games and lose all of
  /// it, permanently, across restarts.
  ///
  /// Called on every sign-in and on app start, so the hole self-heals.
  Future<bool> ensureProfile({
    required String uid,
    required String fallbackUsername,
  }) async {
    try {
      final doc = await _users.doc(uid).get();
      if (doc.exists) return true;

      await createProfile(uid: uid, username: fallbackUsername);
      return true;
    } on UsernameTakenException {
      // The name is spoken for, but the profile still has to exist or the
      // account stays broken. Claim a free variant instead of giving up.
      for (var i = 2; i < 12; i++) {
        try {
          await createProfile(uid: uid, username: '$fallbackUsername$i');
          return true;
        } on UsernameTakenException {
          continue;
        }
      }
      return false;
    } catch (_) {
      // Offline or rules not deployed — try again on the next sign-in.
      return false;
    }
  }

  // ── Read ─────────────────────────────────────────────────────────────────────

  Future<UserProfile?> getProfile(String uid) async {
    final doc = await _users.doc(uid).get();
    if (!doc.exists) return null;
    return UserProfile.fromMap(uid, doc.data() as Map<String, dynamic>);
  }

  Stream<UserProfile?> watchProfile(String uid) {
    return _users.doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserProfile.fromMap(uid, doc.data() as Map<String, dynamic>);
    });
  }

  // ── Update after game ────────────────────────────────────────────────────────

  Future<void> recordGameResult({
    required String uid,
    required int score,
    required bool won,
  }) async {
    await _db.runTransaction((tx) async {
      final ref = _users.doc(uid);
      final snap = await tx.get(ref);
      if (!snap.exists) return;

      final data = snap.data() as Map<String, dynamic>;
      final newScore = (data['totalScore'] ?? 0) + score;
      final newGames = (data['gamesPlayed'] ?? 0) + 1;
      final newWins = (data['gamesWon'] ?? 0) + (won ? 1 : 0);

      tx.update(ref, {
        'totalScore': newScore,
        'gamesPlayed': newGames,
        'gamesWon': newWins,
      });

      // Leaderboard mirror
      final lbRef = _leaderboard.doc(uid);
      tx.set(
        lbRef,
        {
          'username': data['username'],
          'totalScore': newScore,
          'gamesPlayed': newGames,
          'gamesWon': newWins,
        },
        SetOptions(merge: true),
      );
    });
  }

  // ── Streak ───────────────────────────────────────────────────────────────────

  /// Call once per game session. Returns the updated streak count.
  Future<int> updateStreak(String uid) async {
    final today = _todayStr();
    int newStreak = 1;

    await _db.runTransaction((tx) async {
      final ref = _users.doc(uid);
      final snap = await tx.get(ref);
      if (!snap.exists) return;

      final data = snap.data() as Map<String, dynamic>;
      final last = data['lastPlayedDate'] as String?;
      final current = (data['streak'] ?? 0) as int;

      if (last == today) {
        newStreak = current; // already played today, no change
      } else if (last == _yesterdayStr()) {
        newStreak = current + 1; // continue streak
      } else {
        newStreak = 1; // reset
      }

      tx.update(ref, {'streak': newStreak, 'lastPlayedDate': today});
    });

    // Also reset quests if it's a new day
    await resetQuestsIfNewDay(uid);

    return newStreak;
  }

  // ── Speed High Score ─────────────────────────────────────────────────────────

  Future<void> updateSpeedScore(String uid, int score) async {
    final ref = _users.doc(uid);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final data = snap.data() as Map<String, dynamic>;
      final current = (data['speedHighScore'] ?? 0) as int;
      if (score > current) {
        tx.update(ref, {'speedHighScore': score});
      }
    });
  }

  // ── Continent Progress ────────────────────────────────────────────────────────

  /// Records the premium unlock against the account.
  ///
  /// Store-verified purchases are the only caller. Writing it here is what
  /// makes the entitlement follow the player to a new device instead of living
  /// and dying with one phone's local storage.
  ///
  /// Only ever sets the flag — never clears it. StoreKit reports a missing
  /// receipt for perfectly ordinary reasons (offline, a slow restore), and
  /// treating that as "they refunded" would silently take away something the
  /// player paid for.
  Future<void> markPremium(String uid) async {
    await _users.doc(uid).set({'isPremium': true}, SetOptions(merge: true));
  }

  /// Whether the account owns the premium unlock, or null when it cannot be
  /// determined — offline, signed out, or no profile yet. Null means "keep
  /// trusting the local cache", which is different from a definite false.
  Future<bool?> fetchPremium(String uid) async {
    try {
      final snap = await _users.doc(uid).get();
      if (!snap.exists) return null;
      return (snap.data() as Map<String, dynamic>)['isPremium'] as bool? ??
          false;
    } catch (_) {
      return null;
    }
  }

  /// Erases everything this player owns, ahead of deleting the Auth account.
  ///
  /// Called only by [AuthService.deleteAccount], which re-authenticates first
  /// and deletes the Auth user afterwards. Throws if anything essential fails,
  /// so the caller can abort rather than orphan the data.
  ///
  /// Back-references are removed before the profile is, because the profile is
  /// the only record of who this player was friends with. Delete it first and
  /// their name is stuck in other people's friends lists with no way to find it
  /// again.
  Future<void> purgeAccountData(String uid) async {
    final snap = await _users.doc(uid).get();
    final data = snap.data() as Map<String, dynamic>?;

    // 1. Take yourself out of every friend's list.
    if (data != null) {
      final friends = (data['friends'] as List<dynamic>? ?? const []);
      for (final entry in friends) {
        final friendUid = (entry as Map<String, dynamic>?)?['uid'] as String?;
        if (friendUid == null) continue;
        try {
          await _removeFriendEntry(ownerUid: friendUid, friendUid: uid);
        } catch (_) {
          // One unreachable friend must not strand the whole deletion. The
          // stale entry shows as an unresolvable player, which is recoverable;
          // a half-deleted account is not.
        }
      }
    }

    // 2. Pending social records that name this player in either direction.
    for (final collection in ['friendRequests', 'challenges']) {
      for (final field in ['fromUid', 'toUid']) {
        try {
          final docs =
              await _db.collection(collection).where(field, isEqualTo: uid).get();
          for (final doc in docs.docs) {
            await doc.reference.delete();
          }
        } catch (_) {
          // Same reasoning as above: best effort, never fatal.
        }
      }
    }

    // 3. The records the rules only let *this* player remove. These must
    //    succeed — if any throws, the caller aborts and keeps the Auth account
    //    alive so the player can retry.
    final username = (data?['username'] as String?)?.trim().toLowerCase();
    if (username != null && username.isNotEmpty) {
      final claim = await _usernames.doc(username).get();
      // Only release a claim that is actually ours; a name recycled to someone
      // else must not be freed out from under them.
      final claimData = claim.data() as Map<String, dynamic>?;
      if (claim.exists && claimData?['uid'] == uid) {
        await _usernames.doc(username).delete();
      }
    }
    await _leaderboard.doc(uid).delete();
    await _users.doc(uid).delete();
  }

  /// Drops one entry from another player's friends array.
  ///
  /// Read-modify-write inside a transaction: the array holds `{uid, username}`
  /// maps, so `arrayRemove` would need the stored username to match exactly,
  /// and a since-renamed player would silently fail to be removed.
  Future<void> _removeFriendEntry({
    required String ownerUid,
    required String friendUid,
  }) async {
    final ref = _users.doc(ownerUid);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final data = snap.data() as Map<String, dynamic>;
      final friends = List<dynamic>.from(data['friends'] ?? const []);
      final kept = friends
          .where((e) => (e as Map<String, dynamic>?)?['uid'] != friendUid)
          .toList();
      if (kept.length == friends.length) return; // nothing to do
      tx.update(ref, {'friends': kept});
    });
  }

  /// Copies a player's existing continent stars onto their leaderboard row.
  ///
  /// Needed because the per-continent boards shipped after continent battles
  /// did: everyone who had already earned stars has them on their profile but
  /// not on their leaderboard row, and [updateContinentStars] only mirrors on a
  /// new personal best — so a player already sitting on three stars would never
  /// trigger it again and would be invisible on that board forever.
  ///
  /// Writes only when the row is actually behind, so the common case after the
  /// first run is a single read.
  Future<void> syncContinentStarsToLeaderboard(String uid) async {
    final profileSnap = await _users.doc(uid).get();
    if (!profileSnap.exists) return;
    final profile = profileSnap.data() as Map<String, dynamic>;
    final stars = Map<String, dynamic>.from(profile['continentStars'] ?? {});
    if (stars.isEmpty) return;

    final lbSnap = await _leaderboard.doc(uid).get();
    if (!lbSnap.exists) return;
    final lb = lbSnap.data() as Map<String, dynamic>;
    final mirrored = Map<String, dynamic>.from(lb['continentStars'] ?? {});

    final behind = stars.entries.any((e) =>
        ((mirrored[e.key] as num?)?.toInt() ?? 0) <
        ((e.value as num?)?.toInt() ?? 0));
    if (!behind) return;

    await _leaderboard.doc(uid).set(
      {'username': profile['username'], 'continentStars': stars},
      SetOptions(merge: true),
    );
  }

  /// Records a continent result, keeping only the player's best.
  ///
  /// The star map is mirrored onto the leaderboard row as well, because that is
  /// the collection the per-continent boards rank over — the profile document
  /// is not readable by other players.
  Future<void> updateContinentStars(
      String uid, String continent, int stars) async {
    final ref = _users.doc(uid);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final data = snap.data() as Map<String, dynamic>;
      final Map<String, dynamic> current =
          Map<String, dynamic>.from(data['continentStars'] ?? {});
      final existing = (current[continent] ?? 0) as int;
      if (stars > existing) {
        current[continent] = stars;
        tx.update(ref, {'continentStars': current});
        // merge:true recurses into nested maps, so this writes the one
        // continent key and leaves the player's other continents untouched.
        tx.set(
          _leaderboard.doc(uid),
          {
            'username': data['username'],
            'continentStars': {continent: stars},
          },
          SetOptions(merge: true),
        );
      }
    });
  }

  // ── Achievements ──────────────────────────────────────────────────────────────

  Future<bool> unlockAchievement(String uid, String achievementId) async {
    bool unlocked = false;
    final ref = _users.doc(uid);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final data = snap.data() as Map<String, dynamic>;
      final List<String> list = List<String>.from(data['achievements'] ?? []);
      if (!list.contains(achievementId)) {
        list.add(achievementId);
        tx.update(ref, {'achievements': list});
        unlocked = true;
      }
    });
    return unlocked;
  }

  // ── ELO ──────────────────────────────────────────────────────────────────────

  /// Updates ELO rating: win+25, draw+5, loss-15, min 0.
  /// Returns the rating after the update, so callers can award tier badges.
  Future<int> updateElo(String uid, bool won, bool isDraw) async {
    int result = 1000;
    final ref = _users.doc(uid);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final data = snap.data() as Map<String, dynamic>;
      final current = (data['eloRating'] ?? 1000) as int;
      int delta;
      if (isDraw) {
        delta = 5;
      } else if (won) {
        delta = 25;
      } else {
        delta = -15;
      }
      final newElo = (current + delta).clamp(0, 999999);
      result = newElo;
      tx.update(ref, {'eloRating': newElo});
      // Mirror to leaderboard
      final lbRef = _leaderboard.doc(uid);
      tx.set(lbRef, {'eloRating': newElo}, SetOptions(merge: true));
    });
    return result;
  }

  // ── GeoCoins ─────────────────────────────────────────────────────────────────

  Future<void> addCoins(String uid, int amount) async {
    final ref = _users.doc(uid);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final data = snap.data() as Map<String, dynamic>;
      final current = (data['geoCoins'] ?? 0) as int;
      tx.update(ref, {'geoCoins': current + amount});
    });
  }

  /// Spends coins on a consumable — the same transaction shape as
  /// [purchaseCosmetic], minus the ownership record, because consumables are
  /// not owned once and forever. Returns false if insufficient coins.
  Future<bool> spendCoins(String uid, int amount) async {
    bool success = false;
    final ref = _users.doc(uid);
    await _db.runTransaction((tx) async {
      // Reset per attempt: on contention Firestore reruns the closure, and a
      // retry that aborts must not inherit `true` from the attempt before it.
      success = false;
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final data = snap.data() as Map<String, dynamic>;
      final coins = (data['geoCoins'] ?? 0) as int;
      if (coins < amount) return;
      tx.update(ref, {'geoCoins': coins - amount});
      success = true;
    });
    return success;
  }

  // ── Capitals games ───────────────────────────────────────────────────────────

  /// Counts one finished capitals-mode game and returns the new total.
  /// Old profiles have no field yet, so the read defaults to 0.
  Future<int> incrementCapitalsGames(String uid) async {
    int result = 0;
    final ref = _users.doc(uid);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final data = snap.data() as Map<String, dynamic>;
      final current = (data['capitalsGames'] ?? 0) as int;
      result = current + 1;
      tx.update(ref, {'capitalsGames': result});
    });
    return result;
  }

  // ── Daily Quests ─────────────────────────────────────────────────────────────

  /// Returns list of newly completed quest IDs.
  Future<List<String>> updateQuestProgress(String uid, QuestType type, int increment) async {
    final todayQuests = QuestDefinitions.getForToday();
    final matching = todayQuests.where((q) => q.type == type).toList();
    if (matching.isEmpty) return [];

    final List<String> completed = [];
    final ref = _users.doc(uid);

    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final data = snap.data() as Map<String, dynamic>;
      final Map<String, dynamic> rawProgress =
          Map<String, dynamic>.from(data['questProgress'] ?? {});
      final Map<String, int> progress =
          rawProgress.map((k, v) => MapEntry(k, (v as num).toInt()));

      int coinsToAdd = 0;
      for (final quest in matching) {
        final prev = progress[quest.id] ?? 0;
        final wasCompleted = prev >= quest.target;
        if (wasCompleted) continue; // already completed

        final newVal = (prev + increment).clamp(0, quest.target);
        progress[quest.id] = newVal;
        if (newVal >= quest.target) {
          completed.add(quest.id);
          coinsToAdd += quest.rewardCoins;
        }
      }

      final currentCoins = (data['geoCoins'] ?? 0) as int;
      tx.update(ref, {
        'questProgress': progress,
        if (coinsToAdd > 0) 'geoCoins': currentCoins + coinsToAdd,
      });
    });

    return completed;
  }

  Future<void> resetQuestsIfNewDay(String uid) async {
    final today = _todayStr();
    final ref = _users.doc(uid);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final data = snap.data() as Map<String, dynamic>;
      final lastQuestDate = data['lastQuestDate'] as String?;
      if (lastQuestDate != today) {
        tx.update(ref, {
          'questProgress': {},
          'lastQuestDate': today,
        });
      }
    });
  }

  // ── Cosmetics ────────────────────────────────────────────────────────────────

  /// Returns false if insufficient coins.
  Future<bool> purchaseCosmetic(String uid, String itemId, int price) async {
    bool success = false;
    final ref = _users.doc(uid);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final data = snap.data() as Map<String, dynamic>;
      final coins = (data['geoCoins'] ?? 0) as int;
      if (coins < price) return;
      final owned = List<String>.from(data['ownedCosmetics'] ?? []);
      if (owned.contains(itemId)) { success = true; return; }
      owned.add(itemId);
      tx.update(ref, {'geoCoins': coins - price, 'ownedCosmetics': owned});
      success = true;
    });
    return success;
  }

  Future<void> equipCosmetic(String uid, String itemId) async {
    await _users.doc(uid).update({'activeAvatarBorder': itemId});
  }

  // ── Helpers ───────────────────────────────────────────────────────────────────

  String _todayStr() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  String _yesterdayStr() {
    final y = DateTime.now().subtract(const Duration(days: 1));
    return '${y.year}-${y.month.toString().padLeft(2, '0')}-${y.day.toString().padLeft(2, '0')}';
  }
}
