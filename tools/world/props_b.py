"""Элфтер, гномдар, алыптар, желтабандар мен Шамшырақ халқының құрылыстары."""
from props_a import *
from props_a import _rock
from wyrm import smin, rcone, ell, surf, grad, thin
from bits import *
PARTS = {}
def part(f): PARTS[f.__name__] = f; return f
def variants(base, fn, n):
    for i in range(n): PARTS[f"{base}{i}"] = (lambda i: lambda: fn(i))(i)
# ------------------------------------------------ элфтер: иілген қабырға, жапырақ шатыр
def leafroof(k, L, W, y, lift, tint=(.62, .78, .52), droop=1., n=14):
    """Жапырақ пішінді шатыр: ұшы сүйір, арқасы көтеріңкі."""
    wd = lambda u: W / 2 * max(math.sin(math.pi * min(max(u, 0), 1) ** .82), 0) ** .62; sp = lambda u: y + lift * (.35 + .65 * math.sin(math.pi * (.18 + u * .62))) + lift * .55 * max(0, u - .8) * 4 + lift * .25 * max(0, .12 - u) * 6
    for s in (1, -1): k.sheet(lambda u, v: (s * v * wd(u), sp(u) - (v ** 1.6) * droop * wd(u) * .85 + .02, (u - .5) * L), n, 7, "roof", tint, out=(0, 1, 0)); k.sheet(lambda u, v: (s * v * wd(u), sp(u) - (v ** 1.6) * droop * wd(u) * .85 - .14, (u - .5) * L), n, 7, "wood", (.75, .66, .55), out=(0, -1, 0)); 
    with k.detail():
        k.tube([(0, sp(u) + .06, (u - .5) * L * (1 + .05 * (u > .97))) for u in np.linspace(0, 1, n + 1)], [.05 + .13 * math.sin(math.pi * u) for u in np.linspace(0, 1, n + 1)], 6, "wood", (.95, .85, .7))
        for s in (1, -1): k.tube([(s * wd(u), sp(u) - droop * wd(u) * .85 - .05, (u - .5) * L) for u in np.linspace(0, 1, n + 1)], .07, 5, "wood", (.95, .85, .7))
    return sp, wd
def elfhouse(k, L, W, h, lift, seed, fl=1, tint=(.62, .78, .52)):
    r = np.random.default_rng(seed); pr = (.98, .95, .86); n = 16; k.lathe([(1.12, -2.5), (1.08, .35), (0, .36)], n, "wall", (.80, .84, .76), squash=1.) if 0 else None
    with k.at(0, 0, 0, k=(W / 2, 1, L / 2)): k.lathe([(1.10, -2.6), (1.06, .4), (0, .42)], n, "wall", (.80, .85, .76))
    H = h * fl; sp, wd = leafroof(k, L * 1.28, W * 1.42, H + .35, lift, tint)
    def rf(q): u = q[2] / (L * 1.28) + .5; w = max(wd(u), .1); return V(q[0], sp(u) - min(abs(q[0]) / w, 1) ** 1.6 * w * .85 - .10, q[2])
    for i in range(n):
        a0, a1 = i / n * 2 * np.pi, (i + 1) / n * 2 * np.pi; p = lambda a, y, q=1.: V(math.sin(a) * W / 2 * .86 * q, y, math.cos(a) * L / 2 * .80 * q); am = (a0 + a1) / 2; o = p(am, 0); k.poly([p(a0, .4), p(a1, .4), rf(p(a1, 0)), rf(p(a0, 0))], "plaster", pr, out=o)
        k.tube([p(a0, .2, 1.06), p(a0, H * .55, 1.02), p(a0, H + .5, 1.12), p(a0, H + lift * .30, 1.32)], [.15, .10, .09, .05], 6, "wood", (1.0, .88, .70))
        if i == 0 or i == n - 1: continue
        for f in range(fl):
            y = .4 + f * h + .55; q0, q1 = a0 * .72 + a1 * .28, a0 * .28 + a1 * .72; mid = p(am, y + h * .66, 1.012)
            if r.random() < .72: k.poly([p(q0, y, 1.012), p(q1, y, 1.012), p(q1, y + h * .42, 1.012), mid, p(q0, y + h * .42, 1.012)], "win", (.85, .95, .62), [(0, 1), (1, 1), (1, .35), (.5, 0), (0, .35)], out=o)
    k.door(0, .4, L / 2 * .80, 1.2, 2.5, tint=(.75, .85, .6), arch=True); k.lamp(.9, 2.2, L * .46, (.75, 1., .62), .8); return k
def elf(i): k = Kit(30 + i); return elfhouse(k, *[(10, 7, 3.0, 3.0), (13, 8.4, 3.1, 4.0), (8, 6, 2.9, 2.6)][i], 200 + i, [1, 2, 1][i], [(.60, .78, .50), (.72, .80, .58), (.52, .72, .52)][i])
variants("elf", elf, 3)
@part
def talan():                                # алып ағаштың діңін айнала салынған алаң, діңі ~3.2 м
    k = Kit(34); n = 20
    for i in range(n):
        a0, a1 = i / n * 2 * np.pi, (i + 1) / n * 2 * np.pi; p = lambda a, r, y: V(math.sin(a) * r, y, math.cos(a) * r); k.poly([p(a0, 2.2, 0), p(a0, 8, .0), p(a1, 8, .0), p(a1, 2.2, 0)], "wood", (1.02, .92, .74), out=(0, 1, 0)); k.poly([p(a0, 2.2, -.3), p(a0, 8, -.25), p(a1, 8, -.25), p(a1, 2.2, -.3)], "wood", (.6, .52, .42), out=(0, -1, 0)); k.poly([p(a0, 8, -.25), p(a1, 8, -.25), p(a1, 8, 0), p(a0, 8, 0)], "wood", (.9, .8, .64), out=p(a0, 1, 0))
        k.tube([p(a0, 7.85, 0), p(a0, 8.0, .6), p(a0, 7.8, 1.1)], .06, 5, "wood", (1., .9, .7)); k.beam(p(a0, 7.8, 1.1), p(a1, 7.8, 1.1), .09, .09, "wood", (1., .9, .7), ends=False)
        if i % 2 == 0: k.tube([p(a0, 2.6, -5.5), p(a0, 4.4, -2.6), p(a0, 7.6, -.3)], [.34, .26, .14], 6, "bark", (1., .95, .85))
    for i in range(3):
        a = math.radians(i * 120 + 30)
        with k.at(math.sin(a) * 5.4, 0, math.cos(a) * 5.4, yaw=math.degrees(a) + 90): [k.tube([(sx * 1.4, 0, sz * 1.5), (sx * 1.35, 1.8, sz * 1.45), (sx * 1.7, 2.8, sz * 1.8)], [.10, .07, .05], 5, "wood", (1., .9, .7)) for sx in (-1, 1) for sz in (-1, 1)]; leafroof(k, 6.2, 4.6, 2.5, 1.5, (.60, .78, .5), n=9); k.lamp(0, 2.2, 0, (.75, 1., .62), .8); k.box(-.18, .18, 1.9, 2.3, -.18, .18, "win", (.9, 1.2, .7), skip="")
    return k
