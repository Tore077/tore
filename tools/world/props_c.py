"""Ұйқылы тұман, Шыны шөл, Күлді өлке, Мұзтаң және аралдардың құрылыстары."""
from props_b import *
from props_a import _rock
PARTS = {}
def part(f): PARTS[f.__name__] = f; return f
def variants(base, fn, n):
    for i in range(n): PARTS[f"{base}{i}"] = (lambda i: lambda: fn(i))(i)
# ------------------------------------------------ тұман
@part
def qaiyq(): k = Kit(100); hull(k, 4.6, 1.45, .55, .24, (.72, .66, .58), .22, 10); k.lathe([(.55, .18), (.62, .40), (.3, .52), (0, .54)], 9, "cloth", (.8, .78, .74), squash=2.0); k.beam((0, .5, 2.0), (0, 1.9, 2.15), .06, .06, "wood"); k.beam((0, 1.9, 2.15), (0, 1.86, 1.75), .05, .05, "wood"); k.box(-.13, .13, 1.45, 1.8, 1.62, 1.88, "win", (1.3, .85, .42), skip=""); k.lamp(0, 1.6, 1.75, e=.55); return k
@part
def belfry():                               # су жұтқан қаланың қоңырау мұнарасы
    k = Kit(101); T = (.72, .76, .66); k.taper(6.4, 6.4, 5.8, 5.8, -10, 11, "wall", T); [k.box(x - .6, x + .6, 11, 15.5, z - .6, z + .6, "wall", T) for x in (-2.3, 2.3) for z in (-2.3, 2.3)]; k.box(-3.2, 3.2, 15.5, 16.2, -3.2, 3.2, "wall", np.array(T) * .9); k.lathe([(4.4, 16.2), (2.0, 19.5), (0, 26)], 4, "roof", (.55, .66, .56), smooth=False, a0=45); k.beam((-2.3, 15.2, 0), (2.3, 15.2, 0), .3, .3, "wood"); k.lathe([(1.25, 12.0), (1.15, 12.35), (.85, 13.2), (.75, 14.1), (.4, 14.7), (0, 14.8)], 16, "metal", (1.3, 1.15, .75)); [k.win(0, 6, 2.95, .8, 1.8, face=0, lit=(0, 0, 0), bars=0)]; k.beam((-2.8, 4, 3.0), (2.0, 11, 3.0), .1, .05, "bark", (.6, .8, .5)); return k
def sunk(i): k = Kit(102 + i); w, d, fl = [(8, 6.5, 2), (6.4, 7.6, 3), (9.5, 6.8, 2)][i]; return house(k, w, d, fl, 340 + i, stone=2, rt=[(.55, .62, .50), (.48, .52, .50), (.60, .58, .46)][i], wt=(.62, .62, .50), st=(.66, .72, .60), dorm=1, chim=0, lit=(0, 0, 0), found=5, dark=(.55, .55, .5))
variants("sunk", sunk, 3)
def dream(i):                               # тек түсте көрінетін қаланың мұнаралары
    k = Kit(106 + i); r = np.random.default_rng(i + 7); G = "ghost"
    if i < 3:
        R_, h = [(4, 34), (5.5, 52), (3, 24)][i]; k.lathe([(R_ * 1.3, -4), (R_ * 1.15, 3), (R_, h * .4), (R_ * .9, h), (R_ * 1.4, h + 2), (R_ * 1.4, h + 4)], 18, G, (.75, .9, 1.1), cap=False); k.lathe([(R_ * 1.6, h + 3.8), (R_ * .8, h + 9), (R_ * .25, h + 19), (0, h + 25)], 18, G, (.8, .85, 1.2))
        for j in range(int(h / 5)): a = j * 137.; y = 5 + j * 4.6; k.win(math.sin(math.radians(a)) * R_ * 1.04, y, math.cos(math.radians(a)) * R_ * 1.04, .8, 2.2, face=a, lit=(.75, .85, 1.3), bars=0, sill=False, frame=(.5, .6, .8))
    elif i == 3: k.box(-6, 6, -4, 12, -4.5, 4.5, G, (.7, .85, 1.1)); k.gable(12, 9, 9, .5, .5, .2, G, (.8, .85, 1.2), G, (.7, .85, 1.1), 12); [k.win(x, y, 4.5, .9, 2.0, lit=(.75, .85, 1.3), bars=0) for x in (-4, -1.3, 1.3, 4) for y in (2, 7)]
    else:
        for j in range(12): z0, z1 = -18 + j * 3, -15 + j * 3; y = lambda z: 13 + 5 * (1 - (z / 18) ** 2); k.poly([(-2, y(z0), z0), (2, y(z0), z0), (2, y(z1), z1), (-2, y(z1), z1)], G, (.8, .9, 1.2), out=(0, 1, 0)); [k.poly([(s * 2, y(z0) - 1.2, z0), (s * 2, y(z1) - 1.2, z1), (s * 2, y(z1) + 1.1, z1), (s * 2, y(z0) + 1.1, z0)], G, (.8, .9, 1.2), out=(s, 0, 0)) for s in (-1, 1)]
        [k.box(-2, 2, -4, 14, z - 1.2, z + 1.2, G, (.7, .85, 1.1)) for z in (-17, 0, 17)]
    return k
