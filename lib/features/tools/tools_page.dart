import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/widgets_banner.dart';
import '../../core/widgets_native.dart';
import '../../core/hijri.dart';
import '../../core/l10n/strings.dart';
import '../../core/store/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets.dart';
import '../../core/zakat/zakat_engine.dart';

class ToolsPage extends ConsumerWidget {
  const ToolsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final app = ref.watch(appProvider);
    final i = app.input;

    Widget tile(IconData icon, String title, String sub, String route) => Card(
      child: ListTile(
        contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 8, 12, 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: theme.colorScheme.onPrimaryContainer),
        ),
        title: Text(
          context.t(title),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(context.t(sub)),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push(route),
      ),
    );

    // Basis names are sentence-case in the strings (used mid-sentence
    // elsewhere); capitalize the first letter for this standalone label.
    String cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

    Widget nisabRow(String label, double grams, double price) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$label  (${number(grams)} g)',
              style: const TextStyle(color: AppColors.heroSub),
            ),
          ),
          Text(
            price > 0 ? money(grams * price, app.currency) : '-',
            style: const TextStyle(
              color: AppColors.heroText,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(context.t('toolsTitle'))),
      bottomNavigationBar: const BannerAdBox(padBottom: false),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
        children: [
          HeroCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.t('nisabCard'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppColors.goldSoft,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  context.t('nisabCardSub'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.heroSub,
                  ),
                ),
                const SizedBox(height: 10),
                nisabRow(
                  cap(context.t('basisSilverShort')),
                  nisabGrams(NisabBasis.silver, i.standard),
                  i.silverPrice,
                ),
                nisabRow(
                  cap(context.t('basisGoldShort')),
                  nisabGrams(NisabBasis.gold, i.standard),
                  i.goldPrice,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              leading: const Icon(Icons.calendar_month_outlined),
              title: Text(
                formatHijri(toHijri(clock.now()), lang: context.lang),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '${context.t('hijriToday')}  ·  ${ramadanLine(context)}',
              ),
            ),
          ),
          const SizedBox(height: 4),
          tile(Icons.nightlight_outlined, 'fitr', 'fitrSub', '/fitr'),
          const SizedBox(height: 10),
          tile(Icons.storefront_outlined, 'bizTitle', 'bizSub', '/business'),
          const SizedBox(height: 10),
          tile(Icons.grass, 'crops', 'cropsSub', '/crops'),
          const NativeAdCard(),
          const SizedBox(height: 10),
          tile(Icons.trending_up, 'shTitle', 'shSub', '/shares'),
          const SizedBox(height: 10),
          tile(
            Icons.volunteer_activism_outlined,
            'distTitle',
            'distSub',
            '/distribution',
          ),
          const SizedBox(height: 10),
          tile(Icons.menu_book_outlined, 'learn', 'learnSub', '/learn'),
          const SizedBox(height: 14),
          SectionCard(
            icon: Icons.bookmark_border,
            title: context.t('quickRef'),
            children: [
              for (final k in const ['qrRate', 'qrHawl', 'qrCrop', 'qrFitr'])
                Row(
                  children: [
                    Expanded(child: Text(context.t(k))),
                    Text(
                      context.t('${k}V'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

String ramadanLine(BuildContext context) {
  final n = daysUntilRamadan(clock.now());
  return n == 0
      ? context.t('ramadanToday')
      : context.t('ramadanIn', {'n': '$n'});
}
