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
    def on(s, P, n, at, xy):
        """Беттің үстіндегі нүктелер. at: (қатар, баған) ортасы, xy: [k,2] метрмен (x баған бойымен, y қатар бойымен)"""
        i, j = int(round(at[0])), int(round(at[1])); i, j = np.clip(i, 1, len(P) - 2), np.clip(j, 1, P.shape[1] - 2); lu = np.linalg.norm(P[i, j + 1] - P[i, j - 1]) / 2; lv = np.linalg.norm(P[i + 1, j] - P[i - 1, j]) / 2
        c = np.stack([np.clip(at[0] + xy[:, 1] / lv, .15, len(P) - 1.15), np.clip(at[1] + xy[:, 0] / lu, .15, P.shape[1] - 1.15)]); g = lambda q: np.stack([map_coordinates(q[..., a], c, order=1) for a in range(3)], -1); return g(P), UN(g(n))
    def trace(s, mat, P, n, at, xy, rad, w, lift=.0004, sides=5):
        """Беттің үстіне сызық салу"""
        p, nn = s.on(P, n, at, xy); p = p + nn * lift; s.cord(mat, p, nn, rad, w, sides=sides); return p, nn
    def oiu(s, mat, P, n, at, k, w, up=1.):
        """Ою: ортасында сабақ, екі жағында шиыршық пен жапырақ. k: биіктігінің жартысы, метр"""
        def curl(x, y, a, R, h, turns=1.35, r0=.0021):          # шиыршық: (x, y) нүктесінен басталып, ішіне қарай оралады
            th = np.linspace(0, turns * 2 * np.pi, 30); q = R * np.exp(-.235 * th); c = np.array([x, y]) - R * np.array([np.cos(a), np.sin(a)]); return c + np.stack([q * np.cos(a + h * th), q * np.sin(a + h * th)], 1), np.linspace(r0, .0009, 30)
        L = []; t = np.linspace(0, 1, 9); L.append((np.stack([t * 0, (-1 + 2 * t) * k], 1), np.interp(t, [0, .5, 1], [.0010, .0022, .0008])))
        for e in (-1, 1):
            for y, R, a, h in ((-.55 * k, .46 * k, 180, -1), (.20 * k, .30 * k, 180, -1)): c, q = curl(0, y, D(a), R, h * 1.); c = c * A(e, 1); L.append((c, q)); s_ = c[-1]; p, m = s.trace(mat, P, n, at, np.stack([s_, s_ + 1e-4]) * A(1, up), .0007, w); s.stud(mat, p[:1], m[:1], .0026, w, sides=6)
            x = np.linspace(0, 1, 8); L.append((np.stack([e * k * (.02 + .80 * x), k * (-.60 - .42 * np.sin(x * 2.2))], 1), np.interp(x, [0, .4, 1], [.0012, .0024, .0006])))          # төменгі жапырақ
            L.append((np.stack([e * k * (.02 + .30 * np.sin(x * 1.6)), k * (.42 + .52 * x)], 1), np.interp(x, [0, .4, 1], [.0010, .0020, .0006])))
        for c, q in L: s.trace(mat, P, n, at, c * A(1, up), q, w)
    def gem(s, mat, c, o, up, h, b, d, w):
        """Қырланған тас: ромб, ортасы жалпақ"""
        x = UN(np.cross(up, o)); K = [(0, h), (b, .15 * h), (b * .72, -.45 * h), (0, -h), (-b * .72, -.45 * h), (-b, .15 * h)]; a = [c + x * p + up * q for p, q in K]; t = [c + x * p * .52 + up * q * .52 + o * d for p, q in K]; F = [(a[i], a[(i + 1) % 6], t[(i + 1) % 6], t[i]) for i in range(6)]; T = [q for A_, B_, C_, D_ in F for q in ((A_, B_, C_), (A_, C_, D_))] + [(t[0], t[i], t[i + 1]) for i in range(1, 5)]
        V = np.array(T).reshape(-1, 3); n = np.repeat(UN(np.cross(V[1::3] - V[::3], V[2::3] - V[::3])), 3, 0); n *= np.where((n * o).sum(-1, keepdims=True) < -.02, -1, 1); s.put(mat, V, n, V[:, :2], np.tile([0., 1, 1, 1], (len(V), 1)), np.arange(len(V)).reshape(-1, 3), w)
    def out(s): return [[k, *(np.concatenate([q[j] for q in v]) if j != 4 else np.concatenate([q[4] + b for q, b in zip(v, np.cumsum([0] + [len(q[0]) for q in v[:-1]]))]) for j in range(7))] for k, v in s.o.items()]
