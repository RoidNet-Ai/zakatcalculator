import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/hijri.dart';
import '../../core/reminder_sync.dart';
import '../../core/config/iap_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/services/purchase_service.dart';
import '../paywall/paywall_page.dart';
import '../../core/store/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/ad_service.dart';
import '../../core/widgets.dart';
import '../../core/widgets_banner.dart';
import '../../core/zakat/zakat_engine.dart';

class TrackerPage extends ConsumerStatefulWidget {
  const TrackerPage({super.key});

  @override
  ConsumerState<TrackerPage> createState() => _TrackerPageState();
}

class _TrackerPageState extends ConsumerState<TrackerPage> {
  @override
  void initState() {
    super.initState();
    PurchaseService.historyRewardUntil.addListener(_refresh);
  }

  @override
  void dispose() {
    PurchaseService.historyRewardUntil.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }


  Future<void> _pickDate(BuildContext context, WidgetRef ref) async {
    final now = clock.now();
    final d = await showDatePicker(
      context: context,
      initialDate: ref.read(appProvider).hawlStart ?? now,
      firstDate: DateTime(now.year - 30),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (d == null) return;
    ref.read(appProvider.notifier).setHawl(d);
    if (context.mounted) await syncReminders(context, ref.read(appProvider));
  }

  Future<void> _addPayment(BuildContext context, WidgetRef ref) async {
    final p = await showModalBottomSheet<Payment>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _PaymentSheet(currency: ref.read(appProvider).currency),
    );
    if (p != null) ref.read(appProvider.notifier).addPayment(p);
  }