@part
def elfpost(): k = Kit(35); k.tube([(0, -.4, 0), (0, 1.8, 0), (.1, 2.9, 0), (.5, 3.4, 0), (.85, 3.1, 0)], [.10, .07, .055, .045, .03], 6, "wood", (1, .9, .72)); k.lathe([(0, 2.35), (.16, 2.55), (.18, 2.8), (0, 3.08)], 8, "win", (.8, 1.25, .75)) if 0 else None; k.box(.70, 1.0, 2.6, 3.0, -.15, .15, "win", (.8, 1.25, .75), skip=""); k.lamp(.85, 2.8, 0, (.7, 1., .62), 1.); return k
@part
def elfgate():                              # Кешіккендер қақпасы
    k = Kit(36); r = k.r
    for s in (-1, 1):
        for j, (dz, rr) in enumerate(((0, 3.0), (2.8, 1.8), (-2.6, 2.0), (1.2, 1.3))): t = np.linspace(0, 1, 15); q = [(s * (15.5 - 15.0 * u ** 2.4 + (1.4 * j) * (1 - u) + .7 * math.sin(u * 9 + j)), -3 + 47 * math.sin(u * math.pi / 2) ** 1.05 + (j == 0) * 2 * u, dz * (1 - u * .8) + .8 * math.sin(u * 7 + j * 2)) for u in t]; k.tube(q, [rr * (1 - .78 * u) + (.9 + rr * .5) * math.exp(-u * 16) for u in t], 12, "bark", (1.0, .97, .9))
        for j in range(7): a = r.uniform(0, 6.28); k.tube([(s * 16 + math.cos(a) * 2, 2.2, math.sin(a) * 2), (s * 16 + math.cos(a) * 6, .7, math.sin(a) * 6), (s * 16 + math.cos(a) * 10, -1.2, math.sin(a) * 10)], [1.1, .6, .2], 7, "bark", (.95, .92, .86))
        k.lathe([(7.5, -6), (7.2, .4), (0, .5)], 18, "wall", (.8, .85, .78)) if 0 else None
    for i in range(15): u = i / 14; x = -11 + 22 * u; y = 41 - abs(x) ** 1.62 * .56 - 3; l = r.uniform(2, 7); k.beam((x, y + 4, 0), (x, y - l, 0), .05, .05, "cloth", (.5, .55, .4)); k.box(x - .3, x + .3, y - l - .9, y - l, -.3, .3, "win", (.8, 1.25, .75), skip=""); k.lamp(x, y - l - .5, 0, (.7, 1., .62), 1.2) if i % 3 == 0 else None
    leafroof(k, 16, 11, 40, 5, (.55, .75, .48)); return k
def tree_big():
    """Мәңгі ағаш: діңі мен бұтақтары. Жапырақ шоғырларының орнын да қайтарады."""
    k = Kit(37); r = np.random.default_rng(12); tips = []
    def limb(p, d, L, r0, lv):
        n = 7 if lv < 2 else 5; pts, q, d = [p], p.copy(), d / np.linalg.norm(d)
        for i in range(n): d = d + r.normal(0, .13 + .05 * lv, 3) + V(0, .10 if lv else 0, 0); d /= np.linalg.norm(d); q = q + d * L / n; pts.append(q.copy())
        rad = [r0 * (1 - .62 * i / n) for i in range(n + 1)]; k.tube(pts, rad, [0, 14, 10, 7, 6][lv], "bark", (.95, .92, .86), uvk=1.)
        if lv >= 3: tips.append((pts[-1], L * .62)); tips.append((pts[-3], L * .5)); return
        for j in range([0, 6, 4, 3][lv]): i = n - (j % 4) if lv > 1 else int(n * (.42 + .58 * j / 5)); a = r.uniform(0, 6.28) if lv > 1 else j * 2.4; o = V(math.cos(a), r.uniform(.05, .65), math.sin(a)); e = d * .55 + o * .85; limb(pts[min(i, n)], e, L * r.uniform(.56, .74), rad[min(i, n)] * .72, lv + 1)
        tips.append((pts[-1], L * .30))
    H = 96; n = 26; nv = 56; yy = np.concatenate([np.linspace(-8, 14, 9), np.linspace(20, H, 17)])      # дің: тамырлары тарамдалып, жоғары қарай бұралады
    def trunk(u, v): y = yy[int(round(u * (len(yy) - 1)))]; a = v * 2 * np.pi; q = max(y, -8); fl = math.exp(-(q + 8) / 13.); ridge = (.5 + .5 * math.cos(a * 7 + q * .030)) ** 1.6; R_ = 12.5 * (1 - .30 * q / H) + fl * (9 + 34 * ridge) + 1.5 * math.cos(a * 7 + q * .03) + .9 * math.sin(a * 13 - q * .05); return (math.cos(a) * R_ + math.sin(q * .03) * 2, y, -math.sin(a) * R_ + math.cos(q * .024) * 2)
    k.sheet(trunk, len(yy) - 1, nv, "bark", (.95, .92, .86), out="r"); top = V(math.sin(H * .03) * 2, H - 3, math.cos(H * .024) * 2)
    for j in range(8): a = j / 8 * 2 * np.pi + r.uniform(-.2, .2); up_ = [.45, 1.3][j % 2]; limb(top + V(math.cos(a) * 4, -14 * (j % 2 == 0) * r.uniform(.2, 1), math.sin(a) * 4), V(math.cos(a), up_, math.sin(a)), r.uniform(62, 80), 5.2, 1)
    for j in range(13): a = j / 13 * 6.28; b = a + r.uniform(-.3, .3); R_ = r.uniform(42, 62); k.tube([(math.cos(a) * 22, 7, math.sin(a) * 22), (math.cos(a) * 33, 3.2, math.sin(a) * 33), (math.cos(b) * R_, -.5, math.sin(b) * R_), (math.cos(b) * (R_ + 18), -5, math.sin(b) * (R_ + 18))], [3.4, 2.2, 1.3, .4], 9, "bark", (.92, .9, .84))
    k.box(18.5, 18.9, 5.0, 5.9, -2, 2, "glow", (.3, .5, .35)) if 0 else None; k.tips = [(*p, max(6.5, min(q, 17))) for p, q in tips]; return k
PARTS["mangi"] = tree_big
@part
def runes():                                # ағаш діңіндегі жазу (діңі 1.1 м)
    k = Kit(38); r = k.r
    for j in range(16):
        y = .9 + j * .20; a = -.9
        while a < .9:
            w = r.uniform(.05, .16); R_ = 1.02; p = lambda q, yy: (math.sin(q) * R_, yy, math.cos(q) * R_); k.poly([p(a, y), p(a + w, y), p(a + w, y + .055), p(a, y + .055)], "glow", (.55, 1., .62), out=p(a, 0)); k.poly([p(a, y - .05), p(a + .025, y - .05), p(a + .025, y + .10), p(a, y + .10)], "glow", (.55, 1., .62), out=p(a, 0)); a += w + .05
    k.lamp(0, 1.8, 1.8, (.55, 1., .62), 1.4)
    for i in range(11): a = i / 11 * 6.28; _rock(k, math.sin(a) * 7, .15, math.cos(a) * 7, .55 + .2 * (i % 3), i, "rock", (.9, .95, .85), (1, .8, 1))
    return k
