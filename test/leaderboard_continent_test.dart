// Covers the per-continent leaderboard's parsing layer.
//
// The star map arrives from Firestore as an untyped Map, and whole numbers can
// come back as num rather than int depending on which client wrote them — a
// straight `as int` cast there throws at runtime and takes the board down.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:geoguess_flags/models/country.dart';
import 'package:geoguess_flags/services/leaderboard_service.dart';

void main() {
  group('LeaderboardEntry.fromDoc', () {
    test('reads a continent star map', () {
      final e = LeaderboardEntry.fromDoc('u1', {
        'username': 'Aziz',
        'totalScore': 900,
        'continentStars': {'Asia': 3, 'Europe': 1},
      });

      expect(e.starsFor('Asia'), 3);
      expect(e.starsFor('Europe'), 1);
    });

    test('a continent never played reads as zero, not null', () {
      final e = LeaderboardEntry.fromDoc('u1', {
        'username': 'Aziz',
        'continentStars': {'Asia': 3},
      });

      expect(e.starsFor('Africa'), 0);
    });

    test('a missing star map does not throw', () {
      final e = LeaderboardEntry.fromDoc('u1', {'username': 'Aziz'});

      expect(e.continentStars, isEmpty);
      expect(e.starsFor('Asia'), 0);
    });

    test('stars stored as num are coerced, not cast', () {
      // What a web client writing a whole number hands back.
      final e = LeaderboardEntry.fromDoc('u1', {
        'username': 'Aziz',
        'continentStars': <String, dynamic>{'Asia': 2.0},
      });

      expect(e.starsFor('Asia'), 2);
    });

    test('the other leaderboard fields still parse', () {
      final e = LeaderboardEntry.fromDoc('u1', {
        'username': 'Aziz',
        'totalScore': 4200,
        'gamesPlayed': 30,
        'gamesWon': 21,
        'eloRating': 1450,
      });

      expect(e.totalScore, 4200);
      expect(e.gamesPlayed, 30);
      expect(e.gamesWon, 21);
      expect(e.eloRating, 1450);
    });
  });

  group('kContinents', () {
    test('holds the six regions the star map is keyed by', () {
      expect(kContinents, [
        'Africa',
        'Americas',
        'Asia',
        'Europe',
        'Oceania',
        'Antarctic',
      ]);
    });

    test('every continent has a composite index declared', () {
      // The board orders by `continentStars.<X>` then totalScore, which
      // Firestore refuses without a composite index. A continent added to the
      // list without one fails only in production, on that tab.
      final indexes = File('firestore.indexes.json').readAsStringSync();
      for (final continent in kContinents) {
        expect(
          indexes.contains('continentStars.$continent'),
          isTrue,
          reason: 'firestore.indexes.json is missing an index for $continent',
        );
      }
    });
  });
}
