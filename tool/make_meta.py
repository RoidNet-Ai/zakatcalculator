# Builds fastlane metadata (supply/deliver layout) from store/*.txt and phase-2 drafts.
import os, re
R = os.path.join(os.path.dirname(__file__), '..')
S = os.path.join(R, 'store'); F = os.path.join(R, 'fastlane')
def rd(p): return open(os.path.join(S, p), encoding='utf8').read().strip()
def wr(p, t):
    p = os.path.join(F, p); os.makedirs(os.path.dirname(p), exist_ok=True)
    open(p, 'w', encoding='utf8').write(t.strip() + '\n')
EMO = re.compile('[\U0001F000-\U0001FAFF\u2600-\u27BF\u2B50\uFE0F]')
def plain(t):
    t = t.replace('✅', '-')
    t = EMO.sub('', t)
    t = re.sub(r'^[ \t]+', '', t, flags=re.M)
    t = re.sub(r'^- ?-', '-', t, flags=re.M)
    t = re.sub(r'\n- Free zakat calculator with no sign-up\n', '\n', t)
    t = re.sub(r'\n\nDownload Zakat Calculator[^\n]*', '', t)
    return t
URLS = {'support_url': 'https://roidnet.com', 'privacy_url': 'https://roidnet.com/links/app-privacy.html?utm_source=zakatcalculator', 'marketing_url': 'https://roidnet.com'}

def ios(loc, name, sub, kw, desc, promo, notes, root='metadata'):
    for k, v in [('name', name), ('subtitle', sub), ('keywords', kw), ('description', desc), ('promotional_text', promo), ('release_notes', notes)] + list(URLS.items()):
        wr(f'{root}/{loc}/{k}.txt', v)
def android(loc, title, short, full, log, root='metadata/android'):
    wr(f'{root}/{loc}/title.txt', title); wr(f'{root}/{loc}/short_description.txt', short)
    wr(f'{root}/{loc}/full_description.txt', full); wr(f'{root}/{loc}/changelogs/default.txt', log)

# ---- Ready: EN + AR
PROMO = {'en': 'Work out your zakat on cash, gold, silver and savings, set date reminders and share a clean summary.',
         'ar': 'احسب زكاة المال والذهب والفضة والمدخرات، وفعّل تذكيرات الموعد، وشارك ملخصًا مرتبًا.'}
NOTES = {'en': 'Zakat calculator for cash, gold, silver and savings.\n- Nisab by silver or gold, 2.5% zakat\n- Fitr zakat and zakat on crops\n- Zakat date reminders, Hijri dates and a payment tracker\n- Share your result as an image\n- Who can receive zakat, school-of-thought presets\n- Eight languages, calculator works offline',
         'ar': 'حاسبة الزكاة للمال والذهب والفضة والمدخرات.\n- النصاب بالفضة أو بالذهب وزكاة 2.5%\n- زكاة الفطر وزكاة الزروع\n- تذكير بموعد الزكاة والتاريخ الهجري ومتابعة الدفعات\n- مشاركة النتيجة كصورة\n- مصارف الزكاة وإعدادات المذاهب\n- ثماني لغات، والحاسبة تعمل دون إنترنت'}
ios_kw = {}
txt = open(os.path.join(S, 'aso_apple.md'), encoding='utf8').read()
blocks = re.split(r'== (EN|AR) ==', txt)
cur = {}
for i in range(1, len(blocks), 2):
    b = blocks[i + 1]
    g = lambda k: re.search(k + r'[^:]*: (.*)', b).group(1).strip()
    cur[blocks[i].lower()] = (g('Name'), g('Subtitle'), g('Keywords'))
for l, loc, aloc in [('en', 'en-US', 'en-US'), ('ar', 'ar-SA', 'ar')]:
    n, s, k = cur[l]
    ios(loc, n, s, k, plain(rd(f'full_{l}.txt')), PROMO[l], NOTES[l])
    android(aloc, rd(f'title_{l}.txt'), rd(f'short_{l}.txt'), rd(f'full_{l}.txt'), rd(f'whats_new_{l}.txt'))

