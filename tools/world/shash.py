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
def ribbon(P, n, wd, r, col=None, bow=.12, part=1., vv=None):
    """P[m,k,3] жолдары -> тасма: ені wd[m,k], суреттің төрт бағанының бірін алады"""
    m, k = P.shape[:2]; t = UN(np.gradient(P, axis=1)); x = UN(np.cross(t, n)); n = np.cross(x, t); e = np.array([-1., 0, 1.]); V = P[:, :, None] + x[:, :, None] * (wd[..., None] * .5 * e)[..., None] - n[:, :, None] * (wd[..., None] * bow * np.abs(e))[..., None]; N = UN(n[:, :, None] + x[:, :, None] * (.35 * e)[None, None, :, None])
    c = r.integers(0, 4, m) if col is None else np.asarray(col); f = r.integers(0, 2, m)[:, None, None]; u = np.broadcast_to((e + 1) / 2, (m, k, 3)); u = np.where(f, 1 - u, u); u = (c[:, None, None] + .03 + .94 * u) / 4; v = np.broadcast_to(np.linspace(.01, .99 * part, k)[None, :, None] if vv is None else vv[..., None], (m, k, 3)); I = (np.arange(m)[:, None, None] * k * 3 + grid(3, k)[None]).reshape(-1, 3); V, N = V.reshape(-1, 3), N.reshape(-1, 3)
    return V, N, np.stack([u, v], -1).reshape(-1, 2), wind(V, N, I)
class Bag:
    def __init__(b): b.L = []; b.n = 0
    def add(b, g, shade, sway=None):
        V, N, U, I = g; q = len(V); s = np.broadcast_to(np.asarray(shade, "f8"), (q,)); w = np.full(q, .5) if sway is None else sway; b.L.append((V, N, U, I + b.n, np.stack([w, np.full(q, .5), np.full(q, .5), np.clip(s, 0, 1)], 1))); b.n += q
    def item(b, name, wt): V, N, U, I, C = (np.concatenate(z) for z in zip(*b.L)); bi, w = wt(V); return [name, V.astype("f4"), N.astype("f4"), U.astype("f4"), C.astype("f4"), I, bi, w]
def ombre(im, ends):
    """Түбінен ұшына қарай түсі ауысады. ends: [(орны 0..1, түсі)]"""
    y = np.linspace(0, 1, im.shape[0]); x = [e[0] for e in ends]; g = np.stack([np.interp(y, x, [e[1][i] for e in ends]) for i in range(3)], 1); rgb = (im[..., :3] / 255.) ** 2.2 / .42 * g[:, None]; return np.concatenate([(np.clip(rgb, 0, 1) ** (1 / 2.2) * 255).astype("u1"), im[..., 3:]], -1)
def picture(path, col, seed=5, ends=None):
    """Төрт баған: қалың, орташа, сирек, жалғыз талдар"""
    import cv2; from PIL import Image; o = []
    for i, (n, fat) in enumerate(((44, 3.6), (32, 3.2), (20, 2.8), (8, 2.0)) if ends is None else ((110, 2.3), (84, 2.1), (54, 1.9), (20, 1.5))): f = f"/tmp/_shash{seed}{i}.png"; strands(f, col, (1024, 256), n=n, seed=seed + i, var=.26 if ends is None else .17, fat=fat); o.append(np.asarray(Image.open(f).convert("RGBA")))
    im = np.concatenate(o, 1); Image.fromarray(im if ends is None else ombre(im, ends)).save(path, quality=92, method=6)
