"""Oyunun butun sesleri ve muzikleri. Hepsi burada sentezlenir, hazir kayit yoktur.
Kullanim: python art/sounds.py   (numpy ve ffmpeg gerekir) -> assets/audio"""
import os, subprocess, sys, wave
import numpy as np

SR = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
rng = np.random.default_rng(7)
T = lambda d: np.arange(int(d * SR)) / SR


def sweep(f0, f1, d, k=4.0):
    """f0'dan f1'e ustel kayan sinus fazi."""
    t = T(d)
    return 2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-k * t / d)) / SR


def env(d, a=.004, k=5.0, r=.01):
    t = T(d)
    return np.minimum(t / a, 1) * np.exp(-k * t / d) * np.minimum((d - t) / r, 1)


def lp(x, fc):
    """Tek kutuplu alcak geciren; fc sabit ya da dizi."""
    a = 1 - np.exp(-2 * np.pi * np.broadcast_to(fc, x.shape) / SR)
    y = np.empty_like(x)
    s = 0.0
    for i in range(len(x)):
        s += a[i] * (x[i] - s)
        y[i] = s
    return y


def noise(d, lo=0, hi=None):
    n = int(d * SR)
    f = np.fft.rfft(rng.standard_normal(n))
    fr = np.fft.rfftfreq(n, 1 / SR)
    f *= 1 / (1 + (fr / (hi or 14000)) ** 4)
    if lo:
        f *= (fr / lo) ** 2 / (1 + (fr / lo) ** 2)
    x = np.fft.irfft(f, n)
    return x / (np.abs(x).max() + 1e-9)


def mix(*parts):
    """(baslangic sn, sinyal, seviye) parcalarini toplar."""
    n = max(int(s * SR) + len(x) for s, x, _ in parts)
    y = np.zeros(n)
    for s, x, g in parts:
        i = int(s * SR)
        y[i:i + len(x)] += x * g
    return y


def bell(f, d, k=5.0, br=1.0):
    t = T(d)
    return env(d, .002, k) * (np.sin(2 * np.pi * f * t) + .5 * br * np.exp(-6 * t / d) * np.sin(2 * np.pi * f * 2.76 * t) + .25 * br * np.exp(-9 * t / d) * np.sin(2 * np.pi * f * 5.4 * t))


def pluck(f, d, bright=.5):
    """Karplus-Strong tel sesi."""
    n = max(int(SR / f), 2)
    buf = rng.uniform(-1, 1, n)
    for _ in range(int(3 * (1 - bright)) + 1):
        buf = (buf + np.roll(buf, 1)) / 2
    out = []
    total = int(d * SR)
    while sum(map(len, out)) < total:
        out.append(buf.copy())
        buf = .4985 * (buf + np.roll(buf, 1))
    y = np.concatenate(out)[:total]
    # Tam periyoda oturmayan akort hatasini yeniden ornekleme ile duzelt.
    y = np.interp(np.arange(total) * (f * n / SR), np.arange(total), y, right=0)
    return y * np.minimum(np.arange(total)[::-1] / 400, 1)


def thud(f0, f1, d, k=6.0):
    return np.sin(sweep(f0, f1, d, 9)) * env(d, .002, k)


def horn(f, d):
    t = T(d)
    v = 1 + .004 * np.sin(2 * np.pi * 5 * t) * np.minimum(t / .4, 1)
    ph = 2 * np.pi * f * np.cumsum(v) / SR
    x = sum(np.sin(ph * h) / h ** 1.15 for h in range(1, 9))
    e = np.minimum(t / .07, 1) * np.minimum((d - t) / .16, 1)
    return lp(x * e, 500 + 1500 * np.minimum(t / .12, 1)) * .6


def n2f(m):
    return 440 * 2 ** ((m - 69) / 12)


