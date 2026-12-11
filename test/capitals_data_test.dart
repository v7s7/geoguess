// The capitals quiz shows Arabic capital names from a hand-written asset, so
// a country added to countries.json without a matching Arabic capital would
// quietly fall back to English mid-game. This test keeps the two files in
// lockstep.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:geoguess_flags/services/country_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final arabicLetters = RegExp(r'[؀-ۿ]');

  Map<String, String> loadCapitalsAr() =>
      (json.decode(File('assets/data/capitals_ar.json').readAsStringSync())
              as Map<String, dynamic>)
          .cast<String, String>();

  test('capitals_ar.json covers every country that has a capital', () {
    final capitalsAr = loadCapitalsAr();

    final countries = json
        .decode(File('assets/data/countries.json').readAsStringSync()) as List;
    final withCapital = countries
        .where((c) => (c['capital'] as List?)?.isNotEmpty ?? false)
        .map((c) => c['cca2'] as String)
        .toSet();

    expect(capitalsAr.keys.toSet(), withCapital,
        reason: 'capitals_ar.json must have exactly one entry per country '
            'with a capital — no more, no less');
  });

  test('every Arabic capital is real Arabic text', () {
    for (final entry in loadCapitalsAr().entries) {
      expect(entry.value.trim(), isNotEmpty, reason: '${entry.key} is empty');
      expect(arabicLetters.hasMatch(entry.value), isTrue,
          reason: '${entry.key} → "${entry.value}" is not Arabic script');
    }
  });

  test('pubspec ships the Arabic capitals file', () {
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('assets/data/capitals_ar.json'));
  });

  test('the loaded country list carries the Arabic capitals', () async {
    // Through CountryApi, not the file — this fails if the asset is ever
    // dropped from the bundle even though the file still exists on disk.
    final countries = await CountryApi().fetchCountries();
    final france = countries.firstWhere((c) => c.cca2 == 'FR');
    expect(france.capitalAr, 'باريس');
    expect(france.capital, 'Paris');

    for (final c in countries.where((c) => c.hasCapital)) {
      expect(arabicLetters.hasMatch(c.capitalAr), isTrue,
          reason: '${c.cca2} fell back to its English capital');
    }
  });
}
