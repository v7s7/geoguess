import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted dark-mode toggle
class ThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;
  bool get isDark => _themeMode == ThemeMode.dark;

  ThemeProvider() {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool('dark_mode') ?? false;
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  Future<void> setDark(bool value) async {
    _themeMode = value ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', value);
  }

  static ThemeProvider of(BuildContext context) =>
      Provider.of<ThemeProvider>(context, listen: false);
}

class AppColors {
  // ── Sky & Lime ───────────────────────────────────────────────────────────
  // Three hue families, no more: sky blue carries the brand, lime carries
  // every "go", and gold marks value (coins, ranks, streaks). Anything that
  // needs to be a fourth colour is a tint of one of these. The canvas is a
  // warm off-white so the cool blue reads friendly rather than clinical.

  // Primary palette
  static const primary = Color(0xFF2B9BF4);       // Sky blue — the brand
  static const primaryDark = Color(0xFF1668B8);
  static const secondary = Color(0xFF1668B8);     // Deep blue for supporting fills
  static const accent = Color(0xFF4C8B1E);        // Leaf green for quiet accents

  // Premium / gold
  static const gold = Color(0xFFFFC93C);
  static const goldLight = Color(0xFFFFE7B8);

  // Status
  static const success = Color(0xFF4C8B1E);
  static const successLight = Color(0xFFDCF3C9);
  static const error = Color(0xFFE5484D);
  static const errorLight = Color(0xFFFFE0DE);
  static const warning = Color(0xFFC77700);

  // Backgrounds
  static const background = Color(0xFFFBFBF9);     // Warm off-white canvas
  static const surface = Color(0xFFFFFFFF);
  static const surfaceVariant = Color(0xFFF5F5F1);

  // ── Playful UI system ────────────────────────────────────────────────────
  // Every interactive surface is a solid fill sitting on a darker "edge" that
  // the press animation collapses, so buttons feel physical. Each pair below is
  // (face, edge) — never mix an edge colour into a fill or vice versa.

  /// Primary "go" — Play, Start, Continue. The only green in the app, so green
  /// always means "this starts something".
  static const action = Color(0xFF8FE04D);
  static const actionEdge = Color(0xFF63B32A);

  /// Brand sky blue — Daily Challenge and anything identity-level.
  static const brand = Color(0xFF2B9BF4);
  static const brandEdge = Color(0xFF1668B8);

  /// Streak flame. Warm enough to stand out against the blues without
  /// introducing a fourth hue family.
  static const streak = Color(0xFFF59029);
  static const streakEdge = Color(0xFFC2620F);

  /// GeoCoins.
  static const coin = Color(0xFFFFC93C);
  static const coinEdge = Color(0xFFC77700);

  static const danger = Color(0xFFE5484D);
  static const dangerEdge = Color(0xFFB4262B);

  /// Neutral card / secondary button on the light background.
  static const neutral = Color(0xFFFFFFFF);
  static const neutralEdge = Color(0xFFE3E2DC);

  // Per-mode accents — all drawn from the three families above. Used on icons,
  // badges and headers only; a mode never repaints the whole screen.
  static const speed = Color(0xFFFFC93C);
  static const speedEdge = Color(0xFFC77700);
  static const battle = Color(0xFF2B9BF4);
  static const battleEdge = Color(0xFF1668B8);
  static const learn = Color(0xFF6DBE3A);
  static const learnEdge = Color(0xFF4C8B1E);

  // Tints for icon badges — solid pale fills read punchier than an opacity
  // wash over an unknown background.
  static const tintBlue = Color(0xFFCFE8FF);
  static const tintGreen = Color(0xFFDCF3C9);
  static const tintGold = Color(0xFFFFE7B8);

  // Text
  static const ink = Color(0xFF2B2B28);
  static const inkSoft = Color(0xFF8D8D86);

  // ── Dark mode ────────────────────────────────────────────────────────────
  // Duolingo-style: a deep desaturated navy rather than pure black, cards one
  // step lighter than the canvas, and the brand colours unchanged so the app
  // still looks like itself with the lights off.
  static const darkBackground = Color(0xFF121A24);
  static const darkSurface = Color(0xFF1B2430);
  static const darkSurfaceVariant = Color(0xFF243244);
  static const darkEdge = Color(0xFF0C1219);
  static const darkInk = Color(0xFFE6EDF5);
  static const darkInkSoft = Color(0xFF93A4B8);
  static const darkBorder = Color(0xFF2F4256);

  static bool _isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  /// The page canvas.
  static Color bgOf(BuildContext context) =>
      _isDark(context) ? darkBackground : background;

  /// A card or raised panel sitting on [bgOf].
  static Color surfaceOf(BuildContext context) =>
      _isDark(context) ? darkSurface : surface;

  /// A recessed area — segmented-control tracks, input fills.
  static Color surfaceVariantOf(BuildContext context) =>
      _isDark(context) ? darkSurfaceVariant : surfaceVariant;

  /// Primary text.
  static Color inkOf(BuildContext context) => _isDark(context) ? darkInk : ink;