def clear(P, tree, bp, bn, need, keep=0, it=6):
    """Бетті денеден need метр шығарып, арасын тегістейді"""
    for k in range(it):
        d, i = tree.query(P); e = need - ((P - bp[i]) * bn[i]).sum(-1); m = (e > 0) & (d < .10); P = P.copy(); P[m] += bn[i][m] * e[m][:, None]
        if k < it - 1: Q = P.copy(); Q[1:-1, 1:-1] = P[1:-1, 1:-1] * .5 + (P[:-2, 1:-1] + P[2:, 1:-1] + P[1:-1, :-2] + P[1:-1, 2:]) * .125; P = Q
    return P
GORGET = False          # болат алқа: иесінің суретінде жоқ, мойны ашық тұрады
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
    def wide(y, t):          # жамбастан төмен киім ішке тартылмай, тік түседі
        y, t = np.broadcast_arrays(np.asarray(y, "f8"), np.asarray(t, "f8")); m = np.max([torso.r(y + (hy + .04 - y) * k, t) for k in np.linspace(0, 1, 9)], 0); return np.maximum(0, m * (1 - .10 * np.clip(hy + .04 - y, 0, 1)) - torso.r(y, t))
    # ---- кеуде мен арқа тақтасы: бір бүтін дөңес бет, ортасында қыры бар
    y0 = hy + .082
    q_ = bp[(np.abs(np.abs(bp[:, 0]) - .075) < .025) & (bp[:, 1] > hy + .20) & (bp[:, 1] < ya) & (limb < .2)]; yb = q_[np.argsort(q_[:, 2])[:40], 1].mean()          # кеуденің ең шығыңқы биіктігі
    def bust(y, t):          # әйел пішіні: екі жұмсақ дөңес ортасында қосылады, асты дөңгелек, үсті жайлап көтеріледі
        d = y - yb; e = np.where(d < 0, np.exp(-(d / .058) ** 2), np.exp(-(d / .090) ** 2)); a = np.abs(t); h = np.exp(-((a - .50) / .34) ** 2); h = np.maximum(h, .50 * np.exp(-(t / .5) ** 4)); return .027 * e * gaussian_filter1d(h, 1.5, axis=1, mode="nearest") - .015 * np.exp(-((d + .102) / .036) ** 2) * np.exp(-(t / 1.0) ** 4)
    for back in (0, 1):
        u, v = np.meshgrid(np.linspace(-1, 1, 53), np.linspace(0, 1, 30)); yt = yn - .030 + .030 * np.abs(u) ** 1.7 if back else yn - .026 + .016 * np.abs(u) ** 2 - .042 * np.clip(1 - np.abs(u) / .42, 0, 1) ** 1.15;          # алдының жағасы үшбұрыш ойық
        y = y0 + (yt - y0) * v; k = SM(ya - .10, ya + .025, y); r = torso.r(y, back * np.pi); tm = 1.47 * (1 - k) + np.arcsin(np.clip(.118 / np.maximum(r, .119), 0, 1)) * k; t = u * tm
        off = .013 + .013 * SM(.09, 0, v) + (0 if back else .0060 * np.exp(-(t / .11) ** 2) * SM(0, .2, v) * SM(.60, .35, v) + bust(y, t)); P = torso.at(y, t + back * np.pi, off); P = P + gaussian_filter(clear(P, tree, bp, bn, .008, it=4) - P, (1.5, 2.5, 0), mode="nearest") * A(1, .2, 1); w = lambda p: (lambda h: dict(spine=h * .6, hips=h * .0, chest=1 - h * .6))(SM(y0 + .10, y0 - .02, p[:, 1])); n = s.sheet("steel", P[::-1], (0, y0 + .2, 0), w, thick=.004, rim=.0026, rimmat="brass"); n = n[::-1]
        if not back:
            U_ = np.linspace(4, 48, 41); vt = lambda x: .455 - .10 * (np.abs(x - 26) / 22) ** 1.6 + .150 * np.exp(-((x - 26) / 3.2) ** 2); v_ = np.linspace(.035, 1, 14)[:, None] * vt(U_)[None] * 29; c_ = np.stack([v_, np.broadcast_to(U_, v_.shape)]); g_ = lambda q: np.stack([map_coordinates(q[..., a], c_, order=1) for a in range(3)], -1); Pp = g_(P) + UN(g_(n)) * .0048; np_ = s.sheet("steel", Pp[::-1], (0, y0 + .2, 0), w, thick=.0045, rim=.0024, rimmat="brass")[::-1]          # белдегі екінші тақта: ортасы үшкір
            for e in (-1, 1):
                for a, b, h in ((4.4, 9.0, .80), (7.4, 13.2, .82), (10.4, 17.4, .82)): x = np.linspace(0, 1, 16); c = np.stack([h * 13 * x + .4, 20 + e * (a + (b - a) * x ** 1.7)]); q = np.stack([map_coordinates(Pp[..., k], c, order=1) for k in range(3)], -1); m = np.stack([map_coordinates(np_[..., k], c, order=1) for k in range(3)], -1); s.cord("steel", q, UN(m), np.interp(x, [0, .5, 1], [.0034, .0030, .0010]), w, sides=6, c=(.5, 1, 1, 1))          # желпуіш қырлар
            s.oiu("brass", Pp, np_, (6.0, 20), .042, w)
            c = P[-1, 26]; o = UN(-Z + Y * .30); up_ = UN(Y + Z * .30); c = c + o * .004 - up_ * .004; s.gem("muz", c, o, up_, .0185, .0105, .0075, w); hd = [(0, 1), (.62, .20), (.46, -.50), (0, -1.12), (-.46, -.50), (-.62, .20)]; s.cord("brass", np.array([c + X * p * .0195 + up_ * q * .0205 for p, q in hd]), np.tile(o, (6, 1)), .0020, w, True)
            for e in (-1, 1):          # тасты ұстап тұрған екі жапырақ
                for L_, a, z in ((.040, 48, .0032), (.030, 18, .0028), (.024, -30, .0022)): x = np.linspace(0, 1, 9); y_ = np.sin(x * 1.9) * .22; dr = X * e * np.cos(D(a)) + up_ * np.sin(D(a)); pr = -X * e * np.sin(D(a)) + up_ * np.cos(D(a)); s.cord("brass", c + X * e * .010 + (dr * x[:, None] + pr * y_[:, None]) * L_ - o * (.004 * x[:, None]), np.tile(o, (9, 1)), np.interp(x, [0, .35, 1], [.0014, z, .0005]), w, sides=6)
        rv = [(3, j) for j in (3, 15, 37, 49)] + [(i, j) for i in (11, 17) for j in (2, 50)]; s.stud("brass", [P[i, j] + n[i, j] * .0004 for i, j in rv], [n[i, j] for i, j in rv], .0042, w)
    for e in (-1, 1):          # бүйіріндегі қайыстар
        for yy in (y0 + .055, y0 + .125): u, v = np.meshgrid(np.linspace(1.18, np.pi - 1.18, 11), np.linspace(-1, 1, 3)); P = torso.at(yy + v * .010, e * u, .0185); s.sheet("glove", P, (0, yy, 0), one("chest"), thick=.002, rim=0); s.stud("brass", [P[1, 2], P[1, 8]], [e * X, e * X], .005, one("chest"))
    for e in (-1, 1):          # қолтықтағы дөңгелек қалқанша: алты сәулелі қар жұлдызы
        c = torso.at(ya - .040, e * .90, .040); o = UN(A(e * .50, .10, -1.)); x = UN(np.cross(Y, o)); y_ = np.cross(o, x); th = np.linspace(0, 2 * np.pi, 33); v = np.linspace(0, 1, 7)[:, None]; R_ = .036; cs = one("chest"); P = c + (x * np.cos(th)[:, None] + y_ * np.sin(th)[:, None])[None] * (R_ * np.linspace(.02, 1, 7))[:, None, None] + o * (.009 * (1 - v ** 2) + .004 * SM(.62, .74, v) * SM(.98, .84, v))[..., None]; s.sheet("steel", P, c - o * .05, cs, thick=.004, rim=.0030, rimmat="brass", ring=True, hid=True)
        for i in range(6): q = x * np.cos(i * np.pi / 3 + np.pi / 6) + y_ * np.sin(i * np.pi / 3 + np.pi / 6); l = np.linspace(0, .0215, 5)[:, None]; s.cord("brass", c + q * l + o * (.0098 - .0045 * (l / .0215) ** 2), np.tile(o, (5, 1)), .0015, cs, sides=5); [s.cord("brass", c + q * .0125 + (q * .5 + np.cross(q, o) * z) * np.linspace(0, .0085, 3)[:, None] + o * .0082, np.tile(o, (3, 1)), .0011, cs, sides=5) for z in (-.8, .8)]
        s.stud("brass", [c + o * .0092], [o], .0050, cs); a = np.stack([torso.at(ya + .052, e * .62, .010), torso.at(ya + .010, e * .80, .026), c + y_ * .020 - o * .004]); b = np.stack([c - y_ * .030 - o * .003, c - y_ * .062 - o * .010 + x * .002, c - y_ * .088 - o * .016 + x * .004])          # былғары баулары
        for k in (a, b): t = np.linspace(0, 1, 9); k = PchipInterpolator([0, .5, 1], k)(t); s.sheet("glove", k[:, None] + (x * .0085)[None, None] * np.array([-1, 0, 1])[None, :, None], k.mean(0) - o * .05, cs, thick=.0025, rim=.0010)
        s.stud("brass", [b[2] + o * .001 + y_ * .004], [o], .0030, cs)
    # ---- мойын: қара жаға, үстінен болат алқа
    neck = Girth(bp[(limb < .1) & (b_("neck", "chest", "head") > .5)], (0, 0, J("neck")[2] - .012), Y, -Z, X, yn - .02, yn + .075, win=.012, soft=1.5); u = np.linspace(-np.pi, np.pi, 41); nk = lambda p: (lambda k: dict(chest=1 - k, neck=k))(SM(yn, yn + .06, p[:, 1]) * .7)
    v = np.linspace(0, 1, 8)[:, None]; P = neck.at(yn - .015 + v * .050 - .017 * np.cos(u)[None] * v, u[None], .0035 + .002 * np.sin(v * np.pi)); s.sheet("collar", P, (0, yn, neck.a[2]), nk, thick=.003, rim=.0028, ring=True, uvs=4)          # алды төмен: еңкейсе, иегін жаппайды
    if GORGET:
        v = np.linspace(0, 1, 10)[:, None]; g = SM(.15, 1, v); r = (neck.r(yn + .03, u)[None] + .011) * (1 - g) + g / np.sqrt((np.cos(u) / .100) ** 2 + (np.sin(u) / .122) ** 2)[None]; yy = yn + .036 - .004 * np.cos(u)[None] - v * .070 - g * (.026 * np.maximum(np.cos(u), 0) - .012 * np.sin(u) ** 2)[None]; P = neck.a + np.stack([np.sin(u)[None] * r, yy, -np.cos(u)[None] * r], -1); Q = P.copy(); Q[1:] = clear(P, tree, bp, bn, .007, it=1)[1:]; Q[-3:] = clear(Q[-3:], tree, bp, bn, .020, it=1); P[:, :-1] += gaussian_filter1d((Q - P)[:, :-1], 1.6, axis=1, mode="wrap"); P[:, -1] = P[:, 0]; s.sheet("steel", P, (0, yn, neck.a[2]), nk, rim=.0032, ring=True)
    # ---- иық: күмбез бен үш тақта
    for e, q in ((1, "L"), (-1, "R")):
        M = A(e, 1, 1); a, d = J("arm" + q) * M, UN((J("arm" + q, "b") - J("arm" + q)) * M); T_ = [0, .30, .55, 1.]; C = PchipInterpolator(T_, np.array([A(.108, a[1] + .012, a[2] + .004), A(a[0] - .012, a[1] + .004, a[2]), a + d * .015, a + d * .128])); nd = PchipInterpolator(T_, np.array([A(-.10, 1, 0), A(.30, .95, 0), A(.72, .68, 0), A(-d[1], d[0], 0)])); arm = Girth(bp[b_("arm" + q) > .5] * M, a, d, UN(np.cross(d, Z) * np.sign(np.cross(d, Z)[0])), Z, .02, .20, soft=2); h1 = float(arm.r(.13, 0.)) + .013; w1 = float(arm.r(.13, np.pi / 2)) + .013; H = PchipInterpolator(T_, [.052, .067, .070, h1]); Wd = PchipInterpolator(T_, [.052, .073, .078, w1]); F = PchipInterpolator(T_, D([52, 86, 98, 100]))
        def f(t, u, o, M=M, C=C, nd=nd, H=H, Wd=Wd, F=F): t, u, o = np.broadcast_arrays(t, u, o); ph = u * F(t); return (C(t) + UN(nd(t)) * ((H(t) + o) * np.cos(ph))[..., None] + Z * ((Wd(t) + o) * np.sin(ph))[..., None]) * M
        def w(p, a=a, q=q, M=M, d=d): x = (p * M - a); k = SM(-.055, .10, x[:, 0] * .75 - x[:, 1] * .55); return {"chest": 1 - k * .92, "arm" + q: k * .92}
        o = s.lames("steel", f, [0, .56, .72, .87, 1.0], 29, w, lap=.035, step=.0022, flare=.0045, mid=a * M, nv=9, rim=.0022, rimmat="brass")
        [s.oiu("brass", *o[0], (4.9, c), .030, w, -1.) for c in (7.5, 20.5)]
        for P, n in o[1:]: s.trace("brass", P, n, (5.4, 14), np.stack([np.linspace(-.070, .070, 17), np.zeros(17)], 1), .0009, w)
        for i, (P, n) in enumerate(o): c = [(-3, j) for j in (3, 14, 25)] if i else [(-3, j) for j in (2, 9, 19, 26)]; s.stud("brass", [P[y, x] for y, x in c], [n[y, x] for y, x in c], .0036, w)
        # ---- қолғап: былғары қоныш, білегінде болат тақта
        b, d = J("fore" + q, "b") * M, UN((J("fore" + q) - J("fore" + q, "b")) * M); o_ = UN(X - d * d[0]); fore = Girth(bp[(b_("fore" + q, "hand" + q) > .6) & (part["tunic"] is not None)] * M, b, d, o_, UN(np.cross(d, o_)), -.03, .17, soft=2); wf = lambda p, b=b, d=d, M=M, q=q: (lambda k: {"fore" + q: k, "hand" + q: 1 - k})(SM(-.035, .015, (p * M - b) @ d)); u = np.linspace(-np.pi, np.pi, 29)[None]; v = np.linspace(0, 1, 13)[:, None]; P = fore.at(-.030 + .165 * v, u, .0045 + .003 * SM(.1, .3, v) + .016 * v ** 2.2) * M; s.sheet("glove", P, (b + d * .06) * M, wf, thick=.003, rim=.0030, ring=True, uvs=1.)
        for x in (.012, .030): P = fore.at(x + np.array([[-1], [0], [1]]) * .005, u, .0098) * M; s.sheet("glove", P, (b + d * x) * M, wf, thick=.002, rim=0, ring=True)
        u2 = np.linspace(-1, 1, 15)[None]; P = fore.at(.040 + .092 * v, u2 * (.85 + .35 * v), .0105 + .015 * v ** 2.2 + .003 * np.exp(-(u2 / .18) ** 2)) * M; n = s.sheet("steel", P, (b + d * .08) * M, wf, thick=.0025, rim=.0022); s.stud("brass", [P[1, 7], P[-2, 2], P[-2, 12]], [n[1, 7], n[-2, 2], n[-2, 12]], .0032, wf)
        # ---- шынтақ қалқаны: артқа қараған күмбез, сыртында жапырақ
        E = J("fore" + q) * M; d = UN(J("fore" + q, "b") * M - E); fr = UN(Z - d * d[2]); sd = np.cross(d, fr); sd *= np.sign(sd[0]); el = Girth(bp[b_("arm" + q, "fore" + q) > .6] * M, E, d, fr, sd, -.09, .09, soft=2); we = lambda p, q=q: {"arm" + q: np.full(len(p), .5), "fore" + q: np.full(len(p), .5)}; ps, ph = np.meshgrid(np.linspace(-1, 1, 15), np.linspace(-1, 1, 25), indexing="ij"); tt = ph * 1.30 * (1 - np.abs(ps) ** 2.4 * .34) + .25; R0, R1 = float(el.r(0., 0.)) + .012, float(el.r(0., np.pi / 2)) + .010; rr = 1 / np.sqrt((np.cos(tt) / R0) ** 2 + (np.sin(tt) / R1) ** 2); k = np.cos(ps * .80); P = E + fr * (np.cos(tt) * rr * k + .010 * np.exp(-(((ph + .19) / .20) ** 2 + (ps / .40) ** 2)))[..., None] + sd * (np.sin(tt) * rr * k)[..., None] + d * (ps * .050)[..., None]; P = P * M; n = s.sheet("steel", P, E * M, we, thick=.003, rim=.0024, rimmat="brass")
        c = E + sd * (R1 + .001); u_, v_ = np.meshgrid(np.linspace(0, 2 * np.pi, 25), np.linspace(1, 0, 6)); rad = .030 * (1 + .26 * np.cos(u_ * 2) * v_) * v_; P = (c + fr * (np.cos(u_) * rad + .006)[..., None] + d * (np.sin(u_) * rad)[..., None] + sd * (.009 * (1 - v_ ** 2) + .003 * np.cos(u_ * 5) * v_ * (1 - v_) * 2)[..., None]) * M; s.sheet("steel", P[::-1], (c - sd * .05) * M, we, thick=.0025, rim=.0020, rimmat="brass", ring=True, hid=True); s.stud("brass", [P[-1, 0]], [sd * M], .0050, we)
        # ---- тізе, балтыр, табан
        k_, an = J("shin" + q) * M, J("shin" + q, "b") * M; leg = bp[b_("thigh" + q, "shin" + q, "foot" + q) > .6] * M; d = UN(an - k_); fr = UN(-Z - d * (-Z @ d)); L = np.linalg.norm(an - k_); shin = Girth(leg, k_, d, fr, UN(np.cross(d, fr)) * np.sign(np.cross(d, fr)[0]), -.13, L + .02, soft=2); ws, wt = one("shin" + q), one("thigh" + q); wk = lambda p, q=q: {"thigh" + q: np.full(len(p), .5), "shin" + q: np.full(len(p), .5)}
        v = np.linspace(0, 1, 24)[:, None]; u = np.linspace(-1, 1, 31)[None]; t = u * (1.95 + .20 * np.sin(v * np.pi)); P = shin.at(.072 + (L - .100) * v - .020 * np.cos(t) * (1 - v) ** 6, t, .0065 + .0065 * np.exp(-(t / .13) ** 2) * SM(1.02, .8, v) + .007 * SM(.88, 1, v)) * M; n = s.sheet("steel", P, (k_ + d * L * .5) * M, ws, thick=.0035, rim=.0025)
        s.stud("brass", [P[i, j] for i in (5, 17) for j in (2, 28)], [n[i, j] for i in (5, 17) for j in (2, 28)], .0042, ws)
        for x in (.12, .27): t = np.linspace(1.9, 2 * np.pi - 1.9, 13)[None]; P = shin.at(x + np.array([[-1], [0], [1]]) * .009, t, .006) * M; s.sheet("glove", P, (k_ + d * x) * M, ws, thick=.002, rim=0)
        for x0, x1, o, w in ((-.095, -.040, .006, wt), (.040, .092, .010, ws)): v = np.linspace(0, 1, 7)[:, None]; t = u * 1.45; P = shin.at(x0 + (x1 - x0) * v, t, o + .004 * np.exp(-(t / .2) ** 2) + .004 * (1 - v if x0 < 0 else v) ** 2) * M; s.sheet("steel", P, (k_ + d * x0) * M, w, thick=.003, rim=.0026, ao=np.broadcast_to(1 - .55 * SM(.45, 1, v if x0 < 0 else 1 - v), (7, 31)))
        R = float(shin.r(0., 0.)) + .0170; Rw = float(shin.r(0., np.pi / 2)) + .013; ps, ph = np.meshgrid(np.linspace(-1, 1, 17), np.linspace(-1, 1, 27), indexing="ij"); sq = np.abs(ps) ** 2.4 * .30; tt = ph * 1.42 * (1 - sq); kk = ps * .92; rr = 1 / np.sqrt((np.cos(tt) / R) ** 2 + (np.sin(tt) / Rw) ** 2); P = k_ + fr * (np.cos(tt) * rr * np.cos(kk * .62) + .007 * np.exp(-(tt / .22) ** 2) * (1 - ps ** 2))[..., None] + shin.w * (np.sin(tt) * rr * np.cos(kk * .5))[..., None] - d * (ps * .057)[..., None]; P = P * M; n = s.sheet("steel", P, k_ * M, wk, thick=.0035, rim=.0026, rimmat="brass")
        c = k_ + shin.w * (Rw + .001); u_, v_ = np.meshgrid(np.linspace(0, 2 * np.pi, 25), np.linspace(1, 0, 6)); rad = .034 * (1 + .22 * np.cos(u_ * 2) * v_) * v_; P = (c + fr * (np.cos(u_) * rad - .010)[..., None] - d * (np.sin(u_) * rad * 1.08)[..., None] + shin.w * (.011 * (1 - v_ ** 2) + .003 * np.cos(u_ * 5) * v_ * (1 - v_) * 2)[..., None]) * M; s.sheet("steel", P[::-1], (c - shin.w * .05) * M, wk, thick=.0025, rim=.0024, ring=True, hid=True); s.stud("brass", [P[-1, 0]], [shin.w * M], .0055, wk)          # тізенің сыртындағы қалқанша
        fp = bp[b_("foot" + q) > .6] * M; fx = fp[:, 0].mean(); toe = fp[:, 2].min(); foot = Girth(fp, (fx, .030, 0), -Z, Y, X, -.02, -toe + .004, win=.012, soft=1.5); s.lames("steel", lambda t, u, o, foot=foot, M=M: foot.at(t, u * 1.36, .0062 + o + .0035 * np.exp(-(u / .16) ** 2)) * M, [.004, .040, .070, .098, .124, -toe - .010], 19, one("foot" + q), lap=.010, step=.0008, flare=.0030, mid=(A(fx, .02, -.08)) * M, nv=6, rim=.0020)
        # ---- қызыл тақталар: белбеуден санға қарай
        yb = hy + .030; o = s.lames("lacquer", lambda t, u, o, e=e: torso.at(yb - t, e * (1.20 + u * (.60 + .12 * t / .3)), wide(yb - t, e * (1.20 + u * (.60 + .12 * t / .3))) + .020 + o + .052 * t + .005 * np.cos(u * 1.57)), [0, .072, .137, .202, .268], 21, lower, lap=.014, step=.0010, flare=.0045, mid=(0, hy - .15, 0), nv=8, rimmat="lacquer", rim=.0030)
        for i, (P, n) in enumerate(o): c = [(-3, j) for j in (2, 10, 18)]; s.stud("brass", [P[y, x] for y, x in c], [n[y, x] for y, x in c], .0042, lower)
    # ---- ақ етек: алды мен арты бөлек
    for back in (0, 1):
        u, v = np.meshgrid(np.linspace(-1, 1, 61), np.linspace(0, 1, 26)); y = hy + .040 - v * (hy + .040 - (ky + (.075 if back else .062) + .012 * u ** 2)); t = u * (1.12 + .22 * v); f = np.cos(u * 15 + .8 * np.sin(v * 3 + back)) + .45 * np.cos(u * 33 + 1.3 + v); yy = np.maximum(y, ky + .03); P = torso.at(yy, t + back * np.pi, wide(yy, t + back * np.pi) + .008 + (.030 - .016 * u ** 2) * v + f * (.0085 - .004 * u ** 2) * SM(.10, .85, v)); P[..., 1] = y; n = UN(np.cross(np.gradient(P, axis=1), np.gradient(P, axis=0))); n *= np.sign((n * (P * A(1, 0, 1))).sum(-1).mean()); a = .62 + .38 * SM(-1.2, .6, f); s.put("kilt", P, n, np.stack([u * 1.5 + .5, v], -1), np.stack([v * 0, a * (.55 + .45 * SM(0, .25, v)), v * 0 + 1, v * 0 + 1], -1), grid(61, 26), lower)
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
    q = next(x for x in S if x[0] == "tunic"); w = np.zeros((len(q[1]), len(NI)), "f4"); np.put_along_axis(w, q[6], q[7], 1); limb = w[:, [NI[k + e] for k in ("arm", "fore", "hand") for e in "LR"]].sum(1); hy, yn = B["hips"]["a"][1], B["neck"]["a"][1]; p = q[1].astype("f8").copy(); k = (.21 * np.exp(-((p[:, 1] - hy - .130) / .080) ** 2) + .07 * SM(hy + .06, hy - .08, p[:, 1]) + .085 * SM(hy + .14, hy + .26, p[:, 1]) * SM(yn + .01, yn - .10, p[:, 1])) * SM(.4, .1, limb); p[:, 0] *= 1 - k; p[:, 2] *= 1 - k * .75; q[1] = p.astype("f4")
    for m, a, b in (("boots", .80, 1.), ("pants", .80, .90)):          # балтыр мен тізе де жіңішке: үстіне тақта киіледі
        q = next(x for x in S if x[0] == m); p = q[1].astype("f8").copy()
        for e in "LR":
            K, F, T = (np.array(B[n]["a"]) for n in ("shin" + e, "foot" + e, "thigh" + e)); c = np.where(p[:, 1:2] < K[1], F + (K - F) * np.clip((p[:, 1:2] - F[1]) / (K[1] - F[1]), 0, 1), K + (T - K) * np.clip((p[:, 1:2] - K[1]) / (T[1] - K[1]), 0, 1)); z = 1 - ((1 - a + (.13 * np.exp(-((p[:, 1] - F[1] - .09) / .075) ** 2) + .03 * (m == "boots"))) * SM(F[1] - .005, F[1] + .05, p[:, 1]) * SM(T[1] - .02, T[1] - .20, p[:, 1]))[:, None]; sd = p[:, 0] * K[0] > 0; p[sd] = (c + (p - c) * np.concatenate([z, z * 0 + 1, z], 1))[sd]
        q[1] = p.astype("f4")
