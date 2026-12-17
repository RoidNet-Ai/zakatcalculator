import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../review_prompt.dart';
import '../zakat/zakat_engine.dart';

final prefsProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('override in main');
});

class Payment {
  const Payment({required this.amount, required this.date, this.note = ''});
  final double amount;
  final DateTime date;
  final String note;

  Map<String, dynamic> toJson() => {
    'amount': amount,
    'date': date.toIso8601String(),
    'note': note,
  };

  factory Payment.fromJson(Map<String, dynamic> j) => Payment(
    amount: (j['amount'] as num).toDouble(),
    date: DateTime.parse(j['date'] as String),
    note: j['note'] as String? ?? '',
  );
}

class SavedCalc {
  const SavedCalc({
    required this.date,
    required this.currency,
    required this.net,
    required this.nisab,
    required this.due,
  });
  final DateTime date;
  final String currency;
  final double net;
  final double nisab;
  final double due;

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'currency': currency,
    'net': net,
    'nisab': nisab,
    'due': due,
  };

  factory SavedCalc.fromJson(Map<String, dynamic> j) => SavedCalc(
    date: DateTime.parse(j['date'] as String),
    currency: j['currency'] as String,
    net: (j['net'] as num).toDouble(),
    nisab: (j['nisab'] as num).toDouble(),
    due: (j['due'] as num).toDouble(),
  );
}

class AppState {
  const AppState({
    this.onboarded = false,
    this.langCode = 'system',
    this.themeCode = 'system',
    this.textScale = 1.0,
    this.currency = 'USD',
    this.input = const ZakatInput(),
    this.hawlStart,
    this.payments = const [],
    this.history = const [],
    this.reminders = false,
    this.nastaliq = false,
  });

  final bool onboarded;
  final String langCode; // 'system' or a supported code
  final String themeCode; // 'system' | 'light' | 'dark'
  final double textScale;
  final String currency;
  final ZakatInput input;
  final DateTime? hawlStart;
  final List<Payment> payments;
  final List<SavedCalc> history;
  final bool reminders;
  final bool nastaliq; // Urdu Nastaliq script

  double get totalPaid => payments.fold(0, (a, p) => a + p.amount);

  AppState copyWith({
    bool? onboarded,
    String? langCode,
    String? themeCode,
    double? textScale,
    String? currency,
    ZakatInput? input,
    DateTime? hawlStart,
    List<Payment>? payments,
    List<SavedCalc>? history,
    bool? reminders,
    bool? nastaliq,
  }) => AppState(
    onboarded: onboarded ?? this.onboarded,
    langCode: langCode ?? this.langCode,
    themeCode: themeCode ?? this.themeCode,
    textScale: textScale ?? this.textScale,
    currency: currency ?? this.currency,
    input: input ?? this.input,
    hawlStart: hawlStart ?? this.hawlStart,
    payments: payments ?? this.payments,
    history: history ?? this.history,
    reminders: reminders ?? this.reminders,
    nastaliq: nastaliq ?? this.nastaliq,
  );
}

final appProvider = NotifierProvider<AppStore, AppState>(AppStore.new);

class AppStore extends Notifier<AppState> {
  late SharedPreferences _prefs;

  @override
  AppState build() {
    _prefs = ref.read(prefsProvider);
    return _load();
  }

  AppState _load() {
    ZakatInput input = const ZakatInput();
    final raw = _prefs.getString('input');
    if (raw != null) {
      try {
        input = ZakatInput.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        // Corrupt saved input: start clean instead of crashing on launch.
      }
    }
    List<T> list<T>(String k, T Function(Map<String, dynamic>) f) {
      try {
        return (_prefs.getStringList(k) ?? [])
            .map((e) => f(jsonDecode(e) as Map<String, dynamic>))
            .toList();
      } catch (_) {
        return [];
      }
    }

    final hawl = _prefs.getString('hawlStart');
    return AppState(
      onboarded: _prefs.getBool('onboarded') ?? false,
      langCode: _prefs.getString('langCode') ?? 'system',
      themeCode: _prefs.getString('themeCode') ?? 'system',
      textScale: _prefs.getDouble('textScale') ?? 1.0,
      currency: _prefs.getString('currency') ?? 'USD',
      input: input,
      hawlStart: hawl == null ? null : DateTime.tryParse(hawl),
      payments: list('payments', Payment.fromJson),
      history: list('history', SavedCalc.fromJson),
      reminders: _prefs.getBool('reminders') ?? false,
      nastaliq: _prefs.getBool('nastaliq') ?? false,
    );
  }

