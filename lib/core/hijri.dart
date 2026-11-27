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

const hijriMonthsByLang = <String, List<String>>{
  'en': hijriMonthsEn,
  'ar': hijriMonthsAr,
  'tr': [
    'Muharrem',
    'Safer',
    'Rebiülevvel',
    'Rebiülahir',
    'Cemaziyelevvel',
    'Cemaziyelahir',
    'Recep',
    'Şaban',
    'Ramazan',
    'Şevval',
    'Zilkade',
    'Zilhicce',
  ],
  'ur': [
    'محرم',
    'صفر',
    'ربیع الاول',
    'ربیع الثانی',
    'جمادی الاول',
    'جمادی الثانی',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذوالقعدہ',
    'ذوالحجہ',
  ],
  'id': [
    'Muharram',
    'Safar',
    'Rabiul Awal',
    'Rabiul Akhir',
    'Jumadil Awal',
    'Jumadil Akhir',
    'Rajab',
    "Sya'ban",
    'Ramadan',
    'Syawal',
    "Dzulqa'dah",
    'Dzulhijjah',
  ],
  'ms': [
    'Muharram',
    'Safar',
    'Rabiulawal',
    'Rabiulakhir',
    'Jamadilawal',
    'Jamadilakhir',
    'Rejab',
    'Syaaban',
    'Ramadan',
    'Syawal',
    'Zulkaedah',
    'Zulhijjah',
  ],
  'fr': [
    'Mouharram',
    'Safar',
    "Rabi' al-awwal",
    "Rabi' ath-thani",
    'Joumada al-oula',
    'Joumada ath-thania',
    'Rajab',
    'Chaabane',
    'Ramadan',
    'Chawwal',
    'Dhou al-qi\'da',
    'Dhou al-hijja',
  ],
  'bn': [
    'মুহাররম',
    'সফর',
    'রবিউল আউয়াল',
    'রবিউস সানি',
    'জমাদিউল আউয়াল',
    'জমাদিউস সানি',
    'রজব',
    'শাবান',
    'রমজান',
    'শাওয়াল',
    'জিলকদ',
    'জিলহজ',
  ],
};

String formatHijri(HijriDate h, {required String lang}) {
  final name = (hijriMonthsByLang[lang] ?? hijriMonthsEn)[h.month - 1];
  return switch (lang) {
    'ar' => '${h.day} $name ${h.year} هـ',
    'ur' => '${h.day} $name ${h.year} ھ',
    'tr' || 'id' || 'ms' || 'fr' || 'bn' => '${h.day} $name ${h.year} H',
    _ => '${h.day} $name ${h.year} AH',
  };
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