def sfx():
    s = {}
    s["tap"] = mix((0, thud(900, 520, .07), .7), (0, noise(.02, 2000), .25))
    s["open"] = mix((0, bell(n2f(76), .16), .4), (.06, bell(n2f(81), .22), .5))
    s["deny"] = mix((0, thud(260, 200, .11), .8), (.11, thud(210, 160, .14), .8))
    s["coin"] = mix((0, bell(1320, .09, 4, .5), .5), (.045, bell(1980, .2, 5, .5), .6))
    s["swing"] = noise(.17, 700, 5200) * np.sin(np.pi * T(.17) / .17) ** 2
    s["hit"] = mix((0, thud(240, 90, .11), .9), (0, noise(.06, 900, 6000) * env(.06), .7))
    s["crit"] = mix((0, thud(320, 80, .17), .9), (0, noise(.09, 1200) * env(.09), .7), (.01, bell(1760, .22), .3))
    s["arrow"] = mix((0, pluck(196, .16, .9), .5), (.01, noise(.13, 1800) * env(.13, .01, 4), .45))
    s["magic"] = mix((0, np.sin(sweep(420, 980, .2, -1.5)) * env(.2, .01, 3), .5), (.02, bell(1480, .24, 5), .22))
    s["cannon"] = mix((0, thud(190, 42, .3), 1), (0, noise(.2, 60, 1600) * env(.2, .002, 6), .7))
    s["boom"] = mix((0, thud(150, 32, .55, 5), 1), (0, noise(.6, 40, 1100) * env(.6, .003, 6), .9), (.05, noise(.35, 900, 4000) * env(.35, .01, 6), .25))
    s["frost"] = mix((0, bell(2093, .2, 5), .35), (.03, bell(2637, .24, 5), .3), (0, noise(.16, 4000) * env(.16), .22))
    s["break"] = mix((0, noise(.13, 500, 5000) * env(.13, .001, 6), .8), (.02, thud(420, 190, .07), .5), (.06, bell(1250, .06, 6), .15), (.085, bell(930, .07, 6), .15))
    s["wall"] = mix((0, thud(160, 70, .2), .9), (0, noise(.12, 200, 2200) * env(.12), .7), (.03, pluck(82, .2, .3), .5))
    s["hurt"] = mix((0, thud(330, 130, .2), .9), (0, noise(.08, 300, 2500) * env(.08), .5))
    s["fall"] = mix(*[(i * .13, bell(n2f(m), .35, 4, .4), .5) for i, m in enumerate((69, 65, 62, 57))])
    s["build"] = mix((0, thud(300, 120, .1), .8), (.1, thud(330, 130, .1), .8), (.2, thud(380, 140, .14), .9), (.2, bell(n2f(79), .4), .35), (.28, bell(n2f(84), .55), .4))
    s["upgrade"] = mix(*[(i * .07, bell(n2f(m), .5, 4), .42) for i, m in enumerate((72, 76, 79, 84, 88))])
    s["repair"] = mix((0, thud(420, 210, .08), .8), (.13, thud(460, 220, .1), .8))
    s["level"] = mix(*[(i * .085, bell(n2f(m), .7, 4), .4) for i, m in enumerate((67, 71, 74, 79, 83, 86))], (0, noise(.5, 5000) * np.linspace(0, 1, int(.5 * SR)) ** 2, .08))
    s["pick"] = mix((0, bell(n2f(79), .3), .4), (.07, bell(n2f(86), .5), .5))
    w = np.concatenate([noise(.2, 500, 4500) * np.sin(np.pi * T(.2) / .2) ** 2 for _ in range(3)])
    s["whirl"] = mix((0, w, .9), (0, np.sin(sweep(180, 420, .6, -1)) * env(.6, .05, 2), .3), (.55, thud(180, 50, .35), .9))
    s["starfall"] = mix(*[(i * .07, bell(n2f(m), .5, 5), .25) for i, m in enumerate((96, 93, 91, 88, 84, 81))], (.4, thud(170, 40, .5), .9), (.4, noise(.5, 80, 2500) * env(.5), .5))
    s["volley"] = mix((0, noise(.3, 1200, 5000) * np.linspace(0, 1, int(.3 * SR)) ** 2, .35), *[(.3 + i * .022, pluck(180 + i * 14, .2, .9), .3) for i in range(6)], (.31, noise(.35, 1500) * env(.35, .01, 4), .5))
    s["horn"] = mix((0, horn(n2f(50), .42), .7), (.36, horn(n2f(57), .85), .8))
    s["boss"] = mix((0, horn(n2f(38), 1.5), .9), (0, horn(n2f(39), 1.5), .45), (0, thud(90, 30, 1.0, 4), .9), (.5, thud(90, 30, 1.0, 4), .8))
    s["warn"] = mix((0, np.sin(sweep(170, 330, .75, -1)) * np.minimum(T(.75) / .5, 1) * (.6 + .4 * np.sin(2 * np.pi * 14 * T(.75))) * env(.75, .1, 1, .05), .6))
    s["freeze"] = mix((0, noise(.6, 3000) * env(.6, .15, 3), .3), *[(i * .06, bell(n2f(m), .5), .22) for i, m in enumerate((91, 98, 94, 101))])
    s["heal"] = mix(*[(i * .08, np.sin(2 * np.pi * n2f(m) * T(.4)) * env(.4, .05, 4), .25) for i, m in enumerate((72, 76, 79))])
    s["win"] = mix(*[(a, horn(n2f(m), d), .42) for a, m, d in ((0, 67, .16), (.17, 67, .16), (.34, 67, .16), (.51, 72, .5), (.51, 76, .5), (1.0, 74, .22), (1.22, 79, 1.0), (1.22, 76, 1.0), (1.22, 72, 1.0))], *[(1.25 + i * .06, bell(n2f(m), .9), .16) for i, m in enumerate((84, 88, 91, 96))], (.51, thud(120, 45, .4), .6), (1.22, thud(120, 45, .5), .7))
    s["lose"] = mix(*[(i * .34, horn(n2f(m), .5 if i < 3 else 1.2), .5) for i, m in enumerate((62, 60, 57, 50))])
    s["merge"] = mix((0, np.sin(sweep(200, 900, .45, -2)) * env(.45, .1, 1), .3), (.42, thud(260, 90, .2), .7), *[(.44 + i * .05, bell(n2f(m), .8, 4), .32) for i, m in enumerate((79, 84, 88, 91))])
    s["equip"] = mix((0, bell(2300, .12, 5), .3), (0, noise(.08, 2500) * env(.08), .5), (.07, thud(380, 170, .12), .7))
    s["buy"] = mix((0, s["coin"], .8), (.1, s["coin"], .8), (.2, bell(n2f(88), .5), .4))
    return s