  void _set(AppState s) {
    state = s;
  }

  void _saveInput() =>
      _prefs.setString('input', jsonEncode(state.input.toJson()));

  void completeOnboarding() {
    _set(state.copyWith(onboarded: true));
    _prefs.setBool('onboarded', true);
  }

  void setLang(String v) {
    _set(state.copyWith(langCode: v));
    _prefs.setString('langCode', v);
  }

  void setTheme(String v) {
    _set(state.copyWith(themeCode: v));
    _prefs.setString('themeCode', v);
  }

  void setTextScale(double v) {
    _set(state.copyWith(textScale: v));
    _prefs.setDouble('textScale', v);
  }

  void setNastaliq(bool v) {
    _set(state.copyWith(nastaliq: v));
    _prefs.setBool('nastaliq', v);
  }

  void setCurrency(String v) {
    _set(state.copyWith(currency: v));
    _prefs.setString('currency', v);
  }

  void updateInput(ZakatInput Function(ZakatInput) f) {
    _set(state.copyWith(input: f(state.input)));
    _saveInput();
  }

  void setAmount(String key, double v) => updateInput((i) {
    final m = Map<String, double>.from(i.amounts);
    if (v <= 0) {
      m.remove(key);
    } else {
      m[key] = v;
    }
    return i.copyWith(amounts: m);
  });

  void addGold(GoldItem item) =>
      updateInput((i) => i.copyWith(goldItems: [...i.goldItems, item]));

  void updateGold(int index, GoldItem item) => updateInput((i) {
    final l = [...i.goldItems];
    if (index >= 0 && index < l.length) l[index] = item;
    return i.copyWith(goldItems: l);
  });

  void removeGold(int index) => updateInput((i) {
    final l = [...i.goldItems]..removeAt(index);
    return i.copyWith(goldItems: l);
  });

  /// Clears typed amounts and gold items; keeps prices and options.
  void clearAmounts() => updateInput(
    (i) => ZakatInput(
      goldPrice: i.goldPrice,
      silverPrice: i.silverPrice,
      basis: i.basis,
      standard: i.standard,
      countPersonalJewelry: i.countPersonalJewelry,
      schoolCode: i.schoolCode,
    ),
  );

  void setReminders(bool v) {
    _set(state.copyWith(reminders: v));
    _prefs.setBool('reminders', v);
  }

  void setHawl(DateTime d) {
    _set(state.copyWith(hawlStart: d));
    _prefs.setString('hawlStart', d.toIso8601String());
  }

  void addPayment(Payment p) {
    final l = [p, ...state.payments]..sort((a, b) => b.date.compareTo(a.date));
    _set(state.copyWith(payments: l));
    _savePayments();
    ReviewPrompt.afterSuccess();
  }

  void updatePayment(int index, Payment p) {
    final l = [...state.payments];
    if (index < 0 || index >= l.length) return;
    l[index] = p;
    l.sort((a, b) => b.date.compareTo(a.date));
    _set(state.copyWith(payments: l));
    _savePayments();
  }

  void removePayment(int index) {
    final l = [...state.payments]..removeAt(index);
    _set(state.copyWith(payments: l));
    _savePayments();
  }

  void _savePayments() => _prefs.setStringList(
    'payments',
    state.payments.map((e) => jsonEncode(e.toJson())).toList(),
  );

  void addHistory(SavedCalc c) {
    _set(state.copyWith(history: [c, ...state.history]));
    _saveHistory();
  }

  void removeHistory(int index) {
    final l = [...state.history]..removeAt(index);
    _set(state.copyWith(history: l));
    _saveHistory();
  }

  void _saveHistory() => _prefs.setStringList(
    'history',
    state.history.map((e) => jsonEncode(e.toJson())).toList(),
  );
}
