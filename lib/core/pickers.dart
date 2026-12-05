import 'package:shared_preferences/shared_preferences.dart';
import 'services/purchase_service.dart';
import '../features/paywall/paywall_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n/strings.dart';
import 'store/app_store.dart';
import 'zakat/currencies.dart';

/// Currency dropdown bound to app state.
class CurrencyPicker extends ConsumerWidget {
  const CurrencyPicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cur = ref.watch(appProvider.select((s) => s.currency));
    return DropdownButtonFormField<String>(
      initialValue: cur,
      isExpanded: true,
      decoration: InputDecoration(labelText: context.t('currency')),
      items: [
        for (final c in currencies)
          DropdownMenuItem(
            value: c.code,
            child: Text('${c.code}  ${context.isAr ? c.ar : c.en}'),
          ),
      ],
      onChanged: (v) async {
        if (v == null || v == cur) return;
        // The first currency change is free. Switching again is Pro.
        final prefs = await SharedPreferences.getInstance();
        final used = prefs.getBool('currency_change_used') ?? false;
        if (used && !PurchaseService.proUnlocked) {
          if (!context.mounted) return;
          await openPaywall(context);
          if (!context.mounted || !PurchaseService.proUnlocked) return;
        }
        await prefs.setBool('currency_change_used', true);
        ref.read(appProvider.notifier).setCurrency(v);
      },
    );
  }
}

/// Language dropdown (native names) bound to app state.
class LanguagePicker extends ConsumerWidget {
  const LanguagePicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DropdownButtonFormField<String>(
      initialValue: context.lang,
      isExpanded: true,
      decoration: InputDecoration(labelText: context.t('language')),
      items: [
        for (final c in supportedLangCodes)
          DropdownMenuItem(value: c, child: Text(langNativeNames[c]!)),
      ],
      onChanged: (v) {
        if (v != null) ref.read(appProvider.notifier).setLang(v);
      },
    );
  }
}