# ------------------------------------------------ гномдар
D1 = [(.86, .84, .82), (.92, .87, .80), (.78, .78, .80)]
def dwarf(i):
    k = Kit(40 + i); w, d, h, fl = [(8, 7, 3, 1), (10, 8, 3, 2), (7, 9, 3, 2)][i]; T = D1[i]; H = h * fl; k.taper(w + 2.2, d + 2.2, w + 1.2, d + 1.2, -3, .8, "wall", np.array(T) * .85); k.taper(w + .7, d + .7, w - .3, d - .3, .8, .8 + H, "wall", T)
    for s in (-1, 1):
        for zs in (-1, 1): k.taper; k.beam((s * (w / 2 + .38), .5, zs * (d / 2 + .38)), (s * (w / 2 - .08), .8 + H, zs * (d / 2 - .08)), .9, .9, "wall", np.array(T) * .9)
        for j in range(4): q = d / 2 * (1 - j / 4) + .25; k.box(s * w / 2 - .45, s * w / 2 + .45, .8 + H + j * .85, .8 + H + (j + 1) * .85, -q, q, "wall", np.array(T) * (1 - .04 * j), skip="b")
    with k.at(0, 0, 0): k.gable(w - .8, d - .4, 3.1, 0, .35, .3, "roof", (.52, .54, .60), "wall", T, .8 + H)
    for f in range(4):
        L, o = (w, d / 2) if f % 2 == 0 else (d, w / 2)
        with k.at(yaw=90 * f):
            for l in range(fl):
                y = .8 + l * h; sl = .35 - .5 * (y + 1.3 - .8) / H
                for x in np.linspace(-L / 2 + 1.7, L / 2 - 1.7, max(2, int(L / 2.9))):
                    if f == 0 and l == 0 and abs(x) < 1.6: continue
                    k.box(x - .62, x + .62, y + .75, y + 2.15, o + sl - .25, o + sl + .10, "wall", np.array(T) * .78, skip="bn"); k.poly([(x + math.cos(t) * .42, y + 1.45 + math.sin(t) * .52, o + sl + .115) for t in (np.arange(8) + .5) / 8 * 6.283], "win", (1.2, .62, .25), [(.5 + math.cos(t) * .5, .5 - math.sin(t) * .5) for t in (np.arange(8) + .5) / 8 * 6.283], out=(0, 0, 1))
    k.box(-1.5, 1.5, .0, 3.4, d / 2 - .3, d / 2 + .75, "wall", np.array(T) * .82); k.door(0, .8, d / 2 + .72, 1.3, 2.0, tint=(.7, .5, .35)); k.box(-1.0, 1.0, 3.0, 3.3, d / 2 + .75, d / 2 + .82, "gold"); chimney(k, w * .28, -d * .22, H, H + 6.2, 1.2, T, 1.); return k
variants("dw", dwarf, 3)
@part
def forge():
    k = Kit(44); T = (.80, .78, .77); k.taper(13, 10, 12.4, 9.6, -3, .5, "wall", T); [k.box(x - .7, x + .7, .5, 4.6, z - .7, z + .7, "wall", T) for x in (-5.4, 5.4) for z in (-4, 4)]; k.box(-6, 6, .5, 4.6, -4.6, -3.6, "wall", T); k.box(-6.4, 6.4, 4.6, 5.2, -5, 5, "wall", np.array(T) * .85); k.gable(12.6, 9.8, 3.6, .1, .3, .3, "roof", (.45, .46, .50), "wall", T, 5.2); k.taper(4.2, 3.2, 2.2, 2.0, .5, 4.6, "wall", (.7, .66, .64))
    with k.at(2.2, 0, -1.8): k.taper(4.4, 3.4, 2.4, 2.2, .5, 14, "wall", (.72, .68, .66)); k.box(-1.5, 1.5, 14, 14.5, -1.4, 1.4, "wall", T); k.smoke(0, 14.6, 0, 1.6); k.poly([(-.9, .9, 1.66), (.9, .9, 1.66), (.8, 2.3, 1.45), (-.8, 2.3, 1.45)], "glow", (1., .42, .10), out=(0, 0, 1))
    k.fires.append((2.2, 1.2, .1, .9)); k.lamps.append((2.2, 1.8, 1.2, 1., .45, .15, 2.2)); k.box(-2.6, -1.4, .5, 1.1, .6, 1.2, "bark"); k.box(-2.7, -1.3, 1.1, 1.45, .7, 1.1, "metal", (.8, .8, .85)); [k.beam((-5, 1.4 + .35 * i, -3.5), (-2.4, 1.4 + .35 * i, -3.5), .08, .1, "metal", (.9, .85, .8)) for i in range(4)]; k.box(4.0, 5.2, .5, 1.3, .4, 2.6, "wood"); return k
def dking(s=1):
    """Патша мүсіні: төртбұрышты тұғырда балтасына сүйеніп тұрған гном."""
    def fn(P):
        Q = np.stack([np.abs(P[..., 0]), P[..., 1], P[..., 2]], -1); an = np.arctan2(P[..., 0], P[..., 2]); fo = .02 * np.sin(an * 14); f = rcone(Q, V(0, .15, 0), V(0, 1.35, 0), .50, .40, (1.05, .74)) + fo * (P[..., 1] < 1.1); f = np.maximum(f, .0 - P[..., 1]); f = smin(f, ell(Q, V(0, 1.72, .0), (.50, .42, .33)), .15); f = smin(f, ell(Q, V(.44, 1.88, .0), (.20, .20, .20)), .08); f = smin(f, rcone(Q, V(.50, 1.84, .02), V(.46, 1.36, .22), .155, .125), .05); f = smin(f, rcone(Q, V(.46, 1.36, .22), V(.10, 1.26, .48), .125, .10), .04); f = smin(f, ell(Q, V(.085, 1.27, .50), (.13, .10, .09)), .04)
        f = smin(f, ell(Q, V(0, 2.18, .04), (.21, .25, .22)), .06); f = smin(f, rcone(Q, V(0, 2.18, .23), V(0, 2.11, .30), .035, .05), .03); f = np.maximum(f, -ell(Q, V(.085, 2.215, .24), (.045, .025, .04))); f = smin(f, rcone(Q, V(.03, 2.255, .235), V(.15, 2.27, .18), .03, .025), .02); bd = rcone(Q, V(.06, 2.04, .16), V(.05, 1.42, .36), .17, .06) + .012 * np.sin(P[..., 0] * 70); f = smin(f, bd, .04); f = smin(f, rcone(Q, V(.13, 2.05, .15), V(.24, 1.52, .32), .075, .035), .03)
        cr = np.maximum(np.abs(np.hypot(P[..., 0], P[..., 2] - .03) - .215) - .022, np.abs(P[..., 1] - 2.42 - .05 * np.abs(np.sin(an * 4))) - .075); f = np.minimum(f, cr); f = np.minimum(f, np.maximum(np.abs(np.hypot(P[..., 0] / 1.08, P[..., 2] / .78) - .455) - .03, np.abs(P[..., 1] - 1.10) - .06)); ax = np.maximum(np.maximum(np.abs(P[..., 0]) - .05, np.abs(P[..., 2] - .52) - .05), np.abs(P[..., 1] - .72) - .72); f = np.minimum(f, ax)
        bl = np.maximum(np.maximum(np.abs(P[..., 2] - .52) - .045, np.abs(P[..., 1] - .30) - .24 - .10 * np.abs(P[..., 0])), np.abs(P[..., 0]) - .44); f = np.minimum(f, bl); return np.minimum(f, np.maximum(ell(Q, V(.20, .06, .34), (.15, .12, .26)), -P[..., 1]))
    v, t = surf(fn, (-.75, -.05, -.55), (.75, 2.65, .75), .024); v, t = thin(v, t, 9000); return v, grad(fn, v, .01), t
