#!/usr/bin/env python3
"""Builds Play Store frames from test/goldens (see test/screenshot_test.dart)."""
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT = lambda w, s: ImageFont.truetype(f"{ROOT}/assets/fonts/almarai/Almarai-{w}.ttf", s)
W, H = 1080, 1920
TOP, BOT = (10, 98, 74), (4, 36, 27)
GOLD = (243, 227, 184)

CAPTIONS = {
    "en": [("calc", "Every asset in one calculator"), ("result", "Nisab and 2.5% done for you"),
           ("tracker", "Track your date and payments"), ("tools", "Zakat al-Fitr and crops too"),
           ("learn", "A clear guide in plain words")],
    "ar": [("calc", "كل أموالك في حاسبة واحدة"), ("result", "النصاب و2.5% محسوبان لك"),
           ("tracker", "تابع تاريخ زكاتك ودفعاتك"), ("tools", "زكاة الفطر والزروع أيضًا"),
           ("learn", "دليل واضح بكلمات بسيطة")],
}

def gradient(w, h):
    img = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / (h - 1)
        d.line([(0, y), (w, y)], fill=tuple(int(TOP[i] + (BOT[i] - TOP[i]) * t) for i in range(3)))
    return img

def wrap(draw, text, font, maxw, lang):
    words, lines, cur = text.split(" "), [], ""
    for wd in words:
        t = (cur + " " + wd).strip()
        if draw.textlength(t, font=font, language=lang) <= maxw:
            cur = t
        else:
            lines.append(cur); cur = wd
    lines.append(cur)
    return lines

def frame(lang, key, caption, idx):
    img = gradient(W, H)
    d = ImageDraw.Draw(img)
    f = FONT("ExtraBold", 74)
    lines = wrap(d, caption, f, W - 160, lang)
    y = 90
    for ln in lines:
        tw = d.textlength(ln, font=f, language=lang)
        d.text(((W - tw) / 2, y), ln, font=f, fill=GOLD, language=lang)
        y += 96
    shot = Image.open(f"{ROOT}/test/goldens/{lang}_{key}.png").convert("RGB")
    pw = 820
    ph = int(pw * shot.height / shot.width)
    shot = shot.resize((pw, ph), Image.LANCZOS)
    top = 330
    bez = 16
    fw, fh = pw + bez * 2, min(ph, H - top + 60) + bez * 2
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(((W - fw) / 2, top + 14, (W + fw) / 2, top + fh + 14), 80, fill=(0, 0, 0, 120))
    img = Image.alpha_composite(img.convert("RGBA"), shadow.filter(ImageFilter.GaussianBlur(22)))
    d = ImageDraw.Draw(img)
    x0 = (W - fw) // 2
    d.rounded_rectangle((x0, top, x0 + fw, top + fh), 72, fill=(18, 22, 20))
    crop = shot.crop((0, 0, pw, fh - bez * 2))
    mask = Image.new("L", crop.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, crop.width, crop.height), 58, fill=255)
    img.paste(crop, (x0 + bez, top + bez), mask)
    os.makedirs(f"{ROOT}/store/frames", exist_ok=True)
    img.convert("RGB").save(f"{ROOT}/store/frames/{lang}_{idx}_{key}.png")

def feature(lang):
    w, h = 1024, 500
    img = gradient(w, h)
    d = ImageDraw.Draw(img)
    icon = Image.open(f"{ROOT}/assets/icon/icon.png").convert("RGB").resize((220, 220), Image.LANCZOS)
    m = Image.new("L", (220, 220), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, 220, 220), 52, fill=255)
    title = "Zakat Calculator" if lang == "en" else "حاسبة الزكاة"
    sub = "Nisab, gold, savings and more" if lang == "en" else "النصاب والذهب والمدخرات وأكثر"
    ft, fs = FONT("ExtraBold", 74), FONT("Regular", 34)
    if lang == "en":
        img.paste(icon, (90, 140), m)
        d.text((350, 170), title, font=ft, fill=GOLD, language="en")
        d.text((352, 275), sub, font=fs, fill=(220, 235, 228), language="en")
    else:
        img.paste(icon, (w - 90 - 220, 140), m)
        tw = d.textlength(title, font=ft, language="ar")
        d.text((w - 350 - tw, 160), title, font=ft, fill=GOLD, language="ar")
        sw = d.textlength(sub, font=fs, language="ar")
        d.text((w - 350 - sw, 275), sub, font=fs, fill=(220, 235, 228), language="ar")
    img.save(f"{ROOT}/store/frames/{lang}_feature_graphic.png")

for lang, items in CAPTIONS.items():
    for i, (key, cap) in enumerate(items, 1):
        frame(lang, key, cap, i)
    feature(lang)
