"""Logo katmanlarini birlestirir: python3 art/logo_join.py KATMAN_KLASORU
assets/ui/logo_tr.png, logo_en.png, docs/logo.png ve acilis icin assets/ui/intro_*.png yazar."""
import os, sys
from PIL import Image, ImageFilter

src = sys.argv[1]
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
L = {n: Image.open(os.path.join(src, n + ".png")).convert("RGBA") for n in ("shield", "sword_l", "sword_r", "tr", "en")}


def over(base, top, blur=9, dark=.55, dy=8):
    """Ustteki katman alttakine yumusak golge dusurur (bosluga dusmez)."""
    a = Image.new("L", top.size)
    a.paste(top.getchannel("A"), (0, dy))
    a = a.filter(ImageFilter.GaussianBlur(blur)).point(lambda v: int(v * dark))
    sh = Image.new("RGBA", top.size, (20, 10, 14, 0))
    sh.putalpha(a)
    b = Image.alpha_composite(base, sh)
    b.putalpha(base.getchannel("A"))
    return Image.alpha_composite(b, top)


for t in ("tr", "en"):
    im = L["sword_l"]
    for n in ("sword_r", "shield", t):
        im = over(im, L[n])
    im.save("assets/ui/logo_%s.png" % t)
    if t == "tr":
        im.save("docs/logo.png")
for n, im in L.items():
    im.save("assets/ui/intro_%s.png" % n)
