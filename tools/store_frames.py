"""Ham kareleri basliklarla cerceveler."""
import os, sys
from PIL import Image, ImageDraw, ImageFont
T = sys.argv[1]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "ios", "store")
W, H = 1290, 2796
TEXT = {"tr": ["Suru tek parmakla\nsavun", "Dev patronlara\nkafa tut", "Üç kahraman,\nüç dövüş tarzı", "Kulelerini kur,\ndalgaya dayan", "30 bölüm,\nüç bölge"],
        "en": ["Hold the wall\nwith one thumb", "Stand up to\ngiant bosses", "Three heroes,\nthree fighting styles", "Build towers,\noutlast the wave", "30 stages,\nthree regions"]}
COL = [("ffb12e", "e8542f"), ("e8542f", "8e1f3a"), ("4b86cf", "2b3f9a"), ("6fc7ea", "3a6fc4"), ("5cb866", "1f6b4a")]
rgb = lambda h: tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
INK = (47, 32, 53)
for l in TEXT:
    d = os.path.join(OUT, {"tr": "tr", "en": "en-US"}[l])
    os.makedirs(d, exist_ok=True)
    for i, t in enumerate(TEXT[l]):
        a, b = map(rgb, COL[i])
        g = Image.new("RGB", (1, H))
        for y in range(H):
            k = y / H
            g.putpixel((0, y), tuple(round(a[c] + (b[c] - a[c]) * k) for c in range(3)))
        im = g.resize((W, H))
        dr = ImageDraw.Draw(im)
        size = 132
        while max(dr.textlength(x, font=ImageFont.truetype(os.environ["FONT"], size)) for x in t.split("\n")) > W - 130:
            size -= 4
        f = ImageFont.truetype(os.environ["FONT"], size)
        for dy, fill in ((10, INK), (0, (255, 248, 226))):
            dr.multiline_text((W / 2, 290 + dy), t, font=f, fill=fill, anchor="mm", align="center", spacing=-6, stroke_width=12, stroke_fill=INK)
        s = Image.open("%s/%s_%d.png" % (T, l, i + 1)).convert("RGB")
        w = 1090
        s = s.resize((w, round(s.height * w / s.width)), Image.LANCZOS)
        m = Image.new("L", s.size, 0)
        ImageDraw.Draw(m).rounded_rectangle((0, 0, w, s.height + 200), 90, fill=255)
        x, y = (W - w) // 2, 530
        dr.rounded_rectangle((x - 18, y - 18, x + w + 18, H + 200), 108, fill=INK)
        im.paste(s, (x, y), m)
        im.save("%s/%d.png" % (d, i + 1), optimize=True)
