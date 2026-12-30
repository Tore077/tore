"""Сауыт: Гүлімайдың темір киімі. Дененің пішініне қарап формуламен соғылады, бөтен файл жоқ. people.py осыдан алады.
Материалдары: steel (көкшіл болат), lacquer (қызыл тақта), brass (жез), glove (қоңыр былғары), kilt (ақ етек), collar (қара жаға)."""
from common import *
from sew import SM, UN, wind, grid
from scipy.spatial import ConvexHull, cKDTree
from scipy.ndimage import gaussian_filter, gaussian_filter1d, map_coordinates
from scipy.interpolate import PchipInterpolator
A = lambda *a: np.array(a, "f8"); X, Y, Z = A(1, 0, 0), A(0, 1, 0), A(0, 0, 1); D = np.radians
class Girth:
    """Дененің айналасы. a нүктесінен ax бойымен әр жердегі қиманың дөңес қабығы: r(s, бұрыш). Бұрыш u-дан w-ға қарай өседі."""
    def __init__(g, p, a, ax, u, w, s0, s1, win=.016, soft=2.):
        g.a, g.ax, g.u, g.w, g.s0 = A(*a), UN(ax), UN(u), UN(w), s0; q = p - g.a; s = q @ g.ax; f = np.stack([q @ g.u, q @ g.w], 1); g.S = np.arange(s0, s1 + .008, .008); g.T = np.linspace(-np.pi, np.pi, 181); R = []
        for x in g.S:
            k = f[np.abs(s - x) < win]; r = np.full(181, np.nan)
            if len(k) > 7: E = ConvexHull(k).equations; d = E[:, :2] @ np.stack([np.cos(g.T), np.sin(g.T)]); r = np.where(d > 1e-3, -E[:, 2:3] / np.maximum(d, 1e-3), 9.).min(0)
            R.append(r)
        R = np.array(R); ok = np.isfinite(R[:, 0]) & (R.min(1) > 0); i = np.arange(len(R)); R = np.stack([np.interp(i, i[ok], R[ok, j]) for j in range(181)], 1)
        g.raw = R; Q = np.concatenate([R[:, :-1]] * 3 + [R[:, :1]], 1); Q = gaussian_filter1d(gaussian_filter1d(Q, soft * 1.5, axis=1), soft, axis=0, mode="nearest")[:, 180:361]; g.R = Q
    def r(g, s, t): t = (np.asarray(t) + np.pi) % (2 * np.pi); s, t = np.broadcast_arrays(np.asarray(s, "f8"), t); return map_coordinates(g.R, [np.clip((s - g.s0) / .008, 0, len(g.S) - 1).ravel(), (t / np.radians(2)).ravel()], order=1, mode="nearest").reshape(s.shape)
    def at(g, s, t, off=0.): s, t, off = np.broadcast_arrays(np.asarray(s, "f8"), np.asarray(t, "f8"), np.asarray(off, "f8")); r = g.r(s, t) + off; return g.a + g.ax * s[..., None] + (g.u * np.cos(t)[..., None] + g.w * np.sin(t)[..., None]) * r[..., None]