def hair(S, B, NI, solid, tail_to=1.02, loose=False, seed=21, wavy=False):
    """solid: шаш ішіне кірмейтін бөліктер (сауыт). Қайтарады: шаштың бөліктері, байлайтын жердің ортасы мен бағыты"""
    r = np.random.default_rng(seed); S[:] = [q for q in S if q[0] != "hair"]; sk = next(q for q in S if q[0] == "skin"); w = np.zeros((len(sk[1]), len(NI)), "f4"); np.put_along_axis(w, sk[6], sk[7], 1); ey = float(next(q for q in S if q[0] == "eye")[1][:, 1].mean()); yn = B["neck"]["a"][1]; p = sk[1].astype("f8"); g = Skull(p[(w[:, NI["head"]] > .7) & (p[:, 1] > ey - .10)], A(0, ey + .035, -.050), ey)
    line = lambda az: np.interp(np.abs((np.asarray(az, "f8") + 180) % 360 - 180), [0, 22, 42, 56, 68, 80, 95, 115, 145, 180], [39, 38, 33, 22, 4, -12, -14, -38, -52, -54])          # шаш шығатын шек (биіктік бұрышы)
    if loose: line0 = line; line = lambda az: np.minimum(line0(az), np.interp(np.abs((np.asarray(az, "f8") + 180) % 360 - 180), [0, 16, 34, 52, 66, 80, 95, 180], [29, 28, 25, 17, 2, -12, -14, 90]))          # жайылған шашта маңдай төменірек
    PART = -17. if not loose else -8.; dT = dirn(176, -30); cap, lock, tail = Bag(), Bag(), Bag(); U = r.uniform
    def lay(d, off, wd, shade, bow=.12, col=None, part=1.): P = g.at(d, off); n = UN(P - g.c + A(0, .02, 0)); G = ribbon(P, n, wd, r, col, bow, part); lock.add(G, np.repeat(np.asarray(shade), P.shape[1] * 3)); return P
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
    for i, (a, b) in enumerate(() if loose else ((56, 46), (64, 50), (56, 34))): parted(a, i, (.040, .032, .021)[i]); swept(b, i, (.034, .028, .018)[i])
    st = np.concatenate([q[1] for q in solid]).astype("f8"); sn = np.concatenate([q[2] for q in solid]).astype("f8"); tr = cKDTree(st)
    def off_plate(P, need, it=3):
        for _ in range(it):
            d, j = tr.query(P); e = need - ((P - st[j]) * sn[j]).sum(-1); k = (e > 0) & (d < .10); P = P + np.where(k, e, 0)[..., None] * sn[j]
        return P
    if loose: return (tolqyn if wavy else loosen)(**{k: q for k, q in locals().items() if k in ("g", "r", "line", "PART", "cap", "tail", "off_plate", "yn", "ey", "NI", "lay", "lock", "t", "s", "bump")})
    # маңдай шашы: жолдан оң самайға қарай сырғып жатады
    m = 58; q = np.sort(U(0, 1, m)); root = UN(dirn(PART + 5 * q, 40 + 28 * q) + U(-.012, .012, (m, 3))); end = dirn(-10 + 80 * q ** .80 + U(-5, 5, m), 3 - 31 * q ** 1.15 + U(-6, 6, m)); mid = UN(slerp(root, end, np.full((m, 1), .5)) + dirn(20, 60) * .16); a = slerp(root[:, None], mid[:, None], t); b = slerp(mid[:, None], end[:, None], t); lay(slerp(a, b, t), .004 + .017 * bump * U(.7, 1.2, m)[:, None] + .005 * s, .023 * (1 - .60 * s ** 1.5) * U(.6, 1.2, m)[:, None], U(.74, 1., m), .16)
    m = 34; q = np.sort(U(0, 1, m)); root = UN(dirn(PART + 3 - 7 * q, 39 + 20 * q) + U(-.01, .01, (m, 3))); end = dirn(-36 - 36 * q + U(-4, 4, m), 13 - 24 * q + U(-5, 5, m)); mid = UN(slerp(root, end, np.full((m, 1), .5)) + dirn(-30, 60) * .12); a = slerp(root[:, None], mid[:, None], t); b = slerp(mid[:, None], end[:, None], t); lay(slerp(a, b, t), .004 + .011 * bump + .004 * s, .022 * (1 - .5 * s ** 1.5) * U(.6, 1.2, m)[:, None], U(.74, .98, m), .16)
    # бетінің екі жағындағы ұзын тұтам: самайдан иекке, одан төмен бос салбырайды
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
def elfears(hr, skin, ey, cape=None):
    """Элф құлағы шаштың астында қалмасын: құлақтың тұсындағы тұтам бас терісіне жабысып, құлақтың артына қысылады. Шапан болса, желкедегі шаш жағасының ішіне кіреді"""
    g = Skull(skin[skin[:, 1] > ey - .10], A(0, ey + .035, -.050), ey); d = skin - g.c; far = np.linalg.norm(d, axis=1) - g.r(UN(d)); ear = skin[(far > .004) & (np.abs(skin[:, 0]) > .060) & (skin[:, 1] > ey - .075) & (skin[:, 1] < ey + .14) & (skin[:, 2] > -.10) & (skin[:, 2] < .08)]; tr = cKDTree(ear)
    for q in hr:
        V = q[1].astype("f8"); e = tr.query(V)[0]; k = SM(.032, .011, e)[:, None]; u = UN(V - g.c); q[1] = (V + (g.at(u, .0015) - V) * k).astype("f4")
        if cape is not None and q[0] == "tail": top = cape[np.abs(cape[:, 0]) < .05][:, 1].max(); b = (q[1][:, 1] < top - .035) & (q[1][:, 2] > -.005); q[5] = q[5][~b[q[5]].any(1)]
    print("  элф құлағы:", len(ear), "нүкте, ұзындығы %.3f" % (ear[:, 1].max() - ear[:, 1].min()) if len(ear) else ""); return hr