  Future<void> _editPayment(
    BuildContext context,
    WidgetRef ref,
    int index,
    Payment current,
  ) async {
    final p = await showModalBottomSheet<Payment>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _PaymentSheet(
        currency: ref.read(appProvider).currency,
        initial: current,
      ),
    );
    if (p != null) ref.read(appProvider.notifier).updatePayment(index, p);
  }

  /// Rewarded entry, visible before the free history limit is reached:
  /// watch a short ad, all saved calculations open for 24 hours.
  Future<void> _watchRewarded(BuildContext context) async {
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.t('rewardedTitle')),
        content: Text(ctx.t('rewardedBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.t('rewardedWatch')),
          ),
        ],
      ),
    );
    if (go != true || !context.mounted) return;
    final shown = await AdService.showRewarded(() async {
      await PurchaseService.grantHistoryReward();
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(context.t('rewardedDone'))));
      }
    });
    if (!shown && context.mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(context.t('rewardedFailed'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final app = ref.watch(appProvider);
    final store = ref.read(appProvider.notifier);
    final cur = app.currency;
    final latest = app.history.isEmpty ? null : app.history.first;
    final due = latest?.due ?? 0;
    final remaining = (due - app.totalPaid)
        .clamp(0, double.infinity)
        .toDouble();

    String hawlText() {
      final h = app.hawlStart;
      if (h == null) return '';
      final n = daysUntilHawl(h, clock.now());
      if (n == 0) return context.t('dueToday');
      if (n == 1) return context.t('dayLeft');
      return context.t('daysLeft', {'n': '$n'});
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.t('trackerTitle'))),
      bottomNavigationBar: const BannerAdBox(padBottom: false),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
        children: [
          HeroCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.t('hawlTitle'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: AppColors.heroSub,
                  ),
                ),
                const SizedBox(height: 6),
                if (app.hawlStart == null)
                  Text(
                    context.t('hawlSub'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.heroText,
                    ),
                  )
                else ...[
                  Text(
                    hawlText(),
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: AppColors.goldSoft,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    ymd(nextHawlDate(app.hawlStart!, clock.now())),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.heroSub,
                    ),
                  ),
                  Text(
                    context.t('zakatHijri', {
                      'd': formatHijri(
                        toHijri(nextHawlDate(app.hawlStart!, clock.now())),
                        lang: context.lang,
                      ),
                    }),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.heroSub,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton.tonal(
                  onPressed: () => _pickDate(context, ref),
                  child: Text(
                    context.t(app.hawlStart == null ? 'setDate' : 'changeDate'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: latest == null
                  ? EmptyHint(
                      icon: Icons.calculate_outlined,
                      text: context.t('trackNoCalc'),
                    )
                  : Column(
                      children: [
                        _Line(context.t('thisYear'), money(due, cur)),
                        _Line(
                          context.t('paidSoFar'),
                          money(app.totalPaid, cur),
                        ),
                        const Divider(),
                        _Line(
                          context.t('remaining'),
                          money(remaining, cur),
                          bold: true,
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            icon: Icons.volunteer_activism_outlined,
            title: context.t('payments'),
            trailing: TextButton.icon(
              onPressed: () => _addPayment(context, ref),
              icon: const Icon(Icons.add, size: 18),
              label: Text(context.t('addPayment')),
            ),
            children: [
              if (app.payments.isEmpty)
                EmptyHint(
                  icon: Icons.volunteer_activism_outlined,
                  text: context.t('noPayments'),
                ),
              for (var i = 0; i < app.payments.length; i++)
                _PaymentTile(
                  payment: app.payments[i],
                  currency: cur,
                  onEdit: () => _editPayment(context, ref, i, app.payments[i]),
                  onDelete: () async {
                    if (await confirmDelete(
                      context,
                      money(app.payments[i].amount, cur),
                    )) {
                      store.removePayment(i);
                    }
                  },
                ),
            ],
          ),
          SectionCard(
            icon: Icons.history,
            title: context.t('history'),
            children: [
              if (app.history.isEmpty)
                EmptyHint(icon: Icons.history, text: context.t('noHistory')),
              for (
                var i = 0;
                i <
                    (PurchaseService.historyUnlocked
                        ? app.history.length
                        : app.history.length.clamp(
                            0,
                            IAPConfig.freeHistoryLimit,
                          ));
                i++
              )
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(ymd(app.history[i].date)),
                  subtitle: Text(
                    '${context.t('netWealth')}: ${money(app.history[i].net, app.history[i].currency)}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        context.t('zakatDueShort', {
                          'v': money(
                            app.history[i].due,
                            app.history[i].currency,
                          ),
                        }),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      TextButton(
                        onPressed: () async {
                          if (await confirmDelete(
                            context,
                            ymd(app.history[i].date),
                          )) {
                            store.removeHistory(i);
                          }
                        },
                        child: Text(context.t('delete')),
                      ),
                    ],
                  ),
                ),
              if (!PurchaseService.historyUnlocked)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.ondemand_video_outlined),
                  title: Text(context.t('rewardedTitle')),
                  subtitle: Text(context.t('rewardedBody')),
                  onTap: () => _watchRewarded(context),
                ),
              if (!PurchaseService.historyUnlocked &&
                  app.history.length > IAPConfig.freeHistoryLimit)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.lock_outline),
                  title: Text(
                    context.t('historyLocked', {
                      'n': '${IAPConfig.freeHistoryLimit}',
                    }),
                  ),
                  onTap: () => openPaywall(context),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value, {this.bold = false});
  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(fontWeight: bold ? FontWeight.w800 : FontWeight.w600);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({
    required this.payment,
    required this.currency,
    required this.onEdit,
    required this.onDelete,
  });
  final Payment payment;
  final String currency;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.check_circle, color: AppColors.success),
      title: Text(
        money(payment.amount, currency),
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        payment.note.isEmpty
            ? ymd(payment.date)
            : '${ymd(payment.date)}  ·  ${payment.note}',
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(onPressed: onEdit, child: Text(context.t('edit'))),
          TextButton(onPressed: onDelete, child: Text(context.t('delete'))),
        ],
      ),
    );
  }
}

class _PaymentSheet extends StatefulWidget {
  const _PaymentSheet({required this.currency, this.initial});
  final String currency;
  final Payment? initial;

  @override
  State<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<_PaymentSheet> {
  late double _amount = widget.initial?.amount ?? 0;
  late String _note = widget.initial?.note ?? '';
  late DateTime _date = widget.initial?.date ?? clock.now();

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(20, 4, 20, 20 + inset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MoneyField(
            label: context.t('amount'),
            initial: _amount,
            suffix: widget.currency,
            onChanged: (v) => setState(() => _amount = v),
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: _note,
            decoration: InputDecoration(labelText: context.t('note')),
            onChanged: (v) => _note = v.trim(),
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_today_outlined),
            title: Text('${context.t('date')}: ${ymd(_date)}'),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(2000),
                lastDate: clock.now().add(const Duration(days: 1)),
              );
              if (d != null) setState(() => _date = d);
            },
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                if (_amount <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(context.t('invalidAmount'))),
                  );
                  return;
                }
                Navigator.pop(
                  context,
                  Payment(amount: _amount, date: _date, note: _note),
                );
              },
              child: Text(context.t('save')),
            ),
          ),
        ],
      ),
    );
  }
}