variants("dream", dream, 5)
# ------------------------------------------------ шыны шөл
def sandh(i):
    """Шыны қаласының үйі: қабырғасы сәл еңіс, төбесі тегіс, шыны жарық шахтасы бар. Күмбезсіз."""
    k = Kit(110 + i); r = np.random.default_rng(i + 3); w, d, h = [(9, 8, 4.4), (12, 9, 7.6), (7, 7, 10.5), (15, 10, 4.8)][i]; T = [(1.10, 1.0, .86), (1.02, .90, .76), (1.14, 1.05, .92), (1.0, .88, .74)][i]; k.taper(w + 1.0, d + 1.0, w * .90, d * .90, -4, h, "plaster", T); k.box(-w * .47, w * .47, h, h + .35, -d * .47, d * .47, "wall", (1.05, .95, .8))
    for s in (-1, 1): k.box(s * w * .45 - .2, s * w * .45 + .2, h + .35, h + 1.0, -d * .47, d * .47, "plaster", T); k.box(-w * .47, w * .47, h + .35, h + 1.0, s * d * .45 - .2, s * d * .45 + .2, "plaster", T)
    q = min(w, d) * .24; k.taper(q * 2, q * 2, .02, .02, h + .35, h + .35 + q * 2.6, "glass", [(.75, 1.1, 1.0), (1.2, .85, .55), (.8, .95, 1.25), (1.1, 1.0, .7)][i]); [k.beam((sx * q, h + .35, sz * q), (0, h + .35 + q * 2.6, 0), .10, .10, "metal", (1.2, .95, .6), ends=False) for sx in (-1, 1) for sz in (-1, 1)]; k.lamps.append((0, h + 1.5, 0, 1., .75, .45, 1.2)); fl = max(1, int(h / 3.4))
    for f in range(4):
        L, o = (w, d / 2) if f % 2 == 0 else (d, w / 2)
        with k.at(yaw=90 * f):
            for l in range(fl):
                y = l * 3.3; zz = lambda yy: o + .5 - (yy + 4) / (h + 4) * (.5 + (o * 2) * .05) + .01
                for x in np.linspace(-L / 2 + 1.5, L / 2 - 1.5, max(2, int(L / 2.6))):
                    if f == 0 and l == 0 and abs(x) < 1.3: continue
                    if r.random() < .8: k.box(x - .36, x + .36, y + 1.0, y + 2.6, zz(y + 1.0) - .2, zz(y + 1.0) + .10, "wall", (.85, .72, .58), skip="bn"); k.poly([(x - .24, y + 1.12, zz(y + 1.0) + .11), (x + .24, y + 1.12, zz(y + 1.0) + .11), (x + .24, y + 2.48, zz(y + 1.0) + .11), (x - .24, y + 2.48, zz(y + 1.0) + .11)], "win", (1.2, .8, .4), [(0, 1), (1, 1), (1, 0), (0, 0)], out=(0, 0, 1))
    k.box(-1.0, 1.0, 0, 2.9, d / 2 - .4, d / 2 + .42, "wall", (.9, .78, .64), skip="bn"); k.door(0, 0, d / 2 + .40, 1.15, 2.2, tint=(.45, .8, .85))
    if i in (0, 3): [k.beam((x, 0, d / 2 + 3.4), (x, 2.5, d / 2 + 3.4), .1, .1, "wood", (1.1, .95, .75)) for x in (-w * .4, w * .4)]; k.sheet(lambda u, v: ((u - .5) * w * .86, 3.2 - v * .7 - .25 * math.sin(math.pi * u) * math.sin(math.pi * v), d / 2 + .1 + v * 3.4), 7, 5, "sail", [(1.15, .72, .42), 0, 0, (.62, .85, .95)][i], lambda u, v: .06 * math.sin(math.pi * u), two=True)
    return k
variants("sand", sandh, 4)
def shard(i):
    k = Kit(116 + i); r = np.random.default_rng(i + 20); n, H = [(7, 9), (12, 4.5), (5, 19)][i]
    for j in range(n):
        a = r.uniform(0, 6.28); d = r.uniform(0, H * .22); h = H * r.uniform(.45, 1.); w = h * r.uniform(.09, .15); m = 5
        with k.at(math.cos(a) * d, -1, math.sin(a) * d, yaw=r.uniform(0, 360), pitch=r.uniform(-26, 26), roll=r.uniform(-20, 20)): k.lathe([(w, 0), (w * r.uniform(.9, 1.15), h * .62), (w * .12, h)], m, "glass", np.array([(.62, .95, .85), (.75, 1.0, .9), (.6, .85, .9)][i]) * r.uniform(.85, 1.15), smooth=False)
    return k