_kg = []
def king_mesh():
    if not _kg: _kg.append(dking())
    return _kg[0]
@part
def dking40():
    k = Kit(45); v, n, t = king_mesh(); k.taper(19, 17, 17, 15, -4, 3, "wall", (.82, .80, .78)); k.taper(15, 13, 14, 12, 3, 6, "wall", (.9, .88, .85)); k.box(-7.2, 7.2, 5.6, 6.2, -6.2, 6.2, "gold", (.8, .75, .7))
    with k.at(0, 6, -1, k=15.2): k.mesh(v, n, t, "rock", (.98, .96, .94))
    [k.fire(s * 8.5, 3.2, 8, 1.6) for s in (-1, 1)]; return k
@part
def dgate():                                # Тауқақпа: жартасқа қашалған қақпа, жартас беті z=0
    k = Kit(46); T = (.90, .88, .86); hw = lambda y: 24 - y * .16
    for j in range(5): a = 33 - j * 3.1; h = 74 - j * 6.0; z = 9 - j * 2.0; t0 = V(-a, -3, z); k.poly([(-a, -3, z), (a, -3, z), (a * .80, h, z), (a * .52, h + 9, z), (-a * .52, h + 9, z), (-a * .80, h, z)], "wall" if j % 2 == 0 else "rock", np.array(T) * (1 - .05 * j), out=(0, 0, 1)) if j == 4 else None; b = a - 3.1; hb = h - 6; [k.poly(q, "wall" if j % 2 == 0 else "rock", np.array(T) * (1 - .06 * j), out=o) for s in (-1, 1) for q, o in (([(s * a, -3, z), (s * b, -3, z), (s * b * .80, hb, z), (s * a * .80, h, z)], (0, 0, 1)), ([(s * a * .80, h, z), (s * b * .80, hb, z), (s * b * .52, hb + 9, z), (s * a * .52, h + 9, z)], (0, 0, 1)), ([(s * b, -3, z), (s * b, -3, z - 2), (s * b * .80, hb, z - 2), (s * b * .80, hb, z)], (-s, 0, 0)), ([(s * b * .80, hb, z), (s * b * .80, hb, z - 2), (s * b * .52, hb + 9, z - 2), (s * b * .52, hb + 9, z)], (-s, -1, 0)), ([(s * a, -3, z), (s * a, -3, -16), (s * a * .80, h, -16), (s * a * .80, h, z)], (s, 0, 0)))]; k.poly([(-a * .52, h + 9, z), (a * .52, h + 9, z), (b * .52, hb + 9, z), (-b * .52, hb + 9, z)], "wall" if j % 2 == 0 else "rock", np.array(T) * (1 - .06 * j), out=(0, 0, 1)); k.poly([(-b * .52, hb + 9, z), (b * .52, hb + 9, z), (b * .52, hb + 9, z - 2), (-b * .52, hb + 9, z - 2)], "wall", np.array(T) * .7, out=(0, -1, 0))
    [k.poly([(s * 33 * .80, 74, 9), (s * 33 * .52, 83, 9), (s * 33 * .52, 83, -16), (s * 33 * .80, 74, -16)], "wall", T, out=(s, 1, 0)) for s in (-1, 1)]; k.poly([(-17.2, 83, 9), (17.2, 83, 9), (17.2, 83, -16), (-17.2, 83, -16)], "wall", T, out=(0, 1, 0)); z = 1.0
    for s in (-1, 1):                       # екі жармасы, сәл ашық
        with k.at(s * 13.2, 0, z + .2, yaw=s * 9): k.box(min(0, -s * 12.4), max(0, -s * 12.4), 0, 40, 0, 1.6, "metal", (1.25, 1.1, .9)); [k.box(min(-s * .9, -s * 11.6), max(-s * .9, -s * 11.6), y, y + .7, 1.6, 2.0, "gold") for y in (2, 13, 24, 35)]; [k.beam((-s * 1.6, y0, 1.8), (-s * 10.8, y0 + 9, 1.8), .55, .5, "gold", (.8, .8, .8)) or k.beam((-s * 10.8, y0, 1.8), (-s * 1.6, y0 + 9, 1.8), .55, .5, "gold", (.8, .8, .8)) for y0 in (3.3, 14.3, 25.3)]; [k.poly([(-s * 6.2 + math.cos(t) * 1.7, y + math.sin(t) * 1.7, 2.12) for t in (np.arange(8) + .5) / 8 * 6.283], "gold", (1.1, 1, .9), out=(0, 0, 1)) for y in (7.8, 18.8, 29.8)]
    k.poly([(-2.2, 0, .8), (2.2, 0, .8), (2.2, 40, .8), (-2.2, 40, .8)], "glow", (1., .48, .16), out=(0, 0, 1)); k.box(-14, 14, 40, 45, -.5, 3.2, "wall", T)
    for i in range(9): x = -12 + i * 3; k.box(x - 1.0, x + 1.0, 41, 44, 3.2, 3.6, "gold", (.9, .85, .8))
    for i in range(26): k.box(-26 - i * .3, 26 + i * .3, -14, 0 - i * .42, 9 + i * 1.0, 10 + i * 1.0, "wall", (.86, .84, .82), skip="bn")
    k.box(-27, 27, -12, 0, -4, 9.2, "wall", (.84, .82, .80), skip="bn")
    for s in (-1, 1): k.box(s * 21 - 1.6, s * 21 + 1.6, 0, 5, 10.5, 13.7, "wall", T); k.fire(s * 21, 5.1, 12.1, 2.4); [k.win(s * (6 + 6 * i), 54 + (i % 2) * 5, -.96, 1.2, 2.6, bars=0, lit=(1.2, .6, .25)) for i in range(2)]
    k.lamps.append((0, 9, 9, 1., .5, .2, 6)); return k
