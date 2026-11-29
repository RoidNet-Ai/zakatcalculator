import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/l10n/strings.dart';
import '../../core/store/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets.dart';
import '../../core/zakat/zakat_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Zakat on shares and funds. Two common cases: shares bought to resell
/// (treated like trade goods) and long-term holdings (scholarly opinions
/// differ; shown figure is the cautious maximum). Labeled indicative.
class SharesPage extends ConsumerStatefulWidget {
  const SharesPage({super.key});

  @override
  ConsumerState<SharesPage> createState() => _SharesPageState();
}

class _SharesPageState extends ConsumerState<SharesPage> {
  double _value = 0;
  bool _trading = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final app = ref.watch(appProvider);
    final due = zakatOnShares(_value);
    return Scaffold(
      appBar: AppBar(title: Text(context.t('shTitle'))),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
        children: [
          HeroCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.t('shDue'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: AppColors.heroSub,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  money(due, app.currency),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: AppColors.goldSoft,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            icon: Icons.trending_up,
            title: context.t('shTitle'),
            children: [
              MoneyField(
                label: context.t('shValue'),
                initial: 0,
                suffix: app.currency,
                onChanged: (v) => setState(() => _value = v),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  ChoiceChip(
                    label: Text(context.t('shTrading')),
                    selected: _trading,
                    onSelected: (_) => setState(() => _trading = true),
                  ),
                  ChoiceChip(
                    label: Text(context.t('shLong')),
                    selected: !_trading,
                    onSelected: (_) => setState(() => _trading = false),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          SectionCard(
            icon: Icons.info_outline,
            title: context.t('disclaimer'),
            children: [
              Text(context.t('shNote')),
            ],
          ),
        ],
      ),
    );
  }
}