variants("shard", shard, 3)
@part
def obelisk(): k = Kit(120); k.taper(3.4, 3.4, 3.2, 3.2, -2, 1.2, "wall", (1.05, .92, .75)); k.taper(2.2, 2.2, 1.2, 1.2, 1.2, 13, "glass", (.75, 1.05, 1.0)); k.taper(1.2, 1.2, .01, .01, 13, 15, "gold", (1.1, 1, .9)); [k.beam((sx * 1.1, 1.2, sz * 1.1), (sx * .6, 13, sz * .6), .16, .16, "gold", ends=False) for sx in (-1, 1) for sz in (-1, 1)]; k.lamps.append((0, 6, 0, .75, 1., .95, 2.)); return k
def spine_mesh(k, L, rib, head=True, seed=0, tint=(1, 1, 1), curl=.0, miss=.12, flat=0.):
    """Айдаһар қаңқасы: омыртқа, қабырға, бас сүйек. z бойымен, басы -Z."""
    r = np.random.default_rng(seed); n = int(L / (rib * .20)); cy = lambda t: rib * .92 * math.sin(math.pi * min(t * 1.05 + .12, 1)) ** .8 * (1 - flat) + rib * .12; cx = lambda t: curl * L * math.sin(t * 5) * .1; P = [V(cx(t), cy(t), (t - .45) * L) for t in np.linspace(0, 1, n)]
    for i, p in enumerate(P):
        t = i / (n - 1); s = rib * .13 * (1 - max(0, t - .35) / .65 * .82) * (.65 + .35 * min(1, t * 6)); d = P[min(i + 1, n - 1)] - P[max(i - 1, 0)]; yw = math.degrees(math.atan2(d[0], d[2])); pt = -math.degrees(math.atan2(d[1], math.hypot(d[0], d[2])))
        with k.at(*p, yaw=yw, pitch=pt):
            k.lathe([(s * .8, -s * .7), (s * .62, 0), (s * .8, s * .7)], 8, "bone", tint) if 0 else None
            with k.at(pitch=90): k.lathe([(0, -s * .75), (s * .85, -s * .7), (s * .6, 0), (s * .85, s * .7), (0, s * .75)], 8, "bone", tint)
            k.beam((0, s * .5, 0), (0, s * 2.6, s * .9), s * .22, s * .7, "bone", tint); [k.beam((q * s * .5, .1 * s, 0), (q * s * 1.9, .2 * s, s * .3), s * .4, s * .25, "bone", tint) for q in (-1, 1)]
        if .16 < t < .56 and i % 2 == 0:
            R_ = rib * math.sin(math.pi * (t - .10) / .52) ** .7
            for q in (-1, 1):
                if r.random() < miss: continue
                cut = 1.0 if r.random() > .2 else r.uniform(.4, .8); a = np.linspace(0, 2.35 * cut, 9); k.tube([p + V(q * math.sin(g) * R_ * .92, (math.cos(g) - 1) * R_ * .98, g * R_ * .16) for g in a], [rib * .055 * (1 - .55 * g / 2.35) for g in a], 7, "bone", tint)
    if head:
        q = P[0] + V(0, 0, -rib * .1)
        with k.at(*q, pitch=12): skull(k, rib * .62, tint)
def skull(k, s, tint=(1, 1, 1)):
    k.sheet(lambda u, v: (math.sin(v * 2 * np.pi) * s * (.42 - .26 * u ** .8) * (1 + .12 * math.cos(v * 4 * np.pi)), s * .30 + math.cos(v * 2 * np.pi) * s * (.34 - .20 * u) * (1 if math.cos(v * 2 * np.pi) > 0 else .35), -u * s * 1.9 + s * .2), 9, 14, "bone", tint, out="r"); k.sheet(lambda u, v: (math.sin(v * 2 * np.pi) * s * (.34 - .20 * u), -s * .16 - u * s * .10 + math.cos(v * 2 * np.pi) * s * .07, -u * s * 1.75 + s * .1), 7, 8, "bone", np.array(tint) * .95, out="r")
    for q in (-1, 1):
        k.lump; k.tube([(q * s * .26, s * .55, s * .1), (q * s * .42, s * .78, s * .7), (q * s * .55, s * .78, s * 1.5)], [s * .13, s * .09, s * .01], 8, "horn" if 0 else "bone", np.array(tint) * .8); k.tube([(q * s * .36, s * .34, s * .1), (q * s * .62, s * .36, s * .5), (q * s * .8, s * .3, s * .95)], [s * .09, s * .06, s * .01], 7, "bone", np.array(tint) * .8)
        with k.at(q * s * .285, s * .40, -s * .38, k=(s * .10, s * .12, s * .17)): k.lump(1., "paint", (.03, .03, .03), 1, .05, 8)
        [k.tube([(q * s * (.31 - .175 * u), s * .16, -s * (.35 + u * 1.25)), (q * s * (.31 - .175 * u), s * (.16 - .20 * (1 + .6 * (i == 1))), -s * (.36 + u * 1.25))], [s * .035, .004], 5, "bone", (1.1, 1.08, 1)) for i, u in enumerate(np.linspace(1, 0, 9))]
