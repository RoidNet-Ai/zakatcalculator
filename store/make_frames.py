#!/usr/bin/env python3
"""Play Store frames from test/captures (390x844 @3x renders).
Layout follows the user's store-screenshot-prompts contract: 1080x1920 canvas,
device 70% of height with top edge at 17%, no bottom nav in the shot, a 2-4 word
benefit headline and one high-intent keyword pill (8.5% of height)."""
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LANG_FONT = {"bn": "NotoSansBengali", "tr": "NotoSans", "id": "NotoSans", "fr": "NotoSans", "ms": "NotoSans"}
RTL = {"ar", "ur"}
_LANG = ["en"]  # language the current F() calls render

def F(w, s):
    fam = LANG_FONT.get(_LANG[0])
    if fam:
        return ImageFont.truetype(f"{ROOT}/assets/fonts/noto/{fam}-{'Regular' if w == 'Light' else 'Bold'}.ttf", s)
    return ImageFont.truetype(f"{ROOT}/assets/fonts/almarai/Almarai-{w}.ttf", s)

TITLES = {
    "en": ("Zakat Calculator", "Nisab, gold and savings"),
    "ar": ("حاسبة الزكاة", "النصاب والذهب والمدخرات"),
    "tr": ("Zekat Hesaplama", "Nisap, altın ve birikim"),
    "ur": ("زکوٰۃ کیلکولیٹر", "نصاب، سونا اور بچت"),
    "id": ("Kalkulator Zakat", "Nisab, emas dan tabungan"),
    "fr": ("Calculateur Zakat", "Nisab, or et épargne"),
    "ms": ("Kalkulator Zakat", "Nisab, emas dan simpanan"),
    "bn": ("যাকাত ক্যালকুলেটর", "সোনা ও সঞ্চয়ের নিসাব"),
}
W, H = 1080, 1920
DEEP, MID = (6, 46, 34), (22, 126, 90)
GOLD, GOLD_SOFT, INK = (232, 178, 58), (255, 236, 190), (6, 38, 28)
NAV_PX = 240  # bottom NavigationBar at 3x, removed from the shot