  /// Secondary text and captions.
  static Color inkSoftOf(BuildContext context) =>
      _isDark(context) ? darkInkSoft : inkSoft;

  /// Hairline borders and the chunky bottom edge under cards.
  static Color borderOf(BuildContext context) =>
      _isDark(context) ? darkBorder : neutralEdge;

  /// Text/icon colour that stays legible on [background].
  ///
  /// Lime and gold are bright enough that white on them fails contrast badly
  /// (white on #8FE04D is 1.9:1), so every chunky surface asks for its
  /// foreground here instead of assuming white.
  static Color onColor(Color background) =>
      background.computeLuminance() > 0.45 ? ink : Colors.white;

  // Gradients — shallow, single-family. The old navy-to-violet ramp read as
  // premium fintech rather than a game.
  static const gradientPrimary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2B9BF4), Color(0xFF1B87DE)],
  );

  static const gradientHero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF35A5FA), Color(0xFF1E86DF)],
  );

  static const gradientGold = LinearGradient(
    colors: [Color(0xFFFFC93C), Color(0xFFE0A000)],
  );

  static const gradientDaily = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF35A5FA), Color(0xFF1668B8)],
  );
}

/// One spacing scale for the whole app. Anything not on this scale is a bug —
/// mismatched gaps are most of what made the old screens feel unfinished.
class AppSpace {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

/// One corner-radius scale. Chunky look = generous radii.
class AppRadius {
  static const s = 12.0;
  static const m = 16.0;
  static const l = 20.0;
  static const xl = 28.0;
  static const pill = 999.0;
}

class AppTheme {
  // Safe wrappers — google_fonts downloads fonts from the network on first
  // launch on iOS. If the download fails (no connectivity, ATS block, etc.)
  // it can return a null fontFamily and leave the theme partially broken.
  // We fall back to the platform system-UI font so the app always renders.
  static String? _safeFontFamily(bool isArabic) {
    try {
      return isArabic
          ? GoogleFonts.cairo().fontFamily
          : GoogleFonts.poppins().fontFamily;
    } catch (_) {
      return null; // Flutter will use the system default
    }
  }

  static TextTheme _safeTextTheme(bool isArabic) {
    try {
      return roomyLeading(
        isArabic
            ? GoogleFonts.cairoTextTheme()
            : GoogleFonts.poppinsTextTheme(),
        isArabic,
      );
    } catch (_) {
      return roomyLeading(Typography.material2021().black, isArabic);
    }
  }

  /// Line height for a single line of UI text.
  ///
  /// Arabic needs noticeably more: marks like the tanween on "علمًا" are drawn
  /// *above* the font's nominal ascent and descenders drop well below the
  /// baseline, so a tight line box slices them off. Latin needs less but still
  /// benefits — it keeps descenders off the edge of a chunky button.
  static double lineHeight(bool isArabic) => isArabic ? 1.5 : 1.28;

  /// Splits a line's extra leading evenly above and below the text, so the
  /// headroom lands where Arabic marks actually need it instead of all going
  /// under the baseline.
  static TextStyle fitted(TextStyle style, bool isArabic) => style.copyWith(
        height: lineHeight(isArabic),
        leadingDistribution: TextLeadingDistribution.even,
      );