@part
def qangqa0(): k = Kit(121); spine_mesh(k, 62, 9, True, 2); return k
@part
def qangqa1(): k = Kit(122); spine_mesh(k, 44, 6.5, False, 5, curl=.5, miss=.35, flat=.35); return k
@part
def bassuiek(): k = Kit(123); skull(k, 5.0); return k
@part
def bonepile():
    k = Kit(124); r = k.r
    for i in range(16): a = r.uniform(0, 6.28); p = V(math.cos(a), 0, math.sin(a)) * r.uniform(0, 2.4) + V(0, r.uniform(.05, .5), 0); d = V(r.normal(), r.normal() * .25, r.normal()); d /= np.linalg.norm(d); l = r.uniform(.6, 1.6); k.tube([p - d * l, p - d * l * .8, p, p + d * l * .8, p + d * l], np.array([.16, .09, .07, .09, .16]) * r.uniform(.7, 1.2), 6, "bone", (1, 1, .97))
    return k
@part
def burst():                                # Соңғы жалын: ортасы бос, шыны шашыраған шеңбер
    k = Kit(125); r = k.r
    for i in range(150):
        a = r.uniform(0, 6.283); dent = 1 + .55 * max(0, math.cos(a - .4)) ** 6 + .45 * max(0, math.cos(a - 3.5)) ** 8 + .30 * (max(0, math.cos(a - 1.7)) ** 6 + max(0, math.cos(a - 5.0)) ** 6); d = 23 * dent + r.exponential(15); h = r.uniform(2.5, 8) * math.exp(-(d - 24) / 45) * (1.8 if r.random() < .10 else 1); w = h * r.uniform(.06, .12); tl = r.uniform(28, 62) * math.exp(-(d - 24) / 120)
        with k.at(math.cos(a) * d, -1.2, math.sin(a) * d, yaw=90 - math.degrees(a)):
            with k.at(pitch=tl, yaw=0): k.lathe([(w * 1.3, 0), (w, h * .5), (w * .1, h)], 5, "glass", np.array((.55, .85, .72)) * r.uniform(.8, 1.3), smooth=False)
    k.lathe([(1, .12), (17, .10), (26, .22), (34, .05)], 56, "glass", (.42, .62, .54), cap=False); return k
# ------------------------------------------------ күлді өлке
def gob(i):
    k = Kit(130 + i); r = np.random.default_rng(i + 30); R_, h = [(3.0, 2.6), (3.8, 3.4), (2.6, 4.6)][i]; n = 9; pts = [(R_ * r.uniform(.9, 1.12), a) for a in np.arange(n) / n * 2 * np.pi]
    for j in range(n):
        (r0, a0), (r1, a1) = pts[j], pts[(j + 1) % n]; a1 = a1 + (2 * np.pi if j == n - 1 else 0); p = lambda q, a, y, z=1.: V(math.sin(a) * q * z, y, math.cos(a) * q * z); hh = h * r.uniform(.92, 1.12); lay = ["metal", "wood", "leather"][r.integers(0, 3)]; tn = {"metal": (1.05, .72, .52), "wood": (.62, .55, .5), "leather": (.8, .7, .62)}[lay]; o = p(1, (a0 + a1) / 2, 0)
        if j == 0: k.poly([p(r0, a0, -1.5), p(r1, a1, -1.5), p(r1, a1, 0), p(r0, a0, 0)], "wood", (.4, .35, .3), out=o); k.poly([p(r0 * .97, a0, 0), p(r1 * .97, a1, 0), p(r1 * .97, a1, 1.75), p(r0 * .97, a0, 1.75)], "leather", (.35, .28, .22), out=o); k.poly([p(r0, a0, 1.75), p(r1, a1, 1.75), p(r1, a1, hh), p(r0, a0, hh)], lay, tn, out=o)
        else: k.poly([p(r0, a0, -1.5), p(r1, a1, -1.5), p(r1, a1, hh, .94), p(r0, a0, hh, .94)], lay, tn, out=o)
        if lay == "metal" and j:
            with k.detail(): q = p((r0 + r1) / 2 * .985, (a0 + a1) / 2, hh * .5); [k.beam(q + V(0, y, 0) - V(math.cos((a0 + a1) / 2), 0, -math.sin((a0 + a1) / 2)) * .6, q + V(0, y, 0) + V(math.cos((a0 + a1) / 2), 0, -math.sin((a0 + a1) / 2)) * .6, .08, .10, "metal", (.7, .55, .45)) for y in (-.5, .6)]
        k.tube([p(r0 * 1.02, a0, -.5), p(r0 * .98, a0, h * 1.0), p(r0 * .8, a0, h * 1.0 + 1.6 + r.uniform(-.4, .8))], [.14, .11, .03], 5, "bark" if j % 2 else "bone", (.7, .62, .55))
        k.poly([p(r0 * 1.16, a0, h * .93), p(r1 * 1.16, a1, h * .93), p(.5, a1, h + R_ * .72), p(.5, a0, h + R_ * .72)], ["leather", "thatch", "metal"][int(r.integers(0, 3))], np.array((.62, .52, .45)) * r.uniform(.75, 1.2), out=(o[0], 1, o[2])); k.poly([p(r0 * 1.16, a0, h * .92), p(r1 * 1.16, a1, h * .92), p(.5, a1, h + R_ * .70), p(.5, a0, h + R_ * .70)], "wood", (.3, .26, .22), out=(-o[0], -1, -o[2]))
    k.smoke(0, h + R_ * .8, 0, .9); k.lamp(0, 1.2, R_ + .6, (1., .42, .14), .8); return k
