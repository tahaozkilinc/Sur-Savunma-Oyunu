"""Yol kenarina kule alani secer: yola degmeyen ama en cok yolu goren noktalar.
Haritalar degisince calistir: python tools/place_pads.py  -> data/levels.json icindeki "roadside"."""
import json, math, os, re

P = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "levels.json")
RANGE = 8.5


def curve(pts):
    """scripts/battle/world.gd _curve ile ayni egri."""
    n, out, h = len(pts), [], []
    for i in range(n):
        a, b = pts[max(i - 1, 0)], pts[min(i + 1, n - 1)]
        l = math.dist(a, b)
        t = ((b[0] - a[0]) / l, (b[1] - a[1]) / l)
        i0, i1 = math.dist(pts[i], a) * .33, math.dist(pts[i], b) * .33
        h.append(((pts[i][0] - t[0] * i0, pts[i][1] - t[1] * i0), (pts[i][0] + t[0] * i1, pts[i][1] + t[1] * i1)))
    for i in range(n - 1):
        p = (pts[i], h[i][1], h[i + 1][0], pts[i + 1])
        for k in range(24):
            t = k / 24
            w = ((1 - t) ** 3, 3 * t * (1 - t) ** 2, 3 * t * t * (1 - t), t ** 3)
            out.append(tuple(sum(w[j] * p[j][c] for j in range(4)) for c in (0, 1)))
    return out + [tuple(pts[-1])]


def pick(paths):
    cs = [curve([q[:2] for q in p]) for p in paths.values()]
    every = [q for c in cs for q in c]
    near = lambda x, z: min(math.dist((x, z), q) for q in every)
    cand = []
    for ix in range(-37, 38):
        for iz in range(26, 90):
            x, z = ix / 4, iz / 4
            if near(x, z) < 3.2:
                continue
            for dx in (2.45, -2.45):
                if abs(x + dx) > 9.4 or near(x + dx, z) < 2.65:
                    continue
                see = sum(sum(math.dist(a, b) for a, b in zip(c, c[1:]) if math.dist(a, (x, z)) < RANGE) for c in cs)
                cand.append((see, x, z, dx))
    out = []
    # Once sura yakin iki yan, sonra ileri; kalanlar en cok yolu goren bos yerler.
    for band, side in (((6.5, 13), 0), ((6.5, 14), 1), ((12, 22), 0), ((14, 22.3), 1), ((6.5, 22.3), 0), ((6.5, 22.3), 0)):
        ok = [c for c in cand if band[0] <= c[2] <= band[1] and all(math.dist(c[1:3], o[:2]) > 5.0 and math.dist((c[1] + c[3], c[2]), (o[0] + o[2], o[1])) > 2.9
              and math.dist((c[1] + c[3], c[2]), o[:2]) > 3.1 and math.dist(c[1:3], (o[0] + o[2], o[1])) > 3.1 for o in out)]
        if side and out:
            ok = [c for c in ok if c[1] * out[-1][0] < 0] or ok
        if ok:
            _, x, z, dx = max(ok)
            out.append([x, z, dx])
    return out


s = open(P).read()
d = json.loads(s)
res = {k: pick(m) for k, m in d["maps"].items()}
for k, m in d["maps"].items():
    print(k, res[k], [round(sum(math.dist(a, b) for a, b in zip(c, c[1:]))) for c in (curve([q[:2] for q in p]) for p in m.values())])
body = ",\n".join('    "%s": %s' % (k, json.dumps(v)) for k, v in res.items())
s = re.sub(r'  "roadside": \{.*?\},?\n(?=  ")', "", s, flags=re.S)
s = s.replace('  "pads": [', '  "roadside": {\n%s\n  },\n  "pads": [' % body)
open(P, "w").write(s)