def under(S, B, NI):
    q = next(x for x in S if x[0] == "tunic"); w = np.zeros((len(q[1]), len(NI)), "f4"); np.put_along_axis(w, q[6], q[7], 1); limb = w[:, [NI[k + e] for k in ("arm", "fore", "hand") for e in "LR"]].sum(1); hy, yn = B["hips"]["a"][1], B["neck"]["a"][1]; p = q[1]; hid = (limb < .22) & (p[:, 1] > hy + .115) & (p[:, 1] < yn - .090) & (np.abs(np.arctan2(p[:, 0], -p[:, 2]) % np.pi - np.pi / 2) > .22); i = np.asarray(q[5]).reshape(-1, 3); q[5] = i[~hid[i].all(1)]; q = next(x for x in S if x[0] == "skin"); i = np.asarray(q[5]).reshape(-1, 3); hid = (q[1][:, 1] < yn + .004) & (np.abs(q[1][:, 0]) < .17) & (q[1][:, 1] > hy + .20); q[5] = i[~hid[i].all(1)]
def join(S, new):
    """Бір материалды бөліктер бір бетке қосылады"""
    for g in new:
        i = next((q for q in S if q[0] == g[0]), None)
        if i is None: S.append(g); continue
        b = len(i[1]); i[1:] = [np.concatenate([i[j], g[j] + b if j == 5 else g[j]]) if i[j] is not None else None for j in range(1, 8)]
