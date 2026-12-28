"""Oyunun muzikleri: orta cag havasinda, yumusak ve ozgun ezgiler.
Calgilar gercek kayitlardir: Versilian Community Sample Library (CC0). Blok flut, halk arpi, telli saz, psalter, org, el davulu.
Kullanim: VCSL=/yol/vcsl python art/music.py [parca ...]   (numpy ve ffmpeg gerekir) -> assets/audio
Ezgi yazimi: "derece:vurus". ' bir oktav yukari, , bir oktav asagi, - sus. | olcu ayirir."""
import glob, os, re, subprocess, sys, tempfile, wave
from concurrent.futures import ProcessPoolExecutor
import numpy as np

SR = 44100
VCSL = os.environ.get("VCSL", "/home/user/sgossner/vcsl")
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
DORIAN, MINOR = (0, 2, 3, 5, 7, 9, 10), (0, 2, 3, 5, 7, 8, 10)
AE, CO = "Aerophones/Edge-blown Aerophones/", "Chordophones/"
# ad -> (klasor deseni, seviye, yer, yanki payi, tur)
INS = {"alto": (AE + "Baroque Alto Recorder/SusVib/*.wav", .8, .12, .34, "blow"),
       "tenor": (AE + "Baroque Tenor Recorder/SusVib/*.wav", .95, -.1, .36, "blow"),
       "bassrec": (AE + "Baroque Bass Recorder/Sustain/*.wav", .8, .3, .36, "blow"),
       "organ": (AE + "Renaissance Organ/8'/*.wav", .30, 0, .4, "pad"),
       "harp": (CO + "Composite Chordophones/Folk Harp/*_v2_*.wav", .85, -.42, .3, "pluck"),
       "lute": (CO + "Composite Chordophones/Strumstick/Finger/*_vl2_*.wav", .8, .36, .2, "pluck"),
       "bow": (CO + "Zithers/Psaltery, Bowed and Plucked/LongBow/*.wav", .42, -.3, .42, "blow"),
       "psalt": (CO + "Zithers/Psaltery, Bowed and Plucked/Pluck/*.wav", .5, .5, .36, "pluck")}
ME = "Membranophones/Struck Membranophones/"
DRUM = {"dum": (ME + "Frame Drum/HDrumL_Hit_v2_*.wav", .8, -.05), "tek": (ME + "Frame Drum/HDrumS_HitMuted_v2_*.wav", .55, .15), "ka": (ME + "Frame Drum/HDrumS_Hit_v2_*.wav", .5, .2),
        "bum": (ME + "Bass Drum 2/bassdrum_hit_mf*.wav", .75, 0), "zil": ("Idiophones/Struck Idiophones/Tambourine 1/Tamb1_Hit_v1*.wav", .2, .35), "shk": ("Idiophones/Struck Idiophones/Tambourine 1/Tamb1_Shake*.wav", .16, .35)}


def load(path):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", path, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, "<f4").astype(float)
    on = np.argmax(np.abs(x) > .04 * np.abs(x).max())
    x = x[max(on - int(.004 * SR), 0):].copy()
    x[:88] *= np.linspace(0, 1, 88)
    return x