# ------------------------------------------------------------- muzik
class Song:
    """Dongunun sonu basina sarilir; tekrar ederken bosluk duyulmaz."""
    def __init__(self, bpm, bars, beats=4):
        self.b = 60 / bpm
        self.n = int(bars * beats * self.b * SR)
        self.y = np.zeros((self.n, 2))

    def add(self, beat, x, g, pan=0.0):
        i = int(beat * self.b * SR) % self.n
        idx = (i + np.arange(len(x))) % self.n
        np.add.at(self.y[:, 0], idx, x * g * (1 - max(pan, 0)))
        np.add.at(self.y[:, 1], idx, x * g * (1 + min(pan, 0)))

    def echo(self, beats, g, times=2):
        src = self.y.copy()
        for k in range(1, times + 1):
            self.y += np.roll(src[:, ::-1] if k % 2 else src, int(beats * k * self.b * SR), axis=0) * g ** k


def flute(f, d, vib=1.0):
    t = T(d)
    ph = 2 * np.pi * f * np.cumsum(1 + .005 * vib * np.sin(2 * np.pi * 5.2 * t) * np.minimum(t / .3, 1)) / SR
    e = np.minimum(t / .05, 1) * np.minimum((d - t) / .09, 1)
    return (np.sin(ph) + .28 * np.sin(2 * ph) + .1 * np.sin(3 * ph)) * e * .7 + noise(d, 1500, 5000) * e * .03


def pad(f, d):
    t = T(d)
    e = np.minimum(t / .5, 1) * np.minimum((d - t) / .5, 1)
    return sum(np.sin(2 * np.pi * f * (1 + c) * t * h) / h ** 1.6 for c in (-.002, .0025) for h in (1, 2, 3)) * e * .4


def bass(f, d):
    t = T(d)
    return (np.sin(2 * np.pi * f * t) + .45 * np.sin(4 * np.pi * f * t) + .2 * np.sin(6 * np.pi * f * t)) * env(d, .006, 2.2, .02)


KICK = mix((0, thud(130, 42, .24, 5), 1), (0, noise(.01, 1000), .2))
SNARE = mix((0, noise(.16, 800, 7000) * env(.16, .001, 6), .7), (0, thud(260, 170, .1), .5))
TOM = thud(150, 72, .32, 5)
SHAKE = noise(.06, 5000) * env(.06, .012, 4)


