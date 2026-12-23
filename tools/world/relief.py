"""2-қадам: бедер. Алдымен ойластырылған пішін (тау, шатқал, жазық), сосын оны су мен көшкін мүжиді. Тор 10 м."""
from common import *
import numba as nb
import fastscapelib as fs
@nb.njit(fastmath=True, cache=True)
def slide(h, T, dx, it, k=.11):
    """Тым тік беткейден топырақ төмен сырғиды: T тангенс, әр ұяшықтың өз шегі бар."""
    ny, nx = h.shape; a = h.copy(); b = h.copy(); DY = (-1, -1, -1, 0, 0, 1, 1, 1); DX = (-1, 0, 1, -1, 1, -1, 0, 1)
    for _ in range(it):
        for i in range(1, ny - 1):
            for j in range(1, nx - 1):
                s = 0.; c = a[i, j]
                for q in range(8):
                    d = dx * (1.41421 if DY[q] and DX[q] else 1.); n = a[i + DY[q], j + DX[q]]; e = n - c
                    if e > 0: m = e - T[i + DY[q], j + DX[q]] * d; s += m if m > 0 else 0.
                    else: m = -e - T[i, j] * d; s -= m if m > 0 else 0.
                b[i, j] = c + k * s
        a, b = b, a
    return a
def ell(X, Y, p, r, a=0.):
    c, s = math.cos(a), math.sin(a); u = ((X - p[0]) * c + (Y - p[1]) * s) / r[0]; v = (-(X - p[0]) * s + (Y - p[1]) * c) / r[1]; q = 1 - u * u - v * v; return np.where(q > 0, p[2] + r[2] * np.sqrt(np.maximum(q, 0)), -99.)
def capsule(X, Y, a, b, ra, rb, n=14): return np.maximum.reduce([ell(X, Y, [a[i] + (b[i] - a[i]) * t for i in range(3)], [ra + (rb - ra) * t] * 3) for t in np.linspace(0, 1, n)])
def melt(parts, L, k=.016): k *= L; m = np.maximum.reduce(parts); s = sum(np.exp(np.clip((p - m) / k, -40, 0)) for p in parts); return m + k * np.log(s)
SIDE = lambda X, Y: [ell(X, Y, (-.42, .015, .055), (.078, .066, .075)), ell(X, Y, (-.455, -.05, .06), (.016, .02, .02)), ell(X, Y, (-.385, .06, .04), (.05, .045, .05)), capsule(X, Y, (-.36, .0, .05), (-.30, 0, .07), .045, .06), ell(X, Y, (-.24, .005, .055), (.12, .105, .135)), capsule(X, Y, (-.25, -.03, .16), (-.06, -.06, .11), .042, .036), capsule(X, Y, (-.06, -.06, .11), (.05, -.16, .02), .034, .026), ell(X, Y, (.07, -.18, .015), (.035, .025, .02)), ell(X, Y, (-.08, .01, .04), (.13, .085, .085)), ell(X, Y, (.06, .01, .055), (.115, .10, .125)), capsule(X, Y, (.08, -.01, .10), (.28, -.10, .07), .078, .058), capsule(X, Y, (.28, -.10, .07), (.47, .0, .04), .052, .036), ell(X, Y, (.495, -.025, .03), (.024, .055, .036)), capsule(X, Y, (.08, .04, .05), (.30, .05, .04), .07, .055), capsule(X, Y, (.30, .05, .04), (.46, .09, .02), .046, .034)]
BACK = lambda X, Y: [ell(X, Y, (-.44, 0, .045), (.068, .062, .07)), ell(X, Y, (-.452, 0, .115), (.012, .010, .016)), ell(X, Y, (-.47, 0, .10), (.012, .04, .014)), ell(X, Y, (-.375, 0, .05), (.07, .05, .042)), ell(X, Y, (-.25, .05, .035), (.11, .085, .085)), ell(X, Y, (-.25, -.05, .035), (.11, .085, .085)), ell(X, Y, (-.09, 0, .035), (.13, .10, .09)), ell(X, Y, (.03, 0, .03), (.09, .10, .075))] + [f for e in (-1, 1) for f in (capsule(X, Y, (-.31, .13 * e, .045), (-.07, .19 * e, .025), .05, .04), capsule(X, Y, (-.07, .19 * e, .025), (.08, .15 * e, .02), .036, .028), ell(X, Y, (.12, .145 * e, .015), (.04, .028, .02)), capsule(X, Y, (.05, .055 * e, .04), (.235, .075 * e, .165), .064, .05), capsule(X, Y, (.235, .075 * e, .165), (.35, .07 * e, .02), .046, .034), ell(X, Y, (.39, .07 * e, .018), (.05, .026, .024)))]
def palm(X, Y):
    q = [ell(X, Y, (0, 0, -.02), (.36, .34, .16)), capsule(X, Y, (.62, .06, -.05), (.25, .02, .02), .17, .19)]
    for i, (a, l) in enumerate(((-1.05, .42), (-.42, .52), (-.02, .55), (.36, .50))): c, s = -math.cos(a), math.sin(a); q.append(capsule(X, Y, (c * .30, s * .30, .02), (c * (.30 + l * .55), s * (.30 + l * .55), .13), .085, .075)); q.append(capsule(X, Y, (c * (.30 + l * .55), s * (.30 + l * .55), .13), (c * (.30 + l * .86), s * (.30 + l * .86), .27), .072, .055))
    q.append(capsule(X, Y, (.02, -.30, .03), (-.20, -.50, .15), .09, .07)); return q