def loosen(g, r, line, PART, cap, lock, tail, off_plate, yn, ey, NI, lay, t, s, bump):
    """Жайылған ұзын шаш: жолынан екі жаққа түсіп, самайдан бетті жиектейді, арқасы мен иығына төгіледі."""
    U = r.uniform; K = 26; x = np.linspace(0, 1, K)
    tone = lambda P: np.maximum.accumulate(np.clip(np.interp(P[..., 1], [yn - .33, yn - .15, yn - .02, ey - .06, ey, ey + .06, ey + .13], [.985, .86, .70, .54, .40, .20, .02]) + U(-.045, .045, len(P))[:, None], .01, .99), 1)          # түсі биіктігіне қарай: қабаттасқан тұтамдардың шекарасы көрінбейді
    def fall(root, az, layer, wd, to, shade, wave=1.):
        """root: тамырының бағыты, az: бастың қай жағынан төмен түседі (0 беті, 180 желкесі), to: ұшының биіктігі"""
        m = len(az); F = dirn(az, 14 + U(-4, 4, m)); M = UN(slerp(root, F, np.full((m, 1), .5)) + A(0, .10, 0)); lift = .0065 + .0040 * layer; k = U(.75, 1.2, m); half = np.full((m, 1), .5); skull = [g.at(root, .0050 + .0012 * layer + U(0, .0022, m)), g.at(slerp(root, M, half), lift * .85 * k + .002), g.at(M, lift * 1.1 * k), g.at(slerp(M, F, half), lift * 1.35 * k)]; p2 = g.at(F, lift * 1.35 * k); front = np.clip((112 - np.abs(az)) / 40, 0, 1)[:, None]; fore = np.clip((99 - np.abs(az)) / 5, 0, 1)[:, None]; u = np.stack([np.sin(D(az)), 0 * az, -np.cos(D(az))], 1); h = p2 * A(1, 0, 1); flat = lambda q, y: np.stack([q[:, 0], y, q[:, 2]], 1)
        # fore: шаш иықтың не алдынан, не артынан түседі: ортасында қалса, сауыттың ішіне кіріп, астынан шығады
        p3 = flat(h + u * .004 * k[:, None], ey - .065 + U(-.01, .01, m)); nk = h * A(.95, 1, .92) + A(0, 0, 1) * .010; p4 = flat(nk * (1 - front) + (h * A(1.0, 1, 1.) + A(0, 0, -.006)) * front, yn + .035 + U(-.01, .01, m))
        sh = nk * A(1.12, 1, 1.) + A(0, 0, .040); ch = h * A(1.10, 1, 1.) + A(0, 0, -.026); p5 = flat(sh * (1 - fore) + ch * fore, np.minimum(yn - .085, (yn + .035 + to) / 2)); p6 = flat(p5 * A(1.02, 1, 1.) + A(0, 0, .012) * (1 - fore), to); C = np.stack([*skull, p2, p3, p4, p5, p6], 1)
        L = np.concatenate([np.zeros((m, 1)), np.cumsum(np.linalg.norm(np.diff(C, axis=1), axis=-1), 1)], 1); L /= L[:, -1:]; P = np.stack([PchipInterpolator(L[i], C[i])(x) for i in range(m)]); cl = np.round(az / 13 + layer * .5); ph = (1.7 * np.sin(D(az) * 2.6 + 1.) + .5 * layer + U(-.55, .55, m))[:, None]; w = SM(.26, .62, x)[None] * wave; shade = shade + .04 * np.sin(cl * 4.1);          # көрші талдар бірге толқиды (ph), әйтпесе шиыршық жіпке айналады
        P += (np.cross(u, A(0, 1, 0))[:, None] * (np.sin(x[None] * 15 + ph) * w * .024)[..., None] + u[:, None] * (np.sin(x[None] * 15 + ph + 1.5) * w * .021)[..., None]); P_ = P.copy(); P[:, 9:] = off_plate(P[:, 9:], .005 + .004 * layer, 4); bad = (np.abs(P[..., 0]) > .115) & (P[..., 1] < yn - .10); j = np.where(bad.any(1), np.maximum(bad.argmax(1) - 1, 8), K - 1)
        P = np.stack([np.stack([np.interp(x * j[i], np.arange(K), P[i, :, a]) for a in range(3)], 1) for i in range(m)])          # қолтыққа түсіп кететін тұтам иықта бітеді
        ax = np.stack([P[..., 0] * 0, P[..., 1], P[..., 2] * 0 - .030], -1); n = UN(np.where((P[..., 1] > ey)[..., None], P - g.c, P - ax)); sway = SM(ey - .05, yn - .20, P[..., 1]) * (.10 + .85 * (1 - front)); G = ribbon(P, n, wd * np.interp(x, [0, .10, .6, 1], [.25, 1, .9, .28])[None] * U(.7, 1.25, m)[:, None], r, np.where(U(0, 1, m) < .5, 0, 1) if layer < 2 else r.integers(1, 4, m), vv=tone(P)); tail.add(G, np.repeat(np.broadcast_to((shade + .07 * layer)[:, None], (m, K)).reshape(-1), 3), np.repeat(sway.reshape(-1), 3))
    for layer, (m, wd) in enumerate(((120, .036), (130, .028), (110, .017))):          # жолдан құлайтын шаш: алды бетті жиектейді, арты арқаға түседі
        q = np.clip(U(-.04, 1, m), 0, 1); sd = np.where(np.arange(m) % 2, 1., -1.); e0 = 31 + 110 * q; root = UN(dirn(PART, e0) + np.stack([sd * U(.002, .010, m) * (1 + .4 * layer), 0 * q, U(-.016, .016, m)], 1)); az = sd * np.clip(66 + 112 * q ** 1.05 + U(-7, 7, m), 60, 178)
        fr = np.clip((99 - np.abs(az)) / 5, 0, 1); fall(root, az, layer, wd, yn - (.13 + .13 * U(0, 1, m)) * fr - (.20 + .13 * U(0, 1, m)) * (1 - fr), U(.60, .80, m))
    for layer, (m, wd) in enumerate(((70, .032), (60, .024))):          # шаш шегінен: құлақтың үсті мен желкесі
        z = U(0, 1, m); sd = np.where(np.arange(m) % 2, 1., -1.); az = sd * (70 + 108 * z); root = dirn(az, line(az) + 2 + U(0, 12, m)); fr = np.clip((99 - np.abs(az)) / 5, 0, 1); fall(root, az, layer * .6, wd, yn - (.10 + .10 * U(0, 1, m)) * fr - (.18 + .10 * U(0, 1, m)) * (1 - fr), U(.54, .72, m))
    for sd, m in ((1, 15), (-1, 13)):          # бетті жиектейтін ашық тұтам: жолдан шығып, бет сүйегінің жанымен ағады
        q = U(0, 1, m); root = UN(dirn(PART + sd * U(2, 10, m), 31 + 12 * q)); fall(root, sd * (47 + 16 * q), 1.5, .014, yn - .03 - .17 * U(0, 1, m), U(.74, .96, m), .8)
    for sd, m in ((1, 16), (-1, 14)):          # қысқарақ алдыңғы тұтам: маңдайдың бұрышын жауып, бет сүйегіне дейін иіледі
        q = U(0, 1, m); kk = 18; z = np.linspace(0, 1, kk)[None]; az = np.stack([PART + sd * U(1, 5, m), PART + sd * (15 + 4 * q), sd * (37 + 11 * q), sd * (50 + 11 * q), sd * (54 + 11 * q)], 1); el = np.stack([31 + 10 * q, 26 + 11 * q, 10 + 13 * q, -13 + 9 * q, -46 - 18 * U(0, 1, m)], 1); of = np.stack([q * 0 + .004, .012 + .004 * q, .015 + .004 * q, .010 + .004 * q, .016 + .010 * q], 1); d = UN(PchipInterpolator([0, .2, .5, .75, 1], dirn(az, el), axis=1)(z[0])); P = g.at(d, PchipInterpolator([0, .2, .5, .75, 1], of, axis=1)(z[0])); lock.add(ribbon(P, UN(P - g.c), .020 * (1 - .93 * z ** 2) * U(.6, 1.2, m)[:, None], r, np.where(np.arange(m) % 3, 1, 2), vv=tone(P)), np.repeat(U(.72, .95, m), kk * 3))
    m = 46; az0 = np.where(np.arange(m) % 2, 1, -1) * U(24, 90, m); root = dirn(az0, line(az0) + U(-1, 3, m)); end = UN(slerp(root, dirn(np.sign(az0) * 120, 10), U(.10, .24, m)[:, None]) - A(0, .06, 0) * U(.2, 1, m)[:, None]); lay(slerp(root[:, None], end[:, None], t), .002 + .004 * bump, .011 * (1 - .9 * s), U(.5, .72, m), col=2 + np.arange(m) % 2, part=.35)          # part: суреттің түбі ғана, қысқа шаштың ұшы алтын болмасын
    def on_head(q): b = np.zeros((len(q), 4), "i4"); z = np.zeros((len(q), 4), "f4"); b[:, 0] = NI["head"]; z[:, 0] = 1; return b, z
    def hang(q): b = np.zeros((len(q), 4), "i4"); z = np.zeros((len(q), 4), "f4"); h = SM(yn - .06, ey - .03, q[:, 1]); b[:, 0], b[:, 1] = NI["head"], NI["chest"]; z[:, 0], z[:, 1] = h, 1 - h; return b, z
    return [cap.item("cap", on_head), lock.item("lock", on_head), tail.item("tail", hang)], (np.array([[0, ey - .05, 0]]), None, None, None, None, None, None)
