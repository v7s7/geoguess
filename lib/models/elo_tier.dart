import 'package:geoguess_flags/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

class EloTier {
  /// The tier name on its own. Callers pair it with [getTierIcon] and
  /// [getTierColor] rather than a glyph baked into the string, so the badge can
  /// be laid out and coloured properly instead of being text with a picture in
  /// the middle of it.
  static String getLabel(int elo) => getTierName(elo);

  /// Localized tier name for anything the player reads.
  static String localizedTierName(BuildContext context, int elo) {
    final l10n = AppLocalizations.of(context)!;
    if (elo >= 2000) return l10n.tierMaster;
    if (elo >= 1700) return l10n.tierDiamond;
    if (elo >= 1500) return l10n.tierPlatinum;
    if (elo >= 1300) return l10n.tierGold;
    if (elo >= 1100) return l10n.tierSilver;
    return l10n.tierBronze;
  }

  static String getTierName(int elo) {
    if (elo >= 2000) return 'Master';
    if (elo >= 1700) return 'Diamond';
    if (elo >= 1500) return 'Platinum';
    if (elo >= 1300) return 'Gold';
    if (elo >= 1100) return 'Silver';
    return 'Bronze';
  }

  static IconData getTierIcon(int elo) {
    if (elo >= 2000) return Icons.diamond_rounded;
    if (elo >= 1700) return Icons.hexagon_rounded;
    if (elo >= 1500) return Icons.shield_rounded;
    if (elo >= 1300) return Icons.workspace_premium_rounded;
    if (elo >= 1100) return Icons.military_tech_rounded;
    return Icons.military_tech_outlined;
  }

  /// Tier colour, so six tiers read apart at a glance instead of relying on
  /// six different shapes.
  static Color getTierColor(int elo) {
    if (elo >= 2000) return const Color(0xFF22D3EE); // master  — cyan
    if (elo >= 1700) return const Color(0xFF818CF8); // diamond — indigo
    if (elo >= 1500) return const Color(0xFF94A3B8); // platinum— steel
    if (elo >= 1300) return const Color(0xFFF59E0B); // gold
    if (elo >= 1100) return const Color(0xFFA1A1AA); // silver
    return const Color(0xFFB87333); // bronze
  }
}
