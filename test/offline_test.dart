// Every flag the app can show must ship with it, or "works offline" is a lie
// the first time someone opens the app on a plane.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:geoguess_flags/services/country_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every country has a bundled flag image', () async {
    final countries = await CountryApi().fetchCountries();
    final missing = <String>[];

    for (final c in countries) {
      final file = File(c.flagAsset);
      if (!file.existsSync() || file.lengthSync() == 0) missing.add(c.cca2);
    }

    expect(missing, isEmpty, reason: 'no bundled flag for: $missing');
  });

  test('the flag bundle stays small enough to ship', () {
    final total = Directory('assets/flags')
        .listSync()
        .whereType<File>()
        .fold<int>(0, (sum, f) => sum + f.lengthSync());

    expect(total, lessThan(5 * 1024 * 1024),
        reason: '${(total / 1024 / 1024).toStringAsFixed(2)} MB of flags');
  });

  test('pubspec ships the flag directory', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('assets/flags/'));
  });
}