def compose(bpm, root, chords, tune, style):
    """chords: (kok kaymasi, uclu) listesi, olcu basina bir. tune: (vurus, sure, nota) listesi."""
    bars = len(chords)
    s = Song(bpm, bars)
    cache = {}
    def once(kind, f, d):
        k = (kind, round(f, 2), round(d, 3))
        if k not in cache:
            cache[k] = {"p": pluck, "b": bass, "pad": pad}[kind](f, d)
        return cache[k]
    for i, (o, tri) in enumerate(chords):
        at = i * 4
        notes = [root + o + t for t in tri]
        for n in notes:
            s.add(at, once("pad", n2f(n), 4.2 * s.b), .05 if style != "menu" else .075, (n % 3 - 1) * .3)
        if style == "menu":
            for k, j in enumerate((0, 1, 2, 3, 2, 1, 2, 1)):
                n = (notes + [notes[0] + 12])[j] + 12
                s.add(at + k * .5, once("p", n2f(n), 1.1), .2, .35 if k % 2 else -.35)
            for k in (0, 2.5):
                s.add(at + k, once("b", n2f(root + o - 12), .9), .24)
            for k in range(8):
                s.add(at + k * .5, SHAKE, .035 if k % 2 else .02, .4)
        else:
            boss = style == "boss"
            pat = (0, .75, 1.5, 2, 2.75, 3.5) if boss else (0, 1, 1.5, 2, 3, 3.5)
            for k in pat:
                s.add(at + k, once("b", n2f(root + o - 12 + (12 if k in (1.5, 3.5) else 0)), .34), .3)
            for k in range(8):
                j = (0, 2, 1, 2, 3, 2, 1, 2)[k]
                n = (notes + [notes[0] + 12])[j] + (0 if boss else 12)
                s.add(at + k * .5, once("p", n2f(n), .6), .15, .4 if k % 2 else -.4)
            for k in ((0, .75, 2, 2.5) if boss else (0, 2, 2.5)):
                s.add(at + k, KICK, .5)
            for k in (1, 3):
                s.add(at + k, SNARE, .26 if boss else .2)
            for k in range(8):
                s.add(at + k * .5, SHAKE, .07 if k % 2 else .04, .3)
            if i % 4 == 3:
                for k in range(4):
                    s.add(at + 3 + k * .25, TOM * (.7 + .1 * k), .32, -.3 + .2 * k)
    for beat, d, n in tune:
        x = horn(n2f(root + n), d * s.b * .95) * .8 if style == "boss" else flute(n2f(root + n + 12), d * s.b * .97)
        s.add(beat, x, .17 if style != "boss" else .2, .1)
    s.echo(.75, .22)
    return s.y


MIN, MAJ = (0, 3, 7), (0, 4, 7)


