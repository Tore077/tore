"""Сыбыр орманының заттары (1-тараудың төртінші бөлігі, world/agash.gd): мүк басқан шай үстелі, өрілген қақпа, Сәуленің шамы, тамыр ұя, қарттардың орны."""
from props_f import *
PARTS = {}
def part(f): PARTS[f.__name__] = f; return f
def many(base, fn, n):
    for i in range(n): PARTS[f"{base}{i}"] = (lambda i: lambda: fn(i))(i)
MOSS, LEAF, ROOT, ASHW = V(.60, .88, .30), V(.50, .95, .30), V(.96, .90, .82), V(1.02, .94, .80)
def leafs(k, P, D_, L=.11, w=.030, tint=LEAF, seg=2, wave=.25):
    """Бұтақтағы жапырақтар: P түбі, D_ бағыты."""
    P, D_ = np.asarray(P, float).reshape(-1, 3), np.asarray(D_, float).reshape(-1, 3); r = k.r; n = len(P); D_ = D_ / np.maximum(np.linalg.norm(D_, axis=1, keepdims=True), 1e-9); W = np.cross(D_, r.normal(size=(n, 3))); W /= np.maximum(np.linalg.norm(W, axis=1, keepdims=True), 1e-9)
    blades(k, P, D_, W * w * r.uniform(.7, 1.3, (n, 1)), L * r.uniform(.6, 1.35, n), V(0, -.35, 0) + r.normal(0, .18, (n, 3)), "grass", np.asarray(tint) * r.uniform(.6, 1.25, (n, 1)) * r.uniform(.92, 1.08, (n, 3)), wave, seg)
def moss(k, P, r0=.12, tuft=14, h=.05, tint=MOSS, flat=.30):
    """Мүк: жалпақ жастықшалар, үстінде қысқа түк."""
    r = k.r
    for i, p in enumerate(P):
        q = r0 * r.uniform(.6, 1.4)
        with k.at(*p, yaw=r.uniform(0, 360)): k.lump(q, "forest", tint * r.uniform(.75, 1.15), int(r.integers(0, 90)), .24, 10, (1, flat, r.uniform(.6, 1.)))
        if tuft:
            a, d = r.uniform(0, 6.28, tuft), q * np.sqrt(r.random(tuft)) * .95; B = np.stack([p[0] + np.cos(a) * d, p[1] + q * flat * .75 * np.sqrt(np.maximum(1 - (d / q) ** 2, 0)), p[2] + np.sin(a) * d], 1); Dn = r.normal(0, .35, (tuft, 3)) + V(0, 1, 0); blades(k, B, Dn / np.linalg.norm(Dn, axis=1, keepdims=True), np.stack([np.cos(a + 1), a * 0, np.sin(a + 1)], 1) * .0045, r.uniform(.5, 1.2, tuft) * h, r.normal(0, .3, (tuft, 3)), "grass", tint * r.uniform(.8, 1.5, (tuft, 1)), .02, 2)
def flo(k, c, n=(0, 1, 0), s=.016, col=(1.5, 1.4, 1.1)):
    """Бес күлтелі ұсақ гүл."""
    n = V(*n) / np.linalg.norm(n); x = np.cross(n, (0, 0, 1) if abs(n[2]) < .9 else (1, 0, 0)); x /= np.linalg.norm(x); y = np.cross(n, x); a = np.arange(5) * 1.2566 + k.r.uniform(0, 6); d = np.cos(a)[:, None] * x + np.sin(a)[:, None] * y; w = np.cross(n, d)
    for e, q, b in zip(d, w, a): k.poly([V(*c) + e * s * .12 - q * s * .10, V(*c) + e * s * .75 - q * s * .42 + n * s * .25, V(*c) + e * s * 1.08 + n * s * .28, V(*c) + e * s * .75 + q * s * .42 + n * s * .25, V(*c) + e * s * .12 + q * s * .10], "cloth", T(col, k.r.uniform(.85, 1.1)), out=n); k.poly([V(*c) + e * s * .12 - q * s * .10, V(*c) + e * s * .75 - q * s * .42 + n * s * .24, V(*c) + e * s * 1.08 + n * s * .27, V(*c) + e * s * .75 + q * s * .42 + n * s * .24, V(*c) + e * s * .12 + q * s * .10], "cloth", T(col, .7), out=-n)
    dome(k, V(*c) + n * s * .05, n, s * .24, "cloth", (1.5, 1.05, .25), 6)
def root(k, a, b, r0, r1, sag=.0, n=9, wob=.06, m=9, tint=ROOT, lay="bark"):
    """Иір-қиыр тамыр: a-дан b-ға дейін."""
    a, b = V(*a), V(*b); t = np.linspace(0, 1, n); L = np.linalg.norm(b - a); o = k.r.uniform(0, 9, 3); q = np.stack([np.sin(t * (5 + i) + o[i]) for i in range(3)], 1) * wob * L * np.sin(t * np.pi)[:, None]; p = a + (b - a) * t[:, None] + q + V(0, 1, 0) * (sag * np.sin(t * np.pi))[:, None]; k.tube(p, r0 + (r1 - r0) * t, m, lay, tint * k.r.uniform(.9, 1.06)); return p