# ---- Other UI languages (all supported in the app)
P = {}
P['tr'] = dict(play='tr-TR', ios='tr', name='Zekat Hesaplama: Nisap & Altın', sub='İslami zekat, birikim ve gümüş',
 kw='müslüman,fitre,mücevher,hicri,ramazan,bayram,sadaka,mal,takip,hatırlatıcı,para,borç',
 short='Nakit, altın, gümüş ve birikim için zekat hesaplama. Nisap ve %2,5 otomatik',
 promo='nakit, altın, gümüş ve birikim zekatınızı hesaplayın, hatırlatıcı kurun.',
 notes='Nakit, altın, gümüş ve birikim için zekat hesaplayıcı.\n- Gümüş veya altın nisabı, %2,5 zekat\n- Fitre ve ürün zekatı\n- Zekat günü hatırlatıcısı, hicri tarih ve ödeme takibi\n- Sonucu görsel olarak paylaşın',
 desc='''Zekat Hesaplama: Nisap & Altın, nakit, banka birikimi, altın, gümüş, hisse ve ticari mallarınız için basit bir İslami zekat hesaplayıcıdır. Sahip olduklarınızı girin, borçlarınızı ekleyin; uygulama nisabı kontrol eder ve ödemeniz gereken %2,5 zekatı gösterir.

Özellikler
- Nakit, banka hesabı, altın, gümüş ve yatırımlar için zekat hesaplama
- Gümüş (612,36 g) veya altın (87,48 g) nisabı otomatik kontrol edilir
- Ayar bazlı altın zekatı: 24, 22, 21, 18 ve 14 ayar; mücevher isteğe bağlı
- Borçlar zekattan önce düşülür
- Anlık zekat tutarı ve nisab durumu
- Fitre hesaplama ve ürün zekatı
- Zekat günü geri sayımı, hicri takvim, hatırlatıcılar
- Ödeme kaydı: tutar, tarih ve not
- Sonucu görsel olarak aile veya muhasebecinizle paylaşın
- Zekat kimlere verilir: 8 sınıf için kısa rehber

Gizlilik
Tutarlarınız telefonunuzda kalır. Hesap açmanız gerekmez ve uygulama internet olmadan çalışır. Uygulama Google AdMob tarafından sunulan reklamlar gösterir; reklam gizliliği tercihlerinizi Ayarlar bölümünden yönetebilirsiniz.

Bilmekte fayda var
Bu uygulama bir yardımcıdır, fetva değildir. Mezhepler mücevher, borç ve kripto gibi konularda farklılaşabilir. Kendi durumunuz için güvendiğiniz bir âlime danışın.

Destek: info@roidnet.com''')
P['ur'] = dict(play='ur', ios='ur', name='زکوٰۃ کیلکولیٹر: نصاب اور سونا', sub='اسلامی زکوٰۃ، چاندی اور بچت',
 kw='مسلم,فطرانہ,زیور,ہجری,رمضان,عید,صدقہ,مال,ٹریکر,یاد دہانی,نقدی,قرض',
 short='نقد، سونے، چاندی اور بچت پر زکوٰۃ کا حساب۔ نصاب اور 2.5% خودکار',
 promo='نقد، سونے، چاندی اور بچت کی زکوٰۃ نکالیں اور یاد دہانی لگائیں۔',
 notes='نقد، سونے، چاندی اور بچت کے لیے زکوٰۃ کیلکولیٹر۔\n- چاندی یا سونے کا نصاب، 2.5% زکوٰۃ\n- فطرانہ اور فصل کی زکوٰۃ\n- زکوٰۃ کی تاریخ کی یاد دہانی، ہجری تاریخ اور ادائیگی کا ریکارڈ\n- نتیجہ تصویر کی صورت میں شیئر کریں',
 desc='''زکوٰۃ کیلکولیٹر: نصاب اور سونا ایک آسان اسلامی زکوٰۃ کیلکولیٹر ہے جو آپ کی نقدی، بینک بچت، سونے، چاندی، شیئرز اور کاروباری مال کے لیے ہے۔ اپنی ملکیت درج کریں، قرض شامل کریں، اور ایپ نصاب جانچ کر 2.5% زکوٰۃ دکھا دیتی ہے۔

خصوصیات
- نقد، بینک اکاؤنٹ، سونے، چاندی اور سرمایہ کاری پر زکوٰۃ کا حساب
- چاندی (612.36 گرام) یا سونے (87.48 گرام) کا نصاب خودکار طور پر جانچا جاتا ہے
- قیراط کے لحاظ سے سونے کی زکوٰۃ: 24، 22، 21، 18 اور 14؛ زیور کا اختیار موجود
- قرض زکوٰۃ نکالنے سے پہلے منہا ہوتا ہے
- زکوٰۃ کی رقم اور نصاب کی صورتحال فوراً نظر آتی ہے
- فطرانہ اور فصل کی زکوٰۃ
- زکوٰۃ کی تاریخ تک دن، ہجری کیلنڈر اور یاد دہانیاں
- ادائیگی کا ریکارڈ: رقم، تاریخ اور نوٹ
- نتیجہ تصویر کی صورت میں گھر والوں یا اکاؤنٹنٹ کے ساتھ شیئر کریں
- زکوٰۃ کے مستحقین کی آٹھ اقسام کی مختصر رہنمائی

رازداری
آپ کی رقوم آپ کے فون میں رہتی ہیں۔ اکاؤنٹ بنانے کی ضرورت نہیں اور ایپ انٹرنیٹ کے بغیر چلتی ہے۔ ایپ میں Google AdMob کے ذریعے اشتہارات دکھائے جاتے ہیں، اور آپ ترتیبات میں اشتہارات کی رازداری کے اختیارات سنبھال سکتے ہیں۔

یاد رکھیں
یہ ایپ ایک مددگار ہے، فتویٰ نہیں۔ زیور، قرض اور کرپٹو جیسے مسائل میں فقہی آراء مختلف ہیں۔ اپنی صورتحال کے لیے کسی معتبر عالم سے رجوع کریں۔

رابطہ: info@roidnet.com''')
P['id'] = dict(play='id', ios='id', name='Kalkulator Zakat: Nisab & Emas', sub='Hitung harta, tabungan, perak',
 kw='muslim,fitrah,perhiasan,hijriah,ramadan,lebaran,sedekah,profesi,penghasilan,maal,pengingat,pelacak',
 short='Kalkulator zakat uang, emas, perak, tabungan. Nisab 2,5% otomatis',
 promo='hitung zakat uang, emas, perak dan tabungan, lalu atur pengingat.',
 notes='Kalkulator zakat untuk uang, emas, perak dan tabungan.\n- Nisab perak atau emas, zakat 2,5%\n- Zakat fitrah dan zakat hasil panen\n- Pengingat tanggal zakat, tanggal Hijriah dan catatan pembayaran\n- Bagikan hasil sebagai gambar',
 desc='''Kalkulator Zakat: Nisab & Emas adalah kalkulator zakat Islami yang sederhana untuk uang tunai, tabungan bank, emas, perak, saham dan barang dagangan. Masukkan harta Anda, tambahkan utang, lalu aplikasi memeriksa nisab dan menampilkan zakat 2,5% yang harus dibayar.

Fitur
- Hitung zakat maal untuk uang, rekening bank, emas, perak dan investasi
- Nisab perak (612,36 g) atau emas (87,48 g) diperiksa otomatis
- Zakat emas menurut kadar: 24, 22, 21, 18 dan 14 karat; perhiasan bisa dihitung atau tidak
- Utang dikurangi sebelum zakat dihitung
- Jumlah zakat dan status nisab langsung terlihat
- Zakat fitrah untuk seluruh keluarga dan zakat hasil panen
- Hitung mundur tanggal zakat, kalender Hijriah dan pengingat
- Catatan pembayaran: jumlah, tanggal dan keterangan
- Bagikan hasil sebagai gambar ke keluarga atau akuntan
- Panduan singkat 8 golongan penerima zakat

Privasi
Angka Anda tersimpan di ponsel. Tidak perlu akun dan aplikasi berjalan tanpa internet. Aplikasi menampilkan iklan dari Google AdMob, dan Anda dapat mengatur pilihan privasi iklan di Pengaturan.

Perlu diketahui
Aplikasi ini alat bantu, bukan fatwa. Pendapat ulama berbeda pada beberapa hal seperti perhiasan, utang dan kripto. Untuk kasus Anda, tanyakan kepada ulama yang Anda percaya.

Dukungan: info@roidnet.com''')
P['fr'] = dict(play='fr-FR', ios='fr-FR', name='Calculateur Zakat : Nisab, Or', sub='Zakat épargne, argent, bijoux',
 kw='musulman,fitr,hégire,ramadan,aïd,sadaqa,richesse,suivi,rappel,islam,mal,dette,calcul',
 short='Calculateur de zakat pour espèces, or, argent et épargne. Nisab et 2,5 % inclus',
 promo='calculez votre zakat sur l\'argent, l\'or et l\'épargne, avec rappels.',
 notes='Calculateur de zakat pour espèces, or, argent et épargne.\n- Nisab en argent ou en or, zakat de 2,5 %\n- Zakat al-fitr et zakat sur les récoltes\n- Rappels de date, calendrier hégirien et suivi des paiements\n- Partage du résultat en image',
 desc='''Calculateur Zakat : Nisab, Or est un calculateur de zakat simple pour vos espèces, votre épargne, votre or, votre argent, vos actions et vos marchandises. Saisissez ce que vous possédez, ajoutez vos dettes : l'application vérifie le nisab et affiche les 2,5 % de zakat dus.

Fonctions
- Calcul de la zakat al-mal sur espèces, comptes bancaires, or, argent et placements
- Nisab en argent (612,36 g) ou en or (87,48 g), vérifié automatiquement
- Zakat sur l'or selon le carat : 24, 22, 21, 18 et 14 ; bijoux comptés ou non
- Dettes déduites avant le calcul
- Zakat due et statut du nisab en direct
- Zakat al-fitr pour tout le foyer et zakat sur les récoltes
- Compte à rebours de la date de zakat, calendrier hégirien et rappels
- Journal des paiements : montant, date et note
- Résultat partageable en image avec la famille ou le comptable
- Guide court des 8 catégories de bénéficiaires

Confidentialité
Vos montants restent sur votre téléphone. Aucun compte n'est nécessaire et l'application fonctionne sans internet. Elle affiche des publicités fournies par Google AdMob, et vous pouvez gérer vos choix de confidentialité publicitaire dans les Réglages.

À savoir
Cette application est une aide, pas une fatwa. Les écoles divergent sur certains points : bijoux, dettes, cryptomonnaies. Pour votre cas, demandez à un savant de confiance.

Assistance : info@roidnet.com''')
P['ms'] = dict(play='ms', ios='ms', name='Kalkulator Zakat: Nisab & Emas', sub='Kira harta, simpanan, perak',
 kw='muslim,fitrah,perhiasan,hijrah,ramadan,raya,sedekah,pendapatan,gaji,wang,peringatan,penjejak,hutang',
 short='Kalkulator zakat wang, emas, perak, simpanan. Nisab 2.5% automatik',
 promo='kira zakat wang, emas, perak dan simpanan, kemudian tetapkan peringatan.',
 notes='Kalkulator zakat untuk wang, emas, perak dan simpanan.\n- Nisab perak atau emas, zakat 2.5%\n- Zakat fitrah dan zakat tanaman\n- Peringatan tarikh zakat, tarikh Hijrah dan rekod bayaran\n- Kongsi hasil sebagai gambar',
 desc='''Kalkulator Zakat: Nisab & Emas ialah kalkulator zakat Islam yang mudah untuk wang tunai, simpanan bank, emas, perak, saham dan barang dagangan. Masukkan harta anda, tambah hutang, dan aplikasi menyemak nisab serta memaparkan zakat 2.5% yang perlu dibayar.

Ciri-ciri
- Kira zakat harta untuk wang, akaun bank, emas, perak dan pelaburan
- Nisab perak (612.36 g) atau emas (87.48 g) disemak secara automatik
- Zakat emas mengikut karat: 24, 22, 21, 18 dan 14; perhiasan boleh dikira atau tidak
- Hutang ditolak sebelum zakat dikira
- Jumlah zakat dan status nisab dipaparkan serta-merta
- Zakat fitrah untuk seluruh keluarga dan zakat tanaman
- Kiraan detik tarikh zakat, kalendar Hijrah dan peringatan
- Rekod bayaran: jumlah, tarikh dan nota
- Kongsi hasil sebagai gambar dengan keluarga atau akauntan
- Panduan ringkas 8 golongan penerima zakat

Privasi
Jumlah anda kekal dalam telefon. Tiada akaun diperlukan dan aplikasi berfungsi tanpa internet. Aplikasi memaparkan iklan melalui Google AdMob, dan anda boleh mengurus pilihan privasi iklan dalam Tetapan.

Perlu diketahui
Aplikasi ini ialah alat bantu, bukan fatwa. Pandangan ulama berbeza pada beberapa perkara seperti perhiasan, hutang dan kripto. Untuk kes anda, rujuk ulama yang dipercayai.

Sokongan: info@roidnet.com''')
P['bn'] = dict(play='bn-BD', ios='bn-BD', name='যাকাত ক্যালকুলেটর: নিসাব, সোনা', sub='ইসলামী যাকাত, সঞ্চয় ও রুপা',
 kw='মুসলিম,ফিতরা,গয়না,হিজরি,রমজান,ঈদ,সদকা,সম্পদ,ট্র্যাকার,রিমাইন্ডার,টাকা,ঋণ',
 short='নগদ, সোনা, রুপা ও সঞ্চয়ের যাকাত হিসাব। নিসাব ও ২.৫% স্বয়ংক্রিয়',
 promo='নগদ, সোনা, রুপা ও সঞ্চয়ের যাকাত হিসাব করুন এবং রিমাইন্ডার দিন।',
 notes='নগদ, সোনা, রুপা ও সঞ্চয়ের যাকাত ক্যালকুলেটর।\n- রুপা বা সোনার নিসাব, ২.৫% যাকাত\n- ফিতরা ও ফসলের যাকাত\n- যাকাতের তারিখের রিমাইন্ডার, হিজরি তারিখ ও পরিশোধের হিসাব\n- ফলাফল ছবি হিসেবে শেয়ার করুন',
 desc='''যাকাত ক্যালকুলেটর: নিসাব, সোনা একটি সহজ ইসলামী যাকাত ক্যালকুলেটর, যা আপনার নগদ টাকা, ব্যাংক সঞ্চয়, সোনা, রুপা, শেয়ার ও ব্যবসার পণ্যের জন্য। আপনার সম্পদ লিখুন, ঋণ যোগ করুন, অ্যাপ নিসাব যাচাই করে ২.৫% যাকাত দেখিয়ে দেবে।

বৈশিষ্ট্য
- নগদ, ব্যাংক অ্যাকাউন্ট, সোনা, রুপা ও বিনিয়োগের যাকাত হিসাব
- রুপার নিসাব (৬১২.৩৬ গ্রাম) বা সোনার নিসাব (৮৭.৪৮ গ্রাম) স্বয়ংক্রিয়ভাবে যাচাই
- ক্যারেট অনুযায়ী সোনার যাকাত: ২৪, ২২, ২১, ১৮ ও ১৪; গয়না ধরা বা না ধরার সুযোগ
- যাকাত হিসাবের আগে ঋণ বাদ যায়
- যাকাতের পরিমাণ ও নিসাবের অবস্থা সঙ্গে সঙ্গে দেখা যায়
- পুরো পরিবারের ফিতরা ও ফসলের যাকাত
- যাকাতের তারিখ পর্যন্ত দিন গণনা, হিজরি ক্যালেন্ডার ও রিমাইন্ডার
- পরিশোধের হিসাব: পরিমাণ, তারিখ ও নোট
- ফলাফল ছবি হিসেবে পরিবার বা হিসাবরক্ষকের সঙ্গে শেয়ার করুন
- যাকাতের আট খাতের সংক্ষিপ্ত নির্দেশিকা

গোপনীয়তা
আপনার অঙ্ক আপনার ফোনেই থাকে। অ্যাকাউন্ট লাগে না এবং অ্যাপ ইন্টারনেট ছাড়াই চলে। অ্যাপে Google AdMob-এর বিজ্ঞাপন দেখানো হয়, এবং সেটিংসে বিজ্ঞাপনের গোপনীয়তা পছন্দ পরিচালনা করা যায়।

জেনে রাখুন
এই অ্যাপ একটি সহায়ক, ফতোয়া নয়। গয়না, ঋণ ও ক্রিপ্টোর মতো বিষয়ে মাজহাবের মতভেদ আছে। নিজের ক্ষেত্রে বিশ্বস্ত আলেমের পরামর্শ নিন।

যোগাযোগ: info@roidnet.com''')
rep = []

