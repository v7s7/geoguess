import 'package:flutter/material.dart';

/// The app's icon vocabulary.
///
/// Every game concept that used to be an emoji resolves to one entry here, so
/// the same idea reads the same on every screen — a coin is always this glyph,
/// a streak is always that one — instead of each page picking its own. The
/// rounded variants are deliberate: they sit with the rounded cards and chunky
/// buttons the rest of the theme uses.
///
/// Emoji were replaced because they render as a different picture on every
/// platform and ignore the app's colour scheme, which made screens look
/// assembled rather than designed.
class AppIcons {
  const AppIcons._();

  // ── Economy ────────────────────────────────────────────────────────────────
  static const coins = Icons.paid_rounded;
  static const shop = Icons.storefront_rounded;
  static const premium = Icons.workspace_premium_rounded;

  // ── Performance ────────────────────────────────────────────────────────────
  static const trophy = Icons.emoji_events_rounded;
  static const crown = Icons.military_tech_rounded;
  static const medal = Icons.workspace_premium_rounded;
  static const streak = Icons.local_fire_department_rounded;
  static const mastered = Icons.auto_awesome_rounded;
  static const achievements = Icons.military_tech_rounded;

  // ── Outcomes ───────────────────────────────────────────────────────────────
  static const win = Icons.emoji_events_rounded;
  static const loss = Icons.sentiment_dissatisfied_rounded;
  static const draw = Icons.handshake_rounded;
  static const unlocked = Icons.check_circle_rounded;
  static const locked = Icons.lock_rounded;

  // ── Modes ──────────────────────────────────────────────────────────────────
  static const speed = Icons.bolt_rounded;
  static const battle = Icons.sports_kabaddi_rounded;
  static const quest = Icons.track_changes_rounded;
  static const flag = Icons.flag_rounded;
  static const continent = Icons.public_rounded;
  static const questionCount = Icons.help_outline_rounded;
  static const choiceCount = Icons.format_list_bulleted_rounded;

  /// Ranks a podium place. Gold, silver and bronze are carried by
  /// [podiumColor], not by three different glyphs, so the row stays even.
  static IconData podium(int rank) =>
      rank == 1 ? Icons.emoji_events_rounded : Icons.military_tech_rounded;

  static Color podiumColor(int rank) => switch (rank) {
        1 => const Color(0xFFF59E0B), // gold
        2 => const Color(0xFF94A3B8), // silver
        _ => const Color(0xFFB87333), // bronze
      };
}
