"""Oyunun muzikleri. Besteler bu dosyadadir ve oyuna ozeldir; calgi sesleri FluidR3 GM (Frank Wen, MIT lisansi).
Kullanim: python art/music.py [parca ...]   (mido, numpy, fluidsynth, fluid-soundfont-gm ve ffmpeg gerekir) -> assets/audio
Ezgi yazimi: "derece:vurus". ' bir oktav yukari, , bir oktav asagi, # yarim ses tiz, - sus. | olcu ayirir."""
import os, random, subprocess, sys, tempfile, wave
from concurrent.futures import ThreadPoolExecutor
import mido
import numpy as np

SR, TPB = 44100, 480
SF2 = os.environ.get("SF2", "/usr/share/sounds/sf2/FluidR3_GM.sf2")
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
MAJOR, MINOR, HIJAZ = (0, 2, 4, 5, 7, 9, 11), (0, 2, 3, 5, 7, 8, 10), (0, 1, 4, 5, 7, 8, 10)
# GM calgilari: ad -> (program, ses, yer, yanki)
INS = {"harp": (46, 84, 40, 70), "strings": (48, 74, 64, 75), "slow": (49, 70, 74, 80), "pizz": (45, 92, 50, 55), "flute": (73, 88, 72, 70),
       "oboe": (68, 82, 56, 70), "horn": (60, 88, 48, 78), "brass": (61, 74, 70, 65), "trumpet": (56, 78, 76, 65), "choir": (52, 72, 64, 85),
       "cello": (42, 88, 80, 65), "bass": (43, 92, 64, 40), "glock": (9, 62, 88, 75), "celesta": (8, 84, 44, 80), "violin": (40, 78, 54, 70),
       "guitar": (24, 92, 42, 50), "timpani": (47, 96, 64, 60), "bells": (14, 74, 70, 80), "marimba": (12, 84, 84, 50), "trem": (44, 72, 60, 70),
       "taiko": (116, 104, 64, 60), "drums": (0, 88, 64, 45), "clar": (71, 80, 70, 70)}


def pitch(tok, root, scale):
    d = int(tok[0]) - 1
    return root + scale[d] + 12 * (tok.count("'") - tok.count(",")) + tok.count("#")


def bars(text):
    return [[(t.rsplit(":", 1)[0], float(t.rsplit(":", 1)[1])) for t in b.split()] for b in text.split("|")]


