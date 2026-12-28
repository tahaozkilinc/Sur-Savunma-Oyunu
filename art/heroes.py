"""Uc kahraman: savasci, buyucu, okcu. Her birinin dort kademesi var: koylu giysisinden usta kiyafetine.
Kademe 0 iskelet ve hareketlerle models/heroes/*.glb olur; 1-3 build/gear/<ad>_t<n>.glb (tools/import_gear.gd cevirir).
Kose renginin alfasi malzemeyi soyler (shaders/toon_skin.gdshaderinc): 1 ten, .97 kumas, .94 deri, .91 orgu zirh, .88 ahsap, .8 metal.
Kullanim: python art/heroes.py [warrior mage ranger] [--render KLASOR]"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "models", "heroes")
S, C = math.sin, math.cos

def cloth(h): return hexc(h, .97)
def hide(h): return hexc(h, .94)
def mail(h): return hexc(h, .91)
def wood(h): return hexc(h, .88)


SKIN = hexc("f0bb92"); SKIN2 = hexc("e3a17a"); DARK = hexc("2a2230"); WHITE = hexc("ffffff", .5)
GOLD = hexc("d8a544", .8); IRON = hexc("8c94a4", .8); STEEL = hexc("b4bfd0", .8); STEEL_D = hexc("6f7a90", .8)
LEATHER = hide("8a5836"); LEATHER_D = hide("583827"); ROPE = cloth("c9a873"); LINEN = cloth("d9c8a4")
OAK = wood("9a6a40"); OAK_D = wood("6b4629")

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


# Arma: mazgalli kale kulesi
KEEP = [(-.1, .12), (-.055, .12), (-.055, .08), (-.025, .08), (-.025, .12), (.025, .12), (.025, .08), (.055, .08), (.055, .12), (.1, .12), (.1, .03), (.07, .01), (.07, -.09), (.1, -.12), (-.1, -.12), (-.07, -.09), (-.07, .01), (-.1, .03)]


def swing(dz, dx=0.0, dy=0.0):
    """Sag elde one egik tutulan silahin ustundeki nokta."""
    return tuple(Vector(HAND_R) + Euler((math.radians(38), 0, 0)).to_matrix() @ Vector((dx, dy, dz)))


def hair(m, col, y=0.0, long=False, hat=False):
    """Kisa, tutam tutam sac. hat: baslik altindan tasmasin."""
    m.ball((0, .045 + y, 1.475), .352, col, "head", scale=(1.02, .96, .97 if not hat else .8), seg=22, rings=14, grad=.08)
    for i, (x, l) in enumerate(() if hat else ((-.24, .1), (-.13, .13), (0, .1), (.12, .14), (.23, .1))):
        m.tube([(x * .75, -.2 + y, 1.735), (x, -.305 + y, 1.66), (x * 1.12 + .02, -.325 + y, 1.66 - l)], (.085, .075, .012), lum(col, 1.06 if i % 2 else .95), "head", seg=9, flat=.7)
    for i in range(7):
        a = math.radians(95 + i * 28.3)
        x, yy = S(a) * .32, -C(a) * .29 + .05 + y
        m.tube([(x * .9, yy * .95, 1.5), (x * 1.08, yy * 1.08, 1.34), (x * .98, yy * 1.05, 1.2 - (.12 if long else 0))], (.1, .1, .012), lum(col, .92 + .1 * (i % 2)), "head", seg=8, flat=.7)


def blade(m, l, w, guard, grip=LEATHER_D, col=STEEL, bone="propR"):
    k = dict(rot=(38, 0, 0))
    m.plate([(-w * .9, 0), (-w, l * .5), (-w * .82, l * .84), (0, l), (w * .82, l * .84), (w, l * .5), (w * .9, 0)], .06, col, bone, loc=swing(.18), bevel=.025, **k)
    m.plate([(-.018, 0), (-.018, l * .66), (0, l * .74), (.018, l * .66), (.018, 0)], .068, STEEL_D, bone, loc=swing(.2), bevel=0, **k)
    m.tube([swing(-.15), swing(0), swing(.14)], (.038, .042, .04), grip, bone, seg=10)
    m.box(swing(.16), (w * 2 + .2, .085, .07), guard, bone, bevel=.025, **k)
    m.ball(swing(-.18), .056, guard, bone, seg=12, rings=8)


def belt(m, col, buckle, z=.655, sy=.86, r=.3):
    m.lathe((0, 0, 0), [(r - .02, z - .05), (r + .012, z - .04), (r + .012, z + .04), (r - .02, z + .05)], col, "hips", scale=(1, sy, 1), seg=24)
    if buckle:
        m.box((0, -(r + .012) * sy, z), (.13, .04, .11), buckle, "hips", bevel=.025)
    else:   # ip kemer: dugum ve sarkan uclar
        m.ball((.07, -r * sy - .02, z), .045, col, "hips", seg=10, rings=6)
        for dx, l in ((.05, .17), (.1, .13)):
            m.tube([(.07, -r * sy - .03, z), (dx, -r * sy - .05, z - l)], (.02, .026), col, "hips", seg=7)


def split(top=.6, span=.25, amt=.5):
    """Etek kumasi: asagi indikce bacaklarla birlikte oynar."""
    def f(p):
        k = max(0, min(1, (top - p.z) / span)) * amt
        l = max(0, min(1, p.x / .2 + .5))
        return {"hips": 1 - k, "legL": k * l, "legR": k * (1 - l)}
    return f


def patch(m, loc, rot, col, w):
    """Yamali giysi: dikisleri gorunen kucuk kumas."""
    m.box(loc, (.13, .025, .12), col, w, rot=rot, bevel=.012)
    R = Euler([math.radians(a) for a in rot]).to_matrix()
    for x, z in ((-.045, .06), (.03, .06), (.065, 0), (-.065, .01), (.03, -.06), (-.04, -.06)):
        m.box(tuple(Vector(loc) + R @ Vector((x, -.012, z))), (.012, .016, .035) if abs(z) > .03 else (.035, .016, .012), LINEN, w, rot=rot, bevel=0)


def boots(m, s, t, pants):
    if t == 0:   # bez dolak ve carik
        leg(m, s, pants, LINEN, ROPE)
    else:
        leg(m, s, pants, LEATHER if t < 3 else LEATHER_D, LEATHER_D if t < 3 else GOLD)


# ---------------------------------------------------------------- savasci
def warrior(t=3):
    m = Model("warrior")
    BLUE, BLUE_D, HAIR = cloth("3f67a3"), cloth("2f4d7d"), hexc("a3552a")
    pants = cloth("5a4a3e")
    for s in (-1, 1):
        n = "L" if s > 0 else "R"
        boots(m, s, t, pants)
        arm(m, s, (LINEN, LINEN, mail("8b94a3"), mail("8b94a3"))[t], (SKIN, LEATHER, LEATHER, STEEL)[t], SKIN if t < 2 else LEATHER_D, r=.128)
        if t == 0:
            m.lathe((s * .455, -.012, .845), [(.115, -.03), (.14, -.02), (.135, .03), (.115, .04)], BLUE_D, "arm" + n, rot=(0, s * 30, 0), seg=14)
        if t in (1, 2):
            for k in (.25, .7):
                p = Vector((s * .48, -.02, .8)).lerp(Vector((s * .545, -.19, .635)), k)
                m.lathe(p, [(.095, -.018), (.112, 0), (.095, .018)], LEATHER_D, "fore" + n, rot=(42, 0, 0), seg=12)
        if t == 1:
            m.lathe((s * .37, 0, 1.03), [(.18, -.08), (.2, -.04), (.14, .08), (0, .13)], LEATHER, "arm" + n, rot=(0, s * 26, 0), seg=16)
        if t == 2:
            for i in range(3):
                m.lathe((s * (.36 + .055 * i), 0, 1.06 - .055 * i), [(.2, -.06), (.215, -.045), (.18, .05), (.1, .09)], STEEL_D if i % 2 else IRON, "arm" + n, rot=(0, s * (24 + 8 * i), 0), seg=18)
        if t == 3:
            m.lathe((s * .4, 0, 1.0), [(.225, -.07), (.25, -.05), (.235, .05), (.16, .15), (0, .2)], STEEL, "arm" + n, rot=(0, s * 24, 0), scale=(1, 1.08, 1), seg=20)
            m.lathe((s * .4, 0, 1.0), [(.24, -.085), (.266, -.065), (.26, -.03), (.235, -.03)], GOLD, "arm" + n, rot=(0, s * 24, 0), scale=(1, 1.08, 1), seg=20)
            m.lathe((s * .51, -.09, .73), [(.12, -.1), (.135, -.06), (.125, .06), (.15, .1), (.12, .11)], STEEL, "fore" + n, rot=(35, 0, 0), seg=14)
            m.ball((s * .17, -.1, .4), .1, STEEL, "leg" + n, scale=(1, .7, 1.1), seg=12, rings=8)
    fold = lambda a, k: 1 + .05 * (1 - k) * C(a * 7)
    skirt = split()
    z0 = (.38, .36, .33, .3)[t]
    under = (LINEN, LINEN, mail("8b94a3"), mail("8b94a3"))[t]
    m.lathe((0, 0, 0), [(.355, z0), (.34, z0 + .08), (.28, .62)], under, skirt, scale=(1, .88, 1), seg=36, wave=fold, grad=.08)
    if t < 2:
        m.lathe((0, 0, 0), [(.345, z0 + .005), (.372, z0 - .005), (.365, z0 + .045), (.34, z0 + .05)], BLUE_D, skirt, scale=(1, .88, 1), seg=36, wave=fold)
    # Govde: keten gomlek > deri yelek > orgu zirh ve onluk > celik gogusluk
    prof = [(.25, .58), (.27, .68), (.325, .88), (.325, 1.0), (.23, 1.12), (.13, 1.17)]
    m.lathe((0, 0, 0), prof, under, "torso", scale=(1, .8, 1), seg=24, grad=.05)
    if t == 0:
        m.plate([(-.07, .1), (.07, .1), (0, -.12)], .03, SKIN, "torso", loc=(0, -.235, 1.05), rot=(-22, 0, 0), bevel=.008)
        m.tube([(-.05, -.26, 1.04), (.05, -.265, 1.0)], (.011, .011), ROPE, "torso", seg=6)
        m.tube([(.05, -.26, 1.04), (-.05, -.265, 1.0)], (.011, .011), ROPE, "torso", seg=6)
        patch(m, (.17, -.225, .84), (4, 0, 26), BLUE_D, "torso")
        patch(m, (-.15, -.29, .47), (12, 0, -22), cloth("7d6a4c"), skirt)
        belt(m, ROPE, None, sy=.88)
    if t == 1:
        m.lathe((0, 0, 0), [(.27, .6), (.29, .7), (.342, .88), (.342, .98), (.3, 1.05)], LEATHER, "torso", scale=(1, .81, 1), seg=24)
        for i in range(4):
            m.tube([(-.07, -.262 - .004 * i, .74 + i * .07), (.07, -.262 - .004 * i, .77 + i * .07)], (.012, .012), LINEN, "torso", seg=6)
        belt(m, LEATHER_D, IRON, sy=.88)
    if t == 2:
        m.plate([(-.17, .3), (.17, .3), (.19, 0), (.17, -.6), (-.17, -.6), (-.19, 0)], .035, BLUE, lambda p: {"torso": 1.0} if p.z > .64 else skirt(p), loc=(0, -.285, .82), rot=(-3, 0, 0), bevel=.012, dome=.03)
        m.plate([(-.17, .035), (.17, .035), (.17, -.035), (-.17, -.035)], .045, LINEN, skirt, loc=(0, -.32, .26), rot=(-3, 0, 0), bevel=.01)
        m.plate(KEEP, .03, LINEN, "torso", loc=(0, -.335, .93), rot=(-4, 0, 0), bevel=.004)
        belt(m, LEATHER_D, IRON, sy=.96, r=.315)
    if t == 3:
        m.lathe((0, 0, 0), [(.27, .6), (.3, .7), (.36, .88), (.37, 1.0), (.28, 1.12), (.14, 1.17)], STEEL, "torso", scale=(1, .8, 1), seg=24, grad=.06)
        m.lathe((0, 0, 0), [(.18, 1.1), (.24, 1.13), (.22, 1.2), (.15, 1.21)], GOLD, "torso", scale=(1, .9, 1), seg=20)
        m.tube([(0, -.3, 1.06), (0, -.315, .9), (0, -.25, .68)], (.02, .028, .02), STEEL_D, "torso", seg=8)
        for i in range(8):
            a = math.tau * (i + .5) / 8
            m.box((S(a) * .31, -C(a) * .265, .5), (.2, .04, .25), BLUE if i % 2 else BLUE_D, skirt, rot=(8 * C(a), 8 * S(a), math.degrees(a)), bevel=.018)
        belt(m, LEATHER_D, GOLD, sy=.88, r=.315)
    if t == 1:
        cape(m, cloth("7a5c40"), ROPE, w0=.26, w1=.38, z1=.55, out=.14)
    if t >= 2:
        cape(m, BLUE, LINEN if t == 2 else GOLD, z1=.32 if t == 2 else .2)
        for s in (-1, 1):
            m.ball((s * .24, -.17, 1.1), .055, IRON if t == 2 else GOLD, "torso", scale=(1, .6, 1), seg=12, rings=8)
    face(m, HAIR)
    m.ball((0, -.24, 1.2), .13, HAIR, "head", seg=12, rings=8)
    m.ball((0, -.12, 1.27), .24, HAIR, "head", scale=(1.12, .85, .72), seg=18, rings=10)
    for i, (x, l) in enumerate(((-.2, .1), (-.1, .17), (0, .22), (.1, .17), (.2, .1))):
        l *= (.35, .6, .9, 1)[t]
        m.tube([(x, -.2, 1.27), (x * 1.05, -.3, 1.17), (x * .8, -.3, 1.14 - l)], (.09, .075, .012), lum(HAIR, 1.08 if i % 2 else .95), "head", seg=9)
    for s in (-1, 1):
        m.tube([(0, -.36, 1.325), (s * .1, -.355, 1.31), (s * .21, -.27, 1.27)], (.036, .045, .01), lum(HAIR, 1.14), "head", seg=9)
    if t == 0:
        hair(m, HAIR)
        m.lathe((0, .02, 1.555), [(.345, -.03), (.372, -.02), (.37, .025), (.34, .035)], BLUE_D, "head", rot=(-8, 0, 0), seg=26)
    if t == 1:   # percinli demir baslik
        hair(m, HAIR, hat=True)
        m.lathe((0, .02, 1.53), [(.365, 0), (.385, .04), (.35, .16), (.24, .28), (.1, .34), (0, .35)], IRON, "head", scale=(1, 1.02, 1), seg=24)
        m.lathe((0, .02, 1.53), [(.37, -.02), (.402, -.01), (.402, .045), (.375, .055)], LEATHER, "head", scale=(1, 1.02, 1), seg=24)
        for i in range(8):
            a = math.tau * (i + .5) / 8
            m.ball((S(a) * .4, -C(a) * .408 + .02, 1.548), .02, IRON, "head", seg=8, rings=5)
    if t >= 2:   # burun siperli migfer, yanlarda orgu
        metal = IRON if t == 2 else STEEL
        m.lathe((0, .01, 1.5), [(.355, 0), (.375, .05), (.35, .16), (.25, .29), (.1, .37), (0, .4)], metal, "head", scale=(1, 1.02, 1), seg=26)
        m.lathe((0, .01, 1.5), [(.36, -.02), (.398, -.008), (.398, .055), (.37, .068)], STEEL_D if t == 2 else GOLD, "head", scale=(1, 1.02, 1), seg=26)
        def guard(u, v):
            a = math.radians(62 + u * 236)
            r = .36 + .03 * v
            return Vector((S(a) * r, -C(a) * r + .01, 1.52 - (.36 if t == 2 else .3) * v * (1 - .35 * abs(C(a / 2)))))
        m.sheet(guard, 21, 5, .035, mail("8b94a3") if t == 2 else STEEL_D, "head")
        m.box((0, -.385, 1.5), (.07, .045, .2), STEEL_D if t == 2 else GOLD, "head", bevel=.018, rot=(-6, 0, 0))
        for i in range(4):
            a = math.tau * i / 4 + math.pi / 4
            m.tube([(S(a) * .37, -C(a) * .375 + .01, 1.55), (S(a) * .27, -C(a) * .275 + .01, 1.78), (0, .01, 1.905)], (.022, .02, .012), STEEL_D, "head", seg=6)
    if t == 3:   # kizil sorguc
        crest = [(-.34, .02), (-.3, .2), (-.16, .33), (.02, .37), (.2, .32), (.36, .16), (.46, -.08), (.36, -.06), (.27, .06), (.12, .16), (-.05, .18), (-.22, .1)]
        m.plate(crest, .11, cloth("b23b32"), "head", loc=(0, .02, 1.69), rot=(0, 0, 90), bevel=.035, seg=2)
    # Silah: sopa > kisa kilic > uzun kilic > sovalye kilici
    if t == 0:
        m.tube([swing(-.16), swing(.1), swing(.45), swing(.72), swing(.86)], (.034, .038, .062, .098, .07), OAK, "propR", seg=11)
        m.tube([swing(-.1), swing(.09)], (.046, .046), LINEN, "propR", seg=10)
        for d, a in ((.5, .4), (.62, 2.6), (.72, 4.6)):
            m.ball(swing(d, C(a) * .08, S(a) * .08), .03, OAK_D, "propR", seg=8, rings=6)
    elif t == 1:
        blade(m, .7, .07, IRON, OAK_D, IRON)
    elif t == 2:
        blade(m, .95, .08, STEEL_D)
    else:
        blade(m, 1.06, .105, GOLD, cloth("8a2f2a"))
    # Kalkan: tahta > perçinli yuvarlak > damla > armali
    k = dict(rot=(0, 0, 38))
    c = Vector((.66, -.27, .72))
    f = Vector((S(math.radians(38)), -C(math.radians(38)), 0))
    if t < 2:
        r = .26 if t == 0 else .33
        disc = [(S(math.tau * i / 18) * r, C(math.tau * i / 18) * r) for i in range(18)]
        m.plate(disc, .05, OAK, "propL", loc=c, bevel=.012, dome=.02, **k)
        rx = Vector((C(math.radians(38)), S(math.radians(38)), 0))
        for i in (-1, 0, 1):   # tahta aralari
            h = math.sqrt(r * r - (i * r * .5) ** 2) * .94
            q = c + rx * (i * r * .5) + f * .043
            m.tube([q - Vector((0, 0, h)), q + Vector((0, 0, h))], (.009, .009), OAK_D, "propL", seg=5)
        if t == 1:
            ring = [c + rx * (S(math.tau * i / 20) * r) + Vector((0, 0, C(math.tau * i / 20) * r)) + f * .02 for i in range(21)]
            m.tube(ring, (.03,) * 21, IRON, "propL", seg=8, steps=1)
            m.ball(c + f * .05, .095, IRON, "propL", scale=(1, 1, 1), seg=14, rings=9)
        else:
            m.box(c + f * .045, (.4, .02, .07), LEATHER, "propL", bevel=.008, **k)
    else:
        sh = [(-.27, .27), (0, .33), (.27, .27), (.3, .02), (.19, -.24), (0, -.42), (-.19, -.24), (-.3, .02)]
        m.plate(sh, .06, STEEL_D if t == 2 else GOLD, "propL", loc=c, bevel=.012, dome=.06, scale=1.08, **k)
        m.plate(sh, .06, BLUE, "propL", loc=c + f * .03, bevel=.008, dome=.07, scale=.92, **k)
        m.plate([(x * 1.45, z * 1.45) for x, z in KEEP], .04, LINEN if t == 2 else GOLD, "propL", loc=c + f * .088 + Vector((0, 0, .02)), bevel=.006, dome=.02, **k)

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
def mage(t=3):
    m = Model("mage")
    P, PD, HAIR = cloth(("77718a", "6b5f93", "63528f", "58448a")[t]), cloth(("5d5870", "4f4672", "463a70", "3b2d66")[t]), hexc("e2ddd6")
    TR = (ROPE, ROPE, hexc("b08a4e", .8), GOLD)[t]
    for s in (-1, 1):
        leg(m, s, PD, LEATHER if t else LINEN, LEATHER_D if t else ROPE)
    robe = split(.62, .45)
    wave = lambda a, k: 1 + .07 * (1 - k) * C(a * 8)
    z0 = (.24, .18, .12, .1)[t]
    m.lathe((0, 0, 0), [(.4 + t * .022, z0), (.4, .26), (.33, .45), (.27, .64)], P, robe, seg=48, wave=wave, grad=.1)
    m.lathe((0, 0, 0), [(.39 + t * .022, z0), (.42 + t * .024, z0 - .012), (.41 + t * .022, z0 + .05), (.38 + t * .022, z0 + .06)], PD if t < 2 else TR, robe, seg=48, wave=wave)
    m.lathe((0, 0, 0), [(.26, .6), (.27, .72), (.31, .9), (.3, 1.02), (.2, 1.13), (.12, 1.17)], P, "torso", scale=(1, .82, 1), seg=24)
    if t == 0:
        patch(m, (.13, -.38, .4), (14, 0, 20), cloth("8c7a5c"), robe)
        patch(m, (-.16, -.225, .9), (0, 0, -28), PD, "torso")
    else:
        m.plate([(-.1, .3), (.1, .3), (.12, 0), (.1, -.5), (-.1, -.5), (-.12, 0)], .03, LINEN, lambda p: {"torso": 1.0} if p.z > .64 else robe(p), loc=(0, -.29, .78), rot=(-9, 0, 0), bevel=.01)
    belt(m, ROPE if t < 2 else LEATHER_D, None if t < 2 else TR, z=.665, sy=.9, r=.295)
    # Belde ot kesesi ve kucuk siseler: simyaci havasi
    if t >= 1:
        m.ball((-.23, -.2, .58), .085, LEATHER, "hips", scale=(1, .8, 1.15), seg=12, rings=8)
        m.lathe((-.23, -.2, .67), [(.03, -.03), (.05, 0), (.045, .03)], ROPE, "hips", seg=10)
    if t >= 2:
        for x, c in ((.2, "8a9a4a"), (.28, "a8583c")):
            m.lathe((x, -.24 + (x - .2) * .8, .56), [(0, -.07), (.042, -.05), (.042, .02), (.018, .05), (.018, .08), (0, .08)], hexc(c, .8), "hips", seg=9)
    # Omuzluk pelerin
    if t >= 1:
        lo = (0, .98, .92, .88)[t]
        m.lathe((0, 0, 0), [(.42 + .015 * t, lo), (.41, lo + .06), (.32, 1.08), (.2, 1.16)], PD, "torso", scale=(1, .86, 1), seg=36, wave=lambda a, k: 1 + .04 * (1 - k) * C(a * 9))
        m.lathe((0, 0, 0), [(.41 + .015 * t, lo - .005), (.445 + .015 * t, lo - .015), (.435 + .015 * t, lo + .035), (.41, lo + .045)], TR, "torso", scale=(1, .86, 1), seg=36, wave=lambda a, k: 1 + .04 * C(a * 9))
        m.ball((0, -.32, 1.06), .045, TR if t > 1 else OAK_D, "torso", scale=(1, .6, 1), seg=12, rings=8)
    else:
        m.lathe((0, 0, 0), [(.2, 1.07), (.27, 1.1), (.25, 1.17), (.18, 1.18)], PD, "torso", scale=(1, .9, 1), seg=24)
    for s in (-1, 1):
        n = "L" if s > 0 else "R"
        arm(m, s, P, P, SKIN, r=.105)
        w = (.13, .16, .19, .2)[t]
        m.tube([(s * .47, -.01, .83), (s * .52, -.1, .72), (s * .555, -.19, .6)], (.1, .1 + w * .25, w), P, "fore" + n, seg=16)
        m.tube([(s * .545, -.172, .63), (s * .562, -.205, .575)], (w - .005, w + .013), PD if t < 2 else TR, "fore" + n, seg=16)
    if t >= 2:
        cape(m, PD, TR, w0=.22, w1=.42, z0=1.05, z1=(0, 0, .4, .2)[t], y0=.27, out=.3)
    # Ak sac, kisa sakal: koyun bilgesi
    face(m, HAIR, eye=hexc("3f3566"))
    m.ball((0, .06, 1.45), .355, HAIR, "head", scale=(1.03, .93, 1), seg=20, rings=12)
    for i in range(9):
        a = math.radians(70 + i * 27.5)
        x, y = S(a) * .33, -C(a) * .3 + .05
        m.tube([(x, y, 1.45), (x * 1.12, y * 1.1 + .02, 1.27), (x * 1.0, y * 1.12 + .03, 1.12 - .05 * S(a * 2) ** 2)], (.1, .11, .012), lum(HAIR, .9 + .1 * (i % 2)), "head", seg=9, flat=.7)
    bl = (.1, .17, .25, .33)[t]
    for i, (x, l) in enumerate(((-.17, .55), (-.085, .85), (0, 1), (.085, .85), (.17, .55))):
        m.tube([(x, -.2, 1.27), (x * 1.05, -.31, 1.17), (x * .6, -.33, 1.16 - bl * l)], (.09, .075, .012), lum(HAIR, 1.0 if i % 2 else .92), "head", seg=9)
    m.ball((0, -.13, 1.26), .225, HAIR, "head", scale=(1.1, .85, .66), seg=18, rings=10)
    for s in (-1, 1):
        m.tube([(0, -.365, 1.325), (s * .1, -.355, 1.305), (s * .2, -.28, 1.24)], (.034, .042, .01), HAIR, "head", seg=9)
    if t == 0:
        m.lathe((0, .02, 1.56), [(.345, -.03), (.375, -.02), (.37, .03), (.34, .04)], PD, "head", rot=(-8, 0, 0), seg=26)
        for i in range(5):
            x = -.22 + i * .11
            m.tube([(x * .7, -.18, 1.74), (x, -.3, 1.68), (x * 1.15, -.325, 1.6)], (.08, .07, .012), lum(HAIR, .95 + .05 * (i % 2)), "head", seg=8, flat=.7)
    else:   # genis kenarli kece sapka; kademe arttikca uzar
        brim = lambda a, k: 1 + .05 * S(a * 3 + 1)
        w = (0, .5, .56, .59)[t]
        m.lathe((0, .02, 1.57), [(.2, .06), (.3, .03), (w - .04, -.04), (w, -.02), (w - .02, .01), (.36, .08), (.2, .12)], P, "head", rot=(-15, 0, 0), seg=36, wave=brim)
        if t > 1:
            m.lathe((0, .02, 1.57), [(w - .03, -.05), (w + .022, -.025), (w - .005, .016), (w - .04, .008)], TR, "head", rot=(-15, 0, 0), seg=36, wave=brim)
        top = {1: [(0, .03, 1.58), (0, .05, 1.76), (.02, .12, 1.9), (.06, .22, 1.96)], 2: [(0, .03, 1.58), (0, .05, 1.78), (.02, .11, 1.96), (.08, .24, 2.06), (.14, .34, 2.03)],
               3: [(0, .03, 1.58), (0, .05, 1.8), (.02, .11, 2.02), (.09, .24, 2.17), (.2, .37, 2.17), (.27, .43, 2.07)]}[t]
        m.tube(top, {1: (.355, .27, .16, .03), 2: (.355, .27, .175, .09, .025), 3: (.355, .27, .185, .115, .065, .02)}[t], P, "head", seg=20, steps=4)
        m.tube([(0, .032, 1.62), (0, .038, 1.71)], (.35, .318), LEATHER_D if t < 3 else TR, "head", seg=22)
        m.plate([(0, 0), (.05, .1), (.045, .24), (0, .36), (-.045, .24), (-.04, .1)], .02, hexc("c9c2b0"), "head", loc=(.3, -.06, 1.7), rot=(-30, 26, -70), bevel=.006)
    # Asa: dal > budakli asa > tas baglanmis > tunc halkali kehribar
    x, y, z = HAND_R
    top = (1.2, 1.3, 1.36, 1.4)[t]
    m.tube([(x, y, .05), (x + .015, y, .4), (x - .012, y, .8), (x, y, top)], (.03, .036, .038, .05), OAK if t < 3 else OAK_D, "propR", seg=9)
    for zz, a in ((.35, 1), (.95, 4), (1.1, 2.4)):
        m.ball((x + C(a) * .034, y + S(a) * .034, zz), .024, OAK_D, "propR", seg=7, rings=5)
    m.tube([(x, y, .72), (x, y, .88)], (.05, .05), LINEN if t < 2 else LEATHER, "propR", seg=10)
    if t == 0:
        m.tube([(x, y, 1.12), (x + .09, y - .02, 1.27), (x + .1, y - .02, 1.4)], (.036, .028, .01), OAK, "propR", seg=8)
        m.tube([(x, y, 1.16), (x - .05, y + .02, 1.33)], (.04, .012), OAK, "propR", seg=8)
        for a, b in (((x + .1, y - .02, 1.36), 40), ((x + .06, y - .02, 1.25), -60)):
            m.plate([(0, 0), (.045, .06), (0, .15), (-.045, .06)], .012, cloth("6f8a4a"), "propR", loc=a, rot=(0, b, 0), bevel=0)
    elif t == 1:   # kivrilan kok
        pts = [(x + S(a) * r, y, 1.5 - C(a) * r) for a, r in ((0, .2), (.9, .2), (1.8, .19), (2.7, .175), (3.6, .16), (4.4, .13), (5.2, .09), (6.0, .05))]
        m.tube(pts, (.05, .05, .047, .043, .038, .033, .026, .012), OAK, "propR", seg=9, up=(0, 1, 0))
    elif t == 2:
        m.ball((x, y, 1.52), .15, hexc("8e939c"), "propR", scale=(.9, .8, 1.15), seg=7, rings=5, smooth=False)
        for a in (.3, 1.87):
            ring = [(x + C(a) * C(q) * .145, y + S(a) * C(q) * .135, 1.5 + S(q) * .175) for q in (math.tau * i / 14 for i in range(15))]
            m.tube(ring, (.018,) * 15, ROPE, "propR", seg=6, steps=1)
        m.tube([(x, y, 1.27), (x, y, 1.37)], (.062, .066), ROPE, "propR", seg=10)
    else:
        for zz in (1.24, 1.36):
            m.lathe((x, y, zz), [(.04, 0), (.068, .015), (.068, .05), (.04, .065)], GOLD, "propR", seg=12)
        ring = [(x + S(q) * .2, y, 1.63 - C(q) * .2) for q in (math.tau * i / 18 for i in range(19))]
        m.tube(ring, (.034,) * 19, GOLD, "propR", seg=9, steps=1, up=(0, 1, 0))
        m.ball((x, y, 1.63), .105, hexc("c9772a", .8), "propR", scale=(1, .85, 1.15), seg=14, rings=10)
        for q in (0, math.pi / 2, math.pi, -math.pi / 2):
            m.tube([(x + S(q) * .2, y, 1.63 - C(q) * .2), (x + S(q) * .09, y, 1.63 - C(q) * .1)], (.024, .018), GOLD, "propR", seg=7)
    if t >= 2:   # kemerde defter
        m.box((.36, -.02, .57), (.07, .2, .24), LEATHER_D, "hips", bevel=.015, rot=(0, 6, 0))
        m.box((.365, -.02, .57), (.045, .185, .225), LINEN, "hips", bevel=.008, rot=(0, 6, 0))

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
def ranger(t=3):
    m = Model("ranger")
    G, GD, OR = cloth(("7d8a55", "5f8550", "4d7a4a", "3f6d45")[t]), cloth(("5f6a40", "47653c", "3a5a38", "2e4d34")[t]), cloth("b5713a")
    HAIR = hexc("6b4028")
    TR = (ROPE, LEATHER_D, OR, GOLD)[t]
    for s in (-1, 1):
        n = "L" if s > 0 else "R"
        boots(m, s, t, cloth("6e5a48"))
        arm(m, s, LINEN, SKIN if t == 0 else LEATHER, SKIN if t < 2 else LEATHER_D, r=.108)
        if t == 0:
            m.lathe((s * .465, -.015, .83), [(.1, -.03), (.12, -.02), (.118, .03), (.1, .04)], LINEN, "arm" + n, rot=(0, s * 30, 0), seg=14)
        else:
            for k in (.25, .7):
                p = Vector((s * .48, -.02, .8)).lerp(Vector((s * .545, -.19, .635)), k)
                m.lathe(p, [(.085, -.018), (.1, 0), (.085, .018)], LEATHER_D if t < 3 else GOLD, "fore" + n, rot=(42, 0, 0), seg=12)
        if t >= 2:
            m.lathe((s * .36, 0, 1.03), [(.18, -.07), (.2, -.03), (.14, .08), (0, .12)], LEATHER, "arm" + n, rot=(0, s * 26, 0), seg=16)
            m.lathe((s * .36, 0, 1.03), [(.185, -.085), (.212, -.07), (.208, -.035), (.185, -.03)], LEATHER_D if t == 2 else GOLD, "arm" + n, rot=(0, s * 26, 0), seg=16)
    tunic = split()
    fold = lambda a, k: 1 + .06 * (1 - k) * C(a * 7)
    m.lathe((0, 0, 0), [(.35, .36), (.33, .42), (.27, .62)], G, tunic, scale=(1, .88, 1), seg=36, wave=fold, grad=.1)
    m.lathe((0, 0, 0), [(.335, .365), (.366, .355), (.36, .4), (.335, .41)], GD if t < 2 else TR, tunic, scale=(1, .88, 1), seg=36, wave=fold)
    m.lathe((0, 0, 0), [(.25, .58), (.27, .7), (.31, .9), (.3, 1.02), (.2, 1.13), (.12, 1.17)], G, "torso", scale=(1, .8, 1), seg=24)
    if t == 0:
        patch(m, (.16, -.215, .84), (4, 0, 26), cloth("8c7a5c"), "torso")
        m.plate([(-.065, .1), (.065, .1), (0, -.1)], .03, SKIN, "torso", loc=(0, -.225, 1.06), rot=(-24, 0, 0), bevel=.008)
    else:
        m.lathe((0, 0, 0), [(.27, .66), (.29, .72), (.325, .9), (.315, .97), (.28, .99)], LEATHER, "torso", scale=(1, .81, 1), seg=24)
        for i in range(4):
            m.tube([(-.06, -.25 - .005 * i, .74 + i * .06), (.06, -.25 - .005 * i, .765 + i * .06)], (.011, .011), LINEN, "torso", seg=6)
        m.box((.22, -.2, .6), (.13, .1, .14), LEATHER, "hips", rot=(0, 0, 45), bevel=.03)
    belt(m, ROPE if t == 0 else LEATHER_D, (None, IRON, IRON, GOLD)[t], z=.648, sy=.87, r=.288)
    m.tube([(.24, -.13, 1.1), (.08, -.275, .95), (-.14, -.26, .76), (-.25, -.12, .68)], (.032,) * 4, LEATHER_D, "torso", seg=8, flat=.5)
    if t >= 1:   # boyun atkisi
        m.lathe((0, -.01, 0), [(.2, 1.08), (.285, 1.12), (.275, 1.2), (.2, 1.24)], GD if t == 1 else OR, "torso", scale=(1, .92, 1), seg=24, wave=lambda a, k: 1 + .05 * C(a * 5))
    if t >= 2:
        cape(m, GD, TR, w0=.26, w1=.42, z1=.5 if t == 2 else .3, out=.18 if t == 2 else .24)
    face(m, HAIR, y=-.07 if t >= 2 else -.02, eye=hexc("33553a"), smile=True)
    if t < 2:
        hair(m, HAIR, long=True, hat=t == 1)
        m.lathe((0, .02, 1.555), [(.345, -.03), (.374, -.02), (.37, .025), (.34, .035)], LEATHER if t else GD, "head", rot=(-8, 0, 0), seg=26)
        if t == 1:   # sivri avci sapkasi
            m.lathe((0, .03, 1.58), [(.36, -.02), (.4, .0), (.385, .06), (.3, .16), (.16, .25), (0, .29)], G, "head", rot=(-10, 0, 0), scale=(1, 1.16, 1), seg=26)
            m.lathe((0, .03, 1.58), [(.37, -.025), (.43, .02), (.425, .075), (.39, .06)], GD, "head", rot=(-10, 0, 0), scale=(1, 1.16, 1), seg=26)
    else:
        m.ball((0, .1, 1.48), .385, G, "head", scale=(1.02, 1, 1.0), seg=24, rings=14)
        m.tube([(0, .28, 1.66), (0, .46, 1.68), (.02, .62, 1.56)], (.24, .12, .015), G, "head", seg=14)
        rim = [(S(a) * .355, -.17 - .05 * C(a), 1.45 + C(a) * .375) for a in (math.tau * i / 16 for i in range(17))]
        m.tube(rim, (.046,) * 17, TR if t == 3 else GD, "head", seg=9, steps=2)
        m.tube([(S(a) * .345, -.12, 1.45 + C(a) * .37) for a in (math.tau * i / 16 for i in range(17))], (.075,) * 17, G, "head", seg=9, steps=2)
        for x, dx, l in ((-.2, -.05, .1), (-.09, -.05, .13), (.03, .05, .14), (.15, .07, .11)):
            m.tube([(x * .8, -.24, 1.74), (x, -.33, 1.67), (x + dx, -.345, 1.66 - l)], (.075, .07, .008), HAIR, "head", seg=8, flat=.7)
    if t:
        m.plate([(0, 0), (.06, .12), (.055, .28), (0, .42), (-.05, .28), (-.045, .12)], .02, hexc(("", "d8cdb4", "d8cdb4", "c9493a")[t]), "head", loc=(-.31, .06, 1.68), rot=(-38, -24, 70), bevel=.006)
    # Sadak
    q0, q1 = Vector((.12, .3, .72)), Vector((-.2, .36, 1.2))
    m.tube([q0, q0.lerp(q1, .5), q1], (.085, .1, .11), LEATHER if t else OAK_D, "torso", seg=12)
    m.tube([q0.lerp(q1, .86), q0.lerp(q1, 1.02)], (.124, .124), (ROPE, LEATHER_D, LEATHER_D, GOLD)[t], "torso", seg=12)
    d = (q1 - q0).normalized()
    for i in range((2, 3, 5, 6)[t]):
        a = i * 1.26
        o = Vector((C(a) * .06, S(a) * .05, S(a) * .03))
        m.tube([q1 + o - d * .05, q1 + o + d * .2], (.012, .012), OAK, "torso", seg=5)
        m.tube([q1 + o + d * .1, q1 + o + d * .16, q1 + o + d * .25], (.012, .045, .03), OR if i % 2 else hexc("e8dfc8"), "torso", seg=6, flat=.35)
    # Yay: duz dal > av yayi > uzun yay > kivrik usta yayi
    x, y, z = HAND_L
    h = (.5, .56, .66, .7)[t]
    if t < 3:
        bow = [(x, y + .17, z - h), (x, y + .02, z - h * .7), (x, y - .07, z - h * .3), (x, y - .08, z), (x, y - .07, z + h * .3), (x, y + .02, z + h * .7), (x, y + .17, z + h)]
        tip = .17
    else:
        bow = [(x, y + .1, z - h - .04), (x, y + .14, z - h * .86), (x, y - .04, z - h * .5), (x, y - .1, z - h * .2), (x, y - .07, z), (x, y - .1, z + h * .2), (x, y - .04, z + h * .5), (x, y + .14, z + h * .86), (x, y + .1, z + h + .04)]
        tip = .14
    r = (.032, .038, .045, .05)[t]
    m.tube(bow, [.016 if i in (0, len(bow) - 1) else r * (1 if i % 2 else 1.08) for i in range(len(bow))], OAK if t < 3 else OAK_D, "propL", seg=10, up=(1, 0, 0), steps=5)
    m.tube([(x, y - .075, z - .1), (x, y - .075, z + .1)], (r + .012,) * 2, LINEN if t == 0 else LEATHER_D, "propL", seg=10)
    for s in (-1, 1):
        if t >= 2:
            m.tube([(x, y - .078, z + s * .17), (x, y - .07, z + s * .24)], (r + .014,) * 2, IRON if t == 2 else GOLD, "propL", seg=10)
        m.tube([(x, y + tip, z + s * (h * .86 if t == 3 else h)), (x, y + tip * .8 + .03, z)], (.008, .008), LINEN, "propL", seg=5)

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
    gear = os.path.join(HERE, "..", "build", "gear")
    os.makedirs(gear, exist_ok=True)
    os.makedirs(OUT, exist_ok=True)
    for n in names:
        for t in range(4):
            m, clips = {"warrior": warrior, "mage": mage, "ranger": ranger}[n](t)
            m.finish(bones(), clips if t == 0 or rd else {}, os.path.join(OUT, n + ".glb") if t == 0 else os.path.join(gear, "%s_t%d.glb" % (n, t)))
            if rd:
                for i, (c, f, yaw, pitch) in enumerate((("idle-loop", 0, 28, 12), ("idle-loop", 0, 205, 25))):
                    render(m, os.path.join(rd, "%s_%d%d.png" % (n, t, i)), c, f, yaw, pitch, size=(300, 400))