def gloves(S, NI):
    """Қолдың терісін қолғапқа айналдырады"""
    q = next(x for x in S if x[0] == "skin"); w = np.zeros((len(q[1]), len(NI)), "f4"); np.put_along_axis(w, q[6], q[7], 1); h = w[:, [NI["handL"], NI["handR"]]].sum(1) > .25; i = np.asarray(q[5]).reshape(-1, 3); g = h[i].all(1); use, inv = np.unique(i[g], return_inverse=True); fore = w[:, [NI["foreL"], NI["foreR"]]].sum(1) > .3
    q[5] = i[~(h | fore)[i].all(1)]; c = np.tile([0, 1, 1, 1], (len(use), 1)).astype("f4"); _, one = np.unique(np.round(q[1][use] * 20000).astype(int), axis=0, return_inverse=True); nn = np.zeros((one.max() + 1, 3)); np.add.at(nn, one.reshape(-1), q[2][use]); nn = UN(nn)[one.reshape(-1)].astype("f4")          # суреттің тігісінде қолғап ажырап кетпейді
    return ["glove", q[1][use] + nn * .0021, q[2][use], q[3][use] * 1.2, c, inv.reshape(-1, 3), q[6][use], q[7][use]]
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
MATS = dict(steel=dict(t="sauyt", k="plate", r=.30, c=[.385, .398, .425], m=.68), lacquer=dict(t="sauyt", k="plate", r=.27, c=[.26, .014, .012], m=0.), brass=dict(t="sauyt", k="plate", r=.30, c=[.60, .38, .12], m=.7), muz=dict(t="sauyt", k="plate", r=.08, c=[.16, .52, .92], m=.30), glove=dict(t="bylgary", k="cloth", r=.62, n=1), kilt=dict(t="etek", k="cloth", r=.92, n=1), collar=dict(t="etek", k="cloth", r=.95, c=[.045, .055, .075]))