variants("gob", gob, 3)
@part
def ironw():
    k = Kit(134); r = k.r
    for j in range(8): x = -5 + j * 1.25; h = 6.2 + r.uniform(-.5, .9); k.poly([(x, -3, .02 * (j % 2)), (x + 1.3, -3, .02 * (j % 2)), (x + 1.3, h, .02 * (j % 2)), (x, h + r.uniform(-.3, .3), .02 * (j % 2))], "metal", np.array((.95, .66, .5)) * r.uniform(.7, 1.15), out=(0, 0, 1)); k.poly([(x, -3, -.35), (x + 1.3, -3, -.35), (x + 1.3, h, -.35), (x, h, -.35)], "metal", (.6, .46, .4), out=(0, 0, -1)); k.poly([(x, h, .02), (x + 1.3, h, .02), (x + 1.3, h, -.35), (x, h, -.35)], "metal", (.7, .5, .4), out=(0, 1, 0)); k.tube([(x + .3, h - 1.2, .1), (x + .3, h + .2, .7), (x + .2, h + 1.6, 1.0)], [.12, .09, .01], 5, "metal", (.8, .7, .65))
    [k.beam((-5, y, .16), (5, y + r.uniform(-.2, .2), .16), .22, .2, "metal", (.75, .55, .45)) for y in (1.4, 4.4)]; return k
def spikes(k, R_, y, n, L, tint=(.8, .7, .65), up=.5): [k.tube([(math.sin(a) * R_, y, math.cos(a) * R_), (math.sin(a) * (R_ + L * .55), y + L * up * .4, math.cos(a) * (R_ + L * .55)), (math.sin(a) * (R_ + L * .8), y + L * up, math.cos(a) * (R_ + L * .8))], [L * .07, L * .05, .01], 5, "metal", tint) for a in np.arange(n) / n * 2 * np.pi]
@part
def ironf():                                # Тотқорған
    k = Kit(135); T = (.88, .62, .48); r = k.r
    for x, z, R_, h in ((-24, -20, 6, 24), (24, -20, 6, 19), (-22, 22, 5, 16), (22, 22, 5, 21), (0, -4, 11, 34)):
        with k.at(x, 0, z):
            k.lathe([(R_ * 1.25, -5), (R_ * 1.1, 2), (R_ * .92, h * .6), (R_ * 1.05, h), (R_ * 1.25, h + 1.5), (R_ * 1.2, h + 3.5)], 11, "metal", np.array(T) * r.uniform(.8, 1.1), smooth=False); spikes(k, R_ * 1.2, h + 2, 11, R_ * .75, up=1.1); spikes(k, R_ * .95, h * .55, 9, R_ * .5)
            for j in range(3 + int(h / 8)): a = j * 2.2 + x; y = 4 + j * h / 7.; q = 90 / np.pi * 2 * a; k.poly([(math.sin(a - .10) * R_ * 1.085, y, math.cos(a - .10) * R_ * 1.085), (math.sin(a + .10) * R_ * 1.085, y, math.cos(a + .10) * R_ * 1.085), (math.sin(a) * R_ * 1.05, y + 2.6, math.cos(a) * R_ * 1.05)], "win", (1.4, .42, .12), [(0, 1), (1, 1), (.5, 0)], out=(math.sin(a), 0, math.cos(a)))
            k.fire(0, h + 3.6, 0, R_ * .32); k.smoke(0, h + 6, 0, R_ * .45)
    for (x0, z0), (x1, z1) in (((-22, 22), (22, 22)), ((22, 22), (24, -20)), ((24, -20), (-24, -20)), ((-24, -20), (-22, 22))):
        L = math.hypot(x1 - x0, z1 - z0); n = int(L / 9.5); yw = math.degrees(math.atan2(-(z1 - z0), x1 - x0))
        for j in range(n):
            t = (j + .5) / n
            if z0 == 22 and z1 == 22 and j == n // 2: continue
            with k.at(x0 + (x1 - x0) * t, 0, z0 + (z1 - z0) * t, yaw=yw): k.box(-L / n / 2, L / n / 2, -4, 10 + r.uniform(-.6, .8), -1, 1, "metal", np.array(T) * r.uniform(.7, 1.1)); [k.tube([(q, 9.5, 1), (q, 11, 1.8), (q, 12.6, 2.1)], [.24, .17, .01], 5, "metal", (.8, .7, .65)) for q in (-3, 0, 3)]
    [k.tube([(s * 5, -1, 23), (s * 5.4, 8, 24), (s * 2.6, 14, 24.6), (0, 15.5, 24.8)], [.9, .8, .5, .1], 7, "bone", (.9, .85, .75)) for s in (-1, 1)]; return k