FRAMES = {
    "en": [("calc", "Zakat in Minutes", "zakat calculator"),
           ("result", "2.5% Done For You", "zakat percentage"),
           ("tracker", "Zakat Date Reminder", "zakat al mal"),
           ("tools", "Ramadan Countdown", "nisab"),
           ("dist", "Who Receives Zakat", "zakat recipients"),
           ("result2", "Share As An Image", "zakat summary"),
           ("settings", "Your School, Your Rules", "zakat on jewellery"),
           ("learn", "Clear, Simple Guide", "nisab of zakat"),
           ("tracker2", "Track Every Payment", "zakat payments"),
           ("shares", "Shares Zakat", "zakat on shares")],
    "ar": [("calc", "زكاتك في دقائق", "حاسبة الزكاة"),
           ("result", "النصاب محسوب لك", "حساب الزكاة"),
           ("tracker", "لا تفوّت موعد زكاتك", "زكاة المال"),
           ("tools", "العد التنازلي لرمضان", "النصاب"),
           ("dist", "من يستحق زكاتك", "مصارف الزكاة"),
           ("result2", "شارك ملخصك كصورة", "ملخص الزكاة"),
           ("settings", "اختر مذهبك", "زكاة الحلي"),
           ("learn", "دليل بسيط وواضح", "زكاة الذهب"),
           ("tracker2", "تابع كل دفعة", "دفعات الزكاة"),
           ("shares", "زكاة الأسهم", "زكاة الأسهم")],
    "tr": [("calc", "Dakikalarda Zekat", "zekat hesaplama"),
           ("result", "Nisap Hazır", "nisap"),
           ("tracker", "Zekat Gününü Kaçırma", "zekat hatırlatıcı"),
           ("tools", "Ramazan Geri Sayımı", "ramazan"),
           ("dist", "Zekat Kime Verilir", "zekat kimlere verilir"),
           ("result2", "Görsel Olarak Paylaş", "zekat özeti"),
           ("settings", "Mezhebini Seç", "mücevher zekatı"),
           ("learn", "Sade Zekat Rehberi", "zekat rehberi"),
           ("tracker2", "Her Ödemeyi Takip Et", "zekat ödemeleri"),
           ("shares", "Hisse Zekatı", "hisse zekatı")],
    "ur": [("calc", "منٹوں میں زکوٰۃ", "زکوٰۃ کیلکولیٹر"),
           ("result", "نصاب خود جانچیں", "نصاب"),
           ("tracker", "زکوٰۃ کی تاریخ نہ بھولیں", "زکوٰۃ کی یاد دہانی"),
           ("tools", "رمضان تک دن گنیں", "رمضان"),
           ("dist", "زکوٰۃ کسے ملتی ہے", "مصارفِ زکوٰۃ"),
           ("result2", "تصویر کی صورت میں شیئر", "زکوٰۃ کا خلاصہ"),
           ("settings", "اپنا مسلک چنیں", "زیور کی زکوٰۃ"),
           ("learn", "آسان زکوٰۃ گائیڈ", "زکوٰۃ گائیڈ"),
           ("tracker2", "ہر ادائیگی کا ریکارڈ", "زکوٰۃ کی ادائیگی"),
           ("shares", "حصص کی زکوٰۃ", "حصص کی زکوٰۃ")],
    "id": [("calc", "Zakat dalam Menit", "kalkulator zakat"),
           ("result", "Nisab Sudah Dihitung", "nisab"),
           ("tracker", "Ingat Tanggal Zakat", "pengingat zakat"),
           ("tools", "Hitung Mundur Ramadan", "ramadan"),
           ("dist", "Siapa Penerima Zakat", "penerima zakat"),
           ("result2", "Bagikan Sebagai Gambar", "ringkasan zakat"),
           ("settings", "Pilih Mazhab Anda", "zakat perhiasan"),
           ("learn", "Panduan Zakat Singkat", "panduan zakat"),
           ("tracker2", "Catat Setiap Pembayaran", "pembayaran zakat"),
           ("shares", "Zakat Saham", "zakat saham")],
    "fr": [("calc", "La zakat en minutes", "calculateur zakat"),
           ("result", "Nisab déjà calculé", "nisab"),
           ("tracker", "Rappel de votre zakat", "date de zakat"),
           ("tools", "Décompte du Ramadan", "ramadan"),
           ("dist", "Qui reçoit la zakat", "bénéficiaires"),
           ("result2", "Partagez en image", "résumé zakat"),
           ("settings", "Choisissez votre école", "zakat bijoux"),
           ("learn", "Un guide simple", "guide zakat"),
           ("tracker2", "Suivez chaque paiement", "paiements zakat"),
           ("shares", "Zakat des actions", "zakat actions")],
    "ms": [("calc", "Zakat Dalam Minit", "kalkulator zakat"),
           ("result", "Nisab Dikira Untuk Anda", "nisab"),
           ("tracker", "Ingat Tarikh Zakat", "peringatan zakat"),
           ("tools", "Kiraan Detik Ramadan", "ramadan"),
           ("dist", "Siapa Terima Zakat", "penerima zakat"),
           ("result2", "Kongsi Sebagai Gambar", "ringkasan zakat"),
           ("settings", "Pilih Mazhab Anda", "zakat perhiasan"),
           ("learn", "Panduan Zakat Mudah", "panduan zakat"),
           ("tracker2", "Rekod Setiap Bayaran", "bayaran zakat"),
           ("shares", "Zakat Saham", "zakat saham")],
    "bn": [("calc", "মিনিটে যাকাত হিসাব", "যাকাত ক্যালকুলেটর"),
           ("result", "নিসাব হিসাব করা", "নিসাব"),
           ("tracker", "যাকাতের তারিখ মনে রাখুন", "যাকাত রিমাইন্ডার"),
           ("tools", "রমজানের কাউন্টডাউন", "রমজান"),
           ("dist", "যাকাত কারা পাবে", "যাকাতের খাত"),
           ("result2", "ছবি হিসেবে শেয়ার", "যাকাত সারসংক্ষেপ"),
           ("settings", "আপনার মাজহাব বেছে নিন", "গয়নার যাকাত"),
           ("learn", "সহজ যাকাত নির্দেশিকা", "যাকাত গাইড"),
           ("tracker2", "প্রতিটি পরিশোধ লিখুন", "যাকাত পরিশোধ"),
           ("shares", "শেয়ারের যাকাত", "শেয়ারের যাকাত")],
}