EXTRA = {
 'tr': 'Hataları gidermek için anonim kullanım ve çökme raporları (Firebase) gönderilir. Geri bildirim yalnızca gönder tuşuna basınca iletilir.',
 'ur': 'خرابیاں دور کرنے کے لیے گمنام استعمال اور کریش رپورٹس (Firebase) بھیجی جاتی ہیں۔ آپ کی رائے صرف بھیجیں دبانے پر جاتی ہے۔',
 'id': 'Laporan penggunaan dan kerusakan anonim (Firebase) dikirim agar bug bisa diperbaiki. Masukan hanya dikirim saat Anda menekan kirim.',
 'fr': 'Des rapports d\'usage et de plantage anonymes (Firebase) sont envoyés pour corriger les bogues. Un avis n\'est envoyé que si vous appuyez sur envoyer.',
 'ms': 'Laporan penggunaan dan ranap tanpa nama (Firebase) dihantar untuk membaiki pepijat. Maklum balas hanya dihantar apabila anda menekan hantar.',
 'bn': 'ত্রুটি সারাতে নামহীন ব্যবহার ও ক্র্যাশ রিপোর্ট (Firebase) পাঠানো হয়। আপনি পাঠান চাপলেই কেবল মতামত যায়।',
}
HEAD = {'tr': 'Gizlilik', 'ur': 'رازداری', 'id': 'Privasi', 'fr': 'Confidentialité', 'ms': 'Privasi', 'bn': 'গোপনীয়তা'}
for _l, _d in P.items():
    _b = _d['desc'].split('\n\n')
    for _i, _x in enumerate(_b):
        if _x.startswith(HEAD[_l] + '\n'):
            _b[_i] = _x.rstrip() + ' ' + EXTRA[_l]
    _d['desc'] = '\n\n'.join(_b)