def sapling(k, base, H, r0=.030, n=7, leaf=26, L=.13, bend=(0, 0)):
    """Жас ағаш."""
    r = k.r; t = np.linspace(0, 1, 10); b = V(*base); p = b + np.stack([bend[0] * t ** 2 + .05 * np.sin(t * 7), H * t, bend[1] * t ** 2 + .05 * np.cos(t * 6) - .05], 1); k.tube(p, r0 * (1 - .78 * t), 8, "bark", ROOT * 1.05)
    for i in range(n):
        u = .34 + .62 * i / (n - 1); c = V(*[np.interp(u, t, p[:, j]) for j in range(3)]); a = i * 2.4 + r.uniform(-.4, .4); l = H * (.34 - .20 * u) * r.uniform(.8, 1.2); d = V(math.cos(a), .75, math.sin(a)); s = np.linspace(0, 1, 5)[:, None]; q = c + d * l * s + V(0, .14, 0) * l * s ** 2; k.tube(q, r0 * .42 * (1 - .75 * s[:, 0]), 5, "bark", ROOT); m = leaf; e = r.uniform(.25, 1.05, m); B = c + d * l * e[:, None] + V(0, .14, 0) * l * e[:, None] ** 2; leafs(k, B, r.normal(0, .8, (m, 3)) + d * .7 + V(0, .1, 0), L, L * .24)
    m = leaf; e = r.uniform(.7, 1., m); leafs(k, np.stack([np.interp(e, t, p[:, j]) for j in range(3)], 1), r.normal(0, .9, (m, 3)) + V(0, .6, 0), L, L * .24)
def egg(k, c, s, tint):
    c = V(*c); f = lambda u, v: c + V(math.cos(u * 6.2832) * math.sin(v * np.pi) * s * .76, -math.cos(v * np.pi) * s, math.sin(u * 6.2832) * math.sin(v * np.pi) * s * .76); k.sheet(f, 10, 7, "bone", tint, out="r")
def chair(k, seed=0):
    """Иілген шыбықтан өрілген орындық: отыратын жері .45, арқасы -Z жақта."""
    r = k.r; S = .21
    for x in (-S, S):
        for z in (-S, S): root(k, (x * 1.12, -.05, z * 1.12), (x, .45, z), .021, .019, wob=.03, m=8, tint=ASHW, lay="log")
        root(k, (x, .45, -S), (x * .82, 1.02, -S - .10), .020, .014, wob=.03, m=8, tint=ASHW, lay="log")
    for y in (.20, .43): [stick(k, (a, y, b), (c, y, d), .026, .022, "log", T(ASHW, .9), .006) for a, b, c, d in ((-S, -S, S, -S), (S, -S, S, S), (S, S, -S, S), (-S, S, -S, -S))]
    for i in range(9): x = -S + 2 * S * i / 8; stick(k, (x, .452 + .004 * (i % 2), -S - .02), (x, .452 - .004 * (i % 2), S + .03), .040, .016, "log", T(ASHW, r.uniform(.8, 1.1)), .005)
    for i in range(5): u = (i + 1) / 6; stick(k, (-S * (1 - .14 * u), .50 + .44 * u, -S - .085 * u), (S * (1 - .14 * u), .50 + .44 * u, -S - .085 * u), .034, .012, "log", T(ASHW, r.uniform(.8, 1.1)), .004)
