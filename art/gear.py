"""Ekipman parcalari: 3 silah + 3 zirh (kahramana gore olculu) + 3 yuzuk bilekligi.
Parcalar kahramanla ayni iskeleti kullanir; oyunda govdeyle tek mesh'e birlesir.
TRIM rengi oyunda esyanin kademe rengine boyanir.
Kullanim: python art/gear.py [warrior mage ranger] [--render KLASOR]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import heroes as H
from heroes import *

OUT = os.path.join(HERE, "..", "build", "gear")   # tools/import_gear.gd okur
TRIM = hexc("ff00ff", .8)
FIRE, FIRE_D, FIRE_L = hexc("ff7a22", .5), hexc("e23c12", .5), hexc("ffd75e", .5)
VOLT, VOLT_L, NAVY = hexc("3fb8ff", .5), hexc("d8f6ff", .5), hexc("2b3a78", .8)
ROSE, ROSE_L, PEARL = hexc("ff8fe0", .5), hexc("fff0c0", .5), hexc("f3ecff", .8)
IRON = hexc("4a4656", .8)

# omuz x, z, yaricap; gogus onu y, z; sirt y; bilek kalinligi
FIT = {"warrior": (.42, 1.03, .27, -.33, .92, .3, .16), "mage": (.36, 1.04, .23, -.34, .98, .3, .2), "ranger": (.37, 1.03, .22, -.31, .9, .34, .13)}


def bolt(h, w):
    """Simsek bicimli dis cizgi (altta 0, ustte h)."""
    return [(-.35 * w, 0), (-.8 * w, .34 * h), (-.15 * w, .36 * h), (-.75 * w, .7 * h), (-.1 * w, .72 * h), (.1 * w, h), (.75 * w, .6 * h), (.2 * w, .57 * h), (.85 * w, .24 * h), (.4 * w, .2 * h), (.35 * w, 0)]


def flame(h, w):
    return [(-.5 * w, 0), (-w, .26 * h), (-.62 * w, .44 * h), (-.86 * w, .66 * h), (-.3 * w, .8 * h), (.12 * w, h), (.42 * w, .74 * h), (.95 * w, .56 * h), (.66 * w, .38 * h), (w, .2 * h), (.5 * w, 0)]


def weapon(m, hero, kind):
    if hero == "warrior":
        R = Euler((math.radians(38), 0, 0)).to_matrix()
        o = lambda dz: tuple(Vector(HAND_R) + R @ Vector((0, 0, dz)))
        k = dict(rot=(38, 0, 0))
        m.tube([o(-.17), o(0), o(.14)], (.04, .042, .042), LEATHER_D, "propR", seg=10)
        m.ball(o(-.2), .07, TRIM, "propR", seg=12, rings=8)
        if kind == "emberblade":
            m.plate(flame(1.2, .2), .07, FIRE_D, "propR", loc=o(.2), bevel=.02, **k)
            m.plate(flame(1.02, .135), .1, FIRE, "propR", loc=o(.22), bevel=.01, **k)
            m.plate(flame(.74, .07), .13, FIRE_L, "propR", loc=o(.24), bevel=0, **k)
            m.box(o(.17), (.46, .11, .09), TRIM, "propR", bevel=.03, **k)
            for s in (-1, 1):
                m.plate([(0, 0), (s * .1, .06), (s * .12, .24), (s * .03, .12)], .06, FIRE_D, "propR", loc=tuple(Vector(o(.18)) + Vector((s * .19, 0, 0))), bevel=.01, **k)
        elif kind == "stormcore":
            m.plate(bolt(1.22, .22), .08, NAVY, "propR", loc=o(.18), bevel=.015, **k)
            m.plate(bolt(1.1, .14), .11, VOLT, "propR", loc=o(.21), bevel=.01, **k)
            m.plate(bolt(.95, .055), .14, VOLT_L, "propR", loc=o(.25), bevel=0, **k)
            m.box(o(.17), (.4, .12, .1), TRIM, "propR", bevel=.03, **k)
            for s in (-1, 1):
                m.ball(tuple(Vector(o(.17)) + Vector((s * .23, 0, 0))), .07, VOLT, "propR", seg=10, rings=8)
        else:
            bl = [(-.07, 0), (-.16, .3), (-.13, .8), (0, 1.16), (.13, .8), (.16, .3), (.07, 0)]
            m.plate(bl, .08, ROSE, "propR", loc=o(.2), bevel=.035, **k)
            m.plate([(-.03, .05), (0, 1.02), (.03, .05)], .13, ROSE_L, "propR", loc=o(.2), bevel=0, **k)
            m.plate(star(.21), .1, TRIM, "propR", loc=o(.2), bevel=.012, **k)
            m.plate(star(.12), .15, ROSE_L, "propR", loc=o(.2), bevel=0, **k)
    elif hero == "mage":
        x, y, z = HAND_R
        m.tube([(x, y, .06), (x, y, .6), (x, y, 1.35)], (.035, .042, .05), hexc("5a3a5e"), "propR", seg=9)
        for zz in (.1, .75, 1.26):
            m.lathe((x, y, zz), [(.04, 0), (.075, .015), (.075, .06), (.04, .075)], TRIM, "propR", seg=12)
        if kind == "emberblade":
            m.lathe((x, y, 1.33), [(.05, 0), (.13, .06), (.2, .18), (.23, .24), (.19, .24), (.1, .12), (0, .1)], IRON, "propR", seg=12)
            for i in range(6):
                a = math.tau * i / 6
                m.tube([(x + C(a) * .2, y + S(a) * .2, 1.55), (x + C(a) * .25, y + S(a) * .25, 1.68), (x + C(a) * .16, y + S(a) * .16, 1.8)], (.035, .03, .006), TRIM, "propR", seg=6)
            for h, w, c, t in ((.62, .19, FIRE_D, .1), (.5, .125, FIRE, .15), (.34, .065, FIRE_L, .2)):
                for r in (0, 90):
                    m.plate(flame(h, w), t, c, "propR", loc=(x, y, 1.46), rot=(0, 0, r), bevel=.01)
        elif kind == "stormcore":
            for s in (-1, 1):
                m.tube([(x, y, 1.32), (x + s * .2, y, 1.44), (x + s * .26, y, 1.66), (x + s * .14, y, 1.92)], (.05, .055, .045, .008), NAVY, "propR", seg=9)
                m.ball((x + s * .235, y, 1.52), .05, TRIM, "propR", seg=10, rings=6)
            m.ball((x, y, 1.66), .135, VOLT, "propR", seg=14, rings=10)
            m.plate(bolt(.62, .16), .05, VOLT_L, "propR", loc=(x, y - .1, 1.4), bevel=0)
            m.plate(bolt(.62, .16), .05, VOLT_L, "propR", loc=(x, y + .1, 1.4), bevel=0)
        else:
            m.plate(star(.36), .12, TRIM, "propR", loc=(x, y, 1.68), bevel=.03, dome=.03)
            m.plate(star(.26), .17, ROSE, "propR", loc=(x, y, 1.68), bevel=.02, dome=.03)
            m.plate(star(.14), .22, ROSE_L, "propR", loc=(x, y, 1.68), bevel=0)
            for i in range(4):
                a = math.tau * i / 4 + .6
                m.lathe((x + C(a) * .3, y + S(a) * .26, 1.5 + .1 * (i % 2)), [(0, -.08), (.045, 0), (0, .08)], ROSE_L, "propR", seg=5, smooth=False)
    else:
        x, y, z = HAND_L
        w = "propL"
        m.tube([(x, y - .06, z - .1), (x, y - .06, z + .1)], (.065, .065), LEATHER_D, w, seg=10)
        m.tube([(x, y + .22, z - .72), (x, y + .22, z + .72)], (.014, .014), {"emberblade": FIRE_L, "stormcore": VOLT_L, "starshard": ROSE_L}[kind], w, seg=6)
        for s in (-1, 1):
            m.tube([(x, y - .1, z + s * .13), (x, y - .1, z + s * .24)], (.075, .075), TRIM, w, seg=10)
            q = lambda dy, dz: (x, y + dy, z + s * dz)
            if kind == "emberblade":
                m.tube([q(-.08, .1), q(-.13, .3), q(.02, .55), q(.24, .76)], (.06, .08, .06, .01), FIRE_D, w, seg=9, up=(1, 0, 0))
                for dy, dz, l in ((-.15, .3, .22), (-.08, .46, .24), (.05, .6, .2)):
                    m.tube([q(dy, dz), q(dy - .08, dz + .08), q(dy - .05, dz + l)], (.06, .045, .004), FIRE, w, seg=7)
                m.tube([q(-.1, .2), q(-.05, .45)], (.095, .03), FIRE_L, w, seg=8)
            elif kind == "stormcore":
                pts = [q(-.08, .1), q(-.2, .3), q(-.03, .36), q(-.12, .58), q(.08, .6), q(.24, .8)]
                for a, b, r in zip(pts, pts[1:], (.06, .055, .05, .045, .035)):
                    m.tube([a, b], (r, r * .85), NAVY if r > .05 else VOLT, w, seg=6, steps=1)
                m.ball(q(-.2, .3), .06, VOLT, w, seg=10, rings=6)
                m.ball(q(-.12, .58), .05, VOLT_L, w, seg=10, rings=6)
            else:
                m.tube([q(-.08, .1), q(-.12, .3), q(.02, .54), q(.24, .74)], (.055, .06, .05, .02), PEARL, w, seg=9, up=(1, 0, 0))
                for dy, dz, l in ((-.12, .24, .3), (-.08, .4, .28), (.03, .54, .22)):
                    m.lathe(q(dy - .06, dz + .04), [(0, -.1), (.05, 0), (0, l)], ROSE, w, seg=5, smooth=False, rot=(s * 35 if s > 0 else 180 - 35, 0, 0))
                m.plate(star(.09), .05, ROSE_L, w, loc=q(.24, .76), rot=(0, 0, 90), bevel=0)


def armor(m, hero, kind):
    sx, sz, sr, cy, cz, by, _ = FIT[hero]
    sc = (1, 1.08, 1)
    for s in (-1, 1):
        n = "arm" + ("L" if s > 0 else "R")
        rot = (0, s * 26, 0)
        base = Vector((s * sx, 0, sz))
        if kind == "stoneplate":
            m.lathe(base, [(sr * 1.12, -.1), (sr * 1.3, -.04), (sr * 1.15, .1), (sr * .7, .22), (0, .25)], hexc("8f97a6"), n, rot=rot, scale=sc, seg=7, smooth=False)
            m.lathe(base, [(sr * 1.2, -.13), (sr * 1.4, -.09), (sr * 1.36, -.02), (sr * 1.2, -.03)], TRIM, n, rot=rot, scale=sc, seg=7, smooth=False)
            m.box(base + Vector((s * .08, -.04, .22)), (.15, .16, .13), hexc("aab2c0"), n, rot=(10, s * 20, 25), bevel=.03)
            m.ball(base + Vector((s * .1, -sr * 1.12, .06)), .055, hexc("8dffb0", .5), n, seg=10, rings=6)
        elif kind == "windcloak":
            for i, (l, a) in enumerate(((.4, -14), (.34, 10), (.28, 34))):
                f = [(0, 0), (.07, .1), (.08, l * .7), (0, l), (-.06, l * .7), (-.06, .1)]
                m.plate(f, .035, (hexc("eafff8"), hexc("9ff0dc"), hexc("4fcdb8"))[i], n, loc=base + Vector((s * .04, .02 + i * .05, .02)), rot=(a, s * 74, 0), bevel=.01)
            m.lathe(base, [(sr * .95, -.05), (sr * 1.08, -.02), (sr * .8, .13), (0, .19)], TRIM, n, rot=rot, scale=sc, seg=16)
        else:
            m.lathe(base, [(sr * 1.05, -.1), (sr * 1.2, -.05), (sr * 1.05, .08), (sr * .6, .19), (0, .22)], hexc("39503f", .8), n, rot=rot, scale=sc, seg=16)
            m.lathe(base, [(sr * 1.1, -.12), (sr * 1.28, -.09), (sr * 1.24, -.03), (sr * 1.1, -.03)], TRIM, n, rot=rot, scale=sc, seg=16)
            for dx, dy, dz, l in ((.1, 0, .16, .34), (.2, -.12, .06, .28), (.2, .13, .06, .28), (.02, -.17, .1, .24)):
                p = base + Vector((s * dx, dy, dz))
                d = Vector((s * (dx + .1), dy * 1.3, dz + .12)).normalized()
                m.tube([p, p + d * l * .5, p + d * l + Vector((0, 0, .05))], (.065, .04, .004), hexc("f1ead2"), n, seg=7)
    if kind == "stoneplate":
        m.plate([(-.2, .16), (0, .2), (.2, .16), (.22, -.02), (0, -.24), (-.22, -.02)], .07, hexc("9aa2b1"), "torso", loc=(0, cy, cz), rot=(-6, 0, 0), dome=.05, bevel=.02)
        m.plate(star(.1, .55, 6), .05, hexc("8dffb0", .5), "torso", loc=(0, cy - .07, cz), rot=(-6, 0, 0), bevel=0)
        for i in range(3):
            m.box((0, by + .06 + .02 * i, 1.02 - i * .17), (.3 - .05 * i, .1, .14), hexc("8f97a6"), "torso", rot=(-12, 0, 0), bevel=.03)
    elif kind == "windcloak":
        # Sirtta iki kanat
        for s in (-1, 1):
            for i in range(6):
                l = (.66, .8, .82, .72, .56, .4)[i]
                f = [(-.03, 0), (-.085, l * .55), (-.04, l * .92), (0, l), (.06, l * .85), (.085, l * .5), (.03, 0)]
                c = (hexc("ffffff"), hexc("dffcf4"), hexc("aef3e2"))[min(i // 2, 2)]
                m.plate(f, .035, c, lambda p: {"torso": .6, "cape1": .4}, loc=(s * (.08 + .035 * i), by + .1 + .018 * i, 1.05 - .045 * i), rot=(-14, s * (38 + i * 17), s * -16), bevel=.012)
            m.tube([(s * .06, by + .07, 1.02), (s * .3, by + .1, 1.24), (s * .5, by + .14, 1.34)], (.06, .055, .015), TRIM, "torso", seg=9)
        m.plate(star(.09), .05, hexc("bafff0", .5), "torso", loc=(0, cy - .03, cz + .1), rot=(-10, 0, 0), bevel=0)
    else:
        for i in range(9):
            a = math.radians(-128 + i * 32)
            p = Vector((S(a) * .25, -C(a) * .22, 1.13))
            d = Vector((S(a), -C(a), .75)).normalized()
            m.tube([p, p + d * .2], (.05, .004), hexc("f1ead2"), "torso", seg=6, steps=1)
        m.lathe((0, 0, 0), [(.2, 1.1), (.285, 1.115), (.27, 1.18), (.2, 1.19)], TRIM, "torso", scale=(1, .9, 1), seg=20)
        for i in range(3):
            p = Vector((0, by + .02, 1.04 - .18 * i))
            m.tube([p, p + Vector((0, .16, .06)), p + Vector((0, .3, .2))], (.075, .05, .005), hexc("f1ead2"), "torso", seg=7)


def ring(m, hero, kind):
    r = FIT[hero][6]
    for s, n in ((-1, "R"), (1, "L")):
        p, f = (s * .515, -.1, .72), "fore" + n
        m.lathe(p, [(r * .9, -.085), (r * 1.15, -.07), (r * 1.15, .07), (r * .9, .085)], TRIM, f, rot=(38, 0, 0), seg=16)
        q = Vector(p) + Vector((s * r * 1.05, -.02, .03))
        if kind == "goldring":
            m.lathe(q, [(0, -.03), (.085, -.03), (.1, 0), (.085, .03), (0, .03)], hexc("ffd23e", .5), f, rot=(0, 90, 0), seg=14)
        elif kind == "fangring":
            for k in (-1, 0, 1):
                m.tube([q + Vector((0, k * .07, 0)), q + Vector((s * .08, k * .1, .02)), q + Vector((s * .13, k * .12, .13))], (.045, .035, .004), hexc("ff5a5a", .5) if k == 0 else hexc("fff3e0"), f, seg=6)
        else:
            m.lathe(q, [(0, -.1), (.07, -.02), (.055, .05), (0, .1)], hexc("c58bff", .5), f, rot=(0, s * 60, 0), seg=6, smooth=False)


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
            m, clips = getattr(H, h)()
            keep = [o for o in m.parts if [g.name for g in o.vertex_groups] != [PROP[h]]]
            for o in set(m.parts) - set(keep):
                bpy.data.objects.remove(o)
            m.parts = keep
            for slot, kinds in KINDS.items():
                BUILD[slot](m, h, kinds[i])
            m.finish(bones(), {"idle-loop": clips["idle-loop"]}, os.path.join(rd, "tmp_%s.glb" % h))
            for j, (yaw, pitch) in enumerate(((28, 14), (205, 40))):
                render(m, os.path.join(rd, "g_%s_%d%d.png" % (h, i, j)), "idle-loop", 0, yaw, pitch)
