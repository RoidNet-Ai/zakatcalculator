import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zakat_calculator/core/theme/app_theme.dart';

/// WCAG contrast ratio of [fg] over [bg] (alpha blended over [under]).
double ratio(Color fg, Color bg, [Color under = Colors.white]) {
  Color flat(Color c, Color base) => Color.alphaBlend(c, base);
  final b = flat(bg, under);
  final f = flat(fg, b);
  final l1 = f.computeLuminance(), l2 = b.computeLuminance();
  final hi = l1 > l2 ? l1 : l2, lo = l1 > l2 ? l2 : l1;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  const heroEnds = [AppColors.seed, AppColors.deep];

  test('hero text meets AA on both ends of the gradient', () {
    for (final bg in heroEnds) {
      expect(ratio(AppColors.heroText, bg), greaterThanOrEqualTo(4.5));
      expect(ratio(AppColors.heroSub, bg), greaterThanOrEqualTo(4.5));
      expect(ratio(AppColors.goldSoft, bg), greaterThanOrEqualTo(4.5));
    }
  });

  test('chips', () {
    expect(
      ratio(AppColors.deep, AppColors.goldSoft),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      ratio(AppColors.deep, AppColors.chipNeutral),
      greaterThanOrEqualTo(4.5),
    );
  });

  for (final b in [Brightness.light, Brightness.dark]) {
    group('theme $b', () {
      final theme = AppTheme.build(b);
      final cs = theme.colorScheme;
      final scaffold = theme.scaffoldBackgroundColor;
      final card = theme.cardTheme.color!;
      final field = cs.surfaceContainerHighest.withValues(alpha: 0.4);

      test('body and secondary text on scaffold, card and fields', () {
        for (final bg in [scaffold, card]) {
          expect(ratio(cs.onSurface, bg), greaterThanOrEqualTo(4.5));
          expect(ratio(cs.onSurfaceVariant, bg), greaterThanOrEqualTo(4.5));
          expect(ratio(cs.primary, bg), greaterThanOrEqualTo(4.5));
        }
        expect(ratio(cs.onSurface, field, card), greaterThanOrEqualTo(4.5));
        expect(
          ratio(cs.onSurfaceVariant, field, card),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('buttons, containers and gold tiles', () {
        expect(ratio(cs.onPrimary, cs.primary), greaterThanOrEqualTo(4.5));
        expect(
          ratio(cs.onPrimaryContainer, cs.primaryContainer),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          ratio(cs.onSecondaryContainer, cs.secondaryContainer),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          ratio(cs.onSurface, AppColors.goldTint(b), card),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('breakdown bar is visible against its track', () {
        final bar = b == Brightness.light ? AppColors.goldDark : AppColors.gold;
        expect(
          ratio(bar, cs.surfaceContainerHighest, card),
          greaterThanOrEqualTo(3),
        );
      });
    });
  }
}
