// Smoke tests for the bundled country data the whole game is built on.
//
// These deliberately avoid pumping the full app: GeoGuessApp starts Firebase,
// in-app purchases and shared_preferences, none of which exist in a plain
// `flutter test` environment.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:geoguess_flags/services/country_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled asset loads the full country list', () async {
    final countries = await CountryApi().fetchCountries();

    expect(countries.length, greaterThan(200));
    expect(countries.every((c) => c.cca2.length == 2), isTrue);
    expect(countries.every((c) => c.nameEn.isNotEmpty), isTrue);
    expect(countries.every((c) => c.nameAr.isNotEmpty), isTrue);
  });

  test('regions match the values the UI localizes', () async {
    final countries = await CountryApi().fetchCountries();
    const known = {
      'Africa',
      'Americas',
      'Asia',
      'Europe',
      'Oceania',
      'Antarctic',
    };

    expect(countries.map((c) => c.region).toSet().difference(known), isEmpty);
  });

  test('flag URLs point at lowercase country codes', () async {
    final countries = await CountryApi().fetchCountries();
    final france = countries.firstWhere((c) => c.cca2 == 'FR');

    expect(france.flagUrl, 'https://flagcdn.com/w320/fr.png');
    expect(france.nameEn, 'France');
  });

  test('loading never touches the network', () async {
    // rootBundle is the only I/O; if this ever regresses to an HTTP call the
    // test environment has no network and this would hang or throw.
    await expectLater(CountryApi().fetchCountries(), completes);
    expect(() => rootBundle.loadString('assets/data/countries.json'), returnsNormally);
  });
}