def gear(r, th, teeth, spokes=6, tint=(1.35, 1.05, .74), lay="metal"):
    k = Kit(47); n = teeth * 2; a = np.arange(n + 1) / n * 2 * np.pi; tint = np.array(tint)
    for y, s in ((th, 1), (0, -1)): [k.poly([(math.cos(p) * r * .78, y, math.sin(p) * r * .78), (math.cos(q) * r * .78, y, math.sin(q) * r * .78), (math.cos(q) * (r if i % 2 else r * .9), y, math.sin(q) * (r if i % 2 else r * .9)), (math.cos(p) * (r if i % 2 else r * .9), y, math.sin(p) * (r if i % 2 else r * .9))], lay, tint, out=(0, s, 0)) for i, (p, q) in enumerate(zip(a[:-1], a[1:]))]
    for i, (p, q) in enumerate(zip(a[:-1], a[1:])):
        R_ = r if i % 2 else r * .9; k.poly([(math.cos(p) * R_, 0, math.sin(p) * R_), (math.cos(q) * R_, 0, math.sin(q) * R_), (math.cos(q) * R_, th, math.sin(q) * R_), (math.cos(p) * R_, th, math.sin(p) * R_)], lay, tint, out=(math.cos(p), 0, math.sin(p))); k.poly([(math.cos(p) * r * .78, 0, math.sin(p) * r * .78), (math.cos(q) * r * .78, 0, math.sin(q) * r * .78), (math.cos(q) * r * .78, th, math.sin(q) * r * .78), (math.cos(p) * r * .78, th, math.sin(p) * r * .78)], lay, tint * .8, out=(-math.cos(p), 0, -math.sin(p))); e = a[i + (i % 2)]; k.poly([(math.cos(p) * r, 0, math.sin(p) * r), (math.cos(p) * r * .9, 0, math.sin(p) * r * .9), (math.cos(p) * r * .9, th, math.sin(p) * r * .9), (math.cos(p) * r, th, math.sin(p) * r)], lay, tint, out=(-math.sin(p) * (1 if i % 2 == 0 else -1), 0, math.cos(p) * (1 if i % 2 == 0 else -1)))
    for s in range(spokes): q = s / spokes * 2 * np.pi; c, d = math.cos(q), math.sin(q); k.beam((c * r * .15, th / 2, d * r * .15), (c * r * .8, th / 2, d * r * .8), r * .11, th * .62, lay, tint * .92, ends=False); k.beam((c * r * .17, th / 2, d * r * .17), (c * r * .79, th / 2, d * r * .79), r * .045, th * .94, lay, tint * 1.08, ends=False)
    k.lathe([(r * .2, -th * .3), (r * .2, th * 1.3), (r * .185, th * 1.38), (r * .11, th * 1.42), (r * .10, th * 1.62), (0, th * 1.66)], 20, "gold", (.9, .85, .8)); k.lathe([(0, -th * .3), (r * .2, -th * .3)], 20, "gold", (.55, .5, .46), cap=False)
    for y, s in ((th, 1), (0, -1)):         # құрсауы, бұрандалары
        L = [(r * .775, y - s * .02), (r * .775, y + s * th * .10), (r * .785, y + s * th * .13), (r * .825, y + s * th * .13), (r * .835, y + s * th * .10), (r * .835, y - s * .02)]; k.lathe(L if s > 0 else L[::-1], n, lay, tint * 1.12, cap=False)
        with k.detail(): [dome(k, (math.cos(q) * r * .805, y + s * th * .12, math.sin(q) * r * .805), (0, s, 0), r * .016, lay, tint * 1.25, 6) for q in np.arange(teeth) / teeth * 2 * np.pi]; [dome(k, (math.cos(q) * r * .15, (th * 1.39 if s > 0 else -th * .3), math.sin(q) * r * .15), (0, s, 0), r * .017, "gold", (1.0, .92, .8), 6) for q in np.arange(8) / 8 * 2 * np.pi]
    return k
PARTS["gear3"] = lambda: gear(26, 3.4, 30, 8); PARTS["gear2"] = lambda: gear(15, 2.8, 18, 6, (.95, .72, .50)); PARTS["gear1"] = lambda: gear(8, 2.4, 11, 5, (1.1, .95, .70))
@part
def dial():                                 # Жүрексағаттың беті, радиусы 40 м: бөлек-бөлек құйылған тақталар, арасында от көрінген торлар
    k = Kit(48); r = k.r; B = np.array((1.0, .86, .66)); k.lathe([(41, 0), (41, 1.9), (40.7, 2.2), (39.2, 2.6), (36.2, 2.6), (35.7, 2.45), (35.5, 2.10)], 96, "metal", B, cap=False); k.lathe([(35.5, 2.08), (0, 2.08)], 48, "metal", B * .35, cap=False)
    for r0, r1, n in ((1.16, 4.6, 6), (4.6, 9.8, 12), (9.8, 15.8, 20), (15.8, 22.4, 28), (24.2, 29.4, 36), (29.4, 35.4, 60)):
        for i in range(n):
            g = .035; a0, a1 = i / n * 2 * np.pi, (i + 1) / n * 2 * np.pi; m = max(1, math.ceil((a1 - a0) * r1 / 2.2)); y = 2.2 + r.uniform(-.012, .012); t = B * r.uniform(.80, 1.12); q = lambda a, R_, h: (math.sin(a) * R_, h, math.cos(a) * R_); A_ = np.linspace(0, 1, m + 1); f = lambda u, R_, e: a0 + e / R_ + (a1 - a0 - 2 * e / R_) * u
            for u, v in zip(A_[:-1], A_[1:]):
                k.poly([q(f(u, r0, 2 * g), r0 + 2 * g, y), q(f(u, r1, 2 * g), r1 - 2 * g, y), q(f(v, r1, 2 * g), r1 - 2 * g, y), q(f(v, r0, 2 * g), r0 + 2 * g, y)], "metal", t, out=(0, 1, 0))
                for R_, s in ((r0, 1), (r1, -1)): k.poly([q(f(u, R_, 2 * g), R_ + 2 * g * s, y), q(f(v, R_, 2 * g), R_ + 2 * g * s, y), q(f(v, R_, g), R_ + g * s, 2.08), q(f(u, R_, g), R_ + g * s, 2.08)], "metal", t * .8, out=(-s * math.sin(a0), .4, -s * math.cos(a0)))
            for u, s in ((0, -1), (1, 1)): c = V(math.cos(a0 if u == 0 else a1), 0, -math.sin(a0 if u == 0 else a1)) * s; k.poly([q(f(u, r0, 2 * g), r0 + 2 * g, y), q(f(u, r1, 2 * g), r1 - 2 * g, y), q(f(u, r1, g), r1 - 2 * g, 2.08), q(f(u, r0, g), r0 + 2 * g, 2.08)], "metal", t * .8, out=c + V(0, .4, 0))
            with k.detail(): [dome(k, q(f(u, R_, .26), R_, y), r=.055, tint=t * 1.25, m=6) for u in (0, 1) for R_ in (r0 + .28, r1 - .28)]
    for i in range(60):
        big = i % 5 == 0
        with k.at(yaw=i * 6.):
            if big:                         # отты тор: астында шоқ, үстінде темір шыбық, айналасында жез жақтау
                a, b, w = 25.0, 34.8, .92; k.poly([(-w, 2.225, a), (w, 2.225, a), (w, 2.225, b), (-w, 2.225, b)], "glow", (1., .50, .16), out=(0, 1, 0)); [stick(k, (s * w, 2.24, a - .14), (s * w, 2.24, b + .14), .24, .20, "gold", (1, .95, .85), .045) for s in (-1, 1)]; [stick(k, (-w, 2.24, z), (w, 2.24, z), .26, .22, "gold", (1, .95, .85), .045) for z in (a, b)]
                with k.detail(): [stick(k, (-w, 2.262, z), (w, 2.262, z), .13, .075, "metal", IRON, .02, cap=0) for z in np.linspace(a, b, 21)[1:-1]]; stick(k, (0, 2.285, a), (0, 2.285, b), .15, .08, "metal", IRON, .02, cap=0); [dome(k, (s * w, 2.335, z), r=.055, lay="gold", tint=(1.1, 1., .85), m=6) for s in (-1, 1) for z in np.linspace(a, b, 8)]
            else: stick(k, (0, 2.20, 32.6), (0, 2.20, 35.2), .46, .16, "gold", (1, .96, .88), .05)
    k.lathe([(24.15, 2.12), (24.15, 2.27), (24.0, 2.33), (22.6, 2.33), (22.45, 2.27), (22.45, 2.12)], 96, "gold", (1, .96, .88), cap=False)
    for q in range(48):
        with k.detail(), k.at(yaw=q * 7.5): stick(k, (-.55 if q % 2 else -.18, 2.345, 23.3), (.55 if q % 2 else .18, 2.345, 23.3), .16 if q % 2 else .42, .07, "gold", (1.2, 1.08, .9), .03)
    k.lathe([(1.14, 2.08), (1.14, 2.34), (1.06, 2.42), (.84, 2.47), (.70, 2.62), (.56, 2.95), (.52, 3.4), (.52, 6.1), (.70, 6.6), (1.22, 6.95), (1.22, 7.25), (.7, 7.4), (0, 7.4)], 28, "gold", (.95, .88, .78), cap=False)          # тілдердің білігі. Іргесі жіңішке: қасында тор тұрады
    for q in range(5):
        with k.at(yaw=q * 72.): k.poly([(-.10, 3.45, .528), (.10, 3.45, .528), (.10, 6.0, .528), (-.10, 6.0, .528)], "glow", (1., .46, .14), out=(0, 0, 1)); [stick(k, (s * .145, 3.3, .515), (s * .145, 6.15, .515), .085, .10, "gold", (1.1, 1., .85), .025, (0, 0, 1)) for s in (-1, 1)]; dome(k, (0, 2.43, .95), r=.075, lay="gold", tint=(1.1, 1., .85), m=8)
    k.lamps += [(0, 14, 0, 1., .55, .22, 8.), (20, 9, 0, 1., .55, .22, 4.), (-20, 9, 0, 1., .55, .22, 4.)]; return k