@part
def jetty():                                # жанартаудың жиегіндегі айқай тақтайы
    k = Kit(136); [k.box(-1.3 + r0, 1.3 + r0, 0, .16, z, z + .5, "wood", (.6, .52, .46), skip="") for z, r0 in ((z, .06 * math.sin(z * 9)) for z in np.arange(-6, 13, .58))]; [k.beam((s * 1.0, -.1, -6), (s * 1.0, -.1, 12.6), .3, .35, "metal", (.8, .6, .5)) for s in (-1, 1)]; [k.beam((s * 1.0, -.2, 6), (s * .9, -9, -5), .3, .3, "metal", (.8, .6, .5)) for s in (-1, 1)]; [k.beam((s * 1.2, 0, z), (s * 1.25, 1.2, z), .09, .09, "metal") for s in (-1, 1) for z in np.arange(-5, 12, 2.4)]; [k.beam((s * 1.25, 1.2, -5.5), (s * 1.25, 1.2, 12), .07, .07, "cloth", (.5, .4, .3)) for s in (-1, 1)]; return k
@part
def pen(): k = Kit(137); r = k.r; n = 14; [k.tube([(math.sin(a) * 6, -.6, math.cos(a) * 6), (math.sin(a) * 6.1, 1.9 + r.uniform(-.2, .5), math.cos(a) * 6.1)], [.14, .07], 5, "bark", (.6, .52, .48)) for a in np.arange(n) / n * 6.283]; [k.beam((math.sin(a) * 6.05, y, math.cos(a) * 6.05), (math.sin(a + 6.283 / n) * 6.05, y + r.uniform(-.1, .1), math.cos(a + 6.283 / n) * 6.05), .09, .12, "bark", (.6, .52, .48)) for a in np.arange(1, n) / n * 6.283 for y in (.6, 1.3)]; return k
@part
def namepost(): k = Kit(138); r = k.r; k.beam((0, -1, 0), (.1, 5.6, 0), .28, .28, "wood", (.62, .55, .5)); [k.beam((-.05, 1.2 + i * .62, .15), (r.uniform(.8, 1.7) * (1 if i % 2 else -1), 1.2 + i * .62 + r.uniform(-.2, .2), .17), .06, .34, "wood", (r.uniform(.7, 1.3), r.uniform(.6, 1.), .6)) for i in range(7)]; k.box(-.2, .4, 5.4, 6.0, -.25, .25, "bone"); return k
# ------------------------------------------------ Мұзтаң
def snowh(i):
    k = Kit(140 + i); w, d, h, rh = [(8.5, 7, 2.6, 6.4), (11, 8, 4.8, 7.4), (6.6, 6.4, 3, 6.6)][i]; house(k, w, d, 1 if i != 1 else 2, 360 + i, stone=1 if i else 0, jet=.0, wall="wood", wt=[(.85, .74, .66), (.95, .82, .70), (.72, .66, .64)][i], beams=False, rt=(1, 1, 1), lay="snow", dorm=0, rh=rh, over=.9, st=(.95, 1.0, 1.06), fh=2.6, lit=(1.1, .66, .30))
    with k.detail(): [k.tube([(x, k.top - rh - .6 - .4 * abs(math.sin(x * 9)), s * (d / 2 + .42)), (x, k.top - rh - .52, s * (d / 2 + .42))], [.01, .07], 5, "ice") for s in (-1, 1) for x in np.arange(-w / 2, w / 2, .55)]
    k.lump; [_rock(k, s * (w / 2 + .3), -.1, r_ * d * .25, 1.1, i * 7 + j, "snow", (1, 1, 1), (1.1, .55, 1.6)) for j, (s, r_) in enumerate(((-1, 1), (1, -1), (-1, -1)))]; return k
variants("ice", snowh, 3)
@part
def parcels():
    k = Kit(144); r = k.r
    for i in range(22):
        s = r.uniform(.45, 1.1); l = i // 9; x, z = r.uniform(-1.9 + l * .5, 1.9 - l * .5), r.uniform(-1.4 + l * .4, 1.4 - l * .4)
        with k.at(x, l * .8, z, yaw=r.uniform(-25, 25)): c = [(1.1, .85, .6), (.8, .62, .5), (.95, .95, 1.05), (.7, .85, 1.0)][i % 4]; k.box(-s / 2, s / 2, 0, s * .7, -s * .45, s * .45, "wood" if i % 3 else "ice", c); k.box(-s / 2 - .01, s / 2 + .01, s * .02, s * .71, -.05, .05, "cloth", (1.4, .4, .3)); k.box(-.05, .05, s * .02, s * .715, -s * .45 - .01, s * .45 + .01, "cloth", (1.4, .4, .3))
    _rock(k, 0, 1.9, 0, 1.0, 3, "snow", (1, 1, 1), (1.4, .25, 1.0)); return k