IPAD_EXTRA = {
    "en": [("business", "Business Zakat", "zakat on trade"), ("crops", "Crops and Harvest", "zakat on crops")],
    "ar": [("business", "زكاة التجارة", "زكاة عروض التجارة"), ("crops", "زكاة الزروع", "زكاة الزروع والثمار")],
    "tr": [("business", "Ticaret Zekatı", "ticaret zekatı"), ("crops", "Ürün Zekatı", "ürün zekatı")],
    "ur": [("business", "تجارت کی زکوٰۃ", "تجارت کی زکوٰۃ"), ("crops", "فصل کی زکوٰۃ", "فصل کی زکوٰۃ")],
    "id": [("business", "Zakat Perdagangan", "zakat perdagangan"), ("crops", "Zakat Pertanian", "zakat pertanian")],
    "fr": [("business", "Zakat du commerce", "zakat commerce"), ("crops", "Zakat des récoltes", "zakat récoltes")],
    "ms": [("business", "Zakat Perniagaan", "zakat perniagaan"), ("crops", "Zakat Pertanian", "zakat pertanian")],
    "bn": [("business", "ব্যবসার যাকাত", "ব্যবসার যাকাত"), ("crops", "ফসলের যাকাত", "ফসলের যাকাত")],
}

def ipad_items(lang):
    items = FRAMES[lang]
    # calc, result, tracker, tools, dist, settings, learn, shares, business, crops
    return items[:5] + [items[6], items[7], items[9]] + IPAD_EXTRA[lang]

def bg(w, h, glow=True):
    img = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / (h - 1)
        d.line([(0, y), (w, y)], fill=tuple(int(MID[i] + (DEEP[i] - MID[i]) * t) for i in range(3)))
    if glow:
        g = Image.new("L", (w, h), 0)
        ImageDraw.Draw(g).ellipse((w * 0.1, h * 0.28, w * 0.9, h * 0.8), fill=90)
        g = g.filter(ImageFilter.GaussianBlur(w * 0.12))
        img = Image.composite(Image.new("RGB", (w, h), (70, 170, 110)), img, g)
    return img

def centered(d, text, font, y, fill, lang, w=W):
    tw = d.textlength(text, font=font, language=lang)
    d.text(((w - tw) / 2, y), text, font=font, fill=fill, language=lang)

def phone(shot_path, ph):
    shot = Image.open(shot_path).convert("RGB")
    shot = shot.crop((0, 0, shot.width, shot.height - NAV_PX))
    bez = 14
    ih = ph - 2 * bez
    iw = int(ih * shot.width / shot.height)
    shot = shot.resize((iw, ih), Image.LANCZOS)
    pw = iw + 2 * bez
    body = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
    bd = ImageDraw.Draw(body)
    bd.rounded_rectangle((0, 0, pw - 1, ph - 1), 76, fill=(22, 26, 24, 255))
    m = Image.new("L", shot.size, 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, iw, ih), 64, fill=255)
    body.paste(shot, (bez, bez), m)
    return body

