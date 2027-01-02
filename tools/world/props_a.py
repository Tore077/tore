"""Ортақ заттар мен Тәж құрлығының үйлері, қамалы, кемелері."""
from kit import *
def facade(k, L, h, r, wall, wt, beams, win=True, door=None, gap=2.3, dark=(.40, .29, .20), lit=(1., .62, .28), ws=(.85, 1.15)):
    """Бір қабырға (жазықтық z=0, алды +Z): сылақ, ағаш қаңқа, терезе, есік."""
    k.poly([(-L / 2, 0, 0), (L / 2, 0, 0), (L / 2, h, 0), (-L / 2, h, 0)], wall, wt, out=(0, 0, 1)); n = max(1, int(L / gap)); xs = [(-L / 2 + L * (i + .5) / n) for i in range(n)]
    for i, x in enumerate(xs):
        if door is not None and i == door % n: k.door(x, 0, 0, min(1.1, L / n * .7), 2.05, tint=(.8 + r.uniform(-.2, .3), .7, .6), arch=r.random() < .3)
        elif win and r.random() < (.9 if n < 4 else .75): k.win(x, .95, 0, min(ws[0], L / n * .55), ws[1], lit=lit if r.random() < .8 else (.0, .0, .0), frame=dark)
    if beams:
        with k.detail():
            b = lambda a, c, t=.17: k.beam((*a, .02), (*c, .02), t, .10, "wood", dark, ends=False)
            b((-L / 2, .08), (L / 2, .08)); b((-L / 2, h - .08), (L / 2, h - .08), .2); cuts = [-L / 2 + .08] + [(a + c) / 2 for a, c in zip(xs[:-1], xs[1:])] + [L / 2 - .08]
            for x in cuts: b((x, 0), (x, h))
            if L > 3.2:
                q = (cuts[1] - cuts[0]) * .8; b((cuts[0], h * .52), (cuts[0] + q * .45, .1), .13); b((cuts[-1], h * .52), (cuts[-1] - q * .45, .1), .13)
                for i, x in enumerate(xs):
                    if r.random() < .5: b((cuts[i], .85), (cuts[i + 1], .85), .12)
def chimney(k, x, z, y0, y1, w=.7, tint=(.9, .84, .8), smoke=.7, lay="wall"):
    k.box(x - w / 2, x + w / 2, y0, y1, z - w / 2, z + w / 2, lay, tint); k.block(x - w / 2 - .09, x + w / 2 + .09, y1 - .02, y1 + .13, z - w / 2 - .09, z + w / 2 + .09, "rock", np.array(tint) * .95, .03, 3); k.lathe([(.17, y1 + .12), (.13, y1 + .44), (.155, y1 + .47), (.155, y1 + .52), (.10, y1 + .52), (.09, y1 + .3), (0, y1 + .3)], 10, "plaster", (.72, .46, .34), cap=False) if 0 else k.box(x - .16, x + .16, y1 + .13, y1 + .45, z - .16, z + .16, "plaster", (.70, .44, .32))
    if smoke: k.smoke(x, y1 + .5, z, smoke)
def dormer(k, x, y, z, w, d, h, wall, wt, rt, lit):
    with k.at(x, y, z):
        for s in (-1, 1): k.poly([(s * w / 2, 0, 0), (s * w / 2, h, 0), (s * w / 2, h, -d), (s * w / 2, 0, -d)], wall, wt, out=(s, 0, 0))
        k.poly([(-w / 2, 0, 0), (w / 2, 0, 0), (w / 2, h, 0), (0, h + w * .55, 0), (-w / 2, h, 0)], wall, wt, out=(0, 0, 1)); k.win(0, .25, 0, w * .55, h * .75, lit=lit)
        for s in (-1, 1): k.poly([(s * (w / 2 + .2), h - .22, .25), (0, h + w * .55 + .05, .25), (0, h + w * .55 + .05, -d - 1.), (s * (w / 2 + .2), h - .22, -d)], "roof", rt, out=(s, 1, 0)); k.poly([(s * (w / 2 + .2), h - .32, .24), (0, h + w * .55 - .05, .24), (0, h + w * .55 + .05, .25), (s * (w / 2 + .2), h - .22, .25)], "wood", (.7, .6, .5), out=(0, 0, 1))
def house(k, w, d, fl, seed, stone=1, jet=.35, rh=None, wall="plaster", wt=(1, 1, 1), rt=(1, 1, 1), beams=True, chim=1, hip=0., dorm=1, lit=(1., .62, .28), found=2.8, fh=2.7, lay="roof", st=(1, 1, 1), over=.45, dark=(.8, .75, .7)):
    r = np.random.default_rng(seed); k.box(-w / 2 - .14, w / 2 + .14, -found, .42, -d / 2 - .14, d / 2 + .14, "rubble" if lay == "thatch" else "wall", np.array(st) * (.95 if lay == "thatch" else .85)); y = .42; W, D = w / 2, d / 2
    for f in range(fl):
        if f and jet: k.poly([(-W - jet, y, -D - jet), (W + jet, y, -D - jet), (W + jet, y, D + jet), (-W - jet, y, D + jet)], "wood", (.7, .6, .5), out=(0, -1, 0)); W += jet; D += jet
        if f and jet and w > 5:
            with k.detail(): [k.beam((x, y - .1, D - jet - .05), (x, y - .1, D + .06), .16, .18, "wood", dark) for x in np.linspace(-W + .3, W - .3, int(w / 1.3))]
        m, t = ("rubble" if lay == "thatch" else "wall", st) if f < stone else (wall, wt)
        for i, (L, o) in enumerate(((2 * W, D), (2 * D, W), (2 * W, D), (2 * D, W))):
            with k.at(yaw=i * 90):
                with k.at(0, y, o): facade(k, L, fh, r, m, t, beams and f >= stone, door=int(r.integers(0, 9)) if f == 0 and i == 0 else None, lit=lit, dark=dark)
        y += fh
    rh = rh or D * 1.25; k.gable(2 * W, 2 * D, rh, over, .4, .16, lay, rt, wall if fl > stone else "wall", wt if fl > stone else st, y, hip)
    if beams and not hip and fl > stone:
        with k.detail():
            for s in (-1, 1):
                for a, b in (((D * .98, 0), (0, rh * .98)), ((-D * .98, 0), (0, rh * .98)), ((0, 0), (0, rh * .95)), ((D * .5, rh * .02), (D * .5, rh * .48)), ((-D * .5, rh * .02), (-D * .5, rh * .48)), ((-D * .55, rh * .45), (D * .55, rh * .45))): k.beam((s * (W + .03), y + a[1], a[0]), (s * (W + .03), y + b[1], b[0]), .10, .16, "wood", dark, ends=False)
    for s in (-1, 1): k.win(s * W, y + rh * .16, 0, .7, .9, face=90 * s, lit=lit)
    for i in range(dorm):
        x = (i - (dorm - 1) / 2) * W * 1.1 + r.uniform(-.3, .3); dw = 1.5; q = .30; dormer(k, x, y + rh * q * .75, D * (1 - q) + .55, dw, D * .75, 1.05, wall, wt, rt, lit)
    for i in range(chim): chimney(k, (W - .9) * (1 if (seed + i) % 2 else -1), -D * .30, y - 1, y + rh + .9, st and .72)
    k.top = y + rh; return k