#          x     y     ұзындық  бұрыш  қалпы
GIANTS = [(1722, 402, 96, 176, SIDE), (1905, 424, 84, -24, BACK), (1655, 512, 70, 62, SIDE), (1562, 372, 66, 100, BACK), (1840, 366, 62, 14, SIDE), (1985, 372, 56, -52, BACK)]
def stamp(x, y, cx, cy, L, deg, parts, k=.016):
    a = math.radians(deg); X, Y = (x - cx) / L, (y - cy) / L; u, v = X * math.cos(a) + Y * math.sin(a), -X * math.sin(a) + Y * math.cos(a); m = np.hypot(u, v) < .8; o = np.full(x.shape, -99., "f4"); z = melt(parts(u[m], v[m]), 1., k); o[m] = z * L * MU; return o
def dist_line(x, y, pts, wob, n2):
    q = A.curve(pts, 160, 0); d = np.full(x.shape, 1e9, "f4"); X = x + n2 * wob
    for a, b in zip(q[:-1], q[1:]): v = b - a; t = np.clip(((X - a[0]) * v[0] + (y - a[1]) * v[1]) / (v @ v + 1e-9), 0, 1); d = np.minimum(d, np.hypot(X - a[0] - v[0] * t, y - a[1] - v[1] * t))
    return d
