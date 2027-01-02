"""Oyunun ses efektleri. Hepsi gercek kayit katmanlarindan kurulur (hepsi CC0, kamu mali):
  PAK : npm paketi game-sound-effects 0.2.6, public/sounds (Kenney, OpenGameArt ve FSD50K kayitlari)
  FM  : npm paketi @fastmotion/sfx 0.7.0, sounds (esinti ve gumleme)
  VCSL: Versilian Community Sample Library (arp, el cani, glockenspiel, ors, davul, gong)
Kullanim: PAK=/yol FM=/yol VCSL=/yol python art/sounds.py   (numpy, ffmpeg) -> assets/audio/<ad>_<n>.wav
Sik calan seslerin birkac benzeri vardir; Sfx ust uste aynisini calmaz. Ses dengesi data/sounds.json icinde."""
import glob, os, sys, wave
from concurrent.futures import ProcessPoolExecutor
from functools import lru_cache
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import music
from music import SR, VCSL, OUT

PAK, FM = os.environ["PAK"], os.environ["FM"]
rng = np.random.default_rng(7)
SI = "Idiophones/Struck Idiophones/"
NOTE = {"harp": "Chordophones/Composite Chordophones/Folk Harp/*_v3_*.wav", "chime": SI + "Hand Chimes/*.wav", "glock": SI + "Glockenspiel/glock_medium*.wav"}


@lru_cache(None)
def raw(path):
    f = glob.glob(glob.escape(path) + ".*")[0] if not os.path.splitext(path)[1] else path
    return music.load(f)


def P(name):
    return raw(os.path.join(PAK, name))


def F(name):
    return raw(os.path.join(FM, name))


def V(name):
    return raw(os.path.join(VCSL, name))


def pitch(x, semi):
    """Teyp gibi: perde ve hiz birlikte degisir."""
    r = 2 ** (semi / 12)
    return np.interp(np.arange(0, len(x) - 1, r), np.arange(len(x)), x)


def cut(x, a, d, fade=.6):
    """a saniyesinden d kadar al; sonunun fade orani yumusak sonsun."""
    y = x[int(a * SR):int((a + d) * SR)].copy()
    n = max(int(len(y) * fade), 1)
    y[-n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2
    m = min(60, len(y))
    y[:m] *= np.linspace(0, 1, m)
    return y


def eq(x, lo=0, hi=0, tilt=0.0, slope=2):
    """lo alti ve hi ustu yumusak kesilir; tilt: 1 kHz ustune dB."""
    n = len(x) + 2048
    X, f = np.fft.rfft(x, n), np.fft.rfftfreq(n, 1 / SR) + 1e-6
    g = np.ones_like(f)
    if lo:
        g /= np.sqrt(1 + (lo / f) ** (2 * slope))
    if hi:
        g /= np.sqrt(1 + (f / hi) ** (2 * slope))
    if tilt:
        g *= 10 ** (tilt / 20 / (1 + (1000 / f) ** 2))
    return np.fft.irfft(X * g, n)[:len(x)]


def n1(x):
    return x / (np.abs(x).max() + 1e-9)


def mix(*parts):
    """(baslangic sn, ses, seviye). Her ses once tepeye gore esitlenir."""
    end = max(int(a * SR) + len(x) for a, x, _ in parts)
    y = np.zeros(end)
    for a, x, g in parts:
        i = int(a * SR)
        y[i:i + len(x)] += n1(x) * g
    return y


@lru_cache(None)
def bank(kind):
    """Dosya adi degil olculen perde kullanilir."""
    out = []
    for f in sorted(glob.glob(os.path.join(glob.escape(VCSL), NOTE[kind]))):
        name = [p for p in os.path.basename(f).split("_") if p[0] in "ABCDEFG" and p[-1].isdigit() and len(p) < 4][0]
        m = 12 * (int(name[-1]) + 1) + {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}[name[0]] + ("#" in name)
        x = raw(f)
        out.append((music.f0(x, m), x))
    return out


def note(kind, m, d, fade=.85):
    p, x = min(bank(kind), key=lambda q: abs(q[0] - m))
    return cut(pitch(x, m - p), 0, d, fade)


def run(kind, notes, step, d, lev=1.0, at=0.0):
    return [(at + i * step, note(kind, m, d), lev * (.8 + .2 * i / max(len(notes) - 1, 1))) for i, m in enumerate(notes)]


def room(x, size=.35, wet=.12, d=.5):
    """Kucuk tas avlu yankisi: butun sesler ayni yerde calinmis gibi durur."""
    t = np.arange(int(d * SR)) / SR
    r = np.random.default_rng(3).normal(size=len(t)) * np.exp(-t / (size * .3)) * np.minimum(t / .004, 1)
    r = eq(r, 300, 5200)
    n = len(x) + len(r)
    w = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(r, n), n)
    y = np.zeros(n)
    y[:len(x)] = x
    y += w * wet * np.sqrt((x ** 2).sum() / ((w ** 2).sum() + 1e-9)) * 2.2
    return y


