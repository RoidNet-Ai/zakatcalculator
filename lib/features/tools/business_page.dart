import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/l10n/strings.dart';
import '../../core/store/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets.dart';
import '../../core/zakat/zakat_engine.dart';

/// Zakat on trade goods and business assets: current assets at market value,
/// minus short-term liabilities, times the owners' share, at 2.5%.
class BusinessPage extends ConsumerStatefulWidget {
  const BusinessPage({super.key});

  @override
  ConsumerState<BusinessPage> createState() => _BusinessPageState();
}

class _BusinessPageState extends ConsumerState<BusinessPage> {
  double _cash = 0, _stock = 0, _recv = 0, _other = 0, _pay = 0;
  double _share = 100;

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    final cur = app.currency;
    final theme = Theme.of(context);
    final assets = _cash + _stock + _recv + _other;
    final net = (assets - _pay).clamp(0, double.infinity).toDouble();
    final mine = net * (_share.clamp(0, 100)) / 100;
    final i = app.input;
    final unit = i.basis == NisabBasis.gold ? i.goldPrice : i.silverPrice;
    final grams = i.basis == NisabBasis.gold
        ? goldNisabGrams
        : silverNisabGrams;
    final missing = unit <= 0;
    final nisab = missing ? 0.0 : unit * grams;
    final reached = !missing && mine >= nisab;
    final due = reached ? mine * zakatRate : 0.0;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('bizTitle'))),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
        children: [
          HeroCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.t('bizDue'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: AppColors.heroSub,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  money(due, cur),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: AppColors.goldSoft,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  missing
                      ? context.t('bizPriceNeeded')
                      : reached
                      ? context.t('bizNet', {'v': money(mine, cur)})
                      : context.t('bizBelow', {'v': money(nisab, cur)}),
                  style: const TextStyle(color: AppColors.heroSub),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            icon: Icons.storefront_outlined,
            title: context.t('bizAssets'),
            children: [
              MoneyField(
                label: context.t('bizCash'),
                initial: _cash,
                suffix: cur,
                onChanged: (v) => setState(() => _cash = v),
              ),
              MoneyField(
                label: context.t('bizStock'),
                initial: _stock,
                suffix: cur,
                helper: context.t('bizStockHint'),
                onChanged: (v) => setState(() => _stock = v),
              ),
              MoneyField(
                label: context.t('bizRecv'),
                initial: _recv,
                suffix: cur,
                helper: context.t('bizRecvHint'),
                onChanged: (v) => setState(() => _recv = v),
              ),
              MoneyField(
                label: context.t('bizOther'),
                initial: _other,
                suffix: cur,
                onChanged: (v) => setState(() => _other = v),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SectionCard(
            icon: Icons.remove_circle_outline,
            title: context.t('bizLiab'),
            children: [
              MoneyField(
                label: context.t('bizPay'),
                initial: _pay,
                suffix: cur,
                helper: context.t('bizPayHint'),
                onChanged: (v) => setState(() => _pay = v),
              ),
              MoneyField(
                label: context.t('bizShare'),
                initial: _share,
                suffix: '%',
                onChanged: (v) => setState(() => _share = v),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            context.t('bizNote'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