def frame(lang, idx, key, headline, kw, W=1080, H=1920, outdir="frames", fmt="png"):
    k = W / 1080
    img = bg(W, H)
    d = ImageDraw.Draw(img)
    _LANG[0] = lang
    f = F("ExtraBold", int((120 if lang in ("en", "fr", "id", "ms", "tr") else 132) * k))
    while d.textlength(headline, font=f, language=lang) > W - 80 * k:
        f = f.font_variant(size=f.size - 4)
    centered(d, headline, f, int(60 * k), GOLD_SOFT, lang, W)
    pill_h = int(120 * k)
    pf = F("Bold", int(52 * k))
    tw = d.textlength(kw, font=pf, language=lang)
    pw = int(tw + 120 * k)
    py = int(230 * k)
    d.rounded_rectangle(((W - pw) / 2, py, (W + pw) / 2, py + pill_h), pill_h // 2, fill=GOLD)
    d.text(((W - tw) / 2, py + int(20 * k)), kw, font=pf, fill=INK, language=lang)
    target_w = int(930 * k)
    ratio = 1170 / (2532 - NAV_PX)
    ph = int((target_w - 28) / ratio) + 28
    top = int(400 * k)
    ph = max(ph, H - top + 40)  # always run off the bottom edge, never leave a gap
    body = phone(f"{ROOT}/test/captures/{lang}_{key}.png", ph)
    x = (W - body.width) // 2
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle((x, top + 18, x + body.width, top + ph + 18), 76, fill=(0, 0, 0, 150))
    img = Image.alpha_composite(img.convert("RGBA"), sh.filter(ImageFilter.GaussianBlur(26)))
    img.paste(body, (x, top), body)
    os.makedirs(f"{ROOT}/store/{outdir}", exist_ok=True)
    img.convert("RGB").save(f"{ROOT}/store/{outdir}/{lang}_{idx}_{key}.{fmt}")

def feature(lang):
    w, h = 1024, 500
    img = bg(w, h)
    d = ImageDraw.Draw(img)
    _LANG[0] = lang
    title, sub = TITLES[lang]
    ft, fs = F("ExtraBold", 80), F("Bold", 40)
    while d.textlength(title, font=ft, language=lang) > 520:
        ft = ft.font_variant(size=ft.size - 4)
    # phone peeking from the bottom, on the side opposite the text start
    body = phone(f"{ROOT}/test/captures/{lang}_calc.png", 700)
    px = 60 if lang in RTL else w - 60 - body.width
    img = img.convert("RGBA")
    img.paste(body, (px, 70), body)
    d = ImageDraw.Draw(img)
    icon = Image.open(f"{ROOT}/assets/icon/icon.png").convert("RGB").resize((150, 150), Image.LANCZOS)
    m = Image.new("L", (150, 150), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, 150, 150), 36, fill=255)
    if lang not in RTL:
        img.paste(icon, (60, 90), m)
        d.text((60, 270), title, font=ft, fill=GOLD_SOFT, language=lang)
        d.text((62, 360), sub, font=fs, fill=(220, 238, 230), language=lang)
    else:
        img.paste(icon, (w - 60 - 150, 90), m)
        tw = d.textlength(title, font=ft, language=lang)
        d.text((w - 60 - tw, 255), title, font=ft, fill=GOLD_SOFT, language=lang)
        sw = d.textlength(sub, font=fs, language=lang)
        d.text((w - 60 - sw, 380), sub, font=fs, fill=(220, 238, 230), language=lang)
    img.convert("RGB").save(f"{ROOT}/store/frames/{lang}_feature_graphic.png")

