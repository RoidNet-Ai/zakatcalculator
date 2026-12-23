"""zakatcalculator's sheet config for the App Store search placement.

Colours are the app's own theme constants; the copy is the app's own listing
title and the first clause of its own short description, per language; the
captures are its own screens. No price, no count, nothing invented.
"""
CONFIG = {
 'template': {'layout': 'measured'},
 'captures': '{root}/test/captures/{capture}.png',
 'lead': {'en': 1.16, 'ar': 1.34},
 'search_locales': (('ar', 'ar-SA'), ('bn', 'bn-BD'), ('en', 'en-US'),
                    ('fr', 'fr-FR'), ('id', 'id'), ('ms', 'ms'),
                    ('tr', 'tr-TR'), ('ur', 'ur')),
 'fonts': {},
 'palette_roles': {},
 'palette_extra': {'cream': (251, 247, 236),       # ivory
                   'cream_deep': (242, 231, 201),  # goldSoft
                   'terra': (15, 92, 77),          # seed
                   'terra_dark': (10, 70, 56),     # deep
                   'ink': (46, 43, 37),            # charcoal
                   'sub_ink': (102, 96, 79),       # charcoalSoft
                   'sage': (200, 162, 74),         # gold
                   'sage_deep': (10, 70, 56),      # deep
                   'sage_pale': (242, 231, 201),   # goldSoft
                   'peach': (200, 162, 74),        # gold
                   'butter': (242, 231, 201),      # goldSoft
                   'frame': (6, 47, 38)},          # deeper
 'brand': {},
 'search': {},
 'icon': {'glyph': lambda *a, **k: None, 'span': 0.66, 'lift': 0.02},
}

_AR = {'title': 'almarai/Almarai-ExtraBold.ttf',
       'pill': 'almarai/Almarai-ExtraBold.ttf',
       'sub': 'almarai/Almarai-Bold.ttf', 'body': 'almarai/Almarai-Regular.ttf'}
_LAT = {'title': 'noto/NotoSans-Bold.ttf', 'pill': 'noto/NotoSans-Bold.ttf',
        'sub': 'noto/NotoSans-Bold.ttf', 'body': 'noto/NotoSans-Regular.ttf'}
_UR = dict(_LAT, title='noto/NotoNastaliqUrdu.ttf', sub='noto/NotoNastaliqUrdu.ttf')
_BN = dict(_LAT, title='noto/NotoSansBengali-Bold.ttf',
           sub='noto/NotoSansBengali-Bold.ttf')

_COPY = {
 'ar': ('حاسبة الزكاة: المال والذهب', 'احسب زكاة المال والذهب والفضة والمدخرات'),
 'bn': ('যাকাত ক্যালকুলেটর: নিসাব, সোনা', 'নগদ, সোনা, রুপা ও সঞ্চয়ের যাকাত হিসাব'),
 'en': ('Zakat Calculator: Nisab & Gold', 'Work out zakat on cash, gold, silver and savings'),
 'fr': ('Calculateur Zakat : Nisab, Or', 'Calculateur de zakat pour espèces, or, argent et épargne'),
 'id': ('Kalkulator Zakat: Nisab & Emas', 'Kalkulator zakat uang, emas, perak, tabungan'),
 'ms': ('Kalkulator Zakat: Nisab & Emas', 'Kalkulator zakat wang, emas, perak, simpanan'),
 'tr': ('Zekat Hesaplama: Nisap & Altın', 'Nakit, altın, gümüş ve birikim için zekat hesaplama'),
 'ur': ('زکوٰۃ کیلکولیٹر: نصاب اور سونا', 'نقد، سونے، چاندی اور بچت پر زکوٰۃ کا حساب'),
}
_FONTS = {'ar': _AR, 'bn': _BN, 'ur': _UR}
for _l, (_name, _promise) in _COPY.items():
    CONFIG['fonts'].update({(_l, r): f for r, f in _FONTS.get(_l, _LAT).items()})
    CONFIG['brand'][_l] = (_name, _promise, [])
    CONFIG['search'][_l] = ''
