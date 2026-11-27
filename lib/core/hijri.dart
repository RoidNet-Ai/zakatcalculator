/// Tabular (arithmetical) Islamic calendar. It can differ by a day from the
/// moon-sighting calendar, so the UI labels it as approximate.
class HijriDate {
  const HijriDate(this.year, this.month, this.day);
  final int year;
  final int month; // 1..12
  final int day;
}

const hijriMonthsEn = [
  'Muharram',
  'Safar',
  "Rabi' al-Awwal",
  "Rabi' al-Thani",
  'Jumada al-Awwal',
  'Jumada al-Thani',
  'Rajab',
  "Sha'ban",
  'Ramadan',
  'Shawwal',
  "Dhu al-Qi'dah",
  'Dhu al-Hijjah',
];

const hijriMonthsAr = [
  'محرم',
  'صفر',
  'ربيع الأول',
  'ربيع الآخر',
  'جمادى الأولى',
  'جمادى الآخرة',
  'رجب',
  'شعبان',
  'رمضان',
  'شوال',
  'ذو القعدة',
  'ذو الحجة',
];

HijriDate toHijri(DateTime date) {
  final jd =
      DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
          86400000 +
      2440588;
  var l = jd - 1948440 + 10632;
  final n = (l - 1) ~/ 10631;
  l = l - 10631 * n + 354;
  final j =
      ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) +
      (l ~/ 5670) * ((43 * l) ~/ 15238);
  l =
      l -
      ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
      (j ~/ 16) * ((15238 * j) ~/ 43) +
      29;
  final m = (24 * l) ~/ 709;
  final d = l - (709 * m) ~/ 24;
  final y = 30 * n + j - 30;
  return HijriDate(y, m, d);
}

String formatHijri(HijriDate h, {required bool ar}) {
  final name = (ar ? hijriMonthsAr : hijriMonthsEn)[h.month - 1];
  return ar ? '${h.day} $name ${h.year} هـ' : '${h.day} $name ${h.year} AH';
}

/// Whole days from [from] until the next 1 Ramadan (0 = today is 1 Ramadan).
int daysUntilRamadan(DateTime from) {
  final start = DateTime(from.year, from.month, from.day);
  for (var i = 0; i <= 360; i++) {
    final h = toHijri(start.add(Duration(days: i)));
    if (h.month == 9 && h.day == 1) return i;
  }
  return 0;
}
