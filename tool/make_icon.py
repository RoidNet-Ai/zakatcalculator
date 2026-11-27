#!/usr/bin/env python3
"""App icon: warm emerald field, soft geometric ring, gold crescent and
eight-pointed star. Writes assets/icon/icon.png (1024, opaque)."""
from PIL import Image, ImageDraw, ImageFilter, ImageChops
import math, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
S, K = 1024, 3
N = S * K

def radial(n, c0, c1):
    img = Image.new("RGB", (n, n))
    px = img.load()
    cx = cy = n / 2
    mx = math.hypot(cx, cy)
    for y in range(n):
        for x in range(n):
            t = min(1, math.hypot(x - cx, y - cy * 1.1) / (mx * 0.95)) ** 1.1
            px[x, y] = tuple(int(c0[i] + (c1[i] - c0[i]) * t) for i in range(3))
    return img

base = radial(512, (28, 132, 92), (5, 48, 34)).resize((N, N), Image.BICUBIC)

# faint eight-point star pattern ring (rub el hizb) around the centre
pat = Image.new("L", (N, N), 0)
pd = ImageDraw.Draw(pat)
def star8(d, cx, cy, r, fill=None, outline=None, width=1, rot=0):
    for a in (0, 45):
        pts = [(cx + r * math.cos(math.radians(a + rot + 90 * i + 45)),
                cy + r * math.sin(math.radians(a + rot + 90 * i + 45))) for i in range(4)]
        d.polygon(pts, fill=fill, outline=outline, width=width)
c = N / 2
for r, w in ((0.36, 4),):
    star8(pd, c, c, N * r, outline=70, width=w * K)
pd.ellipse((c - N * 0.44, c - N * 0.44, c + N * 0.44, c + N * 0.44), outline=60, width=3 * K)
pat = pat.filter(ImageFilter.GaussianBlur(1.2 * K))
gold_tint = Image.new("RGB", (N, N), (232, 190, 96))
base = Image.composite(gold_tint, base, pat.point(lambda v: int(v * 0.55)))

# crescent mask
cx, cy, R = c - 0.01 * N, c + 0.005 * N, 0.255 * N
mask = Image.new("L", (N, N), 0)
ImageDraw.Draw(mask).ellipse((cx - R, cy - R, cx + R, cy + R), fill=255)
cut = Image.new("L", (N, N), 0)
r2 = R * 0.84
ox, oy = 0.105 * N, -0.04 * N
ImageDraw.Draw(cut).ellipse((cx + ox - r2, cy + oy - r2, cx + ox + r2, cy + oy + r2), fill=255)
cres = ImageChops.subtract(mask, cut)

# star inside the opening
smask = Image.new("L", (N, N), 0)
sd = ImageDraw.Draw(smask)
scx, scy = cx + 0.215 * N, cy - 0.02 * N
star8(sd, scx, scy, 0.095 * N, fill=255)
shape = ImageChops.lighter(cres, smask)

# gold gradient fill + soft shadow
grad = Image.new("RGB", (N, N))
gd = ImageDraw.Draw(grad)
for y in range(N):
    t = y / (N - 1)
    gd.line([(0, y), (N, y)], fill=tuple(int(a + (b - a) * t) for a, b in zip((250, 224, 140), (206, 150, 52))))
shadow = shape.filter(ImageFilter.GaussianBlur(14 * K)).point(lambda v: int(v * 0.5))
shadow = ImageChops.offset(shadow, 0, 10 * K)
base = Image.composite(Image.new("RGB", (N, N), (2, 26, 18)), base, shadow)
base = Image.composite(grad, base, shape)
out = base.resize((S, S), Image.LANCZOS)
out.save(os.path.join(ROOT, "assets/icon/icon.png"))
