import 'package:clock/clock.dart';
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
import '../../core/widgets_banner.dart';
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

  Future<void> _editGold(int index, GoldItem current) async {
    final item = await showModalBottomSheet<GoldItem>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _GoldSheet(initial: current),
    );
    if (item != null) ref.read(appProvider.notifier).updateGold(index, item);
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

    // Steps: intro, prices (mandatory, gated), cash, gold and silver,
    // investments, owed, debts.
    const lastStep = 6;

    // The prices step is mandatory: the nisab basis price must be entered
    // before the wizard can move on (user requirement).
    final basisGold = input.basis == NisabBasis.gold;
    final basisPriceEntered =
        (basisGold ? input.goldPrice : input.silverPrice) > 0;
    final pricesGateOpen = _step != 1 || basisPriceEntered;

    Widget stepBody() {
      switch (_step) {
        case 0:
          return _WizardIntro(
            app: app,
            result: result,
            currency: cur,
            onNisabTap: () => setState(() => _step = 1),
          );
        case 1:
          return SectionCard(
            icon: Icons.sell_outlined,
            title: context.t('pricesTitle'),
            children: [
              Text(
                context.t('pricesHint', {'cur': cur}),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (!basisPriceEntered)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    context.t('pricesRequired', {
                      'basis': context.t(
                        basisGold ? 'basisGoldShort' : 'basisSilverShort',
                      ),
                    }),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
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
        case 2:
          return SectionCard(
            icon: Icons.payments_outlined,
            title: context.t('secCash'),
            children: [amount('cash', 'cash'), amount('bank', 'bank')],
          );
        case 3:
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
                  onEdit: () => _editGold(i, input.goldItems[i]),
                  onDelete: () async {
                    final name = context.t('goldItemTitle', {
                      'g': number(input.goldItems[i].grams),
                      'k': '${input.goldItems[i].karat}',
                    });
                    if (await confirmDelete(context, name)) {
                      store.removeGold(i);
                    }
                  },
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
                icon: Icons.account_balance_wallet_outlined,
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
      bottomNavigationBar: const BannerAdBox(padBottom: false),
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
                    // The jar fills with coins as the entered wealth (or the
                    // wizard step, before prices are known) grows.
                    child: SizedBox(
                      height: 56,
                      child: CustomPaint(
                        painter: _CoinJarPainter(
                          fill: result.priceMissing
                              ? _step / lastStep
                              : (result.nisab <= 0
                                    ? _step / lastStep
                                    : (result.net / result.nisab).clamp(
                                        _step / lastStep * 0.25,
                                        1.0,
                                      )),
                          color: AppColors.gold,
                          track: AppColors.goldDark,
                          line: Theme.of(context).colorScheme.outlineVariant,
                        ),
                      ),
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
                      onPressed: pricesGateOpen
                          ? () => setState(() => _step++)
                          : null,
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
  const _WizardIntro({
    required this.app,
    required this.result,
    required this.currency,
    required this.onNisabTap,
  });
  final AppState app;
  final ZakatResult result;
  final String currency;
  final VoidCallback onNisabTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hawl = app.hawlStart;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        HeroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.t('howMuch'),
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: AppColors.heroText,
                  fontFamily: 'Amiri',
                  fontFamilyFallback: const ['Cairo', 'Almarai', 'NotoSansBengali', 'NotoSans'],
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.t('wizIntro'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.heroSub,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _NisabBar(result: result, currency: currency, onTap: onNisabTap),
        const SizedBox(height: 12),
        _HawlTimeline(hawlStart: hawl),
      ],
    );
  }
}

/// Nisab status bar: how far the current net wealth is from the nisab.
class _NisabBar extends StatelessWidget {
  const _NisabBar({
    required this.result,
    required this.currency,
    required this.onTap,
  });
  final ZakatResult result;
  final String currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final missing = result.priceMissing || result.nisab <= 0;
    final frac = missing ? 0.0 : (result.net / result.nisab).clamp(0.0, 1.0);
    final reached = result.nisabReached;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.t('nisabLabel'),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      missing
                          ? context.t('pricesNeeded')
                          : reached
                          ? context.t('aboveNisab')
                          : '${money(result.net, currency)} / '
                                '${money(result.nisab, currency)}',
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.edit_outlined,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: frac,
                  minHeight: 8,
                  backgroundColor: AppColors.chipNeutral,
                  valueColor: AlwaysStoppedAnimation(
                    reached ? AppColors.gold : AppColors.seed,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hawl timeline: progress through the lunar year since the hawl start.
class _HawlTimeline extends StatelessWidget {
  const _HawlTimeline({required this.hawlStart});
  final DateTime? hawlStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final h = hawlStart;
    const lunarYear = 354;
    final left = h == null ? lunarYear : daysUntilHawl(h, clock.now());
    final elapsed = (lunarYear - left).clamp(0, lunarYear);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.nights_stay_outlined,
                  size: 18,
                  color: AppColors.goldDark,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.t('hawlTitle'),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (h != null)
                  Flexible(
                    child: Text(
                      context.t('daysLeft', {'n': '$left'}),
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (h == null)
              Text(
                context.t('hawlSub'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            else
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: elapsed / lunarYear,
                  minHeight: 8,
                  backgroundColor: AppColors.chipNeutral,
                  valueColor: const AlwaysStoppedAnimation(AppColors.goldDark),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A jar that fills with gold coins as [fill] goes from 0 to 1.
class _CoinJarPainter extends CustomPainter {
  const _CoinJarPainter({
    required this.fill,
    required this.color,
    required this.track,
    required this.line,
  });
  final double fill;
  final Color color;
  final Color track;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final jar = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(14),
    );
    canvas.drawRRect(
      jar,
      Paint()
        ..color = line.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    if (fill <= 0) return;
    final inner = jar.deflate(4);
    canvas.save();
    canvas.clipRRect(inner);
    final r = inner.height / 3.4;
    const maxCoins = 12;
    final coins = (fill * maxCoins).round().clamp(1, maxCoins);
    final paint = Paint()..color = color;
    final stroke = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var i = 0; i < coins; i++) {
      final col = i % 6;
      final row = i ~/ 6;
      final x =
          inner.left +
          inner.width * (col + 0.5) / 6 +
          (row.isOdd ? inner.width / 14 : 0);
      final y = inner.bottom - r - row * r * 1.1;
      final c = Offset(x, y);
      canvas.drawCircle(c, r, paint);
      canvas.drawCircle(c, r, stroke);
      canvas.drawCircle(c, r * 0.55, stroke);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CoinJarPainter old) =>
      old.fill != fill || old.color != color || old.track != track;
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
  const _GoldTile({
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });
  final GoldItem item;
  final VoidCallback onEdit;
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
          TextButton(onPressed: onEdit, child: Text(context.t('edit'))),
          TextButton(onPressed: onDelete, child: Text(context.t('delete'))),
        ],
      ),
    );
  }
}

class _GoldSheet extends StatefulWidget {
  const _GoldSheet({this.initial});
  final GoldItem? initial;

  @override
  State<_GoldSheet> createState() => _GoldSheetState();
}

class _GoldSheetState extends State<_GoldSheet> {
  late double _grams = widget.initial?.grams ?? 0;
  late int _karat = widget.initial?.karat ?? 21;
  late bool _personal = widget.initial?.personalUse ?? true;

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
            initial: _grams,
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
            child: Text(context.t(widget.initial == null ? 'add' : 'save')),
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
