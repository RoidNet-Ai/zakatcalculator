import 'package:material_ui/material_ui.dart';

class AppColors {
  // Deep emerald with a warm gold accent.
  static const Color seed = Color(0xFF0F6B4F);
  static const Color gold = Color(0xFFC9972B);
  static const Color goldSoft = Color(0xFFF3E3B8);
  static const Color success = Color(0xFF1F8A4C);
  static const Color deep = Color(0xFF083D2D);
  static const Color deeper = Color(0xFF052A1F);

  // Text on the emerald hero gradient. Solid colors (no alpha) so contrast
  // is the same everywhere; tested in test/contrast_test.dart.
  static const Color heroText = Color(0xFFF4F9F6);
  static const Color heroSub = Color(0xFFD0E6DB);
  static const Color chipNeutral = Color(0xFFDDEDE5);

  // Gold that is dark enough for graphics on light tracks (3:1 or more).
  static const Color goldDark = Color(0xFF8A6100);

  /// Soft gold panel that keeps default text readable in both themes.
  static Color goldTint(Brightness b) =>
      b == Brightness.light ? const Color(0xFFFBF3DC) : const Color(0xFF3A3220);
}

class AppTheme {
  /// Almarai covers English, Arabic and Urdu. Turkish, French, Indonesian and
  /// Malay need extra Latin letters (and Bengali its own script), so those
  /// languages use Noto Sans / Noto Sans Bengali.
  static ThemeData forLang(
    ThemeData base,
    String lang, {
    bool nastaliq = false,
  }) {
    String? family;
    List<String>? fallback;
    switch (lang) {
      case 'tr' || 'id' || 'fr' || 'ms':
        family = 'NotoSans';
      case 'ur' when nastaliq:
        family = 'NotoNastaliqUrdu';
        fallback = const ['Almarai'];
      case 'bn':
        family = 'NotoSansBengali';
        fallback = const ['NotoSans'];
    }
    if (family == null) return base;
    return base.copyWith(
      textTheme: base.textTheme.apply(
        fontFamily: family,
        fontFamilyFallback: fallback,
      ),
      primaryTextTheme: base.primaryTextTheme.apply(
        fontFamily: family,
        fontFamilyFallback: fallback,
      ),
    );
  }

  static ThemeData build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'Almarai',
      scaffoldBackgroundColor: brightness == Brightness.light
          ? const Color(0xFFF8F6EE)
          : scheme.surface,
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: brightness == Brightness.light
            ? Colors.white
            : scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
      appBarTheme: const AppBarTheme(centerTitle: false),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
