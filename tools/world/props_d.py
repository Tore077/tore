"""Тылсым: қойшының үйі, лагерь, кеме қаңқасы, үңгір, айдаһар қаласы, ұялар, бағаналар."""
from props_c import *
from props_a import _rock
from bits import *
from scipy.spatial import cKDTree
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
def cliff(k, fn, lo, hi, st, n, tint, seed, s=1., **q):
    """Кесектелген жартас: жақыннан қалың торы, алыстан жеңілі. s: кесектің ірілігі (1: 6.6 метр)."""
    from crag import crag; f = lambda P: fn(P * s) / s; lo, hi = V(*lo) / s, V(*hi) / s
    v, g, t, o = crag(f, lo, hi, st / s, n, seed=seed, **q)
    with k.detail(): k.mesh(v * s, g, t, "rock", tint, sky=o)
    v, g, t, o = crag(f, lo, hi, st * 2.1 / s, n // 6, seed=seed, **q)
    with k.distant(): k.mesh(v * s, g, t, "rock", tint, sky=o)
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
def shingles(k, w, y, rise, half, tint, step=.19, wid=.25, th=.022, lay="log"):
    """Ағаш жаңқа шатыр: жотасы x бойымен, (y + rise) биіктікте, шеті z = ±half, y биіктікте. Әр қатары астыңғысының үстіне шығып тұрады."""
    r = k.r; L = math.hypot(half, rise); n = max(2, int(L / step))
    for z in (-1, 1):
        sd, nd = V(0, -rise, z * half) / L, V(0, half, z * rise) / L; top = V(0, y + rise, 0)
        for i in range(n):
            x = -w / 2 - r.uniform(0, wid * .5)
            while x < w / 2 - .02:
                e = min(x + wid * r.uniform(.72, 1.25), w / 2); a = max(x, -w / 2); q = L * (i + 1) / n + r.uniform(-.018, .018); c = V((a + e) / 2, 0, 0)
                if e - a > .05: stick(k, c + top + sd * max(q - step * 1.75, 0) + nd * .010, c + top + sd * q + nd * (.040 + r.uniform(0, .008)), e - a - .008, th, lay, T(tint, r.uniform(.70, 1.12)), .005, nd)
                x = e
        stick(k, top + V(-w / 2 - .03, .045, z * .055), top + V(w / 2 + .03, .045, z * .055), .17, .026, lay, T(tint, .82), .006, nd)
def bucket(k, r0=.125, r1=.158, h=.27, water=True):
    n = 12; P = [(r0, .0), (r1, h)]; a = np.arange(n + 1) / n * 2 * np.pi
    for i in range(n): t = T(OAK, k.r.uniform(.66, .98)); k.poly([(math.sin(b) * c, y, math.cos(b) * c) for b, c, y in ((a[i] + .02, r0, 0), (a[i + 1] - .02, r0, 0), (a[i + 1] - .02, r1, h), (a[i] + .02, r1, h))], "log", t, out=(math.sin(a[i] + .2), 0, math.cos(a[i] + .2)))
    k.lathe([(r1 - .003, h - .001), (r1 - .018, h), (r0 - .015, .03), (0, .03)], n, "log", T(OAK, .5), cap=False); [band(k, r0 + (r1 - r0) * q / h + .006, q - .012, q + .012, .008, n=n) for q in (.055, .205)]
    if water: k.lathe([(r0 + (r1 - r0) * .72 - .016, h * .72), (0, h * .72 + .001)], n, "win", (.02, .03, .04), cap=False)
    k.tube([(math.cos(b) * r1, h - .03 + math.sin(b) * .17, math.sin(b) * .05) for b in np.linspace(0, np.pi, 11)], .006, 5, "metal", IRON, cap=False); [dome(k, (s * r1, h - .035, 0), (s, 0, 0), .014) for s in (-1, 1)]
@part
def well():                                 # құдық: тас шеңбер, шығыр, арқан, шелек, жаңқа шатыр
    k = Kit(210); r = k.r; k.lathe([(1.05, -1), (1.0, .82), (.80, .82), (.74, .1), (0, .1)], 18, "rubble", (1.0, .98, .94), cap=False); k.lathe([(.755, -.02), (0, -.019)], 14, "win", (.02, .03, .04), cap=False)
    for i in range(12):                     # жиегі: жонылған тастар
        with k.at(yaw=i * 30 + 4): k.block(-.255, .255, .80, .95 + (i * 7 % 5) * .006, .76, 1.07, "rock", np.array((1.02, 1.0, .95)) * (.88 + (i * 5 % 7) * .035), .03, i)
    for s in (-1, 1):
        x = s * .92; stick(k, (x, .55, 0), (x, 3.02, 0), .150, .150, "log", T(OAK, .74), .014)
        with k.detail(): stick(k, (x, 2.40, -.78), (x, 2.40, .78), .10, .11, "log", T(OAK, .66), .010); [stick(k, (x, 1.98, z * .06), (x, 2.36, z * .50), .075, .075, "log", T(OAK, .70), .008) for z in (-1, 1)]; [stick(k, (x + s * .02, .93, z * .13), (x + s * .02, 1.16, z * .07), .07, .06, "log", T(OAK, .6), .008) for z in (-1, 1)]; [dome(k, (x + s * .076, y, 0), (s, 0, 0), .016) for y in (2.36, 2.46, 1.42)]
    with k.distant(): k.gable(2.5, 1.7, .68, .1, .1, .06, "wood", T(OAK, .72), "wood", (1, 1, 1), 2.34); k.beam((-.92, 1.42, 0), (.92, 1.42, 0), .18, .18, "wood")
    with k.detail():
        for z in (-1, 1): stick(k, (-1.22, 2.47, z * .70), (1.22, 2.47, z * .70), .075, .075, "log", T(OAK, .62), .008); [stick(k, (x, 3.02, z * .02), (x, 2.27, z * .97), .060, .075, "log", T(OAK, .60), .008) for x in (-1.12, 0, 1.12)]
        shingles(k, 2.62, 2.30, .78, .98, T(OAK, .70))
        k.tube([(-.86, 1.42, 0), (.86, 1.42, 0)], .098, 12, "log", T(OAK, .86)); [band_x(k, s * .80, .104) for s in (-1, 1)]; helix(k, [(-.34, 1.42, 0), (.0, 1.42, 0), (.26, 1.42, 0)], .0165, .112, "cloth", HEMP, .036, 6, 0, 14)
        rope(k, [(.26, 1.42, .125), (.262, 1.1, .127), (.27, .3, .13), (.27, .02, .13)], .017); k.tube([(.84, 1.42, 0), (1.16, 1.42, 0), (1.18, 1.40, 0), (1.18, 1.17, 0), (1.20, 1.15, 0), (1.40, 1.15, 0)], .014, 7, "metal", IRON); k.tube([(1.24, 1.15, 0), (1.40, 1.15, 0)], [.022, .026], 8, "log", OAK)
        with k.at(-.60, .955, .66, yaw=35): bucket(k)
    return k
def band_x(k, x, rr, w=.045):
    with k.at(x, 1.42, 0, roll=90): band(k, rr, -w / 2, w / 2, .008, n=12)
# ------------------------------------------------ ұстахана: 13 x 10 м тұғыр, алды ашық
def hammer(k, L=.42, s=1.): stick(k, (0, -L, 0), (0, .04, 0), .030 * s, .024 * s, "log", OAK, .006); k.block(-.075 * s, .075 * s, -.028 * s, .034 * s, -.030 * s, .030 * s, "metal", T(IRON, 1.05), .008, 1, 0.)
def tongs(k, L=.55): [k.tube([(e * .010, 0, 0), (e * .022, -L * .55, 0), (-e * .004, -L * .74, 0), (-e * .030, -L * .86, 0), (e * .002, -L, 0)], .0068, 5, "metal", T(IRON, .9)) for e in (-1, 1)]; dome(k, (0, -L * .73, .008), (0, 0, 1), .012)
def shoe(k, r=.062): k.tube([(math.cos(a) * r, math.sin(a) * r * 1.12, 0) for a in np.linspace(-1.05, math.pi + 1.05, 13)], .0105, 5, "metal", T(IRON, 1.15))
@part
def forge():
    k = Kit(44); r = k.r; S, G = np.array((.86, .83, .80)), (.93, .92, .90); st = lambda a=.84, b=1.10: S * r.uniform(a, b); hx, hz = 2.5, -2.25
    k.taper(12.8, 9.9, 12.3, 9.5, -3, .40, "wall", (.80, .78, .77))
    with k.distant(): k.box(-6.2, 6.2, .38, .52, -4.8, 4.8, "rock", S * .9); [k.box(x - .2, x + .2, .5, 4.5, z - .2, z + .2, "wood", T(OAK, .7)) for x in (-5.5, 0, 5.5) for z in (4.1,)]
    with k.detail():                        # тұғырдың жиегі мен еденінің тас тақталары
        for z in (-4.72, 4.72):
            x = -6.25
            while x < 6.2: w = min(r.uniform(.7, 1.35), 6.25 - x); k.block(x + .008, x + w - .008, .30, .535 + r.uniform(-.01, .012), z - .30, z + .30, "rock", st(), .035, int(r.integers(1e6))); x += w
        for x in (-6.0, 6.0):
            z = -4.42
            while z < 4.40: w = min(r.uniform(.7, 1.35), 4.42 - z); k.block(x - .27, x + .27, .30, .535 + r.uniform(-.01, .012), z + .008, z + w - .008, "rock", st(), .035, int(r.integers(1e6))); z += w
        z = -4.42
        while z < 4.40:
            d = min(r.uniform(.85, 1.25), 4.42 - z); d = 4.42 - z if 4.42 - z - d < .4 else d; x = -5.73
            while x < 5.70: w = min(r.uniform(.8, 1.6), 5.73 - x); w = 5.73 - x if 5.73 - x - w < .4 else w; k.block(x + .010, x + w - .010, .34, .505 + r.uniform(-.014, .012), z + .010, z + d - .010, "rock", st(.70, .94), .022, int(r.integers(1e6)), .6); x += w
            z += d
    for i in range(4): k.block(-3.35, -1.25, -1.2, .36 - i * .20, 5.0 + i * .34, 5.40 + i * .34, "rock", st(), .035, 90 + i)          # баспалдақ
    # артқы және сол жақ қабырға, діңгектер
    k.box(-5.9, 5.9, .4, 4.3, -4.55, -3.95, "rubble", G, skip="b"); k.box(-5.95, -5.40, .4, 2.0, -4.0, 1.2, "rubble", G, skip="b"); [k.block(-6.0, -5.34, 1.98, 2.12, -4.0 + i * .87, -3.14 + i * .87, "rock", st(), .03, 60 + i) for i in range(6)]
    for x in (-5.5, 0, 5.5):
        for z in ((4.1,) if x == 0 else (0.2, 4.1)):
            k.block(x - .36, x + .36, .45, 1.15, z - .36, z + .36, "rock", st(), .05, int(x * 7 + z * 3 + 90)); k.block(x - .30, x + .30, 1.15, 1.30, z - .30, z + .30, "rock", st(), .04, int(x * 5 + z + 80))
            with k.detail(): stick(k, (x, 1.28, z), (x, 4.45, z), .34, .34, "log", T(OAK, .70), .035); [stick(k, (x + s * .08, 3.45, z), (x + s * .98, 4.32, z), .17, .20, "log", T(OAK, .64), .02) for s in (-1, 1) if abs(x + s) < 6]; [stick(k, (x - .19, y, z + .19), (x + .19, y, z + .19), .07, .035, "metal", IRON, .006) for y in (1.55, 3.35)]
    with k.detail():
        for z in (-4.2, .2, 4.1): stick(k, (-6.35, 4.58, z), (6.35, 4.58, z), .28, .30, "log", T(OAK, .66), .03)
        for x in (-5.5, -2.75, 0, 5.5): stick(k, (x, 4.82, -4.9), (x, 4.82, 4.9), .22, .24, "log", T(OAK, .60), .025)
        for x in np.arange(-6.1, 6.2, 1.22):
            if abs(x - hx) > .75: [stick(k, (x, 7.95, s * .05), (x, 4.45, s * 5.30), .13, .17, "log", T(OAK, .58), .016, (0, 1, 0)) for s in (-1, 1)]
        for x in (-5.5, 0, 5.5): stick(k, (x, 4.9, 0), (x, 7.9, 0), .20, .20, "log", T(OAK, .62), .02); [stick(k, (x, 5.05, s * .1), (x, 6.35, s * 2.1), .15, .15, "log", T(OAK, .58), .016) for s in (-1, 1)]
    k.gable(12.9, 10.2, 3.42, .22, .42, .17, "roof", (.50, .50, .54), "wood", T(OAK, .56), 4.72)
    with k.detail(): [k.block(x, x + .60, 8.20, 8.40, -.20, .20, "rock", st(.55, .72), .03, i) for i, x in enumerate(np.arange(-6.6, 6.4, .62))]
    # ошақ: тас үстел, шоғы, қалпағы, мұржасы
    with k.at(hx, 0, hz):
        k.box(-1.55, 1.55, .4, 1.30, -1.75, 1.05, "wall", (.86, .80, .76), skip="b"); k.box(-1.55, 1.55, 1.30, 3.05, -1.75, -.95, "wall", (.70, .64, .61), skip="b"); [k.box(min(s * 1.18, s * 1.55), max(s * 1.18, s * 1.55), 1.30, 2.62, -.95, -.10, "wall", (.80, .74, .70), skip="b") for s in (-1, 1)]
        with k.detail():
            for a, b, c, d in ((-1.66, 1.66, .74, 1.16), (-1.66, -1.24, -.95, .74), (1.24, 1.66, -.95, .74)):
                n = 5 if b - a > 1 else 3
                for i in range(n): (k.block(a + (b - a) * i / n + .006, a + (b - a) * (i + 1) / n - .006, 1.26, 1.45, c, d, "rock", st(.8, 1.05), .03, i + 7) if n == 5 else k.block(a, b, 1.26, 1.45, c + (d - c) * i / n + .006, c + (d - c) * (i + 1) / n - .006, "rock", st(.8, 1.05), .03, i + 17))
            for i in range(9):              # күл шығаратын ауыздың доғасы
                a = math.pi * (i + .5) / 9
                with k.at(math.cos(a) * .44, .74 + math.sin(a) * .30, 1.02, roll=math.degrees(a) - 90): k.block(-.085, .085, -.10, .10, 0, .10, "rock", st(.8, 1.0), .014, i)
            for i in range(46):             # шоқ пен көмір
                x, z, hot = r.uniform(-1.12, 1.12), r.uniform(-.85, .66), r.uniform() < .62
                with k.at(x, 1.36 + r.uniform(0, .05) + .10 * max(0, 1 - math.hypot(x / .9, z / .7)), z): k.lump(r.uniform(.055, .115), "lava" if hot else "bark", (1, 1, 1) if hot else (.34, .30, .30), i, .25, 6)
        k.poly([(-1.24, 1.36, .74), (1.24, 1.36, .74), (1.24, 1.36, -.95), (-1.24, 1.36, -.95)], "glow", (.85, .24, .05), out=(0, 1, 0)); k.poly([(-.36, .42, 1.055), (.36, .42, 1.055), (.36, .82, 1.055), (.2, .98, 1.055), (-.2, .98, 1.055), (-.36, .82, 1.055)], "paint", (.05, .045, .04), out=(0, 0, 1))
        # қалпағы: үш қиғаш беті, ернеуі темір
        for a, b in ((((-1.55, 2.62, .55), (1.55, 2.62, .55)), ((-.62, 4.7, -.42), (.62, 4.7, -.42))), (((1.55, 2.62, .55), (1.55, 2.62, -1.75)), ((.62, 4.7, -.42), (.62, 4.7, -1.60))), (((-1.55, 2.62, -1.75), (-1.55, 2.62, .55)), ((-.62, 4.7, -1.60), (-.62, 4.7, -.42)))): k.poly([a[0], a[1], b[1], b[0]], "wall", (.76, .70, .66), out=np.cross(V(*a[1]) - V(*a[0]), V(0, 1, 0))); k.poly([V(*q) * (.985, 1, .97) for q in (a[0], a[1], b[1], b[0])], "wall", (.14, .11, .10), out=-np.cross(V(*a[1]) - V(*a[0]), V(0, 1, 0)))
        [stick(k, a, b, .16, .10, "metal", IRON, .012) for a, b in (((-1.60, 2.62, .56), (1.60, 2.62, .56)), ((-1.57, 2.62, .60), (-1.57, 2.62, -1.0)), ((1.57, 2.62, .60), (1.57, 2.62, -1.0)))]
        with k.detail(): [dome(k, (x, 2.62, .612), (0, 0, 1), .026) for x in np.linspace(-1.45, 1.45, 9)]
        with k.at(0, 0, -1.01): k.taper(1.28, 1.22, 1.14, 1.08, 4.6, 10.4, "wall", (.78, .74, .71)); k.block(-.74, .74, 10.35, 10.55, -.70, .70, "rock", st(), .04, 3); k.block(-.62, .62, 10.55, 10.72, -.58, .58, "rock", st(), .04, 4); k.smoke(0, 10.9, 0, 1.6)
        k.fires += [(*k.w([(x, y, z)])[0], q) for x, y, z, q in ((.10, 1.56, -.05, .40), (-.55, 1.50, .05, .26), (.66, 1.50, -.15, .24))]; k.lamps.append((*k.w([(0, 1.9, .9)])[0], 1., .45, .15, 2.4))
    with k.detail():
        with k.at(-.28, 0, -2.05, yaw=8):    # көрік: екі тақтай, арасы бүрмелі былғары, тұмсығы ошаққа қарайды
            f = lambda a: (.10 + .78 * math.cos(a), .52 * math.sin(a) * (1 + .22 * math.cos(a))); Q = [f(a) for a in np.linspace(0, 2 * np.pi, 21)[:-1]]
            k.sheet(lambda u, v: (lambda p, q: (.10 - (p[0] - .10) * q, 1.02 + v * .62, p[1] * q))(f(u * 2 * np.pi), 1 - .13 * abs(math.sin(v * math.pi * 4))), 30, 16, "leather", (.70, .56, .46), out="r")
            for y, t in ((.97, .8), (1.64, 1.)): k.poly([(.10 - (p[0] - .10) * 1.06, y + .06, p[1] * 1.06) for p in Q], "wood", T(OAK, t), out=(0, 1, 0)); k.poly([(.10 - (p[0] - .10) * 1.06, y, p[1] * 1.06) for p in Q], "wood", T(OAK, t * .7), out=(0, -1, 0)); [k.poly([(.10 - (p[0] - .10) * 1.06, y + e, p[1] * 1.06) for p, e in ((a, 0), (b, 0), (b, .06), (a, .06))], "log", T(OAK, t * .85), out=(-(a[0] + b[0]), 0, a[1] + b[1])) for a, b in zip(Q, Q[1:] + Q[:1])]
            k.tube([(.92, 1.28, 0), (1.22, 1.34, 0), (1.50, 1.42, 0)], [.10, .065, .045], 10, "metal", IRON); [stick(k, (x, .45, z), (x, .98, z), .12, .12, "log", T(OAK, .7), .012) for x in (-.45, .55) for z in (-.36, .36)]; stick(k, (-.68, 1.70, 0), (-1.25, 1.95, 0), .06, .06, "log", OAK, .01); rope(k, [(-1.2, 1.93, 0), (-1.21, 3.0, 0), (-1.18, 4.7, 0)], .016)
        # құрал ілген тақта, үстел
        [stick(k, (-4.9, y, -3.90), (-1.35, y, -3.90), .13, .05, "log", T(OAK, .78), .008) for y in (2.75, 2.15)]; x = -4.72
        for i in range(13):
            y = 2.75 if i % 2 == 0 else 2.15; k.tube([(x, y + .02, -3.87), (x, y + .01, -3.80), (x, y + .035, -3.785)], .006, 5, "metal", IRON)
            with k.at(x, y - .02, -3.79, roll=r.uniform(-5, 5)): [lambda: hammer(k, .42, 1.15), lambda: tongs(k), lambda: shoe(k), lambda: tongs(k, .66), lambda: hammer(k, .52, 1.5)][i % 5]()
            x += .265
        [stick(k, (-4.98, 1.325, z), (-2.32, 1.325, z), .242, .075, "log", T(OAK, r.uniform(.70, .98)), .010) for z in (-3.62, -3.37, -3.12, -2.87)]; [stick(k, (x, .45, z), (x, 1.29, z), .13, .13, "log", T(OAK, .7), .012) for x in (-4.8, -2.5) for z in (-3.62, -2.88)]; stick(k, (-4.8, .75, -3.25), (-2.5, .75, -3.25), .10, .07, "log", T(OAK, .66), .01)
        [k.block(-4.70 + i * .30, -4.48 + i * .30, 1.36, 1.43, -3.30, -3.08, "gold" if i == 2 else "metal", BRASS if i == 2 else T(STEEL, .62 + .1 * i), .012, i, .2) for i in range(4)]
        with k.at(-2.85, 1.40, -3.1, yaw=30, pitch=90): hammer(k, .40, 1.3)
        with k.at(4.75, .5, .95): bucket(k, .36, .44, .78)          # темір суаратын күбі
        for i in range(34):                  # көмір үйіндісі
            a, q = r.uniform(0, 6.28), r.uniform(0, 1) ** .6
            with k.at(5.0 + math.cos(a) * q * .62, .52 + (1 - q) * .42, -2.2 + math.sin(a) * q * .80): k.lump(r.uniform(.11, .20), "bark", (.30, .28, .29), i, .3, 6, cut=2)
        with k.at(-.9, .5, 1.5, yaw=-24): k.lathe([(.34, 0), (.31, .30), (.33, .52), (0, .52)], 14, "bark", (.78, .66, .54)); [band(k, q, y - .025, y + .025, .012, n=14) for q, y in ((.340, .10), (.328, .44))]; k.block(-.19, .19, .52, .60, -.12, .12, "metal", IRON, .02, 1, 0.); k.taper(.24, .16, .20, .13, .59, .70, "metal", IRON); k.block(-.26, .24, .70, .86, -.10, .10, "metal", T(IRON, 1.2), .014, 2, 0.); k.tube([(.22, .80, 0), (.36, .81, 0), (.52, .835, 0)], [.085, .055, .012], 9, "metal", IRON)
        [k.lantern(x, 3.72, 4.1, .26, .36, hang=.55) for x in (-2.75, 2.75)]
    [k.lamps.append((x, 3.9, 4.2, 1., .62, .28, .8)) for x in (-2.75, 2.75)]; return k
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
    def hole(P): return smin(smin(ell(P, V(0, 5, -17), (18, 13.5, 20)), rcone(P, V(0, 4.5, -4), V(1.5, 4.0, 34), 8.2, 10.5, (1.05, .95)), 6), rcone(P, V(5, 10, -22), V(10, 44, -30), 4.6, 6.8), 4)
    def fn(P): n = fbm3(P, .055, 4, 60) * 7.0; st = np.sin(P[..., 1] * .85 + fbm3(P, .03, 2, 80) * 5) * .7; f = out_(P) + n + st * .8; return np.maximum(f, -(hole(P) + n * .33 + st * .35))
    from crag import crag; B = (-46, -7, -56), (46, 34, 30)
    v, n, t, o = crag(fn, *B, .46, 120000, seed=5); near = cKDTree(v); dark = lambda *p: 1 - float(o[near.query(p, k=12)[1]].mean())
    with k.detail(): k.mesh(v, n, t, "rock", (.78, .80, .84), sky=o)
    v1, n, t, o1 = crag(fn, *B, 1.05, 15000, seed=5)
    with k.distant(): k.mesh(v1, n, t, "rock", (.78, .80, .84), sky=o1)
    k.dark = .80
    with k.at(0, 0, -19): nest_(k, 6.2, 1.7, 90, 3); [eggs(k, s * 1.15, .75, .2 * s, yaw=30 * s) for s in (-1, 1)]
    for i in range(16): a = r.uniform(0, 6.28); x, z = math.cos(a) * r.uniform(9, 14), -17 + math.sin(a) * r.uniform(8, 13); k.dark = dark(x, 1., z); _rock(k, x, -.2, z, r.uniform(.4, 1.5), i, "rock", (.75, .77, .8), (1.1, .8, 1))
    def roof(x, z):          # төбенің биіктігі: салбыраған тас ауада қалмасын
        y = np.arange(2., 30., .25); f = fn(np.stack([y * 0 + x, y, y * 0 + z], 1)); i = np.argmax(f < 0); return y[i] if f[i] < 0 and f[0] > 0 else None
    for i in range(44):          # төбеден салбыраған тас: бір ине емес, түптері қосылған шоғыр, бойы толқынды
        x, z = (r.uniform(-11, 11), r.uniform(-32, -6)) if i < 30 else (r.uniform(-8, 8), r.uniform(-4, 9))
        for j in range(r.integers(2, 7)):
            u, w = (x, z) if j == 0 else (x + r.uniform(-1.3, 1.3), z + r.uniform(-1.3, 1.3)); y = roof(u, w)
            if y is None or y < 5: continue
            l = r.uniform(.9, 3.4) * (1 if j == 0 else .6); R = (.24 + .13 * l) * r.uniform(.8, 1.15); q = np.linspace(0, 1, 10); lx, lz = r.uniform(-.10, .10, 2); f = r.uniform(0, 6); k.dark = dark(u, y, w)
            k.tube([(u + lx * t_ * l, y + 1.5 - (l + 1.5) * t_, w + lz * t_ * l) for t_ in q], [max(.012, R * (1 + 1.3 * max(0, .42 - t_)) * (1 - t_) ** 1.15 * (1 + .15 * math.sin(t_ * 15 + f) + .08 * math.sin(t_ * 37 + f))) for t_ in q], 9, "rock", np.array((.75, .77, .80)) * r.uniform(.86, 1.08))
    k.dark = 0.
    return k          # жарығы: world/places.gd, cave_light()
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
    cliff(k, fn, (-34, -8, -34), (34, 30, 34), .55, 52000, (.86, .88, .80), 11, 1.15)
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
        
        with k.at(0, 0, s * 50): cliff(k, fn, (-25, -8, -25), (25, 34, 25), .5, 30000, (.88, .90, .84), 20 + s, .9, out=(.40, .15)); [_rock(k, r.uniform(-6, 6), 31, s * r.uniform(0, 6), r.uniform(.6, 1.4), i, "rock", (.9, .92, .86)) for i in range(5)]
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
def spire(i):
    """Грифон құзының алып бағанасы: радиусы 24 м, биіктігі 110 м. Жарылған кесектен, белдеу-белдеу қабатты (places.py ішіндегі pillars)."""
    k = Kit(620 + i); q = 53. * i; R_ = np.random.default_rng(40 + i); bx, bz = R_.uniform(-5, 5, 2)
    def fn(P):
        y = P[..., 1]; h = np.clip(y / 110, 0, 1); x, z = P[..., 0] - bx * np.sin(h * 2.6 + i), P[..., 2] - bz * np.sin(h * 2.1 + i * 2); a = np.arctan2(z, x)
        r_ = 20.5 + 9 * np.clip(.30 - h, 0, 1) ** 1.1 * 2.2 - 3.4 * np.sin(np.pi * np.clip(h * 1.15 - .12, 0, 1)) + 1.9 * np.sin(a * 3 + i * 1.7) + 1.1 * np.sin(a * 5 + i * 2.9 + h * 2) + 1.3 * np.sin(y * .21 + fbm3(P + q, .02, 2, 300 + i) * 7)
        d = np.hypot(x, z) - r_ + fbm3(P + q, .035, 4, 310 + i) * 8.0; return np.maximum(d, y - 108 + fbm3(P * V(1, 0, 1) + q, .05, 3, 320 + i) * 9) * .8
    cliff(k, fn, (-38, -12, -38), (38, 116, 38), 1.05, 16000, (.84, .90, .98), 330 + i, 2.1, out=(.45, .18)); return k
variants("qada", spire, 4)
@part
def echo():                                 # Жаңғырық қақпасы: табиғи тас доға
    k = Kit(222)
    def fn(P): q = P / 34.; f = np.minimum(smin(rcone(q, V(-1.15, -.3, 0), V(-.98, .75, 0), .42, .27), rcone(q, V(-.98, .75, 0), V(-.25, 1.55, 0), .27, .25), .25), smin(rcone(q, V(1.2, -.3, .1), V(.95, .85, 0), .50, .30), rcone(q, V(.95, .85, 0), V(-.25, 1.55, 0), .30, .25), .25)); return (f * 34 + fbm3(P, .035, 5, 91) * 6.5 + np.sin(P[..., 1] * .42 + fbm3(P, .02, 2, 95) * 6) * 1.1) * .85
    cliff(k, fn, (-66, -10, -28), (66, 72, 28), .8, 80000, (.90, .74, .62), 31, 1.7); return k
@part
def adal():                                 # Адал жартас: құзға шығып тұрған тіл тас
    k = Kit(223); r = k.r
    def fn(P): q = P; f = smin(ell(q, V(0, 0, -8), (12, 15, 11)), rcone(q, V(0, 13, -8), V(0, 16.5, 17), 3.6, 1.2, (1.5, .62)), 4); return (f + fbm3(P, .10, 4, 21) * 2.0 + np.sin(P[..., 1] * 1.3) * .22) * .85
    cliff(k, fn, (-17, -4, -24), (17, 21, 23), .28, 30000, (1.06, 1.0, .90), 41, .8, out=(.45, .10), tilt=(.15, .08)); [k.box(-.9 + i * .42, -.86 + i * .42, 17.4, 17.41, 6, 6.8, "paint", (.2, .18, .16)) for i in range(5)]; return k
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
