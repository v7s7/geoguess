import 'package:geoguess_flags/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

enum CosmeticType { avatarBorder }

class CosmeticItem {
  final String id;
  final CosmeticType type;
  final String name;
  /// Rendered in the shop tile and on the equipped avatar border.
  final IconData icon;
  final Color borderColor;
  final int price;

  const CosmeticItem({
    required this.id,
    required this.type,
    required this.name,
    required this.icon,
    required this.borderColor,
    required this.price,
  });

  /// Localized name. [name] stays the English fallback for an item added
  /// without a key yet.
  String localizedName(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    switch (id) {
      case 'border_gold': return l10n.cosmeticGoldChampion;
      case 'border_fire': return l10n.cosmeticFireLegend;
      case 'border_galaxy': return l10n.cosmeticGalaxy;
      case 'border_ocean': return l10n.cosmeticOcean;
      case 'border_emerald': return l10n.cosmeticEmerald;
      case 'border_desert': return l10n.cosmeticDesert;
      case 'border_rose': return l10n.cosmeticRose;
      case 'border_midnight': return l10n.cosmeticMidnight;
      case 'border_royal': return l10n.cosmeticRoyal;
      default: return name;
    }
  }

  static const all = [
    CosmeticItem(
      id: 'border_gold',
      type: CosmeticType.avatarBorder,
      name: 'Gold Champion',
      icon: Icons.emoji_events_rounded,
      borderColor: Color(0xFFF59E0B),
      price: 200,
    ),
    CosmeticItem(
      id: 'border_fire',
      type: CosmeticType.avatarBorder,
      name: 'Fire Legend',
      icon: Icons.local_fire_department_rounded,
      borderColor: Color(0xFFEF4444),
      price: 150,
    ),
    CosmeticItem(
      id: 'border_galaxy',
      type: CosmeticType.avatarBorder,
      name: 'Galaxy',
      icon: Icons.auto_awesome_rounded,
      borderColor: Color(0xFF7C3AED),
      price: 250,
    ),
    CosmeticItem(
      id: 'border_ocean',
      type: CosmeticType.avatarBorder,
      name: 'Ocean',
      icon: Icons.waves_rounded,
      borderColor: Color(0xFF06B6D4),
      price: 120,
    ),
    CosmeticItem(
      id: 'border_emerald',
      type: CosmeticType.avatarBorder,
      name: 'Emerald',
      icon: Icons.diamond_rounded,
      borderColor: Color(0xFF10B981),
      price: 180,
    ),
    CosmeticItem(
      id: 'border_desert',
      type: CosmeticType.avatarBorder,
      name: 'Desert',
      icon: Icons.wb_sunny_rounded,
      borderColor: Color(0xFFD97706),
      price: 160,
    ),
    CosmeticItem(
      id: 'border_rose',
      type: CosmeticType.avatarBorder,
      name: 'Rose',
      icon: Icons.local_florist_rounded,
      borderColor: Color(0xFFEC4899),
      price: 140,
    ),
    CosmeticItem(
      id: 'border_midnight',
      type: CosmeticType.avatarBorder,
      name: 'Midnight',
      icon: Icons.nightlight_rounded,
      borderColor: Color(0xFF1E40AF),
      price: 220,
    ),
    CosmeticItem(
      id: 'border_royal',
      type: CosmeticType.avatarBorder,
      name: 'Royal',
      icon: Icons.castle_rounded,
      borderColor: Color(0xFF9333EA),
      price: 300,
    ),
  ];
}