def prop(name, seed=1): k = Kit(seed); k.name = name; return k
from bits import *
PARTS = {}
def part(f): PARTS[f.__name__] = f; return f
def variants(base, fn, n):
    for i in range(n): PARTS[f"{base}{i}"] = (lambda i: lambda: fn(i))(i)
R1 = [(1.05, .85, .78), (.92, .70, .62), (.78, .74, .74), (1.12, .95, .80), (.70, .62, .60), (.98, .78, .66)]; P1 = [(1.0, .98, .92), (1.05, .94, .78), (.92, .88, .82), (1.06, 1.0, .90), (.95, .84, .70), (.98, .92, .88)]
def taj(i): k = Kit(i); a = [(8, 6.5, 2), (6.4, 8.2, 3), (10.5, 7, 2), (7.2, 6, 2), (12.5, 8, 3), (6, 6.6, 3)][i]; return house(k, *a, 40 + i, stone=1, rt=R1[i], wt=P1[i], dorm=[1, 1, 2, 0, 3, 1][i], hip=[0, 0, .35, 0, .3, 0][i])
variants("taj", taj, 6)
def cottage(i): k = Kit(i); a = [(7.5, 5.6, 1), (9.5, 6, 1), (6, 5.2, 1)][i]; return house(k, *a, 60 + i, stone=1 if i == 1 else 0, rt=(1, 1, 1), wt=P1[i], lay="thatch", dorm=0, rh=a[1] * .72, over=.6)
variants("cot", cottage, 3)
@part
def barn(): k = Kit(3); house(k, 14, 8.5, 1, 71, stone=0, wall="wood", wt=(.95, .9, .85), beams=False, dorm=0, chim=0, fh=4.2, rt=(.85, .7, .62)); k.door(0, .42, 4.27, 3.4, 3.6, tint=(.7, .6, .5)); return k
@part
def hall():                                 # қала кеңесі, кітапхана сияқты үлкен тас үй
    k = Kit(5); k.box(-14, 14, -3, 1.2, -8, 8, "wall", (.85, .84, .82)); r = np.random.default_rng(2)
    for i, (L, o) in enumerate(((27, 7.5), (15, 13.5), (27, 7.5), (15, 13.5))):
        with k.at(yaw=i * 90):
            k.poly([(-L / 2, 1.2, o), (L / 2, 1.2, o), (L / 2, 11, o), (-L / 2, 11, o)], "wall", (1.12, 1.08, 1.0), out=(0, 0, 1)); n = int(L / 3.6)
            for j in range(n + 1): x = -L / 2 + L * j / n; k.box(x - .45, x + .45, -1, 9.4, o, o + .9, "wall", (1.0, .97, .90)); k.taper(.9, .9, .1, .1, 9.4, 11.2, "wall") if 0 else None
            for j in range(n):
                x = -L / 2 + L * (j + .5) / n
                if i == 0 and j == n // 2: k.door(x, 1.2, o, 2.4, 4.2, arch=True); continue
                k.poly([(x - .75, 3.2, o + .03), (x + .75, 3.2, o + .03)] + [(x + math.cos(t) * .75, 7.6 + math.sin(t) * 1.1, o + .03) for t in np.linspace(0, np.pi, 8)], "win", (1., .70, .36), [(0, 3), (1, 3)] + [(.5 + math.cos(t) * .5, .5 - math.sin(t) * .5) for t in np.linspace(0, np.pi, 8)], out=(0, 0, 1))
    k.gable(27, 15, 11, .6, .6, .22, "roof", (.72, .74, .80), "wall", (1.1, 1.06, .98), 11)
    with k.at(0, 0, 0): k.box(-2.6, 2.6, 10, 27, -2.6, 2.6, "wall", (1.08, 1.04, .96)); k.lathe([(4.0, 27), (2.6, 29.5), (0, 42)], 8, "roof", (.70, .72, .78), smooth=False, a0=22.5); [k.win(0, 22, 0, 1.1, 2.6, face=f) if 0 else None for f in range(4)]
    for f in range(4):
        with k.at(yaw=f * 90): k.win(0, 21.5, 2.6, 1.2, 3., bars=0)
    k.steps(5, 5); k.smoke(9, 21, 0, .6); return k
def tower_(k, r, h, roof=1, lay="wall", tint=(1, 1, 1), rt=(.74, .66, .64), n=16, y0=-4., win=3, lit=(1., .62, .28), flare=.7, rr=None, rh=None, rl="roof"):
    k.lathe([(r * 1.12, y0), (r * 1.08, 1.5), (r, 3.0), (r * .97, h), (r + flare, h + 1.1), (r + flare, h + 2.6)], n, lay, tint)
    with k.detail(): [k.beam((math.sin(a) * r * .95, h + .1, math.cos(a) * r * .95), (math.sin(a) * (r + flare), h + 1.0, math.cos(a) * (r + flare)), .34, .5, lay, np.array(tint) * .9) for a in np.arange(n) / n * 2 * np.pi]
    if roof: rr = rr or r + flare + .55; rh = rh or r * 2.7; k.lathe([(rr, h + 2.45), (rr * .55, h + 2.6 + rh * .40), (0, h + 2.6 + rh)], n, rl, rt); k.lathe([(rr, h + 2.45), (r, h + 2.6)], n, "wood", (.5, .4, .35)); k.beam((0, h + 2.4 + rh, 0), (0, h + 4.4 + rh, 0), .10, .10, "metal", (.6, .5, .4))
    else:
        for i in range(n):
            if i % 2: continue
            a = (i + .5) / n * 2 * np.pi
            with k.at(math.sin(a) * (r + flare - .22), h + 2.6, math.cos(a) * (r + flare - .22), yaw=math.degrees(a)): q = (r + flare) * np.pi / n * .98; k.box(-q, q, 0, 1.1, -.24, .24, lay, tint)
        k.lathe([(r + flare - .5, h + 2.6), (0, h + 2.5)], n, "wood", (.6, .55, .5))
    for i in range(win): a = i * 137.5; y = h * (.35 + .5 * i / max(win, 1)); k.win(math.sin(math.radians(a)) * r * .985, y, math.cos(math.radians(a)) * r * .985, .55, 1.5, face=a, lit=lit, bars=0, sill=False)