for l, d in P.items():
    ios(d['ios'], d['name'], d['sub'], d['kw'], d['desc'], d['promo'], d['notes'], root='metadata')
    android(d['play'], d['name'], d['short'], d['desc'], d['notes'], root='metadata/android')
    words = lambda s: set(re.findall(r'\w+', s.lower()))
    overlap = (words(d['name']) | words(d['sub'])) & words(d['kw'].replace(',', ' '))
    rep.append((l, len(d['name']), len(d['sub']), len(d['kw']), len(d['short']), len(d['promo']), len(d['desc']), overlap))
for r in rep: print(r)
for loc in ['en-US', 'ar-SA']:
    print(loc, [len(open(f'{F}/metadata/{loc}/{k}.txt', encoding='utf8').read().strip()) for k in ['name', 'subtitle', 'keywords', 'promotional_text', 'description']])

# ---- screenshots in fastlane layout
#
# BUILT BESIDE THE TARGET AND SWAPPED IN, never emptied first. This block used to
# rmtree each directory and then copy into it, so a source file that was not there
# left the repo with no art at all instead of stale art: on 26 Dec it died on
# store/frames/tr_feature_graphic.png after deleting the en-US and ar phone
# screenshots, and six of the eight locales have no source frames to rebuild from.
# Now each directory is filled in a temporary sibling and moved into place only once
# every file is in it, and a locale with no source frames is named and skipped rather
# than replaced with an empty directory.
import shutil, glob, tempfile
def _replace_dir(dst, build):
    """Fill a temporary sibling, then swap it in. A failure leaves dst untouched."""
    parent = os.path.dirname(dst) or '.'
    os.makedirs(parent, exist_ok=True)
    tmp = tempfile.mkdtemp(prefix='.new-', dir=parent)
    try:
        build(tmp)
        old = None
        if os.path.exists(dst):
            old = tempfile.mkdtemp(prefix='.old-', dir=parent)
            os.rmdir(old)
            os.replace(dst, old)
        os.replace(tmp, dst)
        if old:
            shutil.rmtree(old, ignore_errors=True)
    finally:
        if os.path.exists(tmp):
            shutil.rmtree(tmp, ignore_errors=True)
