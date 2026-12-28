"""Oyunun ses efektleri. Hepsi burada sentezlenir, hazir kayit yoktur. Muzikler: art/music.py
Kullanim: python art/sounds.py   (numpy gerekir) -> assets/audio"""
import os, wave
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
    for k, x in sfx().items():
        write(os.path.join(OUT, k + ".wav"), x / np.abs(x).max() * .85)
