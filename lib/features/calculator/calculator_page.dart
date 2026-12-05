import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/format.dart';
import '../../core/l10n/strings.dart';
import '../../core/services/purchase_service.dart';
import '../paywall/paywall_page.dart';

import '../../core/services/app_update_service.dart';
import '../../core/services/price_service.dart';
import '../../core/store/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets.dart';
import '../../core/zakat/zakat_engine.dart';

class CalculatorPage extends ConsumerStatefulWidget {
  const CalculatorPage({super.key});

  @override
  ConsumerState<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends ConsumerState<CalculatorPage> {
  // Bumped on "clear" so every field rebuilds with an empty controller.
  int _gen = 0;

  // Current wizard step (0 = intro).
  int _step = 0;

  @override
  void initState() {
    super.initState();
    // Remote update check once the home screen is mounted (not on splash).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppUpdateService.instance.checkForUpdates(context);
    });
  }

  Future<void> _confirmClear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(ctx.t('clearConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.t('clear')),
          ),
        ],
      ),
    );
    if (ok == true) {
      ref.read(appProvider.notifier).clearAmounts();
      setState(() => _gen++);
    }
  }

  Future<void> _addGold() async {
    final item = await showModalBottomSheet<GoldItem>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _GoldSheet(),
    );
    if (item != null) ref.read(appProvider.notifier).addGold(item);
  }

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    final store = ref.read(appProvider.notifier);
    final input = app.input;
    final cur = app.currency;
    final result = calculateZakat(input);

    Widget amount(String key, String label) => MoneyField(
      key: ValueKey('f_${key}_$_gen'),
      label: context.t(label),
      initial: input.amount(key),
      suffix: cur,
      onChanged: (v) => store.setAmount(key, v),
    );

    // Steps: intro, cash, gold and silver, prices, investments, owed, debts.
    const lastStep = 6;

    Widget stepBody() {
      switch (_step) {
        case 0:
          return const _WizardIntro();
        case 1:
          return SectionCard(
            icon: Icons.payments_outlined,
            title: context.t('secCash'),
            children: [amount('cash', 'cash'), amount('bank', 'bank')],
          );
        case 2:
          return SectionCard(
            icon: Icons.diamond_outlined,
            title: context.t('secGold'),
            trailing: TextButton.icon(
              onPressed: _addGold,
              icon: const Icon(Icons.add, size: 18),
              label: Text(context.t('addGold')),
            ),
            children: [
              if (input.goldItems.isEmpty)
                EmptyHint(
                  icon: Icons.diamond_outlined,
                  text: context.t('goldEmpty'),
                ),
              for (var i = 0; i < input.goldItems.length; i++)
                _GoldTile(
                  item: input.goldItems[i],
                  onDelete: () => store.removeGold(i),
                ),
              MoneyField(
                key: ValueKey('f_sg_$_gen'),
                label: context.t('silverGrams'),
                initial: input.silverGrams,
                suffix: 'g',
                onChanged: (v) =>
                    store.updateInput((i) => i.copyWith(silverGrams: v)),
              ),
            ],
          );
        case 3:
          return SectionCard(
            icon: Icons.sell_outlined,
            title: context.t('pricesTitle'),
            children: [
              Text(
                context.t('pricesHint', {'cur': cur}),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              MoneyField(
                key: ValueKey('f_gp_$_gen'),
                label: context.t('goldPrice'),
                initial: input.goldPrice,
                suffix: context.t('perGram', {'cur': cur}),
                onChanged: (v) =>
                    store.updateInput((i) => i.copyWith(goldPrice: v)),
              ),
              MoneyField(
                key: ValueKey('f_sp_$_gen'),
                label: context.t('silverPrice'),
                initial: input.silverPrice,
                suffix: context.t('perGram', {'cur': cur}),
                onChanged: (v) =>
                    store.updateInput((i) => i.copyWith(silverPrice: v)),
              ),
              _LivePrices(
                key: ValueKey('lp_$cur'),
                onApply: (q) {
                  store.updateInput(
                    (i) => i.copyWith(
                      goldPrice: double.parse(q.goldGram.toStringAsFixed(2)),
                      silverPrice: double.parse(
                        q.silverGram.toStringAsFixed(2),
                      ),
                    ),
                  );
                  setState(() => _gen++);
                },
              ),
              Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.open_in_new, size: 16),
                    label: Text(context.t('lookupGold')),
                    onPressed: () => launchUrl(
                      Uri.parse(AppConfig.goldPriceUrl),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.open_in_new, size: 16),
                    label: Text(context.t('lookupSilver')),
                    onPressed: () => launchUrl(
                      Uri.parse(AppConfig.silverPriceUrl),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
                ],
              ),
            ],
          );
        case 4:
          return SectionCard(
            icon: Icons.trending_up,
            title: context.t('secInvest'),
            children: [
              amount('investments', 'investments'),
              amount('inventory', 'inventory'),
              amount('crypto', 'crypto'),
              amount('other', 'other'),
            ],
          );
        case 5:
          return SectionCard(
            icon: Icons.handshake_outlined,
            title: context.t('secOwed'),
            children: [amount('receivables', 'receivables')],
          );
        default:
          return Column(
            children: [
              SectionCard(
                icon: Icons.remove_circle_outline,
                title: context.t('secDebts'),
                children: [amount('debts', 'debts'), amount('bills', 'bills')],
              ),
              const SizedBox(height: 14),
              _Summary(result: result, currency: cur),
            ],
          );
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('calcTitle')),
        actions: [
          IconButton(
            tooltip: context.t('clearAll'),
            onPressed: _confirmClear,
            icon: const Icon(Icons.restart_alt),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_step > 0)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: LinearProgressIndicator(
                      value: _step / lastStep,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    context.t('wizStep', {'i': '$_step', 'n': '$lastStep'}),
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ],
              ),
            ),
          Expanded(
            child: ListView(
              key: ValueKey(_step),
              padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 16),
              children: [stepBody()],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 12),
              child: Row(
                children: [
                  if (_step > 0)
                    OutlinedButton(
                      onPressed: () => setState(() => _step--),
                      child: Text(context.t('wizBack')),
                    ),
                  const Spacer(),
                  if (_step == 0)
                    FilledButton(
                      onPressed: () => setState(() => _step = 1),
                      child: Text(context.t('wizStart')),
                    )
                  else if (_step < lastStep)
                    FilledButton(
                      onPressed: () => setState(() => _step++),
                      child: Text(context.t('wizNext')),
                    )
                  else
                    FilledButton.icon(
                      onPressed: () => context.push('/result'),
                      icon: const Icon(Icons.fact_check_outlined),
                      label: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(context.t('seeResult')),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WizardIntro extends StatelessWidget {
  const _WizardIntro();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 32),
        Icon(
          Icons.calculate_outlined,
          size: 56,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(height: 16),
        Text(context.t('wizIntro'), style: theme.textTheme.bodyLarge),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.result, required this.currency});
  final ZakatResult result;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final String status;
    final bool good;
    if (result.priceMissing) {
      status = context.t('pricesNeeded');
      good = false;
    } else if (result.nisabReached) {
      status = context.t('aboveNisab');
      good = true;
    } else {
      status = context.t('belowNisab');
      good = false;
    }
    return HeroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.t('liveDue'),
            style: theme.textTheme.labelLarge?.copyWith(
              color: AppColors.heroSub,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            money(result.due, currency),
            style: theme.textTheme.headlineMedium?.copyWith(
              color: AppColors.goldSoft,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          StatusChip(text: status, good: good),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _Mini(
                  label: context.t('netWealth'),
                  value: money(result.net, currency),
                ),
              ),
              Expanded(
                child: _Mini(
                  label: context.t('nisabLabel'),
                  value: result.priceMissing
                      ? '-'
                      : money(result.nisab, currency),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(color: AppColors.heroSub),
        ),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            color: AppColors.heroText,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _GoldTile extends StatelessWidget {
  const _GoldTile({required this.item, required this.onDelete});
  final GoldItem item;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.only(start: 14, end: 4),
      decoration: BoxDecoration(
        color: AppColors.goldTint(theme.brightness),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.circle, color: AppColors.gold, size: 14),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.t('goldItemTitle', {
                    'g': number(item.grams),
                    'k': '${item.karat}',
                  }),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  context.t(
                    item.personalUse ? 'personalJewelry' : 'investmentGold',
                  ),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }
}

class _GoldSheet extends StatefulWidget {
  const _GoldSheet();

  @override
  State<_GoldSheet> createState() => _GoldSheetState();
}

class _GoldSheetState extends State<_GoldSheet> {
  double _grams = 0;
  int _karat = 21;
  bool _personal = true;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(20, 4, 20, 20 + inset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MoneyField(
            label: context.t('grams'),
            initial: 0,
            suffix: 'g',
            onChanged: (v) => setState(() => _grams = v),
          ),
          const SizedBox(height: 14),
          Text(
            context.t('karat'),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final k in const [24, 22, 21, 18, 14])
                ChoiceChip(
                  label: Text(context.t('karatValue', {'k': '$k'})),
                  selected: _karat == k,
                  onSelected: (_) => setState(() => _karat = k),
                ),
            ],
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(context.t('personalJewelry')),
            subtitle: Text(context.t('personalJewelrySub')),
            value: _personal,
            onChanged: (v) => setState(() => _personal = v),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () {
              if (_grams <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(context.t('invalidAmount'))),
                );
                return;
              }
              Navigator.pop(
                context,
                GoldItem(grams: _grams, karat: _karat, personalUse: _personal),
              );
            },
            child: Text(context.t('add')),
          ),
        ],
      ),
    );
  }
}