def hand(L, w):                             # сағат тілі: қыры дөңес, ортасында от жүлге, шетінде бұранда
    k = Kit(49); H = [(-w, -L * .2), (-w * .9, L * .05), (-w * 1.6, L * .62), (0, L)]; G = (1.1, 1., .85); top, bot, e0, e1 = .30, -1.25, -.18, -.80
    for s in (-1, 1):
        for (x0, z0), (x1, z1) in zip(H[:-1], H[1:]):
            x0, x1 = x0 * -s, x1 * -s; k.poly([(x0, e0, z0), (x1, e0, z1), (0, top if x1 else e0, z1), (0, top, z0)], "gold", G, out=(s * .4, 1, 0)); k.poly([(x0, e1, z0), (x1, e1, z1), (0, bot if x1 else e1, z1), (0, bot, z0)], "gold", (.8, .72, .62), out=(s * .4, -1, 0)); k.poly([(x0, e1, z0), (x1, e1, z1), (x1, e0, z1), (x0, e0, z0)], "gold", (.9, .84, .74), out=(s, 0, .1))
            with k.detail(): m = max(1, int(math.hypot(x1 - x0, z1 - z0) / 1.5)); [dome(k, (x0 + (x1 - x0) * u - s * .16, y, z0 + (z1 - z0) * u), (0, n, 0), .085, "gold", (1.3, 1.15, .95), 6) for u in (np.arange(m) + .5) / m if abs(x0 + (x1 - x0) * u) > .35 for y, n in ((e0 + .05, 1), (e1 - .05, -1))]
        k.poly([(0, bot + .0, -L * .2), (s * -0.0 + s * w, e1, -L * .2), (s * w, e0, -L * .2), (0, top, -L * .2)], "gold", (.8, .75, .7), out=(0, 0, -1))
    for y, n in ((top + .012, 1), (bot - .012, -1)): k.poly([(-w * .13, y, L * .10), (w * .13, y, L * .10), (w * .13, y, L * .60), (0, y, L * .66), (-w * .13, y, L * .60)], "glow", (1., .46, .14), out=(0, n, 0)); [stick(k, (s * w * .17, y, L * .09), (s * w * .17, y, L * .61), .07, .07, "gold", (1.25, 1.1, .9), .02) for s in (-1, 1)]
    k.lathe([(0, -1.5), (w * 1.7, -1.5), (w * 2, -1.3), (w * 2, .45), (w * 1.8, .68), (w * .9, .78), (w * .8, 1.1), (0, 1.2)], 24, "gold", (1., .92, .8), cap=False); return k
PARTS["hand1"] = lambda: hand(32, .9); PARTS["hand2"] = lambda: hand(21, 1.5)
@part
def balc():                                 # шұңқырды айнала салынған балкон, қабырға радиусы 74 м
    k = Kit(50); n = 72
    for i in range(n):
        a0, a1 = i / n * 2 * np.pi, (i + 1) / n * 2 * np.pi; p = lambda a, r, y: V(math.cos(a) * r, y, math.sin(a) * r); q = lambda r0, r1, y0, y1, o, t=(.84, .82, .80), l="wall": k.poly([p(a0, r0, y0), p(a1, r0, y0), p(a1, r1, y1), p(a0, r1, y1)], l, t, out=o); m = p(a0, 1, 0); q(64, 78, 0, 0, (0, 1, 0)); q(64, 78, -1.6, -5, (0, -1, 0), (.6, .58, .57)); q(64, 64, -1.6, 0, -m); q(64, 64, 0, 1.2, -m); q(64.6, 64.6, 0, 1.2, m); q(64, 64.6, 1.2, 1.2, (0, 1, 0), (.7, .68, .66))
        if i % 6 == 0: k.beam(p(a0, 64.8, 0), p(a0, 64.8, 7), 1.6, 1.6, "wall", (.9, .88, .85)); k.box; k.beam(p(a0, 65.2, -9), p(a0, 65.2, -1), 1.8, 1.8, "wall", (.75, .73, .71)); k.lamps.append((*p(a0, 63, 4), 1., .55, .22, 1.6)) if i % 12 == 0 else None; k.box; k.beam(p(a0, 63.8, 3.2), p(a0, 63.8, 4.4), .7, .7, "glow", (1., .55, .2))
    return k
