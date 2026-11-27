#!/usr/bin/env python3
"""Play Store frames from test/goldens (390x844 @3x renders).
Layout follows the user's store-screenshot-prompts contract: 1080x1920 canvas,
device 70% of height with top edge at 17%, no bottom nav in the shot, a 2-4 word
benefit headline and one high-intent keyword pill (8.5% of height)."""
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
F = lambda w, s: ImageFont.truetype(f"{ROOT}/assets/fonts/almarai/Almarai-{w}.ttf", s)
W, H = 1080, 1920
DEEP, MID = (4, 40, 30), (14, 120, 90)
GOLD, GOLD_SOFT, INK = (232, 178, 58), (255, 236, 190), (6, 38, 28)
NAV_PX = 240  # bottom NavigationBar at 3x, removed from the shot

FRAMES = {
    "en": [("calc", "Zakat in Minutes", "zakat calculator"),
           ("result", "2.5% Done For You", "zakat percentage"),
           ("tracker", "Zakat Date Reminder", "zakat al mal"),
           ("tools", "Fitr and Crops Too", "fitr zakat"),
           ("learn", "Clear, Simple Guide", "nisab of zakat")],
    "ar": [("calc", "زكاتك في دقائق", "حاسبة الزكاة"),
           ("result", "النصاب محسوب لك", "حساب الزكاة"),
           ("tracker", "لا تفوّت موعد زكاتك", "زكاة المال"),
           ("tools", "زكاة الفطر والزروع", "حاسبة زكاة الفطر"),
           ("learn", "دليل بسيط وواضح", "زكاة الذهب")],
}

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
        img = Image.composite(Image.new("RGB", (w, h), (30, 160, 120)), img, g)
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

def frame(lang, idx, key, headline, kw):
    img = bg(W, H)
    d = ImageDraw.Draw(img)
    f = F("ExtraBold", 120 if lang == "en" else 132)
    while d.textlength(headline, font=f, language=lang) > W - 80:
        f = f.font_variant(size=f.size - 4)
    centered(d, headline, f, 60, GOLD_SOFT, lang)
    pill_h = 120
    pf = F("Bold", 52)
    tw = d.textlength(kw, font=pf, language=lang)
    pw = int(tw + 120)
    py = 230
    d.rounded_rectangle(((W - pw) / 2, py, (W + pw) / 2, py + pill_h), pill_h // 2, fill=GOLD)
    d.text(((W - tw) / 2, py + 20), kw, font=pf, fill=INK, language=lang)
    # phone fills ~86% of width, cropped at the bottom edge
    target_w = 930
    ratio = 1170 / (2532 - NAV_PX)
    ph = int((target_w - 28) / ratio) + 28
    body = phone(f"{ROOT}/test/goldens/{lang}_{key}.png", ph)
    top = 400
    x = (W - body.width) // 2
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle((x, top + 18, x + body.width, top + ph + 18), 76, fill=(0, 0, 0, 150))
    img = Image.alpha_composite(img.convert("RGBA"), sh.filter(ImageFilter.GaussianBlur(26)))
    img.paste(body, (x, top), body)
    os.makedirs(f"{ROOT}/store/frames", exist_ok=True)
    img.convert("RGB").save(f"{ROOT}/store/frames/{lang}_{idx}_{key}.png")

def feature(lang):
    w, h = 1024, 500
    img = bg(w, h)
    d = ImageDraw.Draw(img)
    title = "Zakat Calculator" if lang == "en" else "حاسبة الزكاة"
    sub = "Nisab, gold and savings" if lang == "en" else "النصاب والذهب والمدخرات"
    ft, fs = F("ExtraBold", 60), F("Bold", 30)
    # phone peeking from the bottom, on the side opposite the text start
    body = phone(f"{ROOT}/test/goldens/{lang}_calc.png", 700)
    px = w - 60 - body.width if lang == "en" else 60
    img = img.convert("RGBA")
    img.paste(body, (px, 70), body)
    d = ImageDraw.Draw(img)
    icon = Image.open(f"{ROOT}/assets/icon/icon.png").convert("RGB").resize((150, 150), Image.LANCZOS)
    m = Image.new("L", (150, 150), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, 150, 150), 36, fill=255)
    if lang == "en":
        img.paste(icon, (60, 90), m)
        d.text((60, 270), title, font=ft, fill=GOLD_SOFT, language="en")
        d.text((62, 360), sub, font=fs, fill=(220, 238, 230), language="en")
    else:
        img.paste(icon, (w - 60 - 150, 90), m)
        tw = d.textlength(title, font=ft, language="ar")
        d.text((w - 60 - tw, 255), title, font=ft, fill=GOLD_SOFT, language="ar")
        sw = d.textlength(sub, font=fs, language="ar")
        d.text((w - 60 - sw, 380), sub, font=fs, fill=(220, 238, 230), language="ar")
    img.convert("RGB").save(f"{ROOT}/store/frames/{lang}_feature_graphic.png")

for lang, items in FRAMES.items():
    for i, (key, hl, kw) in enumerate(items, 1):
        frame(lang, i, key, hl, kw)
    feature(lang)