@part
def wall10(): k = Kit(); k.taper(10.05, 3.4, 10.05, 2.5, -5, 2, "wall", (.92, .90, .86), cap=False); k.box(-5.02, 5.02, 2, 8, -1.25, 1.25, "wall", (1, .98, .94)); k.box(-5.02, 5.02, 8, 8.25, -1.5, 1.6, "wall", (.88, .86, .82)); k.crenel((-5, 1.38), (5, 1.38), 8.25); k.crenel((-5, -1.38), (5, -1.38), 8.25, h=.45, w=9.4, gap=.6); return k
@part
def wtower(): k = Kit(); tower_(k, 4.0, 11.5); k.lamp(0, 13, 5.2); return k
@part
def gate():
    k = Kit()
    for s in (-1, 1):
        with k.at(s * 6.2, 0, 0): tower_(k, 3.9, 14, win=4)
    a = [(math.cos(t) * 2.6, 4.2 + math.sin(t) * 2.6) for t in np.linspace(0, np.pi, 13)]
    for z in (2.6, -2.6):
        p = [(2.6, 0)] + a + [(-2.6, 0)]
        for i in range(len(p) - 1): (x0, y0), (x1, y1) = p[i], p[i + 1]; k.poly([(x0, y0, z), (x1, y1, z), (x1 * 1.0 if abs(x1) < 2.59 else np.sign(x1) * 3.2, 11, z), (x0 if abs(x0) < 2.59 else np.sign(x0) * 3.2, 11, z)], "wall", (1, .98, .94), out=(0, 0, z))
        for (x0, y0), (x1, y1) in zip(a[:-1], a[1:]): k.beam((x0 * 1.06, y0 + .05, z), (x1 * 1.06, y1 + .05, z), .5, .55, "wall", (.82, .80, .76), ends=False)
    for (x0, y0), (x1, y1) in zip([(2.6, 0)] + a, a + [(-2.6, 0)]): k.poly([(x0, y0, 2.6), (x1, y1, 2.6), (x1, y1, -2.6), (x0, y0, -2.6)], "wall", (.7, .68, .66), out=(-(x0 + x1), -(y0 + y1) + 8.4, 0))
    k.box(-3.2, 3.2, 11, 11.4, -3, 3, "wall"); k.crenel((-3, 2.8), (3, 2.8), 11.4); k.crenel((-3, -2.8), (3, -2.8), 11.4); k.box(-8, 8, -5, .0, -4.5, 4.5, "wall", (.8, .78, .74))
    with k.detail(): [k.beam((x, 4.6, 1.2), (x, 7.0, 1.2), .12, .12, "metal") for x in np.linspace(-2.4, 2.4, 9)]; [k.beam((-2.6, y, 1.2), (2.6, y, 1.2), .12, .12, "metal") for y in (4.9, 5.6, 6.3)]
    for s in (-1, 1): k.fire(s * 3.0, 3.2, 3.1, .5); k.beam((s * 3.0, 2.3, 2.7), (s * 3.0, 3.2, 3.1), .1, .1, "metal"); banner(k, s * 6.2, 11.5, 4.1, 1.6, 5.5, (1.35, .32, .26))
    return k
def banner(k, x, y, z, w, h, tint, face=0, em=1):
    with k.at(x, y, z, yaw=face):
        k.beam((-w * .62, .05, .12), (w * .62, .05, .12), .10, .10, "wood", (.7, .6, .5)); k.sheet(lambda u, v: ((u - .5) * w, -v * h * (1 - .12 * abs(u - .5) * 2 * (v > .99)), .14 + .02 * math.sin(u * 9)), 4, 7, "sail", tint, lambda u, v: v * .55, two=True)
        if em: k.sheet(lambda u, v: ((u - .5) * w * .5, -h * .3 - v * w * .55, .175 + .02 * math.sin((u * .5 + .25) * 9)), 2, 2, "gold", (1, 1, 1), lambda u, v: (.3 + v * .15) * .55)
@part
def keep():                                 # Ордатас қамалы
    k = Kit(9); T = (1.04, 1.01, .95); rt = (.62, .66, .74)
    k.taper(74, 58, 70, 54, -10, 5, "wall", (.86, .84, .80))
    for i, (L, o) in enumerate(((66, 25.5), (50, 33.5), (66, 25.5), (50, 33.5))):
        with k.at(yaw=i * 90):
            n = int(L / 10); q = L / n / 2
            for s in -L / 2 + q + np.arange(n) * 2 * q:
                if i == 0 and abs(s) < 6: continue
                k.box(s - q - .05, s + q + .05, 4.5, 14, o - 1.3, o + 1.2, "wall", T); k.crenel((s - 5, o + 1.1), (s + 5, o + 1.1), 14.); k.win(s, 8.6, o + 1.2, .5, 1.8, bars=0, sill=False)
    for x in (-33, 33):
        for z in (-25, 25):
            with k.at(x, 5, z): tower_(k, 5.2, 19, tint=T, rt=rt, win=5, y0=-14, rh=17)
    for s in (-1, 1):
        with k.at(s * 6.4, 5, 26.5): tower_(k, 3.7, 15, tint=T, rt=rt, win=3, y0=-14, rh=12)
    k.box(-4, 4, 11, 17, 24, 28, "wall", T); k.crenel((-3, 27.8), (3, 27.8), 17); k.door(0, 5, 28.0, 4.6, 5.8, arch=True, tint=(.6, .5, .42))
    with k.at(0, 5, 27): k.at
    for i in range(18): k.box(-3.6, 3.6, -8, 5 - i * .42, 28 + i * .8, 28.8 + i * .8, "wall", (.86, .84, .80), skip="bn")
    # басты мұнара
    k.taper(25, 25, 23, 23, 4, 12, "wall", T, cap=False); k.box(-11.5, 11.5, 12, 46, -14.5, 8.5, "wall", T)
    for f, (cx, cz) in enumerate(((0, 8.5), (11.5, -3), (0, -14.5), (-11.5, -3))):
        with k.at(cx, 0, cz, yaw=f * 90):
            for x in (-11.0, -3.8, 3.8, 11.0): k.box(x - .7, x + .7, 6, 43, 0, 1.0, "wall", np.array(T) * .95)
            for y in (15, 22, 29, 36.5):
                for x in (-7.4, 0, 7.4): k.poly([(x - .8, y, .04), (x + .8, y, .04)] + [(x + math.cos(t) * .8, y + 3.4 + math.sin(t) * .9, .04) for t in np.linspace(0, np.pi, 7)], "win", (1., .66, .32), [(0, 2), (1, 2)] + [(.5 + math.cos(t) * .5, .4 - math.sin(t) * .4) for t in np.linspace(0, np.pi, 7)], out=(0, 0, 1))
            with k.detail(): [k.box(x - .3, x + .3, 45, 46.2, 0, 1.5, "wall", np.array(T) * .9) for x in np.linspace(-11, 11, 14)]
    k.box(-13, 13, 46.2, 47, -16, 10, "wall", np.array(T) * .92)
    for a, b in (((-13, 9.7), (13, 9.7)), ((-13, -15.7), (13, -15.7)), ((12.7, -16), (12.7, 10)), ((-12.7, -16), (-12.7, 10))): k.crenel(a, b, 47)
    for x in (-12, 12):
        for z in (-15, 9):
            with k.at(x, 40, z): k.lathe([(0, -4), (2.6, 1), (2.6, 15), (3.1, 16), (3.1, 17)], 12, "wall", T); k.lathe([(3.7, 16.8), (2.0, 22), (0, 31)], 12, "roof", rt)
    with k.at(0, 47, -3): k.box(-7, 7, 0, 9, -7, 7, "wall", T); k.gable(14, 14, 15, .6, .6, .25, "roof", rt, "wall", T, 9, hip=.75); [k.win(x, 3, 7, 1.1, 3.4, bars=1) for x in (-4, 0, 4)]; k.beam((0, 23, 0), (0, 36, 0), .22, .22, "wood", (.7, .6, .5)); k.sheet(lambda u, v: (u * 9 + .1, 35.5 - v * 4.4 * (1 - u * .35), .4 * math.sin(u * 6)), 8, 4, "sail", (1.4, .32, .26), lambda u, v: u, two=True)
    # тақ залы мен қосымша үйлер
    with k.at(-21, 5, -6, yaw=90):
        k.box(-14, 14, 0, 11, -6.5, 6.5, "wall", T); k.gable(28, 13, 11, .6, .6, .22, "roof", rt, "wall", T, 11)
        for x in np.linspace(-11, 11, 6): k.box(x - 2.4, x - 1.6, 0, 9, 6.5, 7.8, "wall", np.array(T) * .95); k.win(x, 3.2, 6.5, 1.3, 4.6, bars=1)
    with k.at(21, 5, 2): house(k, 13, 9, 3, 90, stone=2, wt=P1[1], rt=rt, dorm=2)
    with k.at(20, 5, -16): house(k, 10, 8, 2, 91, stone=1, wt=P1[0], rt=rt, dorm=1)
    with k.at(0, 0, 0): [k.fire(s * 4.4, 8.4, 28.8, .7) for s in (-1, 1)]
    return k