# ------------------------------------------------ Нәріннің шайы
@part
def shaiustel():                            # үстінің биіктігі .72; шыныаяқтағы ұя (+.34, .72, +.30)
    k = Kit(501); r = k.r
    with k.detail():
        k.lathe([(.0, .665), (.62, .668), (.665, .682), (.672, .702), (.655, .720), (0, .722)], 30, "log", ASHW, cap=False); [stick(k, (x, .7225, -math.sqrt(.62 ** 2 - x * x)), (x, .7225, math.sqrt(.62 ** 2 - x * x)), .004, .003, "log", T(ASHW, .35), .001) for x in np.linspace(-.5, .5, 7)]
        for i in range(3): a = i * 2.094 + .3; root(k, (math.cos(a) * .62, -.10, math.sin(a) * .62), (math.cos(a + .5) * .12, .67, math.sin(a + .5) * .12), .050, .036, .0, 11, .09, 10)
        for i in range(9): a = r.uniform(0, 6.28); b = a + r.uniform(-.7, .7); root(k, (math.cos(a) * r.uniform(.7, 1.1), -.05, math.sin(a) * r.uniform(.7, 1.1)), (math.cos(b) * .655, r.uniform(.45, .715), math.sin(b) * .655), .022, .006, .05, 9, .10, 6)
        P = [(math.cos(a) * d, .722, math.sin(a) * d) for a, d in zip(r.uniform(0, 6.28, 26), .62 * np.sqrt(r.random(26))) if math.hypot(math.cos(a) * d - .34, math.sin(a) * d - .30) > .13 and math.hypot(math.cos(a) * d + .05, math.sin(a) * d + .08) > .16]; moss(k, P, .085, 22, .035); moss(k, [(math.cos(a) * .66, .69, math.sin(a) * .66) for a in np.linspace(0, 6.1, 13) + r.uniform(-.2, .2, 13)], .075, 16, .04, flat=.55)
        [flo(k, (p[0], .757, p[2]), (.1, 1, .1), .017, c) for p, c in zip(P[::3], [(1.5, 1.4, 1.1), (1.2, 1.1, 1.7), (1.5, 1.35, .7)] * 9)]
        with k.at(-.05, .722, -.08, yaw=205):          # шәйнек
            k.lathe([(.055, 0), (.085, .012), (.108, .050), (.106, .090), (.078, .125), (.050, .134)], 20, "bone", (.72, .82, .74), cap=False); k.lathe([(.056, .134), (.050, .146), (.020, .156), (.012, .160), (.016, .172), (.008, .182), (0, .184)], 16, "bone", (.66, .76, .68), cap=False); k.tube([(.095, .055, 0), (.135, .070, 0), (.155, .105, 0), (.178, .125, 0)], [.022, .018, .013, .011], 9, "bone", (.72, .82, .74)); ring(k, (-.120, .075, 0), .045, .009, (0, 0, 1), "bone", (.72, .82, .74)); moss(k, [(-.03, .135, .04), (-.06, .11, -.04)], .035, 12, .03)
        for i, (x, z) in enumerate([(.34, .30), (.42, -.18), (-.38, .26), (-.42, -.22), (.02, .44)]):
            with k.at(x, .722, z): k.lathe([(.022, 0), (.026, .010), (.044, .035), (.048, .066), (.045, .067), (.040, .038), (0, .016)], 16, "bone", (.78, .86, .80) if i else (.80, .74, .62), cap=False); i and k.lathe([(.040, .044), (0, .044)], 14, "dirt", (.55, .62, .30), cap=False)
            if i in (1, 3): moss(k, [(x + .03, .722, z + .03)], .04, 10, .03)
        x, z = .34, .30
        for i in range(70): a = r.uniform(0, 6.28); b = a + r.uniform(.5, 1.3); q = r.uniform(.036, .062); y = .722 + r.uniform(.060, .088); k.tube([(x + math.cos(a) * q, y, z + math.sin(a) * q), (x + math.cos((a + b) / 2) * q * 1.12, y + .006, z + math.sin((a + b) / 2) * q * 1.12), (x + math.cos(b) * q, y + r.uniform(-.008, .008), z + math.sin(b) * q)], .0016, 4, "thatch", (1., .88, .62))
        [egg(k, (x + math.cos(a) * .019, .722 + .078, z + math.sin(a) * .019), .0165, (.55, .95, 1.15)) for a in (0, 2.1, 4.2)]
    return k
@part
def oryn(): k = Kit(502); chair(k); moss(k, [(.16, .455, .14), (-.17, .455, -.10), (.2, .95, -.30), (-.18, .03, .22), (.2, .02, -.2)], .07, 18, .04); return k          # Нәріннің орындығы
@part
def agoryn():                               # арасынан ағаш өсіп шыққан орындық
    k = Kit(503)
    with k.detail(): chair(k); sapling(k, (.03, -.1, .02), 2.35, .034, 8, 30, .13, (.10, .22)); moss(k, [(.15, .455, -.12), (-.14, .455, .15), (.05, .46, .03), (.25, .0, .2), (-.24, .0, -.1)], .08, 20, .04)
    return k
@part
def shybyq(): k = Kit(504); sapling(k, (0, -.1, 0), 3.3, .045, 10, 34, .16, (.2, -.3)); return k          # қайықтың ішінен өскен ағаш
# ------------------------------------------------ қақпа
GW = 12.3
@part
def qaqpa():
    """Кешіккендер қақпасының бір жағы: топсасы x=0, +x жаққа жабылады. Тірі бұтақтан өрілген. Үш шамы қақпаның бетінде (qozsha)."""
    k = Kit(510); r = k.r; top = lambda x: 5.6 + 4.6 * (x / GW) ** .8; X = np.linspace(.35, GW - .12, 15)
    for i, x in enumerate(X):
        y = np.linspace(-.4, top(x), 13); s = 1 if i % 2 else -1; z = .17 * np.sin((y / 1.15 + i) * np.pi) + .05 * s; xx = x + .13 * np.sin(y * 1.1 + i * 2.); q = .22 if i in (0, 14) else r.uniform(.085, .15); k.tube(np.stack([xx, y, z], 1), q * (1 - .35 * np.clip(y / 10, 0, 1)), 9, "bark", ROOT * r.uniform(.85, 1.08))
    for j, y in enumerate(np.arange(.45, 9.4, .72)):
        x0 = 0. if y < 5.6 else ((y - 5.6) / 4.6) ** 1.25 * GW; x = np.linspace(x0, GW, max(6, int((GW - x0) * 2.2))); k.tube(np.stack([x, y + .16 * np.sin(x * .9 + j * 1.7), .19 * np.sin((x / .86 + j) * np.pi)], 1), r.uniform(.07, .125), 8, "bark", ROOT * r.uniform(.8, 1.05))
    x = np.linspace(0, GW, 20); k.tube(np.stack([x, np.array([top(q) for q in x]) + .1, 0 * x + .05 * np.sin(x * 2)], 1), .20, 10, "bark", ROOT)
    with k.detail():
        for j in range(16):                  # шырмауық
            a = V(r.uniform(.3, GW), 0, 0); b = V(np.clip(a[0] + r.uniform(-4, 4), .3, GW - .3), 0, 0); a[1], b[1] = r.uniform(0, 2), top(b[0]) * r.uniform(.6, 1.); t = np.linspace(0, 1, 15); s = (-1) ** j; p = a + (b - a) * t[:, None] + np.stack([.5 * np.sin(t * 9 + j), .2 * np.sin(t * 13), s * (.27 + .06 * np.sin(t * 20))], 1); k.tube(p, .026, 5, "bark", ROOT * .8); m = 46; e = r.random(m); B = np.stack([np.interp(e, t, p[:, c]) for c in range(3)], 1); leafs(k, B, r.normal(0, .7, (m, 3)) + V(0, .1, s * .8), .26, .060, LEAF * .85)
        moss(k, [(r.uniform(0, GW), r.uniform(.0, .8), r.choice([-1, 1]) * .2) for _ in range(16)], .22, 14, .09, flat=.5)
    return k