def loud(x):
    """Telefon hoparlorunden duyulan seviye: 250 Hz alti sayilmaz, en gur 120 ms."""
    y = eq(x, 250, 0, 3)
    w = int(.12 * SR)
    e = np.convolve(y ** 2, np.ones(w) / w, "full")
    return 10 * np.log10(e.max() + 1e-12)


def finish(x, wet=.12, size=.35, hi=11000, lo=55):
    y = eq(room(x, size, wet), lo, hi)
    y = y * 10 ** ((-16 - loud(y)) / 20)
    pk = .89
    y = np.where(np.abs(y) > .6, np.sign(y) * (.6 + (pk - .6) * np.tanh((np.abs(y) - .6) / (pk - .6))), y)   # yumusak tavan
    e = np.convolve(np.abs(y), np.ones(400) / 400, "same")
    last = np.nonzero(e > .0016)[0][-1] + 1
    y = y[:last]
    n = min(int(.03 * SR), len(y))
    y[-n:] *= np.linspace(1, 0, n)
    return y


K, I, O, R = "rpg-audio/", "impact-sounds/", "opengameart/", "interface-sounds/"
ANV = SI + "Anvil/Anvil_Hit%d_v%d_rr1_Mid.wav"
BD, FD, CY = "Membranophones/Struck Membranophones/Bass Drum 2/bassdrum_%s.wav", "Membranophones/Struck Membranophones/Frame Drum/%s_Sum.wav", SI + "Suspended Cymbal 1/susCymb1_%s.wav"


def shots():
    """Kayitlardaki tek tek ok atislari: sessizlikten sonra gelen vuruslar."""
    out = []
    for f in ("arrow-1", "arrow-2"):
        x = P(O + f)
        e = np.sqrt(np.convolve(x ** 2, np.ones(600) / 600, "same"))
        i, n = 0, len(x)
        while i < n - int(.2 * SR):
            if e[i] > .16 * e.max():
                out.append(cut(x, max(i / SR - .012, 0), .22, .7))
                i += int(.3 * SR)
            i += 200
    return out


def brass(m, d):
    """Savas borusu: gercek boru kaydi, pese alinip yumusatilmis."""
    x = P("freesound/trumpet-2")[int(2.1 * SR):int(2.97 * SR)]   # tek uzun nota, perdesi 70
    y = pitch(x, m - 70)
    y = cut(y, .01, min(d, len(y) / SR - .02), .35)
    return eq(y, 90, 1900, 0, 1)


