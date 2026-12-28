"""Dusmanlar ve koylu okcu. Kil ve buz kabilesi: canlanmis comlek savascilar.
Kullanim: python art/units.py [ad ...]      Cikti: build/units/*.glb
Sonra: godot --headless --path . -s tools/import_units.gd
Uzuvlar (legL, legR, armL, armR) UV'ye yazilir; yuruyusu ve vurusu ekran karti oynatir."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "build", "units")
S, C = math.sin, math.cos
LIMB = {"legL": 1, "legR": 2, "armL": 3, "armR": 4}
B = "b"
CLAY, CLAY_D, CLAY_L = hexc("d9573c"), hexc("9c3529"), hexc("ee8a63")
CREAM, DARK, LEATHER = hexc("f3dcae"), hexc("33222c"), hexc("7a4a30")
WOOD, WOOD_D = hexc("9a6440"), hexc("6a4430")
STEEL, STEEL_D = hexc("bcc8dc", .8), hexc("76849f", .8)
GOLD, GOLD_D = hexc("ffc23a", .8), hexc("d9902a", .8)
EYE, PUPIL = hexc("ffe35a", .5), hexc("41202a")
LAVA = hexc("ff9a3a", .5)
ICE, ICE_D, ICE_L = hexc("86c8ec"), hexc("3f78bd"), hexc("c8f0ff")
SHARD, FROST, SNOW = hexc("a8f0ff", .5), hexc("7cdcff", .5), hexc("f2f8ff")
STONE, STONE_D = hexc("a9a4b0"), hexc("7c788a")


def side(s, kind):
    return kind + ("L" if s > 0 else "R")


def eyes(m, y, z, dx=.13, k=1.0, eye=EYE, brow=CLAY_D, tilt=20, socket=PUPIL):
    for s in (-1, 1):
        m.ball((s * dx, y + .02 * k, z), .098 * k, socket, B, scale=(1.05, .5, .95), seg=10, rings=6)
        m.ball((s * dx, y - .02 * k, z), .076 * k, eye, B, scale=(1, .5, .95), seg=10, rings=6)
        m.ball((s * dx * .86, y - .052 * k, z - .006), .03 * k, socket, B, scale=(.8, .5, 1.3), seg=6, rings=4)
        m.box((s * dx * 1.04, y - .035 * k, z + .088 * k), (.21 * k, .09 * k, .058 * k), brow, B, rot=(0, -s * tilt, s * 10), bevel=.02 * k, seg=1)


def grin(m, y, z, w=.2, teeth=4, col=PUPIL, tusk=0.0):
    m.ball((0, y, z), w * .5, col, B, scale=(1, .28, .42), seg=12, rings=6)
    for i in range(teeth):
        x = (i - (teeth - 1) / 2) * w * .8 / teeth
        m.lathe((x, y - w * .11, z + w * .15), [(w * .09, 0), (0, -w * .2)], CREAM, B, seg=4)
    for s in (-1, 1):
        if tusk:
            m.lathe((s * w * .46, y - .02, z - w * .1), [(tusk * .32, 0), (tusk * .26, tusk * .5), (0, tusk)], CREAM, B, rot=(8, s * 14, 0), seg=7)


def feet(m, dx, r, col, sole=DARK, hip=.3, leg=None):
    for s in (-1, 1):
        w = side(s, "leg")
        m.tube([(s * dx, 0, hip), (s * dx, 0, r * .8)], (r * .72, r * .66), leg or col, w, seg=8, steps=1)
        m.ball((s * dx, -r * .3, r * .62), r, col, w, scale=(.92, 1.35, .68), seg=10, rings=6)
        m.box((s * dx, -r * .3, .02), (r * 1.75, r * 2.6, .04), sole, w, bevel=0)


def arm(m, s, sh, hand, r, col, glove, cuff=None):
    w = side(s, "arm")
    mid = ((sh[0] + hand[0]) / 2 + s * r * .7, (sh[1] + hand[1]) / 2 + r * .3, (sh[2] + hand[2]) / 2 - r * .2)
    m.tube([sh, mid, hand], (r, r * .92, r * .8), col, w, seg=8, steps=2)
    m.ball(hand, r * 1.25, glove, w, seg=10, rings=7)
    m.ball((hand[0] - s * r * .9, hand[1] - r * .5, hand[2] + r * .2), r * .5, glove, w, seg=6, rings=4)
    if cuff:
        p = Vector(mid).lerp(Vector(hand), .62)
        m.ball(p, r * 1.18, cuff, w, scale=(1, 1, .55), seg=10, rings=5)


def zigzag(m, r, z, h, col, n=9, y=1.0):
    """Comlek deseni: govdeyi saran ucgenler."""
    for i in range(n):
        a = math.tau * i / n
        m.lathe((S(a) * r, -C(a) * r * y, z), [(h * .62, 0), (0, h)], col, B, scale=(1, .28, 1), rot=(0, 0, math.degrees(a)), seg=4)


def pot(m, prof, col, band=CREAM, bz=.42, br=.44, seg=16, pattern=True, y=.94):
    m.lathe((0, 0, 0), prof, col, B, scale=(1, y, 1), seg=seg, grad=.08)
    m.lathe((0, 0, bz), [(br - .03, 0), (br + .015, .02), (br + .012, .085), (br - .03, .105)], band, B, scale=(1, y, 1), seg=seg)
    if pattern:
        zigzag(m, br - .012, bz + .1, .1, band, y=y)


def spear(m, x, y, z0, z1, tip=STEEL, r=.032, w="armR", tilt=0):
    m.tube([(x, y, z0), (x, y, z1)], (r, r), WOOD_D, w, seg=6, steps=1)
    m.lathe((x, y, z1), [(.035, -.05), (.05, -.01), (.045, .03)], GOLD_D, w, seg=8)
    m.lathe((x, y, z1), [(.03, .02), (.095, .1), (0, .36)], tip, w, scale=(1, .45, 1), seg=6, smooth=False)


def shards(m, spots, col, w=B, seg=5):
    """(x, y, z, yaricap, boy, rx, ry)"""
    for x, y, z, r, h, rx, ry in spots:
        m.lathe((x, y, z), [(r * .7, -h * .12), (r, h * .22), (0, h)], col, w, rot=(rx, ry, 0), seg=seg, smooth=False)


# ---------------------------------------------------------------- kil askerler
BODY = [(.0, .16), (.2, .17), (.36, .28), (.43, .44), (.4, .6), (.27, .74), (.2, .8)]


def clay_soldier():
    m = Model("clay_soldier")
    feet(m, .17, .125, CLAY_D)
    pot(m, BODY, CLAY)
    m.ball((0, -.01, .98), .3, CLAY_L, B, scale=(1.05, .95, .92), seg=14, rings=9, grad=.05)
    eyes(m, -.27, .98)
    grin(m, -.27, .845, .19, 3)
    # Testi agzindan migfer, iki kulp.
    m.lathe((0, .01, 1.07), [(.31, -.02), (.335, .03), (.31, .12), (.2, .23), (.13, .28), (.125, .35), (.19, .42), (.15, .42), (0, .36)], CLAY_D, B, seg=14)
    m.lathe((0, .01, 1.07), [(.32, -.035), (.36, -.01), (.355, .035), (.32, .055)], CREAM, B, seg=14)
    for s in (-1, 1):
        m.tube([(s * .3, .01, 1.16), (s * .4, .01, 1.27), (s * .29, .01, 1.38), (s * .14, .01, 1.36)], (.032, .038, .036, .03), CLAY_D, B, seg=6, up=(0, 1, 0), steps=2)
    m.tube([(.3, -.2, .72), (0, -.42, .55), (-.32, -.24, .4)], (.032,) * 3, LEATHER, B, seg=6, steps=2)
    arm(m, 1, (.36, 0, .68), (.46, -.24, .52), .085, CLAY_L, CLAY_L)
    arm(m, -1, (-.36, 0, .68), (-.47, -.2, .55), .085, CLAY_L, CLAY_L, LEATHER)
    spear(m, -.47, -.23, .12, 1.28)
    # Yuvarlak kalkan
    m.lathe((.5, -.35, .54), [(0, -.03), (.27, -.03), (.29, .01), (.25, .035), (.1, .06), (0, .07)], WOOD, "armL", rot=(90, 0, 24), seg=14)
    m.lathe((.5, -.35, .54), [(.25, -.02), (.3, -.035), (.31, .02), (.255, .05)], STEEL_D, "armL", rot=(90, 0, 24), seg=14)
    m.ball((.527, -.415, .54), .085, STEEL, "armL", seg=8, rings=5)
    return m


def clay_runner():
    m = Model("clay_runner")
    OR, OD, OL = hexc("e08a3e"), hexc("a85c28"), hexc("f3b074")
    feet(m, .15, .11, OD, hip=.34)
    m.lathe((0, .02, 0), [(0, .24), (.18, .25), (.29, .36), (.32, .5), (.28, .64), (.19, .74)], OR, B, rot=(8, 0, 0), scale=(1, .9, 1), seg=14, grad=.08)
    m.lathe((0, .02, 0), [(.3, .4), (.335, .42), (.33, .5), (.3, .52)], LEATHER, B, rot=(8, 0, 0), scale=(1, .92, 1), seg=14)
    m.box((0, -.36, .43), (.1, .04, .09), GOLD, B, bevel=.02, seg=1)
    m.ball((0, -.1, .94), .27, OL, B, scale=(1.05, .98, .9), seg=14, rings=9)
    m.ball((0, -.34, .87), .1, CREAM, B, scale=(1, 1.1, .75), seg=10, rings=6)
    m.ball((0, -.45, .9), .035, DARK, B, seg=6, rings=4)
    eyes(m, -.33, .98, dx=.12, k=.9, brow=OD, tilt=24)
    # Tilki kulaklari ve goz bandi
    for s in (-1, 1):
        m.lathe((s * .17, -.05, 1.1), [(.1, 0), (.085, .14), (0, .38)], OR, B, rot=(-14, s * 24, 0), scale=(1, .55, 1), seg=8)
        m.lathe((s * .172, -.09, 1.12), [(.06, 0), (.05, .1), (0, .27)], hexc("5b2f28"), B, rot=(-14, s * 24, 0), scale=(1, .4, 1), seg=6)
    m.lathe((0, -.09, 1.03), [(.26, .02), (.285, .03), (.27, .11), (.24, .12)], hexc("c23a34"), B, seg=14)
    for s in (-1, 1):
        m.tube([(s * .03, .17, 1.08), (s * .09, .33, 1.05), (s * .13, .5, .93)], (.05, .045, .012), hexc("c23a34"), B, seg=6, flat=.35, steps=2)
    m.tube([(0, .28, .42), (0, .5, .46), (.03, .66, .66), (.02, .66, .84)], (.05, .1, .1, .008), OR, B, seg=8, steps=2)
    m.ball((.022, .665, .76), .075, CREAM, B, scale=(1, 1, 1.4), seg=8, rings=5)
    for s in (-1, 1):
        arm(m, s, (s * .27, -.02, .66), (s * .42, -.24, .52), .07, OL, OL, LEATHER)
        w = side(s, "arm")
        m.box((s * .43, -.3, .53), (.05, .05, .13), GOLD_D, w, rot=(80, 0, 0), bevel=.01, seg=1)
        m.plate([(-.05, 0), (-.045, .2), (.035, .36), (.05, .18), (.045, 0)], .035, STEEL, w, loc=(s * .43, -.32, .53), rot=(84, 0, 0), bevel=0)
    return m


def clay_shield():
    m = Model("clay_shield")
    feet(m, .18, .14, STEEL_D, hip=.32, leg=CLAY_D)
    pot(m, [(r * 1.06, z * 1.02) for r, z in BODY], CLAY_D, bz=.38, br=.45, pattern=False)
    m.lathe((0, 0, 0), [(.47, .5), (.475, .58), (.42, .7), (.31, .82), (.2, .86)], STEEL_D, B, scale=(1, .94, 1), seg=16)
    m.ball((0, -.01, 1.02), .29, CLAY_L, B, seg=12, rings=8)
    eyes(m, -.27, 1.0, tilt=14)
    # Kapali migfer: goz yarigi, burunluk, tepelik
    m.lathe((0, .01, 1.02), [(.33, .06), (.345, .1), (.32, .22), (.2, .33), (0, .37)], STEEL, B, seg=16)
    m.lathe((0, .01, 1.02), [(.335, .05), (.365, .06), (.365, .12), (.335, .13)], GOLD, B, seg=16)
    for s in (-1, 1):
        m.plate([(-.11, .1), (.1, .1), (.08, -.2), (-.04, -.24)], .04, STEEL, B, loc=(s * .27, -.17, 1.0), rot=(0, 0, s * 58), bevel=0)
        m.ball((s * .42, 0, .76), .17, STEEL, side(s, "arm"), scale=(1, 1, .8), seg=12, rings=7)
        m.ball((s * .42, 0, .72), .18, GOLD_D, side(s, "arm"), scale=(1, 1, .3), seg=12, rings=4)
    m.box((0, -.34, 1.03), (.06, .05, .22), STEEL, B, bevel=.015, seg=1)
    m.plate([(-.24, 0), (-.2, .16), (0, .24), (.22, .16), (.32, -.04), (.2, .04), (0, .08), (-.14, .04)], .08, hexc("d8493c"), B, loc=(0, .02, 1.34), rot=(0, 0, 90), bevel=.02)
    arm(m, 1, (.42, 0, .7), (.34, -.34, .56), .09, CLAY_L, STEEL_D)
    arm(m, -1, (-.42, 0, .7), (-.52, -.2, .56), .09, CLAY_L, STEEL_D)
    # Boy kalkani
    sh = [(-.3, .46), (0, .53), (.3, .46), (.33, 0), (.24, -.36), (0, -.5), (-.24, -.36), (-.33, 0)]
    m.plate(sh, .07, STEEL_D, "armL", loc=(.16, -.47, .62), rot=(0, 0, 8), bevel=.012, dome=.07, scale=1.05)
    m.plate(sh, .07, hexc("7489b8"), "armL", loc=(.166, -.5, .62), rot=(0, 0, 8), bevel=0, dome=.08, scale=.86)
    m.plate([(0, .2), (.13, 0), (0, -.2), (-.13, 0)], .05, GOLD, "armL", loc=(.176, -.6, .62), rot=(0, 0, 8), bevel=.012, dome=.03)
    # Topuz
    m.tube([(-.53, -.22, .36), (-.53, -.25, .98)], (.032, .032), WOOD_D, "armR", seg=6, steps=1)
    m.ball((-.53, -.255, 1.06), .115, STEEL_D, "armR", seg=10, rings=6)
    for i in range(6):
        a = math.tau * i / 6
        m.lathe((-.53 + S(a) * .1, -.255 - C(a) * .1, 1.06), [(.035, 0), (0, .09)], STEEL, "armR", rot=(90, 0, math.degrees(a)), seg=4)
    return m


def clay_thrower():
    m = Model("clay_thrower")
    GR, GD = hexc("6f8f43"), hexc("4d6a32")
    feet(m, .17, .12, LEATHER)
    pot(m, BODY, hexc("cf7a45"), band=GD, bz=.36, br=.43, pattern=False)
    m.lathe((0, 0, 0), [(.42, .5), (.45, .52), (.41, .66), (.27, .8), (.2, .83)], GR, B, scale=(1, .95, 1), seg=16, wave=lambda a, t: 1 + .05 * (1 - t) * C(a * 8))
    m.ball((0, -.01, .97), .28, hexc("eea873"), B, seg=14, rings=9)
    eyes(m, -.26, .95, brow=hexc("7a4426"), tilt=12)
    grin(m, -.26, .83, .16, 2)
    # Genis hasir sapka
    m.lathe((0, .01, 1.05), [(.2, .02), (.5, -.035), (.52, -.01), (.3, .09), (.2, .22), (.1, .27), (0, .28)], hexc("d8b566"), B, rot=(-6, 0, 0), seg=18, wave=lambda a, t: 1 + .035 * C(a * 5))
    m.lathe((0, .01, 1.05), [(.3, .075), (.315, .085), (.285, .13), (.26, .14)], hexc("b5402f"), B, rot=(-6, 0, 0), seg=16)
    # Sirtta tas torbasi
    m.ball((0, .4, .62), .27, LEATHER, B, scale=(1.1, .8, 1), seg=12, rings=8)
    for x, y, z, r in ((-.1, .38, .9, .11), (.1, .42, .88, .12), (0, .3, .93, .1)):
        m.ball((x, y, z), r, STONE, B, seg=7, rings=5, smooth=False)
    m.tube([(.24, .2, .85), (.3, -.2, .7), (.12, -.42, .5)], (.03,) * 3, LEATHER, B, seg=6, steps=2)
    arm(m, 1, (.36, 0, .68), (.44, -.24, .5), .085, hexc("eea873"), hexc("eea873"), GD)
    arm(m, -1, (-.36, 0, .7), (-.56, -.12, .95), .085, hexc("eea873"), hexc("eea873"), GD)
    m.ball((-.58, -.16, 1.13), .18, STONE_D, "armR", scale=(1.05, 1, .92), seg=8, rings=6, smooth=False)
    return m


def clay_bomber():
    m = Model("clay_bomber")
    IRON, IL = hexc("463f58"), hexc("6d6685", .8)
    feet(m, .17, .125, LEATHER, hip=.3)
    m.ball((0, 0, .68), .47, IRON, B, scale=(1, .97, .97), seg=20, rings=13, grad=.12)
    m.lathe((0, 0, .5), [(.44, 0), (.485, .015), (.488, .085), (.46, .1)], hexc("cf4a34"), B, scale=(1, .97, 1), seg=20)
    for i in range(8):
        a = math.tau * (i + .5) / 8
        m.ball((S(a) * .485, -C(a) * .47, .55), .035, GOLD, B, seg=6, rings=4)
    m.ball((-.2, -.27, .95), .1, hexc("8d86a8"), B, scale=(1.2, .4, .7), rot=(-40, 0, -25), seg=8, rings=5)
    eyes(m, -.43, .8, dx=.155, k=1.2, brow=hexc("241c30"), tilt=-14)
    grin(m, -.45, .62, .26, 5)
    m.lathe((0, 0, 1.1), [(.2, 0), (.2, .07), (.15, .1), (.13, .08), (0, .08)], IL, B, seg=14)
    m.tube([(0, 0, 1.16), (.02, 0, 1.28), (.1, .02, 1.36), (.15, .03, 1.45)], (.028, .028, .026, .024), CREAM, B, seg=6, steps=2)
    shards(m, [(.16, .03, 1.45, .075, .24, 0, 12), (.2, .03, 1.44, .05, .16, 0, 60), (.1, .03, 1.45, .05, .15, 0, -45)], LAVA)
    m.ball((.16, .03, 1.48), .065, hexc("fff0a0", .5), B, seg=8, rings=5)
    for s in (-1, 1):
        arm(m, s, (s * .42, -.02, .74), (s * .56, -.24, .84), .075, CLAY_L, hexc("e8a04a"), LEATHER)
    return m


def clay_shaman():
    m = Model("clay_shaman")
    P, PD, MASK = hexc("7a48b8"), hexc("4f2c84"), hexc("f0dfc0")
    G = hexc("7dffb0", .5)
    wave = lambda a, t: 1 + .08 * (1 - t) * C(a * 7)
    m.lathe((0, 0, 0), [(0, .05), (.46, .04), (.42, .2), (.33, .5), (.27, .78), (.17, .9)], P, B, seg=21, wave=wave, grad=.12)
    m.lathe((0, 0, 0), [(.44, .035), (.485, .03), (.465, .12), (.43, .13)], GOLD_D, B, seg=21, wave=wave)
    m.plate([(-.1, .28), (.1, .28), (.13, -.3), (0, -.38), (-.13, -.3)], .03, hexc("d9c4f2"), B, loc=(0, -.37, .5), rot=(-13, 0, 0), bevel=0)
    m.plate([(0, .1), (.07, 0), (0, -.1), (-.07, 0)], .03, G, B, loc=(0, -.405, .44), rot=(-13, 0, 0), bevel=0)
    # Omuz postu ve boncuklar
    m.lathe((0, 0, 0), [(.42, .7), (.4, .78), (.27, .92), (.16, .96)], PD, B, seg=18, wave=lambda a, t: 1 + .1 * (1 - t) * C(a * 9))
    for i in range(7):
        a = -1.1 + 2.2 * i / 6
        m.ball((S(a) * .3, -C(a) * .31, .8 - .05 * C(a)), .042, GOLD if i % 2 else CREAM, B, seg=6, rings=4)
    m.ball((0, .03, 1.12), .29, PD, B, seg=14, rings=9)
    # Tahta maske, isikli goz, boynuz
    m.plate([(-.2, .2), (0, .25), (.2, .2), (.23, 0), (.13, -.23), (0, -.29), (-.13, -.23), (-.23, 0)], .06, MASK, B, loc=(0, -.22, 1.12), bevel=.012, dome=.09)
    for s in (-1, 1):
        m.ball((s * .095, -.32, 1.15), .055, PUPIL, B, scale=(1.2, .5, .8), rot=(0, -s * 20, 0), seg=8, rings=5)
        m.ball((s * .095, -.345, 1.15), .036, G, B, scale=(1.2, .5, .8), rot=(0, -s * 20, 0), seg=8, rings=5)
        m.plate([(-.025, .07), (.025, .07), (0, -.07)], .03, hexc("c0463a"), B, loc=(s * .12, -.31, 1.0), rot=(0, 0, s * 25), bevel=0)
        m.tube([(s * .2, .02, 1.3), (s * .36, .04, 1.4), (s * .42, 0, 1.58), (s * .34, -.05, 1.72)], (.065, .06, .042, .006), CREAM, B, seg=7, steps=2)
    m.plate([(-.03, .1), (.03, .1), (.045, -.06), (-.045, -.06)], .04, hexc("d6bd94"), B, loc=(0, -.335, 1.1), bevel=0)
    for i, x in enumerate((-.1, 0, .1)):
        m.plate([(-.035, 0), (.035, 0), (.045, .16), (0, .28), (-.045, .16)], .02, (hexc("3fb98c"), hexc("e8b13c"), hexc("3fb98c"))[i], B, loc=(x, .02, 1.36), rot=(-14, x * 130, 0), bevel=0)
    arm(m, 1, (.27, 0, .8), (.42, -.27, .72), .08, P, hexc("d98a5e"), GOLD_D)
    arm(m, -1, (-.27, 0, .8), (-.45, -.2, .74), .08, P, hexc("d98a5e"), GOLD_D)
    m.tube([(-.46, -.23, .04), (-.45, -.23, .7), (-.47, -.23, 1.3)], (.03, .034, .036), WOOD_D, "armR", seg=6, steps=2)
    for s in (-1, 1):
        m.tube([(-.47, -.23, 1.26), (-.47 + s * .13, -.23, 1.38), (-.47 + s * .1, -.23, 1.56)], (.036, .034, .008), WOOD_D, "armR", seg=6, steps=2)
    m.lathe((-.47, -.23, 1.47), [(0, -.15), (.09, 0), (0, .19)], G, "armR", seg=6, smooth=False)
    return m


# ---------------------------------------------------------------- iri kil
def giant(m, col, dark, light, face_eye=EYE):
    for s in (-1, 1):
        w = side(s, "leg")
        m.tube([(s * .36, 0, .5), (s * .37, 0, .14)], (.27, .24), dark, w, seg=12, steps=2)
        m.ball((s * .37, -.09, .14), .27, dark, w, scale=(1, 1.25, .62), seg=12, rings=7)
        for t in (-1, 0, 1):
            m.ball((s * .37 + t * .14, -.39, .09), .075, CREAM, w, scale=(1, .9, .9), seg=6, rings=4)
    m.lathe((0, 0, 0), [(0, .32), (.42, .34), (.74, .56), (.88, .86), (.84, 1.16), (.62, 1.42), (.42, 1.53)], col, B, scale=(1, .93, 1), seg=24, grad=.1)


def big_arm(m, s, col, fist, r=.2, hand=(1.06, -.22, .5), sh=(.84, 0, 1.2), cuff=GOLD_D):
    w = side(s, "arm")
    h = (s * hand[0], hand[1], hand[2])
    m.tube([(s * sh[0], sh[1], sh[2]), (s * (hand[0] + .1), .02, (sh[2] + hand[2]) / 2 + .05), h], (r * 1.1, r, r * .95), col, w, seg=12, steps=3)
    m.ball(h, r * 1.45, fist, w, scale=(1, 1.1, 1), seg=14, rings=9)
    for i in range(3):
        m.ball((h[0] + (i - 1) * r * .62, h[1] - r * 1.35, h[2] + r * .1), r * .42, fist, w, seg=7, rings=5)
    p = Vector((s * (hand[0] + .1), .02, (sh[2] + hand[2]) / 2 + .05)).lerp(Vector(h), .5)
    m.lathe(p, [(r * 1.02, -.09), (r * 1.28, -.07), (r * 1.28, .07), (r * 1.02, .09)], cuff, w, rot=(24, 0, 0), seg=12)


def cracks(m, r, col, spots):
    """Govdede parlayan catlaklar: (aci, z, boy, egim)"""
    for a, z, h, t in spots:
        m.plate([(-.02, h / 2), (.035, h * .18), (.0, h * .05), (.04, -h / 2), (-.035, -h * .1), (0, 0)], .05, col, B, loc=(S(a) * r, -C(a) * r * .93, z), rot=(0, t, math.degrees(a)), bevel=0)


def clay_brute():
    m = Model("clay_brute")
    giant(m, CLAY, CLAY_D, CLAY_L)
    # Testi agzi
    m.lathe((0, .02, 0), [(.42, 1.5), (.45, 1.56), (.6, 1.68), (.58, 1.74), (.46, 1.7), (.36, 1.55), (0, 1.5)], CLAY_D, B, seg=20)
    for z in (.62,):
        m.lathe((0, 0, z), [(.78, 0), (.865, .03), (.89, .13), (.84, .17)], CREAM, B, scale=(1, .93, 1), seg=24)
    zigzag(m, .855, .78, .13, CREAM, n=14, y=.93)
    eyes(m, -.72, 1.2, dx=.24, k=1.75, brow=CLAY_D, tilt=20)
    grin(m, -.8, .94, .5, 4, tusk=.2)
    for s in (-1, 1):
        big_arm(m, s, CLAY_L, CLAY_D)
        m.ball((s * .84, 0, 1.2), .29, CLAY, side(s, "arm"), seg=14, rings=9)
        m.tube([(s * .8, 0, 1.4), (s * 1.0, 0, 1.56), (s * 1.02, -.04, 1.78)], (.12, .09, .008), CREAM, side(s, "arm"), seg=8, steps=2)
    cracks(m, .8, LAVA, [(1.5, 1.2, .36, 20), (-1.2, .52, .3, -30), (2.5, 1.0, .5, 10), (-2.4, 1.1, .4, -15)])
    return m


def clay_captain():
    m = Model("clay_captain")
    R, RD = hexc("c4433a"), hexc("7d2830")
    giant(m, R, RD, CLAY_L)
    # Gogus zirhi, kemer
    m.lathe((0, 0, 0), [(.89, .9), (.905, 1.0), (.86, 1.2), (.64, 1.45), (.45, 1.56)], STEEL_D, B, scale=(1, .95, 1), seg=24)
    m.lathe((0, 0, .72), [(.84, 0), (.92, .02), (.93, .14), (.87, .17)], LEATHER, B, scale=(1, .93, 1), seg=24)
    m.box((0, -.87, .8), (.26, .08, .22), GOLD, B, bevel=.04)
    m.lathe((0, 0, 0), [(.86, .87), (.93, .88), (.93, .95), (.88, .97)], GOLD, B, scale=(1, .95, 1), seg=24)
    # Bas ve sorguclu migfer
    m.ball((0, -.1, 1.72), .4, CLAY_L, B, seg=16, rings=11)
    eyes(m, -.46, 1.72, dx=.16, k=1.25, brow=RD, tilt=20)
    m.ball((0, -.4, 1.52), .24, RD, B, scale=(1.2, .6, .8), seg=12, rings=8)
    grin(m, -.53, 1.55, .26, 4, tusk=.13)
    m.lathe((0, -.08, 1.78), [(.42, .06), (.45, .1), (.42, .26), (.26, .42), (0, .47)], STEEL, B, seg=18)
    m.lathe((0, -.08, 1.78), [(.43, .04), (.48, .06), (.48, .13), (.43, .15)], GOLD, B, seg=18)
    for s in (-1, 1):
        m.tube([(s * .4, -.08, 1.96), (s * .62, -.1, 2.02), (s * .7, -.16, 2.24)], (.09, .075, .008), CREAM, B, seg=8, steps=2)
    m.plate([(-.34, -.1), (-.3, .16), (0, .34), (.34, .24), (.52, -.16), (.34, .02), (0, .1), (-.2, .02)], .12, hexc("7a3fb0"), B, loc=(0, -.02, 2.2), rot=(0, 0, 90), bevel=.025)
    for s in (-1, 1):
        big_arm(m, s, CLAY_L, RD)
        w = side(s, "arm")
        m.lathe((s * .86, 0, 1.2), [(.36, -.1), (.4, -.07), (.37, .1), (.22, .25), (0, .3)], STEEL, w, rot=(0, s * 24, 0), seg=16)
        m.lathe((s * .86, 0, 1.2), [(.38, -.12), (.43, -.09), (.42, -.02), (.38, -.01)], GOLD, w, rot=(0, s * 24, 0), seg=16)
        m.lathe((s * .98, 0, 1.44), [(.08, 0), (0, .26)], GOLD, w, rot=(0, s * 24, 0), seg=7)
    # Pelerin
    P, PD = hexc("7a3fb0"), hexc("55287e")
    at = lambda u, v: Vector(((u - .5) * (1.3 + .5 * v), .72 + .3 * v - .5 * (u - .5) ** 2 + .05 * v * C(u * 22), 1.5 - 1.25 * v))
    m.sheet(at, 13, 6, .05, P, B, grad=.15)
    m.sheet(lambda u, v: at(u, .9 + .12 * v), 13, 2, .08, GOLD_D, B)
    # Satir
    m.tube([(-1.08, -.28, .3), (-1.08, -.42, .95)], (.055, .055), WOOD_D, "armR", seg=8, steps=1)
    m.plate([(-.1, 0), (-.13, .7), (.05, .86), (.3, .8), (.34, .2), (.1, .06), (.08, 0)], .08, STEEL, "armR", loc=(-1.08, -.42, .92), rot=(12, 0, 78), bevel=.02)
    m.box((-1.08, -.41, .93), (.13, .2, .09), GOLD, "armR", rot=(12, 0, 0), bevel=.02, seg=1)
    return m


def boss_king():
    m = Model("boss_king")
    R, RD = hexc("cf4436"), hexc("852630")
    k = 1.22
    for s in (-1, 1):
        w = side(s, "leg")
        m.tube([(s * .4, 0, .62), (s * .42, 0, .16)], (.32, .28), RD, w, seg=12, steps=2)
        m.ball((s * .42, -.13, .15), .31, GOLD_D, w, scale=(1, 1.35, .62), seg=14, rings=8)
        m.lathe((s * .42, 0, .32), [(.28, 0), (.33, .02), (.33, .09), (.28, .11)], GOLD, w, seg=14)
    m.lathe((0, 0, 0), [(0, .42), (.55, .44), (.92, .7), (1.05, 1.05), (.98, 1.45), (.72, 1.78), (.45, 1.95)], R, B, scale=(1, .93, 1), seg=28, grad=.1)
    # Gobek plakasi ve kemer
    m.lathe((0, 0, .72), [(.93, 0), (1.05, .03), (1.1, .2), (1.04, .24)], GOLD, B, scale=(1, .93, 1), seg=28)
    m.box((0, -1.02, .84), (.42, .12, .36), GOLD_D, B, bevel=.06)
    m.lathe((0, -1.09, .84), [(0, -.02), (.13, 0), (.08, .07), (0, .08)], hexc("ff5a4a", .5), B, rot=(90, 0, 0), seg=8, smooth=False)
    m.plate([(-.3, .3), (.3, .3), (.36, 0), (0, -.34), (-.36, 0)], .07, GOLD_D, B, loc=(0, -.9, 1.36), rot=(-16, 0, 0), bevel=.02, dome=.08)
    zigzag(m, 1.03, .96, .15, CREAM, n=16, y=.93)
    # Kurk yaka
    for i in range(14):
        a = math.tau * i / 14
        m.ball((S(a) * .62, -C(a) * .56, 1.8 + .03 * (i % 2)), .18, SNOW if i % 3 else hexc("4a3a48"), B, seg=8, rings=6)
    # Bas, sakal, tac
    m.ball((0, -.14, 2.16), .46, CLAY_L, B, scale=(1.05, 1, .95), seg=20, rings=13)
    eyes(m, -.57, 2.22, dx=.18, k=1.4, brow=SNOW, tilt=22)
    m.ball((0, -.64, 2.1), .1, CLAY, B, scale=(1.1, .9, .9), seg=10, rings=7)
    for i, (x, l) in enumerate(((-.3, .28), (-.16, .42), (0, .52), (.16, .42), (.3, .28))):
        m.tube([(x, -.46, 2.04), (x * 1.1, -.72, 1.86), (x * .8, -.74, 1.84 - l)], (.13, .12, .012), lum(SNOW, .97 if i % 2 else .9), B, seg=8, steps=2)
    for s in (-1, 1):
        m.tube([(0, -.66, 2.03), (s * .16, -.68, 2.0), (s * .36, -.5, 1.94)], (.05, .07, .01), SNOW, B, seg=8, steps=2)
    m.lathe((0, -.12, 2.42), [(.42, 0), (.49, .02), (.5, .16), (.46, .18), (.4, .1)], GOLD, B, seg=20)
    for i in range(8):
        a = math.tau * i / 8
        m.lathe((S(a) * .47, -.12 - C(a) * .47, 2.56), [(.12, 0), (.1, .06), (0, .4 if i % 2 == 0 else .26)], GOLD, B, scale=(1, 1, 1), rot=(10 * C(a), 10 * S(a), 0), seg=5)
        m.ball((S(a) * .5, -.12 - C(a) * .5, 2.5), .06, hexc("59d8ff", .5) if i % 2 else hexc("ff5a5a", .5), B, seg=6, rings=4)
    for s in (-1, 1):
        big_arm(m, s, CLAY_L, RD, r=.24, hand=(1.26, -.26, .66), sh=(.98, 0, 1.56), cuff=GOLD)
        w = side(s, "arm")
        m.lathe((s * 1.02, 0, 1.58), [(.42, -.12), (.48, -.08), (.44, .12), (.27, .3), (0, .36)], GOLD, w, rot=(0, s * 26, 0), seg=18)
        m.lathe((s * 1.02, 0, 1.58), [(.44, -.15), (.51, -.11), (.5, -.03), (.45, -.02)], RD, w, rot=(0, s * 26, 0), seg=18)
        for t in (-1, 0, 1):
            m.lathe((s * 1.16, t * .2, 1.84), [(.075, 0), (0, .3)], CREAM, w, rot=(t * -24, s * 30, 0), seg=6)
    P = hexc("9c2f4a")
    at = lambda u, v: Vector(((u - .5) * (1.7 + .7 * v), .8 + .42 * v - .7 * (u - .5) ** 2 + .06 * v * C(u * 25), 1.85 - 1.6 * v))
    m.sheet(at, 17, 7, .06, P, B, grad=.15)
    m.sheet(lambda u, v: at(u, .9 + .12 * v), 17, 2, .14, SNOW, B)
    # Dikenli gurz
    m.tube([(-1.28, -.3, .34), (-1.3, -.46, 1.3)], (.07, .07), WOOD_D, "armR", seg=8, steps=1)
    m.lathe((-1.3, -.45, 1.24), [(.08, -.06), (.12, 0), (.1, .06)], GOLD, "armR", seg=10)
    m.ball((-1.31, -.5, 1.62), .33, STEEL_D, "armR", seg=16, rings=10)
    for d in [Vector(v).normalized() for v in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (1, 1, 1), (-1, 1, 1), (1, -1, 1), (-1, -1, 1), (1, -1, -1), (-1, -1, -1), (1, 1, -1), (-1, 1, -1))]:
        r = d.to_track_quat("Z", "Y").to_euler()
        m.lathe(Vector((-1.31, -.5, 1.62)) + d * .29, [(.09, 0), (0, .25)], GOLD, "armR", rot=[math.degrees(q) for q in r], seg=6)
    return m


def boss_bull():
    m = Model("boss_bull")
    F, FD, HOOF = hexc("5b3f46"), hexc("3a2831"), hexc("d9a24a", .8)
    # Dort bacak: on sag ile arka sol birlikte
    for s in (-1, 1):
        for y, w in ((-.62, side(s, "leg")), (.72, side(-s, "leg"))):
            m.tube([(s * .5, y, .95), (s * .54, y, .55), (s * .54, y - .02, .16)], (.33, .24, .19), F if y < 0 else FD, w, seg=12, steps=2)
            m.lathe((s * .54, y - .03, 0), [(.26, 0), (.25, .12), (.2, .22)], HOOF, w, seg=12)
    m.tube([(0, 1.05, 1.18), (0, .55, 1.3), (0, -.1, 1.42), (0, -.72, 1.42)], (.5, .68, .82, .6), F, B, seg=22, steps=3, grad=.12)
    # Kambur ve alev yelesi
    m.ball((0, -.28, 1.86), .52, FD, B, scale=(1.15, 1.15, .62), seg=16, rings=10)
    for i, (y, z, h) in enumerate(((-.72, 2.0, .5), (-.42, 2.14, .66), (-.1, 2.14, .62), (.22, 2.02, .52), (.52, 1.9, .4))):
        m.plate([(-.17, 0), (-.2, .3), (-.04, h * .7), (.05, h * 1.15), (.1, h * .62), (.19, .26), (.16, 0)], .12, LAVA, B, loc=(0, y, z), rot=(-22, 0, 90), bevel=.02)
        m.plate([(-.09, 0), (-.1, .18), (.02, h * .7), (.09, .16), (.08, 0)], .16, hexc("ffe27a", .5), B, loc=(0, y, z), rot=(-22, 0, 90), bevel=0)
    # Bas
    m.ball((0, -1.15, 1.36), .45, F, B, scale=(1, 1.05, .98), seg=18, rings=12)
    m.ball((0, -1.55, 1.12), .3, hexc("8a6158"), B, scale=(1.15, .95, .85), seg=16, rings=10)
    eyes(m, -1.53, 1.46, dx=.23, k=1.45, eye=hexc("ffcf3a", .5), brow=FD, tilt=24)
    for s in (-1, 1):
        m.ball((s * .12, -1.82, 1.17), .055, LAVA, B, scale=(1, .6, .8), seg=8, rings=5)
        m.tube([(s * .34, -1.08, 1.66), (s * .72, -1.08, 1.74), (s * 1.02, -1.3, 1.92), (s * 1.0, -1.58, 2.22)], (.17, .16, .11, .008), CREAM, B, seg=10, steps=3)
        m.lathe((s * .5, -1.08, 1.695), [(.165, -.05), (.195, -.03), (.195, .03), (.165, .05)], GOLD, B, rot=(0, s * 80, 0), seg=12)
        m.ball((s * .52, -.98, 1.42), .14, FD, B, scale=(1.4, .5, .7), rot=(0, s * 25, 0), seg=8, rings=5)
        # Omuz zirhi
        m.lathe((s * .72, -.5, 1.5), [(.42, -.08), (.46, -.04), (.4, .12), (.22, .24), (0, .27)], STEEL_D, B, rot=(0, s * 62, 0), seg=16)
        m.lathe((s * .72, -.5, 1.5), [(.44, -.1), (.49, -.06), (.48, .01), (.43, .02)], GOLD, B, rot=(0, s * 62, 0), seg=16)
        m.lathe((s * .95, -.5, 1.62), [(.09, 0), (0, .34)], CREAM, B, rot=(0, s * 62, 0), seg=7)
    m.plate([(-.24, .18), (0, .26), (.24, .18), (.2, -.12), (0, -.3), (-.2, -.12)], .07, STEEL_D, B, loc=(0, -1.52, 1.66), rot=(-38, 0, 0), bevel=.015, dome=.07)
    m.ball((0, -1.63, 1.72), .07, hexc("ff6a3a", .5), B, seg=8, rings=5)
    ring = [(S(a) * .13, -1.87 - .02 * C(a), 1.0 + C(a) * .13) for a in (math.tau * i / 10 for i in range(11))]
    m.tube(ring, (.03,) * 11, GOLD, B, seg=6, steps=1, up=(0, 1, 0))
    m.tube([(0, 1.4, 1.35), (0, 1.75, 1.3), (.05, 1.95, .95), (.05, 1.95, .75)], (.09, .06, .05, .05), FD, B, seg=8, steps=2)
    shards(m, [(.05, 1.95, .82, .16, .55, 180, 0)], LAVA, seg=6)
    for a, y, z in ((1, .1, 1.35), (-1, .25, 1.25), (1, .7, 1.2), (-1, .75, 1.3)):
        m.plate([(-.03, .25), (.05, .08), (0, .03), (.06, -.25), (-.05, -.05), (.01, 0)], .06, LAVA, B, loc=(a * (.79 if y < .3 else .62), y, z), rot=(0, 18, a * 90), bevel=0)
    return m


# ---------------------------------------------------------------- buz kabilesi
def ice_soldier():
    m = Model("ice_soldier")
    feet(m, .17, .125, ICE_D)
    pot(m, BODY, ICE, band=SNOW, bz=.36, br=.44, pattern=False)
    for i in range(9):
        a = math.tau * i / 9
        m.lathe((S(a) * .43, -C(a) * .41, .37), [(.055, 0), (0, -.15)], SNOW, B, seg=5)
    m.lathe((0, 0, 0), [(.36, .66), (.4, .7), (.36, .8), (.2, .86)], SNOW, B, seg=14, wave=lambda a, t: 1 + .07 * C(a * 7))
    m.ball((0, -.01, 1.0), .29, ICE_L, B, scale=(1.04, .95, .95), seg=14, rings=9)
    eyes(m, -.27, 1.02, eye=SHARD, brow=ICE_D, tilt=20, socket=hexc("1f3566"))
    for x, l in ((-.14, .13), (0, .22), (.14, .13)):
        m.tube([(x, -.24, .9), (x * .9, -.31, .84), (x * .7, -.3, .8 - l)], (.075, .065, .006), SNOW, B, seg=6, steps=1)
    m.lathe((0, .01, 1.12), [(.29, 0), (.325, .02), (.32, .08), (.28, .1)], ICE_D, B, seg=14)
    shards(m, [(0, -.26, 1.18, .075, .34, 6, 0), (.17, -.18, 1.18, .07, .27, 4, 12), (-.17, -.18, 1.18, .07, .27, 4, -12), (.27, .02, 1.17, .08, .36, 0, 26), (-.27, .02, 1.17, .08, .36, 0, -26), (0, .2, 1.18, .1, .4, -14, 0)], SHARD)
    arm(m, 1, (.36, 0, .7), (.47, -.22, .54), .085, ICE_L, ICE_D, SNOW)
    arm(m, -1, (-.36, 0, .7), (-.47, -.2, .56), .085, ICE_L, ICE_D, SNOW)
    m.tube([(-.47, -.22, .3), (-.47, -.24, 1.1)], (.032, .032), WOOD_D, "armR", seg=6, steps=1)
    m.plate([(-.04, .15), (.1, .13), (.3, .24), (.33, 0), (.3, -.24), (.1, -.1), (-.04, -.12)], .06, FROST, "armR", loc=(-.47, -.24, 1.0), rot=(0, 0, -80), bevel=.012)
    return m


def ice_golem():
    m = Model("ice_golem")
    m.sharp = 12
    rk = dict(smooth=False)
    for s in (-1, 1):
        w = side(s, "leg")
        m.ball((s * .38, 0, .36), .28, ICE_D, w, scale=(1, 1, 1.05), seg=8, rings=6, **rk)
        m.ball((s * .39, -.08, .13), .3, ICE_D, w, scale=(1, 1.25, .55), seg=8, rings=5, **rk)
    m.ball((0, 0, .72), .66, ICE_D, B, scale=(1.05, .95, .62), seg=11, rings=7, **rk)
    m.ball((0, -.02, 1.12), .82, ICE, B, scale=(1.05, .92, .74), rot=(0, 0, 14), seg=12, rings=8, grad=.12, **rk)
    m.ball((0, -.2, 1.68), .4, ICE_L, B, scale=(1.05, .95, .85), rot=(0, 0, 10), seg=10, rings=7, **rk)
    eyes(m, -.56, 1.68, dx=.17, k=1.35, eye=SHARD, brow=ICE_D, tilt=22, socket=hexc("1f3566"))
    grin(m, -.56, 1.46, .26, 3, col=hexc("1f3566"))
    # Kar
    m.ball((0, -.12, 1.96), .37, SNOW, B, scale=(1.05, 1, .42), seg=14, rings=7)
    for s in (-1, 1):
        w = side(s, "arm")
        m.ball((s * .84, 0, 1.36), .36, ICE, w, scale=(1, 1, .9), rot=(0, 0, s * 20), seg=9, rings=6, **rk)
        m.ball((s * .86, 0, 1.6), .3, SNOW, w, scale=(1.05, 1.05, .42), seg=12, rings=6)
        m.ball((s * 1.04, -.06, .98), .24, ICE_L, w, scale=(1, 1, 1.15), seg=8, rings=6, **rk)
        m.ball((s * 1.08, -.18, .56), .34, ICE_D, w, scale=(1, 1.1, .95), rot=(0, 0, s * 15), seg=9, rings=6, **rk)
        shards(m, [(s * .9, .02, 1.6, .11, .5, 0, s * 22), (s * 1.08, .04, 1.5, .09, .4, 0, s * 50), (s * .8, .2, 1.58, .09, .42, -26, s * 12)], SHARD, w)
        shards(m, [(s * 1.08 + t * .13, -.46, .6, .06, .2, 80, 0) for t in (-1, 0, 1)], SHARD, w)
    shards(m, [(0, .5, 1.45, .16, .7, -36, 0), (.3, .45, 1.3, .13, .56, -44, 16), (-.3, .45, 1.3, .13, .56, -44, -16), (0, .62, 1.0, .13, .5, -62, 0)], SHARD, seg=6)
    m.lathe((0, -.74, 1.06), [(0, -.24), (.15, -.02), (.1, .12), (0, .22)], SHARD, B, scale=(1, .55, 1), seg=6, smooth=False)
    return m


def boss_ice():
    m = Model("boss_ice")
    BL, BD, SK = hexc("3a64b4"), hexc("264285"), hexc("cfe6fa")
    HAIR = hexc("f4faff")
    # Buz tabakali etek
    wave = lambda a, t: 1 + .05 * (1 - t) * C(a * 9)
    m.lathe((0, 0, 0), [(0, .04), (1.05, .03), (1.0, .25), (.78, .72), (.5, 1.2), (.38, 1.5)], BD, B, seg=36, wave=wave, grad=.15)
    m.lathe((0, 0, 0), [(1.04, .02), (1.12, .04), (1.08, .17), (1.0, .2)], SNOW, B, seg=36, wave=wave)
    for row, (r, z, h, n, c) in enumerate(((.98, .72, .62, 11, ICE), (.74, 1.08, .56, 9, ICE_L), (.5, 1.42, .48, 7, SHARD))):
        for i in range(n):
            a = math.tau * (i + .5 * row) / n
            q = r * .86
            m.plate([(-.17, 0), (.17, 0), (.13, -h * .6), (0, -h), (-.13, -h * .6)], .06, c, B, loc=(S(a) * q, -C(a) * q, z), rot=(-28 * C(a), -28 * S(a), math.degrees(a)), bevel=.015, dome=.04)
    # Govde ve kurk yaka
    m.lathe((0, 0, 0), [(.36, 1.44), (.34, 1.6), (.43, 1.9), (.4, 2.05), (.22, 2.2), (.14, 2.3)], BL, B, scale=(1, .8, 1), seg=20)
    m.lathe((0, 0, 1.46), [(.36, 0), (.41, .02), (.41, .1), (.36, .12)], GOLD, B, scale=(1, .84, 1), seg=20)
    m.lathe((0, -.35, 1.92), [(0, -.16), (.1, 0), (0, .14)], SHARD, B, scale=(1, .5, 1), seg=6, smooth=False)
    for i in range(12):
        a = math.tau * i / 12
        m.ball((S(a) * .44, .04 - C(a) * .33, 2.12 + .08 * -C(a)), .14, SNOW, B, seg=8, rings=5)
    # Bas
    m.ball((0, -.04, 2.56), .34, SK, B, scale=(1, .95, 1.05), seg=18, rings=12)
    eyes(m, -.35, 2.58, dx=.14, k=1.05, eye=SHARD, brow=BD, tilt=18, socket=hexc("1f3566"))
    m.ball((0, -.36, 2.4), .06, hexc("6a86c8"), B, scale=(1.3, .5, .5), seg=8, rings=5)
    m.ball((0, .07, 2.62), .37, HAIR, B, scale=(1.04, .92, 1), seg=16, rings=10)
    for s in (-1, 1):
        m.tube([(s * .08, -.28, 2.86), (s * .3, -.24, 2.74), (s * .38, -.12, 2.45), (s * .4, -.18, 2.1), (s * .34, -.24, 1.85)], (.07, .1, .09, .07, .01), HAIR, B, seg=8, steps=2)
    for x in (-.24, 0, .24):
        m.tube([(x, .3, 2.7), (x * 1.3, .5, 2.2), (x * 1.6, .62, 1.6), (x * 1.5, .8, 1.15)], (.17, .19, .15, .01), lum(HAIR, .94 if x else 1), B, seg=8, steps=2)
    m.lathe((0, -.01, 2.78), [(.33, 0), (.37, .02), (.37, .1), (.33, .12)], GOLD, B, rot=(-8, 0, 0), seg=18)
    shards(m, [(S(a) * .34, -.01 - C(a) * .34, 2.86, .085, h, 14 * C(a), 14 * S(a)) for a, h in ((0, .66), (.62, .5), (-.62, .5), (1.25, .4), (-1.25, .4), (1.9, .34), (-1.9, .34), (2.6, .3), (-2.6, .3))], SHARD)
    m.ball((0, -.385, 2.85), .06, hexc("8ad0ff", .5), B, seg=8, rings=5)
    # Omuz kristalleri, kollar, asa
    for s in (-1, 1):
        w = side(s, "arm")
        hand = (s * .84, -.4, 1.62)
        m.tube([(s * .4, 0, 2.02), (s * .66, .02, 1.82), hand], (.13, .11, .09), BL, w, seg=10, steps=2)
        m.tube([(s * .66, 0, 1.84), (s * .76, -.2, 1.72), (s * .84, -.38, 1.56)], (.12, .19, .28), BL, w, seg=12, steps=2)
        m.tube([(s * .82, -.34, 1.58), (s * .85, -.4, 1.54)], (.26, .3), SNOW, w, seg=12, steps=1)
        m.ball(hand, .11, SK, w, seg=10, rings=7)
        shards(m, [(s * .48, .02, 2.12, .12, .56, 0, s * 40), (s * .52, .12, 2.06, .1, .46, -18, s * 64), (s * .42, .16, 2.16, .1, .5, -28, s * 20)], SHARD, w)
    x, y = -.84, -.44
    m.tube([(x, y, .3), (x, y, 2.5)], (.045, .05), hexc("dfeaf8", .8), "armR", seg=8, steps=1)
    m.lathe((x, y, 2.45), [(.05, -.06), (.11, 0), (.05, .07)], GOLD, "armR", seg=10)
    shards(m, [(x, y, 2.6, .17, .62, 0, 0), (x + .1, y, 2.52, .09, .4, 0, 38), (x - .1, y, 2.52, .09, .4, 0, -38), (x, y - .1, 2.5, .08, .34, 38, 0), (x, y + .1, 2.5, .08, .34, -38, 0)], SHARD, "armR", 6)
    return m


# ---------------------------------------------------------------- koylu okcu
def archer():
    m = Model("archer")
    G, GD, SKIN = hexc("4c9a63"), hexc("2f6b4a"), hexc("f4c39a")
    feet(m, .12, .1, LEATHER, hip=.36, leg=hexc("6e5a48"))
    m.lathe((0, 0, 0), [(.3, .26), (.28, .34), (.21, .5), (.25, .7), (.22, .84), (.12, .92)], G, B, scale=(1, .84, 1), seg=18, grad=.1, wave=lambda a, t: 1 + .05 * (1 - t) * C(a * 6))
    m.lathe((0, 0, 0), [(.21, .47), (.245, .48), (.245, .545), (.21, .56)], LEATHER, B, scale=(1, .88, 1), seg=16)
    m.box((0, -.215, .512), (.09, .03, .075), GOLD, B, bevel=.015, seg=1)
    m.tube([(.17, -.1, .84), (0, -.24, .68), (-.19, -.12, .54)], (.026,) * 3, LEATHER, B, seg=6, steps=2)
    m.ball((0, -.02, 1.1), .25, SKIN, B, seg=16, rings=11)
    for s in (-1, 1):
        m.ball((s * .09, -.245, 1.1), .042, hexc("3a2a30"), B, scale=(.8, .5, 1.25), seg=8, rings=6)
        m.ball((s * .078, -.262, 1.12), .013, hexc("ffffff", .5), B, seg=5, rings=4)
        m.box((s * .09, -.245, 1.175), (.09, .03, .024), hexc("7a4424"), B, rot=(0, -s * 6, 0), bevel=0)
        m.ball((s * .25, 0, 1.09), .05, hexc("e9a67c"), B, scale=(.5, .8, 1), seg=6, rings=5)
    m.ball((0, -.275, 1.05), .035, hexc("e9a67c"), B, seg=8, rings=5)
    m.tube([(-.09, -.25, 1.0), (0, -.275, 1.015), (.09, -.25, 1.0)], (.02, .035, .02), hexc("8a5028"), B, seg=6, steps=2)
    m.ball((0, .03, 1.14), .265, hexc("7a4424"), B, scale=(1, .92, .95), seg=14, rings=9)
    # Tuylu sapka
    m.lathe((0, .02, 1.22), [(.2, .02), (.34, -.03), (.37, .0), (.29, .06), (.22, .18), (.08, .32), (0, .34)], GD, B, rot=(-8, 0, 0), scale=(.92, 1.12, 1), seg=18)
    m.lathe((0, .02, 1.22), [(.27, .055), (.285, .065), (.265, .105), (.24, .11)], hexc("e0a83a"), B, rot=(-8, 0, 0), scale=(.95, 1.08, 1), seg=16)
    m.plate([(0, 0), (.05, .1), (.045, .24), (0, .36), (-.04, .22), (-.035, .08)], .02, hexc("e8563f"), B, loc=(.22, .05, 1.3), rot=(-34, 24, 80), bevel=0)
    # Sadak
    m.tube([(.1, .2, .5), (-.1, .27, .92)], (.075, .09), LEATHER, B, seg=10, steps=1)
    for i in range(4):
        a = i * 1.57
        m.tube([(-.11 + C(a) * .045, .28 + S(a) * .04, .9), (-.15 + C(a) * .045, .3 + S(a) * .04, 1.05)], (.02, .034), CREAM if i % 2 else hexc("e8563f"), B, seg=5, steps=1, flat=.4)
    arm(m, 1, (.22, 0, .8), (.36, -.32, .8), .062, hexc("efe2c4"), SKIN, LEATHER)
    arm(m, -1, (-.22, 0, .8), (-.2, -.24, .76), .062, hexc("efe2c4"), SKIN, LEATHER)
    x, y, z = .36, -.36, .82
    m.tube([(x, y + .2, z - .5), (x, y, z - .32), (x, y - .06, z), (x, y, z + .32), (x, y + .2, z + .5)], (.014, .032, .04, .032, .014), WOOD, "armL", seg=7, steps=3, up=(1, 0, 0))
    m.tube([(x, y + .2, z - .49), (x, y + .2, z + .49)], (.008, .008), CREAM, "armL", seg=4, steps=1)
    return m


PIVOT = {"clay_runner": (.34, .66), "clay_brute": (.55, 1.2), "clay_captain": (.55, 1.2), "ice_golem": (.55, 1.36), "boss_king": (.66, 1.56), "boss_bull": (1.0, 1.4), "boss_ice": (0, 2.02), "clay_shaman": (0, .8), "archer": (.36, .8)}


def build(name):
    m = globals()[name]()
    ob = m._join()
    big = name in ("clay_brute", "clay_captain", "ice_golem", "boss_king", "boss_bull", "boss_ice")
    m._occlusion(ob.data, rays=40, dist=.32 if big else .22, power=.9 if big else .6)
    leg, arm_ = PIVOT.get(name, (.32, .7))
    me = ob.data
    names = {g.index: LIMB.get(g.name, 0) for g in ob.vertex_groups}
    limb = [names[v.groups[0].group] if v.groups else 0 for v in me.vertices]
    for l in list(me.uv_layers):
        me.uv_layers.remove(l)
    uv = me.uv_layers.new(name="Limb")
    for lp in me.loops:
        k = limb[lp.vertex_index]
        pz = (.62 if me.vertices[lp.vertex_index].co.y < 0 else -.72) if name == "boss_bull" and k in (1, 2) else 0
        uv.data[lp.index].uv = ((k + .05 + .9 * (pz + 2) / 4) / 8.0 if k else 0, 1.0 - (leg if k in (1, 2) else arm_) / 4.0 if k else 1.0)
    m._material(ob)
    print("%s ucgen=%d boy=%.2f" % (name, sum(len(p.vertices) - 2 for p in me.polygons), max(v.co.z for v in me.vertices)))
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", export_yup=True, export_vertex_color="ACTIVE",
                              export_all_vertex_colors=True, export_materials="NONE", export_normals=True, export_texcoords=True, export_animations=False)


ALL = ["clay_soldier", "clay_runner", "clay_shield", "clay_thrower", "clay_bomber", "clay_shaman", "clay_brute", "clay_captain",
       "ice_soldier", "ice_golem", "boss_king", "boss_bull", "boss_ice", "archer"]
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for n in sys.argv[1:] or ALL:
        build(n)