@part
def qozsha():                               # қақпадағы шам: сақина тамыр, ортасында күңгірт шыны. Қарайтын жағы +Z
    k = Kit(511); r = k.r
    for i in range(3): a = np.linspace(0, 6.2832, 25); q = .40 + .035 * np.sin(a * 5 + i * 2.1); k.tube(np.stack([np.cos(a) * q, np.sin(a) * q, .05 * np.cos(a * 5 + i * 2.1) + .02], 1), .045, 8, "bark", ROOT * (.9 + .08 * i), cap=False)
    G = lambda u, v: V(math.cos(u * 6.2832) * v * .37, math.sin(u * 6.2832) * v * .37, .10 * math.sqrt(max(0, 1 - v * v)) + .01); k.sheet(G, 20, 6, "glass", (.20, .26, .20), out=(0, 0, 1)); leafs(k, [(math.cos(a) * .45, math.sin(a) * .45, .05) for a in np.linspace(0, 6.1, 14)], [(math.cos(a), math.sin(a), .6) for a in np.linspace(0, 6.1, 14)], .17, .042); return k
@part
def qozjaryq(): k = Kit(512); G = lambda u, v: V(math.cos(u * 6.2832) * v * .375, math.sin(u * 6.2832) * v * .375, .105 * math.sqrt(max(0, 1 - v * v)) + .016); k.sheet(G, 20, 6, "glow", (1.35, 1.0, .48), out=(0, 0, 1)); return k          # соның жанғандағы беті
# ------------------------------------------------ қолдағы заттар
@part
def qarmaq():                               # Арманның қармағы: ұстайтын жері (0,0,0), ұшы +Y
    k = Kit(520); t = np.linspace(0, 1, 12); p = np.stack([.10 * t ** 3, -.35 + 2.75 * t, 0 * t], 1); k.tube(p, .0125 * (1 - .78 * t), 8, "log", T(OAK, .95)); helix(k, [(0, -.30, 0), (0, -.1, 0), (0, .10, 0)], .0045, .012, "leather", HIDE, .0095, 5, 0, 10); [ring(k, (np.interp(u, t, p[:, 0]) + .012, np.interp(u, t, p[:, 1]), 0), .010, .0022, (0, 1, 0)) for u in (.45, .65, .82, .99)]
    a, b = V(.10 + .012, 2.38, 0), V(.012, .42, .035); s = np.linspace(0, 1, 10)[:, None]; k.tube(a + (b - a) * s + V(.07, 0, .03) * np.sin(s * np.pi), .0014, 4, "cloth", (1.3, 1.3, 1.2)); k.lathe([(0, .395), (.016, .405), (.020, .425), (.012, .448), (.004, .470), (0, .472)], 10, "paint", (1.35, .25, .12), cap=False) if 0 else None
    with k.at(.012, .40, .035): k.lathe([(0, -.03), (.014, -.018), (.018, 0)], 10, "bone", (1.2, 1.15, 1.), cap=False); k.lathe([(.018, 0), (.012, .022), (.003, .05), (0, .052)], 10, "bone", (1.25, .22, .12), cap=False)
    return k
