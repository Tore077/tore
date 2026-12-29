"""Тұман ойпаты мен Жоқ қаланың заттары (1-тараудың үшінші бөлігі): тақтай жол, көрпелі қайықтар, қамыс, қураған ағаш, қоңырау, тор қап, лента."""
from props_e import *
PARTS = {}
def part(f): PARTS[f.__name__] = f; return f
def many(base, fn, n):
    for i in range(n): PARTS[f"{base}{i}"] = (lambda i: lambda: fn(i))(i)
WET = (.66, .60, .52)                       # суға шіріген тақтай
def blades(k, P, D_, W_, L, bend, lay, tint, wave=.10, seg=3, n=None):
    """Қамыс пен шөптің жапырағы: түбі P, бағыты D_, ені W_ (вектор), ұзындығы L, иілуі bend (вектор). Екі беті де салынады."""
    P, D_, W_, bend = (np.asarray(q, float).reshape(-1, 3) for q in (P, D_, W_, bend)); L = np.asarray(L, float).reshape(-1, 1); m = len(P); t = np.linspace(0, 1, seg + 1); C = [P + D_ * L * a + bend * L * a * a for a in t]; w = [1 - .15 * a if a < .5 else (1 - a) * 1.85 for a in t]; w[-1] = .02; Q, I, Wv = [], [], []
    for i, a in enumerate(t): Q += [C[i] - W_ * w[i], C[i] + W_ * w[i]]; Wv += [a * a * wave] * 2
    Q = np.stack(Q, 1); Nn = np.cross(W_, D_); Nn /= np.maximum(np.linalg.norm(Nn, axis=1, keepdims=True), 1e-9); Nn = Nn * .55 + V(0, .85, 0); Nn /= np.linalg.norm(Nn, axis=1, keepdims=True); c = 2 * (seg + 1); F = np.array([q for i in range(seg) for q in ((2 * i, 2 * i + 1, 2 * i + 2), (2 * i + 1, 2 * i + 3, 2 * i + 2))]); F = np.concatenate([F, F[:, ::-1]]); idx = (np.arange(m)[:, None, None] * c + F[None]).reshape(-1, 3); tint = np.asarray(tint, float); tint = np.broadcast_to(tint, (m, 3)); sh = np.tile(np.repeat(np.linspace(.55, 1.12, seg + 1), 2), m)[:, None]; uv = np.stack([np.tile([0, .04], m * (seg + 1)), np.tile(np.repeat(t, 2), m) * np.repeat(L[:, 0], c)], 1)
    s_ = k; p = s_.w(Q.reshape(-1, 3)); nn = (n if n is not None else Nn) @ np.linalg.inv(s_.M[:3, :3]); s_._add(p, nn.repeat(c, 0), uv, idx, lay, tint.repeat(c, 0) * sh, np.tile(Wv, m))