class Song:
    def __init__(self, name, bpm, meter, root, scale, seed):
        self.name, self.bpm, self.m, self.root, self.scale = name, bpm, meter, root, scale
        self.n, self.chords, self.lead, self.bar = [], [], [], 0
        self.rng = random.Random(seed)

    def note(self, ins, beat, p, dur, vel):
        self.n.append((ins, beat, int(p), dur, max(1, min(127, int(vel)))))

    def tri(self, c):
        """'5#' = ucuncusu tizlesmis besinci derece. Notalar kapali konumda doner."""
        d = int(c[0]) - 1
        r = []
        for k in (0, 2, 4):
            i = d + k
            r.append(self.root + self.scale[i % 7] + 12 * (i // 7) + (1 if k == 2 and "#" in c else 0))
        return r

    def part(self, chords, tune, play):
        """Bir bolum: akorlar, ezgi [(calgi, oktav, siddet)] ve eslik islevi."""
        ch = chords.split()
        mel, voices = tune
        assert len(bars(mel)) == len(ch), (self.name, len(bars(mel)), len(ch))
        for i, (c, b) in enumerate(zip(ch, bars(mel))):
            at, t = (self.bar + i) * self.m, 0.0
            assert abs(sum(d for _, d in b) - self.m) < 1e-6, (self.name, self.bar + i + 1, b)
            for tok, d in b:
                if tok != "-":
                    p = pitch(tok, self.root, self.scale)
                    self.lead.append((at + t, d, p, c, self.bar + i + 1))
                    for ins, octv, vel in voices:
                        swell = 6 * np.sin(np.pi * (i % 4 + t / self.m) / 4)
                        self.note(ins, at + t, p + 12 * octv, d * .96, vel + swell + (5 if t == 0 else 0))
                t += d
            play(self, at, c, self.tri(c), i, len(ch))
        self.chords += ch
        self.bar += len(ch)

    def check(self):
        """Uzun ya da guclu vurustaki ezgi notasi akorla yarim ses carpismasin."""
        bad = []
        for at, d, p, c, b in self.lead:
            if d >= 1 and at % self.m in (0, 2 if self.m == 4 else 0):
                tri = [x % 12 for x in self.tri(c)]
                if p % 12 not in tri and any((p - x) % 12 in (1, 11) for x in tri):
                    bad.append((b, c, at % self.m, p % 12))
        return bad

    def render(self):
        beats = self.bar * self.m
        tempo = round(6e7 / self.bpm)
        mid = mido.MidiFile(ticks_per_beat=TPB)
        used = sorted({x[0] for x in self.n})
        ev = [(0, 0, mido.MetaMessage("set_tempo", tempo=tempo))]
        chan = {}
        for ins in used:
            ch = 9 if ins == "drums" else [c for c in range(16) if c != 9][len([k for k in chan if k != "drums"])]
            chan[ins] = ch
            prog, vol, pan, rev = INS[ins]
            ev.append((0, 0, mido.Message("program_change", channel=ch, program=prog)))
            for cc, v in ((7, vol), (10, pan), (91, rev), (93, 10)):
                ev.append((0, 0, mido.Message("control_change", channel=ch, control=cc, value=v)))
        # Iki tur calinir, ikincisi kesilip alinir: yanki dongunun basina kendiliginden tasar.
        for lap in range(3):
            for ins, at, p, d, v in self.n:
                j = self.rng.gauss(0, .008) if ins not in ("taiko", "drums", "timpani") else self.rng.gauss(0, .003)
                on = max(1, round((at + lap * beats + .02 + j) * TPB))
                v = max(1, min(127, round(v + self.rng.gauss(0, 3))))
                ev.append((on, 2, mido.Message("note_on", channel=chan[ins], note=p, velocity=v)))
                ev.append((max(on + 30, round((at + lap * beats + .02 + d) * TPB)), 1, mido.Message("note_off", channel=chan[ins], note=p)))
        tr = mido.MidiTrack()
        mid.tracks.append(tr)
        last = 0
        for t, _, m in sorted(ev, key=lambda e: (e[0], e[1])):
            tr.append(m.copy(time=t - last))
            last = t
        with tempfile.TemporaryDirectory() as d:
            mid.save(d + "/a.mid")
            subprocess.run(["fluidsynth", "-ni", "-g", "0.5", "-r", str(SR), "-o", "synth.polyphony=512", "-o", "synth.reverb.room-size=0.75", "-o", "synth.reverb.damp=0.3",
                            "-o", "synth.reverb.level=0.8", "-o", "synth.reverb.width=0.9", "-F", d + "/a.wav", SF2, d + "/a.mid"], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            with wave.open(d + "/a.wav") as w:
                y = np.frombuffer(w.readframes(w.getnframes()), "<i2").reshape(-1, 2) / 32768
            n = round(beats * tempo / 1e6 * SR)
            y = finish(y[n:2 * n])
            with wave.open(d + "/b.wav", "wb") as w:
                w.setnchannels(2), w.setsampwidth(2), w.setframerate(SR)
                w.writeframes((y * 32767).astype("<i2").tobytes())
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", d + "/b.wav", "-c:a", "libvorbis", "-q:a", "3", os.path.join(OUT, "music_%s.ogg" % self.name)], check=True)
        return n / SR


def finish(y):
    """Telefon hoparloru icin: derin ugultuyu kis, parlakligi az ac, tepeleri yumusat. Donguye saygili (FFT)."""
    n = len(y)
    fr = np.fft.rfftfreq(n, 1 / SR)
    g = 1 / np.sqrt(1 + (45 / np.maximum(fr, 1)) ** 4) * (1 - .22 * np.exp(-((np.log2(np.maximum(fr, 1) / 260)) ** 2) / .8)) * (1 + .3 / (1 + (3500 / np.maximum(fr, 1)) ** 2))
    y = np.fft.irfft(np.fft.rfft(y, axis=0) * g[:, None], n, axis=0)
    y *= .13 / np.sqrt((y ** 2).mean())
    a = np.abs(y)
    return np.where(a > .6, np.sign(y) * (.6 + .32 * np.tanh((a - .6) / .32)), y)


# ------------------------------------------------------------- eslikler
def near(p, lo):
    """Notayi [lo, lo+12) araligina tasir."""
    return lo + (p - lo) % 12


def chordpad(s, ins, at, tri, lo, d, v):
    for p in tri:
        s.note(ins, at, near(p, lo), d, v)


def kit(s, at, hits):
    """hits: (nota, vurus, siddet). 36 kick, 38 trampet, 42 zil, 49 crash, 54 tef, 70 marakas"""
    for p, t, v in hits:
        s.note("drums", at + t, p, .2, v)


def menu():
    s = Song("menu", 100, 3, 62, MAJOR, 1)

    def harp(full):
        def f(s, at, c, tri, i, n):
            lo = near(tri[0], 45)
            arp = [lo, near(tri[2], lo), lo + 12, near(tri[1], lo + 12), near(tri[2], lo + 12), near(tri[1], lo + 12)]
            for k, p in enumerate(arp):
                s.note("harp", at + k * .5, p, 1.4, (74, 56, 62, 66, 60, 54)[k])
            chordpad(s, "slow", at, tri, 55, 3.05, 46 + 14 * full)
            s.note("bass", at, near(tri[0], 33), 2.6 if not full else 1.6, 58 + 12 * full)
            if full:
                for k in (1, 2):
                    chordpad(s, "pizz", at + k, tri, 62, .4, 50)
                kit(s, at, [(54, 1, 26), (54, 2, 30)])
                if i % 4 == 0:
                    s.note("timpani", at, near(tri[0], 38), 1.5, 58)
                if i % 2 == 0:
                    s.note("glock", at, near(tri[2], 86), 1, 44)
        return f
    a = "3:2 5:1 | 5:1 4:1 2:1 | 1':2 7:1 | 6:3 | 5:2 3:1 | 4:1 6:1 1':1 | 7:2 6:1 | 5:3"
    a2 = "3:2 5:1 | 5:1 7:1 2':1 | 3':2 1':1 | 6:2 1':1 | 4:1 6:1 2':1 | 7:1 5:1 2:1 | 1:3 | -:3"
    b = "1':1.5 7:.5 6:1 | 7:2 5:1 | 6:1.5 5:.5 4:1 | 5:3 | 6:1 1':1 4':1 | 3':2 1':1 | 2':1 1':1 6:1 | 7:3"
    b2 = "3':1.5 2':.5 1':1 | 2':2 7:1 | 1':1.5 7:.5 6:1 | 5:2 3:1 | 4:1 6:1 1':1 | 2':1 1':1 7:1 | 1':3 | -:3"
    s.part("1 5 6 4 1 4 5 5", (a, [("oboe", 0, 74)]), harp(0))
    s.part("1 5 6 4 2 5 1 1", (a2, [("flute", 0, 76), ("clar", -1, 52)]), harp(0))
    s.part("6 3 4 1 4 1 2 5", (b, [("horn", -1, 78)]), harp(1))
    s.part("6 3 4 1 4 5 1 1", (b2, [("violin", 0, 68), ("strings", 0, 66), ("horn", -1, 60)]), harp(1))
    s.part("1 5 6 4 2 5 1 1", (a2, [("flute", 1, 60), ("strings", 0, 72), ("oboe", 0, 58)]), harp(1))
    return s


def drive(level):
    """Yurume ritmi: pizzicato dongu, bas, davul. level 0 sakin, 1 orta, 2 dolu."""
    def f(s, at, c, tri, i, n):
        lo = near(tri[0], 50)
        t2, t3, up = near(tri[1], lo), near(tri[2], lo), lo + 12
        for k, p in enumerate((lo, t3, up, t3, t2 + 12, t3, up, t3)):
            s.note("pizz", at + k * .5, p + 12, .4, (78, 52, 64, 50, 70, 50, 62, 54)[k] - (0 if level else 8))
        r = near(tri[0], 33)
        for t, p, v in ((0, r, 86), (1.5, r, 66), (2, r + 12, 74), (3, r + 7 if (r + 7) % 12 in [x % 12 for x in tri] else r, 72)):
            s.note("bass", at + t, p, .8, v - (0 if level else 14))
        chordpad(s, "strings", at, tri, 57, 4.05, 44 + 9 * level)
        if level:
            for t, v in ((0, 88), (1.5, 58), (2, 76), (3.5, 54)):
                s.note("taiko", at + t, 45, .5, v)
            kit(s, at, [(70, k * .5, 40 if k % 2 else 26) for k in range(8)])
        if level > 1:
            kit(s, at, [(38, 1, 60), (38, 3, 64), (38, 2.75, 30), (38, 3.75, 34)])
            for t in (0, 1.5, 3):
                chordpad(s, "marimba", at + t, tri, 62, .4, 54)
        if i % 8 == 0:
            kit(s, at, [(49, 0, 52 + 10 * level)])
        if i == n - 1:
            for k in range(4):
                s.note("timpani", at + 3 + k * .25, near(tri[0], 38), .4, 54 + 10 * k)
    return f


def green_valley():
    s = Song("green_valley", 124, 4, 62, MINOR, 2)
    a = "1:1.5 2:.5 3:1 5:1 | 5:1.5 4:.5 3:1 1:1 | 2:1.5 3:.5 4:1 2:1 | 7,:1 2:1 4:2 | 3:1.5 4:.5 3:1 1:1 | 6:2 3:2 | 4:1 5:1 4:1 2:1 | 5:3 -:1"
    a2 = "1:1.5 2:.5 3:1 5:1 | 5:1.5 4:.5 3:1 1:1 | 2:1.5 3:.5 4:1 2:1 | 7,:1 2:1 4:2 | 1':1.5 7:.5 6:1 3:1 | 2':1.5 1':.5 7:1 4:1 | 1':4 | -:4"
    b = "5:1 7:1 3':2 | 2':1.5 1':.5 7:2 | 1':1 7:1 5:2 | 6:1.5 5:.5 3:2 | 4:1 6:1 1':2 | 3':1.5 2':.5 1':2 | 2':1 1':1 7#:2 | 5:2 2':2"
    c = "3:3 1:1 | 4:3 2:1 | 5:4 | -:4 | 6:3 5:1 | 7:3 4:1 | 5:3 3:1 | 7#,:4"
    ca, cb = "1 1 7 7 6 6 7 5#", "1 1 7 7 6 7 1 1"
    s.part(ca, (a, [("clar", 0, 78)]), drive(1))
    s.part(cb, (a2, [("flute", 1, 74), ("violin", 0, 64)]), drive(1))
    s.part("3 7 1 6 4 1 5# 5#", (b, [("horn", 0, 82), ("strings", 0, 58)]), drive(2))
    s.part("6 7 1 1 6 7 3 5#", (c, [("cello", 0, 78), ("oboe", 0, 60)]), drive(0))
    s.part(cb, (a2, [("strings", 0, 82), ("trumpet", 0, 60), ("flute", 1, 60)]), drive(2))
    return s


def amber_wood():
    s = Song("amber_wood", 112, 4, 62, HIJAZ, 3)

    def saz(level):
        def f(s, at, c, tri, i, n):
            lo = near(tri[0], 50)
            t2, t3 = near(tri[1], lo), near(tri[2], lo)
            for t, p, v in ((0, lo, 86), (.5, lo + 12, 56), (.75, t3, 54), (1, t2 + 12, 68), (1.5, t3, 60), (2, lo, 78), (2.5, t3, 58), (2.75, lo + 12, 54), (3, t2 + 12, 68), (3.5, t3, 58)):
                s.note("guitar", at + t, p, .9, v - (0 if level else 10))
            # Dum-tek: tok vurus taiko, tiz vuruslar def ve kenar.
            for t, v in ((0, 92), (1.5, 60), (2, 84)):
                s.note("taiko", at + t, 43, .5, v - (0 if level else 16))
            kit(s, at, [(64, 0, 66), (62, .5, 40), (62, 1, 62), (62, 1.75, 36), (64, 2, 60), (62, 3, 66), (62, 3.5, 38), (62, 3.75, 32)])
            s.note("bass", at, near(tri[0], 33), 1.4, 80)
            s.note("bass", at + 2, near(tri[0], 33), 1.4, 70)
            chordpad(s, "slow", at, tri, 57, 4.05, 40 + 8 * level)
            if level:
                kit(s, at, [(54, k * .5, 38 if k % 2 else 24) for k in range(8)])
            if level > 1:
                for t in (1, 3):
                    chordpad(s, "pizz", at + t, tri, 62, .4, 62)
        return f
    a = "5:1.5 6:.5 5:1 4:1 | 3:1 4:.5 3:.5 2:1 1:1 | 4:1.5 5:.5 6:1 4:1 | 5:1 4:.5 3:.5 5:2 | 6:1.5 7:.5 1':1 6:1 | 5:1 6:.5 5:.5 3:2 | 4:1 3:.5 4:.5 2:1 4:1 | 1:3 -:1"
    b = "1':1.5 2':.5 1':1 6:1 | 4:1 6:1 1':2 | 3':1 2':.5 1':.5 1':2 | 5:1 6:.5 5:.5 3:2 | 7:1.5 6:.5 4:1 2:1 | 6:1 5:.5 6:.5 4:2 | 4:1 3:.5 4:.5 2:2 | 1:3 -:1"
    c = "5:4 | 1':2 5:2 | 6:3 4:1 | 5:4 | 4:3 6:1 | 4:2 2:2 | 3:3 1:1 | 1:3 -:1"
    ca = "1 1 2 1 4 1 2 1"
    s.part(ca, (a, [("clar", 0, 84)]), saz(1))
    s.part(ca, (a, [("violin", 0, 100), ("clar", 0, 78)]), saz(2))
    s.part("4 4 1 1 7 2 2 1", (b, [("strings", 0, 98), ("violin", 0, 96), ("flute", 0, 70)]), saz(2))
    s.part("1 1 4 1 2 2 1 1", (c, [("flute", 0, 84)]), saz(0))
    s.part("4 4 1 1 7 2 2 1", (b, [("clar", 0, 86), ("strings", 0, 88)]), saz(2))
    return s


def frost_pass():
    s = Song("frost_pass", 104, 4, 60, MINOR, 4)

    def ice(level):
        def f(s, at, c, tri, i, n):
            lo = near(tri[0], 72)
            t2, t3 = near(tri[1], lo), near(tri[2], lo)
            for k, p in enumerate((lo, t3, t2 + 12, t3, lo + 12, t3, t2 + 12, t3)):
                s.note("celesta", at + k * .5, p, 1.2, (66, 44, 54, 42, 60, 42, 52, 42)[k])
            chordpad(s, "slow", at, tri, 53, 4.1, 54 + 8 * level)
            s.note("cello", at, near(tri[0], 36), 3.8, 66)
            s.note("bass", at, near(tri[0], 33), 2.5, 62)
            s.note("taiko", at, 41, .8, 66 + 10 * level)
            if level:
                chordpad(s, "choir", at, tri, 60, 4.1, 50 + 8 * level)
                for t, v in ((1.5, 48), (2.5, 62), (3.5, 44)):
                    s.note("taiko", at + t, 45, .5, v)
                kit(s, at, [(70, k * .5, 36 if k % 2 else 22) for k in range(8)])
            if level > 1:
                for k in range(8):
                    s.note("pizz", at + k * .5, near(tri[(0, 2, 1, 2)[k % 4]], 60), .4, 66 if k % 4 == 0 else 48)
                kit(s, at, [(38, 2, 46)])
            if i % 4 == 0:
                s.note("glock", at, near(tri[0], 84), 2, 44)
        return f
    a = "5:3 3:1 | 6:3 1':1 | 7:2 5:2 | 4:4 | 5:2 1':2 | 3':3 1':1 | 6:2 4:2 | 5:4"
    b = "1':2 3':2 | 2':3 7:1 | 1':2 5:2 | 7:2 5:2 | 6:2 1':2 | 5:2 3:2 | 2:2 5:2 | 1:4"
    b2 = "1':2 3':2 | 2':3 7:1 | 1':2 5:2 | 7:2 3':2 | 4':2 1':2 | 3':2 5:2 | 2':2 7#:2 | 1':4"
    s.part("1 6 3 7 1 6 4 5#", (a, [("violin", 0, 72), ("celesta", 1, 40)]), ice(0))
    s.part("6 7 1 3 4 1 5# 1", (b, [("horn", 0, 78)]), ice(1))
    s.part("1 6 3 7 1 6 4 5#", (a, [("strings", 0, 80), ("flute", 1, 60)]), ice(2))
    s.part("6 7 1 3 4 1 5# 1", (b2, [("strings", 0, 82), ("horn", -1, 72), ("choir", 0, 62)]), ice(2))
    return s


def boss():
    s = Song("boss", 144, 4, 64, MINOR, 5)

    def war(level):
        def f(s, at, c, tri, i, n):
            r = near(tri[0], 40)
            for k in range(8):   # yaylilarin gergin sekizlikleri
                p = r if k in (0, 1, 3, 4, 6) else near(tri[2], r)
                s.note("cello", at + k * .5, p, .38, 94 if k in (0, 3, 6) else 68)
                s.note("strings", at + k * .5, p + 12, .34, 78 if k in (0, 3, 6) else 54)
            for t in (0, 1.5, 3):
                s.note("bass", at + t, near(tri[0], 33), .9, 88)
                s.note("taiko", at + t, 41, .6, 100 if t == 0 else 84)
            for t, v in ((.5, 46), (1, 50), (2, 74), (2.5, 50), (3.5, 60), (3.75, 54)):
                s.note("taiko", at + t, 48, .4, v)
            if level:
                chordpad(s, "choir", at, tri, 59, 4.05, 66 + 8 * level)
                kit(s, at, [(38, 1, 58), (38, 3, 62), (38, 3.5, 36), (38, 3.75, 40)])
            if level > 1:
                for t in (0, 1.5, 3):
                    chordpad(s, "brass", at + t, tri, 52, .5, 74)
            if i % 4 == 0:
                kit(s, at, [(49, 0, 70)])
                s.note("bells", at, near(tri[0], 57), 4, 60)
            if i % 8 == 7:
                for k in range(8):
                    s.note("timpani", at + 2 + k * .25, 40, .3, 50 + 7 * k)
        return f

    def hush(s, at, c, tri, i, n):
        chordpad(s, "trem", at, tri, 57, 4.05, 58 + i * 5)
        s.note("bass", at, near(tri[0], 33), 3.8, 76)
        for t, v in ((0, 92), (.75, 56), (3, 60 + 4 * i), (3.5, 64 + 4 * i)):
            s.note("taiko", at + t, 41, .6, v)
        if i == n - 1:
            for k in range(16):
                s.note("timpani", at + k * .25, 40, .3, 40 + 5 * k)
    a = "1:.5 1:.5 3:1 2:1 1:1 | 5:1.5 4:.5 3:1 1:1 | 6:2 3:2 | 5:2 7#,:2 | 1:.5 1:.5 3:1 2:1 3:1 | 5:1.5 6:.5 5:2 | 4:1 6:1 1':2 | 7#:3 -:1"
    b = "1':3 7:1 | 2':3 7:1 | 1':2 5:2 | 3':4 | 1':2 6:2 | 7:2 2':2 | 2':2 7#:2 | 5:4"
    c = "1:4 | 4:4 | 3:4 | 2:4 | 1:2 3:2 | 4:2 6:2 | 5:4 | 7#:4"
    ca = "1 1 6 5# 1 1 4 5#"
    s.part(ca, (a, [("horn", -1, 92), ("clar", -1, 60)]), war(0))
    s.part(ca, (a, [("trumpet", 0, 82), ("horn", -1, 84), ("strings", 0, 70)]), war(1))
    s.part("6 7 1 1 6 7 5# 5#", (b, [("strings", 0, 88), ("horn", -1, 84), ("trumpet", -1, 60)]), war(2))
    s.part("1 4 1 5# 1 4 5# 5#", (c, [("cello", -1, 88), ("horn", -1, 62)]), hush)
    s.part(ca, (a, [("trumpet", 0, 90), ("strings", 1, 74), ("horn", 0, 78)]), war(2))
    return s


if __name__ == "__main__":
    todo = [f() for f in (menu, green_valley, amber_wood, frost_pass, boss) if not sys.argv[1:] or f.__name__ in sys.argv[1:]]
    for s in todo:
        print(s.name, s.bar, "olcu, carpisma:", s.check() or "yok")
    with ThreadPoolExecutor(3) as ex:
        for s, d in zip(todo, ex.map(Song.render, todo)):
            print("%s %.1f sn" % (s.name, d))