@part
def naiza():                                # элф күзетшісінің найзасы: ұстайтын жері (0,0,0), ұшы +Y
    k = Kit(521); k.tube([(0, -1.15, 0), (.006, -.4, 0), (-.004, .4, 0), (0, 1.02, 0)], [.014, .0165, .016, .0125], 9, "log", ASHW); k.lathe([(0, -1.20), (.010, -1.17), (.017, -1.13), (.016, -1.08)], 9, "metal", T(STEEL, .7), cap=False)
    for s in (-1, 1): k.sheet(lambda u, v, s=s: V((.034 * math.sin(min(1, u * 1.25) * math.pi) ** .8 * (1 - .15 * u) + .003) * (v * 2 - 1), 1.0 + .34 * u, s * .007 * (1 - abs(v * 2 - 1)) * (1 - u * .7)), 12, 4, "metal", STEEL, out=(0, 0, s))
    helix(k, [(0, .88, 0), (0, .96, 0), (0, 1.03, 0)], .0045, .014, "gold", BRASS, .0095, 5, 0, 10); leafs(k, [(0, .90, 0)] * 6, [(math.cos(a), -.7, math.sin(a)) for a in np.linspace(0, 5.2, 6)], .13, .016, LEAF * .9); return k
@part
def saulesham():                            # Сәуленің шамы: шыбықтан өрілген, сақинасының үсті (0,0,0), оттың орны (0,-.245,0)
    k = Kit(522); r = k.r; k.lathe([(0, -.315), (.050, -.313), (.056, -.305), (.054, -.292), (0, -.290)], 14, "log", T(OAK, .8), cap=False); k.lathe([(.026, -.290), (.025, -.245), (0, -.243)], 10, "bone", (1.25, 1.08, .74), cap=False)
    for i in range(8):
        a = i / 8 * 6.2832; t = np.linspace(0, 1, 9); R_ = .052 + .040 * np.sin(t * np.pi) ** .8 - .028 * t; w = a + .35 * np.sin(t * np.pi) * (1 if i % 2 else -1); k.tube(np.stack([np.cos(w) * R_, -.303 + .232 * t, np.sin(w) * R_], 1), .0042, 6, "log", T(OAK, 1. if i % 2 else .8))
    for y, R_ in ((-.235, .084), (-.150, .082)): ring(k, (0, y, 0), R_, .0035, lay="log", tint=T(OAK, .7), m=20)
    k.lathe([(.045, -.078), (.040, -.068), (.014, -.050), (.010, -.034), (0, -.033)], 12, "log", T(OAK, .85), cap=False); ring(k, (0, -.019, 0), .019, .0035, (0, 0, 1)); [flo(k, (math.cos(a) * .084, -.150, math.sin(a) * .084), (math.cos(a), .3, math.sin(a)), .017, (1.5, 1.15, .45)) for a in (.4, 2.5, 4.6)]; k.tube([(.02, -.06, 0), (.05, -.10, .02), (.055, -.15, .03)], .0028, 4, "cloth", (1.1, .3, .2)); return k
@part
def elfqys():                               # ағаштан ойған элф қыз, 15 см, табаны y=0
    k = Kit(523); c = T(OAK, 1.1); k.lathe([(.030, 0), (.034, .006), (.026, .050), (.016, .088), (.019, .098), (.008, .106)], 12, "log", c, squash=.8, cap=False); k.lathe([(0, .103), (.014, .108), (.021, .124), (.018, .140), (.008, .149), (0, .150)], 12, "log", c, cap=False)
    for s in (-1, 1): k.tube([(s * .018, .126, 0), (s * .028, .136, .004), (s * .037, .150, .009)], [.0055, .004, .001], 5, "log", c); k.tube([(s * .018, .092, 0), (s * .026, .070, -.006), (s * .016, .055, -.018)], .0045, 6, "log", c); dome(k, (s * .0075, .127, -.0195), (0, 0, -1), .0024, "log", T(OAK, .2), 6)
    k.sheet(lambda u, v: V(math.sin((v - .5) * 3.6) * (.0235 + .004 * u), .150 - .085 * u - .006 * (2 * v - 1) ** 2, .006 + math.cos((v - .5) * 3.6) * (.0215 + .006 * u)), 6, 9, "log", T(OAK, .55), two=True, out=(0, 0, 1)); return k
@part
def taiaq(): k = Kit(524); t = np.linspace(0, np.pi * .9, 8); p = [(0, -.93, 0), (.004, -.6, 0), (-.005, -.3, 0), (0, -.03, 0)] + [(0, -.03 + .045 * math.sin(a) + .01, .045 - .045 * math.cos(a)) for a in t[1:]]; k.tube(p, [.0135, .0125, .012, .013] + [.0135] * 7, 9, "log", T(OAK, .8)); return k          # қарт Сәуленің таяғы: ұстайтын жері (0,0,0)
# ------------------------------------------------ тоғай мен ұя
@part
def agashoryn():                            # атсыз ағаштың түбіндегі орын: z бойымен, отыратын жері .46
    k = Kit(530); r = k.r; n = 12
    f = lambda u, v: V(math.cos(v * np.pi) * .24 * (1 + .05 * math.sin(u * 17)), .46 - math.sin(v * np.pi) * .21 * (1 + .06 * math.sin(u * 13 + 2)), (u - .5) * 1.9); k.sheet(f, 14, n, "bark", ROOT * .95, out="r"); stick(k, (0, .452, -.95), (0, .452, .95), .475, .020, "log", T(ASHW, .95), .006); [k.sheet(lambda u, v, s=s: V(math.cos(v * np.pi) * .24 * u, .46 - math.sin(v * np.pi) * .21 * u, s * .95), 3, n, "ends", T(ASHW, .9), out=(0, 0, s)) for s in (-1, 1)]
    for z in (-.62, .62):
        with k.at(0, .10, z, yaw=r.uniform(-20, 20)): k.lump(.24, "rock", (.85, .88, .80), int(z * 9 + 20), .2, 14, (1.1, .75, .8), cut=5)
    moss(k, [(.18, .44, -.7), (-.2, .43, .5), (.1, .46, .85), (.2, .2, -.55), (-.18, .2, .62)], .11, 24, .045); return k
