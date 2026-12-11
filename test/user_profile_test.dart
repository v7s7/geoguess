// The profile is read back from Firestore documents written by every past
// version of the app, so new fields must default safely on old data.

import 'package:flutter_test/flutter_test.dart';

import 'package:geoguess_flags/models/user_profile.dart';

void main() {
  group('user profile', () {
    test('an old document without capitalsGames reads back as 0', () {
      final profile = UserProfile.fromMap('u1', {
        'username': 'Player',
        'gamesPlayed': 42,
      });
      expect(profile.capitalsGames, 0);
      expect(profile.gamesPlayed, 42);
    });

    test('a completely empty document still produces a valid profile', () {
      final profile = UserProfile.fromMap('u1', {});
      expect(profile.capitalsGames, 0);
      expect(profile.geoCoins, 0);
      expect(profile.achievements, isEmpty);
      expect(profile.ownedCosmetics, isEmpty);
    });

    test('capitalsGames survives a toMap/fromMap round trip', () {
      const original = UserProfile(
        uid: 'u1',
        username: 'Player',
        capitalsGames: 7,
      );
      final restored = UserProfile.fromMap('u1', original.toMap());
      expect(restored.capitalsGames, 7);
      expect(restored.username, 'Player');
    });

    test('copyWith keeps capitalsGames unless overridden', () {
      const original =
          UserProfile(uid: 'u1', username: 'Player', capitalsGames: 3);
      expect(original.copyWith(username: 'Renamed').capitalsGames, 3);
      expect(original.copyWith(capitalsGames: 9).capitalsGames, 9);
    });
  });
}