def cone(d, r, h, p=1.7): return h * np.clip(1 - d / r, 0, 1) ** p
#            құрлық: (сол, жоғары, оң, төмен), ең биігі м, эрозия күші, беткей шегі, жұмсақтығы
SPEC = dict(muztan=((430, 0, 1530, 440), 660, 1.1, 1.0, .06), terentau=((330, 200, 830, 700), 1000, .9, 1.25, .02), alyp=((1430, 260, 2140, 620), 105, 2.6, .6, .5), sybyr=((0, 500, 520, 1040), 135, 2.4, .6, .4), taj=((780, 460, 1510, 1060), 92, 3.4, .45, .62), dala=((1490, 600, 2150, 1060), 58, 3.2, .3, .72), shamshyraq=((120, 1010, 730, 1440), 370, .8, 1.7, .03), tuman=((680, 1050, 1040, 1410), 5, 2., .3, .4), shol=((1060, 1030, 1650, 1540), 340, .9, .95, .06), kuldi=((1650, 1050, 2140, 1550), 690, .8, .85, .04), aral=((380, 1390, 960, 1600), 115, 1.3, .8, .15), tylsym=((2310, 330, 3200, 1290), 900, .85, 1.3, .03))
def fill(a, box): x0, y0, x1, y1 = box; return a[y0 * K:y1 * K:K, x0 * K:x1 * K:K]
def build(k):
    box, top, ero, tal, sft = SPEC[k]; t0 = time.time(); g = lambda n: fill(np.load(CACHE / f"{n}.npy", mmap_mode="r"), box).copy(); land, reg, di, n1, n2, n3, n4 = (g(n) for n in ("land", "reg", "di", "n1", "n2", "n3", "n4")); mine = land & (np.isin(reg, [R[q] for q in MAGIC]) if k == "tylsym" else reg == R[k])
    y, x = np.mgrid[box[1]:box[3], box[0]:box[2]].astype("f4"); f = lambda w, o, s, r=False: noise(x, y, w, o, s, r); T = np.full(x.shape, tal, "f4"); soft = np.full(x.shape, sft, "f4"); U = np.zeros(x.shape, "f4"); base = np.zeros(x.shape, "f4")
    rng_ = lambda ids, wide, wob=18.: np.maximum.reduce([np.exp(-(dist_line(x, y, A.RANGES[i][0], wob, n2) / (A.RANGES[i][1] * wide)) ** 2) * A.RANGES[i][2] for i in ids])
    # ---- көтерілу картасы: 0..1, тау қай жерде өседі
    if k == "muztan": U = .13 + .10 * np.clip(f(90, 4, 501) + .3, 0, 1) + rng_([2], 2.0, 60.) * (.55 + .75 * np.clip(f(75, 4, 503) + .45, 0, 1.2)) * .95 + rng_([2], 4.2, 40.) * .16
    elif k == "terentau": U = .15 + np.maximum(rng_([0], 1.55, 34.), rng_([1], 1.5, 34.)) * (.72 + .4 * np.clip(f(60, 4, 505) + .4, 0, 1)) * .95
    elif k == "alyp": U = .35 + np.clip(f(70, 4, 511) + .25, 0, 1) * .9
    elif k == "sybyr": U = .30 + np.clip(f(85, 4, 521) + .2, 0, 1) * .9
    elif k == "taj": U = .20 + np.clip(f(110, 4, 531) + .12, 0, 1) * .95
    elif k == "dala": U = .35 + np.clip(f(120, 3, 541) + .2, 0, 1) * .8
    elif k == "shamshyraq": U = .42 + np.clip(f(60, 4, 551) + .3, 0, 1) * .55 + rng_([7], 1.5) * .3
    elif k == "tuman": U = .5 + f(40, 4, 561) * .5
    elif k == "shol": U = .05 + rng_([5], 1.5) * 1.35
    elif k == "kuldi": U = .055 + np.clip(f(50, 4, 571), 0, 1) * .07 + np.maximum.reduce([cone(np.hypot(x - a, y - b) * (1 + n2 * .35), r, q, 1.55) for (a, b, _), r, q in zip(A.VOLC[:3], (118, 62, 60), (1.0, .50, .46))])
    elif k == "aral": U = .4 + ss(4, 34, di) * .8
    elif k == "tylsym":
        w = dict(zip(MAGIC, fill(np.load(CACHE / "wmagic.npy", mmap_mode="r").transpose(1, 2, 0), box).transpose(2, 0, 1).copy())); ring = rng_([10], 1.35, 12.); arm = rng_([11], 1.4, 12.); gr = np.maximum(rng_([8], 1.25), rng_([9], 1.2))
        U = w["ajdar"] * (.20 + .15 * np.clip(f(40, 4, 581) + .2, 0, 1)) + np.maximum(ring, arm) * 1.02 + w["griffin"] * (.17 + gr * .62) + w["wyvern"] * (.30 + np.clip(f(60, 4, 583) + .3, 0, 1) * .28) + w["qus"] * (.09 + .08 * np.clip(f(60, 4, 585) + .3, 0, 1)) + w["pyraq"] * (.13 + .05 * f(80, 3, 587)) + w["tylsym"] * (.085 + .04 * f(70, 3, 589))
        soft = sum(w[q] * t for q, t in dict(tylsym=.62, griffin=.1, pyraq=.55, wyvern=.08, ajdar=.03, qus=.35).items()) * (1 - np.clip(np.maximum(ring, gr) * 2.2, 0, 1)); U = U + cone(np.hypot(x - A.VOLC[3][0], y - A.VOLC[3][1]) * (1 + n2 * .3), 46, .34, 1.3)
        T = sum(w[q] * t for q, t in dict(tylsym=.6, griffin=1.7, pyraq=.7, wyvern=1.5, ajdar=1.35, qus=.8).items()) + (1 - np.clip(sum(w.values()), 0, 1)) * 1.; T = np.maximum(T, np.minimum(ring * 2, 1.35))
    U = np.clip(U, .02, None); rock = np.exp(f(28, 4, 591 + R[k]) * .9)               # әр жердің тасы әр түрлі берік
    sea = ~mine; edge = cv2.dilate(mine.astype("u1"), np.ones((3, 3), "u1")).astype(bool) & sea; h = np.where(mine, U * top * .55 + f(14, 5, 601) * top * .05 + 1, 0).astype("f8")
    ny, nx = h.shape; grid = fs.RasterGrid([ny, nx], [MU, MU], fs.NodeStatus.FIXED_VALUE); fg = fs.FlowGraph(grid, [fs.SingleFlowRouter(), fs.MSTSinkResolver()]); fg.mask = sea & ~edge; fg.base_levels = [int(i) for i in np.flatnonzero(edge)]
    kc = 2.0e-5 * ero * rock; up_ = U * 1.15e-3 * top / 650; spl = fs.SPLEroder(fg, np.where(mine, kc * (650 / max(top, 60)) ** .35, 0).astype("f8"), .45, 1., 1e-3); area = np.ones_like(h); n = 36 if top > 200 else 40
    for i in range(n):
        dt = 1.6e4 if i < n - 8 else 7e3; h = np.where(mine, h + up_ * dt, 0.); fg.update_routes(h); fg.accumulate(area, 1.); h = h - spl.erode(h, area, dt); h = slide(h, T.astype("f8"), MU, 6)
        h = np.where(mine, h + (blur(h, 1.6) - h) * soft * .5, 0.)
    fg.update_routes(h); fg.accumulate(area, 1.); q = np.quantile(h[mine], .998); h = h * (top / q) if k != "tuman" else h * 4 / q; h = np.where(mine, slide(h, T.astype("f8"), MU, 30), 0)
    np.savez(CACHE / f"r_{k}.npz", h=h.astype("f4"), a=area.astype("f4"), mine=mine, box=box); return f"{k}: {ny}x{nx}, ең биігі {h.max():.0f} м, орташа {h[mine].mean():.0f}, {time.time() - t0:.0f} с"
if __name__ == "__main__":
    ks = sys.argv[1:] or sorted(SPEC, key=lambda k: -(SPEC[k][0][2] - SPEC[k][0][0]) * (SPEC[k][0][3] - SPEC[k][0][1]))
    if len(ks) == 1: say(build(ks[0]))
    else:                                       # әр құрлық бөлек процесте, бірден төртеуі
        run, todo = [], list(ks)
        while run or todo:
            while todo and len(run) < 4: run.append(subprocess.Popen([sys.executable, __file__, todo.pop(0)]))
            time.sleep(.2); run = [r for r in run if r.poll() is None]