@part
def tamyrua():                              # Мәңгі ағаштың тамыр ұясы: алды +X жаққа ашық, түбінің биіктігі .34
    k = Kit(531); r = k.r; S = lambda t, a=.25: np.sin(np.clip(t, .0, 1) * np.pi) ** a; DARK = V(*ROOT) * (.78, .76, .78)
    floor = lambda d: .325 + .05 * (d / .5) ** 2 + .20 * np.clip((d - .5) / .36, 0, 1) ** 2
    # Өрілген қабырғасы: ұзын жіңішке тамырлар айнала оралған, екі ұшы да үшкір
    for i in range(64):
        h = (i + r.random()) / 64; a0 = r.uniform(0, 6.2832); t = np.linspace(0, 1, 26); a = a0 + t * r.uniform(1.3, 3.1) * (1 if i % 3 else -1); o = r.uniform(0, 9, 3)
        R_ = .66 + .30 * math.sin(math.pi * (.22 + .66 * (1 - h))) + .035 * np.sin(t * 9 + o[0]) + r.uniform(-.03, .04); y = (.02 + .56 * h) * (1 - .17 * np.cos(a)) + .030 * np.sin(t * 7 + o[1]) + .018 * np.sin(t * 17 + o[2])
        k.tube(np.stack([np.cos(a) * R_, y, np.sin(a) * R_], 1), np.maximum(r.uniform(.013, .036) * S(t, .55), .0025), 7, "bark", DARK * r.uniform(.72, 1.18))
    for i in range(46):                     # жиегінен шығып тұрған шыбықтар
        a = r.uniform(0, 6.2832); R_ = r.uniform(.72, .90); y = r.uniform(.30, .58) * (1 - .17 * math.cos(a)); d = V(math.cos(a + r.normal(0, .9)), r.uniform(.0, .7), math.sin(a + r.normal(0, .9))); L = r.uniform(.12, .30); t = np.linspace(0, 1, 6)[:, None]; k.tube(V(math.cos(a) * R_, y, math.sin(a) * R_) + d * L * t + V(0, -.10, 0) * L * t ** 2, .008 * (1 - .8 * t[:, 0]), 5, "bark", DARK * r.uniform(.7, 1.2))
    # Арт жағынан иіліп, ұяны саусақтай жауып тұрған тірі тамырлар
    for i in range(9):
        a = math.pi + (i - 4) * .36 + r.uniform(-.06, .06); c = V(math.cos(a), 0, math.sin(a)); s = V(-c[2], 0, c[0]); H = r.uniform(1.15, 1.62) - .10 * abs(i - 4); t = np.linspace(0, 1, 26); o = r.uniform(0, 6, 2)
        d = np.interp(t, [0, .25, .5, .68, .84, 1], [r.uniform(2.3, 2.9), 1.72, 1.16, .95, .74, r.uniform(.30, .46)]); y = np.interp(t, [0, .25, .5, .68, .84, 1], [-.35, .06, .55 * H, .92 * H, H, .90 * H])
        for _ in range(3): d[1:-1] = (d[:-2] + d[1:-1] * 2 + d[2:]) / 4; y[1:-1] = (y[:-2] + y[1:-1] * 2 + y[2:]) / 4
        p = c * d[:, None] + V(0, 1, 0) * y[:, None] + s * (.10 * np.sin(t * 6 + o[0]) * S(t, 1) + .04 * np.sin(t * 15 + o[1]))[:, None]; q = r.uniform(.10, .15); w = q * (1 - t) ** .75 + .006; w *= 1 + .07 * np.sin(t * 31 + o[1]); k.tube(p, w, 12, "bark", DARK * r.uniform(.85, 1.1))
        for u in r.uniform(.42, .97, 7):    # жіңішке тармақтары салбырап тұрады
            j = int(u * 25); L = r.uniform(.14, .42); e = np.linspace(0, 1, 8)[:, None]; n = V(*r.normal(0, 1, 3)) * (1, .3, 1); n = n / np.linalg.norm(n); k.tube(p[j] + n * L * .45 * e + V(0, -1, 0) * L * e ** 1.6, .009 * (1 - .8 * e[:, 0]), 5, "bark", DARK * r.uniform(.8, 1.15))
        m = 46; u = r.uniform(.06, .74, m); B = np.stack([np.interp(u, t, p[:, j]) for j in range(3)], 1); B[:, 1] += np.interp(u, t, w) * .9; blades(k, B + r.normal(0, .02, (m, 3)) * (1, 0, 1), r.normal(0, .45, (m, 3)) + V(0, 1, 0), r.normal(0, 1, (m, 3)) * .0045, r.uniform(.03, .075, m), r.normal(0, .3, (m, 3)), "grass", V(*MOSS) * r.uniform(.7, 1.4, (m, 1)), .02, 2)
    # Екі жағынан жермен айналып келетін тамырлар
    for i in range(10):
        s = 1 if i % 2 else -1; t = np.linspace(0, 1, 24); a = math.pi - s * (.55 + t * r.uniform(1.25, 2.05)); d = np.interp(t, [0, .45, 1], [r.uniform(2.3, 3.0), r.uniform(1.10, 1.30), r.uniform(1.15, 1.75)]) + .05 * np.sin(t * 8 + i); q = r.uniform(.055, .105); k.tube(np.stack([np.cos(a) * d, -.25 + .33 * S(t, .6) - .06 * t, np.sin(a) * d], 1), q * (1 - t) ** .7 + .005, 9, "bark", DARK * r.uniform(.8, 1.1))
    # Іші: қалың жұмсақ мүк, арасында былтырғы ұсақ жапырақ
    k.lathe([(0, .315), (.25, .325), (.50, .362), (.66, .425), (.78, .50)], 36, "forest", V(*MOSS) * .62, cap=False); n = 5200; a, d = r.uniform(0, 6.2832, n), .80 * np.sqrt(r.random(n)); B = np.stack([np.cos(a) * d, floor(d) - .012 + .016 * np.sin(a * 5 + d * 19) * np.sin(d * 23), np.sin(a) * d], 1); D_ = r.normal(0, .42, (n, 3)) + V(0, 1, 0)
    blades(k, B, D_ / np.linalg.norm(D_, axis=1, keepdims=True), np.stack([np.cos(a * 7), a * 0, np.sin(a * 7)], 1) * .0042, r.uniform(.022, .060, n), r.normal(0, .35, (n, 3)), "grass", V(*MOSS) * r.uniform(.65, 1.5, (n, 1)), .02, 2)
    n = 210; a, d = r.uniform(0, 6.2832, n), .76 * np.sqrt(r.random(n)); D_ = r.normal(0, 1, (n, 3)) * (1, .22, 1); leafs(k, np.stack([np.cos(a) * d, floor(d) + .030, np.sin(a) * d], 1), D_, .058, .016, V(.95, .66, .20)); return k
