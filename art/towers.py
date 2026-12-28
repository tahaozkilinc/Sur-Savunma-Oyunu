"""Kuleler: 3 tur (arrow, bomb, frost) x 4 seviye. Govde her seviyede ayni dille buyur:
ahsap iskele -> tas kule -> kose kuleli burc -> altin islemeli beyaz fener burcu.
Kullanim: python art/towers.py [arrow bomb frost] [--render KLASOR]
Sonra: godot --headless --path . -s tools/import_towers.gd"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "build", "towers")
WOOD, WOOD_D, WOOD_L = hexc("a8683c"), hexc("744628"), hexc("cf9358")
STONE, STONE_D, STONE_L = hexc("b3b0bd"), hexc("85829a"), hexc("d0ccd4")
WHITE, WHITE_D = hexc("f2ebe0"), hexc("cfc4c6")
GOLD, IRON, IRON_L = hexc("ffc23a", .8), hexc("5a5f78", .8), hexc("9aa6c2", .8)
ROPE, LIGHT, DARK = hexc("ecd3a0"), hexc("ffdf7a", .5), hexc("3a2a35")
ACC = {"arrow": ("3f7fe6", "2c58b4"), "bomb": ("e8542f", "b23424"), "frost": ("35bcd8", "1f86b0")}
TOP = [1.62, 2.02, 2.42, 2.86]      # namlu tablasinin yuksekligi
W = "b"


def ring(r, z, h, t):
    return [(r - t, z), (r, z + h * .12), (r, z + h * .88), (r - t, z + h)]


def around(n, r, off=0.0):
    for i in range(n):
        a = math.tau * i / n + off
        yield i, a, math.sin(a) * r, -math.cos(a) * r, math.degrees(a)


def bricks(m, prof, z0, z1, rows, n, base, rnd, seed_gap=.45):
    """Govdeye gomulu tas bloklar; her sira yarim kayar."""
    for r in range(rows):
        z = z0 + (z1 - z0) * (r + .5) / rows
        for i, a, x, y, d in around(n, prof(z) - .015, (r % 2) * math.pi / n):
            if rnd.random() < seed_gap:
                continue
            c = lum(base, rnd.choice((.86, .93, 1.1, 1.16)))
            m.box((x, y, z), (math.tau * prof(z) / n * .86, .09, (z1 - z0) / rows * .78), c, W, rot=(0, 0, d), bevel=.03, seg=1)


def plinth(m, r, col, rnd, n=11):
    m.lathe((0, 0, 0), [(r * .99, 0), (r, .1), (r * .9, .2), (0, .2)], col, W, seg=18)
    for i, a, x, y, d in around(n, r * .93):
        s = rnd.uniform(.8, 1.12)
        m.box((x, y, .13), (.46 * s * r, .3 * s, .27 * s), lum(col, rnd.uniform(.9, 1.12)), W, rot=(0, 0, d + rnd.uniform(-8, 8)), bevel=.06, seg=1)


def banner(m, y, z, w, h, acc, a=0.0, emblem=True):
    """Kulenin yuzune asili kirlangic kuyruklu bayrak."""
    d = math.degrees(a)
    p = lambda yy: (-math.sin(a) * yy, math.cos(a) * yy)
    x0, y0 = p(y)
    out = [(-w / 2, 0), (w / 2, 0), (w / 2, -h), (0, -h * .78), (-w / 2, -h)]
    m.plate(out, .05, hexc(acc[0]), W, loc=(x0, y0, z), rot=(0, 0, d), bevel=.012)
    m.plate([(a_ * 1.0, b_) for a_, b_ in ((-w / 2, 0), (w / 2, 0), (w / 2, -.09), (-w / 2, -.09))], .075, GOLD, W, loc=(x0, y0, z + .03), rot=(0, 0, d), bevel=.01)
    if emblem:
        x1, y1 = p(y - .035)
        k = w * .27
        m.plate([(0, k * 1.25), (k * .8, 0), (0, -k * 1.25), (-k * .8, 0)], .04, GOLD, W, loc=(x1, y1, z - h * .42), rot=(0, 0, d), bevel=.01, dome=.03)


def door(m, y, h=.72):
    out = [(-.25, 0), (.25, 0), (.25, h * .62), (.17, h * .88), (0, h), (-.17, h * .88), (-.25, h * .62)]
    m.plate([(x * 1.32, z * 1.14) for x, z in out], .12, STONE_D, W, loc=(0, y + .02, .1), bevel=.02)
    m.plate(out, .12, WOOD, W, loc=(0, y - .03, .1), bevel=.02)
    for z in (.24, .5):
        m.box((0, y - .1, .1 + z * h / .72), (.44, .03, .06), IRON, W, bevel=0)
    m.ball((.14, y - .11, .1 + h * .48), .035, GOLD, W, seg=6, rings=4)


def window(m, r, z, a, col=LIGHT, frame=STONE_D, s=1.0):
    x, y, d = math.sin(a) * r, -math.cos(a) * r, math.degrees(a)
    out = [(-.1, -.2), (.1, -.2), (.1, .1), (0, .22), (-.1, .1)]
    m.plate([(p * 1.7 * s, q * 1.4 * s) for p, q in out], .08, frame, W, loc=(x, y, z), rot=(0, 0, d), bevel=.015)
    m.plate([(p * s, q * s) for p, q in out], .12, col, W, loc=(x, y, z), rot=(0, 0, d), bevel=0)


def cone_roof(m, x, y, z, r, h, acc, seg=12, ball=.06):
    m.lathe((x, y, z), [(0, .02), (r * 1.05, 0), (r * 1.08, .05), (r * .98, .1), (r * .78, h * .24), (r * .42, h * .58), (r * .14, h * .88), (0, h)], hexc(acc[0]), W, seg=seg, grad=.12)
    m.lathe((x, y, z), [(r * 1.0, -.05), (r * 1.12, -.02), (r * 1.12, .05), (r * 1.0, .07)], hexc(acc[1]), W, seg=seg)
    m.lathe((x, y, z + h * .86), [(0, 0), (.05, .03), (.04, .1), (0, .12)], GOLD, W, seg=6)
    m.ball((x, y, z + h + .04), ball, GOLD, W, seg=8, rings=6)


def merlons(m, n, r, z, col, cap, h=.3, w=.3, skip=()):
    for i, a, x, y, d in around(n, r, math.pi / n):
        if i in skip:
            continue
        m.box((x, y, z + h / 2), (w, .2, h), col, W, rot=(0, 0, d), bevel=.04, seg=1)
        if cap:
            m.box((x, y, z + h + .02), (w * 1.12, .25, .07), cap, W, rot=(0, 0, d), bevel=.02, seg=1)


def turret(m, x, y, z0, z1, r, stone, acc, roof_h, trim=None):
    m.lathe((x, y, 0), [(0, z0 - .34), (r * .55, z0 - .2), (r, z0), (r, z1 - .12), (r, z1), (r * 1.15, z1 + .05), (r * 1.15, z1 + .13), (0, z1 + .13)], stone, W, seg=12)
    if trim:
        m.lathe((x, y, 0), ring(r + .035, z0 + .02, .09, .04), trim, W, seg=12)
    a = math.atan2(x, -y)
    f = 0.0 if y < 0 else (0.5 if x > 0 else -0.5)
    m.box((x + math.sin(f) * r, y - math.cos(f) * r, (z0 + z1) / 2 + .06), (.11, .06, .26), LIGHT, W, rot=(0, 0, math.degrees(f)), bevel=0)
    cone_roof(m, x, y, z1 + .13, r * 1.22, roof_h, acc, seg=12)


def body(m, lv, acc, rnd):
    top = TOP[lv]
    if lv == 0:
        plinth(m, .86, STONE, rnd)
        for i, a, x, y, d in around(4, 1.0, math.pi / 4):
            m.tube([(x * .74, y * .74, .1), (x * .6, y * .6, top - .1)], (.12, .1), WOOD_D, W, seg=8, steps=1)
            m.tube([(x * .74, y * .74, .1), (x * .74, y * .74, .32)], (.17, .16), STONE_D, W, seg=8, steps=1)
        for i, a, x, y, d in around(4, .47):
            for s in (-1, 1):
                m.box((x, y, .82), (1.02, .07, .1), WOOD_L, W, rot=(0, s * 42, d), bevel=.02, seg=1)
        for i, a, x, y, d in around(4, .62, math.pi / 4):
            m.box((x * 1.02, y * 1.02, top - .3), (.09, .09, .5), WOOD_L, W, rot=(38, 0, d), bevel=.02, seg=1)
        m.lathe((0, 0, 0), [(0, top - .16), (.92, top - .16), (.97, top - .12), (.97, top - .02), (.9, top), (0, top)], WOOD, W, seg=16)
        m.lathe((0, 0, 0), ring(.99, top - .12, .1, .05), WOOD_D, W, seg=16)
        for i, a, x, y, d in around(14, .9):
            h = .34 + .05 * (i % 2) + rnd.uniform(-.02, .02)
            m.lathe((x, y, top - .04), [(.1, 0), (.105, h), (.03, h + .1), (0, h + .1)], lum(WOOD_L, rnd.uniform(.88, 1.06)), W, seg=7)
        m.lathe((0, 0, 0), ring(1.02, top + .1, .07, .05), ROPE, W, seg=16)
        banner(m, -1.02, top + .06, .5, .72, acc)
        m.tube([(-.66, .62, top - .1), (-.68, .64, top + 1.25)], (.045, .035), WOOD_D, W, seg=6, steps=1)
        m.ball((-.68, .64, top + 1.29), .06, GOLD, W, seg=8, rings=5)
        m.plate([(0, .34), (.62, .22), (.42, .08), (.62, -.08), (0, -.02)], .035, hexc(acc[0]), W, loc=(-.66, .64, top + .88), bevel=.006)
        return
    stone, dark = (WHITE, WHITE_D) if lv == 3 else (STONE, STONE_D)
    r0, r1 = [(0, 0), (.84, .72), (.94, .78), (.96, .74)][lv]
    neck = top - .42
    prof = lambda z: r0 + (r1 - r0) * min(max((z - .2) / (neck - .2), 0), 1)
    plinth(m, [0, 1.0, 1.12, 1.16][lv], dark, rnd, [0, 12, 13, 14][lv])
    m.lathe((0, 0, 0), [(r0 + .07, .15), (r0 + .05, .28), (r0, .32)] + [(prof(z), z) for z in (neck * .45, neck * .7, neck - .3, neck - .14)] + [(r1, neck), (r1, neck + .1)], stone, W, seg=20, grad=.05)
    bricks(m, prof, .36, neck - .04, [0, 5, 6, 7][lv], [0, 9, 10, 11][lv], stone, rnd, .5 if lv < 3 else .62)
    door(m, -(r0 + .02), .7 if lv == 1 else .8)
    if lv == 1:      # tas govde, ahsap dovus balkonu
        for i, a, x, y, d in around(8, .84, math.pi / 8):
            m.box((x, y, neck + .12), (.12, .42, .12), WOOD_D, W, rot=(-42, 0, d), bevel=.02, seg=1)
        m.lathe((0, 0, 0), [(0, top - .16), (1.02, top - .16), (1.06, top - .12), (1.06, top - .02), (1.0, top), (0, top)], WOOD, W, seg=18)
        for i, a, x, y, d in around(14, 1.0, .1):
            m.box((x, y, top + .13), (.4, .08, .4 + .06 * (i % 2)), lum(WOOD_L, rnd.uniform(.88, 1.06)), W, rot=(0, 0, d), bevel=.025, seg=1)
        for z in (top + .02, top + .2):
            m.lathe((0, 0, 0), ring(1.07, z, .07, .05), IRON, W, seg=18)
        banner(m, -1.09, top + .14, .56, .84, acc)
        for s in (-1, 1):
            window(m, prof(1.1), 1.1, s * 1.05)
        return
    trim = GOLD if lv == 3 else IRON_L
    edge = 1.12 if lv == 2 else 1.16
    # Genisleyen tas konsol ve dovus platformu.
    m.lathe((0, 0, 0), [(r1, neck - .02), (r1 + .06, neck + .04), (edge - .08, top - .16), (edge, top - .12), (edge, top), (0, top)], stone, W, seg=20)
    for i, a, x, y, d in around(12, r1 + .16):
        m.box((x, y, neck + .15), (.13, .28, .2), dark, W, rot=(-30, 0, d), bevel=.03, seg=1)
    m.lathe((0, 0, 0), ring(edge + .03, top - .13, .1, .05), trim, W, seg=20)
    m.lathe((0, 0, 0), ring(prof(.95) + .05, .95, .1, .06), trim if lv == 3 else dark, W, seg=20)
    m.lathe((0, 0, 0), [(0, top + .005), (.98, top + .005)], lum(dark, .92), W, seg=20)
    if lv == 2:
        merlons(m, 10, edge - .1, top, lum(stone, 1.05), None)
        for s in (-1, 1):
            turret(m, s * .86, .62, 1.75, top + .5, .3, stone, acc, .95, None)
            banner(m, -(prof(1.6) + .05), 1.92, .34, .74, acc, a=s * .62, emblem=False)
        banner(m, -(edge + .03), top + .02, .52, .84, acc)
        for s in (-1, 1):
            window(m, prof(1.3), 1.3, s * 1.25)
        return
    merlons(m, 12, edge - .1, top, stone, GOLD, h=.28, w=.27)
    for s in (-1, 1):
        turret(m, s * .9, .66, 1.9, top + .62, .32, stone, acc, 1.2, GOLD)
        turret(m, s * .98, -.42, 1.75, top + .02, .23, stone, acc, .72, GOLD)
        banner(m, -(prof(1.7) + .06), 2.08, .34, .86, acc, a=s * .5, emblem=False)
        window(m, prof(1.4), 1.4, s * 1.3, frame=GOLD)
    banner(m, -(edge + .04), top + .02, .56, .94, acc)
    m.lathe((0, 0, 0), ring(.62, top - .01, .1, .1), LIGHT, W, seg=20)


def ballista(m, x, k, lv, acc):
    metal = [IRON, IRON_L, IRON_L, GOLD][lv]
    wood = WOOD_L if lv < 3 else WHITE
    z = .5
    m.box((x, .02, z), (.24 * k, 1.35 * k, .17 * k), wood, W, bevel=.04, seg=1)
    m.box((x, -.02, z + .1 * k), (.1 * k, 1.2 * k, .06 * k), WOOD_D, W, bevel=.015, seg=1)
    m.box((x, -.6 * k, z), (.36 * k, .2 * k, .27 * k), metal, W, bevel=.04, seg=1)
    m.box((x, .56 * k, z), (.32 * k, .14 * k, .24 * k), metal, W, bevel=.03, seg=1)
    for s in (-1, 1):
        m.tube([(x + s * .1 * k, -.6 * k, z), (x + s * .48 * k, -.64 * k, z), (x + s * .82 * k, -.42 * k, z), (x + s * .98 * k, -.12 * k, z)], (.085 * k, .08 * k, .062 * k, .035 * k), wood if lv < 2 else metal, W, seg=7, flat=1.35, steps=2)
        m.ball((x + s * .98 * k, -.12 * k, z), .06 * k, metal, W, seg=7, rings=5)
        m.tube([(x + s * .97 * k, -.12 * k, z + .02), (x, .28 * k, z + .1 * k)], (.017, .017), ROPE, W, seg=4, steps=1)
    glow = hexc("9fe0ff", .5) if lv == 3 else IRON_L
    m.tube([(x, .26 * k, z + .17 * k), (x, -.82 * k, z + .17 * k)], (.035 * k, .035 * k), glow if lv == 3 else ROPE, W, seg=6, steps=1)
    m.lathe((x, -.8 * k, z + .17 * k), [(.1 * k, 0), (0, .3 * k)], glow, W, rot=(90, 0, 0), seg=5)
    for s in (-1, 1):
        m.box((x + s * .06 * k, .2 * k, z + .2 * k), (.02, .24 * k, .14 * k), hexc(acc[0]), W, rot=(0, s * 35, 0), bevel=0)


def cannon(m, x, k, lv, acc):
    metal, band = [(IRON, WOOD_L), (IRON, IRON_L), (IRON, hexc(acc[0])), (hexc(acc[1]), GOLD)][lv]
    tilt = 62
    prof = [(0, -.5), (.2, -.46), (.3, -.3), (.31, -.05), (.25, .4), (.24, .62), (.32, .66), (.33, .8), (.24, .82), (.2, .8), (.18, .45), (0, .45)]
    o = (x, .1 * k, .62)
    m.lathe(o, [(r * k, z * k) for r, z in prof], metal, W, rot=(tilt, 0, 0), seg=14)
    for z in (-.12, .28):
        rr = .33 if z < 0 else .285
        m.lathe(o, [(r * k, zz * k) for r, zz in ring(rr, z, .11, .05)], band, W, rot=(tilt, 0, 0), seg=14)
    c, s_ = math.cos(math.radians(tilt)), math.sin(math.radians(tilt))
    m.ball((x, .1 * k + .52 * k * s_, .62 - .52 * k * c), .09 * k, band, W, seg=8, rings=5)
    m.ball((x, .1 * k - .5 * k * s_, .62 + .5 * k * c), .15 * k, hexc("ff9a3a", .5) if lv == 3 else DARK, W, seg=8, rings=5)
    for s in (-1, 1):
        m.plate([(-.34 * k, 0), (.34 * k, 0), (.16 * k, .52 * k), (-.16 * k, .52 * k)], .1, WOOD if lv < 3 else WHITE, W, loc=(x + s * .36 * k, .1 * k, .2), rot=(0, 0, 90), bevel=.02)
        m.lathe((x + s * .44 * k, .1 * k, .6), [(0, 0), (.12 * k, 0), (.1 * k, .07), (0, .08)], band, W, rot=(0, s * 90, 0), seg=10)


def crystal(m, x, y, z, r, h, col, rot=(0, 0, 0), seg=6):
    m.lathe((x, y, z), [(0, 0), (r, h * .36), (r * .82, h * .66), (0, h)], col, W, rot=rot, seg=seg, smooth=False, grad=.16)


def frost(m, k, lv, acc):
    ice, ice2 = hexc("8fe6ff", .5), hexc("d6f6ff", .5)
    metal = [WOOD_L, IRON_L, IRON_L, GOLD][lv]
    m.lathe((0, 0, .1), [(.34 * k, 0), (.46 * k, .1), (.5 * k, .24), (.4 * k, .26), (0, .2)], metal, W, seg=14)
    n = [3, 4, 4, 6][lv]
    for i, a, x, y, d in around(n, 1.0, math.pi / n):
        m.tube([(x * .4 * k, y * .4 * k, .26), (x * .62 * k, y * .62 * k, .6), (x * .5 * k, y * .5 * k, .6 + .42 * k)], (.07, .06, .015), metal, W, seg=6, steps=2)
    h = [.95, 1.15, 1.35, 1.6][lv] * k
    crystal(m, 0, 0, .34, .27 * k, h, ice)
    for i, a, x, y, d in around([2, 3, 4, 5][lv], .2 * k, .5):
        crystal(m, x, y, .32, .13 * k, h * (.5 + .08 * (i % 2)), ice2 if i % 2 else ice, rot=(24, 0, d), seg=5)
    if lv >= 2:
        for i, a, x, y, d in around([0, 0, 3, 5][lv], .82 * k):
            crystal(m, x, y, .72 + .12 * (i % 2), .08, .3, ice2, seg=5)


def head(m, kind, lv, acc):
    base = WOOD_D if lv < 3 else GOLD
    m.lathe((0, 0, 0), [(.44, 0), (.44, .06), (.3, .1), (.2, .3), (0, .3)], base, W, seg=14)
    if kind == "arrow":
        if lv < 2:
            ballista(m, 0, [.86, 1.0][lv], lv, acc)
        else:
            m.box((0, 0, .36), (.95, .26, .13), base, W, bevel=.03, seg=1)
            for s in (-1, 1):
                ballista(m, s * .38, [.78, .84][lv - 2], lv, acc)
    elif kind == "bomb":
        if lv < 3:
            cannon(m, 0, [.86, 1.0, 1.2][lv], lv, acc)
        else:
            for s in (-1, 1):
                cannon(m, s * .42, .98, lv, acc)
    else:
        frost(m, [.9, 1.0, 1.05, 1.08][lv], lv, acc)


def build(kind, lv, shots):
    m = Model("%s_tower_%d" % (kind, lv + 1))
    rnd = random.Random(lv * 7 + 3)
    body(m, lv, ACC[kind], rnd)
    base = m._join()
    base.name = "Base"
    m._occlusion(base.data, rays=40, dist=.5)
    m.parts = []
    head(m, kind, lv, ACC[kind])
    top = m._join()
    top.name = "Head"
    m._occlusion(top.data, rays=40, dist=.3)
    top.location = (0, 0, TOP[lv])
    tris = [sum(len(p.vertices) - 2 for p in o.data.polygons) for o in (base, top)]
    print(m.name, tris)
    for o in (base, top):
        m._material(o)
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, m.name + ".glb"), export_format="GLB", export_yup=True, export_vertex_color="ACTIVE",
                              export_all_vertex_colors=True, export_materials="NONE", export_normals=True, export_texcoords=False, export_animations=False)
    if shots:
        render(m, os.path.join(shots, m.name + ".png"), yaw=28, pitch=34, size=(340, 440), dist=11.5, target=1.9)


if __name__ == "__main__":
    args = sys.argv[1:]
    shots = None
    if "--render" in args:
        i = args.index("--render")
        shots = args[i + 1]
        del args[i:i + 2]
    os.makedirs(OUT, exist_ok=True)
    for kind in args or list(ACC):
        for lv in range(4):
            build(kind, lv, shots)
