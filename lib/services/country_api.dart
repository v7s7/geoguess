import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/country.dart';

/// Loads the country list that the whole game is built on.
///
/// This used to call https://restcountries.com/v3.1/all at every cold start.
/// That API was retired — it now answers every request with
/// `{"success": false, ... "This API version has been deprecated"}`, which made
/// the app show "Failed to load data" and disabled every game mode. Its
/// replacement (v5) requires an API key, which cannot be shipped safely inside
/// a mobile binary.
///
/// The data is therefore bundled as an asset (assets/data/countries.json, 35 KB,
/// same field shape the old API returned). The game now starts instantly, works
/// offline, and cannot be broken again by a third-party outage. Flag images are
/// still fetched from flagcdn.com on demand and cached by cached_network_image.
class CountryApi {
  static const String _assetPath = 'assets/data/countries.json';
  static const String _capitalsArPath = 'assets/data/capitals_ar.json';

  /// Parsed once per process — every screen asking for the list reuses this.
  static List<Country>? _cache;

  Future<List<Country>> fetchCountries() async {
    final cached = _cache;
    if (cached != null) return cached;

    final raw = await rootBundle.loadString(_assetPath);
    final capitalsAr = await _loadCapitalsAr();
    final List<dynamic> data = json.decode(raw) as List<dynamic>;
    final countries = data
        .map((json) => Country.fromJson(json as Map<String, dynamic>,
            capitalsAr: capitalsAr))
        .where((c) => c.cca2 != 'IL')
        .toList();

    _cache = countries;
    return countries;
  }

  /// Arabic capital names, bundled separately because countries.json keeps the
  /// exact shape the old REST API returned. A country missing here just falls
  /// back to its English capital.
  Future<Map<String, String>> _loadCapitalsAr() async {
    final raw = await rootBundle.loadString(_capitalsArPath);
    return (json.decode(raw) as Map<String, dynamic>).cast<String, String>();
  }
}
