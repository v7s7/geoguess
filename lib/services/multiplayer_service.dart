import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';

class GameRoom {
  final String roomId;
  final String status; // waiting | playing | finished
  final String player1Uid;
  final String player1Name;
  int player1Score;
  int player1Index;
  bool player1Finished;
  final String? player2Uid;
  final String? player2Name;
  int player2Score;
  int player2Index;
  bool player2Finished;
  final List<String> flagCodes; // 20 cca2 codes

  GameRoom({
    required this.roomId,
    required this.status,
    required this.player1Uid,
    required this.player1Name,
    this.player1Score = 0,
    this.player1Index = 0,
    this.player1Finished = false,
    this.player2Uid,
    this.player2Name,
    this.player2Score = 0,
    this.player2Index = 0,
    this.player2Finished = false,
    required this.flagCodes,
  });

  factory GameRoom.fromDoc(String id, Map<String, dynamic> d) => GameRoom(
        roomId: id,
        status: d['status'] ?? 'waiting',
        player1Uid: d['player1Uid'] ?? '',
        player1Name: d['player1Name'] ?? 'Player 1',
        player1Score: (d['player1Score'] ?? 0) as int,
        player1Index: (d['player1Index'] ?? 0) as int,
        player1Finished: (d['player1Finished'] ?? false) as bool,
        player2Uid: d['player2Uid'] as String?,
        player2Name: d['player2Name'] as String?,
        player2Score: (d['player2Score'] ?? 0) as int,
        player2Index: (d['player2Index'] ?? 0) as int,
        player2Finished: (d['player2Finished'] ?? false) as bool,
        flagCodes: List<String>.from(d['flagCodes'] ?? []),
      );

  bool get bothFinished => player1Finished && player2Finished;
  bool get hasOpponent => player2Uid != null;
}

class MultiplayerService {
  final _db = FirebaseFirestore.instance;
  static const int questionCount = 20;

  CollectionReference get _rooms => _db.collection('rooms');

  // ── Create a new room ─────────────────────────────────────────────────────────

  Future<String> createRoom({
    required String uid,
    required String username,
    required List<String> allCca2s,
  }) async {
    // Pick 20 random flags
    final shuffled = List<String>.from(allCca2s)..shuffle(Random());
    final flags = shuffled.take(questionCount).toList();

    final doc = await _rooms.add({
      'status': 'waiting',
      'player1Uid': uid,
      'player1Name': username,
      'player1Score': 0,
      'player1Index': 0,
      'player1Finished': false,
      'player2Uid': null,
      'player2Name': null,
      'player2Score': 0,
      'player2Index': 0,
      'player2Finished': false,
      'flagCodes': flags,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  // ── Find and join an existing room ────────────────────────────────────────────

  /// Returns the room ID that was joined, or null if none available.
  Future<String?> findAndJoinRoom({
    required String uid,
    required String username,
  }) async {
    String? joinedRoomId;

    // Fetch waiting rooms and filter out our own client-side
    // to avoid composite-index requirement from isNotEqualTo on a different field.
    final snap = await _rooms
        .where('status', isEqualTo: 'waiting')
        .limit(20)
        .get();

    // Skip rooms whose creator abandoned them. Nothing ever reaped these, so
    // matchmaking would hand out a room that had been empty for days and the
    // joiner would sit waiting for an opponent who was never coming.
    final cutoff = DateTime.now().subtract(const Duration(minutes: 10));
    final fresh = <QueryDocumentSnapshot>[];
    final stale = <QueryDocumentSnapshot>[];
    for (final d in snap.docs) {
      if (d['player1Uid'] == uid) continue;
      final created = (d.data() as Map<String, dynamic>)['createdAt'];
      final at = created is Timestamp ? created.toDate() : null;
      (at != null && at.isBefore(cutoff) ? stale : fresh).add(d);
    }

    // Opportunistic cleanup: whoever comes looking clears a few corpses.
    for (final d in stale.take(5)) {
      unawaited(d.reference.delete().catchError((_) {}));
    }

    if (fresh.isEmpty) return joinedRoomId;

    final doc = fresh.first;

    await _db.runTransaction((tx) async {
      // Reset on every attempt: a transaction body can run more than once, and
      // an attempt that set this before bailing out on the second pass used to
      // report a room we never actually joined — the player then waited in a
      // match that had already been taken by someone else.
      joinedRoomId = null;

      final current = await tx.get(doc.reference);
      if (!current.exists) return;
      final data = current.data() as Map<String, dynamic>;
      if (data['status'] != 'waiting' ||
          data['player1Uid'] == uid ||
          data['player2Uid'] != null) {
        return;
      }

      tx.update(doc.reference, {
        'status': 'playing',
        'player2Uid': uid,
        'player2Name': username,
      });
      joinedRoomId = doc.id;
    });

    return joinedRoomId;
  }

  // ── Listen to room ────────────────────────────────────────────────────────────

  Stream<GameRoom?> watchRoom(String roomId) {
    return _rooms.doc(roomId).snapshots().map((snap) {
      if (!snap.exists) return null;
      return GameRoom.fromDoc(snap.id, snap.data() as Map<String, dynamic>);
    });
  }

  // ── Submit answer ─────────────────────────────────────────────────────────────

  Future<void> submitAnswer({
    required String roomId,
    required bool isPlayer1,
    required int newScore,
    required int newIndex,
    required bool finished,
  }) async {
    final prefix = isPlayer1 ? 'player1' : 'player2';
    final updates = <String, dynamic>{
      '${prefix}Score': newScore,
      '${prefix}Index': newIndex,
      '${prefix}Finished': finished,
    };
    if (finished) {
      updates['updatedAt'] = FieldValue.serverTimestamp();
    }
    await _rooms.doc(roomId).update(updates);
  }

  // ── Cleanup stale waiting rooms ────────────────────────────────────────────────

  /// Deletes a room only while it is still waiting for an opponent.
  ///
  /// Cancelling the lobby used to delete unconditionally, which pulled the
  /// room out from under a player who had joined in the same instant.
  Future<void> deleteRoomIfStillWaiting(String roomId) async {
    await _db.runTransaction((tx) async {
      final ref = _rooms.doc(roomId);
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final data = snap.data() as Map<String, dynamic>;
      if (data['status'] != 'waiting' || data['player2Uid'] != null) return;
      tx.delete(ref);
    });
  }

  Future<void> deleteRoom(String roomId) async {
    await _rooms.doc(roomId).delete();
  }

  Future<void> cleanUpMyWaitingRoom(String uid) async {
    final snap = await _rooms
        .where('status', isEqualTo: 'waiting')
        .where('player1Uid', isEqualTo: uid)
        .get();
    for (final doc in snap.docs) {
      await doc.reference.delete();
    }
  }
}
