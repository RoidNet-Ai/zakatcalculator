import 'package:material_ui/material_ui.dart';

class AppColors {
  // Ivory, deep teal-emerald and gold: the app's visual identity.
  static const Color ivory = Color(0xFFFBF7EC);
  static const Color seed = Color(0xFF0F5C4D);
  static const Color gold = Color(0xFFC8A24A);
  static const Color goldSoft = Color(0xFFF2E7C9);
  static const Color success = Color(0xFF1F8A4C);
  static const Color deep = Color(0xFF0A4638);
  static const Color deeper = Color(0xFF062F26);
  static const Color charcoal = Color(0xFF2E2B25);
  static const Color charcoalSoft = Color(0xFF66604F);
  static const Color night = Color(0xFF0C1B1A);
  static const Color nightInk = Color(0xFF241B06);

  // Text on the emerald hero gradient. Solid colors (no alpha) so contrast
  // is the same everywhere; tested in test/contrast_test.dart.
  static const Color heroText = Color(0xFFFDFAF1);
  static const Color heroSub = Color(0xFFD9E5DC);
  static const Color chipNeutral = Color(0xFFE9E2D0);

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
    final light = brightness == Brightness.light;
    var scheme = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      brightness: brightness,
    );
    scheme = light
        ? scheme.copyWith(
            primary: AppColors.seed,
            onPrimary: Colors.white,
            onSurface: AppColors.charcoal,
            onSurfaceVariant: AppColors.charcoalSoft,
          )
        : scheme.copyWith(
            primary: AppColors.gold,
            onPrimary: AppColors.nightInk,
            surface: AppColors.night,
          );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    final textTheme = base.textTheme.apply(fontFamily: 'Cairo');
    // Amiri for headings (naskh serif, Arabic + Latin); Cairo body.
    TextStyle? amiri(TextStyle? s, [FontWeight w = FontWeight.w700]) =>
        s?.copyWith(
          fontFamily: 'Amiri',
          fontFamilyFallback: const ['Cairo', 'Almarai', 'NotoSansBengali', 'NotoSans'],
          fontWeight: w,
        );
    final themed = textTheme.copyWith(
      displayLarge: amiri(textTheme.displayLarge),
      displayMedium: amiri(textTheme.displayMedium),
      displaySmall: amiri(textTheme.displaySmall),
      headlineLarge: amiri(textTheme.headlineLarge),
      headlineMedium: amiri(textTheme.headlineMedium),
      headlineSmall: amiri(textTheme.headlineSmall),
      titleLarge: amiri(textTheme.titleLarge),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      textTheme: themed,
      primaryTextTheme: themed,
      fontFamily: 'Cairo',
      scaffoldBackgroundColor: light ? AppColors.ivory : scheme.surface,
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