def knot_path(n=90): t = np.linspace(0, 1, n); a = t * 6.2832 * 2.35; R_ = .62 * (1 - .80 * t); return np.stack([np.cos(a) * R_, np.sin(a) * R_, .20 * (1 - (R_ / .72) ** 2)], 1)
@part
def tuiin():                                # тамырдың түйіні: шиыршық өрнегі +Z жаққа қарайды, ортасы y=.95
    k = Kit(532); r = k.r; [root(k, (s * 2.6, -.5, -.3 + .2 * i), (s * .25, .95 + .2 * i, -.12), .30, .38, .35, 11, .05, 12) for i, s in enumerate((-1, 1))]; root(k, (.3, -.6, -2.2), (0, 1.1, -.2), .42, .36, .3, 10, .05, 12)
    with k.at(0, .95, 0): k.lump(.80, "bark", ROOT * .95, 7, .10, 26, (1, 1, .36)); p = knot_path(); k.tube(p * (1, 1, 1) + V(0, 0, .045), .055 * np.linspace(1, .6, len(p)), 8, "bark", ROOT * 1.08)
    moss(k, [(r.uniform(-1.6, 1.6), r.uniform(.1, .7), r.uniform(-.3, .25)) for _ in range(12)] + [(.3, 1.68, -.05), (-.25, 1.70, -.05)], .16, 22, .06); return k
@part
def tuiinjaryq(): k = Kit(533); p = knot_path(); k.tube(p + V(0, .95, .105), .020 * np.linspace(1, .6, len(p)), 6, "glow", (1.45, 1.05, .45)); return k          # сол өрнектің жанғаны
@part
def oshken():                               # ағаштың діңіндегі өшірілген ат: қабығы сыдырылған жері мен тырнақ іздері. Қарайтын жағы +Z, ортасы (0,0,0)
    k = Kit(536); r = k.r; e = lambda a: 1 + .10 * math.sin(a * 3 + 1) + .07 * math.sin(a * 7 + 2) + .05 * math.sin(a * 13); R_ = lambda u, v: V(math.cos(u * 6.2832) * .86 * e(u * 6.2832) * v, math.sin(u * 6.2832) * .36 * e(u * 6.2832 + 2) * v, .050 * (1 - v ** 6) - .05 * v ** 8 - .012 + .006 * math.sin(v * 9 + u * 40)); k.sheet(R_, 60, 10, "wood", T(ROOT, 1.02), out=(0, 0, 1))
    a = np.linspace(0, 6.2832, 41); k.tube([(math.cos(q) * .88 * e(q), math.sin(q) * .375 * e(q + 2), .020) for q in a], .034 + .010 * np.sin(a * 9), 7, "bark", ROOT * .9, cap=False)
    for i in range(6):                      # әріптердің орны: терең қазылып тасталған
        x = -.62 + i * .245
        for j in range(5): x0 = x + r.uniform(-.06, .06); y0 = r.uniform(.05, .20); k.tube([(x0 + .07, y0, .045), (x0 + .01, 0, .030), (x0 - .07, -y0, .045)], [.006, r.uniform(.011, .018), .005], 5, "wood", (.20, .13, .08))
    for i in range(7): y = r.uniform(-.22, .22); x = r.uniform(-.7, -.3); k.tube([(x, y, .046), (x + .45, y + r.uniform(-.05, .05), .032), (x + r.uniform(.8, 1.2), y + r.uniform(-.09, .09), .046)], [.004, r.uniform(.008, .013), .004], 5, "wood", (.16, .10, .06))
    return k
