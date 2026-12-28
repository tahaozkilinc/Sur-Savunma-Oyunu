"""Ekipman parcalari: 3 silah + 3 zirh (kahramana gore olculu) + 3 yuzuk bilekligi. Hepsi demir, ahsap, deri, kurk: isildayan parca yok.
Parcalar kahramanla ayni iskeleti kullanir; oyunda govdeyle tek mesh'e birlesir.
TRIM rengi oyunda esyanin kademe rengine boyanir.
Kullanim: python art/gear.py [warrior mage ranger] [--render KLASOR]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import heroes as H
from heroes import *

OUT = os.path.join(HERE, "..", "build", "gear")   # tools/import_gear.gd okur
TRIM = hexc("ff00ff", .8)
BONE = hexc("e6dcc2"); FUR = cloth("7b6250"); FUR_L = cloth("a08a70"); STONE = hexc("8e939c")

# omuz x, z, yaricap; gogus onu y, z; sirt y; bilek kalinligi
FIT = {"warrior": (.42, 1.03, .27, -.33, .92, .3, .16), "mage": (.36, 1.04, .23, -.34, .98, .3, .2), "ranger": (.37, 1.03, .22, -.31, .9, .34, .13)}


def weapon(m, hero, kind):
    if hero == "warrior":
        k = dict(rot=(38, 0, 0))
        if kind == "emberblade":      # agir: savas baltasi
            m.tube([swing(-.3), swing(.1), swing(.6), swing(.98)], (.04, .042, .042, .04), OAK, "propR", seg=10)
            for d in (-.24, .14, .5):
                m.tube([swing(d - .03), swing(d + .03)], (.052, .052), TRIM, "propR", seg=10)
            for s in (-1, 1):
                ax = [(s * .02, .13), (s * .16, .12), (s * .33, .27), (s * .4, .08), (s * .4, -.08), (s * .33, -.27), (s * .16, -.12), (s * .02, -.13)]
                m.plate(ax, .06, IRON, "propR", loc=swing(.78), bevel=.02, **k)
                m.plate([(s * .33, .245), (s * .37, .25), (s * .43, .08), (s * .43, -.08), (s * .37, -.25), (s * .33, -.245), (s * .37, 0)], .03, STEEL, "propR", loc=swing(.78), bevel=.008, **k)
            m.box(swing(.78), (.12, .12, .22), STEEL_D, "propR", bevel=.02, **k)
            m.ball(swing(1.0), .05, TRIM, "propR", seg=10, rings=7)
        elif kind == "stormcore":     # hafif: egri pala
            bl = [(-.05, 0), (-.06, .4), (-.03, .72), (.08, .98), (.21, 1.08), (.17, .86), (.13, .6), (.085, .3), (.05, 0)]
            m.plate(bl, .05, STEEL, "propR", loc=swing(.18), bevel=.016, **k)
            m.plate([(-.05, .1), (-.045, .42), (-.012, .7), (.05, .88), (.02, .62), (-.01, .35), (-.02, .1)], .058, STEEL_D, "propR", loc=swing(.18), bevel=0, **k)
            m.tube([swing(-.15), swing(0), swing(.14)], (.036, .04, .038), LEATHER_D, "propR", seg=10)
            m.box(swing(.16), (.27, .09, .06), TRIM, "propR", bevel=.02, **k)
            m.tube([swing(.16, -.12), swing(.05, -.17), swing(-.1, -.12), swing(-.17, 0)], (.02, .022, .022, .03), TRIM, "propR", seg=7)
        else:                         # keskin: dikenli topuz
            m.tube([swing(-.18), swing(.1), swing(.5), swing(.74)], (.038, .04, .04, .046), OAK_D, "propR", seg=10)
            for d in (-.16, .17, .62):
                m.tube([swing(d - .035), swing(d + .035)], (.056, .056), TRIM, "propR", seg=10)
            c = Vector(swing(.88))
            m.ball(c, .15, IRON, "propR", seg=14, rings=10)
            for i in range(14):
                z = 1 - 2 * (i + .5) / 14
                a = i * 2.4
                d = Vector((math.sqrt(1 - z * z) * C(a), math.sqrt(1 - z * z) * S(a), z))
                m.tube([c + d * .12, c + d * .25], (.042, .003), STEEL, "propR", seg=6, steps=1)
    elif hero == "mage":
        x, y, z = HAND_R
        m.tube([(x, y, .05), (x + .015, y, .4), (x - .012, y, .8), (x, y, 1.32)], (.032, .038, .04, .05), OAK_D, "propR", seg=9)
        m.tube([(x, y, .72), (x, y, .88)], (.052, .052), LEATHER, "propR", seg=10)
        for zz in (.12, 1.22):
            m.lathe((x, y, zz), [(.04, 0), (.07, .015), (.07, .06), (.04, .075)], TRIM, "propR", seg=12)
        if kind == "emberblade":      # agir: demir kusakli tas
            m.lathe((x, y, 1.5), [(0, -.2), (.15, -.15), (.19, 0), (.16, .16), (0, .22)], STONE, "propR", seg=7, smooth=False)
            for zz, r in ((1.4, .2), (1.6, .195)):
                m.lathe((x, y, zz), [(r - .03, -.03), (r, -.025), (r, .025), (r - .03, .03)], IRON, "propR", seg=7)
            m.lathe((x, y, 1.72), [(.07, -.03), (.08, 0), (0, .12)], TRIM, "propR", seg=8)
        elif kind == "stormcore":     # hafif: tuylu asa
            m.tube([(x, y, 1.3), (x + .04, y, 1.5), (x + .13, y, 1.62), (x + .2, y, 1.56), (x + .16, y, 1.47)], (.048, .04, .034, .026, .012), OAK_D, "propR", seg=8)
            for i, (dx, a, l) in enumerate(((.02, 150, .4), (.09, 168, .46), (.17, 186, .38))):
                f = [(0, 0), (.055, .1), (.05, l * .7), (0, l), (-.05, l * .7), (-.045, .1)]
                m.plate(f, .018, (BONE, hexc("6b7c8c"), hexc("c9b48c"))[i], "propR", loc=(x + dx, y - .05, 1.5 - .02 * i), rot=(0, a, 0), bevel=.005)
            m.tube([(x + .02, y - .05, 1.52), (x + .18, y - .05, 1.5)], (.03, .026), TRIM, "propR", seg=8)
        else:                         # keskin: geyik boynuzu
            for s in (-1, 1):
                m.tube([(x, y, 1.28), (x + s * .13, y, 1.42), (x + s * .22, y, 1.62), (x + s * .16, y, 1.86)], (.05, .045, .036, .006), BONE, "propR", seg=9)
                m.tube([(x + s * .17, y, 1.5), (x + s * .31, y - .02, 1.62)], (.032, .005), BONE, "propR", seg=7)
                m.tube([(x + s * .215, y, 1.62), (x + s * .34, y, 1.8)], (.028, .005), BONE, "propR", seg=7)
            m.lathe((x, y, 1.34), [(.06, -.05), (.085, -.03), (.085, .03), (.06, .05)], TRIM, "propR", seg=10)
    else:
        x, y, z = HAND_L
        w = "propL"
        m.tube([(x, y - .07, z - .1), (x, y - .07, z + .1)], (.062, .062), LEATHER_D, w, seg=10)
        h, tip, r = {"emberblade": (.76, .2, .058), "stormcore": (.56, .06, .042), "starshard": (.68, .16, .048)}[kind]
        for s in (-1, 1):
            q = lambda dy, dz: (x, y + dy, z + s * dz)
            m.tube([q(-.076, .12), q(-.074, .2)], (r + .018,) * 2, TRIM, w, seg=10)
            m.tube([q(tip, h), q(tip * .6 + .05, 0)], (.009, .009), LINEN, w, seg=5)
            if kind == "emberblade":      # agir: demir kusakli savas yayi
                m.tube([q(-.07, 0), q(-.08, .26), q(.03, .54), q(tip, h)], (r, r * 1.1, r * .9, .02), OAK_D, w, seg=10, up=(1, 0, 0))
                for dy, dz in ((-.085, .32), (-.02, .48)):
                    m.tube([q(dy, dz), q(dy + .025, dz + .06)], (r + .016, r + .012), IRON, w, seg=9)
                m.ball(q(tip, h), .036, TRIM, w, seg=9, rings=6)
            elif kind == "stormcore":     # hafif: kisa, kivrik yay
                m.tube([q(-.07, 0), q(-.13, .18), q(-.02, .4), q(.13, .5), q(.1, h + .04)], (r, r * 1.1, r * .9, r * .7, .012), OAK, w, seg=9, up=(1, 0, 0))
                m.plate([(0, 0), (.04, .08), (0, .24), (-.04, .08)], .014, BONE, w, loc=q(.02, .42), rot=(100, 0, 0), bevel=0)
            else:                         # keskin: boynuz uclu yay
                m.tube([q(-.07, 0), q(-.09, .24), q(.0, .46), q(.07, .56)], (r, r * 1.05, r * .9, r * .8), OAK, w, seg=9, up=(1, 0, 0))
                m.tube([q(.05, .53), q(.13, .64), q(.11, .8)], (r * .95, r * .7, .005), BONE, w, seg=8, up=(1, 0, 0))
                m.tube([q(.02, .49), q(.06, .55)], (r + .014,) * 2, TRIM, w, seg=9)


def armor(m, hero, kind):
    sx, sz, sr, cy, cz, by, _ = FIT[hero]
    sc = (1, 1.08, 1)
    for s in (-1, 1):
        n = "arm" + ("L" if s > 0 else "R")
        rot = (0, s * 26, 0)
        base = Vector((s * sx, 0, sz))
        if kind == "stoneplate":      # kat kat demir omuzluk
            for i in range(3):
                m.lathe(base + Vector((s * .045 * i, 0, -.05 * i)), [(sr * 1.1, -.08), (sr * 1.2, -.06), (sr * 1.02, .07), (sr * .6, .15), (0, .18)], (STEEL, IRON, STEEL)[i], n, rot=(0, s * (20 + 9 * i), 0), scale=sc, seg=18)
            m.lathe(base, [(sr * 1.14, -.1), (sr * 1.27, -.08), (sr * 1.23, -.04), (sr * 1.12, -.04)], TRIM, n, rot=rot, scale=sc, seg=18)
            for a in (-.9, 0, .9):
                m.ball(base + Vector((s * sr * .95 * C(a), sr * 1.05 * S(a), .06)), .026, STEEL_D, n, seg=8, rings=5)
        elif kind == "windcloak":     # kurk omuz
            for i in range(9):
                a = math.radians(-100 + i * 25)
                d = Vector((s * C(a), S(a), -.3))
                p = base + Vector((0, 0, .1))
                m.tube([p + d * sr * .5, p + d * sr * 1.05 + Vector((0, 0, .02)), p + d * sr * 1.45 + Vector((0, 0, -.06))], (.1, .1, .008), FUR if i % 2 else FUR_L, n, seg=8, flat=.7)
            m.ball(base + Vector((0, 0, .09)), sr * .72, FUR, n, scale=(1, 1.1, .6), seg=14, rings=8)
        else:                         # civili deri
            m.lathe(base, [(sr * 1.05, -.1), (sr * 1.2, -.05), (sr * 1.05, .08), (sr * .6, .19), (0, .22)], LEATHER_D, n, rot=rot, scale=sc, seg=16)
            m.lathe(base, [(sr * 1.1, -.12), (sr * 1.26, -.09), (sr * 1.22, -.04), (sr * 1.1, -.04)], TRIM, n, rot=rot, scale=sc, seg=16)
            for dx, dy, dz, l in ((.08, 0, .17, .2), (.19, -.1, .08, .17), (.19, .11, .08, .17), (.03, -.17, .1, .15)):
                p = base + Vector((s * dx, dy, dz))
                d = Vector((s * (dx + .1), dy * 1.3, dz + .12)).normalized()
                m.tube([p, p + d * l], (.052, .004), IRON, n, seg=8, steps=1)
    if kind == "stoneplate":
        m.plate([(-.2, .16), (0, .2), (.2, .16), (.22, -.02), (0, -.24), (-.22, -.02)], .06, STEEL, "torso", loc=(0, cy - .015, cz), rot=(-6, 0, 0), dome=.06, bevel=.02)
        m.tube([(0, cy - .1, cz + .18), (0, cy - .13, cz), (0, cy - .09, cz - .2)], (.016, .024, .012), TRIM, "torso", seg=8)
        for x, z in ((-.15, .1), (.15, .1), (-.15, -.05), (.15, -.05)):
            m.ball((x, cy - .055, cz + z), .02, STEEL_D, "torso", seg=8, rings=5)
    elif kind == "windcloak":
        for i in range(13):           # kurk yaka, arkada uzun
            a = math.radians(-150 + i * 25)
            p = Vector((S(a) * .24, -C(a) * .21, 1.12))
            d = Vector((S(a), -C(a), -.35))
            m.tube([p, p + d * .14 + Vector((0, 0, .03)), p + d * .27], (.085, .085, .008), FUR if i % 2 else FUR_L, "torso", seg=8, flat=.75)
        for i in range(7):
            a = -.9 + i * .3
            m.tube([(a * .3, by + .06, 1.0), (a * .36, by + .12, .86), (a * .38, by + .12, .7)], (.09, .085, .01), FUR_L if i % 2 else FUR, "torso", seg=8, flat=.6)
        m.ball((0, cy - .02, cz + (-.06 if hero == "mage" else .16)), .06, TRIM, "torso", scale=(1, .55, 1), seg=12, rings=8)
    else:
        m.lathe((0, 0, 0), [(.2, 1.1), (.285, 1.115), (.27, 1.18), (.2, 1.19)], TRIM, "torso", scale=(1, .9, 1), seg=20)
        for i in range(9):
            a = math.radians(-128 + i * 32)
            p = Vector((S(a) * .26, -C(a) * .23, 1.14))
            m.tube([p, p + Vector((S(a), -C(a), .3)).normalized() * .12], (.035, .004), IRON, "torso", seg=7, steps=1)
        m.plate([(-.17, .13), (.17, .13), (.18, -.02), (0, -.2), (-.18, -.02)], .05, LEATHER_D, "torso", loc=(0, cy - .01, cz), rot=(-6, 0, 0), dome=.04, bevel=.015)
        for x, z in ((-.1, .06), (0, .06), (.1, .06), (-.06, -.05), (.06, -.05)):
            m.tube([(x, cy - .05, cz + z), (x, cy - .12, cz + z)], (.03, .004), IRON, "torso", seg=7, steps=1)


def ring(m, hero, kind):
    r = FIT[hero][6]
    for s, n in ((-1, "R"), (1, "L")):
        p, f = (s * .515, -.1, .72), "fore" + n
        m.lathe(p, [(r * .9, -.075), (r * 1.13, -.06), (r * 1.13, .06), (r * .9, .075)], LEATHER, f, rot=(38, 0, 0), seg=16)
        m.lathe(p, [(r * 1.0, -.03), (r * 1.17, -.022), (r * 1.17, .022), (r * 1.0, .03)], TRIM, f, rot=(38, 0, 0), seg=16)
        q = Vector(p) + Vector((s * r * 1.05, -.02, .03))
        if kind == "goldring":
            m.lathe(q, [(0, -.03), (.07, -.03), (.085, 0), (.07, .03), (0, .03)], GOLD, f, rot=(0, 90, 0), seg=14)
        elif kind == "fangring":
            for k in (-1, 0, 1):
                m.tube([q + Vector((0, k * .07, 0)), q + Vector((s * .06, k * .09, .0)), q + Vector((s * .09, k * .1, -.1))], (.036, .03, .004), BONE, f, seg=6)
        else:
            m.lathe(q + Vector((s * .02, 0, -.03)), [(.02, .07), (.045, .04), (.06, -.04), (.075, -.06), (0, -.05)], GOLD, f, seg=10)


KINDS = {"weapon": ("emberblade", "stormcore", "starshard"), "armor": ("stoneplate", "windcloak", "thornmail"), "ring": ("goldring", "fangring", "echoring")}
BUILD = {"weapon": weapon, "armor": armor, "ring": ring}
PROP = {"warrior": "propR", "mage": "propR", "ranger": "propL"}

if __name__ == "__main__":
    args = sys.argv[1:]
    rd = args[args.index("--render") + 1] if "--render" in args else None
    names = [a for a in args if a in FIT] or list(FIT)
    os.makedirs(OUT, exist_ok=True)
    for h in names:
        for slot, kinds in KINDS.items():
            for k in kinds:
                m = Model(k)
                BUILD[slot](m, h, k)
                m.finish(bones(), {}, os.path.join(OUT, "%s_%s.glb" % (h, k)))
        for i in range(3 if rd else 0):
            m, clips = getattr(H, h)(i + 1)
            keep = [o for o in m.parts if [g.name for g in o.vertex_groups] != [PROP[h]]]
            for o in set(m.parts) - set(keep):
                bpy.data.objects.remove(o)
            m.parts = keep
            for slot, kinds in KINDS.items():
                BUILD[slot](m, h, kinds[i])
            m.finish(bones(), {"idle-loop": clips["idle-loop"]}, os.path.join(rd, "tmp_%s.glb" % h))
            for j, (yaw, pitch) in enumerate(((28, 14), (205, 40))):
                render(m, os.path.join(rd, "g_%s_%d%d.png" % (h, i, j)), "idle-loop", 0, yaw, pitch)