@part
def nwall():                                # Ат қабырғасы: халықтың аттары қашалған тас
    k = Kit(4); k.box(-23, 23, -2, .5, -5, 5, "wall", (.8, .79, .77)); k.box(-21, 21, .5, 1.0, -3.6, 3.6, "wall", (.86, .85, .83)); k.taper(38, 3.4, 36.5, 2.3, 1, 19, "paint", (.40, .40, .42)); k.box(-19, 19, 19, 20, -1.7, 1.7, "wall", (.78, .77, .76)); r = np.random.default_rng(5)
    for z in (1, -1):
        for j in range(30):
            y = 2.0 + j * .55; q = 1.7 - (y - 1) / 18 * .55; x = -17.6
            while x < 17.2:
                w = r.uniform(.5, 1.5); f = r.random() < .12 + .5 * (j > 24)
                with k.detail(): k.poly([(x, y, z * (q + .02)), (x + w, y, z * (q + .02)), (x + w, y + .30, z * (q + .005)), (x, y + .30, z * (q + .005))], "glow" if f else "paint", (.30, .21, .08) if f else (.20, .20, .21), [(x, y), (x + w, y), (x + w, y + .3), (x, y + .3)], out=(0, 0, z))
                x += w + .22
    for s in (-1, 1): k.box(s * 20.5 - 1, s * 20.5 + 1, .5, 4, 2, 4, "wall", (.85, .84, .82)); k.fire(s * 20.5, 4.1, 3, 1.1); k.beam((s * 12, 1, 2.6), (s * 11.6, 13, 2.0), .12, .1, "wood"); k.beam((s * 12.9, 1, 2.6), (s * 12.5, 13, 2.0), .12, .1, "wood"); [k.beam((s * 12.0 - s * .03 * i, 1.4 + i * .45, 2.55 - i * .02), (s * 12.9 - s * .03 * i, 1.4 + i * .45, 2.55 - i * .02), .07, .07, "wood") for i in range(26)]
    return k
@part
def stall():
    k = Kit(6); r = k.r; k.box(-1.6, 1.6, 0, .95, .2, 1.1, "wood", (.95, .85, .75)); [k.beam((x, 0, z), (x, 2.6 - (z > 0) * .45, z), .10, .10, "wood", (.8, .7, .6)) for x in (-1.7, 1.7) for z in (-1.1, 1.2)]; k.sheet(lambda u, v: ((u - .5) * 3.9, 2.68 - v * .62 - .14 * math.sin(math.pi * u), (v - .5) * 2.9 + .1), 6, 4, "sail", (1.2, .55, .42), lambda u, v: .10 * v, two=True)
    for i in range(9): k.lump(r.uniform(.10, .17), "paint", (r.uniform(.4, 1.), r.uniform(.2, .7), .15), i, .1, 6) if 0 else None
    with k.detail():
        for i in range(12):
            with k.at(r.uniform(-1.4, 1.4), 1.03, r.uniform(.35, .95)): k.lump(r.uniform(.07, .13), "paint", (r.uniform(.5, 1.), r.uniform(.25, .7), .15), i, .1, 6)
    return k
@part
def crates():
    k = Kit(7); r = k.r
    for x, y, z, s, a in ((0, 0, 0, .95, 8), (1.1, 0, .2, .8, -12), (.3, .95, 0, .7, 25), (-1.1, 0, .1, .7, 40)):
        with k.at(x, y, z, yaw=a):
            h = s / 2; W = np.array((1.02, .92, .78)) * r.uniform(.85, 1.1)
            with k.distant(): k.box(-h, h, 0, s, -h, h, "wood", W * .8)
            with k.detail():                # тақтайдан қағылған: арасы ашық, қиғаш тіреуі, шегесі бар
                k.box(-h + .05, h - .05, .04, s - .04, -h + .05, h - .05, "wood", (.16, .14, .12)); n = max(3, round(s / .21)); w = (s - .02) / n; m = .055
                for f in range(4):
                    with k.at(yaw=90 * f):
                        [stick(k, (-h + .01 + w * (i + .5), .015, h - .035), (-h + .01 + w * (i + .5), s - .015 - r.uniform(0, .012), h - .035), w - .014, .030, "log", W * r.uniform(.78, 1.12), .005, (0, 0, 1)) for i in range(n)]
                        [stick(k, (-h - .004, q, h - .006), (h - .034 + .03, q, h - .006), .105, .034, "log", W * r.uniform(.70, .92), .006, (0, 0, 1)) for q in (m, s - m)]; [dome(k, (u, q, h + .011), (0, 0, 1), .010, m=4) for u in (-h + .06, h - .06) for q in (m, s - m)]
                        if f % 2 == 0: stick(k, (-h + .06, m + .06, h - .008), (h - .06, s - m - .06, h - .008), .085, .028, "log", W * .82, .005, (0, 0, 1))
                [stick(k, (-h + .01 + w * (i + .5), s - .012, -h + .012), (-h + .01 + w * (i + .5), s - .012, h - .012), w - .012, .030, "log", W * r.uniform(.8, 1.14), .005) for i in range(n)]; [stick(k, (-h + .03, s + .014, q * (h - .13)), (h - .03, s + .014, q * (h - .13)), .09, .026, "log", W * .8, .005) for q in (-1, 1)]
    return k
