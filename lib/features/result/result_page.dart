import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../paywall/paywall_page.dart';
import '../../core/services/price_estimates.dart';
import '../../core/services/purchase_service.dart';
import '../../core/services/ad_service.dart';
import '../../core/widgets_banner.dart';
import '../../core/format.dart';
import '../../core/l10n/strings.dart';
import '../../core/store/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets.dart';
import '../../core/zakat/zakat_engine.dart';

final _cardKey = GlobalKey();

void _shareFailedNotice(BuildContext context) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(context.t('shareFailed'))));
}

Future<void> _shareImage(BuildContext context) async {
  try {
    final origin = shareOrigin(context);
    final ro = _cardKey.currentContext?.findRenderObject();
    if (ro is! RenderRepaintBoundary) return;
    final img = await ro.toImage(pixelRatio: 3);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return;
    final dir = await Directory.systemTemp.createTemp('zakat');
    final f = File('${dir.path}/zakat-summary.png')
      ..writeAsBytesSync(data.buffer.asUint8List());
    await SharePlus.instance.share(
      ShareParams(files: [XFile(f.path)], sharePositionOrigin: origin),
    );
  } catch (_) {
    _shareFailedNotice(context);
  }
}

Future<void> _sharePdf(BuildContext context) async {
  try {
    final origin = shareOrigin(context);
    if (!PurchaseService.proUnlocked) {
      await openPaywall(context);
      return;
    }
    final ro = _cardKey.currentContext?.findRenderObject();
    if (ro is! RenderRepaintBoundary) return;
    final img = await ro.toImage(pixelRatio: 3);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return;
    // The summary is drawn as an image, so Arabic, Urdu and Bengali keep their
    // correct letter shapes in the PDF.
    final doc = pw.Document(title: 'Zakat');
    final image = pw.MemoryImage(data.buffer.asUint8List());
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (_) => pw.Align(
          alignment: pw.Alignment.topCenter,
          child: pw.Image(image, fit: pw.BoxFit.contain),
        ),
      ),
    );
    final dir = await Directory.systemTemp.createTemp('zakat');
    final f = File('${dir.path}/zakat-summary.pdf')
      ..writeAsBytesSync(await doc.save());
    await SharePlus.instance.share(
      ShareParams(files: [XFile(f.path)], sharePositionOrigin: origin),
    );
  } catch (_) {
    _shareFailedNotice(context);
  }
}

class ResultPage extends ConsumerWidget {
  const ResultPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final app = ref.watch(appProvider);
    final cur = app.currency;
    final effective = withEstimatedPrices(app.input, cur);
    final r = calculateZakat(effective);
    final estimated = usesPriceEstimate(app.input, cur);
    final basisName = context.t(
      app.input.basis == NisabBasis.gold
          ? 'basisGoldShort'
          : 'basisSilverShort',
    );

    final parts = r.parts.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    Widget row(String label, String value, {bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: bold ? FontWeight.w800 : null,
              ),
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(context.t('resultTitle'))),
      bottomNavigationBar: const BannerAdBox(),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
        children: [
          RepaintBoundary(
            key: _cardKey,
            child: Container(
              color: theme.scaffoldBackgroundColor,
              padding: const EdgeInsets.all(12),
              child: HeroCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.t(r.nisabReached ? 'zakatDue' : 'notDueTitle'),
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: AppColors.heroSub,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      money(r.due, cur),
                      style: theme.textTheme.headlineLarge?.copyWith(
                        color: AppColors.goldSoft,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      r.priceMissing
                          ? context.t('priceMissingBody', {'basis': basisName})
                          : r.nisabReached
                          ? context.t('resultNote')
                          : context.t('notDueBody'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.heroSub,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      context.t('appName'),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.goldSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (estimated)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                context.t('resultEstimateNote', {'date': priceEstimateDate}),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  row(context.t('totalAssets'), money(r.totalAssets, cur)),
                  row(context.t('deductions'), '- ${money(r.deductions, cur)}'),
                  const Divider(),
                  row(context.t('netZakatable'), money(r.net, cur), bold: true),
                  row(
                    context.t('nisabBasisValue', {'basis': basisName}),
                    r.priceMissing ? '-' : money(r.nisab, cur),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      context.t('bothNisabs', {
                        'gold': effective.goldPrice > 0
                            ? money(goldNisabGrams * effective.goldPrice, cur)
                            : '-',
                        'silver': effective.silverPrice > 0
                            ? money(
                                silverNisabGrams * effective.silverPrice,
                                cur,
                              )
                            : '-',
                      }),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (parts.isNotEmpty) ...[
            const SizedBox(height: 14),
            SectionCard(
              icon: Icons.pie_chart_outline,
              title: context.t('breakdown'),
              children: [
                for (final e in parts)
                  _BreakdownBar(
                    label: context.t('part_${e.key}'),
                    value: e.value,
                    total: r.totalAssets,
                    currency: cur,
                  ),
              ],
            ),
          ],
          if (r.exemptJewelryGrams > 0) ...[
            const SizedBox(height: 12),
            Text(
              context.t('exemptJewelry', {'g': number(r.exemptJewelryGrams)}),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () {
              ref
                  .read(appProvider.notifier)
                  .addHistory(
                    SavedCalc(
                      date: DateTime.now(),
                      currency: cur,
                      net: r.net,
                      nisab: r.nisab,
                      due: r.due,
                    ),
                  );
              ScaffoldMessenger.of(context)
                ..clearSnackBars()
                ..showSnackBar(SnackBar(content: Text(context.t('savedCalc'))));
              maybeSoftOffer(context).then((shown) {
                if (!shown) AdService.maybeShowInterstitial();
              });
            },
            icon: const Icon(Icons.bookmark_add_outlined),
            label: Text(context.t('saveCalc')),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _shareImage(context),
            icon: const Icon(Icons.image_outlined),
            label: Text(context.t('shareImage')),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _sharePdf(context),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: Text(context.t('pdfSave')),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      await SharePlus.instance.share(
                        ShareParams(
                          sharePositionOrigin: shareOrigin(context),
                          text: context.t('shareText', {
                            'net': money(r.net, cur),
                            'nisab': r.priceMissing ? '-' : money(r.nisab, cur),
                            'due': money(r.due, cur),
                            'app': context.t('appName'),
                          }),
                        ),
                      );
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(context.t('shareFailed'))),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.share_outlined),
                  label: Text(context.t('shareResult')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.go('/tracker'),
                  icon: const Icon(Icons.event_note_outlined),
                  label: Text(context.t('recordPayment')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BreakdownBar extends StatelessWidget {
  const _BreakdownBar({
    required this.label,
    required this.value,
    required this.total,
    required this.currency,
  });
  final String label;
  final double value;
  final double total;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final frac = total <= 0 ? 0.0 : (value / total).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
            Text(
              money(value, currency),
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: frac,
            minHeight: 8,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            color: AppColors.goldDark,
          ),
        ),
      ],
    );
  }
}
