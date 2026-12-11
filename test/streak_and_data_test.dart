// Guards two product rules that are easy to undo by accident:
//   1. The streak belongs to the Daily Challenge alone.
//   2. The country list excludes IL.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:geoguess_flags/services/country_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('country list', () {
    test('excludes IL', () async {
      final countries = await CountryApi().fetchCountries();
      expect(countries.where((c) => c.cca2 == 'IL'), isEmpty);
    });

    test('the bundled asset itself excludes IL, not just the loader', () async {
      // Filtering at load time is a safety net; the shipped data should not
      // contain the entry at all, so no future code path can surface it.
      final raw = File('assets/data/countries.json').readAsStringSync();
      expect(raw.contains('"IL"'), isFalse);
    });

    test('the difficulty buckets do not reference IL', () {
      final raw =
          File('lib/models/country_difficulty.dart').readAsStringSync();
      expect(raw.contains("'IL'"), isFalse);
    });
  });

  group('streak ownership', () {
    // The streak is advanced in exactly one place: the Daily Challenge result
    // path in game_page.dart. If another mode starts calling updateStreak,
    // playing any quiz would silently extend the daily streak again.
    test('only the daily challenge path advances the stored streak', () {
      final callers = <String>[];
      for (final file in Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))) {
        final text = file.readAsStringSync();
        if (text.contains('updateStreak(') &&
            !file.path.endsWith('user_service.dart')) {
          callers.add(file.path);
        }
      }

      expect(callers, hasLength(1),
          reason: 'expected exactly one caller, found: $callers');
      expect(callers.single, endsWith('game_page.dart'));

      final gamePage = File(callers.single).readAsStringSync();
      final streakCall = gamePage.indexOf('updateStreak(');
      final dailyMethod = gamePage.indexOf('_recordDailyResult');
      expect(streakCall, greaterThan(dailyMethod),
          reason: 'updateStreak must live inside the daily result path');
    });

    test('no mode unlocks streak badges outside the daily path', () {
      for (final name in [
        'lib/pages/speed_mode_page.dart',
        'lib/pages/continent_battle_page.dart',
      ]) {
        final text = File(name).readAsStringSync();
        expect(text.contains("'streak_3'"), isFalse, reason: name);
        expect(text.contains("'streak_7'"), isFalse, reason: name);
      }
    });
  });
}