@part
def qartoryn():                             # қарттың тамырдан өскен орны: отыратын жері .48, қарайтын жағы -Z
    k = Kit(534); r = k.r
    for i in range(9): a = i / 9 * 6.2832 + .2; root(k, (math.cos(a) * r.uniform(.9, 1.3), -.3, math.sin(a) * r.uniform(.9, 1.3)), (math.cos(a) * .30, .40, math.sin(a) * .30), .11, .085, .12, 9, .07, 9)
    for i in range(7): a = math.pi * (.08 + .84 * i / 6); root(k, (math.cos(a) * .40, .30, math.sin(a) * .40), (math.cos(a) * .50, 1.30 + .55 * math.sin(a) + r.uniform(-.1, .1), .18 + math.sin(a) * .34), .075, .022, 0, 9, .07, 8)
    k.lathe([(0, .47), (.34, .465), (.42, .41), (.40, .25)], 20, "forest", MOSS * .85, cap=False); moss(k, [(math.cos(a) * d, .46, math.sin(a) * d) for a, d in zip(r.uniform(0, 6.28, 12), r.uniform(.1, .4, 12))] + [(math.cos(a) * .9, .05, math.sin(a) * .9) for a in r.uniform(0, 6.28, 10)], .14, 24, .055); return k
@part
def torgai():                               # қарттың иығына қонған құс: 13 см, табаны y=0, тұмсығы -Z
    k = Kit(535); c = (.62, .50, .36)
    with k.at(0, .062, 0, pitch=-22): k.sheet(lambda u, v: V(math.cos(u * 6.2832) * math.sin(v * np.pi) * .029, math.sin(u * 6.2832) * math.sin(v * np.pi) * .031, -math.cos(v * np.pi) * .050), 14, 9, "fur", c, out="r")
    k.sheet(lambda u, v: V(math.cos(u * 6.2832) * math.sin(v * np.pi) * .0205, .100 - math.cos(v * np.pi) * .0205, -.036 + math.sin(u * 6.2832) * math.sin(v * np.pi) * .0215), 12, 8, "fur", (1.15, .48, .20), out="r"); k.tube([(0, .098, -.054), (0, .096, -.068)], [.0052, .0008], 6, "bone", (.25, .22, .16)); k.sheet(lambda u, v: V((v - .5) * (.018 + .014 * u), .050 - .030 * u, .040 + .060 * u), 4, 3, "fur", T(c, .6), two=True, out=(0, 1, 0))
    for s in (-1, 1): dome(k, (s * .0165, .104, -.046), (s, 0, -.5), .0036, "glass", (.05, .05, .05), 7); k.tube([(s * .009, .036, 0), (s * .010, 0, -.006)], .0022, 4, "bone", (.5, .35, .25)); k.sheet(lambda u, v, s=s: V(s * (.0285 - .012 * u), .080 - .030 * v - .022 * u, -.018 + .072 * u), 4, 3, "fur", T(c, .72), two=True, out=(s, 0, 0))
    return k
def dalbar(i):
    """Шабыс кезінде жолға құлайтын ағаш: x бойымен 9 м, қалыңдығы адам тізесінен сәл жоғары."""
    k = Kit(540 + i); r = k.r; t = np.linspace(0, 1, 16); p = np.stack([(t - .5) * 9.5, .42 + .07 * np.sin(t * 8 + i), .12 * np.sin(t * 6 + i * 2)], 1); k.tube(p, .36 * (1 - .35 * t) + .03 * np.sin(t * 21), 14, "bark", (.52, .47, .42)); k.lathe([(0, 0)], 3, "bark") if 0 else None
    for j in range(7): u = r.uniform(.25, .95); c = V(*[np.interp(u, t, p[:, q]) for q in range(3)]); a = r.uniform(-.4, 3.5); d = V(.5, math.sin(a), math.cos(a)); root(k, c, c + d * r.uniform(.5, 1.3), .085 * (1.2 - u), .018, 0, 6, .08, 6, V(.42, .38, .34))
    return k
many("dalbar", dalbar, 2)