def tolqyn(g, r, line, PART, cap, lock, tail, off_plate, yn, ey, NI, lay, t, s, bump):
    """Гүлімайдың толқынды қалың шашы (2027-01-02, иесінің Tripo-дағы рыцарь қызының реңкімен): әр тұтам жеке бұйраланады, ұшы біріге түседі, маңдайында бір жаққа жатқан кекілі, басын айналған жіңішке бұрымы бар."""
    U = r.uniform; K = 30; x = np.linspace(0, 1, K)
    def tone(P):          # түсі биіктігінен, ал әр талдың ұшы суреттің сирек ұшымен бітеді: тік кесілген таспа көрінбейді
        v = np.interp(P[..., 1], [yn - .46, yn - .24, yn - .05, ey - .05, ey + .02, ey + .08, ey + .13], [.93, .80, .62, .50, .38, .20, .04]) + U(-.04, .04, len(P))[:, None]; e = SM(.62, 1., np.linspace(0, 1, P.shape[1]))[None]; return np.maximum.accumulate(np.clip(v * (1 - e) + .985 * e, .01, .985), 1)
    def path(root, az, lift, to, full):
        """root: тамырының бағыты, az: бастың қай жағынан түседі, to: ұшының биіктігі, full: қаншалық үлпілдек"""
        m = len(az); F = dirn(az, 15 + U(-3, 3, m)); M = UN(slerp(root, F, np.full((m, 1), .5)) + A(0, .16, 0)); half = np.full((m, 1), .5); sk = [g.at(root, .0045), g.at(slerp(root, M, half), lift), g.at(M, lift * 1.5), g.at(slerp(M, F, half), lift * 1.6)]; p2 = g.at(F, lift * 1.6); front = np.clip((112 - np.abs(az)) / 40, 0, 1)[:, None]; fore = np.clip((99 - np.abs(az)) / 5, 0, 1)[:, None]; u = np.stack([np.sin(D(az)), 0 * az, -np.cos(D(az))], 1); h = p2 * A(1, 0, 1); flat = lambda q, y: np.stack([q[:, 0], y, q[:, 2]], 1); fl = np.asarray(full)[:, None]
        p3 = flat(h * A(1.02, 1, 1) + u * (.006 + .010 * fl), ey - .065 + U(-.01, .01, m)); nk = h * A(1.04, 1, .98) + A(0, 0, 1) * .014 + u * .012 * fl; p4 = flat(nk * (1 - front) + (h * A(1.06, 1, 1.) + A(0, 0, -.004) + u * .008 * fl) * front, yn + .035 + U(-.01, .01, m))
        sh = nk * A(1.22, 1, 1.) + A(0, 0, .050); ch = h * A(1.16, 1, 1.) + A(0, 0, -.030); p5 = flat(sh * (1 - fore) + ch * fore, np.minimum(yn - .085, (yn + .035 + to) / 2)); p6 = flat(p5 * A(1.08, 1, 1.) + A(0, 0, .034) * (1 - fore), to); C = np.stack([*sk, p2, p3, p4, p5, p6], 1)
        L = np.concatenate([np.zeros((m, 1)), np.cumsum(np.linalg.norm(np.diff(C, axis=1), axis=-1), 1)], 1); L /= L[:, -1:]; return np.stack([PchipInterpolator(L[i], C[i])(x) for i in range(m)]), u, np.cross(u, A(0, 1, 0)), front
    def clumps(root, az, n, lift, to, wd, shade, rad=.021, amp=.020, spread=(.050, 7.), cols=(0, 1)):
        """root, az, to: бұйра тұтамдардың ортасы; әрқайсысында n тал-тасма"""
        m = len(az); i = np.repeat(np.arange(m), n); q = m * n; R0 = UN(root[i] + U(-1, 1, (q, 3)) * spread[0]); az_ = az[i] + U(-1, 1, q) * spread[1]; full = U(.5, 1.2, m); P, _, _, _ = path(R0, az_, lift * U(.75, 1.2, q), to[i] + U(-.035, .03, q), full[i]); G, u, w, front = path(root, az, np.full(m, lift), to, full)
        ph = U(0, 6.28, m)[:, None]; fr = U(13.5, 17.5, m)[:, None]; am = amp * np.interp(x, [0, .24, .45, .75, 1], [0, .10, .65, 1.15, 1.45])[None] * U(.8, 1.2, m)[:, None]; W = w[:, None] * (np.sin(x[None] * fr + ph) * am)[..., None] + u[:, None] * (np.cos(x[None] * fr + ph) * am * .75)[..., None]; G = G + W; P = P + W[i]
        a0 = U(0, 6.28, q); rr = U(.15, 1., q) ** .6; tw = a0[:, None] + U(1.5, 4.5, m)[i][:, None] * x[None]; Rx = rad * np.interp(x, [0, .3, .55, .85, 1], [1.2, 1.2, 1.0, .55, .16])[None] * rr[:, None]; O = w[i][:, None] * (np.cos(tw) * Rx * 1.25)[..., None] + u[i][:, None] * (np.sin(tw) * Rx * .8)[..., None]; k = SM(.24, .58, x)[None, :, None]; P = P * (1 - k) + (G[i] + O) * k
        P[:, 9:] = off_plate(P[:, 9:], .006 + .010 * rr[:, None] * np.maximum(np.sin(tw[:, 9:]), 0), 4); bad = (np.abs(P[..., 0]) > .125) & (P[..., 1] < yn - .11); j = np.where(bad.any(1), np.maximum(bad.argmax(1) - 1, 10), K - 1); P = np.stack([np.stack([np.interp(x * j[b], np.arange(K), P[b, :, a]) for a in range(3)], 1) for b in range(q)])
        ax = np.stack([P[..., 0] * 0, P[..., 1], P[..., 2] * 0 - .030], -1); n0 = UN(np.where((P[..., 1] > ey)[..., None], P - g.c, P - ax)); nn = UN(n0 + O / np.maximum(Rx, 1e-5)[..., None] * .55 * k); out = np.sin(tw) * rr[:, None] * k[..., 0]; sh = np.clip(np.asarray(shade)[i][:, None] + .20 * out, .2, 1.); sway = SM(ey - .05, yn - .20, P[..., 1]) * (.10 + .85 * (1 - front[i])); tail.add(ribbon(P, nn, wd * np.interp(x, [0, .10, .55, .85, 1], [.35, 1, .95, .62, .14])[None] * U(.65, 1.25, q)[:, None], r, np.asarray(cols)[r.integers(0, len(cols), q)], .16, vv=tone(P)), np.repeat(sh.reshape(-1), 3), np.repeat(sway.reshape(-1), 3))
    az2 = lambda q, sd: sd * np.clip(64 + 114 * q ** 1.05 + U(-4, 4, len(q)), 60, 178); ends = lambda az, a, b: (lambda fr: yn - (a + .10 * U(0, 1, len(az))) * fr - (b + .13 * U(0, 1, len(az))) * (1 - fr))(np.clip((99 - np.abs(az)) / 5, 0, 1))
    for layer, (m, n, wd, cols) in enumerate(((26, 6, .034, (0,)), (30, 6, .024, (0, 1)), (28, 5, .013, (1, 2, 3)))):          # жолынан құлайтын шаш
        q = (np.arange(m) // 2 + U(.2, .8, m)) / (m / 2); sd = np.where(np.arange(m) % 2, 1., -1.); root = UN(dirn(PART, 33 + 108 * q) + np.stack([sd * (.045 + .01 * layer), 0 * q, 0 * q], 1)); az = az2(q, sd); clumps(root, az, n, .0070 + .0042 * layer, ends(az, .17, .30), wd, .58 + .11 * layer + U(-.05, .05, m), cols=cols)
    for layer, (m, n, wd) in enumerate(((22, 5, .030), (18, 4, .018))):          # шаш шегінен: құлақтың үсті мен желкесі
        z = (np.arange(m) // 2 + U(.1, .9, m)) / (m / 2); sd = np.where(np.arange(m) % 2, 1., -1.); az = sd * (70 + 106 * z); root = dirn(az, line(az) + 7); clumps(root, az, n, .0055 + .002 * layer, ends(az, .13, .26), wd, .50 + .10 * layer + U(-.05, .05, m), spread=(.06, 7.))
    for sd, m in ((1, 3), (-1, 3)):          # бетті жиектейтін бұйра тұтам
        q = (np.arange(m) + .5) / m; root = UN(dirn(PART + sd * 7, 33 + 14 * q)); clumps(root, sd * (50 + 15 * q), 5, .013, yn - .06 - .14 * U(0, 1, m), .012, U(.78, .92, m), rad=.011, amp=.015, spread=(.02, 3.), cols=(1, 2))
    # кекілі: жолынан көтеріліп, маңдайдың жоғарғы жағын көлбей жауып, самайға қарай иіледі
    for sd, m, k0 in ((1, 62, 1.), (-1, 40, .8)):
        q = np.sort(U(0, 1, m)); kk = 22; z = np.linspace(0, 1, kk)[None]; f = np.floor(q * 5) / 5 + .1; e = U(-1, 1, (m, 4)); az = np.stack([PART + sd * (1 + 3 * f), PART + sd * (14 + 4 * f + 3 * e[:, 0]), sd * (30 + 11 * f + 2 * e[:, 1]) * k0, sd * (47 + 12 * f + 1.5 * e[:, 2]), sd * (57 + 11 * f)], 1); el = np.stack([33 + 26 * q, 27 + 20 * f + 3 * e[:, 0], 3 + 25 * f + 3 * e[:, 1], -17 + 19 * f + 3 * e[:, 2], -46 - 12 * f + 8 * e[:, 3]], 1); of = np.stack([q * 0 + .004, .018 + .006 * f, .020 + .006 * f + .002 * e[:, 1], .015 + .006 * f, .026 + .010 * f], 1); d = UN(PchipInterpolator([0, .2, .5, .76, 1], dirn(az, el), axis=1)(z[0])); P = g.at(d, PchipInterpolator([0, .2, .5, .76, 1], of, axis=1)(z[0]))
        lock.add(ribbon(P, UN(P - g.c), .019 * (1 - .93 * z ** 2.2) * U(.55, 1.2, m)[:, None], r, np.where(np.arange(m) % 4, 1, 2), vv=tone(P)), np.repeat(np.clip(.70 + .22 * np.sin(q * 5 * 6.28) + U(-.08, .08, m), .45, 1.), kk * 3))
    # басын айналған жіңішке бұрым: самайынан желкесіне дейін, екі жағынан
    for sd in (-1, 1):
        kk = 90; z = np.linspace(0, 1, kk); c = g.at(dirn(sd * (44 + 130 * z), 33 - 15 * z ** 1.1), .0235 + .004 * np.sin(z * np.pi)); T = UN(np.gradient(c, axis=0)); N = UN(c - g.c); N = UN(N - T * (N * T).sum(-1, keepdims=True)); B_ = np.cross(T, N); P, nr = [], []
        for j in range(3): th = z * 2 * np.pi * 7.5 + j * 2.0944; P.append(c + B_ * (.0078 * np.sin(th))[:, None] + N * (.0036 * np.cos(2 * th))[:, None]); nr.append(N)
        lock.add(ribbon(np.array(P), np.array(nr), np.full((3, kk), .0125), r, np.zeros(3, int), .42, vv=np.tile(.24 + .30 * z, (3, 1))), .88)
    m = 46; az0 = np.where(np.arange(m) % 2, 1, -1) * U(24, 90, m); root = dirn(az0, line(az0) + U(-1, 3, m)); end = UN(slerp(root, dirn(np.sign(az0) * 120, 10), U(.10, .24, m)[:, None]) - A(0, .06, 0) * U(.2, 1, m)[:, None]); lay(slerp(root[:, None], end[:, None], t), .002 + .004 * bump, .011 * (1 - .9 * s), U(.5, .72, m), col=2 + np.arange(m) % 2, part=.35)          # самайдың жұмсақ ұсақ шашы
    def on_head(q): b = np.zeros((len(q), 4), "i4"); z = np.zeros((len(q), 4), "f4"); b[:, 0] = NI["head"]; z[:, 0] = 1; return b, z
    def hang(q): b = np.zeros((len(q), 4), "i4"); z = np.zeros((len(q), 4), "f4"); h = SM(yn - .06, ey - .03, q[:, 1]); b[:, 0], b[:, 1] = NI["head"], NI["chest"]; z[:, 0], z[:, 1] = h, 1 - h; return b, z
    return [cap.item("cap", on_head), lock.item("lock", on_head), tail.item("tail", hang)], (np.array([[0, ey - .05, 0]]), None, None, None, None, None, None)