class Smith:
    def __init__(s, NI): s.NI = NI; s.o = {}
    def put(s, mat, p, n, uv, c, i, w):
        """w: нүктелерден {сүйек: салмақ} шығаратын функция"""
        p = np.asarray(p, "f8").reshape(-1, 3); W = np.zeros((len(p), len(s.NI)), "f4")
        for k, v in w(p).items(): W[:, s.NI[k]] += v
        o = np.argsort(-W, 1)[:, :4]; ww = np.take_along_axis(W, o, 1); ww /= np.maximum(ww.sum(1, keepdims=True), 1e-6); n = UN(np.asarray(n, "f8").reshape(-1, 3)); s.o.setdefault(mat, []).append([p, n, np.asarray(uv).reshape(-1, 2), np.asarray(c).reshape(-1, 4), wind(p, n, i), o, ww])
    def sheet(s, mat, P, mid, w, thick=.003, rim=.0026, ao=None, ring=False, hid=False, rimmat=None, uvs=1.):
        """Тақта: P[nv,nu,3] беті, жиегінің қалыңдығы мен қайырмасы. mid: ішкі жағы. ring: айналдыра жабық. hid: үстіңгі шеті басқа тақтаның астында"""
        nv, nu = P.shape[:2]; gu = np.gradient(P, axis=1); gv = np.gradient(P, axis=0)
        if ring: gu[:, 0] = gu[:, -1] = (P[:, 1] - P[:, -2]) / 2
        n = UN(np.cross(gu, gv)); m = np.asarray(mid, "f8"); n = n * (np.sign((n * (P - m)).sum(-1).mean()) or 1); L = lambda q: np.concatenate([np.zeros(1), np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))])
        uv = np.stack(np.broadcast_arrays(L(P[nv // 2])[None], L(P[:, nu // 2])[:, None]), -1) * uvs; top, bot = P[0], P[-1]; edge = [bot] + ([] if hid else [top]) + ([] if ring else [P[:, 0], P[:, -1]]); d = cKDTree(np.concatenate([np.concatenate([e, (e[1:] + e[:-1]) / 2]) for e in edge])).query(P)[0]
        a = np.ones((nv, nu)) if ao is None else np.broadcast_to(ao, (nv, nu)); c = np.stack([SM(.005, 0, d) * .7, a, np.clip(d / .05, 0, 1), a * 0 + 1], -1); s.put(mat, P, n, uv, c, grid(nu, nv), w)
        # жиегі: ішке қарай қалыңдығы, үстінен дөңгелек қайырмасы
        loops = [(bot, n[-1], True)] + ([] if hid else [(top, n[0], True)]) if ring else [(np.concatenate([P[0], P[1:, -1], P[-1, -2::-1], P[-2:0:-1, 0]]), np.concatenate([n[0], n[1:, -1], n[-1, -2::-1], n[-2:0:-1, 0]]), False)]
        for q, nn, r in loops:
            q = q[:-1] if r else q; nn = nn[:-1] if r else nn; k = len(q); t = UN(np.roll(q, -1, 0) - np.roll(q, 1, 0)); b = np.cross(t, nn); i = np.arange(k); j = (i + 1) % k; p2 = np.concatenate([q, q - nn * thick]); s.put(mat, p2, np.concatenate([b, b]), np.concatenate([q[:, :2]] * 2), np.tile([.8, .55, 1, 1], (2 * k, 1)), np.concatenate([np.stack([i, j, j + k], 1), np.stack([i, j + k, i + k], 1)]), w)
            if rim: s.cord(rimmat or mat, q + nn * rim * .15, nn, rim, w, True)
        return n
    def cord(s, mat, q, nn, r, w, closed=False, sides=6, c=(1, 1, 1, 1)):
        """Дөңгелек шыбық: q жолымен"""
        k = len(q); t = UN(np.roll(q, -1, 0) - np.roll(q, 1, 0)) if closed else UN(np.gradient(q, axis=0)); nn = UN(nn - t * (nn * t).sum(1, keepdims=True)); b = np.cross(t, nn); th = np.arange(sides + 1) / sides * 2 * np.pi; o = nn[:, None] * np.cos(th)[None, :, None] + b[:, None] * np.sin(th)[None, :, None]; p = q[:, None] + o * (r if np.ndim(r) == 0 else np.asarray(r)[:, None, None])
        if closed: p, o = np.concatenate([p, p[:1]]), np.concatenate([o, o[:1]])
        m = len(p); ln = np.arange(m) * .01; s.put(mat, p, o, np.stack(np.broadcast_arrays(th[None] * r if np.ndim(r) == 0 else th[None] * .004, ln[:, None]), -1), np.tile(c, (m * (sides + 1), 1)), grid(sides + 1, m), w)
    def stud(s, mat, p, n, r, w, h=.6, sides=8):
        """Тойтарма: жарты шар"""
        p, n = np.asarray(p, "f8").reshape(-1, 3), UN(np.asarray(n, "f8").reshape(-1, 3))
        for a, m in zip(p, n):
            t = UN(np.cross(m, X if abs(m[0]) < .8 else Y)); b = np.cross(m, t); th = np.arange(sides + 1) / sides * 2 * np.pi; ph = np.radians([0, 35, 65, 90]); o = np.cos(ph)[:, None, None] * (t * np.cos(th)[:, None] + b * np.sin(th)[:, None])[None] + np.sin(ph)[:, None, None] * m; s.put(mat, a + o * r * (1 - (1 - h) * np.sin(ph)[:, None, None]), o, np.zeros((4, sides + 1, 2)), np.tile([.6, 1, 1, 1], (4 * (sides + 1), 1)), grid(sides + 1, 4), w)
    def lames(s, mat, f, T, nu, w, lap=.012, step=.0016, flare=.004, mid=None, nv=7, rimmat=None, rim=.0022):
        """Бірінің астына бірі кіретін тақталар: f(t, u, шығыңқы) -> нүкте. T: әр тақтаның шекаралары"""
        o = []; u = np.linspace(-1, 1, nu)
        for i in range(len(T) - 1):
            v = np.linspace(0, 1, nv)[:, None]; t0 = T[i] - (lap if i else 0); P = f(t0 + (T[i + 1] - t0) * v, u[None], -step * i + flare * v ** 3); o.append((P, s.sheet(mat, P, mid if mid is not None else P.mean((0, 1)) - UN(np.cross(P[3, nu // 2 + 1] - P[3, nu // 2 - 1], P[4, nu // 2] - P[2, nu // 2])), w, ao=np.broadcast_to(1 if i == 0 else .35 + .65 * SM(0, .45, v), (nv, nu)), hid=i > 0, rim=rim, rimmat=rimmat)))
        return o
    def out(s): return [[k, *(np.concatenate([q[j] for q in v]) if j != 4 else np.concatenate([q[4] + b for q, b in zip(v, np.cumsum([0] + [len(q[0]) for q in v[:-1]]))]) for j in range(7))] for k, v in s.o.items()]
def clear(P, tree, bp, bn, need, keep=0, it=6):
    """Бетті денеден need метр шығарып, арасын тегістейді"""
    for k in range(it):
        d, i = tree.query(P); e = need - ((P - bp[i]) * bn[i]).sum(-1); m = (e > 0) & (d < .10); P = P.copy(); P[m] += bn[i][m] * e[m][:, None]
        if k < it - 1: Q = P.copy(); Q[1:-1, 1:-1] = P[1:-1, 1:-1] * .5 + (P[:-2, 1:-1] + P[2:, 1:-1] + P[1:-1, :-2] + P[1:-1, 2:]) * .125; P = Q
    return P
SWORD = (A(.216, .020, -.070), (np.pi - .58, 0., -.05))          # қылыштың белдегі орны: world/tale.gd ішіндегі HILT дәл осындай болсын
def euler(x, y, z): c, s = np.cos, np.sin; return np.array([[c(y), 0, s(y)], [0, 1, 0], [-s(y), 0, c(y)]]) @ np.array([[1, 0, 0], [0, c(x), -s(x)], [0, s(x), c(x)]]) @ np.array([[c(z), -s(z), 0], [s(z), c(z), 0], [0, 0, 1]])
def armour(S, B, NI):
    """S: people.py шығарған бөліктер, B: сүйектер. Қайтарады: жаңа бөліктер"""
    s = Smith(NI); J = lambda n, e="a": np.array(B[n][e], "f8"); part = {q[0]: q for q in S}
    def cloud(names):
        P, N, W = [], [], []
        for k in names:
            if k not in part: continue
            q = part[k]; w = np.zeros((len(q[1]), len(NI)), "f4"); np.put_along_axis(w, q[6], q[7], 1); i = np.asarray(q[5]).reshape(-1, 3); use = np.unique(i); P.append(q[1][use]); N.append(q[2][use]); W.append(w[use]); P.append(q[1][i].mean(1)); N.append(UN(q[2][i].mean(1))); W.append(w[i].mean(1))
        return np.concatenate(P).astype("f8"), np.concatenate(N).astype("f8"), np.concatenate(W)
    bp, bn, bw = cloud(["skin", "tunic", "pants", "boots"]); b_ = lambda *k: bw[:, [NI[x] for x in k]].sum(1); tree = cKDTree(bp); one = lambda k: lambda p: {k: np.ones(len(p))}; hy, ky, yn, ya = J("hips")[1] + .0, J("shinL")[1], J("neck")[1], J("armL")[1]; hj = J("thighL")
    limb = b_("armL", "armR", "foreL", "foreR", "handL", "handR"); torso = Girth(bp[limb < .25], (0, 0, 0), Y, -Z, X, ky - .02, yn + .01, soft=3.)
    def lower(p):          # белден төмен: екі санның арасы біртіндеп ауысады
        k = SM(hj[1] + .07, hj[1] - .10, p[:, 1]); l = SM(-hj[0] * 1.5, hj[0] * 1.5, p[:, 0]); pel = SM(hj[1] - .40, hj[1] + .05, p[:, 1]) * .55 + .12; return dict(hips=1 - k + k * pel, thighL=k * (1 - pel) * l, thighR=k * (1 - pel) * (1 - l))
    # ---- кеуде мен арқа тақтасы: бір бүтін дөңес бет, ортасында қыры бар
    y0 = hy + .082
    for back in (0, 1):
        u, v = np.meshgrid(np.linspace(-1, 1, 53), np.linspace(0, 1, 30)); yt = yn - (.030 if back else .050) + .030 * np.abs(u) ** 1.7; y = y0 + (yt - y0) * v; k = SM(ya - .10, ya + .025, y); r = torso.r(y, back * np.pi); tm = 1.47 * (1 - k) + np.arcsin(np.clip(.118 / np.maximum(r, .119), 0, 1)) * k; t = u * tm
        off = .013 + .013 * SM(.09, 0, v) + (0 if back else .0085 * np.exp(-(t / .11) ** 2) * SM(0, .2, v) * SM(1.05, .7, v)); P = torso.at(y, t + back * np.pi, off); P = P + gaussian_filter(clear(P, tree, bp, bn, .008, it=4) - P, (1.5, 2.5, 0), mode="nearest") * A(1, .2, 1); w = lambda p: (lambda h: dict(spine=h * .6, hips=h * .0, chest=1 - h * .6))(SM(y0 + .10, y0 - .02, p[:, 1])); n = s.sheet("steel", P[::-1], (0, y0 + .2, 0), w, thick=.004, rim=.0036); n = n[::-1]
        rv = [(3, j) for j in (3, 15, 37, 49)] + [(i, j) for i in (11, 17) for j in (2, 50)]; s.stud("brass", [P[i, j] + n[i, j] * .0004 for i, j in rv], [n[i, j] for i, j in rv], .0042, w)
    for e in (-1, 1):          # бүйіріндегі қайыстар
        for yy in (y0 + .055, y0 + .125): u, v = np.meshgrid(np.linspace(1.18, np.pi - 1.18, 11), np.linspace(-1, 1, 3)); P = torso.at(yy + v * .010, e * u, .0185); s.sheet("glove", P, (0, yy, 0), one("chest"), thick=.002, rim=0); s.stud("brass", [P[1, 2], P[1, 8]], [e * X, e * X], .005, one("chest"))
    # ---- мойын: қара жаға, үстінен болат алқа
    neck = Girth(bp[(limb < .1) & (b_("neck", "chest", "head") > .5)], (0, 0, J("neck")[2] - .012), Y, -Z, X, yn - .02, yn + .075, win=.012, soft=1.5); u = np.linspace(-np.pi, np.pi, 41); nk = lambda p: (lambda k: dict(chest=1 - k, neck=k))(SM(yn, yn + .06, p[:, 1]) * .7)
    v = np.linspace(0, 1, 8)[:, None]; P = neck.at(yn - .015 + v * .072 - .010 * np.cos(u)[None] * v, u[None], .0045 + .002 * np.sin(v * np.pi)); s.sheet("collar", P, (0, yn, neck.a[2]), nk, thick=.003, rim=.0028, ring=True, uvs=4)
    v = np.linspace(0, 1, 10)[:, None]; g = SM(.15, 1, v); r = (neck.r(yn + .03, u)[None] + .011) * (1 - g) + g / np.sqrt((np.cos(u) / .100) ** 2 + (np.sin(u) / .122) ** 2)[None]; yy = yn + .036 - .004 * np.cos(u)[None] - v * .070 - g * (.026 * np.maximum(np.cos(u), 0) - .012 * np.sin(u) ** 2)[None]; P = neck.a + np.stack([np.sin(u)[None] * r, yy, -np.cos(u)[None] * r], -1); Q = P.copy(); Q[1:] = clear(P, tree, bp, bn, .007, it=1)[1:]; Q[-3:] = clear(Q[-3:], tree, bp, bn, .020, it=1); P[:, :-1] += gaussian_filter1d((Q - P)[:, :-1], 1.6, axis=1, mode="wrap"); P[:, -1] = P[:, 0]; s.sheet("steel", P, (0, yn, neck.a[2]), nk, rim=.0032, ring=True)
    # ---- иық: күмбез бен үш тақта
    for e, q in ((1, "L"), (-1, "R")):
        M = A(e, 1, 1); a, d = J("arm" + q) * M, UN((J("arm" + q, "b") - J("arm" + q)) * M); T_ = [0, .30, .55, 1.]; C = PchipInterpolator(T_, np.array([A(.108, a[1] + .012, a[2] + .004), A(a[0] - .012, a[1] + .004, a[2]), a + d * .015, a + d * .155])); nd = PchipInterpolator(T_, np.array([A(-.10, 1, 0), A(.30, .95, 0), A(.72, .68, 0), A(-d[1], d[0], 0)])); arm = Girth(bp[b_("arm" + q) > .5] * M, a, d, UN(np.cross(d, Z) * np.sign(np.cross(d, Z)[0])), Z, .02, .20, soft=2); h1 = float(arm.r(.13, 0.)) + .016; w1 = float(arm.r(.13, np.pi / 2)) + .016; H = PchipInterpolator(T_, [.058, .074, .078, h1]); Wd = PchipInterpolator(T_, [.058, .080, .086, w1]); F = PchipInterpolator(T_, D([52, 86, 98, 100]))
        def f(t, u, o, M=M, C=C, nd=nd, H=H, Wd=Wd, F=F): t, u, o = np.broadcast_arrays(t, u, o); ph = u * F(t); return (C(t) + UN(nd(t)) * ((H(t) + o) * np.cos(ph))[..., None] + Z * ((Wd(t) + o) * np.sin(ph))[..., None]) * M
        def w(p, a=a, q=q, M=M, d=d): x = (p * M - a); k = SM(-.055, .10, x[:, 0] * .75 - x[:, 1] * .55); return {"chest": 1 - k * .92, "arm" + q: k * .92}
        o = s.lames("steel", f, [0, .56, .72, .87, 1.0], 29, w, lap=.035, step=.0022, flare=.0045, mid=a * M, nv=9, rim=.0028)
        for i, (P, n) in enumerate(o): c = [(-3, j) for j in (3, 14, 25)] if i else [(-3, j) for j in (2, 9, 19, 26)]; s.stud("brass", [P[y, x] for y, x in c], [n[y, x] for y, x in c], .0036, w)
        # ---- қолғап: былғары қоныш, білегінде болат тақта
        b, d = J("fore" + q, "b") * M, UN((J("fore" + q) - J("fore" + q, "b")) * M); o_ = UN(X - d * d[0]); fore = Girth(bp[(b_("fore" + q, "hand" + q) > .6) & (part["tunic"] is not None)] * M, b, d, o_, UN(np.cross(d, o_)), -.03, .17, soft=2); wf = lambda p, b=b, d=d, M=M, q=q: (lambda k: {"fore" + q: k, "hand" + q: 1 - k})(SM(-.035, .015, (p * M - b) @ d)); u = np.linspace(-np.pi, np.pi, 29)[None]; v = np.linspace(0, 1, 13)[:, None]; P = fore.at(-.030 + .165 * v, u, .0045 + .003 * SM(.1, .3, v) + .016 * v ** 2.2) * M; s.sheet("glove", P, (b + d * .06) * M, wf, thick=.003, rim=.0030, ring=True, uvs=1.)
        for x in (.012, .030): P = fore.at(x + np.array([[-1], [0], [1]]) * .005, u, .0098) * M; s.sheet("glove", P, (b + d * x) * M, wf, thick=.002, rim=0, ring=True)
        u2 = np.linspace(-1, 1, 15)[None]; P = fore.at(.040 + .092 * v, u2 * (.85 + .35 * v), .0105 + .015 * v ** 2.2 + .003 * np.exp(-(u2 / .18) ** 2)) * M; n = s.sheet("steel", P, (b + d * .08) * M, wf, thick=.0025, rim=.0022); s.stud("brass", [P[1, 7], P[-2, 2], P[-2, 12]], [n[1, 7], n[-2, 2], n[-2, 12]], .0032, wf)
        # ---- тізе, балтыр, табан
        k_, an = J("shin" + q) * M, J("shin" + q, "b") * M; leg = bp[b_("thigh" + q, "shin" + q, "foot" + q) > .6] * M; d = UN(an - k_); fr = UN(-Z - d * (-Z @ d)); L = np.linalg.norm(an - k_); shin = Girth(leg, k_, d, fr, UN(np.cross(d, fr)) * np.sign(np.cross(d, fr)[0]), -.13, L + .02, soft=2); ws, wt = one("shin" + q), one("thigh" + q); wk = lambda p, q=q: {"thigh" + q: np.full(len(p), .5), "shin" + q: np.full(len(p), .5)}
        v = np.linspace(0, 1, 24)[:, None]; u = np.linspace(-1, 1, 31)[None]; t = u * (1.95 + .20 * np.sin(v * np.pi)); P = shin.at(.072 + (L - .100) * v - .020 * np.cos(t) * (1 - v) ** 6, t, .0065 + .0065 * np.exp(-(t / .13) ** 2) * SM(1.02, .8, v) + .007 * SM(.88, 1, v)) * M; n = s.sheet("steel", P, (k_ + d * L * .5) * M, ws, thick=.0035, rim=.0032)
        s.stud("brass", [P[i, j] for i in (5, 17) for j in (2, 28)], [n[i, j] for i in (5, 17) for j in (2, 28)], .0042, ws)
        for x in (.12, .27): t = np.linspace(1.9, 2 * np.pi - 1.9, 13)[None]; P = shin.at(x + np.array([[-1], [0], [1]]) * .009, t, .006) * M; s.sheet("glove", P, (k_ + d * x) * M, ws, thick=.002, rim=0)
        for x0, x1, o, w in ((-.095, -.040, .006, wt), (.040, .092, .010, ws)): v = np.linspace(0, 1, 7)[:, None]; t = u * 1.45; P = shin.at(x0 + (x1 - x0) * v, t, o + .004 * np.exp(-(t / .2) ** 2) + .004 * (1 - v if x0 < 0 else v) ** 2) * M; s.sheet("steel", P, (k_ + d * x0) * M, w, thick=.003, rim=.0026, ao=np.broadcast_to(1 - .55 * SM(.45, 1, v if x0 < 0 else 1 - v), (7, 31)))
        R = float(shin.r(0., 0.)) + .0170; Rw = float(shin.r(0., np.pi / 2)) + .013; ps, ph = np.meshgrid(np.linspace(-1, 1, 17), np.linspace(-1, 1, 27), indexing="ij"); sq = np.abs(ps) ** 2.4 * .30; tt = ph * 1.42 * (1 - sq); kk = ps * .92; rr = 1 / np.sqrt((np.cos(tt) / R) ** 2 + (np.sin(tt) / Rw) ** 2); P = k_ + fr * (np.cos(tt) * rr * np.cos(kk * .62) + .007 * np.exp(-(tt / .22) ** 2) * (1 - ps ** 2))[..., None] + shin.w * (np.sin(tt) * rr * np.cos(kk * .5))[..., None] - d * (ps * .057)[..., None]; P = P * M; n = s.sheet("steel", P, k_ * M, wk, thick=.0035, rim=.0032)
        c = k_ + shin.w * (Rw + .001); u_, v_ = np.meshgrid(np.linspace(0, 2 * np.pi, 25), np.linspace(1, 0, 6)); rad = .034 * (1 + .22 * np.cos(u_ * 2) * v_) * v_; P = (c + fr * (np.cos(u_) * rad - .010)[..., None] - d * (np.sin(u_) * rad * 1.08)[..., None] + shin.w * (.011 * (1 - v_ ** 2) + .003 * np.cos(u_ * 5) * v_ * (1 - v_) * 2)[..., None]) * M; s.sheet("steel", P[::-1], (c - shin.w * .05) * M, wk, thick=.0025, rim=.0024, ring=True, hid=True); s.stud("brass", [P[-1, 0]], [shin.w * M], .0055, wk)          # тізенің сыртындағы қалқанша
        fp = bp[b_("foot" + q) > .6] * M; fx = fp[:, 0].mean(); toe = fp[:, 2].min(); foot = Girth(fp, (fx, .030, 0), -Z, Y, X, -.02, -toe + .004, win=.012, soft=1.5); s.lames("steel", lambda t, u, o, foot=foot, M=M: foot.at(t, u * 1.36, .0062 + o + .0035 * np.exp(-(u / .16) ** 2)) * M, [.004, .040, .070, .098, .124, -toe - .010], 19, one("foot" + q), lap=.010, step=.0008, flare=.0030, mid=(A(fx, .02, -.08)) * M, nv=6, rim=.0020)
        # ---- қызыл тақталар: белбеуден санға қарай
        yb = hy + .030; o = s.lames("lacquer", lambda t, u, o, e=e: torso.at(yb - t, e * (1.20 + u * (.66 + .10 * t / .3)), .023 + o + .060 * t + .006 * np.cos(u * 1.57)), [0, .080, .152, .224, .298], 21, lower, lap=.014, step=.0010, flare=.0045, mid=(0, hy - .15, 0), nv=8, rimmat="lacquer", rim=.0030)
        for i, (P, n) in enumerate(o): c = [(-3, j) for j in (2, 10, 18)]; s.stud("brass", [P[y, x] for y, x in c], [n[y, x] for y, x in c], .0042, lower)
        for x in (4, 16): Q = np.concatenate([P[1:-2, x] + n[1:-2, x] * .0015 for P, n in o]); N = np.concatenate([n[1:-2, x] for P, n in o]); s.cord("kilt", Q, N, .0022, lower, sides=5, c=(1, 1, 0, 1))
    # ---- ақ етек: алды мен арты бөлек
    for back in (0, 1):
        u, v = np.meshgrid(np.linspace(-1, 1, 61), np.linspace(0, 1, 26)); y = hy + .040 - v * (hy + .040 - (ky + (.075 if back else .062) + .012 * u ** 2)); t = u * (1.12 + .22 * v); f = np.cos(u * 15 + .8 * np.sin(v * 3 + back)) + .45 * np.cos(u * 33 + 1.3 + v); P = torso.at(np.maximum(y, ky + .03), t + back * np.pi, .008 + (.030 - .016 * u ** 2) * v + f * (.0085 - .004 * u ** 2) * SM(.10, .85, v)); P[..., 1] = y; n = UN(np.cross(np.gradient(P, axis=1), np.gradient(P, axis=0))); n *= np.sign((n * (P * A(1, 0, 1))).sum(-1).mean()); a = .62 + .38 * SM(-1.2, .6, f); s.put("kilt", P, n, np.stack([u * 1.5 + .5, v], -1), np.stack([v * 0, a * (.55 + .45 * SM(0, .25, v)), v * 0 + 1, v * 0 + 1], -1), grid(61, 26), lower)
    # ---- белбеу, жез тоға (алты сәулелі қар жұлдызы), қылыштың қайысы
    u = np.linspace(-np.pi, np.pi, 65)[None]; v = np.linspace(-1, 1, 5)[:, None]; hip = lambda p: dict(hips=np.ones(len(p))); by = hy + .043; P = torso.at(by + v * .025, u, .0265 + .0022 * (1 - v ** 2)); n = s.sheet("glove", P, (0, by, 0), hip, thick=.004, rim=.0026, ring=True); s.stud("brass", [P[2, j] for j in (8, 14, 20, 25, 39, 44, 50, 56)], [n[2, j] for j in (8, 14, 20, 25, 39, 44, 50, 56)], .0038, hip)
    c = torso.at(by, 0., .0335); th = np.linspace(0, 2 * np.pi, 29)[:-1]; s.cord("brass", c + X * (.033 * np.cos(th))[:, None] + Y * (.033 * np.sin(th))[:, None], np.tile(-Z, (28, 1)), .0050, hip, True, 8)
    for i in range(6): q = X * np.sin(i * np.pi / 3) + Y * np.cos(i * np.pi / 3); r = np.linspace(0, .031, 5)[:, None]; s.cord("brass", c + q * r, np.tile(-Z, (5, 1)), np.array([.0034, .0030, .0026, .0024, .0022]), hip, sides=5); [s.cord("brass", c + q * .017 + (q * .55 + np.cross(q, Z) * z) * np.linspace(0, .0105, 3)[:, None], np.tile(-Z, (3, 1)), .0016, hip, sides=5) for z in (-.85, .85)]
    s.stud("brass", [c - Z * .002], [-Z], .0068, hip)
    t = np.linspace(.12, 1.62, 25)[None]; v = np.linspace(-1, 1, 4)[:, None]; P = torso.at(by - .012 - .070 * SM(.0, 1.5, t) + v * .011, t, .034 + .018 * SM(.4, 1.4, t)); s.sheet("glove", P, (0, by, 0), hip, thick=.003, rim=.0016)
    # ---- қызыл қынап: қылышпен бір орында (SWORD)
    Rm = euler(*SWORD[1]) @ euler(0, np.pi / 2, 0); O_ = J("hips") + SWORD[0]; tr = lambda p: O_ + np.asarray(p) @ Rm.T; t = np.linspace(0, 1, 22); yy = .124 + t * .945; wd = np.interp(t, [0, .06, .9, .97, 1], [.0315, .0300, .0215, .0165, .006]); td = np.interp(t, [0, .06, .9, 1], [.0125, .0115, .0095, .005]); th = np.linspace(0, 2 * np.pi, 17); q = np.stack([np.cos(th)[None] * wd[:, None], np.broadcast_to(yy[:, None], (22, 17)), np.sin(th)[None] * td[:, None]], -1); nn = np.stack([np.cos(th)[None] / wd[:, None], np.zeros((22, 17)), np.sin(th)[None] / td[:, None]], -1); s.put("lacquer", tr(q), UN(nn) @ Rm.T, np.stack(np.broadcast_arrays(th[None] * .02, yy[:, None]), -1), np.tile([0, 1, 1, 1], (22 * 17, 1)), grid(17, 22), hip)
    for a, b, m, o in ((.120, .165, "brass", .0022), (.250, .268, "glove", .0035), (.400, .418, "glove", .0035), (.955, 1.074, "brass", .0020)):
        k = np.linspace(a, b, 8); w_ = np.interp(k, yy, wd) + o; t_ = np.interp(k, yy, td) + o; q = np.stack([np.cos(th)[None] * w_[:, None], np.broadcast_to(k[:, None], (8, 17)), np.sin(th)[None] * t_[:, None]], -1); s.sheet(m, tr(q), tr([0, (a + b) / 2, 0]), hip, thick=.002, rim=.0016, ring=True)
    return s.out()
def cinch(S, B, NI):
    """Көйлек белінен тартылады (тақта денеге жабысып тұруы үшін), тақтаның астында қалған матасы алынады"""
    q = next(x for x in S if x[0] == "tunic"); w = np.zeros((len(q[1]), len(NI)), "f4"); np.put_along_axis(w, q[6], q[7], 1); limb = w[:, [NI[k + e] for k in ("arm", "fore", "hand") for e in "LR"]].sum(1); hy, yn = B["hips"]["a"][1], B["neck"]["a"][1]; p = q[1].astype("f8").copy(); k = (.21 * np.exp(-((p[:, 1] - hy - .130) / .080) ** 2) + .07 * SM(hy + .06, hy - .08, p[:, 1])) * SM(.4, .1, limb); p[:, 0] *= 1 - k; p[:, 2] *= 1 - k * .75; q[1] = p.astype("f4")
    for m, a, b in (("boots", .80, 1.), ("pants", .80, .90)):          # балтыр мен тізе де жіңішке: үстіне тақта киіледі
        q = next(x for x in S if x[0] == m); p = q[1].astype("f8").copy()
        for e in "LR":
            K, F, T = (np.array(B[n]["a"]) for n in ("shin" + e, "foot" + e, "thigh" + e)); c = np.where(p[:, 1:2] < K[1], F + (K - F) * np.clip((p[:, 1:2] - F[1]) / (K[1] - F[1]), 0, 1), K + (T - K) * np.clip((p[:, 1:2] - K[1]) / (T[1] - K[1]), 0, 1)); z = 1 - ((1 - a) * SM(F[1] - .005, F[1] + .05, p[:, 1]) * SM(T[1] - .02, T[1] - .20, p[:, 1]))[:, None]; sd = p[:, 0] * K[0] > 0; p[sd] = (c + (p - c) * np.concatenate([z, z * 0 + 1, z], 1))[sd]
        q[1] = p.astype("f4")
def under(S, B, NI):
    q = next(x for x in S if x[0] == "tunic"); w = np.zeros((len(q[1]), len(NI)), "f4"); np.put_along_axis(w, q[6], q[7], 1); limb = w[:, [NI[k + e] for k in ("arm", "fore", "hand") for e in "LR"]].sum(1); hy, yn = B["hips"]["a"][1], B["neck"]["a"][1]; p = q[1]; hid = (limb < .22) & (p[:, 1] > hy + .115) & (p[:, 1] < yn - .090) & (np.abs(np.arctan2(p[:, 0], -p[:, 2]) % np.pi - np.pi / 2) > .22); i = np.asarray(q[5]).reshape(-1, 3); q[5] = i[~hid[i].all(1)]; q = next(x for x in S if x[0] == "skin"); i = np.asarray(q[5]).reshape(-1, 3); hid = (q[1][:, 1] < yn + .004) & (np.abs(q[1][:, 0]) < .17) & (q[1][:, 1] > hy + .20); q[5] = i[~hid[i].all(1)]
def tress(P, n, wd, nap=.18):
    """Шаштың тұтамдары: P[m,k,3] жолы, n[m,k,3] сырты, wd[m,k] ені. Тасма, ортасы сәл дөңес"""
    m, k = P.shape[:2]; t = UN(np.gradient(P, axis=1)); x = UN(np.cross(t, n)); n = np.cross(x, t); V = np.stack([P + x * (wd * .5 * e)[..., None] - n * (wd * .10 * abs(e))[..., None] for e in (-1, 0, 1)], 2); N = np.stack([UN(n + x * nap * e) for e in (-1, 0, 1)], 2); u = np.broadcast_to(np.array([0, .5, 1.]), (m, k, 3)); v = np.broadcast_to(np.linspace(.02, .99, k)[None, :, None], (m, k, 3)); g = grid(3, k); I = (np.arange(m)[:, None, None] * k * 3 + g[None]).reshape(-1, 3)
    V, N = V.reshape(-1, 3), N.reshape(-1, 3); return V, N, np.stack([u, v], -1).reshape(-1, 2), wind(V, N, I)
def hairdo(S, B, NI, pl):
    """Гүлімайдың шашы: дайын шаштың биік құйрығы алынып, маңдай шашы, артқа таралған тұтамдары, иығынан асып түскен төмен құйрығы қосылады"""
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components as CC; r = np.random.default_rng(21); q = next(x for x in S if x[0] == "hair"); yn = B["neck"]["a"][1]; p = q[1]; i = np.asarray(q[5]).reshape(-1, 3); inv = np.unique(np.round(p, 4), axis=0, return_inverse=True)[1].ravel(); t = inv[i]; lb = CC(coo_matrix((np.ones(len(t) * 2), (np.r_[t[:, 0], t[:, 1]], np.r_[t[:, 1], t[:, 2]])), (inv.max() + 1,) * 2), directed=False)[1][t[:, 0]]; low = {k for k in np.unique(lb) if p[i[lb == k]][:, :, 1].min() < yn + .02}; q[5] = i[~np.isin(lb, list(low))]
    sk = next(x for x in S if x[0] == "skin"); w = np.zeros((len(sk[1]), len(NI)), "f4"); np.put_along_axis(w, sk[6], sk[7], 1); eye = next(x for x in S if x[0] == "eye")[1]; ey = float(eye[:, 1].mean()); H = np.concatenate([sk[1][w[:, NI["head"]] > .7], p[np.unique(q[5])]]).astype("f8"); top = H[:, 1].max(); hd = Girth(H, (0, 0, -.045), Y, -Z, X, yn + .03, top - .004, win=.008, soft=1.6); K = 14; s = np.linspace(0, 1, K)[None]; V, N, U, I = [], [], [], []
    def lay(ys, ye, ts, te, off, wd, py=1.25, pt=.8, puff=.012, taper=.5):
        ys, ye, ts, te, off, wd = (np.asarray(np.broadcast_to(z, (len(np.atleast_1d(ts)),)), "f8")[:, None] for z in (ys, ye, ts, te, off, wd)); y = ys + (ye - ys) * s ** py; a = D(ts + (te - ts) * s ** pt); o = off + puff * np.sin(np.pi * np.clip(s, 0, 1)) ** .8; P = hd.at(np.maximum(y, yn + .055), a, o); P[..., 1] = y; n = UN(np.stack([np.sin(a), np.full_like(a, .35) * SM(ey, top, y), -np.cos(a)], -1)); W = wd * (1 - taper * s ** 2) * np.ones_like(s); v, nn, u, ix = tress(P, n, W); b = sum(map(len, V)); V.append(v); N.append(nn); U.append(u); I.append(ix + b); return P
    # артқа таралған шаш: төбеден желкедегі түйінге
    yt, tt = yn + .046, 152.; m = 62; ts = np.linspace(22, 338, m) + r.uniform(-3, 3, m); lay(top - r.uniform(.006, .020, m), yt + r.uniform(-.012, .014, m), ts, tt + (ts - 180) * .10 + r.uniform(-4, 4, m), r.uniform(.003, .010, m), .036, py=1.15, pt=1.55, puff=.007, taper=.45)
    m = 26; e = np.where(np.arange(m) % 2, 1, -1); ts = np.where(e > 0, r.uniform(58, 84, m), 360 - r.uniform(58, 84, m)); lay(ey + r.uniform(.030, .085, m), yt + r.uniform(-.016, .012, m), ts, tt + (ts - 180) * .08, r.uniform(.004, .011, m), .030, py=1.3, pt=1.1, puff=.008, taper=.4)
    # маңдай шашы: жолы сол жақта, көбі оң самайға қарай жатады
    part = -16.; m = 34; f = np.sort(r.uniform(0, 1, m)); lay(top - .010 - .022 * f + r.uniform(-.004, .004, m), ey + .034 - .092 * f ** 1.5 + r.uniform(-.008, .008, m), part + 34 * f + r.uniform(-4, 4, m), part + 30 + 62 * f ** .9 + r.uniform(-5, 5, m), .004 + .008 * r.uniform(0, 1, m), .030, py=1.15, pt=1.0, puff=.016, taper=.55)
    m = 20; f = np.sort(r.uniform(0, 1, m)); lay(top - .012 - .020 * f, ey + .026 - .085 * f ** 1.3 + r.uniform(-.008, .008, m), part - 26 * f, part - 26 - 54 * f ** .9 + r.uniform(-4, 4, m), .003 + .006 * r.uniform(0, 1, m), .028, py=1.15, pt=1.0, puff=.008, taper=.55)
    for e in (1, -1): m = 9; lay(ey + r.uniform(.02, .06, m), yn + r.uniform(.055, .085, m) - (.012 if e > 0 else 0), e * r.uniform(66, 86, m), e * r.uniform(58, 78, m), r.uniform(.006, .013, m), .021, py=1., puff=.006, taper=.6)          # бетінің екі жағындағы ұзын тұтам
    bi = np.zeros((sum(map(len, V)), 4), "i4"); bi[:, 0] = NI["head"]; ww = np.zeros((len(bi), 4), "f4"); ww[:, 0] = 1; o = [["fringe", np.concatenate(V), np.concatenate(N), np.concatenate(U), None, np.concatenate(I), bi, ww]]
    # құйрығы: желкеден мойнын айналып, кеудесіне түседі
    T0 = hd.at(yt, D(tt), .012); st = next(x for x in pl if x[0] == "steel"); ap = np.concatenate([st[1], sk[1][w[:, NI["neck"]] > .3]]).astype("f8"); an = np.concatenate([st[2], sk[2][w[:, NI["neck"]] > .3]]); tr = cKDTree(ap); C = np.array([T0, T0 + [.026, -.012, .002], [.098, yn + .040, .012], [.112, yn + .016, -.040], [.108, yn - .030, -.085], [.098, yn - .110, -.125], [.090, yn - .210, -.135], [.084, yn - .310, -.125], [.074, yn - .400, -.115]]); L = lambda c: np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]); l = L(C); k = 30; c = PchipInterpolator(l, C)(np.linspace(0, l[-1], k)); R = np.interp(np.linspace(0, 1, k), [0, .10, .26, .34, .42, .58, .82, 1], [.0115, .0140, .0135, .0085, .0165, .0205, .0145, .0025])
    for it in range(12):
        d, j = tr.query(c); e = R * .80 + .004 - ((c - ap[j]) * an[j]).sum(1); g = (e > 0) & (np.arange(k) > 2) & (d < .12); c[g] += an[j][g] * e[g][:, None]
        if it < 10: c[2:-1] = c[2:-1] * .5 + (c[1:-2] + c[3:]) * .25
    t = UN(np.gradient(c, axis=0)); nn = UN(an[tr.query(c)[1]]); nn = UN(np.stack([gaussian_filter1d(nn[:, a], 3) for a in range(3)], 1)); nn = UN(nn - t * (nn * t).sum(1, keepdims=True)); bb = np.cross(t, nn); m = 84; a = r.uniform(0, 2 * np.pi, m); rr = np.sqrt(r.uniform(.30, 1.6, m)); s1 = r.uniform(.62, 1.0, m); s0 = np.where(np.arange(m) % 3 == 0, r.uniform(.15, .45, m), 0); kk = 16; x = s0[:, None] + (s1 - s0)[:, None] * np.linspace(0, 1, kk)[None]; ip = lambda q: np.stack([np.interp(x, np.linspace(0, 1, k), q[:, z]) for z in range(3)], -1); ro = np.interp(x, np.linspace(0, 1, k), R); a_ = a[:, None] + .25 * x + .10 * np.sin(x * 4 + a[:, None] * 3); dr = ip(nn) * np.cos(a_)[..., None] + ip(bb) * np.sin(a_)[..., None]; P = ip(c) + dr * (ro * rr[:, None] * np.array([1.])[:, None])[..., None]; v, n, u, ix = tress(P, UN(dr), np.full((m, kk), .026) * (1 - .35 * np.linspace(0, 1, kk)[None] ** 2) * np.interp(x, [0, .1], [.7, 1]))
    def wt(p, NI=NI): h = SM(yn - .035, yn + .030, p[:, 1]); b = np.zeros((len(p), 4), "i4"); z = np.zeros((len(p), 4), "f4"); b[:, 0], b[:, 1] = NI["head"], NI["chest"]; z[:, 0], z[:, 1] = h, 1 - h; return b, z
    g = o[0]; b, z = wt(v); g[1:] = [np.concatenate([g[1], v]), np.concatenate([g[2], n]), np.concatenate([g[3], u]), None, np.concatenate([g[5], ix + len(g[1])]), np.concatenate([g[6], b]), np.concatenate([g[7], z])]
    th = np.linspace(0, 2 * np.pi, 11); dr = nn[:, None] * np.cos(th)[None, :, None] + bb[:, None] * np.sin(th)[None, :, None]; Rk = (R * .50 * np.interp(np.linspace(0, 1, k), [0, .9, 1], [1, 1, .3]))[:, None, None]; v = (c[:, None] + dr * Rk).reshape(-1, 3); n = dr.reshape(-1, 3); o.append(["tail", v, n, np.stack(np.broadcast_arrays(th[None] / np.pi, np.linspace(0, 2.2, k)[:, None]), -1).reshape(-1, 2), None, wind(v, n, grid(11, k)), *wt(v)])
    sm = Smith(NI); wq = lambda p: (lambda h: dict(head=h, chest=1 - h))(SM(yn - .035, yn + .030, p[:, 1])); e = np.cos(th[:-1])[:, None], np.sin(th[:-1])[:, None]
    for j, m, z, f in ((1, "collar", (-.006, 0, .006), 1.12), (int(round(.34 * (k - 1))), "glove", (-.009, -.003, .003, .009), 1.55), (int(round(.34 * (k - 1))), "brass", (-.0135, .0135), 1.62)): [sm.cord(m, c[j] + t[j] * q + (nn[j] * e[0] + bb[j] * e[1]) * (R[j] * f), nn[j] * e[0] + bb[j] * e[1], .0036 if m != "brass" else .0022, wq, True) for q in z]          # байлауы: желкесінде және кеудесінде
    return o, sm.out()
def join(S, new):
    """Бір материалды бөліктер бір бетке қосылады"""
    for g in new:
        i = next((q for q in S if q[0] == g[0]), None)
        if i is None: S.append(g); continue
        b = len(i[1]); i[1:] = [np.concatenate([i[j], g[j] + b if j == 5 else g[j]]) if i[j] is not None else None for j in range(1, 8)]
def gloves(S, NI):
    """Қолдың терісін қолғапқа айналдырады"""
    q = next(x for x in S if x[0] == "skin"); w = np.zeros((len(q[1]), len(NI)), "f4"); np.put_along_axis(w, q[6], q[7], 1); h = w[:, [NI["handL"], NI["handR"]]].sum(1) > .25; i = np.asarray(q[5]).reshape(-1, 3); g = h[i].all(1); use, inv = np.unique(i[g], return_inverse=True); fore = w[:, [NI["foreL"], NI["foreR"]]].sum(1) > .3
    q[5] = i[~(h | fore)[i].all(1)]; c = np.tile([0, 1, 1, 1], (len(use), 1)).astype("f4"); return ["glove", q[1][use] + q[2][use] * .0021, q[2][use], q[3][use] * 1.2, c, inv.reshape(-1, 3), q[6][use], q[7][use]]
def pictures(OUT):
    """Болаттың дағы мен сызаты, былғарының әжімі, етектің матасы мен оюы"""
    from PIL import Image; r = np.random.default_rng(11); n = 512
    def noise(o): z = np.zeros((n, n)); [z.__iadd__(cv2.resize(np.pad(r.normal(size=(k, k)), ((0, 1), (0, 1)), "wrap"), (n + n // k, n + n // k), interpolation=cv2.INTER_CUBIC)[:n, :n] * a) for k, a in o]; return z / z.std()
    g = noise([(4, 1.), (9, .8), (22, .5), (60, .3)]); sc = np.zeros((n, n), "f4")
    for _ in range(230): x, y = r.uniform(0, n, 2); a = r.normal(.3, .7); l = r.uniform(10, 70); cv2.line(sc, (int(x), int(y)), (int(x + np.cos(a) * l), int(y + np.sin(a) * l)), float(r.uniform(.3, 1)), 1, cv2.LINE_AA)
    save = lambda a, f: Image.fromarray((np.clip(a, 0, 1) * 255).astype("u1")).save(OUT / f"{f}.webp", quality=92, method=6); save(np.stack([.5 + g * .16, sc, .5 + noise([(30, 1.), (80, 1.), (160, .7)]) * .16], -1), "sauyt")          # R: дақ, G: сызат, B: ұсақ түйір
    h = noise([(12, .5), (40, 1.), (90, 1.), (200, .7)]); f = np.abs(noise([(16, 1.), (38, .6)])); f = np.exp(-(f / .10) ** 2); L = np.exp(h * .16 - f * .35 + noise([(5, 1.), (11, .6)]) * .16); save((np.array([.150, .072, .038])[None, None] * L[..., None]) ** (1 / 2.2), "bylgary"); H = cv2.GaussianBlur((h * .25 - f * 1.6).astype("f4"), (0, 0), 1.); gx, gy = cv2.Sobel(H, cv2.CV_32F, 1, 0) * .22, cv2.Sobel(H, cv2.CV_32F, 0, 1) * .22; N = np.stack([-gx, gy, np.ones_like(H)], -1); save(N / np.linalg.norm(N, axis=-1, keepdims=True) * .5 + .5, "bylgary_n")
    # етек: u бойымен қайталанады, v төменге қарай; етегінде көк жолақ пен қар өрнегі
    m = 1024; y, x = np.mgrid[0:m, 0:m] / m; tw = np.sin((x * 170 + y * 170) * 2 * np.pi) * .5 + np.sin(x * 340 * 2 * np.pi) * .25; z = cv2.resize(noise([(6, 1.), (14, .7), (40, .4)]).astype("f4"), (m, m)); L = np.exp(tw * .07 + z * .05); W = np.array([.60, .625, .65]); K = np.array([.060, .120, .215]); band = (y > .855) & (y < .955); a = (x * 12) % 1 - .5; b = (y - .905) / .10 * 1.2; rr = np.hypot(a, b); an = np.arctan2(b, a); star = (rr < .42) & (np.abs(np.sin(an * 3)) * rr < .045) | (np.abs(rr - .23) < .03) & (np.abs(np.sin(an * 3)) < .75); line = (np.abs(y - .862) < .0035) | (np.abs(y - .948) < .0035); col = np.where((band & ~(star | line))[..., None], K, W) * L[..., None] * (1 - .35 * SM(.965, 1.0, y) * (np.sin(x * 90 * 2 * np.pi) > 0))[..., None]; save(col ** (1 / 2.2), "etek"); H = cv2.GaussianBlur((tw * .5 + (band & (star | line)) * 1.2).astype("f4"), (0, 0), .8); gx, gy = cv2.Sobel(H, cv2.CV_32F, 1, 0) * .16, cv2.Sobel(H, cv2.CV_32F, 0, 1) * .16; N = np.stack([-gx, gy, np.ones_like(H)], -1); save(N / np.linalg.norm(N, axis=-1, keepdims=True) * .5 + .5, "etek_n")
MATS = dict(steel=dict(t="sauyt", k="plate", r=.33, c=[.27, .355, .47], m=.62), lacquer=dict(t="sauyt", k="plate", r=.27, c=[.26, .014, .012], m=0.), brass=dict(t="sauyt", k="plate", r=.30, c=[.60, .38, .12], m=.7), glove=dict(t="bylgary", k="cloth", r=.62, n=1), kilt=dict(t="etek", k="cloth", r=.92, n=1), collar=dict(t="etek", k="cloth", r=.95, c=[.045, .055, .075]))