GP = {'en': 'en-US', 'ar': 'ar', 'tr': 'tr-TR', 'ur': 'ur', 'id': 'id', 'fr': 'fr-FR', 'ms': 'ms', 'bn': 'bn-BD'}
AP = {'en': 'en-US', 'ar': 'ar-SA', 'tr': 'tr', 'ur': 'ur', 'id': 'id', 'fr': 'fr-FR', 'ms': 'ms', 'bn': 'bn-BD'}
for l in GP:
    frames = sorted(glob.glob(f'{S}/frames/{l}_[0-9]_*.png'))
    feature = f'{S}/frames/{l}_feature_graphic.png'
    if not frames or not os.path.exists(feature):
        print(f'skip {GP[l]}: no source frames in store/frames '
              f'({len(frames)} frames, feature graphic '
              f'{"present" if os.path.exists(feature) else "missing"}) - art left as it was')
    else:
        def build(tmp, frames=frames, feature=feature):
            os.makedirs(os.path.join(tmp, 'phoneScreenshots'))
            for i, f in enumerate(frames, 1):
                shutil.copy(f, os.path.join(tmp, 'phoneScreenshots', f'{i}.png'))
            shutil.copy(feature, os.path.join(tmp, 'featureGraphic.png'))
        _replace_dir(f'{F}/metadata/android/{GP[l]}/images', build)
    fs = sorted(glob.glob(f'{S}/apple/{l}/{l}_[0-9]*_*.png'), key=lambda x: int(os.path.basename(x).split('_')[1]))
    if fs:
        def build2(tmp, fs=fs):
            for i, f in enumerate(fs, 1):
                shutil.copy(f, os.path.join(tmp, f'{i:02d}_iphone69.png'))
        _replace_dir(f'{F}/screenshots/{AP[l]}', build2)
    else:
        print(f'skip {AP[l]} App Store: no source frames in store/apple/{l}')