def wide(lang, W, H, out, fmt):
    """Apple header (21:9) and search (3:2) art: icon + title in the centre safe zone, phones as side art."""
    img = bg(W, H)
    search = H / W > 0.5
    d = ImageDraw.Draw(img)
    _LANG[0] = lang
    title, sub = TITLES[lang]
    isz = int(H * (0.22 if search else 0.30 if W > 3000 else 0.26))
    ft, fs = F("ExtraBold", int(H * (0.07 if search else 0.12 if W > 3000 else 0.105))), F("Bold", int(H * (0.034 if search else 0.05 if W > 3000 else 0.046)))
    while d.textlength(title, font=ft, language=lang) > W * (0.54 if search else 0.62):
        ft = ft.font_variant(size=ft.size - 6)
    icon = Image.open(f"{ROOT}/assets/icon/icon.png").convert("RGB").resize((isz, isz), Image.LANCZOS)
    m = Image.new("L", (isz, isz), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, isz, isz), isz // 4, fill=255)
    for side, key in ((-1, "calc"), (1, "result")):
        ph = int(H * (0.80 if search else 0.95 if W > 3000 else 0.85))
        body = phone(f"{ROOT}/test/captures/{lang}_{key}.png", ph)
        if search:
            x = -int(body.width * 0.38) if side < 0 else W - int(body.width * 0.62)
        elif W > 3000:
            x = int(W * 0.04) if side < 0 else int(W * 0.96) - body.width
        else:
            x = -int(body.width * 0.45) if side < 0 else W - int(body.width * 0.55)
        img = img.convert("RGBA")
        img.paste(body, (x, int(H * (0.15 if search else 0.18))), body)
    d = ImageDraw.Draw(img)
    cx = W // 2
    img.paste(icon, (cx - isz // 2, int(H * (0.13 if search else 0.22))), m)
    d = ImageDraw.Draw(img)
    centered(d, title, ft, int(H * (0.13 if search else 0.22)) + isz + int(H * 0.04), GOLD_SOFT, lang, W)
    centered(d, sub, fs, int(H * (0.13 if search else 0.22)) + isz + int(H * 0.04) + int(ft.size * 1.45), (220, 238, 230), lang, W)
    os.makedirs(f"{ROOT}/store/apple/{lang}", exist_ok=True)
    img.convert("RGB").save(f"{ROOT}/store/apple/{lang}/{out}.{fmt}", quality=92)

def ipad_frame(lang, idx, key, headline, kw, W=2064, H=2752):
    k = W / 1080
    img = bg(W, H)
    d = ImageDraw.Draw(img)
    _LANG[0] = lang
    f = F("ExtraBold", int(120 * k))
    while d.textlength(headline, font=f, language=lang) > W - 160:
        f = f.font_variant(size=f.size - 4)
    centered(d, headline, f, int(70 * k), GOLD_SOFT, lang, W)
    pill_h = int(110 * k)
    pf = F("Bold", int(48 * k))
    tw = d.textlength(kw, font=pf, language=lang)
    pw = int(tw + 120 * k)
    py = int(230 * k)
    d.rounded_rectangle(((W - pw) / 2, py, (W + pw) / 2, py + pill_h), pill_h // 2, fill=GOLD)
    d.text(((W - tw) / 2, py + int(18 * k)), kw, font=pf, fill=INK, language=lang)
    shot = Image.open(f"{ROOT}/test/captures/ipad_{lang}_{key}.png").convert("RGB")
    bez = 22
    top = int(470 * k)
    iw = int(W * 0.84)
    ih = int(iw * shot.height / shot.width)
    shot = shot.resize((iw, ih), Image.LANCZOS)
    pw2, ph2 = iw + 2 * bez, ih + 2 * bez
    body = Image.new("RGBA", (pw2, ph2), (0, 0, 0, 0))
    ImageDraw.Draw(body).rounded_rectangle((0, 0, pw2 - 1, ph2 - 1), 60, fill=(22, 26, 24, 255))
    m = Image.new("L", shot.size, 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, iw, ih), 44, fill=255)
    body.paste(shot, (bez, bez), m)
    x = (W - pw2) // 2
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle((x, top + 18, x + pw2, top + ph2 + 18), 60, fill=(0, 0, 0, 150))
    img = Image.alpha_composite(img.convert("RGBA"), sh.filter(ImageFilter.GaussianBlur(26)))
    img.paste(body, (x, top), body)
    out = f"{ROOT}/store/apple/{lang}/ipad"
    os.makedirs(out, exist_ok=True)
    img.convert("RGB").save(f"{out}/{idx:02d}_{key}_2064x2752.png")

import sys

# The capture set this frame set is composed from: every language in FRAMES, and
# every screen in it, must have a capture. A dropped locale, a half-done rename
# or a capture that wrote fewer frames shrinks the set silently - the store then
# gets fewer frames than the listing expects, and nothing upstream fails.
CAP = os.path.join(ROOT, "test", "captures")
EXPECTED_CAPTURES = 80  # 8 languages x 10 screens (the frame set, counted from FRAMES)
_owed = [f"{lang}_{key}" for lang, items in FRAMES.items() for key, _, _ in items]
_missing = [n for n in _owed if not os.path.exists(os.path.join(CAP, n + ".png"))]
assert len(_owed) == EXPECTED_CAPTURES, (
    f"the frame set changed: {len(_owed)} captures owed, {EXPECTED_CAPTURES} asserted")
assert not _missing, (
    f"capture set shrank: {len(_missing)} of {EXPECTED_CAPTURES} frames missing from {CAP}: "
    + ", ".join(_missing[:8]))
mode = sys.argv[1] if len(sys.argv) > 1 else "google"
only = sys.argv[2].split(",") if len(sys.argv) > 2 else list(FRAMES)
for lang, items in FRAMES.items():
    if lang not in only:
        continue
    _LANG[0] = lang
    if mode == "ipad":
        for i, (key, hl, kw) in enumerate(ipad_items(lang), 1):
            ipad_frame(lang, i, key, hl, kw)
    elif mode == "google":
        for i, (key, hl, kw) in enumerate(items[:8], 1):
            frame(lang, i, key, hl, kw)
        feature(lang)
    else:
        for i, (key, hl, kw) in enumerate(items, 1):
            frame(lang, i, key, hl, kw, 1320, 2868, f"apple/{lang}", "png")
        wide(lang, 3840, 1646, "header_3840x1646", "png")
        wide(lang, 3840, 2560, "search_3840x2560", "png")