def music():
    """Ezgiler: her satir bir olcu, (sure, nota) ikilileri; None = sus."""
    def tune(bars):
        out, at = [], 0
        for bar in bars:
            for d, n in bar:
                if n is not None:
                    out.append((at, d, n))
                at += d
        return out
    menu = tune([[(1.5, 7), (.5, 9), (1, 12), (1, 9)], [(2, 7), (1, 4), (1, 7)], [(1.5, 9), (.5, 7), (1, 5), (1, 9)], [(3, 7), (1, None)],
                 [(1.5, 4), (.5, 5), (1, 7), (1, 12)], [(2, 11), (1, 9), (1, 7)], [(1, 5), (1, 9), (1, 7), (1, 2)], [(3, 4), (1, None)],
                 [(1, 12), (1, 14), (2, 16)], [(1.5, 14), (.5, 12), (2, 11)], [(1, 9), (1, 12), (1, 14), (1, 12)], [(3, 7), (1, None)],
                 [(1.5, 9), (.5, 7), (1, 5), (1, 4)], [(1, 5), (1, 7), (2, 9)], [(1.5, 7), (.5, 5), (1, 2), (1, 4)], [(3, 0), (1, None)]])
    mc = [(0, MAJ), (7, MAJ), (5, MAJ), (0, MAJ), (-3, MIN), (4, MIN), (5, MAJ), (7, MAJ), (0, MAJ), (7, MAJ), (5, MAJ), (0, MAJ), (5, MAJ), (-3, MIN), (7, MAJ), (0, MAJ)]
    vale = tune([[(1, 0), (.5, 3), (.5, 5), (2, 7)], [(1, 10), (1, 7), (2, 5)], [(1, 3), (.5, 5), (.5, 7), (1, 8), (1, 7)], [(3, 5), (1, None)],
                 [(1, 0), (.5, 3), (.5, 5), (2, 7)], [(1, 10), (1, 12), (2, 10)], [(1, 8), (1, 7), (1, 5), (1, 3)], [(3, 0), (1, None)],
                 [(1.5, 12), (.5, 10), (2, 7)], [(1.5, 10), (.5, 8), (2, 5)], [(1, 7), (1, 8), (1, 10), (1, 7)], [(3, 5), (1, None)],
                 [(1.5, 12), (.5, 10), (2, 7)], [(1, 8), (1, 7), (2, 3)], [(1, 5), (1, 7), (1, 5), (1, 2)], [(3, 0), (1, None)]])
    vc = [(0, MIN), (-2, MAJ), (-4, MAJ), (-2, MAJ), (0, MIN), (3, MAJ), (-4, MAJ), (0, MIN), (0, MIN), (-2, MAJ), (3, MAJ), (-2, MAJ), (0, MIN), (-4, MAJ), (-5, MIN), (0, MIN)]
    wood = tune([[(1.5, 7), (.5, 8), (1, 7), (1, 4)], [(1, 5), (1, 4), (2, 1)], [(1, 0), (1, 1), (1, 4), (1, 5)], [(3, 7), (1, None)],
                 [(1.5, 10), (.5, 8), (1, 7), (1, 8)], [(1, 7), (1, 5), (2, 4)], [(1, 5), (1, 4), (1, 1), (1, 4)], [(3, 0), (1, None)]] * 2)
    wc = [(0, MAJ), (1, MAJ), (0, MAJ), (-2, MIN), (0, MAJ), (5, MIN), (1, MAJ), (0, MAJ)] * 2
    frost = tune([[(2, 12), (1, 10), (1, 7)], [(3, 8), (1, 7)], [(2, 5), (1, 7), (1, 3)], [(4, 2)],
                  [(2, 12), (1, 14), (1, 15)], [(3, 14), (1, 10)], [(2, 8), (1, 7), (1, 5)], [(4, 7)],
                  [(1, 3), (1, 5), (2, 7)], [(1, 8), (1, 10), (2, 12)], [(2, 10), (1, 8), (1, 7)], [(4, 5)],
                  [(1, 3), (1, 5), (2, 7)], [(2, 12), (2, 11)], [(2, 8), (1, 7), (1, 2)], [(3, 0), (1, None)]])
    fc = [(0, MIN), (-4, MAJ), (5, MIN), (7, MIN), (0, MIN), (-2, MAJ), (-4, MAJ), (7, MAJ), (0, MIN), (-4, MAJ), (3, MAJ), (-2, MAJ), (0, MIN), (5, MIN), (7, MAJ), (0, MIN)]
    boss = tune([[(.5, 0), (.5, 0), (1, 3), (1, 1), (1, 0)], [(2, 7), (2, 6)], [(.5, 0), (.5, 0), (1, 3), (1, 5), (1, 6)], [(3, 7), (1, None)],
                 [(1, 8), (1, 7), (1, 5), (1, 3)], [(2, 5), (2, 1)], [(1, 0), (1, 1), (1, 3), (1, 1)], [(3, 0), (1, None)]] * 2)
    bc = [(0, MIN), (1, MAJ), (0, MIN), (-5, MAJ), (-4, MAJ), (1, MAJ), (-2, MIN), (0, MIN)] * 2
    return {"menu": (100, 55, mc, menu, "menu"), "green_valley": (122, 57, vc, vale, "battle"), "amber_wood": (126, 52, wc, wood, "battle"),
            "frost_pass": (114, 50, fc, frost, "battle"), "boss": (138, 50, bc, boss, "boss")}


def write(path, x):
    x = np.atleast_2d(x.T).T
    d = (np.clip(x, -1, 1) * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(d.shape[1])
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(d.tobytes())


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    only = sys.argv[1:]
    if not only or "sfx" in only:
        for k, x in sfx().items():
            write(os.path.join(OUT, k + ".wav"), x / np.abs(x).max() * .85)
    for k, a in music().items():
        if only and k not in only:
            continue
        y = compose(*a)
        y = np.tanh(y / np.abs(y).max() * 1.5) * .8
        tmp = os.path.join(OUT, "_%s.wav" % k)
        write(tmp, y)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", tmp, "-c:a", "libvorbis", "-q:a", "2", os.path.join(OUT, "music_%s.ogg" % k)], check=True)
        os.remove(tmp)
