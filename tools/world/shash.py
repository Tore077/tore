"""Ұзын шаш: бас сүйегінен шыққан жұқа тұтамдар (мөлдір ұшты тасма). Жолы сол жақта, маңдайынан оңға жатады, желкесінде байланып, арқасына түседі.
people.py шақырады: S ішіндегі дайын шашты алып тастап, cap (астыңғы қабаты), lock (тұтамдары), tail (арқадағы құйрығы, желмен қозғалады) қосады."""
from common import *
from sew import SM, UN, wind, grid, strands
from scipy.spatial import ConvexHull, cKDTree
from scipy.interpolate import PchipInterpolator
A = lambda *a: np.array(a, "f8"); D = np.radians
def dirn(az, el): az, el = np.broadcast_arrays(D(az), D(el)); return np.stack([np.sin(az) * np.cos(el), np.sin(el), -np.cos(az) * np.cos(el)], -1)          # az 0: алды, + оң қолы жақ
class Skull:
    """Бастың беті: ортасынан dir бағытымен қанша жүрсе теріге жетеді (құлағы есепке кірмейді)"""
    def __init__(g, p, c, ey):
        g.c = c; k = ~((np.abs(p[:, 0]) > .068) & (p[:, 1] < ey + .035) & (p[:, 2] > -.085)); h = ConvexHull(p[k]); g.n = h.equations[:, :3]; g.o = -(h.equations[:, 3] + g.n @ c)
    def r(g, d): q = d.reshape(-1, 3); m = q @ g.n.T; t = np.where(m > 1e-6, g.o / np.maximum(m, 1e-6), 9.).min(1); return t.reshape(d.shape[:-1])
    def at(g, d, off=0.): return g.c + d * (g.r(d) + off)[..., None]
def slerp(a, b, t): a, b = np.broadcast_arrays(a, b); w = np.arccos(np.clip((a * b).sum(-1), -1, 1))[..., None]; s = np.maximum(np.sin(w), 1e-5); return (np.sin((1 - t) * w) * a + np.sin(t * w) * b) / s
def ribbon(P, n, wd, r, col=None, bow=.12):
    """P[m,k,3] жолдары -> тасма: ені wd[m,k], суреттің төрт бағанының бірін алады"""
    m, k = P.shape[:2]; t = UN(np.gradient(P, axis=1)); x = UN(np.cross(t, n)); n = np.cross(x, t); e = np.array([-1., 0, 1.]); V = P[:, :, None] + x[:, :, None] * (wd[..., None] * .5 * e)[..., None] - n[:, :, None] * (wd[..., None] * bow * np.abs(e))[..., None]; N = UN(n[:, :, None] + x[:, :, None] * (.35 * e)[None, None, :, None])
    c = r.integers(0, 4, m) if col is None else np.asarray(col); f = r.integers(0, 2, m)[:, None, None]; u = np.broadcast_to((e + 1) / 2, (m, k, 3)); u = np.where(f, 1 - u, u); u = (c[:, None, None] + .03 + .94 * u) / 4; v = np.broadcast_to(np.linspace(.01, .99, k)[None, :, None], (m, k, 3)); I = (np.arange(m)[:, None, None] * k * 3 + grid(3, k)[None]).reshape(-1, 3); V, N = V.reshape(-1, 3), N.reshape(-1, 3)
    return V, N, np.stack([u, v], -1).reshape(-1, 2), wind(V, N, I)
class Bag:
    def __init__(b): b.L = []; b.n = 0
    def add(b, g, shade, sway=None):
        V, N, U, I = g; q = len(V); s = np.broadcast_to(np.asarray(shade, "f8"), (q,)); w = np.full(q, .5) if sway is None else sway; b.L.append((V, N, U, I + b.n, np.stack([w, np.full(q, .5), np.full(q, .5), np.clip(s, 0, 1)], 1))); b.n += q
    def item(b, name, wt): V, N, U, I, C = (np.concatenate(z) for z in zip(*b.L)); bi, w = wt(V); return [name, V.astype("f4"), N.astype("f4"), U.astype("f4"), C.astype("f4"), I, bi, w]
def picture(path, col, seed=5):
    """Төрт баған: қалың, орташа, сирек, жалғыз талдар"""
    import cv2; from PIL import Image; o = []
    for i, (n, fat) in enumerate(((44, 3.6), (32, 3.2), (20, 2.8), (8, 2.0))): f = f"/tmp/_shash{seed}{i}.png"; strands(f, col, (1024, 256), n=n, seed=seed + i, var=.26, fat=fat); o.append(np.asarray(Image.open(f).convert("RGBA")))
    Image.fromarray(np.concatenate(o, 1)).save(path, quality=92, method=6)