  static bool isArabicOf(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'ar';

  /// Convenience for widgets: give this style enough room for the current
  /// language's glyphs.
  static TextStyle fit(BuildContext context, TextStyle style) =>
      fitted(style, isArabicOf(context));

  static TextTheme roomyLeading(TextTheme base, bool isArabic) {
    TextStyle? f(TextStyle? s) => s == null ? null : fitted(s, isArabic);
    return base.copyWith(
      displayLarge: f(base.displayLarge),
      displayMedium: f(base.displayMedium),
      displaySmall: f(base.displaySmall),
      headlineLarge: f(base.headlineLarge),
      headlineMedium: f(base.headlineMedium),
      headlineSmall: f(base.headlineSmall),
      titleLarge: f(base.titleLarge),
      titleMedium: f(base.titleMedium),
      titleSmall: f(base.titleSmall),
      bodyLarge: f(base.bodyLarge),
      bodyMedium: f(base.bodyMedium),
      bodySmall: f(base.bodySmall),
      labelLarge: f(base.labelLarge),
      labelMedium: f(base.labelMedium),
      labelSmall: f(base.labelSmall),
    );
  }

  static ThemeData darkThemeData(Locale locale) {
    final isArabic = locale.languageCode == 'ar';
    final String? fontFamily = _safeFontFamily(isArabic);
    final TextTheme baseTextTheme = _safeTextTheme(isArabic);

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF6FC2FF),
        secondary: Color(0xFFA8E86B),
        surface: Color(0xFF1B2430),
        surfaceContainerHighest: Color(0xFF243244),
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        error: Color(0xFFF87171),
        onSurface: Color(0xFFE6EDF5),
        onError: Colors.white,
      ),
      scaffoldBackgroundColor: const Color(0xFF121A24),
      textTheme: baseTextTheme.apply(
        bodyColor: const Color(0xFFE6EDF5),
        displayColor: const Color(0xFFE6EDF5),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: baseTextTheme.titleLarge?.copyWith(
          height: lineHeight(isArabic),
          leadingDistribution: TextLeadingDistribution.even,
          fontWeight: FontWeight.bold,
          color: Colors.white,
          fontFamily: fontFamily,
          fontSize: 18,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: const Color(0xFF1B2430),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF6FC2FF),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
          textStyle: fitted(TextStyle(fontSize: 16, fontWeight: FontWeight.bold, fontFamily: fontFamily), isArabic),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF6FC2FF),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          side: const BorderSide(color: Color(0xFF6FC2FF), width: 1.5),
          textStyle: fitted(TextStyle(fontSize: 16, fontWeight: FontWeight.w600, fontFamily: fontFamily), isArabic),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF1B2430),
          foregroundColor: const Color(0xFF6FC2FF),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 0,
          textStyle: fitted(TextStyle(fontSize: 16, fontWeight: FontWeight.w600, fontFamily: fontFamily), isArabic),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF1B2430),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF2F4256)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF2F4256)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF6FC2FF), width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: fitted(TextStyle(fontFamily: fontFamily, color: const Color(0xFF94A3B8)), isArabic),
        hintStyle: fitted(TextStyle(fontFamily: fontFamily, color: const Color(0xFF64748B)), isArabic),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return const Color(0xFF6FC2FF);
          return Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return const Color(0xFF6FC2FF).withValues(alpha: 0.4);
          return Colors.grey.shade700;
        }),
      ),
      dividerTheme: const DividerThemeData(color: Color(0xFF1E293B), thickness: 1),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: Color(0xFF6FC2FF)),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: Color(0xFF6FC2FF),
        foregroundColor: Colors.white,
        elevation: 4,
      ),
    );
  }

  static ThemeData lightTheme(Locale locale) => themeData(locale);

  static ThemeData themeData(Locale locale) {
    final isArabic = locale.languageCode == 'ar';

    final String? fontFamily = _safeFontFamily(isArabic);
    final TextTheme baseTextTheme = _safeTextTheme(isArabic);

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,

      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        surface: AppColors.surface,
        surfaceContainerHighest: AppColors.surfaceVariant,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        error: AppColors.error,
      ),

      scaffoldBackgroundColor: AppColors.background,
      textTheme: baseTextTheme,

      // App Bar — transparent with no elevation
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: baseTextTheme.titleLarge?.copyWith(
          height: lineHeight(isArabic),
          leadingDistribution: TextLeadingDistribution.even,
          fontWeight: FontWeight.bold,
          color: Colors.white,
          fontFamily: fontFamily,
          fontSize: 18,
        ),
      ),

      // Cards — white with sharp modern shadow
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        clipBehavior: Clip.antiAlias,
        shadowColor: AppColors.primary.withValues(alpha: 0.1),
      ),

      // Filled Button — gradient via custom decoration
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
          textStyle: fitted(
            TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              fontFamily: fontFamily,
            ),
            isArabic),
        ),
      ),

      // Outlined Button
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          side: const BorderSide(color: AppColors.primary, width: 1.5),
          textStyle: fitted(
            TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              fontFamily: fontFamily,
            ),
            isArabic),
        ),
      ),

      // Elevated Button
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.primary,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 0,
          textStyle: fitted(
            TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              fontFamily: fontFamily,
            ),
            isArabic),
        ),
      ),

      // Input Field
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: fitted(TextStyle(fontFamily: fontFamily, color: Colors.grey.shade600), isArabic),
        hintStyle: fitted(TextStyle(fontFamily: fontFamily, color: Colors.grey.shade400), isArabic),
      ),

      // Chip theme
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceVariant,
        selectedColor: AppColors.primary.withValues(alpha: 0.15),
        checkmarkColor: AppColors.primary,
        labelStyle: fitted(TextStyle(fontFamily: fontFamily, fontSize: 13), isArabic),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        side: const BorderSide(color: Color(0xFFE5E7EB)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),

      // Switch
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.primary;
          return Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary.withValues(alpha: 0.4);
          }
          return Colors.grey.shade300;
        }),
      ),

      // Slider
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.primary,
        thumbColor: AppColors.primary,
        inactiveTrackColor: AppColors.primary.withValues(alpha: 0.2),
        overlayColor: AppColors.primary.withValues(alpha: 0.15),
        valueIndicatorColor: AppColors.primary,
        valueIndicatorTextStyle: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontFamily: fontFamily,
        ),
      ),

      // Divider
      dividerTheme: const DividerThemeData(
        color: Color(0xFFF3F4F6),
        thickness: 1,
      ),

      // Progress indicator
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
      ),

      // FAB
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
    );
  }
}

// Reusable gradient button wrapper
class GradientButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final Gradient gradient;
  final double height;
  final double borderRadius;

  const GradientButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.gradient = AppColors.gradientPrimary,
    this.height = 56,
    this.borderRadius = 16,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: onPressed == null
              ? null
              : [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: onPressed == null
                  ? const LinearGradient(colors: [Colors.grey, Colors.grey])
                  : gradient,
            ),
            child: ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(borderRadius),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