@part
def barrels():
    k = Kit(9); r = k.r; P = [(.268, 0), (.318, .16), (.352, .34), (.360, .50), (.352, .66), (.318, .84), (.268, 1.0)]
    for x, z, q in ((0, 0, 0), (.8, .15, 0), (.35, .75, 0), (-.7, .5, 90)):
        W = np.array((.94, .80, .64)) * r.uniform(.85, 1.12)
        with k.at(x, .37 if q else 0, z, roll=q, yaw=q * .3):
            with k.distant(): k.lathe(P[::2] + [P[-1]], 9, "wood", W)
            with k.detail():                # тақтайшалары бөлек, құрсауы шығып тұр, қақпағы ішке батқан
                n = 16; a = np.arange(n + 1) / n * 2 * np.pi
                for i in range(n):
                    t = W * r.uniform(.76, 1.12); g = .05 * (a[1] - a[0]); u = r.uniform(0, 3)
                    for (r0, y0), (r1, y1) in zip(P[:-1], P[1:]): q_ = [(math.sin(b) * c, y, math.cos(b) * c) for b, c, y in ((a[i] + g, r0, y0), (a[i + 1] - g, r0, y0), (a[i + 1] - g, r1, y1), (a[i] + g, r1, y1))]; k.poly(q_, "log", t, [(u, y0), (u + .13, y0), (u + .13, y1), (u, y1)], out=(math.sin(a[i] + .2), 0, math.cos(a[i] + .2)))
                k.lathe([(c - .010, y) for c, y in P], n, "wood", W * .22, cap=False); [band(k, c + .008, y - .028, y + .028, .012, tint=IRON, n=n) for c, y in ((.296, .075), (.339, .235), (.339, .765), (.296, .925))]; [dome(k, (math.sin(b) * (c + .008), y, math.cos(b) * (c + .008)), (math.sin(b), 0, math.cos(b)), .009, tint=T(IRON, 1.3), m=5) for c, y, b in ((.292, .075, .4), (.334, .235, .5), (.334, .765, .3), (.292, .925, .6))]
                for y, o in ((.955, 1), (.045, -1)): [k.poly([(max(-e, x0 + .003), y, -math.sqrt(max(e * e - x0 * x0, 0))), (x0 + .003, y, math.sqrt(max(e * e - x0 * x0, 0))), (x1 - .003, y, math.sqrt(max(e * e - x1 * x1, 0))), (x1 - .003, y, -math.sqrt(max(e * e - x1 * x1, 0)))], "log", W * r.uniform(.8, 1.1), out=(0, o, 0)) for e in (.262,) for x0, x1 in zip(np.linspace(-.258, .258, 7)[:-1], np.linspace(-.258, .258, 7)[1:])]
                k.lathe([(.028, .0), (.028, .02), (0, .022)], 8, "log", W * .6) if q else None
    return k
@part
def cart():
    k = Kit(); k.box(-.85, .85, .75, .87, -1.5, 1.5, "wood", (.95, .85, .7), skip=""); [k.box(s * .85 - .04, s * .85 + .04, .87, 1.4, -1.5, 1.5, "wood") for s in (-1, 1)]; k.box(-.85, .85, .87, 1.4, -1.5, -1.42, "wood"); [k.beam((s * .5, .8, 1.5), (s * .45, .55, 3.6), .09, .09, "wood") for s in (-1, 1)]; [k.beam((s * .7, .8, z), (s * .7, -.1, z + .08), .08, .08, "wood") for s in (-1, 1) for z in (1.3, -1.35)]
    for s in (-1, 1): wheel(k, s * 1.0, .62, 0, .62, .1)
    with k.at(0, .9, -.1): k.lump(.95, "thatch", (1, 1, 1), 3, .2, 10, (.85, .7, 1.35))
    return k
def wheel(k, x, y, z, r, w, n=16, sp=8, tint=(.8, .68, .55), face=90):
    with k.at(x, y, z, yaw=face), k.distant(), k.at(0, 0, -w / 2, pitch=90): k.lathe([(r, 0), (r, w), (0, w)], 9, "wood", np.array(tint) * .72); k.lathe([(r, 0), (0, 0)], 9, "wood", np.array(tint) * .72, cap=False)
    with k.at(x, y, z, yaw=face), k.detail():
        for i in range(n): a, b = i / n * 2 * np.pi, (i + 1) / n * 2 * np.pi; k.beam((math.cos(a) * r * .93, math.sin(a) * r * .93, 0), (math.cos(b) * r * .93, math.sin(b) * r * .93, 0), r * .14, w, "wood", tint, up=(math.cos(a), math.sin(a), 0), ends=False)
        with k.detail(): [k.beam((0, 0, 0), (math.cos(a) * r * .9, math.sin(a) * r * .9, 0), r * .09, w * .6, "wood", tint, up=(0, 0, 1), ends=False) for a in np.arange(sp) / sp * 2 * np.pi]
        with k.at(0, 0, -w * .8, pitch=90): k.lathe([(r * .17, 0), (r * .17, w * 1.6)], 8, "wood", np.array(tint) * .8)
@part
def fence(): k = Kit(8); r = k.r; [k.beam((x, -.4, 0), (x + r.uniform(-.05, .05), 1.15 + r.uniform(-.08, .1), 0), .11, .11, "wood", (.95, .9, .85)) for x in (-2, 0)]; [k.beam((-2.05, y + r.uniform(-.05, .05), .06), (2.05, y + r.uniform(-.05, .05), .06), .05, .12, "wood", (1, .95, .88)) for y in (.45, .9)]; return k
@part
def hay():          # маяның беті тегіс конус емес: қабат-қабат үйілген пішен, шетінен сабақ шығып тұрады
    k = Kit(217); r = k.r; prof = [(1.52, -.2), (1.74, .35), (1.80, .85), (1.62, 1.35), (1.42, 1.85), (1.10, 2.35), (.72, 2.80), (.34, 3.15), (.10, 3.34)]; n = 26
    bump = lambda a, y: 1 + .050 * math.sin(3 * a + y * 2.1) + .035 * math.sin(7 * a - y * 3.7) + .028 * math.sin(13 * a + y * 9); m = len(prof) - 1
    k.sheet(lambda u, v: (lambda q, a: V(math.sin(a) * q[0] * bump(a, q[1]), q[1], math.cos(a) * q[0] * bump(a, q[1])))((np.interp(v * m, range(m + 1), [p[0] for p in prof]), np.interp(v * m, range(m + 1), [p[1] for p in prof])), u * 2 * math.pi), n, 18, "thatch", (1.18, 1.06, .78), uv=lambda u, v: (u * 9.6, v * 3.9))
    for i in range(150):
        v = r.uniform(0, 1) ** 1.3 * m; q, y = np.interp(v, range(m + 1), [p[0] for p in prof]), np.interp(v, range(m + 1), [p[1] for p in prof]); a = r.uniform(0, 6.283); q *= bump(a, y); d = V(math.sin(a), 0, math.cos(a)); c = V(-d[2], 0, d[0]); o = d * (q - .05) + V(0, y, 0); l, w = r.uniform(.28, .62), r.uniform(.05, .13); e = o + d * l * r.uniform(.25, .6) + V(0, -l * r.uniform(.45, .95), 0) + c * r.uniform(-.18, .18)
        k.poly([o - c * w, o + c * w, e + c * w * .25, e - c * w * .25], "thatch", np.array((1.25, 1.10, .78)) * r.uniform(.72, 1.15), out=d + V(0, .5, 0))
    k.beam((0, 3, 0), (.04, 3.9, .03), .07, .07, "wood"); return k