def f0(x, guess):
    """Etiket yanilabilir (oktav, akort): perdeyi kayittan olc."""
    y = x[int(.12 * SR):int(.12 * SR) + 16384]
    y = y - y.mean()
    F = np.fft.rfft(y * np.hanning(len(y)), 1 << 17)
    ac = np.fft.irfft(np.abs(F) ** 2)[:SR // 20]
    r = []
    for o in (-12, 0, 12, 24):
        lag = SR / (440 * 2 ** ((guess + o - 69) / 12))
        a, b = int(lag * .96), int(lag * 1.04) + 2
        if a < 3 or b >= len(ac):
            continue
        k = a + int(np.argmax(ac[a:b]))
        r.append((ac[k] / ac[0], k))
    top = max(q[0] for q in r)
    k = min(q[1] for q in r if q[0] > .86 * top)   # en kisa guclu periyot = gercek perde
    d = (ac[k - 1] - ac[k + 1]) / (2 * (ac[k - 1] - 2 * ac[k] + ac[k + 1]) + 1e-12)
    return 69 + 12 * np.log2(SR / (k + d) / 440)


class Bank:
    def __init__(self):
        self.s, self.d, self.memo = {}, {}, {}

    def ins(self, name):
        if name not in self.s:
            r = []
            for p in sorted(glob.glob(os.path.join(glob.escape(VCSL), INS[name][0]))):
                m = re.search(r"_([A-G]#?)(\d)(?:_|\.)", os.path.basename(p))
                g = 12 + int(m[2]) * 12 + ("C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B").index(m[1])
                x = load(p)
                loud = np.sqrt((x[:int(.8 * SR)] ** 2).mean())
                r.append((f0(x, g), x / loud * .1))
            assert r, name
            self.s[name] = r
        return self.s[name]

    def note(self, name, p, dur, warm):
        key = (name, p, round(dur, 3), warm)
        if key in self.memo:
            return self.memo[key]
        src, x = min(self.ins(name), key=lambda r: abs(r[0] - p))
        k = 2 ** ((p - src) / 12)
        kind = INS[name][4]
        n = int((dur + {"blow": .12, "pad": .5, "pluck": 2.6}[kind]) * SR)
        n = min(n, int((len(x) - 2) / k))
        y = np.interp(np.arange(n) * k, np.arange(len(x)), x)
        rel = min({"blow": .12, "pad": .5, "pluck": 1.5}[kind], n / SR * .6)
        r = int(rel * SR)
        y[-r:] *= .5 + .5 * np.cos(np.linspace(0, np.pi, r))
        a = int({"blow": .035, "pad": .35, "pluck": .001}[kind] * SR)
        y[:a] *= np.linspace(0, 1, a)
        if warm:                      # tiz pariltisini al: yumusak ton
            F = np.fft.rfft(y)
            fr = np.fft.rfftfreq(len(y), 1 / SR)
            y = np.fft.irfft(F / (1 + (fr / warm) ** 2) ** .5, len(y))
        self.memo[key] = y
        return y

    def drum(self, name, rng):
        if name not in self.d:
            self.d[name] = [x / np.abs(x).max() for x in map(load, sorted(glob.glob(os.path.join(glob.escape(VCSL), DRUM[name][0]))))]
        return self.d[name][rng.integers(len(self.d[name]))]


def bars(text):
    return [[(t.rsplit(":", 1)[0], float(t.rsplit(":", 1)[1])) for t in b.split()] for b in text.split("|")]


class Song:
    """m: olcudeki birim sayisi (6/8 icin 6), u: birim suresi."""
    def __init__(self, name, unit_bpm, m, root, scale, seed, room=1.0):
        self.name, self.u, self.m, self.root, self.scale, self.room = name, 60 / unit_bpm, m, root, scale, room
        self.ev, self.hits, self.lead, self.bar = [], [], [], 0
        self.rng = np.random.default_rng(seed)

    def deg(self, tok):
        return self.root + self.scale[int(tok[0]) - 1] + 12 * (tok.count("'") - tok.count(",")) + tok.count("#")

    def tri(self, c):
        d = int(c[0]) - 1
        return [self.root + self.scale[(d + k) % 7] + 12 * ((d + k) // 7) for k in (0, 2, 4)]

    def n(self, ins, at, p, dur, v):
        self.ev.append((ins, at, int(p), dur, v))

    def hit(self, kind, at, v):
        self.hits.append((kind, at, v))

    def part(self, chords, tune, voices, play):
        ch, B = chords.split(), bars(tune)
        assert len(B) == len(ch), (self.name, len(B), len(ch))
        for i, (c, b) in enumerate(zip(ch, B)):
            at, t = (self.bar + i) * self.m, 0.0
            assert abs(sum(d for _, d in b) - self.m) < 1e-6, (self.name, i + 1, b)
            for tok, d in b:
                if tok != "-":
                    p = self.deg(tok)
                    self.lead.append((at + t, d, p, c, self.bar + i + 1))
                    for ins, octv, v in voices:
                        swell = 1 + .12 * np.sin(np.pi * (i % 4 + t / self.m) / 4)
                        q = p + 12 * octv
                        # Uzun notalarda eski usul carpma: ust komsudan kisa bir suzulme.
                        if INS[ins][4] == "blow" and d >= self.m / 2 and t == 0 and i % 2 == 0 and octv >= 0:
                            up = q + (1 if (q + 1 - self.root) % 12 in self.scale else 2)
                            self.n(ins, at + t - .16, up, .13, v * .55)
                        self.n(ins, at + t, q, d * .97, v * swell)
                t += d
            play(self, at, c, self.tri(c), i, len(ch))
        self.bar += len(ch)

    def check(self):
        bad = []
        for at, d, p, c, b in self.lead:
            if d >= 2 and at % self.m == 0:
                t = [x % 12 for x in self.tri(c)]
                if p % 12 not in t and any((p - x) % 12 in (1, 11) for x in t):
                    bad.append((b, c, p % 12))
        return bad

    def render(self):
        bank = Bank()
        total = self.bar * self.m * self.u
        n = round(total * SR)
        dry, wet = np.zeros((n, 2)), np.zeros((n, 2))
        def put(x, t, g, pan, send):
            i = int(t * SR) % n
            idx = (i + np.arange(len(x))) % n      # dongu basina sarar: dikis duyulmaz
            for ch, k in ((0, np.cos((pan + 1) * np.pi / 4)), (1, np.sin((pan + 1) * np.pi / 4))):
                np.add.at(dry[:, ch], idx, x * g * k)
                np.add.at(wet[:, ch], idx, x * g * send * (k * .7 + .3))
        for ins, at, p, d, v in self.ev:
            _, lev, pan, send, kind = INS[ins]
            late = self.rng.normal(0, .009 if kind == "pluck" else .012)
            warm = {"pluck": 3200, "pad": 1500, "blow": 4200}[kind] if ins != "bow" else 2600
            put(bank.note(ins, p, d * self.u, warm), at * self.u + late + .03, lev * v * (1 + self.rng.normal(0, .05)), pan, send)
        for kind, at, v in self.hits:
            _, lev, pan = DRUM[kind]
            put(bank.drum(kind, self.rng), at * self.u + self.rng.normal(0, .005) + .03, lev * v * .42 * (1 + self.rng.normal(0, .07)), pan, .3)
        y = dry + hall(wet) * .9 * self.room
        y = finish(y)
        with tempfile.TemporaryDirectory() as td:
            with wave.open(td + "/b.wav", "wb") as w:
                w.setnchannels(2), w.setsampwidth(2), w.setframerate(SR)
                w.writeframes((y * 32767).astype("<i2").tobytes())
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", td + "/b.wav", "-c:a", "libvorbis", "-q:a", "3", os.path.join(OUT, "music_%s.ogg" % self.name)], check=True)
        return "%s: %.0f sn, carpisma %s" % (self.name, total, self.check() or "yok")


def hall(x, sec=2.1):
    """Tas salon yankisi: ustel sonen, tizleri once olen gurultu. Dongusel katlama."""
    r = np.random.default_rng(3)
    m, n = int(sec * SR), len(x)
    t = np.arange(m) / SR
    out = np.zeros_like(x)
    for ch in range(2):
        e = r.standard_normal(m)
        F, fr = np.fft.rfft(e), np.fft.rfftfreq(m, 1 / SR)
        lo = np.fft.irfft(F / (1 + (fr / 1200) ** 2), m) * np.exp(-t * 6.9 / sec)
        hi = np.fft.irfft(F * (fr / 1200) ** 2 / (1 + (fr / 1200) ** 2) / (1 + (fr / 5000) ** 2), m) * np.exp(-t * 6.9 / (sec * .45))
        ir = (lo + .5 * hi) * np.minimum(t / .02, 1)
        ir /= np.sqrt((ir ** 2).sum())
        out[:, ch] = np.fft.irfft(np.fft.rfft(x[:, ch]) * np.fft.rfft(np.pad(ir, (0, n - m))), n)
    return out


def finish(y):
    n = len(y)
    fr = np.fft.rfftfreq(n, 1 / SR)
    g = 1 / np.sqrt(1 + (55 / np.maximum(fr, 1)) ** 4) / np.sqrt(1 + (fr / 9000) ** 4) * (1 - .2 * np.exp(-((np.log2(np.maximum(fr, 1) / 280)) ** 2) / .7))
    y = np.fft.irfft(np.fft.rfft(y, axis=0) * g[:, None], n, axis=0)
    y *= .105 / np.sqrt((y ** 2).mean())
    a = np.abs(y)
    return np.where(a > .55, np.sign(y) * (.55 + .35 * np.tanh((a - .55) / .35)), y)


def near(p, lo):
    return lo + (p - lo) % 12


# ------------------------------------------------------------- eslikler
def six(harp, lute, drum, pad):
    """6/8 salinan eslik."""
    def f(s, at, c, tri, i, n):
        lo = near(tri[0], 43)
        five, oc = near(tri[2], lo), lo + 12
        third = near(tri[1], oc)
        if harp:
            for k, p in enumerate((lo, five, oc, third, oc, five)):
                s.n("harp", at + k, p, 2, harp * (.95, .6, .7, .85, .62, .56)[k])
        if lute:
            for k, p, v in ((0, oc, 1), (2, third, .6), (3, near(tri[2], oc), .85), (5, third, .55)):
                s.n("lute", at + k, p, 2, lute * v)
        if pad:
            for p in (lo, five, third):
                s.n("organ", at, p, s.m * 1.02, pad)
        if drum:
            s.hit("dum", at, drum)
            s.hit("tek", at + 2, drum * .45)
            s.hit("ka", at + 3, drum * .6)
            s.hit("tek", at + 5, drum * .5)
            if i % 4 == 3:
                s.hit("tek", at + 4, drum * .4)
    return f


def dance(lute, drum, harp, zil=0.0, pad=0.0):
    """4/4 koy dansi: dem telleri, el davulu."""
    def f(s, at, c, tri, i, n):
        lo = near(tri[0], 48)
        five = near(tri[2], lo)
        third = near(tri[1], lo + 12)
        if lute:
            for k, p, v in ((0, lo, 1), (.5, five, .5), (1, lo + 12, .75), (1.5, five, .5), (2, lo, .85), (2.5, third, .6), (3, lo + 12, .7), (3.5, five, .5)):
                s.n("lute", at + k, p, 1, lute * v)
        if harp:
            for k, p in ((0, near(tri[0], 41)), (1, third), (2, near(tri[2], 41)), (3, third)):
                s.n("harp", at + k, p, 2, harp * (.9 if k in (0, 2) else .6))
        if pad:
            for p in (lo, five):
                s.n("organ", at, p, 4.05, pad)
        if drum:
            for k, kind, v in ((0, "dum", 1), (1, "ka", .55), (1.5, "tek", .4), (2, "dum", .75), (2.5, "tek", .35), (3, "ka", .6), (3.5, "tek", .45)):
                s.hit(kind, at + k, drum * v)
        if zil:
            for k in (1, 3):
                s.hit("zil", at + k, zil)
            s.hit("shk", at + 2.5, zil * .7)
    return f


def menu():
    s = Song("menu", 164, 6, 62, DORIAN, 1, 1.15)
    a = "5:3 3:2 4:1 | 4:2 3:1 2:3 | 3:2 2:1 1:2 2:1 | 2:3 5,:3 | 1:2 3:1 5:3 | 7:2 5:1 4:3 | 5:2 4:1 3:2 2:1 | 1:6"
    a2 = "5:3 3:2 4:1 | 4:2 3:1 2:3 | 3:2 2:1 1:2 2:1 | 2:3 5,:3 | 1':3 7:2 5:1 | 4:2 5:1 2:3 | 3:2 2:1 1:2 7,:1 | 1:6"
    b = "1':3 5:3 | 7:2 5:1 4:3 | 4:2 6:1 2':3 | 1':3 5:3 | 1':2 2':1 3':3 | 2':2 7:1 4:3 | 5:2 7:1 2':2 7:1 | 5:6"
    b2 = "1':3 5:3 | 7:2 5:1 4:3 | 4:2 6:1 2':3 | 1':3 5:3 | 3':3 1':2 5:1 | 2':2 7:1 4:2 2:1 | 1:2 2:1 3:2 2:1 | 1:6"
    rest = "-:6 | -:6 | -:6 | -:6"
    s.part("1 7 1 5", rest, [], six(1, 0, 0, 0))
    s.part("1 7 1 5 3 7 1 1", a, [("tenor", 0, .95)], six(1, 0, 0, .5))
    s.part("1 7 1 5 3 7 1 1", a2, [("tenor", 0, .95), ("bassrec", -1, .4)], six(.9, .6, .5, .5))
    s.part("3 7 4 1 3 7 5 5", b, [("alto", 0, .85), ("bow", 0, .45)], six(.9, .7, .6, .7))
    s.part("3 7 4 1 3 7 1 1", b2, [("alto", 0, .85), ("bassrec", -1, .5)], six(.9, .7, .6, .7))
    s.part("1 7 1 5 3 7 1 1", a2, [("bow", 1, .55), ("tenor", 0, .75)], six(1, .5, 0, .6))
    return s


def green_valley():
    s = Song("green_valley", 112, 4, 62, DORIAN, 2)
    a = "1:1 1:.5 2:.5 3:1 5:1 | 4:.5 3:.5 2:.5 3:.5 1:2 | 7,:1 2:.5 3:.5 4:1 2:1 | 3:.5 2:.5 1:.5 2:.5 1:2 | 5:1 5:.5 6:.5 7:1 5:1 | 6:.5 5:.5 4:.5 3:.5 4:2 | 5:1 3:.5 2:.5 2:1 7,:1 | 1:3 -:1"
    b = "1':1.5 7:.5 5:1 3:1 | 4:1 5:.5 4:.5 2:2 | 6:1 7:.5 6:.5 4:1 6:1 | 5:3 3:.5 4:.5 | 5:1 1':1 3':1 1':1 | 2':1 7:.5 1':.5 2':1 4:1 | 7:1 5:.5 4:.5 3:.5 2:.5 7,:1 | 1:3 -:1"
    c = "5:4 | 4:2 2:2 | 4:3 3:1 | 1:4 | 3:3 5:1 | 4:4 | 2:2 7,:2 | 5:4"
    ca, cb = "1 1 7 1 1 4 5 1", "3 7 4 1 3 7 5 1"
    s.part(ca, a, [("tenor", 0, .9)], dance(.9, .6, 0))
    s.part(ca, a, [("alto", 0, .85), ("psalt", 1, .5), ("tenor", 0, .4)], dance(.9, .75, .5, .7))
    s.part(cb, b, [("alto", 0, .9), ("bow", 0, .4)], dance(.9, .8, .6, .8, .4))
    s.part("1 7 4 1 3 7 5 5", c, [("tenor", 0, .9)], dance(0, .35, 1, 0, .6))
    s.part(cb, b, [("alto", 0, .85), ("tenor", 0, .4), ("psalt", 0, .5)], dance(.9, .8, .6, .8, .4))
    return s


def amber_wood():
    s = Song("amber_wood", 186, 6, 57, MINOR, 3)
    a = "5:2 4:1 3:2 4:1 | 2:3 7,:3 | 1:2 3:1 6:3 | 4:2 3:1 2:3 | 5:2 1':1 7:2 5:1 | 4:2 6:1 4:3 | 5:2 4:1 2:2 3:1 | 1:6"
    b = "3':3 2':2 1':1 | 2':3 7:3 | 1':2 7:1 5:3 | 7:2 5:1 2:3 | 6:2 1':1 3':3 | 2':2 1':1 7:3 | 5:2 4:1 3:2 2:1 | 1:6"
    c = "5:6 | 4:3 2:3 | 3:3 1:3 | 2:6 | 1:3 5:3 | 6:3 4:3 | 5:3 2:3 | 1:6"
    ca, cb = "1 7 6 7 1 4 5 1", "3 7 1 5 6 7 1 1"
    s.part(ca, a, [("tenor", 1, .85)], six(.7, .9, .55, 0))
    s.part(ca, a, [("tenor", 1, .85), ("bow", 1, .4), ("psalt", 1, .4)], six(.7, .9, .75, .5))
    s.part(cb, b, [("alto", 1, .8), ("tenor", 0, .4)], six(.8, .9, .75, .6))
    s.part("1 7 1 7 1 4 5 1", c, [("bassrec", 0, .9), ("bow", 1, .35)], six(1, 0, .35, .5))
    s.part(cb, b, [("bow", 1, .6), ("tenor", 1, .75)], six(.8, .9, .8, .6))
    return s


def frost_pass():
    s = Song("frost_pass", 84, 3, 64, MINOR, 4, 1.4)

    def snow(harp, pad, drum):
        def f(s, at, c, tri, i, n):
            lo = near(tri[0], 40)
            arp = (lo, near(tri[2], lo), lo + 12, near(tri[1], lo + 12), near(tri[2], lo + 12), near(tri[1], lo + 12))
            for k, p in enumerate(arp):
                s.n("harp", at + k * .5, p, 2, harp * (.95, .55, .65, .8, .6, .5)[k])
            if i % 2 == 0:
                s.n("psalt", at + 1.5, near(tri[2], 76), 2, .4)
            for p in (near(tri[0], 45), near(tri[2], 48), near(tri[1], 55)):
                s.n("organ", at, p, 3.1, pad)
            if drum:
                s.hit("dum", at, drum)
                s.hit("tek", at + 2, drum * .4)
                if i % 4 == 0:
                    s.hit("bum", at, drum * .7)
        return f
    a = "5:2 3:1 | 1':3 | 7:2 5:1 | 2:3 | 3:1 4:1 5:1 | 6:2 4:1 | 2:1 4:1 2:1 | 1:3"
    b = "1':2 6:1 | 5:3 | 4:1 6:1 1':1 | 5:3 | 3':2 1':1 | 2':2 7:1 | 5:1 7:1 2:1 | 1:3"
    ca, cb = "1 6 3 7 1 4 7 1", "6 3 4 1 6 7 5 1"
    s.part(ca, a, [("tenor", 0, .85)], snow(1, .55, 0))
    s.part(ca, a, [("tenor", 0, .85), ("bow", 0, .4)], snow(1, .7, .5))
    s.part(cb, b, [("alto", 0, .8), ("bassrec", -1, .5)], snow(.95, .8, .6))
    s.part(cb, b, [("bow", 0, .8), ("tenor", 0, .5)], snow(1, .8, .6))
    return s


def boss():
    s = Song("boss", 132, 4, 62, MINOR, 5)

    def war(level):
        def f(s, at, c, tri, i, n):
            lo = near(tri[0], 45)
            five = near(tri[2], lo)
            for k in range(8):
                p = (lo, lo, five, lo, lo + 12, lo, five, lo)[k]
                s.n("lute", at + k * .5, p, .8, .95 * (1, .5, .7, .5, .85, .5, .7, .5)[k])
            for p in (near(tri[0], 38), near(tri[2], 43)) + ((near(tri[1], 53),) if level else ()):
                s.n("organ", at, p, 4.05, .8 + .2 * level)
            for k, kind, v in ((0, "bum", 1), (0, "dum", .9), (.75, "dum", .5), (1.5, "dum", .7), (2, "bum", .7), (2.5, "ka", .55), (3, "dum", .85), (3.5, "ka", .5)):
                s.hit(kind, at + k, v * (.85 + .15 * level))
            if level:
                for k in (1, 3):
                    s.hit("zil", at + k, .8)
            if i % 8 == 7:
                for k in range(6):
                    s.hit("dum", at + 2.5 + k * .25, .45 + .09 * k)
        return f
    a = "1:1.5 1:.5 3:1 1:1 | 5:1.5 4:.5 3:1 1:1 | 6:2 3:1 1:1 | 4:2 2:2 | 1:1.5 1:.5 3:1 5:1 | 1':2 7:1 5:1 | 4:1 7:1 4:1 2:1 | 1:4"
    b = "1':3 6:1 | 2':3 7:1 | 1':1 7:1 5:2 | 3:4 | 6:2 1':2 | 7:2 2':2 | 5:1 4:1 2:2 | 1:4"
    ca, cb = "1 1 6 7 1 1 7 1", "6 7 1 1 6 7 5 1"
    s.part(ca, a, [("tenor", 0, .9), ("bassrec", -1, .7)], war(0))
    s.part(ca, a, [("bow", 1, .5), ("tenor", 0, .85), ("bassrec", -1, .6)], war(1))
    s.part(cb, b, [("alto", 0, .9), ("bow", 0, .6), ("bassrec", -1, .6)], war(1))
    s.part(ca, a, [("alto", 1, .5), ("tenor", 0, .8), ("bassrec", -1, .7)], war(1))
    s.part(cb, b, [("alto", 0, .9), ("bow", 0, .7), ("bassrec", -1, .7)], war(1))
    return s


ALL = {f.__name__: f for f in (menu, green_valley, amber_wood, frost_pass, boss)}


def work(name):
    return ALL[name]().render()


if __name__ == "__main__":
    todo = [n for n in ALL if not sys.argv[1:] or n in sys.argv[1:]]
    with ProcessPoolExecutor(3) as ex:
        for r in ex.map(work, todo):
            print(r)
