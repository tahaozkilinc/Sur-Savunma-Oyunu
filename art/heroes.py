"""Uc Fener Bekcisi: savasci, buyucu, okcu.
Kullanim: python art/heroes.py [warrior mage ranger] [--render KLASOR]"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "models", "heroes")
S, C = math.sin, math.cos

SKIN = hexc("f4bf94"); SKIN2 = hexc("e9a67c"); DARK = hexc("2a2230"); WHITE = hexc("ffffff", .5)
GOLD = hexc("ffc53d", .8); STEEL = hexc("b9c6da", .8); STEEL_D = hexc("7f8fae", .8)
LEATHER = hexc("8a5533"); LEATHER_D = hexc("5c3826"); LIGHT = hexc("ffe27a", .5)

HAND_R, HAND_L = (-.55, -.22, .6), (.55, -.22, .6)


def bones():
    b = {
        "root": (None, (0, 0, 0), (0, 0, .2)),
        "hips": ("root", (0, 0, .5), (0, 0, .64)),
        "torso": ("hips", (0, 0, .64), (0, 0, 1.1)),
        "head": ("torso", (0, 0, 1.14), (0, 0, 1.6)),
        "cape1": ("torso", (0, .22, 1.08), (0, .32, .72)),
        "cape2": ("cape1", (0, .32, .72), (0, .42, .25)),
    }
    for s, n in ((-1, "R"), (1, "L")):
        b["arm" + n] = ("torso", (s * .33, 0, 1.03), (s * .48, -.02, .8))
        b["fore" + n] = ("arm" + n, (s * .48, -.02, .8), (s * .55, -.2, .62))
        b["prop" + n] = ("fore" + n, (s * .55, -.22, .6), (s * .55, -.22, .8))
        b["leg" + n] = ("hips", (s * .16, 0, .52), (s * .17, 0, .1))
    return b


def face(m, brow, z=1.42, y=-.02, r=.335, eye=hexc("3a2a4a"), smile=False):
    m.ball((0, y, z), r, SKIN, "head", scale=(1, .95, .98), seg=22, rings=14, grad=.05)
    for s in (-1, 1):
        m.ball((s * .125, y - .285, z + .0), .062, eye, "head", scale=(.82, .5, 1.25), seg=12, rings=8)
        m.ball((s * .125 + .022, y - .318, z + .032), .019, WHITE, "head", seg=8, rings=5)
        m.ball((s * .125 - .015, y - .314, z - .03), .010, WHITE, "head", seg=6, rings=4)
        m.tube([(s * .06, y - .315, z + .105), (s * .125, y - .315, z + .13), (s * .2, y - .275, z + .105)], (.018, .028, .012), brow, "head", seg=8)
        m.ball((s * .33, y + .02, z - .01), .07, SKIN2, "head", scale=(.5, .8, 1), seg=10, rings=6)
        m.ball((s * .2, y - .25, z - .085), .05, hexc("f59a7a"), "head", scale=(1, .35, .7), seg=10, rings=6)
    if smile:
        m.tube([(-.075, y - .3, z - .125), (0, y - .308, z - .152), (.075, y - .3, z - .125)], (.008, .017, .008), hexc("9c4a45"), "head", seg=7)
    m.ball((0, y - .33, z - .05), .045, SKIN2, "head", scale=(1, .9, .9), seg=10, rings=6)


def leg(m, s, pants, boot, cuff):
    b = "legL" if s > 0 else "legR"
    m.tube([(s * .15, 0, .58), (s * .165, 0, .4), (s * .17, .01, .22)], (.15, .14, .115), pants, b, seg=12)
    m.lathe((s * .17, .01, .06), [(.105, 0), (.115, .1), (.125, .2), (.15, .24), (.145, .29), (.1, .29)], boot, b, seg=14)
    m.lathe((s * .17, .01, .28), [(.14, 0), (.165, .015), (.165, .06), (.14, .075)], cuff, b, seg=14)
    m.ball((s * .175, -.07, .085), .13, boot, b, scale=(.92, 1.45, .7), seg=14, rings=8)
    m.box((s * .175, -.06, .025), (.23, .36, .05), lum(DARK, 1.2), b, bevel=.02)


def arm(m, s, sleeve, fore, glove, r=.12):
    n = "L" if s > 0 else "R"
    m.tube([(s * .3, 0, 1.03), (s * .42, -.01, .92), (s * .48, -.02, .8)], (r * 1.05, r, r * .85), sleeve, "arm" + n, seg=12)
    m.ball((s * .48, -.02, .8), r * .86, sleeve, "arm" + n, seg=12, rings=8)
    m.tube([(s * .48, -.02, .8), (s * .52, -.11, .71), (s * .545, -.19, .635)], (r * .8, r * .78, r * .7), fore, "fore" + n, seg=12)
    m.ball((s * .55, -.22, .6), .105, glove, "fore" + n, scale=(1, 1.05, 1), seg=14, rings=9)
    m.ball((s * .47, -.27, .63), .045, glove, "fore" + n, seg=8, rings=6)


def cape(m, col, trim, w0=.3, w1=.52, z0=1.12, z1=.2, y0=.2, out=.24):
    def at(u, v, off=0.0):
        a = (u - .5) * 2
        w = w0 + (w1 - w0) * v
        fold = .035 * v * C(a * 9)
        return Vector((a * w, y0 + out * v - .15 * a * a * (1 - v * .4) + fold + off, z0 + (z1 - z0) * v - .04 * v * a * a))
    def wt(p):
        v = (z0 - p.z) / (z0 - z1)
        k = max(0, min(1, (v - .3) / .4))
        t = max(0, 1 - v / .15)
        return {"torso": t, "cape1": (1 - t) * (1 - k), "cape2": (1 - t) * k}
    m.sheet(lambda u, v: at(u, v), 19, 12, .03, col, wt, grad=.12)
    m.sheet(lambda u, v: at(u, .9 + v * .115, .004), 19, 3, .046, trim, wt)


def lantern(m, loc, bone, k=1.0, glow=LIGHT, metal=GOLD):
    x, y, z = loc
    m.lathe((x, y, z), [(0, -.1 * k), (.085 * k, -.1 * k), (.1 * k, -.07 * k), (.07 * k, -.05 * k)], metal, bone, seg=10)
    m.lathe((x, y, z), [(.06 * k, -.055 * k), (.085 * k, 0), (.06 * k, .06 * k)], glow, bone, seg=10)
    m.lathe((x, y, z), [(.07 * k, .055 * k), (.105 * k, .06 * k), (.05 * k, .12 * k), (.02 * k, .13 * k), (0, .15 * k)], metal, bone, seg=10)
    for i in range(4):
        a = i * math.pi / 2 + .4
        m.tube([(x + C(a) * .085 * k, y + S(a) * .085 * k, z - .06 * k), (x + C(a) * .1 * k, y + S(a) * .1 * k, z), (x + C(a) * .085 * k, y + S(a) * .085 * k, z + .065 * k)], (.011 * k,) * 3, metal, bone, seg=5, steps=2)


def star(r, inner=.45, n=5):
    return [(S(math.pi * i / n) * (r if i % 2 == 0 else r * inner), C(math.pi * i / n) * (r if i % 2 == 0 else r * inner)) for i in range(2 * n)]


# ---------------------------------------------------------------- savasci
def warrior():
    m = Model("warrior")
    BLUE, BLUE_D, HAIR = hexc("2f74e0"), hexc("1f4fa8"), hexc("b5531f")
    for s in (-1, 1):
        leg(m, s, hexc("4a4258"), STEEL_D, GOLD)
        m.ball((s * .17, -.1, .4), .1, STEEL, "legL" if s > 0 else "legR", scale=(1, .7, 1.1), seg=12, rings=8)
        arm(m, s, hexc("4a4258"), STEEL, LEATHER_D, r=.135)
        n = "L" if s > 0 else "R"
        m.lathe((s * .51, -.09, .73), [(.12, -.1), (.135, -.06), (.125, .06), (.15, .1), (.12, .11)], STEEL, "fore" + n, rot=(35, 0, 0), seg=14)
        # Kat kat omuzluk: ustten bakista silueti bu veriyor.
        m.lathe((s * .4, 0, 1.0), [(.225, -.07), (.25, -.05), (.235, .05), (.16, .15), (0, .2)], STEEL, "arm" + n, rot=(0, s * 24, 0), scale=(1, 1.08, 1), seg=20)
        m.lathe((s * .4, 0, 1.0), [(.24, -.085), (.268, -.065), (.262, -.02), (.235, -.02)], GOLD, "arm" + n, rot=(0, s * 24, 0), scale=(1, 1.08, 1), seg=20)
        m.lathe((s * .47, 0, 1.16), [(.055, 0), (.045, .05), (0, .15)], GOLD, "arm" + n, rot=(0, s * 24, 0), seg=10)
    # Govde: gogus zirhi, kemer, etek
    m.lathe((0, 0, 0), [(.2, .56), (.29, .6), (.3, .7), (.36, .88), (.37, 1.0), (.28, 1.12), (.14, 1.17)], STEEL, "torso", scale=(1, .8, 1), seg=24, grad=.06)
    m.lathe((0, 0, 0), [(.18, 1.1), (.24, 1.13), (.22, 1.21), (.15, 1.22)], GOLD, "torso", scale=(1, .9, 1), seg=20)
    m.lathe((0, 0, 0), [(.3, .6), (.325, .615), (.325, .69), (.3, .705)], LEATHER_D, "hips", scale=(1, .84, 1), seg=24)
    m.box((0, -.275, .655), (.16, .05, .13), GOLD, "hips", bevel=.03)
    def skirt(p):
        k = max(0, min(1, (.6 - p.z) / .25)) * .55
        return {"hips": 1 - k, "legL" if p.x > 0 else "legR": k}
    for i in range(8):
        a = math.tau * (i + .5) / 8
        m.box((S(a) * .29, -C(a) * .245, .5), (.2, .05, .24), BLUE if i % 2 else BLUE_D, skirt, rot=(8 * C(a), 8 * S(a), math.degrees(a)), bevel=.02)
        m.box((S(a) * .305, -C(a) * .26, .39), (.21, .06, .04), GOLD, skirt, rot=(8 * C(a), 8 * S(a), math.degrees(a)), bevel=.012)
    m.plate([(-.13, .14), (.13, .14), (.15, 0), (0, -.17), (-.15, 0)], .05, BLUE, "torso", loc=(0, -.29, .92), rot=(-6, 0, 0), dome=.03)
    m.plate(star(.085), .04, GOLD, "torso", loc=(0, -.335, .93), rot=(-6, 0, 0), bevel=0)
    cape(m, BLUE, GOLD)
    for s in (-1, 1):
        m.ball((s * .24, -.17, 1.1), .06, GOLD, "torso", scale=(1, .6, 1), seg=12, rings=8)
    # Bas: sakal, biyik, migfer, sorguc
    face(m, HAIR)
    m.ball((0, -.24, 1.2), .13, HAIR, "head", seg=12, rings=8)
    m.ball((0, -.12, 1.27), .24, HAIR, "head", scale=(1.12, .85, .72), seg=18, rings=10)
    for i, (x, l) in enumerate(((-.2, .1), (-.1, .17), (0, .22), (.1, .17), (.2, .1))):
        m.tube([(x, -.2, 1.27), (x * 1.05, -.3, 1.17), (x * .8, -.3, 1.14 - l)], (.09, .075, .012), lum(HAIR, 1.08 if i % 2 else .95), "head", seg=9)
    for s in (-1, 1):
        m.tube([(0, -.36, 1.325), (s * .1, -.355, 1.31), (s * .21, -.27, 1.27)], (.04, .05, .01), lum(HAIR, 1.18), "head", seg=9)
    m.lathe((0, .01, 1.5), [(.355, 0), (.375, .05), (.35, .16), (.25, .28), (.1, .34), (0, .35)], STEEL, "head", scale=(1, 1.02, 1), seg=26)
    m.lathe((0, .01, 1.5), [(.36, -.02), (.4, -.005), (.4, .06), (.37, .075)], GOLD, "head", scale=(1, 1.02, 1), seg=26)
    def guard(u, v):
        a = math.radians(62 + u * 236)
        r = .36 + .03 * v
        return Vector((S(a) * r, -C(a) * r + .01, 1.52 - .3 * v * (1 - .35 * abs(C(a / 2)))))
    m.sheet(guard, 21, 5, .035, STEEL_D, "head")
    m.box((0, -.385, 1.53), (.075, .05, .17), GOLD, "head", bevel=.02, rot=(-6, 0, 0))
    crest = [(-.34, .02), (-.3, .2), (-.16, .33), (.02, .37), (.2, .32), (.36, .16), (.46, -.08), (.36, -.06), (.27, .06), (.12, .16), (-.05, .18), (-.22, .1)]
    m.plate(crest, .12, hexc("e8453a"), "head", loc=(0, .02, 1.66), rot=(0, 0, 90), bevel=.035, seg=2)
    # Kilic: kabzada fener isigi
    bl = [(-.1, 0), (-.115, .5), (-.1, .86), (0, 1.06), (.1, .86), (.115, .5), (.1, 0)]
    x, y, z = HAND_R
    R = Euler((math.radians(38), 0, 0)).to_matrix()
    o = lambda dz: tuple(Vector(HAND_R) + R @ Vector((0, 0, dz)))
    m.plate(bl, .07, hexc("e6eefb", .8), "propR", loc=o(.2), rot=(38, 0, 0), bevel=.03)
    m.plate([(-.028, 0), (-.028, .74), (0, .82), (.028, .74), (.028, 0)], .09, LIGHT, "propR", loc=o(.22), rot=(38, 0, 0), bevel=.01)
    m.tube([o(-.17), o(0), o(.14)], (.04, .042, .042), LEATHER, "propR", seg=10)
    m.box(o(.17), (.42, .1, .085), GOLD, "propR", rot=(38, 0, 0), bevel=.03)
    m.ball(o(.17), .075, LIGHT, "propR", scale=(1, 1.1, 1), seg=12, rings=8)
    m.ball(o(-.2), .062, GOLD, "propR", seg=12, rings=8)
    # Kalkan: fener armali
    sh = [(-.27, .27), (0, .33), (.27, .27), (.3, .02), (.19, -.24), (0, -.4), (-.19, -.24), (-.3, .02)]
    k = dict(rot=(0, 0, 38))
    m.plate(sh, .07, GOLD, "propL", loc=(.66, -.27, .72), bevel=.012, dome=.06, scale=1.08, **k)
    m.plate(sh, .07, BLUE, "propL", loc=(.684, -.3, .72), bevel=.008, dome=.07, scale=.92, **k)
    m.plate(star(.17), .05, GOLD, "propL", loc=(.745, -.378, .74), bevel=0, dome=.02, **k)
    m.ball((.762, -.4, .74), .055, LIGHT, "propL", seg=12, rings=8)

    clips = base_clips(lean=9, arm=34)
    clips["attack"] = (15, {
        "torso": [(0, (0, 0, 0)), (4, (-6, 0, -48)), (8, (14, 0, 52)), (11, (10, 0, 44)), (15, (0, 0, 0))],
        "head": [(0, (0, 0, 0)), (4, (0, 0, 30)), (8, (0, 0, -34)), (15, (0, 0, 0))],
        "armR": [(0, (0, 0, 0)), (4, (-62, 0, -46)), (8, (-72, 0, 42)), (11, (-50, 0, 40)), (15, (0, 0, 0))],
        "propR": [(0, (0, 0, 0)), (4, (24, 0, -20)), (8, (46, 0, 30)), (15, (0, 0, 0))],
        "armL": [(0, (0, 0, 0)), (4, (-26, 0, 0)), (8, (24, 0, 20)), (15, (0, 0, 0))],
        "cape1": [(0, (0, 0, 0)), (8, (-26, 0, 0)), (15, (0, 0, 0))],
    })
    spin = [(0, (0, 0, 0)), (4, (0, 0, -40))] + [(4 + i * 2, (0, 0, -40 + i * 95)) for i in range(1, 8)] + [(20, (0, 0, 700)), (24, (0, 0, 720))]
    clips["special"] = (24, {
        "root": spin,
        "torso": [(0, (0, 0, 0)), (4, (10, 0, 0)), (20, (12, 0, 0)), (24, (0, 0, 0))],
        "armR": [(0, (0, 0, 0)), (4, (-20, 58, -60)), (19, (-20, 58, -60)), (24, (0, 0, 0))],
        "propR": [(0, (0, 0, 0)), (4, (50, 0, 0)), (19, (50, 0, 0)), (24, (0, 0, 0))],
        "armL": [(0, (0, 0, 0)), (4, (-10, -50, 0)), (19, (-10, -50, 0)), (24, (0, 0, 0))],
        "cape1": [(0, (0, 0, 0)), (6, (-48, 0, 0)), (19, (-48, 0, 0)), (24, (0, 0, 0))],
        "legR": [(0, (0, 0, 0)), (4, (24, 0, 0)), (20, (24, 0, 0)), (24, (0, 0, 0))],
        "legL": [(0, (0, 0, 0)), (4, (-24, 0, 0)), (20, (-24, 0, 0)), (24, (0, 0, 0))],
    })
    clips["cheer-loop"] = (30, cheer({"armR": (-150, 0, 14), "propR": (-28, 0, 0)}))
    return m, clips


# ---------------------------------------------------------------- buyucu
def mage():
    m = Model("mage")
    P, PD, HAIR = hexc("7d45d8"), hexc("5528a3"), hexc("f3ecff")
    CY = hexc("7df3ff", .5)
    for s in (-1, 1):
        leg(m, s, PD, hexc("4a2a7a"), GOLD)
    def robe(p):
        k = max(0, min(1, (.62 - p.z) / .45)) * .5
        l = max(0, min(1, p.x / .3 + .5))
        return {"hips": 1 - k, "legL": k * l, "legR": k * (1 - l)}
    wave = lambda a, t: 1 + .07 * (1 - t) * C(a * 8)
    m.lathe((0, 0, 0), [(.47, .1), (.42, .24), (.34, .45), (.27, .64)], P, robe, seg=48, wave=wave, grad=.1)
    m.lathe((0, 0, 0), [(.45, .1), (.485, .085), (.47, .165), (.44, .18)], GOLD, robe, seg=48, wave=wave)
    m.lathe((0, 0, 0), [(.26, .6), (.27, .72), (.31, .9), (.3, 1.02), (.2, 1.13), (.12, 1.17)], P, "torso", scale=(1, .82, 1), seg=24)
    m.plate([(-.1, .3), (.1, .3), (.13, 0), (.1, -.5), (0, -.58), (-.1, -.5), (-.13, 0)], .03, hexc("efe2ff"), lambda p: {"torso": 1.0} if p.z > .64 else robe(p), loc=(0, -.29, .78), rot=(-9, 0, 0), bevel=.01)
    m.lathe((0, 0, 0), [(.27, .62), (.3, .635), (.3, .7), (.27, .715)], GOLD, "hips", scale=(1, .88, 1), seg=24)
    m.ball((0, -.285, .665), .065, CY, "hips", scale=(1, .6, 1), seg=12, rings=8)
    # Omuz pelerini ve yaka
    m.lathe((0, 0, 0), [(.45, .9), (.43, .97), (.32, 1.08), (.2, 1.16)], PD, "torso", scale=(1, .86, 1), seg=36, wave=lambda a, t: 1 + .04 * (1 - t) * C(a * 9))
    m.lathe((0, 0, 0), [(.44, .895), (.475, .885), (.465, .935), (.43, .95)], GOLD, "torso", scale=(1, .86, 1), seg=36, wave=lambda a, t: 1 + .04 * C(a * 9))
    m.plate(star(.075), .03, GOLD, "torso", loc=(0, -.33, 1.05), rot=(-30, 0, 0), bevel=0)
    for s in (-1, 1):
        n = "L" if s > 0 else "R"
        arm(m, s, P, P, SKIN, r=.105)
        m.tube([(s * .47, -.01, .83), (s * .52, -.1, .72), (s * .555, -.19, .6)], (.1, .15, .2), P, "fore" + n, seg=16)
        m.tube([(s * .545, -.172, .63), (s * .562, -.205, .575)], (.195, .215), GOLD, "fore" + n, seg=16)
    cape(m, PD, GOLD, w0=.22, w1=.42, z0=1.05, z1=.2, y0=.27, out=.36)
    # Uzun gumus sac
    face(m, hexc("cdbfe8"), eye=hexc("4a2390"), smile=True)
    m.ball((0, .07, 1.45), .36, HAIR, "head", scale=(1.03, .93, 1), seg=20, rings=12)
    for i in range(9):
        a = math.radians(70 + i * 27.5)
        x, y = S(a) * .33, -C(a) * .3 + .05
        m.tube([(x, y, 1.45), (x * 1.18, y * 1.15 + .02, 1.22), (x * 1.1, y * 1.2 + .05, .98 - .07 * S(a * 2) ** 2), (x * .9, y * 1.3 + .06, .8)], (.1, .115, .085, .01), lum(HAIR, .93 + .07 * (i % 2)), lambda p: {"head": max(0, min(1, (p.z - .85) / .3)), "cape1": max(0, 1 - (p.z - .85) / .3)} if p.z < 1.15 else {"head": 1.0}, seg=9, flat=.7)
    for s in (-1, 1):
        m.tube([(s * .06, -.3, 1.62), (s * .21, -.31, 1.53), (s * .31, -.2, 1.4), (s * .33, -.17, 1.2), (s * .28, -.2, 1.05)], (.07, .085, .07, .06, .01), HAIR, "head", seg=9, flat=.7)
    # Sivri, kivrik sapka
    brim = lambda a, t: 1 + .05 * S(a * 3 + 1)
    m.lathe((0, .02, 1.57), [(.2, .06), (.3, .03), (.55, -.04), (.59, -.02), (.57, .01), (.36, .08), (.2, .12)], P, "head", rot=(-15, 0, 0), seg=36, wave=brim)
    m.lathe((0, .02, 1.57), [(.56, -.05), (.615, -.025), (.585, .016), (.55, .008)], GOLD, "head", rot=(-15, 0, 0), seg=36, wave=brim)
    m.tube([(0, .03, 1.58), (0, .05, 1.78), (.02, .11, 1.98), (.09, .24, 2.12), (.2, .36, 2.12), (.27, .42, 2.03)], (.355, .27, .185, .115, .065, .02), P, "head", seg=20, steps=4)
    m.tube([(0, .032, 1.62), (0, .038, 1.72)], (.35, .315), GOLD, "head", seg=22)
    m.plate(star(.12), .05, LIGHT, "head", loc=(0, -.33, 1.68), rot=(-16, 0, 0), bevel=0)
    m.ball((.28, .43, 1.99), .055, LIGHT, "head", seg=12, rings=8)
    # Asa: hilal icinde kristal
    x, y, z = HAND_R
    m.tube([(x, y, .06), (x, y, .6), (x, y, 1.35)], (.035, .04, .045), hexc("a06a42"), "propR", seg=9)
    for zz in (.1, .75, 1.28):
        m.lathe((x, y, zz), [(.04, 0), (.065, .015), (.065, .05), (.04, .065)], GOLD, "propR", seg=12)
    moon = [(S(math.radians(a)) * .25, C(math.radians(a)) * .25) for a in range(38, 323, 19)]
    moon += [(S(math.radians(a)) * .17, C(math.radians(a)) * .17 + .055) for a in range(312, 45, -19)]
    # Hilal: kalinligi degisen halka
    pts = [(x + S(math.radians(a)) * .22, y, 1.6 + C(math.radians(a)) * .22) for a in range(35, 326, 29)]
    m.tube(pts, [.012, .03, .045, .055, .062, .062, .062, .055, .045, .03, .012][:len(pts)], GOLD, "propR", seg=10, up=(0, 1, 0))
    m.lathe((x, y, 1.62), [(0, -.17), (.11, -.02), (.09, .07), (0, .19)], CY, "propR", seg=6, smooth=False)
    for i in range(3):
        a = math.tau * i / 3 + .5
        m.lathe((x + C(a) * .2, y + S(a) * .2, 1.66 + .08 * S(i * 2)), [(0, -.055), (.032, 0), (0, .055)], CY, "propR", seg=5, smooth=False)
    # Sol elde ucusan buyu kitabi
    bx = dict(rot=(-25, 0, 18))
    m.box((.63, -.42, .74), (.34, .05, .25), PD, "propL", bevel=.015, rot=(-62, 0, 18))
    m.box((.63, -.435, .765), (.3, .045, .21), hexc("fff3d6"), "propL", bevel=.012, rot=(-62, 0, 18))
    m.plate(star(.06), .02, CY, "propL", loc=(.63, -.445, .795), rot=(-62, 0, 18), bevel=0)

    clips = base_clips(lean=8, arm=16)
    clips["attack"] = (17, {
        "torso": [(0, (0, 0, 0)), (5, (-10, 0, -26)), (9, (16, 0, 24)), (12, (12, 0, 18)), (17, (0, 0, 0))],
        "head": [(0, (0, 0, 0)), (5, (4, 0, 18)), (9, (-10, 0, -18)), (17, (0, 0, 0))],
        "armR": [(0, (0, 0, 0)), (5, (-30, 0, -20)), (9, (-86, 0, 20)), (12, (-80, 0, 16)), (17, (0, 0, 0))],
        "propR": [(0, (0, 0, 0)), (5, (10, 0, 0)), (9, (112, 0, 0)), (12, (104, 0, 0)), (17, (0, 0, 0))],
        "armL": [(0, (0, 0, 0)), (9, (-34, -26, 0)), (17, (0, 0, 0))],
        "cape1": [(0, (0, 0, 0)), (10, (-20, 0, 0)), (17, (0, 0, 0))],
    })
    clips["special"] = (30, {
        "root": [(0, (0, 0, 0), (0, 0, 0)), (8, (0, 0, 0), (0, 0, .3)), (22, (0, 0, 0), (0, 0, .34)), (30, (0, 0, 0), (0, 0, 0))],
        "torso": [(0, (0, 0, 0)), (8, (-14, 0, 0)), (22, (-10, 0, 0)), (25, (14, 0, 0)), (30, (0, 0, 0))],
        "head": [(0, (0, 0, 0)), (8, (-14, 0, 0)), (22, (-14, 0, 0)), (30, (0, 0, 0))],
        "armR": [(0, (0, 0, 0)), (8, (-140, 0, 10)), (20, (-146, 0, 10)), (24, (-70, 0, 10)), (30, (0, 0, 0))],
        "propR": [(0, (0, 0, 0)), (8, (130, 0, 0)), (20, (136, 0, 0)), (24, (100, 0, 0)), (30, (0, 0, 0))],
        "armL": [(0, (0, 0, 0)), (8, (-120, -30, 0)), (20, (-126, -30, 0)), (30, (0, 0, 0))],
        "cape1": [(0, (0, 0, 0)), (10, (-40, 0, 0)), (20, (-34, 0, 0)), (30, (0, 0, 0))],
        "cape2": [(0, (0, 0, 0)), (10, (-24, 0, 0)), (20, (-30, 0, 0)), (30, (0, 0, 0))],
    })
    clips["cheer-loop"] = (30, cheer({"armR": (-128, 0, 10), "propR": (122, 0, 0), "armL": (-120, -24, 0)}))
    return m, clips


# ---------------------------------------------------------------- okcu
def ranger():
    m = Model("ranger")
    G, GD, OR = hexc("35a563"), hexc("1f7550"), hexc("ff8a2b")
    HAIR = hexc("6b3a22")
    for s in (-1, 1):
        n = "L" if s > 0 else "R"
        leg(m, s, hexc("6e5a48"), LEATHER, LEATHER_D)
        arm(m, s, hexc("f0e2c4"), LEATHER, LEATHER_D, r=.108)
        for t in (.25, .7):
            p = Vector((s * .48, -.02, .8)).lerp(Vector((s * .545, -.19, .635)), t)
            m.lathe(p, [(.085, -.018), (.1, 0), (.085, .018)], GOLD, "fore" + n, rot=(42, 0, 0), seg=12)
        m.lathe((s * .36, 0, 1.03), [(.18, -.07), (.19, -.03), (.13, .08), (0, .12)], LEATHER, "arm" + n, rot=(0, s * 26, 0), seg=16)
        m.lathe((s * .36, 0, 1.03), [(.18, -.085), (.202, -.07), (.198, -.035), (.18, -.03)], GOLD, "arm" + n, rot=(0, s * 26, 0), seg=16)
    def tunic(p):
        k = max(0, min(1, (.6 - p.z) / .25)) * .5
        l = max(0, min(1, p.x / .2 + .5))
        return {"hips": 1 - k, "legL": k * l, "legR": k * (1 - l)}
    m.lathe((0, 0, 0), [(.35, .36), (.33, .42), (.27, .62)], G, tunic, scale=(1, .88, 1), seg=36, wave=lambda a, t: 1 + .06 * (1 - t) * C(a * 7), grad=.1)
    m.lathe((0, 0, 0), [(.33, .365), (.37, .35), (.36, .4), (.33, .41)], OR, tunic, scale=(1, .88, 1), seg=36, wave=lambda a, t: 1 + .06 * C(a * 7))
    m.lathe((0, 0, 0), [(.25, .58), (.27, .7), (.31, .9), (.3, 1.02), (.2, 1.13), (.12, 1.17)], G, "torso", scale=(1, .8, 1), seg=24)
    m.lathe((0, 0, 0), [(.27, .66), (.29, .72), (.325, .9), (.315, .97), (.28, .99)], LEATHER, "torso", scale=(1, .81, 1), seg=24)
    m.lathe((0, 0, 0), [(.27, .6), (.3, .615), (.3, .68), (.27, .695)], LEATHER_D, "hips", scale=(1, .86, 1), seg=24)
    m.box((0, -.265, .647), (.13, .04, .11), GOLD, "hips", bevel=.025)
    m.box((.22, -.2, .6), (.13, .1, .14), LEATHER, "hips", rot=(0, 0, 45), bevel=.03)
    m.tube([(.24, -.13, 1.1), (.08, -.275, .95), (-.14, -.26, .76), (-.25, -.12, .68)], (.032,) * 4, LEATHER_D, "torso", seg=8, flat=.5)
    # Turuncu atki
    m.lathe((0, -.01, 0), [(.2, 1.08), (.285, 1.12), (.275, 1.2), (.2, 1.24)], OR, "torso", scale=(1, .92, 1), seg=24, wave=lambda a, t: 1 + .05 * C(a * 5))
    m.sheet(lambda u, v: Vector((.2 + (u - .5) * .13 + .2 * v, .22 + .32 * v, 1.13 - .28 * v + .03 * S(v * 7))), 5, 10, .03, OR, lambda p: {"torso": .5, "cape1": .5} if p.y < .33 else {"cape2": .6, "cape1": .4})
    cape(m, GD, OR, w0=.26, w1=.42, z1=.34)
    # Kukuleta ve yuz
    face(m, HAIR, y=-.07, eye=hexc("245a3c"), smile=True)
    m.ball((0, .1, 1.48), .385, G, "head", scale=(1.02, 1, 1.0), seg=24, rings=14)
    m.tube([(0, .28, 1.66), (0, .46, 1.68), (.02, .62, 1.56)], (.24, .12, .015), G, "head", seg=14)
    rim = [(S(a) * .355, -.17 - .05 * C(a), 1.45 + C(a) * .375) for a in (math.tau * i / 16 for i in range(17))]
    m.tube(rim, (.052,) * 17, OR, "head", seg=9, steps=2)
    m.tube([(S(a) * .345, -.12, 1.45 + C(a) * .37) for a in (math.tau * i / 16 for i in range(17))], (.075,) * 17, G, "head", seg=9, steps=2)
    for x, dx, l in ((-.2, -.05, .1), (-.09, -.05, .13), (.03, .05, .14), (.15, .07, .11)):
        m.tube([(x * .8, -.24, 1.74), (x, -.33, 1.67), (x + dx, -.345, 1.66 - l)], (.075, .07, .008), HAIR, "head", seg=8, flat=.7)
    # Kukuletada tuy
    m.plate([(0, 0), (.06, .12), (.055, .28), (0, .42), (-.05, .28), (-.045, .12)], .02, hexc("ffd84a"), "head", loc=(-.31, .06, 1.68), rot=(-38, -24, 70), bevel=.006)
    # Sadak
    q0, q1 = Vector((.12, .3, .72)), Vector((-.2, .36, 1.2))
    m.tube([q0, q0.lerp(q1, .5), q1], (.095, .11, .12), LEATHER, "torso", seg=12)
    m.tube([q0.lerp(q1, .86), q0.lerp(q1, 1.02)], (.135, .135), GOLD, "torso", seg=12)
    d = (q1 - q0).normalized()
    for i in range(5):
        a = i * 1.26
        o = Vector((C(a) * .06, S(a) * .05, S(a) * .03))
        m.tube([q1 + o - d * .05, q1 + o + d * .2], (.012, .012), hexc("d9b27a"), "torso", seg=5)
        m.tube([q1 + o + d * .1, q1 + o + d * .16, q1 + o + d * .25], (.012, .045, .03), (OR if i % 2 else hexc("fff3d6")), "torso", seg=6, flat=.35)
    # Yay: isiktan kiris. Dik tutulur, one dogru bakar.
    x, y, z = HAND_L
    bow = [(x, y + .2, z - .66), (x, y + .03, z - .52), (x, y - .1, z - .26), (x, y - .06, z), (x, y - .1, z + .26), (x, y + .03, z + .52), (x, y + .2, z + .66)]
    m.tube(bow, (.018, .045, .055, .05, .055, .045, .018), hexc("b8743a"), "propL", seg=10, up=(1, 0, 0), steps=5)
    m.tube([(x, y - .06, z - .1), (x, y - .06, z + .1)], (.062, .062), LEATHER_D, "propL", seg=10)
    for s in (-1, 1):
        m.tube([(x, y - .102, z + s * .2), (x, y - .1, z + s * .3)], (.066, .066), GOLD, "propL", seg=10)
        m.ball((x, y + .2, z + s * .66), .04, GOLD, "propL", seg=10, rings=6)
    m.tube([(x, y + .2, z - .65), (x, y + .2, z + .65)], (.012, .012), LIGHT, "propL", seg=6)
    m.ball((x, y - .13, z), .045, LIGHT, "propL", seg=10, rings=6)

    clips = base_clips(lean=12, arm=30)
    aim = {"armL": (-78, 0, -26), "propL": (78, 0, 26)}
    clips["attack"] = (12, {
        "torso": [(0, (0, 0, 0)), (4, (0, 0, -38)), (7, (-3, 0, -34)), (12, (0, 0, 0))],
        "head": [(0, (0, 0, 0)), (4, (0, 0, 36)), (7, (0, 0, 32)), (12, (0, 0, 0))],
        "armL": [(0, (0, 0, 0)), (3, (-84, 0, 10)), (8, (-84, 0, 10)), (12, (0, 0, 0))],
        "propL": [(0, (0, 0, 0)), (3, (84, 0, 24)), (8, (84, 0, 24)), (12, (0, 0, 0))],
        "armR": [(0, (0, 0, 0)), (2, (-76, 0, 50)), (5, (-70, 0, -20)), (7, (-60, 0, -50)), (12, (0, 0, 0))],
        "foreR": [(0, (0, 0, 0)), (2, (0, 0, 20)), (5, (-30, 0, 60)), (7, (-20, 0, 20)), (12, (0, 0, 0))],
        "cape1": [(0, (0, 0, 0)), (8, (-16, 0, 0)), (12, (0, 0, 0))],
    })
    clips["special"] = (24, {
        "root": [(0, (0, 0, 0), (0, 0, 0)), (5, (0, 0, 0), (0, 0, -.06)), (10, (0, 0, 0), (0, 0, .55)), (16, (0, 0, 0), (0, 0, .5)), (22, (0, 0, 0), (0, 0, 0)), (24, (0, 0, 0), (0, 0, 0))],
        "torso": [(0, (0, 0, 0)), (8, (-26, 0, -34)), (16, (-22, 0, -34)), (24, (0, 0, 0))],
        "head": [(0, (0, 0, 0)), (8, (-16, 0, 30)), (16, (-10, 0, 30)), (24, (0, 0, 0))],
        "armL": [(0, (0, 0, 0)), (7, (-112, 0, 10)), (16, (-112, 0, 10)), (24, (0, 0, 0))],
        "propL": [(0, (0, 0, 0)), (7, (86, 0, 24)), (16, (86, 0, 24)), (24, (0, 0, 0))],
        "armR": [(0, (0, 0, 0)), (7, (-96, 0, 40)), (12, (-80, 0, -30)), (15, (-60, 0, -60)), (24, (0, 0, 0))],
        "legR": [(0, (0, 0, 0)), (10, (46, 0, 0)), (16, (40, 0, 0)), (24, (0, 0, 0))],
        "legL": [(0, (0, 0, 0)), (10, (-34, 0, 0)), (16, (-30, 0, 0)), (24, (0, 0, 0))],
        "cape1": [(0, (0, 0, 0)), (10, (-46, 0, 0)), (24, (0, 0, 0))],
    })
    clips["cheer-loop"] = (30, cheer({"armL": (-140, 0, -10), "propL": (110, 0, 0), "armR": (-40, 40, 0)}))
    return m, clips


# ---------------------------------------------------------------- ortak hareketler
def base_clips(lean, arm):
    z = (0, 0, 0)
    idle = {
        "hips": [(0, z, z), (30, z, (0, 0, -.018)), (60, z, z)],
        "torso": [(0, z), (30, (3, 0, 0)), (60, z)],
        "head": [(0, z), (16, (0, 0, 5)), (34, (-2, 0, -4)), (60, z)],
        "armR": [(0, z), (30, (-5, 4, 0)), (60, z)],
        "armL": [(0, z), (30, (-5, -4, 0)), (60, z)],
        "cape1": [(0, (0, 0, 0)), (30, (-5, 0, 0)), (60, (0, 0, 0))],
        "cape2": [(0, (-3, 0, 0)), (36, (-10, 0, 2)), (60, (-3, 0, 0))],
    }
    n = 16
    run = {
        "root": [(0, z, (0, 0, .0)), (4, z, (0, 0, .1)), (8, z, (0, 0, 0)), (12, z, (0, 0, .1)), (16, z, (0, 0, 0))],
        "hips": [(0, (0, 0, -8)), (8, (0, 0, 8)), (16, (0, 0, -8))],
        "torso": [(0, (lean, 0, 15)), (8, (lean, 0, -15)), (16, (lean, 0, 15))],
        "head": [(0, (-lean * .7, 0, -8)), (8, (-lean * .7, 0, 8)), (16, (-lean * .7, 0, -8))],
        "legR": [(0, (-50, 0, 0)), (4, (4, 0, 0)), (8, (50, 0, 0)), (12, (0, 0, 0), (0, -.03, .11)), (16, (-50, 0, 0))],
        "legL": [(0, (50, 0, 0)), (4, (0, 0, 0), (0, -.03, .11)), (8, (-50, 0, 0)), (12, (4, 0, 0)), (16, (50, 0, 0))],
        "armR": [(0, (arm, 0, 0)), (8, (-arm, 0, 0)), (16, (arm, 0, 0))],
        "armL": [(0, (-arm, 0, 0)), (8, (arm, 0, 0)), (16, (-arm, 0, 0))],
        "cape1": [(0, (-24, 0, 0)), (4, (-32, 0, 0)), (8, (-24, 0, 0)), (12, (-32, 0, 0)), (16, (-24, 0, 0))],
        "cape2": [(0, (-24, 0, 6)), (4, (-8, 0, 0)), (8, (-24, 0, -6)), (12, (-8, 0, 0)), (16, (-24, 0, 6))],
    }
    # Konumu olmayan anahtarlara sifir konum ekle ki kemik geri donsun.
    for k in ("legR", "legL"):
        run[k] = [t if len(t) > 2 else (t[0], t[1], z) for t in run[k]]
    return {"idle-loop": (60, idle), "run-loop": (n, run)}


def cheer(pose):
    z = (0, 0, 0)
    c = {
        "root": [(0, z, z), (5, z, (0, 0, -.05)), (13, z, (0, 0, .28)), (21, z, (0, 0, -.04)), (30, z, z)],
        "head": [(0, (-12, 0, 0)), (15, (-18, 0, 6)), (30, (-12, 0, 0))],
        "cape1": [(0, (-6, 0, 0)), (15, (-34, 0, 0)), (30, (-6, 0, 0))],
        "legR": [(0, z), (13, (24, 0, 0)), (22, z), (30, z)],
        "legL": [(0, z), (13, (-18, 0, 0)), (22, z), (30, z)],
    }
    for b, r in pose.items():
        c[b] = [(0, r), (15, (r[0] - 12, r[1], r[2])), (30, r)]
    return c


if __name__ == "__main__":
    args = sys.argv[1:]
    rd = args[args.index("--render") + 1] if "--render" in args else None
    names = [a for a in args if a in ("warrior", "mage", "ranger")] or ["warrior", "mage", "ranger"]
    os.makedirs(OUT, exist_ok=True)
    for n in names:
        m, clips = {"warrior": warrior, "mage": mage, "ranger": ranger}[n]()
        m.finish(bones(), clips, os.path.join(OUT, n + ".glb"))
        if rd:
            shots = [("idle-loop", 0, 28, 12), ("idle-loop", 0, 205, 25), ("run-loop", 0, 35, 53), ("attack", 8, 30, 20), ("special", 12, 30, 20)]
            for i, (c, f, yaw, pitch) in enumerate(shots):
                render(m, os.path.join(rd, "%s_%d.png" % (n, i)), c, f, yaw, pitch)