@part
def sign(): k = Kit(2); k.beam((0, -.4, 0), (0, 2.5, 0), .13, .13, "wood"); [k.box(-.1 + (i % 2) * -.9, .9 - (i % 2) * .9 + .1, 1.6 + i * .32, 1.86 + i * .32, .07, .12, "wood", (1.1, .95, .75)) for i in range(3)]; return k
@part
def post(): k = Kit(); k.beam((0, -.5, 0), (0, 3.0, 0), .14, .14, "wood", (.75, .65, .55)); k.beam((0, 2.9, 0), (.7, 2.9, 0), .10, .10, "wood", (.75, .65, .55)); k.beam((0, 2.35, 0), (.42, 2.86, 0), .07, .07, "wood", (.7, .6, .5)); k.lantern(.62, 2.22, 0, .26, .36, hang=.10); k.lamp(.62, 2.42, 0, e=1.0); return k
@part
def camp(): k = Kit(); [k.lump(.17, "rock", (.8, .78, .75), i, .2, 7) if 0 else None for i in range(1)]; k.r; [(_rock(k, math.cos(a) * .75, .05, math.sin(a) * .75, .17, i)) for i, a in enumerate(np.arange(9) / 9 * 6.283)]; [k.beam((math.cos(a) * .55, .0, math.sin(a) * .55), (math.cos(a + 2.9) * .12, .5, math.sin(a + 2.9) * .12), .12, .12, "wood", (.4, .35, .3)) for a in np.arange(5) / 5 * 6.283]; k.fire(0, .15, 0, 1.); k.smoke(0, 1.6, 0, .5); return k
def _rock(k, x, y, z, r, s, lay="rock", tint=(1, 1, 1), sq=(1, .7, 1), flat=False, cut=6, rough=.2, n=10, yaw=0):
    with k.at(x, y, z, yaw=yaw): k.lump(r, lay, tint, s, rough, n, sq, flat, cut)
def boulder(i): k = Kit(i); k.lump(1., "rock", (1, 1, 1), 20 + i, .30, 18, (1, .75, 1), False, 9); return k
variants("rock", boulder, 4)
# ---- жағалау мен кеме
@part
def pier10(): k = Kit(11); r = k.r; [k.box(-2.0, 2.0, 1.55 + r.uniform(-.015, .015), 1.66, z + .02, z + .60, "wood", np.array((.95, .9, .84)) * r.uniform(.8, 1.1), skip="") for z in np.arange(-5, 5, .625)]; [k.beam((x, 1.45, -5), (x, 1.45, 5), .22, .22, "wood", (.7, .64, .58)) for x in (-1.6, 1.6)]; [k.beam((x, -9, z), (x, 2.2 + r.uniform(0, .3), z), .32, .32, "wood", (.5, .46, .42)) for x in (-1.95, 1.95) for z in (-3.6, 0, 3.6)]; return k
def hull(k, L, B, H, dr, tint=(.75, .6, .48), rail=.5, n=18, lay="wood"):
    """Кеме денесі: L ұзындығы (z бойымен, тұмсығы +Z), B ені, H борты, dr суға батуы."""
    wd = lambda t: B / 2 * (1 - max(0, (t - .55) / .45) ** 2.2) * (1 - .22 * max(0, (.35 - t) / .35) ** 1.6); sh = lambda t: H * (1 + .55 * max(0, (t - .5) / .5) ** 2 + .42 * max(0, (.4 - t) / .4) ** 2)
    for s in (1, -1):
        k.sheet(lambda u, v: (s * wd(u) * (math.sin(min(v * 1.25, 1) * math.pi / 2) ** .7) * (1 + .05 * v), -dr + (sh(u) + dr) * v ** .85, (u - .5) * L * (1 + .06 * v * (u > .9))), n, 7, lay, tint, two=True)
        with k.detail():
            for q in (.62, 1.0): p = [(s * wd(u) * 1.06 * (1.0 if q == 1 else .985), -dr + (sh(u) + dr) * q ** .85, (u - .5) * L * (1 + .06 * q * (u > .9))) for u in np.linspace(0, 1, n + 1)]; [k.beam(a, b, .16, .20, lay, np.array(tint) * .7, ends=False) for a, b in zip(p[:-1], p[1:])]
    dk = lambda u: sh(u) - rail - .25; k.sheet(lambda u, v: ((v - .5) * 2 * wd(u) * .97, dk(u), (u - .5) * L), n, 2, "wood", (1.0, .88, .74), out=(0, 1, 0)); k.poly([(wd(0) * .97 * math.cos(t), 0 - dr + (sh(0) + dr) * (.5 + .5 * math.sin(t)), -L / 2) for t in np.linspace(-np.pi / 2, 1.5 * np.pi, 13)[:-1]], lay, np.array(tint) * .9, out=(0, 0, -1)); return wd, sh, dk
def mast(k, x, z, y0, h, yards, wind=1., tint=(1, 1, 1), furl=False):
    k.tube([(x, y0, z), (x, y0 + h * .6, z), (x, y0 + h, z)], [.24 * h / 16, .19 * h / 16, .09 * h / 16], 8, "wood", (.95, .82, .66))
    for y, w, hh in yards:
        k.tube([(x - w / 2, y0 + y, z + .25), (x, y0 + y, z + .32), (x + w / 2, y0 + y, z + .25)], [.05, .11, .05], 6, "wood", (.8, .7, .58))
        if furl: k.tube([(x - w * .45, y0 + y - .2, z + .3), (x, y0 + y - .28, z + .35), (x + w * .45, y0 + y - .2, z + .3)], [.16, .22, .16], 7, "sail", tint)
        else: k.sheet(lambda u, v: (x + (u - .5) * w * (.92 + .10 * v), y0 + y - v * hh, z + .35 + wind * hh * .22 * math.sin(math.pi * (.08 + v * .84)) * (1 - (2 * u - 1) ** 2 * .55)), 8, 6, "sail", tint, lambda u, v: .10 * math.sin(math.pi * v), two=True)
def ship(k, L=26, furl=True, st=(1, 1, 1), ht=(.75, .6, .48)):
    B = L * .27; H = L * .115; wd, sh, dk = hull(k, L, B, H, L * .075, ht); h = L * .92; mast(k, 0, L * .06, H * .5, h, [(h * .82, B * 1.15, h * .30), (h * .50, B * 1.6, h * .36)], tint=st, furl=furl); mast(k, 0, -L * .24, H * .6, h * .78, [(h * .60, B * 1.0, h * .30)], tint=st, furl=furl); k.beam((0, sh(1) - .2, L * .5), (0, sh(1) + L * .10, L * .70), .28, .28, "wood", (.9, .78, .62)); k.box(-wd(.1) * .92, wd(.1) * .92, dk(.1), dk(.1) + 2.1, -L * .48, -L * .30, "wood", (.95, .8, .62)); [k.win(x, dk(.1) + .7, -L * .48, .7, .8, face=180) for x in (-B * .2, 0, B * .2)]
    with k.detail():
        for s in (-1, 1): [k.beam((s * wd(u) * 1.02, sh(u) - .1, (u - .5) * L), (0, H * .5 + h * .86, zz), .045, .045, "cloth", (.45, .4, .35), ends=False) for u, zz in ((.44, L * .06), (.53, L * .06), (.62, L * .06), (.2, -L * .24), (.3, -L * .24))]
        k.beam((0, H * .5 + h * .95, L * .06), (0, sh(1) + L * .09, L * .69), .045, .045, "cloth", (.45, .4, .35), ends=False); k.beam((0, H * .5 + h * .95, L * .06), (0, H * .6 + h * .76, -L * .24), .04, .04, "cloth", (.45, .4, .35), ends=False)
    k.lamp(0, dk(.1) + 2.8, -L * .49, e=.8); return k