class _LivePrices extends ConsumerStatefulWidget {
  const _LivePrices({super.key, required this.onApply});
  final void Function(PriceQuote) onApply;

  @override
  ConsumerState<_LivePrices> createState() => _LivePricesState();
}

class _LivePricesState extends ConsumerState<_LivePrices> {
  PriceQuote? _quote;
  bool _loading = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    final cur = ref.read(appProvider).currency;
    _quote = cachedQuote(ref.read(prefsProvider), cur);
  }

  Future<void> _fetch() async {
    // Live prices are a Pro feature. Typing prices by hand stays free.
    if (!PurchaseService.proUnlocked) {
      await openPaywall(context);
      if (!mounted || !PurchaseService.proUnlocked) return;
    }
    setState(() {
      _loading = true;
      _failed = false;
    });
    final cur = ref.read(appProvider).currency;
    final q = await fetchQuote(ref.read(prefsProvider), cur);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (q != null) {
        _quote = q;
      } else {
        _failed = true;
      }
    });
    if (q != null) widget.onApply(q);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final q = _quote;
    String? line;
    if (_failed) {
      line = q == null
          ? context.t('pricesFailed')
          : context.t('pricesOffline', {'date': quoteDate(q.time)});
    } else if (q != null) {
      line = context.t('pricesUpdated', {'date': quoteDate(q.time)});
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.tonalIcon(
                onPressed: _loading ? null : _fetch,
                icon: _loading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh, size: 18),
                label: Text(context.t('pricesFetch')),
              ),
              if (q != null && !_loading)
                TextButton(
                  onPressed: () => widget.onApply(q),
                  child: Text(context.t('pricesUseLast')),
                ),
            ],
          ),
          if (line != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                line,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: _failed
                      ? theme.colorScheme.error
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          Text(
            context.t('pricesSource'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          InkWell(
            onTap: () => launchUrl(
              Uri.parse('https://www.exchangerate-api.com'),
              mode: LaunchMode.externalApplication,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Rates By Exchange Rate API',
                textDirection: TextDirection.ltr,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.primary,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