# ------------------------------------------------ алыптардың арқасындағы қала
def alyp(i): k = Kit(60 + i); a = [(5.6, 5.6, 3), (7.5, 6, 2), (5, 6.6, 4)][i]; return house(k, *a, 240 + i, stone=1, jet=.25, rt=[(.62, .72, .86), (.70, .74, .84), (.56, .66, .82)][i], wt=[(1.12, 1.08, 1.0), (1.05, 1.0, .9), (1.1, 1.04, .92)][i], beams=i == 1, dorm=1, rh=[5.6, 5, 6.2][i], hip=[.5, 0, .55][i], found=6)
variants("al", alyp, 3)
@part
def spire(): k = Kit(64); tower_(k, 2.7, 23, tint=(1.12, 1.08, 1.0), rt=(.58, .70, .88), win=6, flare=.5, rh=12, y0=-8); k.beam((0, 40, 0), (0, 43, 0), .08, .08, "metal"); k.sheet(lambda u, v: (u * 3, 42.8 - v * 1.2, .2 * math.sin(u * 7)), 6, 2, "sail", (.6, .85, 1.25), lambda u, v: u, two=True); return k
@part
def terrace(): k = Kit(65); k.taper(17, 13, 14.5, 10.5, -9, 0, "wall", (.98, .95, .88)); k.crenel((-7, 5), (7, 5), 0, h=.8, w=1.6, gap=.5); k.steps(2.4, 1); return k
# ------------------------------------------------ желкенді арбалар
def wagon(k, L, B, wr, nw, h, seed, masts=1, tier=1, st=(1, 1, 1), bt=(1, .85, .66), rt=(.95, .8, .65), furl=False):
    r = np.random.default_rng(seed); y = wr * 1.25
    for s in (-1, 1): [wheel(k, s * (B / 2 + .18), wr, z, wr, .22 + wr * .06, 16, 8 if wr < 2 else 10, np.array(bt) * .8) for z in np.linspace(-L * .38, L * .38, nw)]
    [k.beam((-B / 2 - .3, wr, z), (B / 2 + .3, wr, z), .22, .22, "wood", (.6, .5, .42)) for z in np.linspace(-L * .38, L * .38, nw)]; hw = lambda u: B / 2 * (1 - max(0, u - .8) * 1.6)
    for s in (-1, 1): k.sheet(lambda u, v: (s * (hw(u) * (.86 + .16 * v)), y - .15 + v * h * .42 * (1 + max(0, u - .75) * 1.2 + max(0, .15 - u) * 2), (u - .5) * L * (1 + .05 * v)), 10, 3, "wood", bt, two=True)
    k.poly([(-B / 2 * .86, y - .15, -L / 2), (B / 2 * .86, y - .15, -L / 2), (B / 2 * .86, y - .15, L * .3), (hw(1) * .86, y - .15, L / 2), (-hw(1) * .86, y - .15, L / 2), (-B / 2 * .86, y - .15, L * .3)], "wood", (.55, .46, .38), out=(0, -1, 0)); k.poly([(-B / 2, y + .1, -L / 2), (B / 2, y + .1, -L / 2), (B / 2, y + .1, L * .3), (hw(1), y + .1, L / 2), (-hw(1), y + .1, L / 2), (-B / 2, y + .1, L * .3)], "wood", (1, .88, .7), out=(0, 1, 0))
    for z, s in ((-L / 2, -1), (L / 2 * 1.04, 1)): w0 = B / 2 if s < 0 else hw(1); k.poly([(-w0 * .86, y - .15, z), (w0 * .86, y - .15, z), (w0 * 1.02, y + h * .5, z * 1.02), (-w0 * 1.02, y + h * .5, z * 1.02)], "wood", bt, out=(0, 0, s))
    z0, z1 = -L * .42, L * .16; w = B * .44; yy = y + .1
    for t in range(tier):
        q = 1 - .22 * t; a, b = z0 * q - (1 - q), z1 * q - (1 - q); ww = w * q; [k.poly([(s * ww, yy, a), (s * ww, yy, b), (s * ww, yy + h * .62, b), (s * ww, yy + h * .62, a)], "wood", (1.05, .95, .8), out=(s, 0, 0)) for s in (-1, 1)]; [k.poly([(-ww, yy, z), (ww, yy, z), (ww, yy + h * .62, z)] + [(math.cos(g) * ww, yy + h * .62 + math.sin(g) * ww * .7, z) for g in np.linspace(0, np.pi, 9)[1:-1]] + [(-ww, yy + h * .62, z)], "wood", (1.05, .95, .8), out=(0, 0, s)) for z, s in ((a, -1), (b, 1))]
        k.sheet(lambda u, v: (math.cos(np.pi * (1 - v)) * ww * 1.1, yy + h * .58 + math.sin(np.pi * v) * ww * .80, a - .25 + (b - a + .5) * u), 5, 10, "sail", rt, two=True); k.door(0, yy, b, .9, min(2.0, h * .6 + .3), tint=(.8, .6, .45)); [k.win(s * ww, yy + h * .22, (a + b) / 2 + dz, .7, .8, face=90 * s) for s in (-1, 1) for dz in np.arange(-(b - a) / 2 + 1.1, (b - a) / 2 - .8, 1.7)]; yy += h * .62 + ww * .45
    for m in range(masts): z = [L * .27, -L * .30, -L * .02][m]; H_ = L * [.95, .85, 1.1][m]; mast(k, 0, z, y, H_, [(H_ * .92, B * 1.7, H_ * .62)], tint=st if m % 2 == 0 else np.array(st) * (1.0, .82, .66), furl=furl, wind=1.1)
    k.lamp(0, y + h * .9, L * .2, e=.8); return k
PARTS["wag0"] = lambda: wagon(Kit(70), 7, 3, 1.05, 2, 2.6, 1, 1, st=(1.0, .97, .92)); PARTS["wag1"] = lambda: wagon(Kit(71), 11.5, 4.4, 1.3, 3, 3.1, 2, 2, 1, (1.0, .94, .86), (1.05, .8, .6)); PARTS["wag2"] = lambda: wagon(Kit(72), 8.5, 3.4, 1.2, 2, 2.8, 3, 1, 1, (.96, .95, .94), (.9, .78, .6)); PARTS["wag3"] = lambda: wagon(Kit(73), 28, 10, 2.7, 4, 4.4, 4, 3, 3, (1.1, 1.0, .82), (1.1, .9, .66), (.98, .52, .40)); PARTS["wagx"] = lambda: wagon(Kit(74), 7, 3, 1.05, 2, 2.6, 5, 1, st=(.75, .72, .66), bt=(.8, .74, .66), rt=(.7, .66, .6), furl=True)
@part
def streamer(): k = Kit(75); k.tube([(0, -1, 0), (.1, 6, 0), (0, 13, 0)], [.16, .12, .05], 6, "wood", (.95, .82, .65)); [k.sheet(lambda u, v: (.05 + u * (7 - i * 1.2), 12.7 - i * 1.5 - v * .75 * (1 - u * .7) - u * u * .9, .3 * math.sin(u * 8 + i)), 12, 1, "sail", [(1.0, .46, .36), (1.05, .94, .74), (.56, .68, .80)][i], lambda u, v: u * 1.4, two=True) for i in range(3)]; return k
# ------------------------------------------------ Шамшырақ
def fjord(i):
    k = Kit(80 + i); w, d, fl = [(8.5, 6, 2), (11, 6.8, 1), (6.5, 6, 3)][i]; house(k, w, d, fl, 260 + i, stone=1, jet=.2, wall="wood", wt=[(.55, .46, .42), (.80, .36, .28), (.92, .80, .58)][i], beams=False, lay="grass" if i < 2 else "roof", rt=(1.0, 1.0, 1.0) if i < 2 else (.62, .66, .70), dorm=0, st=(.72, .74, .78), rh=d * .55, over=.5, found=5, dark=(.9, .85, .8)); return k
variants("fj", fjord, 3)
def light(k, r, h, lit=True, T=(.86, .88, .92), f=2.2, broken=False):
    k.lathe([(r * 1.7, -6), (r * 1.45, 1), (r * 1.1, h * .35), (r, h), (r * 1.35, h + r * .4), (r * 1.35, h + r * .7), (0, h + r * .7)], 20, "wall", T, cap=False)
    for i in range(int(h / 6)): a = i * 100.; y = 4 + i * 5.4; rr = r * (1.1 if y > h * .35 else 1.28); k.win(math.sin(math.radians(a)) * rr * .985, y, math.cos(math.radians(a)) * rr * .985, .7, 1.6, face=a, lit=(1., .62, .28) if lit else (0, 0, 0), bars=0)
    y = h + r * .7
    if not broken:
        for i in range(8): a = i / 8 * 2 * np.pi; k.beam((math.sin(a) * r * 1.1, y, math.cos(a) * r * 1.1), (math.sin(a) * r * 1.0, y + r * 1.9, math.cos(a) * r * 1.0), r * .16, r * .16, "wall", T)
        k.lathe([(r * 1.35, y + r * 1.85), (r * 1.25, y + r * 2.1), (r * .5, y + r * 2.7), (r * .42, y + r * 3.1), (0, y + r * 4.0)], 16, "roof", (.45, .50, .56)); k.lathe([(r * .75, y), (r * .85, y + r * .35), (r * .7, y + r * .38), (0, y + r * .3)], 14, "metal", cap=False)
        if lit: k.fire(0, y + r * .35, 0, f * r * .42); k.lamps.append((0, y + r, 0, 1., .55, .22, 10))
    else:
        rr = np.random.default_rng(3); [_rock(k, math.sin(a) * r * 1.1, y + rr.uniform(-.3, .6), math.cos(a) * r * 1.1, rr.uniform(.6, 1.3), int(a * 10), "wall", T, (1, 1, 1), True, 8) for a in np.linspace(0, 6, 12)]
    return k