@part
def posttower(): k = Kit(145); T = (.92, .97, 1.04); tower_(k, 4.2, 26, tint=T, rt=(1, 1, 1), win=8, rh=15, flare=.9, rl="snow"); [k.beam((math.sin(a) * 5, 27, math.cos(a) * 5), (math.sin(a) * 11, 28.5, math.cos(a) * 11), .3, .3, "wood") or k.box(math.sin(a) * 11 - .5, math.sin(a) * 11 + .5, 24.8, 25.7, math.cos(a) * 11 - .5, math.cos(a) * 11 + .5, "wood", (1.1, .8, .6), skip="") or k.beam((math.sin(a) * 11, 28.5, math.cos(a) * 11), (math.sin(a) * 11, 25.7, math.cos(a) * 11), .04, .04, "cloth") for a in (0, 2.1, 4.2)]; k.lamp(0, 30, 6); return k
def icicle(i):
    k = Kit(146 + i); r = np.random.default_rng(i + 50); n, H = [(8, 7), (13, 12), (6, 24)][i]
    for j in range(n):
        a = r.uniform(0, 6.28); d = r.uniform(0, H * .28); h = H * r.uniform(.35, 1.); w = h * r.uniform(.08, .14)
        with k.at(math.cos(a) * d, -1.5, math.sin(a) * d, yaw=math.degrees(-a) + 90, pitch=r.uniform(2, 30) * (d / H * 4)): k.lathe([(w * 1.25, 0), (w, h * .45), (w * .5, h * .82), (0, h)], 6, "ice", np.array((1, 1, 1)) * r.uniform(.8, 1.15), smooth=False)
    return k
variants("icicle", icicle, 3)
@part
def algashqy():
    """Мұзда қатқан айдаһар мен оның алғашқы сөзі: аузынан шыққан дыбыс толқыны мұз сақина болып қатқан."""
    k = Kit(149); r = k.r; from wyrm import skull as sk, jaw as jw, body as bd
    v, t = surf(sk, (-.7, 1.0, -6.4), (.7, 2.1, -4.3), .03); v, t = thin(v, t, 5000); g = grad(sk, v); j, u = surf(jw, (-.55, .95, -6.2), (.55, 1.7, -4.45), .03); j, u = thin(j, u, 1800); gj = grad(jw, j)
    nf = lambda P: smin(np.minimum(rcone(P, V(0, 1.55, -4.7), V(0, 1.25, -3.7), .30, .42, (.9, 1.05)), rcone(P, V(0, 1.25, -3.7), V(0, .2, -3.0), .42, .62, (.9, 1.05))), rcone(P, V(0, .2, -3.0), V(0, -1.2, -2.8), .62, .9, (.9, 1.05)), .2); nv, nt = surf(nf, (-1.2, -1.3, -5.1), (1.2, 2.1, -1.6), .05); nv, nt = thin(nv, nt, 2500)
    with k.at(0, 0, 34, pitch=-10, k=9.):
        with k.at(0, 0, 0): k.mesh(v, g, t, "ice", (.86, .92, 1.0)); k.mesh(nv, grad(nf, nv), nt, "ice", (.86, .92, 1.0))
        with k.at(0, 1.45, -4.72, pitch=-32):
            with k.at(0, -1.45, 4.72): k.mesh(j, gj, u, "ice", (.86, .92, 1.0))
        for s in (-1, 1): k.tube([(s * .19, 1.78, -4.72), (s * .36, 1.98, -4.2), (s * .50, 2.05, -3.55)], [.10, .07, .01], 8, "ice", (.8, .88, 1.)); [k.tube([(s * (.115 + .1 * q), 1.33, -6.08 + q), (s * (.115 + .1 * q), 1.18, -6.07 + q)], [.024, .002], 5, "ice", (1.1, 1.1, 1.1)) for q in np.linspace(0, .9, 9)]
    for q in range(6):                       # дыбыс толқындары
        R_ = 5 + q * 4.6; z = -20 - q * 8.6; n = 22 + q * 5; y = 12 + q * .6
        for i in range(n):
            a = i / n * 2 * np.pi + r.uniform(-.05, .05); p = V(math.cos(a) * R_, y + math.sin(a) * R_ * .85, z + r.uniform(-.8, .8))
            if p[1] < -2: continue
            d = V(math.cos(a) * .9, math.sin(a) * .9, -1.0) + r.normal(0, .12, 3); d /= np.linalg.norm(d); h = r.uniform(2.4, 5.0) * (.6 + q * .14); w = h * .13; k.tube([p - d * h * .3, p + d * h * .2, p + d * h * .75], [w * .5, w, .02], 6, "ice", np.array((.95, 1., 1.08)) * r.uniform(.85, 1.15))
    for i in range(46): a = r.uniform(-1.0, 1.0); d = r.uniform(8, 72); h = r.uniform(1.5, 5); w = h * .14; x = math.sin(a) * d * .5; z = -14 - d; k.tube([(x, -2, z), (x * 1.04, h * .4, z - h * .35), (x * 1.08, h * .8, z - h * .9)], [w, w * .8, .02], 6, "ice", (.95, 1., 1.05))
    k.lamps += [(0, 9, -22, .55, .8, 1., 5.), (0, 12, -50, .55, .8, 1., 4.)]; return k