def cushion(k, x, y, z, sx, sy, sz, lay="cloth", tint=(1, 1, 1), e=.35, n=16, pinch=0., seed=0):
    """Төсек пен жастық: бұрышы дөңгелек қап. x, y, z ортасы, s* жарты өлшемі."""
    r = np.random.default_rng(seed); g = lambda c, e: np.sign(c) * np.abs(c) ** e; o = r.uniform(0, 9, 3)
    def f(u, v): a, b = u * 2 * np.pi, (v - .5) * np.pi; cb = np.cos(b); X, Y, Z = g(np.cos(a), e) * g(cb, e), g(np.sin(b), .8), g(np.sin(a), e) * g(cb, e); q = 1 + pinch * (abs(X) * abs(Z)) ** 3 - .06 * pinch; h = 1 - .55 * pinch * max(abs(X), abs(Z)) ** 4; return V(x + X * sx * q, y + Y * sy * h * (1 + .10 * math.sin(X * 5 + o[0]) * math.sin(Z * 4 + o[1])), z + Z * sz * q)
    k.sheet(f, n, max(6, n // 2), lay, tint, out="r")
# ------------------------------------------------ тақтай жол
def jol(i):
    """Батпақ үстіндегі тақтай жолдың бір бөлігі: 4 м, z бойымен, тақтайының үсті y=0."""
    k = Kit(400 + i); r = k.r; W2 = .74
    with k.detail():
        z = -2.0
        while z < 1.96:
            w = r.uniform(.17, .27); w = min(w, 2.02 - z); gone = i == 2 and -.35 < z < .30; t = T(WET, r.uniform(.68, 1.18)) * (V(.80, 1.0, .72) if r.random() < .22 else 1)
            if w > .07 and not gone:
                a, b = -W2 - r.uniform(-.05, .10), W2 + r.uniform(-.05, .10); sk, dy = r.uniform(-.022, .022), r.uniform(-.010, .006); tl = r.uniform(-.012, .012); stick(k, (a, -.030 + dy - tl, z + w / 2 - sk), (b, -.030 + dy + tl, z + w / 2 + sk), w - .012, .056, "log", t, .010, cap=.7)
                if r.random() < .75: [dome(k, (s * .50 + r.uniform(-.02, .02), .000 + dy, z + w / 2), r=.0085, tint=T(IRON, .5), m=4) for s in (-1, 1)]
            elif gone and r.random() < .5: stick(k, (-W2, -.05, z + w / 2), (-W2 + r.uniform(.25, .5), -.075, z + w / 2 + .02), w - .012, .05, "log", t, .010, cap=1.3)
            z += w + r.uniform(.004, .022)
        for s in (-1, 1): stick(k, (s * .50, -.125, -2.02), (s * .50, -.125, 2.02), .12, .13, "log", T(WET, .62), .012)
        for zz in (-1.55, 1.55):
            stick(k, (-W2 - .10, -.24, zz), (W2 + .10, -.24, zz), .11, .11, "log", T(WET, .58), .012)
            for s in (-1, 1):
                up = r.uniform(.10, .30) if r.random() < .55 else r.uniform(.55, .86); x = s * (W2 + .10); k.tube([(x, -2.6, zz), (x + r.uniform(-.02, .02), -.6, zz), (x + r.uniform(-.03, .03), up, zz + r.uniform(-.03, .03))], [.074, .070, .062], 9, "bark", T(WET, r.uniform(.75, 1.0))); lash(k, (x, -.29, zz), (x, -.18, zz), .070, T(HEMP, .55), .010)
        for _ in range(9): x, zz = r.choice((-1, 1)) * r.uniform(.45, W2), r.uniform(-1.9, 1.9); a = r.uniform(0, 6.28, 26); q = r.uniform(0, .07, 26); m = len(a); blades(k, np.stack([x + np.cos(a) * q, np.full(m, -.006), zz + np.sin(a) * q], 1), np.stack([np.cos(a) * .5, np.ones(m), np.sin(a) * .5], 1), np.stack([np.sin(a), 0 * a, -np.cos(a)], 1) * .004, r.uniform(.02, .055, m), np.stack([np.cos(a), -.3 + 0 * a, np.sin(a)], 1) * .5, "grass", (.52, .66, .26), .0, 1)          # мүк
    with k.distant(): k.box(-W2, W2, -.06, 0, -2, 2, "log", T(WET, .9), skip="b"); [k.box(s * .84 - .07, s * .84 + .07, -1.6, .2, z - .07, z + .07, "bark", T(WET, .8), skip="b") for s in (-1, 1) for z in (-1.55, 1.55)]
    return k
many("jol", jol, 3)
@part
def alan():                                 # жолдың соңындағы алаң: 4.8 x 4.8 м, үсті y=0
    k = Kit(405); r = k.r
    with k.detail():
        planks(k, -2.4, 2.4, -2.4, 2.4, -.030, .058, .235, WET, .014, .06, "x", (-1.9, -.6, .6, 1.9)); [stick(k, (x, -.125, -2.42), (x, -.125, 2.42), .14, .13, "log", T(WET, .6), .012) for x in (-1.9, -.6, .6, 1.9)]
        for x in (-2.36, 2.36):
            for z in (-2.3, 0, 2.3): k.tube([(x, -2.8, z), (x + r.uniform(-.02, .02), .2, z), (x + r.uniform(-.03, .03), r.uniform(.78, .95) if x > 0 else .22, z)], [.088, .080, .070], 9, "bark", T(WET, r.uniform(.8, 1.)))
        rope(k, [(2.36, .74 - .15 * math.sin(math.pi * ((z + 2.3) % 2.3) / 2.3), z) for z in np.linspace(-2.3, 2.299, 25)], .018, T(HEMP, .8)); [ring(k, (-1.75, .018 + .026 * j, 1.7), .19 - .012 * j, .017, lay="cloth", tint=T(HEMP, .75 + .08 * j), m=18, s=6) for j in range(5)]
    with k.distant(): k.box(-2.4, 2.4, -.1, 0, -2.4, 2.4, "log", T(WET, .9), skip="b")
    return k
def bagan(k, r):                            # қисық бағана, темір ілгегі
    P = [(0, -2.4, 0), (.01, -.2, .01), (.05, .75, -.02), (-.015, 1.55, .03), (.03, 2.36, 0)]; k.tube(P, [.078, .070, .060, .050, .040], 9, "bark", T(WET, 1.0)); k.tube([(.04, .9, 0), (.11, 1.02, .03), (.13, 1.12, .05)], [.026, .02, .012], 6, "bark", T(WET, .95)); C = [(.02, 2.14, 0), (.12, 2.27, 0), (.27, 2.30, 0), (.355, 2.25, 0), (.345, 2.195, 0), (.310, 2.20, 0)]; k.tube(C, .0105, 6, "metal", IRON); lash(k, (.02, 2.08, 0), (.025, 2.20, 0), .045, T(HEMP, .8), .010); stick(k, (.02, .62, .055), (.34, .56, .075), .085, .018, "log", T(WET, 1.3), .004); [stick(k, (.08 + .055 * j, .628 - .010 * j, .073), (.10 + .055 * j, .592 - .010 * j, .075), .004, .004, "log", (.2, .17, .14), .001) for j in range(4)]          # белгі тақтай
@part
def shambag():                              # тақтай жолдың шамы: сөніп тұр, ілгегі (.33, 2.19, 0)
    k = Kit(406); bagan(k, k.r)
    with k.at(.328, 2.195, 0): lamp_(k, 1.35, False)
    return k
@part
def jalyn():                                # жанған шамның оты: lamp_ ішіне дәл түседі
    k = Kit(407); flame(k, 0, 0, 0, .118, (2.0, 1.36, .58)); return k
# ------------------------------------------------ қайық
def kayak(k, r, L=4.7, B=1.52, H=.40, dr=.24, tint=WET, ns=5, n=16):
    """Қабаттап қағылған тақтай қайық: тұмсығы +Z, арты кесік. y=0 судың беті."""
    wd = lambda u: B / 2 * (1 - max(0, (u - .48) / .52) ** 2.4) * (1 - .30 * max(0, (.45 - u) / .45) ** 2); sh = lambda u: H * (1 + .85 * max(0, (u - .45) / .55) ** 2 + .22 * max(0, (.5 - u) / .5) ** 2); kl = lambda u: -dr + dr * 1.5 * max(0, (u - .78) / .22) ** 2 + .06 * max(0, (.2 - u) / .2) ** 2
    def P(s, u, v, o=0.):
        a = v * math.pi / 2; w = max(wd(u), .012); x = w * math.sin(a) ** .78; y = kl(u) + (sh(u) - kl(u)) * (1 - math.cos(a) ** .92 if v < 1 else 1.); return V(s * (x + o * math.sin(a) * 1.), y - o * math.cos(a) * .8, (u - .5) * L + .16 * v * max(0, (u - .8) / .2))
    with k.detail():
        for s in (-1, 1):
            for j in range(ns):
                v0, v1 = j / ns, (j + 1) / ns + .012 * (j < ns - 1); t = T(tint, r.uniform(.76, 1.10)); uv = lambda u, v, j=j: (v * .2 + j * .37, u * L); k.sheet(lambda u, v: P(s, u, v0 + (v1 - v0) * v, .017 * (1 - v)), n, 2, "log", t, uv=uv, out=(s, -.4, 0)); k.sheet(lambda u, v: P(s, u, v0 + (v1 - v0) * v, .017 * (1 - v) - .016), n, 2, "log", t * .80, uv=uv, out=(-s, .4, 0)); k.sheet(lambda u, v: P(s, u, v0, .017 * (1 - v)), n, 1, "log", t * .35, uv=uv, out=(s, -1, 0))
            k.tube([P(s, u, 1.) + V(0, .010, 0) for u in np.linspace(0, 1, n + 1)], .030, 7, "log", T(tint, .82)); k.tube([P(s, u, .985, -.05) for u in np.linspace(.03, .93, n)], .018, 5, "log", T(tint, .72))
            for u in np.linspace(.10, .86, 8): k.tube([P(s, u, v, -.030) for v in np.linspace(.05, .97, 7)], .017, 5, "log", T(tint, .62))
        k.tube([(0, kl(1) - .05, L / 2 - .10), (0, .16, L / 2 + .03), (0, sh(1) + .02, L / 2 + .155), (0, sh(1) + .15, L / 2 + .20)], [.036, .040, .038, .028], 8, "log", T(tint, .8)); a = np.linspace(0, 1, 9); Q = [P(-1, 0, v) for v in a[::-1]] + [P(1, 0, v) for v in a[1:]]; k.poly(Q, "log", T(tint, .85), out=(0, 0, -1)); k.poly([q + V(0, 0, .035) for q in Q], "log", T(tint, .6), out=(0, 0, 1))
        ib = lambda u: max(wd(u), .012) * math.sin(math.acos(max(0., 1 - (-.080 - kl(u)) / (sh(u) - kl(u))) ** (1 / .92))) ** .78          # еденнің ені корпусты қуалайды: жарығынан су көрінбейді
        for z in np.arange(-2.24, 1.90, .145): w = ib(z / L + .5) - .012; stick(k, (-w, -.090 + r.uniform(-.004, .004), z), (w, -.090 + r.uniform(-.004, .004), z), .139, .024, "log", T(tint, r.uniform(.70, 1.0)), .006)
        for z in (-1.86, 1.50): w = wd(z / L + .5) - .04; stick(k, (-w, .20, z), (w, .20, z), .23, .034, "log", T(tint, 1.05), .008)
    with k.distant():
        for s in (-1, 1): k.sheet(lambda u, v: P(s, u, v), 7, 2, "log", T(tint, .85), two=True)
        k.poly([P(-1, 0, 1), P(-1, 0, .5), P(1, 0, .5), P(1, 0, 1)], "log", T(tint, .8), out=(0, 0, -1))
    return P, wd, sh
QUILT = [((.42, .115, .085), (.62, .50, .34)), ((.17, .25, .33), (.60, .58, .50)), ((.36, .33, .16), (.20, .26, .20)), ((.44, .36, .27), (.34, .15, .11))]
def korpe(k, r, i, size=1., open_=False):
    """Төсек, жастық, көрпе. Басы артқы жақта (-Z), аяғы тұмсықта. Адамды WFolk не сюжет өзі жатқызады: арқасының асты y=.075."""
    A_, B_ = [np.asarray(c) * 1.35 for c in QUILT[i % 4]]; z0, z1 = -1.62, -1.62 + 2.15 * size
    cushion(k, 0, -.005, (z0 + z1) / 2, .375, .078, (z1 - z0) / 2 + .02, "cloth", (1.05, .98, .84), .30, 20, 0, i); cushion(k, .01, .125, z0 + .24, .27, .072, .175, "cloth", (1.35, 1.30, 1.18), .62, 18, .55, i + 5)
    o = r.uniform(0, 9, 4); zt = z0 + .74 * size; foot = z1 - .06
    if open_:                               # ашылып қалған көрпе: иесі тұрып кеткен
        f = lambda u, v: V(.05 + (u - .5) * .80 + .10 * v, .137 + .10 * math.exp(-((v - .42) / .16) ** 2) + .075 * math.exp(-((v - .72) / .13) ** 2) + .035 * math.sin(u * 11 + v * 5 + o[0]) * math.sin(v * 9 + o[1]) + .02 * math.sin(u * 23 + o[2]) - .10 * max(0, abs(u - .5) * 2 - .82) / .18, zt + .42 + v * (foot - zt - .38))
    else:
        def f(u, v):
            x = (u - .5) * 1.02; z = zt + v * (foot + .10 - zt); s = (z - zt) / (foot - zt); body = .235 * math.exp(-abs(x / .285) ** 2.8) * (1 - .25 * s) if s < .42 else (.176 - .035 * (s - .42)) * (math.exp(-((x - .085) / .098) ** 2) + math.exp(-((x + .085) / .098) ** 2)); body = max(body, .235 * math.exp(-((s - .955) / .06) ** 2) * (math.exp(-((x - .085) / .085) ** 2) + math.exp(-((x + .085) / .085) ** 2)))
            y = .082 + body * (.85 + .15 * size) + .011 * math.sin(x * 21 + z * 6 + o[0]) * (1 - min(1, body * 4)) + .007 * math.sin(z * 17 + x * 9 + o[1]) + .006 * math.sin(z * 31 - x * 13 + o[2]); e = max(0, abs(x) - .36) / .15; return V(x * (1 - .10 * min(e, 1) ** 2), y - .16 * min(e, 1) ** 1.5 - .07 * max(0, s - 1) / .08, z)
    nu, nv = 22, 34; c = np.zeros(((nu + 1) * (nv + 1), 3))
    for a in range(nu + 1):
        for b in range(nv + 1): q = (b % 8 in (2, 3)) or (i % 2 == 0 and a % 7 in (2,)) if i != 2 else ((a // 4 + b // 5) % 2 == 0); c[a * (nv + 1) + b] = (B_ if q else A_) * (.90 + .16 * math.sin(a * 1.7 + b * 2.3) ** 2)
    k.sheet(f, nu, nv, "cloth", c, out=(0, 1, 0), two=True)
    if not open_: k.tube([f(u, .0) + V(0, .012, .0) for u in np.linspace(.06, .94, 17)], .024, 6, "cloth", T((1.25, 1.18, 1.02), .95)); k.sheet(lambda u, v: f(u, v * .085) + V(0, .015, 0), 18, 2, "cloth", (1.25, 1.18, 1.02), out=(0, 1, 0))
def gul(k, x, y, z, r, n=5, col=(1.5, 1.4, 1.1)):          # құмырадағы кепкен гүл
    k.lathe([(.0, y), (.032, y), (.044, y + .03), (.040, y + .07), (.022, y + .095), (.028, y + .11)], 12, "plaster", (.62, .50, .40), cap=False) if (x, z) == (0, 0) else None
    for _ in range(n): a = r.uniform(0, 6.28); e = V(math.cos(a) * r.uniform(.03, .09), r.uniform(.13, .21), math.sin(a) * r.uniform(.03, .09)); k.tube([(0, y + .08, 0), e * .6 + V(0, y + .05, 0), e + V(0, y, 0)], .0022, 4, "grass", (.75, .72, .42)); k.lump(.016, "cloth", T(col, r.uniform(.7, 1.1)), int(a * 9), .3, 6); k.S[False][-1][0][:] += k.M[:3, :3] @ (e + V(0, y, 0))
def qaiyq_(i):
    """Ұйықтаған адамның қайығы. 3 бос: көрпесі ашылып қалған."""
    k = Kit(410 + i); r = k.r; tint = T(WET, (1.0, .86, 1.12, .95)[i]); P, wd, sh = kayak(k, r, tint=tint)
    with k.detail():
        korpe(k, r, i, 1. if i != 2 else 1., i == 3)
        k.tube([(0, .52, 2.42), (.0, 1.02, 2.50), (.01, 1.40, 2.42), (.0, 1.46, 2.24), (0, 1.41, 2.16)], [.018, .015, .013, .011, .008], 7, "metal", IRON); lash(k, (0, .50, 2.42), (0, .64, 2.45), .024, T(HEMP, .8), .009)
        with k.at(0, 1.415, 2.16): lamp_(k, .95, i != 3)
        stick(k, (-.13, .36, 2.33), (.13, .36, 2.33), .012, .085, "log", (1.25, 1.08, .84), .003); [stick(k, (-.10 + .026 * j, .335 + .008 * (j % 3), 2.3385), (-.09 + .026 * j, .385 - .009 * (j % 2), 2.3385), .0035, .003, "log", (.2, .16, .13), .001) for j in range(8)]          # аты жазылған тақтай
        if i == 0:
            with k.at(-.30, .218, 1.50): gul(k, 0, 0, 0, r, 7)
            with k.at(.20, .218, 1.48): k.lathe([(0, 0), (.045, 0), (.078, .035), (.084, .052), (.078, .052), (.05, .018), (0, .014)], 14, "log", (1.1, .92, .70), cap=False); k.lathe([(.070, .036), (0, .036)], 14, "ice", (.5, .6, .62), cap=False); stick(k, (.02, .055, .01), (.17, .075, .05), .012, .006, "log", OAK, .002)
        elif i == 1:
            with k.at(.24, .218, 1.50, yaw=30): k.lathe([(0, 0), (.080, .004), (.098, .032), (.075, .062), (.0, .074)], 12, "bone", (.98, .68, .38), squash=.8); [stick(k, (x, .064, -.045), (x + .015, .064, .045), .008, .008, "bone", (1.25, 1.0, .68), .002) for x in (-.04, 0, .04)]
            with k.at(-.22, .218, 1.50): k.lathe([(.0, 0), (.040, 0), (.052, .06), (.048, .13), (.030, .16), (.034, .185)], 13, "plaster", (.44, .52, .56), cap=False); k.lathe([(.024, .165), (0, .165)], 10, "leather", (.2, .2, .2), cap=False)
        elif i == 2:
            with k.at(-.24, .218, 1.50, yaw=-35, k=.8):          # ағаш ойыншық ат
                k.lump(.052, "log", (1.2, .92, .62), 2, .03, 10, (.55, .62, 1.25)); k.S[False][-1][0][:] += k.M[:3, :3] @ V(0, .115, 0); [stick(k, (sx * .020, .10, sz * .042), (sx * .022, .012, sz * .052), .013, .013, "log", (1.15, .88, .6), .003) for sx in (-1, 1) for sz in (-1, 1)]; stick(k, (0, .13, .045), (0, .195, .075), .020, .030, "log", (1.2, .92, .62), .005); stick(k, (0, .200, .060), (0, .185, .118), .020, .024, "log", (1.2, .92, .62), .005); k.tube([(0, .135, -.06), (0, .13, -.09), (0, .08, -.10)], .007, 5, "cloth", (.6, .3, .2)); k.box(-.045, .045, 0, .012, -.10, .10, "log", (.9, .5, .4), skip="")
            with k.at(.24, .218, 1.50): gul(k, 0, 0, 0, r, 5, (1.1, .75, 1.3))
    with k.distant(): k.lathe([(.42, .02), (.40, .14), (.22, .24), (0, .26)], 7, "cloth", np.asarray(QUILT[i % 4][0]) * 1.35, squash=2.3); k.beam((0, .5, 2.42), (0, 1.42, 2.40), .05, .05, "wood", ends=False); k.beam((0, 1.42, 2.42), (0, 1.42, 2.14), .04, .04, "wood", ends=False); i != 3 and k.box(-.05, .05, 1.17, 1.33, 2.11, 2.21, "glow", (1.4, .95, .42), skip="")
    if i != 3: k.lamp(0, 1.25, 2.16, e=.5)
    return k
many("qaiyqs", qaiyq_, 4)
# ------------------------------------------------ қамыс, тұңғиық гүлі, қураған ағаш
def qamys(i):
    k = Kit(420 + i); r = k.r; n = (86, 60, 110)[i]; R_ = (.62, .42, .85)[i]
    def tuft(n, R_, w, l0, l1, lean, g):
        a, q = r.uniform(0, 6.283, n), R_ * np.sqrt(r.random(n)); P = np.stack([np.cos(a) * q, np.full(n, -.9), np.sin(a) * q * .8], 1); b = a + r.normal(0, .8, n); d = np.stack([np.cos(b), 0 * b, np.sin(b)], 1); D_ = V(0, 1, 0) + d * r.uniform(.02, lean, (n, 1)); D_ /= np.linalg.norm(D_, axis=1, keepdims=True); c = r.uniform(0, 3.14, n); W_ = np.stack([np.cos(c), 0 * c, np.sin(c)], 1) * r.uniform(.6, 1.2, (n, 1)) * w; dry = r.random((n, 1)); return P, D_, W_, r.uniform(l0, l1, n) + .9, d * r.uniform(.02, .30, (n, 1)) + V(0, -.03, 0), np.where(dry < .45, V(1.05, .88, .48), V(.62, .74, .34)) * r.uniform(.65, 1.1, (n, 1)) * g
    with k.detail():
        P, D_, W_, L, bd, tn = tuft(n, R_, .0098, .65, 1.8, .16, 1.); blades(k, P, D_, W_, L, bd, "grass", tn, .15, 4)
        for _ in range((13, 8, 15)[i]):          # қоғаның қоңыр басы
            a, q = r.uniform(0, 6.283), R_ * .8 * math.sqrt(r.random()); p = V(math.cos(a) * q, -.9, math.sin(a) * q); h = r.uniform(1.35, 2.05); e = p + V(r.uniform(-.16, .16), .9 + h, r.uniform(-.16, .16)); m = p * .5 + e * .5 + V(r.uniform(-.03, .03), 0, r.uniform(-.03, .03)); k.tube([p, m, e], [.0065, .0058, .0042], 4, "grass", (.78, .76, .42), cap=False); d = (e - m) / np.linalg.norm(e - m); o = e - d * .30; k.tube([o, o + d * .015, o + d * .09, o + d * .17, o + d * .185], [.004, .0165, .0185, .0165, .004], 7, "bark", (.62, .40, .25), cap=False)
    with k.distant(): P, D_, W_, L, bd, tn = tuft(16, R_, .040, .9, 1.7, .16, .95); blades(k, P, D_, W_, L, bd, "grass", tn, .15, 2)
    return k
many("qamys", qamys, 3)
def tungiyq(i):                             # су бетіндегі дөңгелек жапырақ пен ақ гүл
    k = Kit(424 + i); r = k.r; D = []
    for j in range((15, 11)[i]):
        for _ in range(30):
            a, q, R_ = r.uniform(0, 6.283), 1.35 * math.sqrt(r.random()), r.uniform(.10, .21); x, z = math.cos(a) * q, math.sin(a) * q
            if all(math.hypot(x - u, z - v) > (R_ + w) * .86 for u, v, w in D): break
        else: continue
        D.append((x, z, R_)); g = r.uniform(.20, .5); a0 = r.uniform(0, 6.283); t = T((.42, .58, .24), r.uniform(.72, 1.15)) if r.random() < .8 else (.86, .66, .30); y = r.uniform(.004, .014); m = 13
        with k.detail(): k.sheet(lambda u, v: V(x + math.cos(a0 + g / 2 + u * (6.283 - g)) * R_ * max(v, .02), y + .012 * v ** 5 * (1 + math.sin(u * 17)) + .004 * math.sin(u * 40) * v, z + math.sin(a0 + g / 2 + u * (6.283 - g)) * R_ * max(v, .02)), m, 3, "grass", t, out=(0, 1, 0)); k.sheet(lambda u, v: V(x + math.cos(a0 + g / 2 + u * (6.283 - g)) * R_, y + .012 * (1 + math.sin(u * 17)) - .012 * v, z + math.sin(a0 + g / 2 + u * (6.283 - g)) * R_), m, 1, "grass", (.45, .25, .20), out="r")
        with k.distant(): k.poly([(x + math.cos(b) * R_, y, z + math.sin(b) * R_) for b in np.arange(6) * 1.047], "grass", t, out=(0, 1, 0))
    with k.detail():
        for j in range(2 + i):
            a, q = r.uniform(0, 6.283), r.uniform(.2, 1.0); c = V(math.cos(a) * q, .03, math.sin(a) * q)
            for ring_, (n, l, up) in enumerate(((9, .085, .30), (8, .070, .75), (6, .050, 1.5))):
                b = np.arange(n) / n * 6.283 + ring_ * .4; d = np.stack([np.cos(b), 0 * b + up, np.sin(b)], 1); d /= np.linalg.norm(d, axis=1, keepdims=True); w = np.stack([-np.sin(b), 0 * b, np.cos(b)], 1) * .017; blades(k, np.repeat(c[None], n, 0), d, w, np.full(n, l), np.repeat(V(0, .25, 0)[None], n, 0), "cloth", (1.75, 1.70, 1.62), 0, 2)
            k.lathe([(.014, .035), (.012, .06), (0, .064)], 7, "cloth", (1.7, 1.25, .35), cap=False); k.S[False][-1][0][:] += V(c[0], 0, c[2]); k.S[False][-2][0][:] += V(c[0], 0, c[2])
    return k
many("tungiyq", tungiyq, 2)
def quagash(i):
    """Батпақта тұрған құрғақ ағаш: бұтағы қисық, мүгі салбырайды."""
    k = Kit(430 + i); r = np.random.default_rng((7, 12, 31)[i]); moss = []
    def grow(p, d, L, R_, lv):
        ctx = k.detail() if lv > 1 else k.at()
        with ctx:
            n = max(3, int(L / .38)); P, q = [np.array(p, float)], np.array(p, float); d = d / np.linalg.norm(d)
            for j in range(n): d = d + r.normal(0, .20 if lv else .09, 3) + V(0, .10 if lv == 1 else .0, 0); d /= np.linalg.norm(d); q = q + d * L / n; P.append(q.copy())
            t = np.linspace(0, 1, n + 1); rad = R_ * (1 - t * (.60 if lv < 2 else .86)); k.tube(P, rad, (11, 7, 5, 4)[lv], "bark", T((.70, .66, .60), r.uniform(.85, 1.1)))
        if lv < 3:
            for _ in range((5, 4, 3)[lv]): j = r.integers(max(1, int(n * (.42 if lv == 0 else .25))), n + 1); a = r.uniform(0, 6.283); e = V(math.cos(a), r.uniform(-.05, .75), math.sin(a)); grow(P[j], d * .45 + e, L * r.uniform(.42, .66), rad[j] * .66, lv + 1)
        if lv in (1, 2): moss.extend([P[j] for j in range(1, n + 1) if r.random() < .55])
    H = (6.2, 4.4, 7.4)[i]; lean = V(.16, 1, .05) if i != 1 else V(-.30, 1, .2)
    grow(V(0, -1.2, 0), lean, H, (.25, .20, .30)[i], 0)
    for j in range(6): a = j / 6 * 6.283 + .3; k.tube([(math.cos(a) * .10, .55, math.sin(a) * .10), (math.cos(a) * .30, .12, math.sin(a) * .30), (math.cos(a) * .72, -.5, math.sin(a) * .72)], [.10, .085, .05], 7, "bark", (.62, .58, .52), cap=False)
    if moss:
        M_ = np.array(moss); n = len(M_) * 9; b = np.repeat(M_, 9, 0) + r.normal(0, .05, (n, 3)) * V(1, .2, 1); a = r.uniform(0, 6.283, n)
        with k.detail(): blades(k, b, np.broadcast_to(V(0, -1, 0), (n, 3)), np.stack([np.cos(a), 0 * a, np.sin(a)], 1) * r.uniform(.010, .022, (n, 1)), r.uniform(.18, .85, n), r.normal(0, .10, (n, 3)) * V(1, 0, 1), "thatch", T((.62, .74, .52), .9), .22, 3)
    return k
many("quagash", quagash, 3)
# ------------------------------------------------ қоңырау
@part
def qonbag():                               # қоңыраудың ағашы: ілгегі (0, 2.16, 0), өзі бөлек
    k = Kit(440); r = k.r
    for s in (-1, 1): stick(k, (s * .62, -.02, 0), (s * .56, 2.40, 0), .13, .13, "log", WET, .016); stick(k, (s * .60, .02, -.46), (s * .585, 1.0, -.03), .08, .08, "log", T(WET, .9), .012); stick(k, (s * .60, .02, .46), (s * .585, 1.0, .03), .08, .08, "log", T(WET, .9), .012); stick(k, (s * .60, .04, -.56), (s * .60, .04, .56), .12, .10, "log", T(WET, .85), .012); stick(k, (s * .56, 1.75, 0), (s * .20, 2.26, 0), .07, .07, "log", T(WET, .95), .010)
    stick(k, (-.86, 2.32, 0), (.86, 2.32, 0), .13, .15, "log", T(WET, 1.05), .016)
    for z in (-1, 1): [stick(k, (-.95, 2.66 - .150 * j - .02, z * (.05 + .155 * j)), (.95, 2.66 - .150 * j - .02 + r.uniform(-.01, .01), z * (.05 + .155 * j)), .20, .026, "log", T(WET, r.uniform(.8, 1.1)), .006, up=(0, 1, z * .95)) for j in range(3)]
    k.tube([(0, 2.26, 0), (0, 2.19, 0)], .018, 7, "metal", IRON); ring(k, (0, 2.165, 0), .034, .009, (1, 0, 0), "metal", IRON, 14, 7); return k
@part
def qonyrau():                              # қола қоңырау: ілінетін жері (0,0,0), тілі жоқ
    k = Kit(441); Z_ = (.50, .53, .40); C = [(.300, -.560), (.318, -.552), (.316, -.528), (.276, -.468), (.236, -.380), (.212, -.270), (.196, -.170), (.168, -.110), (.110, -.076), (.050, -.066), (0, -.064)]; k.lathe(C, 32, "gold", Z_, cap=False); k.lathe([(.300, -.560), (.262, -.470), (.214, -.370), (.186, -.250), (.166, -.160), (.10, -.100), (0, -.092)], 28, "gold", T(Z_, .45), cap=False); [ring(k, (0, y, 0), q, .0052, lay="gold", tint=T(Z_, 1.25), m=32, s=5) for y, q in ((-.516, .312), (-.494, .296), (-.196, .203), (-.182, .200))]
    for a in range(12): t = a / 12 * 6.283; k.lump(.014, "gold", T(Z_, 1.2), a, .05, 6); k.S[False][-1][0][:] += V(math.cos(t) * .222, -.316, math.sin(t) * .222)
    [k.tube([(math.cos(a) * .052, -.070, math.sin(a) * .052), (math.cos(a) * .060, -.030, math.sin(a) * .060), (math.cos(a) * .020, .004, math.sin(a) * .020), (0, .004, 0)], .012, 6, "gold", Z_, cap=False) for a in (.6, 2.17, 3.74, 5.31)]; ring(k, (0, -.012, 0), .026, .008, (0, 0, 1), "metal", IRON, 12, 6); return k
@part
def qontil():                               # қоңыраудың тілі мен арқаны: тек түсте бар
    k = Kit(442); k.tube([(0, -.10, 0), (0, -.46, 0)], .013, 7, "metal", IRON); k.lump(.055, "metal", T(IRON, .9), 1, .02, 14, (1, 1.15, 1)); k.S[False][-1][0][:] += V(0, -.50, 0); rope(k, [(0, -.55, 0), (.01, -.8, 0), (-.01, -1.05, .01), (0, -1.28, 0)], .012, (1.4, .42, .30)); k.lump(.030, "cloth", (1.4, .42, .30), 2, .10, 8); k.S[False][-1][0][:] += V(0, -1.29, 0); return k
# ------------------------------------------------ Қайсар мен Бота
@part
def torqap():                               # аңшының тор қабы: ауызы (0,0,0), төмен салбырайды, іші бос
    k = Kit(445); R_, H = .30, .74; pr = lambda t: R_ * math.sin(min(1, t * 1.22) * math.pi / 2) ** .8 * (1 if t < .82 else math.sqrt(max(0, 1 - ((t - .82) / .18) ** 2))); n = 13; f = lambda a, t: V(math.cos(a) * pr(t), -.06 - t * H, math.sin(a) * pr(t) * .92)
    for s in (-1, 1): [k.tube([f(j / n * 6.283 + s * t * 1.9, t) for t in np.linspace(.0, .995, 17)], .0052, 4, "cloth", T(HEMP, .72), cap=False) for j in range(n)]
    ring(k, (0, -.055, 0), .052, .013, lay="cloth", tint=T(HEMP, .6), m=14, s=6); rope(k, [(-.04, -.06, 0), (-.10, .05, 0), (-.06, .16, 0), (.04, .17, 0), (.10, .06, 0), (.04, -.06, 0)], .010, T(HEMP, .8)); [k.lump(.017, "metal", IRON, j, .06, 7) or k.S[False][-1][0].__iadd__(f(j / 6 * 6.283, .99) - V(0, .01, 0)) for j in range(6)]; return k
@part
def lenta():                                # қызыл лента: түйіні (0,0,0)
    k = Kit(446); C = (.86, .085, .065)
    for s in (-1, 1):
        k.sheet(lambda u, v: V(s * (.012 + .062 * math.sin(u * math.pi) * 1.0 + .0 * v), .012 + .034 * math.sin(u * 2 * math.pi) * (1 if u < .5 else 1), (v - .5) * .030 * (.35 + .65 * math.sin(u * math.pi))), 12, 2, "cloth", C, out=None, two=True); k.sheet(lambda u, v: V(s * (.004 + u * .042 + .010 * math.sin(u * 7)), -.004 - u * (.135 if s > 0 else .105), (v - .5) * .028 * (.5 + .5 * min(1, u * 4)) + .008 * math.sin(u * 9 + s)), 10, 2, "cloth", T(C, .9), wave=lambda u, v: .05 * u, two=True)
    k.lump(.013, "cloth", T(C, .85), 3, .1, 8, (1, .9, 1.3)); return k
@part
def ysqyryq():                              # аңшының сүйек ысқырығы, x бойымен 9 см
    k = Kit(447); k.tube([(-.045, 0, 0), (-.02, .001, 0), (.02, .001, 0), (.045, -.002, 0)], [.0105, .0092, .0095, .0115], 10, "bone", (1.25, 1.15, .95)); [k.lathe([(.0036, .0092), (0, .0092)], 7, "leather", (.12, .10, .08), cap=False) or k.S[False][-1][0].__iadd__(V(x, 0, 0)) for x in (-.012, .004, .020)]; band(k, .0115, -.004, .004, .002, "gold", BRASS, 12); k.S[False][-1][0][:] = k.S[False][-1][0][:, [1, 0, 2]] + V(-.036, 0, 0); return k
@part
def sadaq():                                # Қайсардың садағы: сабы (0,0,0), y бойымен, адырнасы -Z жақта
    k = Kit(448); y = np.linspace(-1, 1, 25); C = [V(0, t * .70, -.030 + .165 * (1 - abs(t) ** 1.7) - (.035 * max(0, abs(t) - .86) / .14)) - V(0, 0, .135) for t in y]; k.tube(C, [.0145 * (1 - .62 * abs(t) ** 1.6) for t in y], 8, "log", (.92, .66, .42)); k.tube(C[10:15], .0185, 10, "leather", HIDE, cap=False); [lash(k, C[j], C[j + 1], .0125, T(HEMP, .7), .0035) for j in (4, 19)]; k.tube([C[0] + V(0, .012, 0), C[-1] - V(0, .012, 0)], .0016, 4, "cloth", (1.3, 1.25, 1.1), cap=False); return k
# ------------------------------------------------ түстегі үйлер
@part
def dastarqan():                            # Бота мен Қайсардың үстелі: екі кесе көже, нан, шам
    k = Kit(450); r = k.r; planks(k, -.36, .36, -.58, .58, .715, .034, .145, OAK, .006, .012)
    for x in (-.29, .29):
        for z in (-.48, .48): stick(k, (x, 0, z), (x * .97, .70, z * .97), .058, .058, "log", T(OAK, .82), .008)
        stick(k, (x, .655, -.48), (x, .655, .48), .026, .075, "log", T(OAK, .8), .005)
    for z in (-.48, .48): stick(k, (-.29, .655, z), (.29, .655, z), .026, .075, "log", T(OAK, .8), .005)
    for z in (-.36, .36):
        with k.at(.10 * np.sign(z), .733, z): k.lathe([(0, 0), (.040, 0), (.046, .010), (.078, .046), (.088, .068), (.082, .068), (.06, .030), (0, .022)], 18, "plaster", (.62, .74, .80), cap=False); k.lathe([(.075, .054), (0, .056)], 16, "bone", (1.15, .82, .42), cap=False); stick(k, (.02, .062, .0), (.135, .092, .03), .013, .006, "log", (1.1, .86, .6), .002)
    with k.at(-.13, .735, .02, yaw=24): k.lathe([(0, 0), (.095, .004), (.115, .036), (.088, .074), (.0, .088)], 16, "bone", (1.0, .70, .40), squash=.8); [stick(k, (x, .078, -.05), (x + .018, .078, .05), .009, .009, "bone", (1.3, 1.05, .72), .002) for x in (-.045, 0, .045)]
    with k.at(.17, .733, -.02): k.lathe([(0, 0), (.050, 0), (.052, .008), (.016, .014), (.014, .030), (0, .030)], 14, "metal", IRON, cap=False); k.lathe([(.0145, .028), (.0140, .105), (.006, .112), (0, .112)], 9, "bone", (1.2, 1.12, .92)); flame(k, 0, .112, 0, .052)
    k.lamp(.17, .90, -.02, e=.6); return k
@part
def oryndyq():
    k = Kit(451); k.lathe([(0, .405), (.165, .405), (.178, .414), (.178, .436), (.170, .444), (0, .446)], 18, "log", OAK, cap=False)
    for a in (.785, 2.356, 3.927, 5.498): stick(k, (math.cos(a) * .165, 0, math.sin(a) * .165), (math.cos(a) * .105, .41, math.sin(a) * .105), .036, .036, "log", T(OAK, .85), .007)
    [stick(k, (math.cos(a) * .142, .17, math.sin(a) * .142), (math.cos(a + 1.571) * .142, .17, math.sin(a + 1.571) * .142), .020, .020, "log", T(OAK, .8), .004) for a in (.785, 2.356, 3.927, 5.498)]; return k
@part
def tabal():                                # жалғыз тұрған есік: ішінен жылы жарық түседі. Алды +Z
    k = Kit(452); r = k.r
    for s in (-1, 1): stick(k, (s * .62, 0, 0), (s * .62, 2.22, 0), .17, .20, "log", T(OAK, .85), .018); k.block(s * .62 - .16, s * .62 + .16, -.02, .16, -.18, .20, "rock", (.82, .80, .76), .02, int(s) + 3)
    stick(k, (-.86, 2.30, 0), (.86, 2.30, 0), .19, .22, "log", T(OAK, .9), .018); planks(k, -.52, .52, -.06, .30, .025, .05, .20, T(OAK, .7), .008, .02, "x")
    for z in (-1, 1): [stick(k, (-1.02, 2.78 - .135 * j, z * (.06 + .15 * j)), (1.02, 2.78 - .135 * j, z * (.06 + .15 * j)), .20, .035, "log", T(OAK, r.uniform(.6, .8)), .008, up=(0, 1, z * .9)) for j in range(4)]
    k.poly([(-.53, .05, -.03), (.53, .05, -.03), (.53, 2.20, -.03), (-.53, 2.20, -.03)], "glow", (.80, .42, .15), out=(0, 0, 1)); k.poly([(-.53, .05, -.05), (.53, .05, -.05), (.53, 2.20, -.05), (-.53, 2.20, -.05)], "glow", (.80, .42, .15), out=(0, 0, -1))
    with k.at(-.53, .05, .06, yaw=-122): [stick(k, (.086 + .172 * j, .0, 0), (.086 + .172 * j, 2.13, 0), .166, .045, "log", T(OAK, r.uniform(.8, 1.05)), .007) for j in range(6)]; [stick(k, (.02, y, .034), (1.0, y, .034), .10, .028, "log", T(OAK, .7), .006) for y in (.35, 1.75)]; ring(k, (.92, 1.05, .045), .045, .008, (0, 0, 1), "metal", IRON)
    k.tube([(.62, 2.02, .12), (.62, 2.06, .26), (.62, 2.0, .30)], .010, 6, "metal", IRON)
    with k.at(.62, 1.995, .30): lamp_(k, .95)
    k.lamp(.62, 1.85, .30, e=.7); return k
@part
def shana():                                # Гүлімайдың баладағы шанасы
    k = Kit(453)
    for s in (-1, 1): k.tube([(s * .21, .015, -.52), (s * .21, .012, .30), (s * .21, .05, .46), (s * .21, .17, .58), (s * .21, .27, .56)], [.018, .018, .017, .015, .012], 7, "log", (1.1, .86, .6)); [stick(k, (s * .21, .02, z), (s * .19, .17, z), .026, .026, "log", OAK, .005) for z in (-.38, .0, .30)]
    [stick(k, (x, .185, -.50), (x, .185, .40), .075, .018, "log", (.42, .62, .86), .005) for x in (-.165, -.055, .055, .165)]; [stick(k, (-.22, .165, z), (.22, .165, z), .035, .022, "log", OAK, .005) for z in (-.38, .30)]; rope(k, [(-.21, .26, .56), (-.10, .10, .80), (.0, .02, .92), (.10, .10, .80), (.21, .26, .56)], .009, (1.4, .45, .35)); return k
@part
def aqqala():                               # аққала: иілген мұрны бар, басында шелек
    k = Kit(454); [(k.lump(q, "snow", (1.2, 1.24, 1.32), i, .05, 18, (1, .92, 1)), k.S[False][-1][0].__iadd__(V(0, y, 0))) for i, (q, y) in enumerate(((.44, .36), (.31, .92), (.21, 1.33)))]; k.tube([(0, 1.34, .19), (0, 1.33, .30), (.012, 1.315, .40)], [.026, .017, .003], 8, "bone", (1.6, .62, .14)); [(k.lump(.021, "rock", (.12, .12, .12), 5, .05, 7), k.S[False][-1][0].__iadd__(V(*p))) for p in ((-.07, 1.40, .185), (.07, 1.40, .185), (0, 1.02, .30), (0, .88, .315), (0, .52, .42))]; k.lathe([(.155, 1.49), (.128, 1.70), (0, 1.70)], 14, "metal", IRON, cap=False); ring(k, (0, 1.49, 0), .156, .007, lay="metal", tint=IRON); [k.tube([(s * .27, .98, 0), (s * .48, 1.12, .04), (s * .60, 1.30, .02)], [.013, .010, .005], 5, "bark", (.6, .5, .42)) for s in (-1, 1)]; k.lathe([(.225, 1.10), (.235, 1.14), (.21, 1.17)], 16, "cloth", (1.4, .30, .22), cap=False); return k
