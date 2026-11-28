import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/l10n/strings.dart';
import '../../core/store/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets.dart';
import '../../core/zakat/zakat_engine.dart';

class FitrPage extends ConsumerStatefulWidget {
  const FitrPage({super.key});

  @override
  ConsumerState<FitrPage> createState() => _FitrPageState();
}

class _FitrPageState extends ConsumerState<FitrPage> {
  double _people = 4;
  double _kg = 3;
  double _price = 0;

  @override
  Widget build(BuildContext context) {
    final cur = ref.watch(appProvider.select((s) => s.currency));
    final theme = Theme.of(context);
    final total = zakatAlFitr(
      people: _people.floor(),
      kgPerPerson: _kg,
      pricePerKg: _price,
    );
    return Scaffold(
      appBar: AppBar(title: Text(context.t('fitr'))),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
        children: [
          HeroCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.t('fitrTotal'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: AppColors.heroSub,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  money(total, cur),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: AppColors.goldSoft,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (_price <= 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    context.t('fitrPriceHint'),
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
            icon: Icons.groups_outlined,
            title: context.t('fitr'),
            children: [
              MoneyField(
                label: context.t('people'),
                initial: _people,
                onChanged: (v) => setState(() => _people = v),
              ),
              MoneyField(
                label: context.t('kgPerPerson'),
                initial: _kg,
                suffix: context.t('kg'),
                onChanged: (v) => setState(() => _kg = v),
              ),
              MoneyField(
                label: context.t('pricePerKg'),
                initial: _price,
                suffix: cur,
                onChanged: (v) => setState(() => _price = v),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            context.t('fitrNote'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