def make(k):
    """k: ses adi -> benzerlerinin listesi"""
    i5 = range(5)
    if k == "tap":
        return [finish(mix((0, P(I + "impactWood_light_00%d" % i), 1), (0, P(R + "drop_00%d" % (i + 2)), .3)), .06) for i in range(3)]
    if k == "open":
        return [finish(mix((0, cut(eq(P(K + b), 200), 0, .27, .5), .9), (.03, note("harp", 74, .4), .22)), .08) for b in ("bookFlip1", "bookFlip2")]
    if k == "deny":
        return [finish(mix((0, V(FD % "HDrumS_HitMuted_v2_rr1"), 1), (.12, pitch(V(FD % "HDrumS_HitMuted_v2_rr2"), -3), .9), (0, P(I + "impactWood_medium_002"), .5)), .08)]
    if k == "coin":
        c = P(K + "handleCoins2")
        return [finish(mix((0, pitch(P(I + "impactMetal_light_00%d" % i), 9 + i % 3), .55), (0, eq(cut(c, s, .16, .8), 1500), .5), (.004, note("glock", m, .28), .30)), .07) for i, s, m in ((0, .0, 93), (2, .07, 95), (3, .14, 93), (4, .10, 98))]
    if k == "swing":
        return [finish(mix((0, pitch(cut(F(w), .03, .2, .5), p), 1), (.02, eq(cut(P(K + s), .08, .2, .6), 2500, 9000), .18)), .05) for w, p, s in
                (("whooshes/whoosh-fast-hard", -2, "knifeSlice"), ("whooshes/whoosh-fast-medium", 0, "knifeSlice2"), ("whooshes/whoosh-fast-hard", 1, "knifeSlice2"), ("whooshes/whoosh-fast-medium", -3, "knifeSlice"))]
    if k == "hit":     # kil zirha vurus
        return [finish(mix((0, P(I + "impactPunch_medium_00%d" % i), 1), (.003, P(I + "impactPlate_light_00%d" % i), .6), (.004, cut(pitch(P("freesound/porcelain-1"), -4 + i), 0, .1), .28)), .07, lo=130) for i in i5]
    if k == "crit":
        return [finish(mix((0, P(I + "impactPunch_heavy_00%d" % i), 1), (0, P(I + "impactMetal_medium_00%d" % i), .5), (.002, cut(V(ANV % (i + 1, 2)), 0, .32, .9), .26), (.003, P(I + "impactPlate_medium_00%d" % i), .6)), .1) for i in range(3)]
    if k == "arrow":
        a = shots()
        pick = a[:5]
        return [finish(mix((0, eq(x, 160, 7500), 1), (0, cut(pitch(V("Chordophones/Composite Chordophones/Folk Harp/EWHarp_Normal_C2_v3_RR1.wav"), 2 * j), 0, .09), .3)), .06) for j, x in enumerate(pick)]
    if k == "magic":
        return [finish(mix((0, cut(F("whooshes/whoosh-fast-soft"), .05, .2), .7), (.01, note("chime", m, .5), .5), (.045, note("glock", m + 19, .45), .2), (.04, cut(eq(P(O + "ice-3"), 2500), .4, .3), .14)), .16) for m in (74, 76, 79, 81)]
    if k == "burst":   # buyu topu carpti
        return [finish(mix((0, P(I + "impactPunch_medium_00%d" % i), .7), (0, cut(eq(P(O + "ground_slam-5"), 500), 0, .2), .4), (0, cut(F("whooshes/whoosh-fast-soft"), .08, .17), .5), (.01, note("chime", m, .4), .3)), .12, lo=130) for i, m in enumerate((62, 69, 66, 64))]
    if k == "cannon":
        return [finish(mix((0, eq(P(I + "impactMining_00%d" % i), 90), .8), (0, P(I + "impactPlate_heavy_00%d" % i), .9), (0, cut(F("booms-and-bass/boom-hit-soft"), 0, .4), .5), (.004, cut(eq(P("freesound/firework-3"), 200), 0, .35), .6), (.02, cut(P(O + "ground_slam-1"), 0, .3), .3)), .12) for i in range(3)]
    if k == "boom":
        return [finish(mix((0, P(O + "ground_slam-%d" % g), 1), (0, cut(F("booms-and-bass/boom-hit-medium"), 0, .7, .8), .55), (.01, P(I + "impactMining_00%d" % m), .6), (.05, eq(pitch(P(O + "ground_slam-5"), -3), 500), .35), (.07, cut(pitch(P("freesound/porcelain-2"), -6), 0, .2), .16)), .18, .5) for g, m in ((1, 0), (3, 1), (2, 4))]
    if k == "frost":
        return [finish(mix((0, eq(cut(P(O + f), a, .34, .8), 700), .8), (0, P(I + "impactGlass_light_00%d" % i), .5), (.02, note("glock", m, .45), .2)), .14) for i, (f, a, m) in enumerate((("ice-3", .36, 93), ("ice-4", .2, 98), ("ice-1", .46, 95)))]
    if k == "break":   # kil asker kirilir
        return [finish(mix((0, cut(pitch(P("freesound/porcelain-%d" % f), p), a, .24, .8), .7), (0, P(I + "impactPlate_light_00%d" % i), .75), (0, P(I + "impactGlass_heavy_00%d" % i), .6), (.03, cut(eq(P(O + "ground_slam-5"), 900), .0, .22), .25)), .07, lo=170) for i, (f, p, a) in enumerate(((1, -5, 0), (5, 2, 0), (1, -2, 0), (2, -5, .0), (1, -7, 0)))]
    if k == "wall":    # sura vuruldu: kalas ve tas
        return [finish(mix((0, P(I + "impactWood_heavy_00%d" % i), .8), (0, P(I + "impactPlank_medium_00%d" % i), 1), (.002, P(O + "wood_chop-%d" % (2 if i % 2 else 4)), .4), (.01, P(I + "impactPlate_medium_00%d" % i), .4)), .1, lo=130) for i in range(4)]
    if k == "hurt":
        return [finish(mix((0, P(I + "impactPunch_heavy_00%d" % (i + 2)), 1), (0, P(I + "impactPunch_medium_00%d" % i), .6), (.005, P(K + "handleSmallLeather"), .35)), .06) for i in range(3)]
    if k == "fall":
        return [finish(mix((0, P(I + "impactPunch_heavy_000"), .7), (.16, P(K + "dropLeather"), .7), (.2, P(I + "impactPlate_heavy_001"), .8), (.24, cut(P(K + "metalPot2"), .28, .4), .14), *run("harp", (69, 65, 62, 57), .13, 1.0, .5, .1), (.5, cut(V(BD % "hit_mf1"), 0, .9), .6)), .16, .5)]
    if k == "build":   # cekic, cekic, otur ve akor
        return [finish(mix((0, P(O + "hammer-4"), .9), (.13, P(O + "hammer-3"), .8), (0, P(I + "impactWood_medium_000"), .6), (.13, P(I + "impactWood_medium_003"), .6), (.28, P(I + "impactPlank_medium_004"), 1), (.28, P(I + "impactMining_002"), .6), (.3, P(K + "chop"), .3), *run("harp", (62, 69, 74), .045, 1.0, .5, .3)), .14, .45)]
    if k == "upgrade": # ors ve yukselen arp
        return [finish(mix((0, cut(V(ANV % (1, 2)), 0, .7, .9), 1), (0, P(I + "impactPlate_heavy_002"), .9), *run("harp", (62, 69, 74, 78, 81), .06, 1.0, .6, .05), (.34, note("glock", 98, .8), .18)), .15, .45)]
    if k == "repair":
        return [finish(mix((0, P(O + "hammer-4"), .8), (.14, P(O + "hammer-5"), .55), (0, P(I + "impactWood_medium_00%d" % i), .6), (.14, P(I + "impactWood_medium_002"), .6), (.27, P(I + "impactPlank_medium_00%d" % i), .8)), .1) for i in range(2)]
    if k == "level":
        return [finish(mix(*run("harp", (62, 66, 69, 74, 78, 81, 86), .065, 1.3, .7), (.42, note("chime", 74, 1.3), .5), (.42, note("chime", 81, 1.3), .4), (.44, note("glock", 98, 1.0), .2), (.4, cut(V(FD % "HDrumL_Hit_v2_rr1"), 0, .6), .5), (.0, cut(eq(V(CY % "cresc_1.5s"), 1500), .7, .8, .5), .1)), .2, .55)]
    if k == "pick":
        return [finish(mix((0, P(K + "bookPlace1"), .6), (.02, note("harp", 74, .7), .7), (.1, note("harp", 81, .9), .7), (.12, note("glock", 93, .6), .16)), .14)]
    if k == "whirl":   # donen kilic
        w = F("whooshes/whoosh-medium-hard")
        return [finish(mix((0, pitch(w, 3), .8), (.2, pitch(w, 5), .9), (.42, pitch(w, 1), 1), (.2, eq(P(K + "knifeSlice2"), 2000), .22), (.44, eq(P(K + "knifeSlice"), 2000), .25), (.58, cut(V(ANV % (2, 1)), 0, .6, .9), .2), (.58, P(I + "impactPunch_heavy_001"), .8)), .12)]
    if k == "starfall":
        return [finish(mix((0, F("whooshes/whoosh-slow-hard"), .6), *run("chime", (86, 81, 78, 74, 69), .07, .9, .45, .02), (.43, P(O + "ground_slam-1"), .9), (.43, cut(F("booms-and-bass/boom-hit-medium"), 0, .8), .6), (.56, P(O + "ground_slam-3"), .6), (.7, P(O + "ground_slam-4"), .5), (.46, note("glock", 98, 1.0), .18)), .2, .55)]
    if k == "volley":
        a = shots()
        return [finish(mix(*[(t, pitch(a[j % len(a)], s), g) for j, (t, s, g) in enumerate(((0, 0, 1), (.055, 2, .8), (.1, -2, .9), (.16, 1, .8), (.21, 3, .7), (.27, -1, .8), (.34, 2, .6)))], (.02, F("whooshes/whoosh-medium-medium"), .6)), .12)]
    if k == "horn":
        return [finish(mix((0, brass(50, .34), .8), (.33, brass(57, 1.05), 1), (.335, brass(50, 1.05), .5), (0, cut(V(FD % "HDrumL_Hit_v3_rr1"), 0, .5), .5), (.33, cut(V(FD % "HDrumL_Hit_v3_rr2"), 0, .7), .6)), .28, .9, 4500)]
    if k == "boss":
        return [finish(mix((0, cut(V(BD % "hit_ff"), 0, 1.0), 1), (.5, cut(V(BD % "hit_ff"), 0, 1.4), 1), (.1, cut(pitch(P(O + "roar-2"), -2), .2, 1.9, .5), .7), (.5, brass(38, 1.7), .7), (.5, brass(45, 1.6), .45), (0, cut(V(SI + "Gong 1/gong_mf.wav"), 0, 2.0, .9), .35)), .25, .9, 6000)]
    if k == "warn":
        d1, d2 = V(FD % "HDrumL_Hit_v3_rr1"), V(FD % "HDrumS_Hit_v3_rr1")
        return [finish(mix((0, cut(d1, 0, .3), .9), (.14, cut(d2, 0, .25), .7), (.28, cut(d1, 0, .6), 1), (.28, brass(50, .55), .8)), .2, .6, 5000)]
    if k == "freeze":
        return [finish(mix((0, eq(cut(P(O + "ice-1"), .4, .9, .8), 300), .9), (.05, eq(cut(P(O + "ice-2"), .55, .8, .8), 800), .6), (0, F("whooshes/whoosh-medium-soft"), .5), *run("glock", (98, 93, 90, 86), .06, .9, .25, .05)), .2, .5)]
    if k == "heal":
        return [finish(mix(*run("chime", (74, 78), .11, .9, .6), (.02, note("harp", 62, .9), .4)), .2, .5)]
    if k == "win":     # kisa zafer ezgisi: arp, boru, davul
        s = [(0, 62, .2), (.2, 62, .2), (.4, 66, .2), (.6, 69, .55), (1.15, 67, .24), (1.4, 69, 1.5)]
        p = [(a, brass(m, d + .12), .5) for a, m, d in s] + [(a, note("harp", m + 12, d + .8), .55) for a, m, d in s]
        p += [(1.4, brass(62, 1.5), .35), (1.4, brass(54, 1.5), .3), *run("harp", (62, 69, 74, 78, 81, 86), .05, 1.6, .5, 1.42)]
        p += [(a, cut(V(FD % "HDrumL_Hit_v3_rr1"), 0, .6), .5) for a in (0, .6, 1.15)] + [(1.4, cut(V(BD % "hit_f"), 0, 1.2), .7), (1.4, cut(eq(V(CY % "hit_mp1"), 600), 0, 1.6, .9), .14)]
        return [finish(mix(*p), .22, .7, 8000)]
    if k == "lose":
        p = run("harp", (74, 72, 69, 65), .3, 1.5, .8) + [(1.25, note("harp", 62, 1.9), .9), (1.25, note("harp", 50, 1.9), .7), (1.25, brass(50, 1.5), .35), (1.25, cut(V(BD % "hit_mf1"), 0, 1.3), .6)]
        return [finish(mix(*p), .25, .8, 6000)]
    if k == "merge":
        return [finish(mix((0, pitch(F("whooshes/whoosh-medium-soft"), 2), .5), *run("harp", (62, 66, 69, 74, 78, 81, 86), .045, .9, .5), (.36, cut(V(ANV % (1, 3)), 0, .9, .95), .5), (.36, P(I + "impactPlate_heavy_004"), .6), (.38, note("chime", 74, 1.3), .5), (.38, note("chime", 81, 1.3), .4), (.4, note("glock", 98, 1.1), .2)), .18, .5)]
    if k == "equip":
        return [finish(mix((0, P(K + "cloth4"), .5), (.06, eq(P(K + "drawKnife2"), 500, 8000), .45), (.24, P(K + "dropLeather"), .7), (.27, P(I + "impactMetal_medium_003"), .5)), .08), finish(mix((0, P(K + "clothBelt2"), .4), (.1, P(K + "handleSmallLeather"), .6), (.24, P(I + "impactPlate_medium_001"), .6), (.25, P(I + "impactMetal_medium_000"), .4)), .08)]
    if k == "buy":
        return [finish(mix((0, eq(P(K + "handleCoins"), 400, 9500), .8), (.0, eq(P(K + "handleCoins2"), 400, 9500), .6), (.12, note("harp", 74, .9), .5), (.2, note("harp", 81, 1.0), .5), (.22, note("glock", 93, .8), .18)), .12)]
    raise KeyError(k)


NAMES = "tap open deny coin swing hit crit arrow magic burst cannon boom frost break wall hurt fall build upgrade repair level pick whirl starfall volley horn boss warn freeze heal win lose merge equip buy".split()


def job(k):
    r = []
    for i, y in enumerate(make(k)):
        with wave.open(os.path.join(OUT, "%s_%d.wav" % (k, i + 1)), "wb") as w:
            w.setnchannels(1), w.setsampwidth(2), w.setframerate(SR)
            w.writeframes((np.clip(y, -1, 1) * 32767).astype("<i2").tobytes())
        r.append("%.2fs tepe%.2f %.1fdB" % (len(y) / SR, np.abs(y).max(), loud(y)))
    return k, r


if __name__ == "__main__":
    with ProcessPoolExecutor(4) as ex:
        for k, r in ex.map(job, sys.argv[1:] or NAMES):
            print(k, len(r), " | ".join(r))