@part
def beacon(): return light(Kit(83), 3.2, 24)
@part
def aqjar():                                # жарға ілінген қамал: +Z теңіз жаққа қарайды
    k = Kit(84); T = (.92, .93, .95); r = k.r
    with k.at(0, 0, 24): light(k, 6.4, 58, T=T, f=3.0)
    for s in (-1, 1):
        with k.at(s * 30, 0, 14): tower_(k, 5, 20, tint=T, rt=(.46, .52, .60), win=5, y0=-26, rh=13)
        with k.at(s * 34, 0, -26): tower_(k, 4.6, 15, tint=T, rt=(.46, .52, .60), win=4, y0=-14, rh=11)
        k.beam((s * 30, -14, 14), (s * 34, -14, -26), 2.6, 1, "wall", T) if 0 else None
        for i in range(4): z = 9 - i * 9.6; x = s * (30.6 + i * .95); k.box(x - 1.2, x + 1.2, -20, 10, z - 4.9, z + 4.9, "wall", T); k.crenel((x, z + 4.8), (x, z - 4.8), 10)
        for i in range(3): x = s * (24.5 - i * 8.6); z = 16 + i * 2.6; k.box(x - 4.5, x + 4.5, -26, 11, z - 1.2, z + 1.2, "wall", T); k.crenel((x - 4.3, z + 1), (x + 4.3, z + 1), 11); k.win(x, 5.5, z + 1.2, .6, 2, bars=0)
    for i in range(6): x = -27.5 + i * 11; (k.box(x - 5.6, x + 5.6, -14, 9, -28, -25.6, "wall", T), k.crenel((x - 5.5, -27.8), (x + 5.5, -27.8), 9)) if i not in (2, 3) else None
    with k.at(0, 0, -27): [tower_(k.at(s * 6.6, 0, 0).__enter__(), 3.6, 13, tint=T, rt=(.46, .52, .60), win=2, y0=-12, rh=9) if 0 else None for s in (-1, 1)]; k.box(-11, -3, -14, 12, -2.4, 2.4, "wall", T); k.box(3, 11, -14, 12, -2.4, 2.4, "wall", T); k.box(-3.1, 3.1, 7, 12, -2.4, 2.4, "wall", T, skip=""); k.crenel((-11, -2.2), (11, -2.2), 12)
    with k.at(-12, 0, -4, yaw=90):
        k.box(-13, 13, -8, 10, -6, 6, "wall", T); k.gable(26, 12, 10, .5, .5, .25, "roof", (.46, .52, .60), "wall", T, 10); [k.win(x, 3.4, 6, 1.2, 4.2, bars=1) for x in np.linspace(-10, 10, 6)]; [k.box(x - .5, x + .5, 0, 8, 6, 7.2, "wall", T) for x in np.linspace(-12, 12, 7)]; chimney(k, 9, -2, 14, 23, 1.4, T, 1.)
    with k.at(16, 0, -10): fjord_into(k, 9, 7, 2, 5)
    with k.at(17, 0, 3, yaw=-90): fjord_into(k, 8, 6, 2, 6)
    for i in range(9):                       # жарға ілінген үйлер
        x = -26 + i * 6.6 + r.uniform(-1, 1); y = -9 - r.uniform(0, 13); z = 20.5 - abs(x) * .14
        with k.at(x, y, z + 2.4): house(k, 5.2, 4.4, 1, 300 + i, stone=0, wall="wood", wt=[(.55, .46, .42), (.80, .36, .28), (.92, .80, .58)][i % 3], beams=False, rt=(.50, .54, .60), dorm=0, found=.2, rh=2.6, chim=i % 2); [k.beam((sx * 2.2, .1, 2.0), (sx * 2.0, -4.2, -2.6), .28, .28, "wood", (.7, .6, .5)) for sx in (-1, 1)]; k.box(-3.4, 3.4, -.1, .12, -2.4, 3.6, "wood", (.95, .85, .72), skip="")
    return k
def fjord_into(k, w, d, fl, s): return house(k, w, d, fl, 260 + s, stone=1, jet=.2, wall="wood", wt=(.60, .50, .45), beams=False, rt=(.50, .54, .60), dorm=1, st=(.8, .82, .86), rh=d * .8, found=4)
@part
def shamq():                                # Шамқорған: оты сөнген, терезесі қараңғы қамал
    k = Kit(85); T = (.52, .53, .56); no = (0, 0, 0); r = k.r
    with k.at(0, 0, 14): light(k, 6.0, 40, False, T, broken=True)
    for x, z, h in ((-26, 20, 17), (26, 20, 11), (-28, -22, 13), (28, -22, 18)):
        with k.at(x, 0, z): tower_(k, 4.8, h, roof=0 if h in (11, 13) else 1, tint=T, rt=(.34, .35, .38), win=4, y0=-20, rh=10, lit=no)
    for s in (-1, 1):
        for i in range(4): z = 14.5 - i * 9.6; h = 9 - (i == 2 and s > 0) * 5; k.box(s * 27 - 1.2, s * 27 + 1.2, -18, h, z - 4.9, z + 4.9, "wall", T); k.crenel((s * 27, z + 4.8), (s * 27, z - 4.8), h) if h > 8 else None
        k.box(min(s * 5, s * 25), max(s * 5, s * 25), -18, 9, 19, 21.4, "wall", T); k.box(min(s * 4, s * 26), max(s * 4, s * 26), -18, 9, -23.4, -21, "wall", T)
    k.box(-4.1, 4.1, 6, 9, -23.4, -21, "wall", T, skip="")
    with k.at(-9, 0, -6): k.box(-9, 9, -6, 12, -7, 7, "wall", T); k.gable(18, 14, 9, .5, .5, .3, "roof", (.34, .35, .38), "wall", T, 12); [k.win(x, 5, 7, 1.1, 3, lit=no) for x in (-6, -2, 2, 6)]
    for i in range(18): _rock(k, r.uniform(14, 40), -.4, r.uniform(-12, 4), r.uniform(.7, 1.9), i, "wall", T, (1, .8, 1), True, 8)
    return k
@part
def bench(): k = Kit(86); k.box(-1.3, 1.3, .42, .50, -.22, .22, "wood", (1, .9, .78), skip=""); [k.box(x - .06, x + .06, -.3, .42, -.2, .2, "wood") for x in (-1.0, 1.0)]; k.beam((-1.3, .95, -.3), (1.3, .95, -.3), .05, .22, "wood"); [k.beam((x, .4, -.2), (x, 1.05, -.32), .07, .07, "wood") for x in (-1.1, 1.1)]; return k
