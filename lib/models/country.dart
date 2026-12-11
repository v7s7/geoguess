import 'package:flutter/material.dart';
import 'package:geoguess_flags/l10n/app_localizations.dart';

class Country {
  final String nameEn;
  final String nameAr;
  final String cca2;
  final String region; // "Africa", "Europe", etc.
  final String capital;
  final String capitalAr;

  Country({
    required this.nameEn,
    required this.nameAr,
    required this.cca2,
    required this.region,
    required this.capital,
    String? capitalAr,
  }) : capitalAr = capitalAr ?? capital;

  factory Country.fromJson(Map<String, dynamic> json,
      {Map<String, String>? capitalsAr}) {
    String ar = json['name']['common'] ?? 'Unknown';
    if (json['translations'] != null &&
        json['translations']['ara'] != null &&
        json['translations']['ara']['common'] != null) {
      ar = json['translations']['ara']['common'];
    }

    String cap = 'N/A';
    if (json['capital'] != null && (json['capital'] as List).isNotEmpty) {
      cap = (json['capital'] as List).first;
    }

    return Country(
      nameEn: json['name']['common'] ?? 'Unknown',
      nameAr: ar,
      cca2: json['cca2'] ?? '',
      region: json['region'] ?? 'Other',
      capital: cap,
      capitalAr: capitalsAr?[json['cca2']],
    );
  }

  /// A few territories (Antarctica, Bouvet Island, ...) genuinely have no
  /// capital; the dataset marks them 'N/A' and the capitals quiz skips them.
  bool get hasCapital => capital.trim().isNotEmpty && capital != 'N/A';

  /// Bundled flag image — the app ships all 249, so no game ever waits on the
  /// network or fails on a plane.
  String get flagAsset => 'assets/flags/${cca2.toLowerCase()}.png';

  /// Kept for the rare case a flag is missing from the bundle.
  String get flagUrl => 'https://flagcdn.com/w320/${cca2.toLowerCase()}.png';

  String localizedName(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return locale.languageCode == 'ar' ? nameAr : nameEn;
  }

  String localizedCapital(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return locale.languageCode == 'ar' ? capitalAr : capital;
  }

  // NEW: Helper to translate regions
  String localizedRegion(BuildContext context) =>
      localizedRegionName(context, region);
}

/// The six regions the game groups countries into, in display order.
///
/// These exact strings are the keys inside a player's `continentStars` map and
/// the field paths the per-continent leaderboard indexes are built on, so
/// renaming one here without a data migration silently empties that board.
const List<String> kContinents = [
  'Africa',
  'Americas',
  'Asia',
  'Europe',
  'Oceania',
  'Antarctic',
];

/// Translates an API region string such as `Asia`.
///
/// Split out of [Country.localizedRegion] so screens that rank by continent —
/// the per-continent leaderboards — can label one without inventing a Country
/// to ask. Falls back to the raw English name for an unknown region.
String localizedRegionName(BuildContext context, String region) {
  final l10n = AppLocalizations.of(context)!;
  switch (region) {
    case 'Africa': return l10n.africa;
    case 'Americas': return l10n.americas;
    case 'Asia': return l10n.asia;
    case 'Europe': return l10n.europe;
    case 'Oceania': return l10n.oceania;
    case 'Antarctic': return l10n.antarctic;
    default: return region;
  }
}