"""Тылсым: қойшының үйі, лагерь, кеме қаңқасы, үңгір, айдаһар қаласы, ұялар, бағаналар."""
from props_c import *
from props_a import _rock
PARTS = {}
def part(f): PARTS[f.__name__] = f; return f
def variants(base, fn, n):
    for i in range(n): PARTS[f"{base}{i}"] = (lambda i: lambda: fn(i))(i)
def fbm3(P, f, o, seed):
    a = 0; s = 1.
    for i in range(o): a = a + s * (A.perlin(P[..., 0] * f + P[..., 1] * f * .61 + 90 + i * 7, P[..., 2] * f - P[..., 1] * f * .53 + 70 + i * 3, seed + i) + A.perlin(P[..., 1] * f * 1.1 + 50 - i * 5, P[..., 0] * f * .7 - P[..., 2] * f * .6 + 30, seed + 20 + i)) * .6; f *= 2.07; s *= .5
    return a
def carve(fn, lo, hi, st, n):
    v, t = surf(fn, lo, hi, st); v, t = thin(v, t, n); return v, grad(fn, v, st * .5), t
# ------------------------------------------------ қойшының үйі: 7 x 5 м, бір бөлме
@part
def qoishy():
    k = Kit(200); r = k.r; W, D, H, T = 3.7, 2.7, 2.25, (1.06, 1.03, .96); th = .42; TS = lambda: np.array((1.10, 1.06, .97)) * r.uniform(.82, 1.12)
    def wall(L, o, yaw, holes):             # дала тасынан қаланған қабырға: терезе мен есіктің орны ашық
        with k.at(yaw=yaw):
            xs = sorted({-L, L} | {q for h in holes for q in h[:2]})
            for a, b in zip(xs[:-1], xs[1:]):
                c = (a + b) / 2; hh = [h for h in holes if h[0] <= c <= h[1]]; seg = [(-1.2, H)] if not hh else [(-1.2, hh[0][2]), (hh[0][3], H)]
                for y0, y1 in seg:
                    if y1 - y0 < .02: continue
                    k.poly([(a, y0, o), (b, y0, o), (b, y1, o), (a, y1, o)], "rubble", T, out=(0, 0, 1)); k.poly([(a, y0, o - th), (b, y0, o - th), (b, y1, o - th), (a, y1, o - th)], "plaster", (.95, .92, .84), out=(0, 0, -1))
            for a, b, y0, y1 in holes:
                [k.poly(q, "plaster", (.80, .76, .68), out=n) for q, n in (([(a, y0, o), (a, y1, o), (a, y1, o - th), (a, y0, o - th)], (1, 0, 0)), ([(b, y0, o), (b, y1, o), (b, y1, o - th), (b, y0, o - th)], (-1, 0, 0)), ([(a, y1, o), (b, y1, o), (b, y1, o - th), (a, y1, o - th)], (0, -1, 0)), ([(a, y0, o), (b, y0, o), (b, y0, o - th), (a, y0, o - th)], (0, 1, 0)))]
                k.beam((a - .27, y1 + .10, o - th / 2 + .03), (b + .27, y1 + .10, o - th / 2 + .03), .21, th + .06, "wood", (.80, .70, .58), up=(0, 1, 0)); [k.beam((q, y0, o - .08), (q, y1, o - .08), .09, .12, "wood", (.9, .8, .68), ends=False) for q in (a + .04, b - .04)]
                with k.detail():            # жақтаудың бойындағы ірі тастар
                    for q, e in ((a, -1), (b, 1)):
                        if (b, e) == (.55, 1): k.box(.47, .80, y0 - .1, y1 - .01, o - .14, o + .045, "wood", (1.05, .96, .82)); continue          # бой өлшеген сызықтардың тақтайы
                        if yaw == 0 and y0 > .3: break          # қақпақтың артында тас керек емес
                        y = y0; j = 0
                        while y < y1 - .10: h = min(r.uniform(.17, .30), y1 - y); w_ = r.uniform(.30, .42) if j % 2 else r.uniform(.15, .22); k.block(min(q, q + e * w_), max(q, q + e * w_), y + .012, y + h - .012, o - .06, o + r.uniform(.022, .050), "rock", TS(), .028, int(r.integers(1e6))); y += h; j += 1
                    if y0 > .3: k.block(a - .16, b + .16, y0 - .13, y0 + .005, o - .10, o + .09, "rock", TS(), .025, 5)          # терезенің асты
    wall(W, D, 0, [(-.55, .55, .0, 1.95), (1.7, 2.7, .85, 1.7)]); wall(W, D, 180, [(-1.2, -.2, .9, 1.65)]); wall(D, W, 90, [(-.5, .5, .85, 1.65)]); wall(D, W, 270, [])
    for sx in (-1, 1):                      # бұрыштың тастары: бірі ұзын, бірі қысқа
        for sz in (-1, 1):
            y = -.5; j = 0
            while y < H - .12: h = r.uniform(.22, .34); a, b = (.52, .27) if j % 2 else (.27, .52); a, b = a * r.uniform(.85, 1.15), b * r.uniform(.85, 1.15); o = r.uniform(.025, .055); X_, Z_ = sorted((sx * (W + o), sx * (W - a))), sorted((sz * (D + o), sz * (D - b))); k.block(*X_, y + .012, min(y + h, H) - .012, *Z_, "rock", TS(), .034, int(r.integers(1e6))); y += h; j += 1
    with k.detail():                        # қабырғаның түбі мен бетінен шығып тұрған бірен-саран тас
        for L, o, yaw in ((W, D, 0), (W, D, 180), (D, W, 90), (D, W, 270)):
            with k.at(yaw=yaw):
                x = -L + .3
                while x < L - .3: w_ = r.uniform(.28, .62); (None if yaw == 0 and abs(x + w_ / 2) < 1.0 else k.block(x, x + w_ - .03, -.4, r.uniform(.08, .24), o - .1, o + r.uniform(.05, .13), "rock", TS(), .045, int(r.integers(1e6)))); x += w_
    k.poly([(-W, .02, -D), (W, .02, -D), (W, .02, D), (-W, .02, D)], "wood", (.92, .84, .75), out=(0, 1, 0))
    for s in (-1, 1): k.poly([(s * W, H, D), (s * W, H, -D), (s * W, H + 2.5, 0)], "rubble", T, out=(s, 0, 0)); k.poly([(s * (W - th), H, D), (s * (W - th), H, -D), (s * (W - th), H + 2.5, 0)], "plaster", (.95, .92, .84), out=(-s, 0, 0))
    k.thatch(2 * W, 2 * D, 2.5, .62, .58, .34, H, (.78, .74, .68), seed=5); [k.beam((x, H - .02, -D + .1), (x, H - .02, D - .1), .16, .18, "wood", (.8, .7, .6)) for x in (-1.9, 0, 1.9)]
    with k.detail():                        # терезенің қақпағы
        for q, yaw in ((1.62, 158), (2.78, 22)):
            with k.at(q, .85, D + .05, yaw=yaw): k.box(0, .50, .0, .85, -.018, .018, "wood", (.86, .92, .86), skip=""); [k.box(.02, .48, y, y + .08, .018, .042, "wood", (.72, .76, .70), skip="n") for y in (.12, .64)]
    with k.at(-.50, 0, D - .08, yaw=-64):    # ашық тұрған есік, жақтауында бой өлшеген сызықтар
        k.box(0, 1.0, .05, 1.92, -.04, .04, "wood", (.95, .82, .66), skip=""); [k.box(.05, .95, y, y + .14, .04, .08, "wood", (.75, .64, .52), skip="") for y in (.35, 1.45)]
    for i, y in enumerate((.82, .93, 1.02, 1.13, 1.21, 1.32, 1.40)): k.box(.55, .67 + .02 * (i % 2), y, y + .014, D + .03, D + .050, "paint", (.16, .13, .11), skip="")          # баланың бойы
    for i in range(3): k.box(.51 + i * .012, .765 - i * .02, 1.60 + i * .034, 1.609 + i * .034, D + .03, D + .051, "paint", (.12, .10, .09), skip="")          # Ұландыкі: үш тырнақ ізі
    chimney(k, -W + .1, 0, -1, H + 3.7, .95, (1.0, .97, .92), .8, "rubble"); [k.box(-W + th, -W + 1.0, 0, 1.0, *sorted((q * .44, q * .72)), "rubble", (.9, .86, .8)) for q in (-1, 1)]; k.box(-W + th, -W + 1.0, .74, 1.0, -.44, .44, "rubble", (.9, .86, .8), skip=""); k.block(-W + th, -W + 1.08, 1.0, 1.10, -.8, .8, "rock", (.95, .92, .85), .03, 8); k.block(-W + th, -W + 1.22, .0, .07, -.62, .62, "rock", (.62, .58, .54), .02, 9)
    k.poly([(-W + th + .012, 0, -.44), (-W + th + .012, 0, .44), (-W + th + .012, .74, .44), (-W + th + .012, .74, -.44)], "plaster", (.16, .14, .13), out=(1, 0, 0)); [k.tube([(-W + .60 + i * .10, .12 + (i % 2) * .07, -.26 + i * .03), (-W + .72 - i * .06, .12 + (i % 2) * .07, .27 - i * .02)], .045, 6, "log", (.42, .36, .32)) for i in range(3)]; [k.lump and k.box(-W + .54 + r.uniform(0, .26), -W + .58 + r.uniform(0, .26) + .04, .07, .10, z, z + .05, "glow", (1., .36, .08)) for z in np.linspace(-.24, .20, 7)]; k.fire(-W + .66, .14, 0, .30)
    k.lamps.append((-1.8, 1.0, 0, 1., .55, .25, 1.6))
    k.box(1.3, 3.1, .45, .55, -2.2, -1.3, "wood", (.95, .82, .66), skip=""); [k.box(x - .05, x + .05, 0, .45, z - .05, z + .05, "wood") for x in (1.4, 3.0) for z in (-2.1, -1.4)]; k.sheet(lambda u, v: (1.35 + u * 1.7, .58 + .07 * math.sin(math.pi * v), -2.15 + v * .82), 4, 4, "fur", (1.15, 1.1, 1.0), out=(0, 1, 0)); k.box(.9, 1.9, .72, .78, .5, 1.2, "wood", (.95, .82, .66), skip=""); [k.box(x - .04, x + .04, 0, .72, z - .04, z + .04, "wood") for x in (1.0, 1.8) for z in (.6, 1.1)]; k.lathe([(.07, .78), (.10, .84), (.09, .90)], 9, "wood", (1.1, .9, .7)); k.box(2.3, 2.75, 0, .42, .6, 1.0, "wood")
    for i in range(7):                      # тас жол
        x = -.72 + r.uniform(-.1, .1); c = r.uniform(-.15, .25)
        for a, b in ((x, c - .02), (c + .02, .74 + r.uniform(-.1, .1))): k.block(a, b, -.3, -.02 - i * .03 + r.uniform(-.012, .012), D + .12 + i * .72 + r.uniform(-.04, .04), D + .74 + i * .72 + r.uniform(-.05, .03), "rock", TS(), .045, int(r.integers(1e6)), .8)
    [k.tube([(W + .7 + r.uniform(-.05, .05), .16 + (i // 5) * .29, -1.6 + (i % 5) * .32), (W + 1.75, .16 + (i // 5) * .29, -1.6 + (i % 5) * .32)], .145, 7, "bark", (1.1, 1., .9)) for i in range(15)]; k.beam((W + 1.0, 0, .5), (W + .5, 1.6, .55), .05, .05, "wood"); k.box(-2.9, -1.3, .35, .45, D + .35, D + .8, "wood", (.95, .85, .72), skip=""); [k.box(x - .07, x + .07, -.2, .35, D + .4, D + .75, "wood") for x in (-2.7, -1.5)]; [_rock(k, x, .0, z, .28, i, "rock", (1, 1, .95), (1, .7, 1)) for i, (x, z) in enumerate(((W + .3, D + .3), (-W - .3, D + .2), (W + .3, -D - .3), (-W - .4, -D)))]; k.lamp(.9, 1.7, D + .5, e=.6); return k
@part
def drywall():                              # қойшының тас қоршауы, 4 м
    k = Kit(201); r = k.r
    for i in range(34): l = i // 12; _rock(k, -2 + (i % 12) * .35 + r.uniform(-.06, .06), .12 + l * .27, r.uniform(-.10, .10), r.uniform(.17, .27), i, "rock", np.array((1, .98, .93)) * r.uniform(.8, 1.1), (1.25, .75, 1.0), n=7, cut=5)
    return k
@part
def trough(): k = Kit(202); k.box(-1.1, 1.1, .1, .55, -.35, .35, "wood", skip="t"); k.box(-1.0, 1.0, .42, .43, -.27, .27, "win", (.02, .03, .04)); [k.box(x - .08, x + .08, -.2, .2, -.4, .4, "wood") for x in (-.8, .8)]; return k
@part
def oldboat(): k = Kit(203); (k.at(0, 0, 0, roll=9).__enter__(), hull(k, 4.4, 1.5, .55, .18, (.95, .85, .72), .2, 10)); return k
# ------------------------------------------------ аңшылар: кеме қаңқасы, шатыр, ту
def wreck(i):
    k = Kit(204 + i); r = np.random.default_rng(i + 90); L, B, H = [(30, 8.6, 6.2), (21, 6, 4.4)][i]; tn = (.62, .56, .50); P = [(0, -.4 + 2.6 * max(0, abs(u - .5) * 2 - .75) ** 1.5 * H, (u - .5) * L) for u in np.linspace(0, 1, 13)]; k.tube(P, .36, 7, "bark", tn); wd = lambda t: B / 2 * (1 - max(0, (t - .6) / .4) ** 2) * (1 - .35 * max(0, (.3 - t) / .3))
    for j, t in enumerate(np.linspace(.07, .93, 15 if i == 0 else 11)):
        for s in (-1, 1):
            c = r.uniform(.45, 1.0) if r.random() < .5 else 1.; a = np.linspace(0, 1, 8) * c; k.tube([(s * wd(t) * math.sin(g * 1.62) ** .8 if g else 0, -.4 + H * (1 - math.cos(g * 1.5)) * 1.02, (t - .5) * L) for g in a], [.23 - .10 * g for g in a], 6, "bark", np.array(tn) * r.uniform(.8, 1.15))
    for s in (-1, 1):
        for q in range(8):
            t0 = r.uniform(.05, .7); t1 = min(.95, t0 + r.uniform(.12, .4)); g = .25 + q * .095; f = lambda t: V(s * wd(t) * math.sin(g * 1.62) ** .8 * 1.04, -.4 + H * (1 - math.cos(g * 1.5)) * 1.02, (t - .5) * L); w = .62
            for a, b in zip(np.linspace(t0, t1, 5)[:-1], np.linspace(t0, t1, 5)[1:]): p0, p1 = f(a), f(b); d = V(s * .25, .9, 0) * w / 2; k.poly([p0 - d, p1 - d, p1 + d, p0 + d], "wood", np.array(tn) * r.uniform(.75, 1.2), out=(s, 0, 0)); k.poly([p0 - d, p1 - d, p1 + d, p0 + d], "wood", np.array(tn) * .7, out=(-s, 0, 0))
    k.tube([(0, 0, L * .1), (.8, 6.5, L * .12), (1.9, 9.5, L * .15)], [.34, .28, .24], 8, "wood", tn); k.tube([(1.9, .2, L * .3), (9, .5, L * .2), (16, .3, L * .16)], [.24, .2, .08], 7, "wood", tn); k.sheet(lambda u, v: (1.6 + .8 * u + v * 1.2, 9.0 - v * 4.8 * (1 - .4 * u), L * .15 + u * 2.6 + .3 * math.sin(v * 7)), 6, 7, "sail", (.72, .68, .6), lambda u, v: u * .8, two=True); return k
variants("wreck", wreck, 2)
def tent(i):
    k = Kit(206 + i); r = np.random.default_rng(i)
    if i == 0:                               # үшкір солдат шатыры
        for s in (-1, 1): k.sheet(lambda u, v: (s * v * 1.7, 2.4 - v * 2.35 - .16 * math.sin(math.pi * v) * math.sin(math.pi * u), (u - .5) * 4.2), 6, 6, "sail", (.92, .86, .74), lambda u, v: .03 * math.sin(math.pi * v), two=True)
        k.poly([(-1.7, .05, -2.1), (1.7, .05, -2.1), (0, 2.4, -2.1)], "sail", (.85, .8, .7), out=(0, 0, -1)); [k.poly([(0, 2.4, 2.1), (s * 1.7, .05, 2.1), (s * .55, .05, 2.35)], "sail", (.85, .8, .7), out=(0, 0, 1)) for s in (-1, 1)]; k.beam((0, 2.4, -2.4), (0, 2.45, 2.4), .08, .08, "wood"); [k.beam((0, 0, z), (0, 2.5, z), .09, .09, "wood") for z in (-2.1, 2.1)]; [k.beam((s * 1.7, .06, z), (s * 2.4, -.1, z), .03, .03, "cloth") for s in (-1, 1) for z in (-2, 0, 2)]
    else:                                   # қолбасшы шатыры: түсі халқына қарай
        R_, h, H = [(3.4, 2.3, 4.6), (5.4, 2.9, 6.8)][i - 1]; n = 16; st = lambda j: (1.0, 1.0, 1.0) if j % 2 else (1.75, 1.7, 1.6)
        for j in range(n):
            a0, a1 = j / n * 2 * np.pi, (j + 1) / n * 2 * np.pi; p = lambda a, q, y: V(math.sin(a) * q, y, math.cos(a) * q); lay = "sail"
            if j not in (0, n - 1): k.sheet(lambda u, v: p(a0 + (a1 - a0) * u, R_ * (1 - .05 * v), .02 + v * h), 2, 2, lay, np.array(st(j)) * .55, two=True)
            k.sheet(lambda u, v: p(a0 + (a1 - a0) * u, (R_ + .3) * (1 - v) ** 1.0 + .02, h - .12 + (H - h) * v ** 1.35), 2, 6, lay, np.array(st(j)) * .55, two=True); k.sheet(lambda u, v: p(a0 + (a1 - a0) * u, R_ + .31, h - .12 - v * .42 * (1 - .5 * abs(u - .5) * 2)), 4, 1, lay, np.array(st(j + 1)) * .55, lambda u, v: v * .15, two=True)
        k.beam((0, 0, 0), (0, H + 1.6, 0), .14, .14, "wood"); k.lathe([(0, H + 1.5), (.18, H + 1.7), (0, H + 1.95)], 8, "gold"); k.sheet(lambda u, v: (u * 2.6, H + 1.45 - v * .9 * (1 - u * .8), .15 * math.sin(u * 6)), 6, 2, "sail", (.7, .7, .7), lambda u, v: u, two=True); [k.beam((math.sin(a) * R_, h, math.cos(a) * R_), (math.sin(a) * (R_ + 2), -.1, math.cos(a) * (R_ + 2)), .04, .04, "cloth") for a in np.arange(8) / 8 * 6.283]; k.lamps.append((0, 1.8, R_ + .8, 1., .62, .3, .9))
    return k
variants("tent", tent, 3)
@part
def flag14():                               # он бір тудың бірі: түсін орналастырғанда береміз
    k = Kit(209); k.tube([(0, -1, 0), (.05, 8, 0), (0, 16, 0)], [.19, .15, .07], 7, "wood", (.95, .85, .7)); k.beam((-.1, 15.2, 0), (3.6, 15.3, 0), .10, .10, "wood"); k.sheet(lambda u, v: (.15 + u * 3.3, 15.15 - v * 8.6 * (1 - .16 * abs(math.sin(u * math.pi * 1.5)) * (v > .97)), .2 * math.sin(v * 7 + u * 3) * v), 6, 14, "sail", (1, 1, 1), lambda u, v: v * .9, two=True); k.lathe([(0, 15.9), (.25, 16.2), (0, 16.8)], 8, "gold"); [_rock(k, math.cos(a) * .7, 0, math.sin(a) * .7, .42, i, "rock", (1, 1, 1), (1, .8, 1)) for i, a in enumerate(np.arange(6))]; return k
# ------------------------------------------------ Ұланның үңгірі
@part
def ungir():
    k = Kit(210); r = k.r; Z = lambda P: P - V(0, 0, 0)
    def out_(P): return smin(smin(ell(P, V(0, 2, -16), (37, 27, 33)), ell(P, V(-22, 0, 4), (17, 15, 17)), 9), ell(P, V(23, -1, 2), (18, 19, 18)), 9)
    def hole(P): return smin(smin(ell(P, V(0, 5, -17), (18, 13.5, 20)), rcone(P, V(0, 4.5, -4), V(1.5, 4.0, 34), 8.2, 10.5, (1.05, .95)), 6), rcone(P, V(5, 10, -22), V(10, 44, -30), 3.6, 5.4), 4)
    def fn(P): n = fbm3(P, .055, 4, 60) * 7.0; st = np.sin(P[..., 1] * .85 + fbm3(P, .03, 2, 80) * 5) * .7; f = out_(P) + n + st * .8; return np.maximum(f, -(hole(P) + n * .33 + st * .35))
    v, n, t = carve(fn, (-46, -7, -56), (46, 34, 30), 1.05, 17000); k.mesh(v, n, t, "rock", (.78, .80, .84))
    with k.at(0, 0, -19): nest_(k, 6.2, 1.7, 90, 3); [eggs(k, s * 1.15, .75, .2 * s, yaw=30 * s) for s in (-1, 1)]
    for i in range(16): a = r.uniform(0, 6.28); _rock(k, math.cos(a) * r.uniform(9, 14), -.2, -17 + math.sin(a) * r.uniform(8, 13), r.uniform(.4, 1.5), i, "rock", (.75, .77, .8), (1.1, .8, 1))
    for i in range(12): x, z = r.uniform(-11, 11), r.uniform(-30, -8); y = 15 - (abs(x) / 11) ** 2 * 6 - ((z + 17) / 17) ** 2 * 4; l = r.uniform(1, 3.4); k.tube([(x, y + 3, z), (x, y - l * .4, z), (x, y - l, z)], [.7, .3, .02], 7, "rock", (.75, .77, .8))
    k.lamps += [(5, 13, -22, .75, .85, 1., 4.), (0, 2.5, -17, 1., .72, .42, 2.0)]; return k
def eggs(k, x, y, z, yaw=0, tint=(.62, .46, .40)):
    with k.at(x, y, z, yaw=yaw, roll=14): k.lathe([(math.sin(a) * .62 * (1 - .12 * math.cos(a)), .85 - math.cos(a) * .86) for a in np.linspace(0, np.pi, 14)], 20, "scales", tint)
def nest_(k, R_, h, n, seed, tint=(.72, .62, .52), lay="bark"):
    r = np.random.default_rng(seed)
    for i in range(n):
        a = r.uniform(0, 6.283); q = r.uniform(.78, 1.12); y = r.uniform(.0, 1.) * h; l = R_ * r.uniform(.30, .6); d = R_ * q * (.86 + .16 * y / h); tl = r.uniform(-.18, .22); p = lambda g: V(math.cos(a + g) * d * (1 + abs(g) * .10), y + g * tl * R_ * .6, math.sin(a + g) * d * (1 + abs(g) * .10)); g = l / R_; k.tube([p(-g), p(-g * .4), p(g * .4), p(g)], np.array([.3, 1, .9, .15]) * R_ * r.uniform(.013, .034), 5, lay, np.array(tint) * r.uniform(.7, 1.25))
    k.lathe([(R_ * .98, .0), (R_ * .9, h * .72), (R_ * .62, h * .34), (0, h * .22)], 18, "thatch", np.array(tint) * 1.05, cap=False)
def redn(i):
    k = Kit(212 + i); r = np.random.default_rng(i + 5); R_ = [6.5, 4.6][i]; nest_(k, R_, 2.2, 110, 7 + i, (.74, .50, .38)); [k.tube([(math.cos(a) * R_ * .9, 1.6, math.sin(a) * R_ * .9), (math.cos(a) * R_ * 1.25, 2.6, math.sin(a) * R_ * 1.25), (math.cos(a) * R_ * 1.4, 4.2, math.sin(a) * R_ * 1.4)], [.18, .12, .02], 6, "bone") for a in r.uniform(0, 6.28, 9)]
    for _ in range(14): a, d = r.uniform(0, 6.28), r.uniform(.2, 1.25) * R_; k.lathe; (k.at(math.cos(a) * d, .9 if d < R_ * .6 else 1.6 if d < R_ * 1.05 else .1, math.sin(a) * d, yaw=r.uniform(0, 360), pitch=r.uniform(0, 60)).__enter__(), k.lathe([(.28, 0), (.34, .16), (.30, .36), (0, .5)], 9, "metal" if r.random() < .7 else "gold", (1.5, 1.45, 1.4)), k.__setattr__("M", np.eye(4)))
    [eggs(k, x, .7, z, yaw=x * 40, tint=(.85, .55, .42)) for x, z in [(-.8, .3), (.7, .5), (.1, -.8)][:3 - i]]; return k
variants("redn", redn, 2)
@part
def goldn():                                # Алтын құстың ұясы
    k = Kit(214); r = k.r
    def fn(P): R_ = np.hypot(P[..., 0], P[..., 2]); return (R_ - 15 - np.clip(26 - P[..., 1], 0, None) * .34 + fbm3(P, .06, 4, 33) * 6 + np.sin(P[..., 1] * .5) * .7) * .8 + np.clip(P[..., 1] - 27, 0, None) * 2
    v, n, t = carve(fn, (-34, -8, -34), (34, 30, 34), 1.15, 9000); k.mesh(v, n, t, "rock", (.86, .88, .80))
    with k.at(0, 26.5, 0): nest_(k, 17, 4.6, 170, 12, (.82, .70, .52)); [eggs(k, x, 1.6, z, yaw=20, tint=(1.6, 1.15, .45)) for x, z in ()]
    for i in range(15): a, d = r.uniform(0, 6.28), r.uniform(3, 21); (k.at(math.cos(a) * d, 28.4 if d < 13 else 31.5, math.sin(a) * d, yaw=r.uniform(0, 360), pitch=r.uniform(-24, 24), roll=r.uniform(-30, 30)).__enter__(), quill(k, r.uniform(3.5, 7.5), .8, (1, 1, 1), "gold"), k.__setattr__("M", np.eye(4)))
    k.lamps.append((0, 34, 0, 1., .82, .45, 4.)); return k
def quill(k, L, w, tint, lay="paint", bow=.10, n=16, wave=0.):
    """Бір қауырсын: z бойымен 0..L."""
    f = lambda t: w * (math.sin(math.pi * min(t * .86 + .10, 1)) ** .7) * (t > .07); c = lambda t: V(0, L * bow * math.sin(math.pi * t), t * L); k.tube([c(t) for t in np.linspace(0, 1, n + 1)], [max(.02 * w, .055 * w * (1 - t * .85)) for t in np.linspace(0, 1, n + 1)], 6, lay, np.array(tint) * .85)
    for s in (-1, 1): k.sheet(lambda u, v: c(u) + V(s * v * f(u) * (1 - .10 * (math.sin(u * 61) > .72)), -v * v * f(u) * .16 + .012 * w * math.sin(u * 160 + v * 9), v * f(u) * .55), n * 2, 3, lay, tint, (lambda u, v: v * wave) if wave else None, two=True)
@part
def qauyr():                                # Қауырсын көпір: екі жартастың арасында бір қауырсын, 96 м
    k = Kit(215); r = k.r
    for s in (-1, 1):
        def fn(P): R_ = np.hypot(P[..., 0], P[..., 2]); return (R_ - 8.5 - np.clip(30 - P[..., 1], 0, None) * .30 + fbm3(P + s * 31, .09, 4, 44 + s) * 4.5 + np.sin(P[..., 1] * .7) * .5) * .8 + np.clip(P[..., 1] - 31, 0, None) * 2
        v, n, t = carve(fn, (-25, -8, -25), (25, 34, 25), 1.0, 5000); 
        with k.at(0, 0, s * 50): k.mesh(v, n, t, "rock", (.88, .90, .84)); [_rock(k, r.uniform(-6, 6), 31, s * r.uniform(0, 6), r.uniform(.6, 1.4), i, "rock", (.9, .92, .86)) for i in range(5)]
    with k.at(0, 30.6, -48): quill(k, 100, 5.2, (.92, .90, .86), "paint", .055, 34, .05)
    [k.beam((s * .6, 31 + 5.4 * math.sin(math.pi * (z + 48) / 100) + .1, z), (s * 2.4, 31.5 + 5.4 * math.sin(math.pi * (z + 48) / 100), z + 1.4), .05, .08, "gold", ends=False) for s in (-1, 1) for z in np.arange(-44, 46, 3.)]; return k
def column(i):
    """Грифон құзының тас бағанасы: радиусы 1, биіктігі 1. Орналастырғанда созамыз."""
    k = Kit(216 + i); q = 40 * i; n, m = 34, 44; yy = np.concatenate([np.linspace(-.25, .97, n - 4), [.985, .995, 1.0, 1.0, 1.0]])
    P2 = lambda u, v: A.perlin(np.array([u]), np.array([v]), 500 + i)[0]
    def f(u, v):
        j = int(round(u * n)); y = yy[j]; a = v * 2 * np.pi; c, s = math.cos(a), math.sin(a); g = P2(c * 1.1 + 20 + q, s * 1.1 + y * 1.2 + 30) * .42 + P2(c * 2.6 + 50 + q, s * 2.6 + y * 3.4 + 10) * .20 + P2(c * 6 + 80 + q, s * 6 + y * 8 + 60) * .09; led = .055 * math.sin(y * 38 + P2(c + q, s + 7) * 5) * (1 - .3 * abs(math.sin(y * 9 + i))); R_ = .80 + .42 * max(0, .32 - y) ** 1.1 * 1.6 + g + led + .10 * ss(.62, .95, y) - .05 * ss(.95, 1, y)
        if j >= n - 3: R_ *= [.72, .38, .0][j - (n - 3) if j - (n - 3) < 3 else 2]
        return (c * R_, y + (.012 * P2(c * 3 + q, s * 3) if j < n - 1 else 0), -s * R_)
    yy = np.concatenate([yy, [1.0]])[:n + 1]; k.sheet(f, n, m, "rock", out="r"); return k
variants("col", column, 4)
@part
def echo():                                 # Жаңғырық қақпасы: табиғи тас доға
    k = Kit(222)
    def fn(P): q = P / 34.; f = np.minimum(smin(rcone(q, V(-1.15, -.3, 0), V(-.98, .75, 0), .42, .27), rcone(q, V(-.98, .75, 0), V(-.25, 1.55, 0), .27, .25), .25), smin(rcone(q, V(1.2, -.3, .1), V(.95, .85, 0), .50, .30), rcone(q, V(.95, .85, 0), V(-.25, 1.55, 0), .30, .25), .25)); return (f * 34 + fbm3(P, .035, 5, 91) * 6.5 + np.sin(P[..., 1] * .42 + fbm3(P, .02, 2, 95) * 6) * 1.1) * .85
    v, n, t = carve(fn, (-66, -10, -28), (66, 72, 28), 1.5, 14000); k.mesh(v, n, t, "rock", (1.25, .86, .62)); return k
@part
def adal():                                 # Адал жартас: құзға шығып тұрған тіл тас
    k = Kit(223); r = k.r
    def fn(P): q = P; f = smin(ell(q, V(0, 0, -8), (12, 15, 11)), rcone(q, V(0, 13, -8), V(0, 16.5, 17), 3.6, 1.2, (1.5, .62)), 4); return (f + fbm3(P, .10, 4, 21) * 2.0 + np.sin(P[..., 1] * 1.3) * .22) * .85
    v, n, t = carve(fn, (-17, -4, -24), (17, 21, 23), .62, 9000); k.mesh(v, n, t, "rock", (1.06, 1.0, .90)); [k.box(-.9 + i * .42, -.86 + i * .42, 17.4, 17.41, 6, 6.8, "paint", (.2, .18, .16)) for i in range(5)]; return k
# ------------------------------------------------ Арғы: айдаһарлардың бос қаласы
AT = (.74, .76, .82)
@part
def pylon():
    k = Kit(230); [k.taper(w0, d0, w1, d1, y0, y1, "wall" if j % 2 else "rock", np.array(AT) * (1.1 if j % 2 else .95)) for j, (w0, d0, w1, d1, y0, y1) in enumerate(((15, 13, 13.4, 11.4, -8, 9), (12.2, 10.2, 11.2, 9.2, 9, 24), (11.8, 9.8, 10.6, 8.6, 24, 26.5), (9.8, 7.8, 8.4, 6.6, 26.5, 41)))]; [k.tube([(s * 3, 39, 0), (s * 5.8, 46, 1), (s * 6.4, 53, 3), (s * 5.2, 59, 6)], [2.0, 1.5, .9, .05], 9, "rock", np.array(AT) * .9) for s in (-1, 1)]
    for y in (14, 18, 22, 31, 35): [k.poly([(x, y, 4.98 - (y - 9) * .035 + .16), (x + 2.2, y, 4.98 - (y - 9) * .035 + .16), (x + 1.4, y + 2.2, 4.9 - (y - 9) * .035 + .10), (x + .6, y + 2.2, 4.9 - (y - 9) * .035 + .10)], "gold", (.55, .52, .5), out=(0, 0, 1)) for x in (-3.6, -1.1, 1.4)] if y < 25 else None
    return k
@part
def bigdoor():                              # отыз метрлік есік: баспалдақ жоқ
    k = Kit(231); r = k.r; T = AT; W_, H = 11, 32; a = [(math.cos(t) * W_, H - 11 + math.sin(t) * 11 * 1.25) for t in np.linspace(0, np.pi, 17)]; p = [(W_, -4)] + a + [(-W_, -4)]; top = lambda x: 46 - abs(x) * .28
    for z in (7, -7):
        for (x0, y0), (x1, y1) in zip(p[:-1], p[1:]):
            if x0 == x1: X = np.sign(x0) * 26; k.poly([(x0, y0, z), (x1, y1, z), (X, min(y1, 60), z), (X, y0, z)], "wall", T, out=(0, 0, z)); continue
            k.poly([(x0, y0, z), (x1, y1, z), (x1, top(x1), z), (x0, top(x0), z)], "wall", T, out=(0, 0, z))
        for s in (-1, 1): k.poly([(s * W_, H - 11, z), (s * 26, H - 11, z), (s * 26, 30, z), (s * W_, top(W_), z)], "wall", T, out=(0, 0, z))
        [k.beam((x0 * 1.09, y0 * 1.015, z * 1.02), (x1 * 1.09, y1 * 1.015, z * 1.02), 2.2, 2.0, "rock", np.array(T) * .8, ends=False) for (x0, y0), (x1, y1) in zip(p[:-1], p[1:])]
    for (x0, y0), (x1, y1) in zip(p[:-1], p[1:]): k.poly([(x0, y0, 7), (x1, y1, 7), (x1, y1, -7), (x0, y0, -7)], "wall", np.array(T) * .7, out=(-(x0 + x1), 24 - (y0 + y1) / 2 if y0 > 20 else 0, 0))
    for s in (-1, 1): k.poly([(s * 26, -4, 7), (s * 26, -4, -7), (s * 26, 30, -7), (s * 26, 30, 7)], "wall", T, out=(s, 0, 0)); k.poly([(s * 26, 30, 7), (s * 26, 30, -7), (s * W_, top(W_), -7), (s * W_, top(W_), 7)], "wall", np.array(T) * .9, out=(s, 2, 0)); k.tube([(s * 25, 26, 0), (s * 32, 38, 2), (s * 33, 50, 5), (s * 27, 60, 9)], [3.4, 2.6, 1.5, .1], 10, "rock", np.array(T) * .85); [k.beam((s * (13 + j * 2.6), 4, 7.1), (s * (14 + j * 2.6), 17 - j, 7.05), .45, .2, "paint", (.12, .12, .14), ends=False) for j in range(4)]
    for (x0, y0), (x1, y1) in zip(a[:-1], a[1:]): k.poly([(x0, top(x0), 7), (x1, top(x1), 7), (x1, top(x1), -7), (x0, top(x0), -7)], "wall", np.array(T) * .9, out=(0, 1, 0))
    return k
@part
def drhall():                               # қабырғасы тырнақ сияқты иілген ашық сарай
    k = Kit(232); r = k.r
    for j in range(7):
        z = -36 + j * 12; q = 1 - .10 * abs(j - 3)
        for s in (-1, 1):
            br = j in (1, 5) and s > 0; u = np.linspace(0, .55 if br else 1, 11); k.tube([(s * 24 * q * (1 - t ** 2.2) ** .62 + s * .6, -4 + 42 * q * math.sin(t * math.pi / 2), z + 3 * math.sin(t * 2.6)) for t in u], [3.0 * (1 - .82 * t) + .15 for t in u], 9, "rock", np.array(AT) * .95)
        if j < 6: [k.box(min(s * 21, s * 25), max(s * 21, s * 25), -4, 8 + r.uniform(-3, 4), z + 2.5, z + 9.5, "wall", np.array(AT) * r.uniform(.85, 1.1)) for s in (-1, 1)]
    k.taper(54, 96, 50, 92, -6, .5, "wall", np.array(AT) * .85); [_rock(k, r.uniform(-19, 19), .7, r.uniform(-40, 40), r.uniform(1, 3.4), i, "wall", AT, (1, .8, 1.2), True, 8) for i in range(14)]; return k
@part
def perch(): k = Kit(233); k.lathe([(11, -8), (7.6, 2), (5.4, 14), (5.0, 26), (7.5, 32), (13.5, 36), (14, 38), (12.8, 38.6), (0, 38.0)], 22, "rock", np.array(AT) * 1.0, cap=False); [k.tube([(math.sin(a) * 12, 37, math.cos(a) * 12), (math.sin(a) * 15.5, 41, math.cos(a) * 15.5), (math.sin(a) * 14.6, 46, math.cos(a) * 14.6)], [1.5, 1.0, .05], 8, "rock", np.array(AT) * .85) for a in np.arange(5) / 5 * 6.283 + .4]; return k
@part
def hearth(): k = Kit(234); r = k.r; k.lathe([(19, -2), (18, 1.4), (14.5, 1.8), (13, .4), (0, .1)], 34, "rock", np.array(AT) * .9, cap=False); [_rock(k, math.cos(a) * d, .6, math.sin(a) * d, r.uniform(.6, 1.7), i, "lava" if i % 3 else "rock", (.6, .55, .5), (1, .6, 1)) for i, (a, d) in enumerate(zip(r.uniform(0, 6.28, 34), r.uniform(0, 10, 34)))]; [k.fire(math.cos(a) * 4, .8, math.sin(a) * 4, 1.2) for a in (0, 2.1, 4.2)]; k.smoke(0, 3, 0, 2.2); [k.tube([(math.cos(a) * 21, -3, math.sin(a) * 21), (math.cos(a) * 25, 9, math.sin(a) * 25), (math.cos(a) * 22, 19, math.sin(a) * 22), (math.cos(a) * 15, 25, math.sin(a) * 15)], [2.3, 1.9, 1.2, .08], 9, "rock", np.array(AT) * .92) for a in np.arange(7) / 7 * 6.283]; return k
@part
def rubble(): k = Kit(235); r = k.r; [_rock(k, r.normal() * 7, r.uniform(-.4, .8), r.normal() * 7, r.uniform(.7, 3.2), i, "wall" if i % 2 else "rock", np.array(AT) * r.uniform(.85, 1.15), (1, .75, 1.25), i % 2 == 1, 8, yaw=r.uniform(0, 360)) for i in range(22)]; return k
@part
def hangn():                                # ілулі ұя: арқанның ұшы (0,0,0)
    k = Kit(236); r = k.r; k.tube([(0, 0, 0), (.2, -8, .1), (0, -15, 0)], .13, 5, "cloth", (.7, .6, .45)); [k.tube([(0, -14.6, 0), (math.cos(a) * 2.2, -17, math.sin(a) * 2.2), (math.cos(a) * 3.0, -19.6, math.sin(a) * 3.0)], .07, 4, "cloth", (.7, .6, .45)) for a in np.arange(8) / 8 * 6.283]
    with k.at(0, -21.6, 0): k.lathe([(0, -1.2), (1.9, -.7), (3.0, .5), (3.2, 1.6), (2.9, 2.1), (2.6, 1.6), (2.0, .4), (0, -.2)], 18, "thatch", (.95, .82, .6), cap=False); nest_(k, 3.1, 1.7, 60, 4, (.85, .72, .55)); [eggs(k, x, .1, z, tint=(1.3, 1.15, .95)) for x, z in ((-.6, .2), (.7, -.2))]
    return k
