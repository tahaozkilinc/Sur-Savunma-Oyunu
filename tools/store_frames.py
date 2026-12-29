"""Ham kareleri magaza resmine cevirir: tam ekran savas ani, ustte koyulasan zemin ve kisa baslik."""
import os, sys
from PIL import Image, ImageDraw, ImageEnhance, ImageFont
T = sys.argv[1]
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
W, H = 1290, 2796
SHOTS = ["spin", "boss", "fire", "volley", "%s_5", "%s_6"]
TEXT = {"tr": ["Suru tek parmakla savun!", "Kil Kral geldi.\nKaçmak yok!", "Gökten ateş\nyağdır!", "Ok fırtınası\nkopar!", "Kulelerini kur,\norduyu durdur!", "Her seviyede\ndaha güçlü!"],
        "en": ["Hold the wall with one thumb!", "The Clay King\nis here!", "Rain fire\nfrom the sky!", "Loose a storm\nof arrows!", "Build towers,\nstop the army!", "Stronger with\nevery level!"]}
TOP = ["1c2b52", "3a1420", "14284f", "4a1c12", "3a2a10", "1c2b52"]   # ust gecisin rengi
rgb = lambda h: tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
INK = (36, 24, 42)


def font(dr, t, size, room):
    while max(dr.textlength(x, font=ImageFont.truetype(os.environ["FONT"], size)) for x in t.split("\n")) > room:
        size -= 4
    return ImageFont.truetype(os.environ["FONT"], size)


def veil(im, col, y0, y1, top=.94):
    """Yukaridan asagi eriyen renk perdesi."""
    m = Image.new("L", (1, H))
    for y in range(H):
        k = min(max((y - y0) / (y1 - y0), 0), 1)
        m.putpixel((0, y), round(255 * top * (1 - k * k * (3 - 2 * k))))
    im.paste(Image.new("RGB", (W, H), rgb(col)), (0, 0), m.resize((W, H)))


for l in TEXT:
    d = os.path.join(ROOT, "ios", "store", {"tr": "tr", "en": "en-US"}[l])
    os.makedirs(d, exist_ok=True)
    for i, t in enumerate(TEXT[l]):
        n = SHOTS[i]
        s = Image.open("%s/%s.png" % (T, n % l if "%" in n else n)).convert("RGB")
        if i < 4:
            im = ImageEnhance.Contrast(ImageEnhance.Color(s).enhance(1.1)).enhance(1.04)
            veil(im, TOP[i], 250 if i else 420, 1000 if i else 1250)
        else:   # arayuz gorunen kareler basligin altina iner
            im = Image.new("RGB", (W, H), rgb(TOP[i]))
            im.paste(s, (0, 560))
            m = Image.new("L", (1, 90))
            for y in range(90):
                m.putpixel((0, y), round(255 * (1 - y / 89)))
            im.paste(Image.new("RGB", (W, 90), rgb(TOP[i])), (0, 560), m.resize((W, 90)))
        dr = ImageDraw.Draw(im)
        if i == 0:
            g = Image.open(os.path.join(ROOT, "assets", "ui", "logo.png")).convert("RGBA")
            w = 1130
            g = g.resize((w, round(g.height * w / g.width)), Image.LANCZOS)
            im.paste(g, ((W - w) // 2, 130), g)
            y, f = 925, font(dr, t, 104, W - 150)
        else:
            y, f = 330, font(dr, t, 158, W - 120)
        for dy, fill in ((12, INK), (0, (255, 214, 92) if i == 0 else (255, 248, 226))):
            dr.multiline_text((W / 2, y + dy), t, font=f, fill=fill, anchor="mm", align="center", spacing=-14, stroke_width=13, stroke_fill=INK)
        im.save("%s/%d.png" % (d, i + 1), optimize=True)