@part
def ship1(): return ship(Kit(12), 27)
@part
def ship2(): return ship(Kit(13), 20, False, (1.0, .92, .78), (.62, .52, .44))
@part
def boat(): k = Kit(14); hull(k, 5.2, 1.7, .62, .28, (.9, .76, .6), .25, 10); [k.box(-.72, .72, .28, .34, z - .14, z + .14, "wood", (1, .9, .75), skip="") for z in (-1.2, .3)]; k.beam((-.8, .5, -.6), (1.0, .62, 1.6), .06, .06, "wood"); return k
@part
def crane(): k = Kit(); k.box(-1.6, 1.6, -.5, .6, -1.6, 1.6, "wall"); k.beam((0, .6, 0), (0, 7.5, 0), .5, .5, "wood", (.8, .7, .58)); k.beam((0, 3.2, 0), (0, 9.0, 5.5), .34, .34, "wood", (.9, .78, .64)); k.beam((0, 7.3, 0), (0, 8.6, 5.0), .12, .12, "wood"); k.beam((0, 8.9, 5.4), (0, 3.2, 5.4), .05, .05, "cloth", (.4, .35, .3)); k.box(-.6, .6, 2.1, 3.1, 4.8, 6.0, "wood", skip=""); [k.beam((s * 1.3, .6, 0), (0, 4, 0), .2, .2, "wood", (.8, .7, .58)) for s in (-1, 1)]; wheel(k, .5, 1.8, -.4, 1.1, .2); return k
@part
def arch60():                               # өзен үстіндегі тас көпір, ұзындығы 60 м (z бойымен)
    k = Kit(15); n = 24; top = lambda t: 3.2 * (1 - (2 * t - 1) ** 2); W2 = 3.2; T = (1.0, .97, .9); A_ = [(a, b) for a, b in ((-20.5, 6.4), (0, 8.2), (20.5, 6.4))]
    for s in (1, -1):
        for i in range(120):
            z0, z1 = -30 + i * .5, -30 + (i + 1) * .5; t0, t1 = (z0 + 30) / 60, (z1 + 30) / 60; lo = lambda z: max([-9.] + [-2.2 + math.sqrt(max(0, 1 - ((z - c) / r) ** 2)) * r * .62 for c, r in A_ if abs(z - c) < r]); k.poly([(s * W2, lo(z0), z0), (s * W2, lo(z1), z1), (s * W2, top(t1) + .1, z1), (s * W2, top(t0) + .1, z0)], "wall", T, out=(s, 0, 0))
        with k.detail():
            for c, r in A_: p = [(s * (W2 + .06), -2.2 + math.sin(a) * (r + .25) * .62, c - math.cos(a) * (r + .25)) for a in np.linspace(.05, np.pi - .05, 15)]; [k.beam(a, b, .5, .55, "wall", (.80, .78, .74), up=(1, 0, 0), ends=False) for a, b in zip(p[:-1], p[1:])]
        for i in range(n): t0, t1 = i / n, (i + 1) / n; z0, z1 = -30 + t0 * 60, -30 + t1 * 60; k.poly([(s * W2, top(t0), z0), (s * W2, top(t1), z1), (s * W2, top(t1) + 1.0, z1), (s * W2, top(t0) + 1.0, z0)], "wall", T, out=(s, 0, 0)); k.poly([(s * (W2 - .4), top(t0), z0), (s * (W2 - .4), top(t1), z1), (s * (W2 - .4), top(t1) + 1.0, z1), (s * (W2 - .4), top(t0) + 1.0, z0)], "wall", T, out=(-s, 0, 0)); k.poly([(s * (W2 - .5), top(t0) + 1.0, z0), (s * (W2 + .1), top(t0) + 1.0, z0), (s * (W2 + .1), top(t1) + 1.0, z1), (s * (W2 - .5), top(t1) + 1.0, z1)], "wall", (.85, .83, .78), out=(0, 1, 0))
    for c, r in A_: p = [(-2.2 + math.sin(a) * r * .62, c - math.cos(a) * r) for a in np.linspace(0, np.pi, 17)]; [k.poly([(-W2, a[0], a[1]), (W2, a[0], a[1]), (W2, b[0], b[1]), (-W2, b[0], b[1])], "wall", (.72, .70, .67), out=(0, -2.2 - (a[0] + b[0]) / 2, c - (a[1] + b[1]) / 2)) for a, b in zip(p[:-1], p[1:])]
    for i in range(n): t0, t1 = i / n, (i + 1) / n; k.poly([(-W2, top(t0), -30 + t0 * 60), (-W2, top(t1), -30 + t1 * 60), (W2, top(t1), -30 + t1 * 60), (W2, top(t0), -30 + t0 * 60)], "wall", (.82, .78, .70), out=(0, 1, 0))
    return k
def ebridge(broken):
    """Ескікөпірдің бір аралығы, 44 м. broken: теңізге қараған сынық шеті."""
    k = Kit(16 + broken); T = (.92, .92, .88); r = k.r; e = 22 if not broken else 5; W2 = 7.
    for s in (1, -1):
        for i in range(44):
            z0, z1 = -22 + i, -21 + i
            if z1 > e: break
            j = r.uniform(-3, 0) if broken and z1 > e - 5 else 0; lo = lambda z: 21.5 - 17 * (1 - math.sqrt(max(0, 1 - ((abs(z) - 0) / 17.5) ** 2))) if abs(z) < 17.5 else -14; k.poly([(s * W2, lo(z0), z0), (s * W2, lo(z1), z1), (s * W2, 27.6 + j, z1), (s * W2, 27.6 + j, z0)], "wall", T, out=(s, 0, 0))
        with k.detail(): p = [(s * (W2 + .1), 21.5 - 17 * (1 - math.cos(a)) + .3, math.sin(a) * 17.8) for a in np.linspace(-1.5, 1.5 if not broken else .28, 20)]; [k.beam(a, b, 1.1, .8, "wall", (.78, .77, .74), up=(1, 0, 0), ends=False) for a, b in zip(p[:-1], p[1:])]; [k.box(s * (W2 - .1) - .5, s * (W2 - .1) + .5, 26.2, 27, z - .4, z + .4, "wall", (.8, .79, .76), skip="") for z in np.arange(-21, e - 1, 2.2)]
    a = np.linspace(-np.pi / 2, np.pi / 2 if not broken else .28, 20); q = [(21.5 - 17 * (1 - math.cos(t)), math.sin(t) * 17.5) for t in a]; [k.poly([(-W2, u[0], u[1]), (W2, u[0], u[1]), (W2, v[0], v[1]), (-W2, v[0], v[1])], "wall", (.62, .62, .60), out=(0, -1, -u[1] * .05)) for u, v in zip(q[:-1], q[1:])]
    for z, d in ((-22, 1), (22, -1)):
        if z > e: continue
        k.poly([(-W2, -14, z + d * 4.5), (W2, -14, z + d * 4.5), (W2, 4.5, z + d * 4.5), (-W2, 4.5, z + d * 4.5)], "wall", T, out=(0, 0, d))
    k.poly([(-W2, 26.4, -22), (W2, 26.4, -22), (W2, 26.4, e), (-W2, 26.4, e)], "wall", (.80, .78, .72), out=(0, 1, 0))
    for s in (1, -1): k.box(min(s * W2, s * (W2 - .7)), max(s * W2, s * (W2 - .7)), 26.4, 27.7, -22, e - (3 if broken else 0), "wall", T, skip="b"); [k.box(s * (W2 - .4) - .55, s * (W2 - .4) + .55, 27.7, 31.5, z - .55, z + .55, "wall", T) or k.taper for z in ((-11,) if broken else (-11, 11))]
    if broken:
        for i in range(26): _rock(k, r.uniform(-6.5, 6.5), r.uniform(22.6, 26.2), e + r.uniform(-1.4, .5), r.uniform(.6, 1.5), i, "wall", T, (1, 1, 1), True, 8)
        [k.beam((r.uniform(-6, 6), r.uniform(23, 26), e - 1), (r.uniform(-6, 6), r.uniform(23.5, 27), e + r.uniform(2, 5)), .25, .25, "metal", (.8, .55, .4)) for _ in range(5)]
        for i in range(9): _rock(k, r.uniform(-9, 9), -1.5, e + r.uniform(0, 16), r.uniform(1.5, 3.6), i + 40, "wall", T, (1, .8, 1.2), True, 8)
    return k
