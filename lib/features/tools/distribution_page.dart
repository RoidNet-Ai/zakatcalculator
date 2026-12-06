import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme/app_theme.dart';

class DistributionPage extends ConsumerWidget {
  const DistributionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(context.t('distTitle'))),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              context.t('distIntro'),
              style: theme.textTheme.bodyLarge,
            ),
          ),
          Center(
            child: SizedBox(
              width: 190,
              height: 190,
              child: CustomPaint(painter: _GivePiePainter()),
            ),
          ),
          const SizedBox(height: 16),
          for (var n = 1; n <= 8; n++)
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: theme.colorScheme.primaryContainer,
                  foregroundColor: theme.colorScheme.onPrimaryContainer,
                  child: Text(
                    '$n',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                title: Text(
                  context.t('d${n}t'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(context.t('d${n}b')),
              ),
            ),
          const SizedBox(height: 8),
          Text(
            context.t('distNote'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// The eight categories of zakat recipients as an equal-share donut.
class _GivePiePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    const colors = [
      AppColors.seed,
      AppColors.gold,
      AppColors.deep,
      AppColors.goldDark,
    ];
    const gap = 0.035;
    for (var i = 0; i < 8; i++) {
      final paint = Paint()
        ..color = colors[i % colors.length]
        ..style = PaintingStyle.fill;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -pi / 2 + i * pi / 4 + gap / 2,
        pi / 4 - gap,
        true,
        paint,
      );
    }
    canvas.drawCircle(
      center,
      radius * 0.52,
      Paint()..color = AppColors.ivory,
    );
    canvas.drawCircle(
      center,
      radius * 0.52,
      Paint()
        ..color = AppColors.goldDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_GivePiePainter old) => false;
}
