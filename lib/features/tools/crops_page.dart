import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets.dart';
import '../../core/zakat/zakat_engine.dart';

class CropsPage extends StatefulWidget {
  const CropsPage({super.key});

  @override
  State<CropsPage> createState() => _CropsPageState();
}

class _CropsPageState extends State<CropsPage> {
  double _kg = 0;
  double _rate = cropRateRain;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = zakatOnCrops(harvestKg: _kg, rate: _rate);
    final kg = context.t('kg');
    return Scaffold(
      appBar: AppBar(title: Text(context.t('crops'))),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
        children: [
          HeroCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.t('cropDue'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: AppColors.heroSub,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${number(r.due)} $kg',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: AppColors.goldSoft,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (_kg > 0 && !r.nisabReached) ...[
                  const SizedBox(height: 8),
                  Text(
                    context.t('cropNotReached'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.heroSub,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            icon: Icons.grass,
            title: context.t('crops'),
            children: [
              MoneyField(
                label: context.t('harvestKg'),
                initial: 0,
                suffix: kg,
                onChanged: (v) => setState(() => _kg = v),
              ),
              Text(context.t('irrigation'), style: theme.textTheme.titleSmall),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  ChoiceChip(
                    label: Text(context.t('irrRain')),
                    selected: _rate == cropRateRain,
                    onSelected: (_) => setState(() => _rate = cropRateRain),
                  ),
                  ChoiceChip(
                    label: Text(context.t('irrPaid')),
                    selected: _rate == cropRateIrrigated,
                    onSelected: (_) =>
                        setState(() => _rate = cropRateIrrigated),
                  ),
                  ChoiceChip(
                    label: Text(context.t('irrMixed')),
                    selected: _rate == cropRateMixed,
                    onSelected: (_) => setState(() => _rate = cropRateMixed),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            context.t('cropNote'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