@part
def ebramp():                               # көпірге шығатын еңіс жол, 96 м
    k = Kit(18); T = (.92, .92, .88); n = 16; W2 = 7.; y = lambda t: 26.4 * ss(0, 1, t) * 1.0
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n; z0, z1 = -96 + t0 * 96, -96 + t1 * 96; k.poly([(-W2, y(t0), z0), (W2, y(t0), z0), (W2, y(t1), z1), (-W2, y(t1), z1)], "wall", (.80, .78, .72), out=(0, 1, 0))
        for s in (1, -1): k.poly([(s * W2, -9, z0), (s * W2, -9, z1), (s * W2, y(t1) + 1.3, z1), (s * W2, y(t0) + 1.3, z0)], "wall", T, out=(s, 0, 0)); k.poly([(s * (W2 - .7), y(t0), z0), (s * (W2 - .7), y(t1), z1), (s * (W2 - .7), y(t1) + 1.3, z1), (s * (W2 - .7), y(t0) + 1.3, z0)], "wall", T, out=(-s, 0, 0)); k.poly([(s * W2, y(t0) + 1.3, z0), (s * W2, y(t1) + 1.3, z1), (s * (W2 - .7), y(t1) + 1.3, z1), (s * (W2 - .7), y(t0) + 1.3, z0)], "wall", T, out=(0, 1, 0)); k.box(min(s * W2, s * (W2 + 1.2)), max(s * W2, s * (W2 + 1.2)), -9, y(t0) * .82, z0 + 2, z0 + 3.6, "wall", T)
    return k
@part
def stepb(): k = Kit(19); k.box(-3.4, 3.4, -1.5, 0, -1.15, 1.15, "wall", (.82, .80, .78), skip=""); return k
PARTS["ebr"] = lambda: ebridge(0); PARTS["ebrx"] = lambda: ebridge(1)
# ---- Тұзақала: аңшылар
@part
def pal(): k = Kit(21); r = k.r; [k.tube([(x, -2, 0), (x + r.uniform(-.06, .06), 4.6 + r.uniform(-.3, .4), 0), (x, 5.6 + r.uniform(-.3, .4), 0)], [.24, .22, .02], 6, "bark", (1.15, 1.05, .95)) for x in np.arange(-4.75, 5, .5)]; [k.beam((-5, y, -.3), (5, y, -.3), .16, .22, "wood") for y in (1.4, 3.6)]; return k
@part
def watch(): k = Kit(22); [k.beam((sx * 1.9, -1.5, sz * 1.9), (sx * 1.35, 8.4, sz * 1.35), .3, .3, "wood", (.85, .75, .64)) for sx in (-1, 1) for sz in (-1, 1)]; [k.beam((a[0] * 1.8, y, a[1] * 1.8), (b[0] * 1.5, y + 3, b[1] * 1.5), .14, .14, "wood") for y in (.6, 4.2) for a, b in (((1, 1), (-1, 1)), ((-1, 1), (-1, -1)), ((-1, -1), (1, -1)), ((1, -1), (1, 1)))]; k.box(-2.1, 2.1, 8.4, 8.6, -2.1, 2.1, "wood", skip=""); [k.box(x0, x1, 8.6, 9.6, z0, z1, "wood", (.95, .85, .74), skip="") for x0, x1, z0, z1 in ((-2.1, 2.1, 2.0, 2.1), (-2.1, 2.1, -2.1, -2.0), (2.0, 2.1, -2.1, 2.1), (-2.1, -2.0, -2.1, 2.1))]; [k.beam((sx * 1.9, 9.6, sz * 1.9), (sx * 1.9, 11.4, sz * 1.9), .16, .16, "wood") for sx in (-1, 1) for sz in (-1, 1)]; k.lathe([(3.5, 11.2), (0, 14)], 4, "thatch", (.9, .85, .8), smooth=False, a0=45); k.lamp(0, 10.8, 0); return k
@part
def balli(): k = Kit(23); k.box(-1.4, 1.4, .5, .8, -2.2, 2.2, "wood", (.8, .7, .6), skip=""); [wheel(k, s * 1.55, .7, z, .7, .16) for s in (-1, 1) for z in (-1.5, 1.5)]; k.beam((0, .8, 0), (0, 2.4, 0), .5, .5, "wood"); k.beam((0, 2.2, -2.8), (0, 2.9, 3.0), .45, .35, "wood", (.95, .82, .66)); [k.tube([(0, 2.75, 2.3), (s * 1.6, 2.85, 2.1), (s * 2.9, 2.9, 1.1)], [.16, .12, .06], 6, "wood", (.7, .55, .45)) for s in (-1, 1)]; [k.beam((s * 2.9, 2.9, 1.1), (0, 2.6, -1.4), .04, .04, "cloth", (.5, .45, .4)) for s in (-1, 1)]; k.beam((0, 2.65, -1.4), (0, 3.25, 3.9), .10, .10, "wood"); k.beam((0, 3.25, 3.9), (0, 3.34, 4.6), .24, .05, "metal"); return k
@part
def rack(): k = Kit(24); r = k.r; [k.beam((s * 2.4, -.4, z), (s * 2.4, 2.8, 0), .13, .13, "wood") for s in (-1, 1) for z in (-.8, .8)]; k.beam((-2.7, 2.7, 0), (2.7, 2.7, 0), .13, .13, "wood"); k.sheet(lambda u, v: ((u - .5) * 3.9, 2.6 - v * (1.7 + .35 * math.sin(u * 14)), .05 + .12 * math.sin(v * 3 + u * 5)), 10, 6, "scales", (.7, .62, .55), lambda u, v: v * .12, two=True); return k
@part
def shack(): k = Kit(25); house(k, 7, 5.5, 1, 88, stone=0, wall="wood", wt=(.9, .8, .72), beams=False, dorm=0, lay="thatch", rt=(.85, .8, .72), rh=3.2); [k.tube([(s * 3.9, 3.0, 3.1), (s * 4.1, 4.8, 3.3), (s * 3.2, 6.2, 3.3)], [.13, .10, .02], 6, "bone") for s in (-1, 1)]; return k