def hair(S, B, NI, solid, tail_to=1.02):
    """solid: шаш ішіне кірмейтін бөліктер (сауыт). Қайтарады: шаштың бөліктері, байлайтын жердің ортасы мен бағыты"""
    r = np.random.default_rng(21); S[:] = [q for q in S if q[0] != "hair"]; sk = next(q for q in S if q[0] == "skin"); w = np.zeros((len(sk[1]), len(NI)), "f4"); np.put_along_axis(w, sk[6], sk[7], 1); ey = float(next(q for q in S if q[0] == "eye")[1][:, 1].mean()); yn = B["neck"]["a"][1]; p = sk[1].astype("f8"); g = Skull(p[(w[:, NI["head"]] > .7) & (p[:, 1] > ey - .10)], A(0, ey + .035, -.050), ey)
    line = lambda az: np.interp(np.abs((np.asarray(az, "f8") + 180) % 360 - 180), [0, 22, 42, 56, 68, 80, 95, 115, 145, 180], [39, 38, 33, 22, 4, -12, -14, -38, -52, -54])          # шаш шығатын шек (биіктік бұрышы)
    PART = -17.; dT = dirn(176, -30); cap, lock, tail = Bag(), Bag(), Bag(); U = r.uniform
    def lay(d, off, wd, shade, bow=.12, col=None): P = g.at(d, off); n = UN(P - g.c + A(0, .02, 0)); G = ribbon(P, n, wd, r, col, bow); lock.add(G, np.repeat(np.asarray(shade), P.shape[1] * 3)); return P
    K = 13; t = np.linspace(0, 1, K)[None, :, None]; s = t[..., 0]; bump = np.sin(np.pi * s)
    # астыңғы қабат: бас терісі көрінбесін
    az = np.linspace(-180, 180, 61); v = np.linspace(0, 1, 16)[:, None]; el = 90 - v * (90 - line(az)[None] - 3); P = g.at(dirn(az[None], el), .0035); n = UN(P - g.c); f = n.reshape(-1, 3); ax = UN(dT); e1 = UN(np.cross(ax, A(1, 0, 0))); e2 = np.cross(ax, e1); uv = np.stack([np.arctan2(f @ e2, f @ e1) / np.pi * 2, np.arccos(np.clip(f @ ax, -1, 1)) * .8], 1); cap.add((P.reshape(-1, 3), f, uv, wind(P.reshape(-1, 3), f, grid(61, 16))), .55)
    # жолы: маңдайдан төбеге дейін. Одан екі жаққа, құлақтың үстімен желкеге
    def parted(m, layer, wide):
        q = U(0, 1, m); side = np.where(np.arange(m) % 2, 1., -1.); e0 = 40 + 98 * q; root = UN(dirn(PART, e0) + np.stack([side * U(.004, .030, m) * (1 + layer * .4), U(-.01, .01, m), U(-.02, .02, m)], 1)); mid = dirn(side * (66 + 88 * q + U(-6, 6, m)), 20 + 26 * q - 10 * layer + U(-5, 5, m)); a = slerp(root[:, None], mid[:, None], t); b = slerp(mid[:, None], np.broadcast_to(dT, (m, 3))[:, None], t); d = UN(slerp(a, b, t)); lift = U(.6, 1.2, m)[:, None]
        lay(d, (.004 + .0035 * layer) + (.010 + .003 * layer) * bump ** .7 * lift - .002 * s, wide * (1 - .45 * s) * U(.75, 1.25, m)[:, None], U(.62, .80, m) + .13 * layer)
    # маңдай шегі мен самайдан, құлақтың артынан желкеге тартылған шаш
    def swept(m, layer, wide):
        z = U(0, 1, m); side = np.where(np.arange(m) % 2, 1., -1.); az0 = side * (38 + 128 * z); root = dirn(az0, line(az0) + 1 + U(0, 5, m) + 5 * layer); up = UN(root + dirn(side * 110, 30) * U(.10, .35, m)[:, None] * (z < .5)[:, None]); a = slerp(root[:, None], up[:, None], t); d = UN(slerp(a, np.broadcast_to(dT, (m, 3))[:, None], t)); lay(d, .003 + .003 * layer + (.006 + .003 * layer) * bump, wide * (1 - .35 * s) * U(.75, 1.25, m)[:, None], U(.58, .78, m) + .12 * layer)
    for i, (a, b) in enumerate(((56, 46), (64, 50), (56, 34))): parted(a, i, (.040, .032, .021)[i]); swept(b, i, (.034, .028, .018)[i])
    # маңдай шашы: жолдан оң самайға қарай сырғып жатады
    m = 58; q = np.sort(U(0, 1, m)); root = UN(dirn(PART + 5 * q, 40 + 28 * q) + U(-.012, .012, (m, 3))); end = dirn(-10 + 80 * q ** .80 + U(-5, 5, m), 3 - 31 * q ** 1.15 + U(-6, 6, m)); mid = UN(slerp(root, end, np.full((m, 1), .5)) + dirn(20, 60) * .16); a = slerp(root[:, None], mid[:, None], t); b = slerp(mid[:, None], end[:, None], t); lay(slerp(a, b, t), .004 + .017 * bump * U(.7, 1.2, m)[:, None] + .005 * s, .023 * (1 - .60 * s ** 1.5) * U(.6, 1.2, m)[:, None], U(.74, 1., m), .16)
    m = 34; q = np.sort(U(0, 1, m)); root = UN(dirn(PART + 3 - 7 * q, 39 + 20 * q) + U(-.01, .01, (m, 3))); end = dirn(-36 - 36 * q + U(-4, 4, m), 13 - 24 * q + U(-5, 5, m)); mid = UN(slerp(root, end, np.full((m, 1), .5)) + dirn(-30, 60) * .12); a = slerp(root[:, None], mid[:, None], t); b = slerp(mid[:, None], end[:, None], t); lay(slerp(a, b, t), .004 + .011 * bump + .004 * s, .022 * (1 - .5 * s ** 1.5) * U(.6, 1.2, m)[:, None], U(.74, .98, m), .16)
    # бетінің екі жағындағы ұзын тұтам: самайдан иекке, одан төмен бос салбырайды
    st = np.concatenate([q[1] for q in solid]).astype("f8"); sn = np.concatenate([q[2] for q in solid]).astype("f8"); tr = cKDTree(st)
    def off_plate(P, need, it=3):
        for _ in range(it):
            d, j = tr.query(P); e = need - ((P - st[j]) * sn[j]).sum(-1); k = (e > 0) & (d < .10); P = P + np.where(k, e, 0)[..., None] * sn[j]
        return P
    for sd, m in ((1, 20), (-1, 18)):
        q = U(0, 1, m); kk = 24; ss = np.linspace(0, 1, kk)[None]; root = dirn(PART + sd * U(8, 30, m), 42 + 16 * q); h = g.at(dirn(np.where(sd > 0, 66., -68.) + 12 * (q - .5), 8 + U(-4, 4, m)), .008); a = g.at(root, .006); y1 = yn + .035 - .115 * U(0, 1, m) ** 1.6 + (0 if sd > 0 else .012); jaw = np.stack([sd * (.066 + .005 * U(-1, 1, m)), np.full(m, ey - .072), h[:, 2] + .004 + .012 * (q - .5)], 1); lo = np.stack([sd * (.062 + .008 * U(-1, 1, m)), y1, h[:, 2] - .008 + .012 * (q - .5)], 1); u1 = g.at(UN(slerp(root, UN(h - g.c), np.full((m, 1), .5)) + A(0, .05, -.05)), .015)
        P = PchipInterpolator([0, .20, .42, .72, 1.], np.stack([a, u1, h, jaw, lo]), axis=0)(ss[0]).transpose(1, 0, 2); ph = U(0, 1.2, m)[:, None]; wv = SM(.35, .75, ss); P[..., 0] += sd * wv * .0050 * np.sin(ss * 10 + ph); P[..., 2] += wv * .0060 * np.sin(ss * 8.5 + ph + .8); P = off_plate(P, .006); n = UN(P - np.stack([P[..., 0] * 0, P[..., 1], P[..., 2] * 0 - .045], -1)); wd = .019 * np.interp(ss, [0, .35, .7, 1], [1, .90, .66, .26]) * U(.5, 1.2, m)[:, None]; lock.add(ribbon(P, n, wd, r, np.where(np.arange(m) % 3, 0, 1)), np.repeat(U(.72, 1., m), kk * 3))
    # самайындағы жұмсақ ұсақ шаш: шегі кесілгендей болмасын
    m = 46; az0 = np.where(np.arange(m) % 2, 1, -1) * U(30, 96, m); root = dirn(az0, line(az0) + U(-1, 4, m)); end = UN(slerp(root, np.broadcast_to(dT, (m, 3)), U(.10, .22, m)[:, None]) - A(0, .10, 0) * U(.2, 1, m)[:, None]); lay(slerp(root[:, None], end[:, None], t), .002 + .004 * bump, .013 * (1 - .6 * s), U(.6, .85, m), col=2 + np.arange(m) % 2)
    # ұшып тұрған жеке талдар
    m = 26; az0 = U(-170, 170, m); a = dirn(az0, U(30, 80, m)); b = UN(slerp(a, np.broadcast_to(dT, (m, 3)), U(.25, .6, m)[:, None])); lay(slerp(a[:, None], b[:, None], t), .012 + .016 * s * U(.2, 1.2, m)[:, None], np.full((m, K), .010), U(.8, 1., m), col=np.full(m, 3))
    # құйрығы: желкедегі түйіннен арқасына түседі
    T = g.at(dT, .012); back = st[(np.abs(st[:, 0]) < .10) & (st[:, 2] > 0)]; zb = lambda y: np.array([back[np.abs(back[:, 1] - q) < .02][:, 2].max() if (np.abs(back[:, 1] - q) < .02).any() else np.nan for q in np.atleast_1d(y)]); ys = np.array([T[1], T[1] - .018, T[1] - .075, yn - .12, yn - .26, yn - .38, tail_to]); z = zb(ys); z = np.where(np.isnan(z), T[2], z); C = np.stack([[0, .001, .004, .012, .022, .020, .010], ys, [T[2], T[2] + .034, max(T[2] + .055, z[2] + .035), z[3] + .040, z[4] + .038, z[5] + .040, z[6] + .045]], 1); k = 26; tt = np.linspace(0, 1, k); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; c = PchipInterpolator(L / L[-1], C)(tt); tg = UN(np.gradient(c, axis=0)); X = UN(np.cross(tg, A(0, 0, 1)) + A(1e-6, 0, 0)); X *= np.sign(X[:, :1]); Z = UN(np.cross(X, tg)); Z *= np.sign(Z[:, 2:]); R = np.interp(tt, [0, .035, .12, .35, .65, .88, 1], [.012, .011, .028, .050, .056, .044, .018])
    for layer, (m, ro, wd) in enumerate(((52, .35, .038), (84, .75, .030), (80, 1.02, .019))):
        a = U(-np.pi, np.pi, m); rr = ro * U(.8, 1.12, m); s0 = np.where(np.arange(m) % 4 == 0, U(.10, .45, m), 0.); s1 = U(.70, 1.04, m); x = s0[:, None] + (s1 - s0)[:, None] * np.linspace(0, 1, 20)[None]; ip = lambda q: np.stack([np.interp(x, tt, q[:, j]) for j in range(3)], -1); aa = a[:, None] + .5 * np.sin(x * 5 + a[:, None] * 2) * .5; ro_ = np.interp(x, tt, R) * rr[:, None]; dr = ip(X) * np.cos(aa)[..., None] * 1.25 + ip(Z) * (np.sin(aa) * .70)[..., None]; P = ip(c) + tg[-1] * np.maximum(x - 1, 0)[..., None] * .4 + dr * ro_[..., None] + ip(X) * (.010 * np.sin(x * 7 + 1.2) * x)[..., None]; P = off_plate(P, .006, 2)
        sw = SM(.06, 1., x) * .95; G = ribbon(P, UN(dr), wd * (1 - .35 * np.linspace(0, 1, 20)[None] ** 2) * np.interp(x, [0, .05, .16], [.45, .5, 1.]) * U(.7, 1.2, m)[:, None], r); tail.add(G, np.repeat(U(.62, .80, m) + .12 * layer, 60), np.repeat(sw.reshape(-1), 3))
    def on_head(q): b = np.zeros((len(q), 4), "i4"); z = np.zeros((len(q), 4), "f4"); h = SM(yn - .02, yn + .06, q[:, 1]); b[:, 0], b[:, 1] = NI["head"], NI["chest"]; z[:, 0], z[:, 1] = h, 1 - h; return b, z
    def hang(q): b = np.zeros((len(q), 4), "i4"); z = np.zeros((len(q), 4), "f4"); h = SM(yn - .08, T[1] - .01, q[:, 1]); b[:, 0], b[:, 1] = NI["head"], NI["chest"]; z[:, 0], z[:, 1] = h, 1 - h; return b, z
    return [cap.item("cap", on_head), lock.item("lock", on_head), tail.item("tail", hang)], (c, tg, X, Z, R, tt, T)