# ------------------------------------------------ аралдар
def stilt(i):
    k = Kit(150 + i); w, d = [(7, 5.5), (5.4, 5), (9.5, 6)][i]; r = np.random.default_rng(i + 70); [k.tube([(x, -5, z), (x * .98, 2.3, z * .98)], .17, 6, "bark", (1.1, 1.0, .85)) for x in np.linspace(-w / 2 - .6, w / 2 + .6, 4) for z in (-d / 2 - .4, d / 2 + 1.8)]; k.box(-w / 2 - .9, w / 2 + .9, 2.2, 2.4, -d / 2 - .7, d / 2 + 2.1, "wood", (1.05, .95, .8), skip="")
    with k.at(0, 2.0, 0): house(k, w, d, 1, 380 + i, stone=0, wall="wood", wt=[(.95, .86, .74), (.62, .78, .82), (.95, .70, .55)][i], beams=False, rt=(1.05, .95, .78), lay="thatch", dorm=0, chim=0, rh=d * .78, over=.8, found=.1, fh=2.4)
    for s in (-1, 1): [k.beam((s * (w / 2 + .8), 2.4, z), (s * (w / 2 + .8), 3.3, z), .08, .08, "wood") for z in np.linspace(-d / 2, d / 2 + 2, 4)]; k.beam((s * (w / 2 + .8), 3.3, -d / 2 - .5), (s * (w / 2 + .8), 3.3, d / 2 + 2), .07, .07, "wood")
    [k.box(-w * .3 - .5, -w * .3 + .5, .3 * j - .4, .3 * j - .3, d / 2 + 2.1 + (7 - j) * .28, d / 2 + 2.4 + (7 - j) * .28, "wood", skip="") for j in range(9)]; k.lamp(w * .3, 4, d / 2 + 1.5, e=.8); return k
variants("stilt", stilt, 3)
@part
def hullhouse():                            # төңкерілген кеме үй
    k = Kit(154)
    with k.at(0, 7.6, 0, roll=180): hull(k, 21, 7.6, 4.2, 3.0, (.78, .66, .54), .3, 16)
    k.box(-3.3, 3.3, -3, 3.4, -9.2, 7.6, "wood", (.85, .72, .58)); k.door(0, 0, 7.62, 1.3, 2.2, tint=(1.1, .5, .35)); [k.win(s * 3.3, 1.1, z, 1.0, 1.1, face=90 * s) for s in (-1, 1) for z in (-6, -2, 2, 5.4)]; chimney(k, 1.2, -3, 8, 12.4, .8); return k
@part
def mastpole(): k = Kit(155); k.tube([(0, -2, 0), (.2, 9, 0), (0, 17, 0)], [.3, .22, .08], 7, "wood", (.9, .8, .66)); k.beam((-2.6, 12, 0), (2.6, 12.2, 0), .16, .16, "wood"); [k.sheet(lambda u, v: (.1 + u * 4.2, 16.7 - v * 2.4 * (1 - .15 * u), .25 * math.sin(u * 7)), 8, 4, "sail", (.34, .32, .33), lambda u, v: u * 1.1, two=True)]; [k.sheet(lambda u, v: (s * 1.6 + (u - .5) * 1.3, 11.9 - v * (3 + s), .1), 3, 6, "sail", (1.1, .8, .5) if s > 0 else (.8, .4, .32), lambda u, v: v * .5, two=True) for s in (-1, 1)]; return k
@part
def totem(): k = Kit(156); r = k.r; k.tube([(0, -1, 0), (0, 5.4, 0)], [.42, .36], 9, "bark", (1.15, 1.0, .85)); [k.lathe([(.44, .7 + i * 1.5), (.56, 1.0 + i * 1.5), (.44, 1.4 + i * 1.5)], 9, "wood", c) for i, c in enumerate(((1.1, .5, .35), (.6, .9, .85), (1.2, 1., .6)))]; [k.tube([(s * .3, 5.0, 0), (s * 1.2, 5.6, 0), (s * 1.6, 6.6, 0)], [.16, .1, .02], 6, "bone") for s in (-1, 1)]; return k
@part
def turtle():                               # үстінде орманы бар алып тасбақа, ұзындығы 170 м
    k = Kit(160); from props_d import fbm3
    def fn(P):
        Q = np.stack([np.abs(P[..., 0]), P[..., 1], P[..., 2]], -1); sh = ell(Q, V(0, -3, 0), (52, 29, 66)); rim = ell(Q, V(0, -4, 0), (58, 7, 72)); f = smin(sh, rim, 6); f = smin(f, ell(Q, V(56, -8, -44), (30, 5, 16)), 7); f = smin(f, ell(Q, V(46, -8, 58), (20, 5, 13)), 7); hd = smin(rcone(Q, V(0, -4, -62), V(0, 6, -88), 15, 11), ell(Q, V(0, 8, -99), (12.5, 10, 16)), 7); hd = np.minimum(hd, 1e9); hd = np.maximum(hd, -ell(Q, V(10.8, 11.5, -104), (3.0, 2.0, 2.6))); return np.minimum(f, smin(f, hd, 8)) + fbm3(P, .05, 3, 71) * 1.6
    v, t = surf(fn, (-92, -16, -122), (92, 30, 78), 2.0); v, t = thin(v, t, 16000); n = grad(fn, v, .8); top = (v[t].mean(1)[:, 1] > 3) & (np.hypot(v[t].mean(1)[:, 0] / 55, v[t].mean(1)[:, 2] / 68) < 1); k.mesh(v, n, t[top], "rock", (.95, 1.0, .85)); k.mesh(v, n, t[~top], "leather", (1.0, 1.15, .85));
    for s in (-1, 1):
        with k.at(s * 10.6, 11.3, -104.2): k.lump(1.9, "paint", (.02, .02, .02), 3, .02, 10)
    return k
