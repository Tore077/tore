"""Тігін: шапан, жүн жаға, ұзын бұрым. people.py осыдан алады. Бәрі формуламен жасалады, бөтен файл жоқ."""
from common import *
from scipy.spatial import cKDTree
from scipy.interpolate import PchipInterpolator
SM = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, "f8") - a) / (b - a), 0, 1))
UN = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
def wind(p, n, i):
    """Үшбұрыштың беті нормаль жаққа қарасын (Godot: сағат тілімен)"""
    i = np.asarray(i).reshape(-1, 3); f = np.cross(p[i[:, 1]] - p[i[:, 0]], p[i[:, 2]] - p[i[:, 0]]); q = (f * n[i].mean(1)).sum(1) > 0; i = i.copy(); i[q] = i[q][:, ::-1]; return i
def grid(nu, nv): a = np.arange(nu * nv).reshape(nv, nu); q = np.stack([a[:-1, :-1], a[:-1, 1:], a[1:, 1:], a[1:, :-1]], -1).reshape(-1, 4); return np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
def cloak(bp, bn, B, hem=.27, wide=1., rag=.012, folds=6.5, seed=3, nu=68, nv=34, arc=1.):
    """Шапан: мойыннан иыққа түсіп, қолдың артымен төмен салбырайды. bp, bn: дененің беті. Қайтарады: P[nv,nu,3], N, t, қатпары"""
    N, S = np.array(B["neck"]["a"]), np.array(B["armL"]["a"]); k = N[1] / 1.4928; sx = abs(S[0]) / .192; r = np.random.default_rng(seed); s = np.linspace(-1, 1, nu)
    row = lambda deg, rx, rz, z0, y: np.stack([rx * np.sin(np.radians(deg * arc) * s), y if np.ndim(y) else np.full(nu, y), z0 + rz * np.cos(np.radians(deg * arc) * s)], 1); top = S[1] + .035 * k; yy = lambda t: top - (t - .16) / .84 * (top - hem)
    T = [0, .07, .16, .30, .55, 1.]; R = [row(148, .098 * k, .092 * k, N[2] + .012 * k, N[1] + .035 * k + .030 * k * np.cos(np.radians(148) * s)), row(132, .150 * sx, .110 * k, N[2] + .010, N[1] - .012 * k), row(108, .245 * sx, .135 * k, N[2] + .012, yy(.16)),
        row(84, .285 * sx, .165 * k, .020, yy(.30)), row(76, .325 * sx * wide, .215 * k, .035, yy(.55)), row(72, .41 * sx * wide, .33 * k, .040, hem)]
    t = np.concatenate([np.linspace(0, .16, 9)[:-1], np.linspace(.16, 1, nv - 8)]); P = PchipInterpolator(T, np.array(R), axis=0)(t); tree = cKDTree(bp)
    for it in range(8):          # денеден шығарып, арасын тегістейміз
        d, i = tree.query(P); need = .018 - ((P - bp[i]) * bn[i]).sum(-1); m = (need > 0) & (d < .13); P[m] += bn[i][m] * need[m][:, None]
        if it < 7: Q = P.copy(); Q[1:-1, 1:-1] = P[1:-1, 1:-1] * .5 + (P[:-2, 1:-1] + P[2:, 1:-1] + P[1:-1, :-2] + P[1:-1, 2:]) * .125; P = Q
    P0 = P.copy(); ss, tt = np.meshgrid(s, t); ph = ss * np.pi * folds + .55 * np.sin(tt * 4 + seed) + seed; f = np.cos(ph) + .42 * np.cos(ph * 2.13 + 1.7 + tt * 1.5); f = np.sign(f) * np.abs(f / 1.42) ** .8; A = .036 * k * SM(.13, .8, tt)
    d = P - np.array([0, 0, -.06]); d[..., 1] = 0; P = P + UN(d) * (f * A)[..., None]; P[..., 1] += (np.interp(s, np.linspace(-1, 1, 41), r.uniform(-1, 1, 41)) * rag + np.interp(s, np.linspace(-1, 1, 9), r.uniform(-1, 1, 9)) * rag) * SM(.6, 1, tt)
    n = np.cross(np.gradient(P, axis=1), np.gradient(P, axis=0)); n = UN(n); q = (n * d).sum(-1).mean() < 0; n = -n if q else n
    return P, n, tt, .5 + .5 * f * SM(.12, .5, tt), P0
def cape(bp, bn, B, NI, **k):
    P, n, t, f, P0 = cloak(bp, bn, B, **k); nv, nu = t.shape; p, n = P.reshape(-1, 3), n.reshape(-1, 3); t = t.ravel(); s = np.tile(np.linspace(0, 1, nu), nv); c = np.stack([t, f.ravel(), t * 0, t * 0 + 1], 1)
    bi = np.zeros((len(p), 4), "i4"); w = np.zeros((len(p), 4), "f4"); bi[:, 0], bi[:, 1] = NI["chest"], NI["hips"]; h = .5 * SM(.3, 1, t); w[:, 0], w[:, 1] = 1 - h, h
    return ["cape", p, n, np.stack([s * 3, t * 2.4], 1), c, wind(p, n, grid(nu, nv)), bi, w], (P, P0)
def cards(o, d, n, l, w, rng, curl=.25):
    """Жүннің тұтамдары: o түбі, d бағыты, n сырты. Әрқайсысы екі бөлік тасма."""
    m = len(o); d, n = UN(d), UN(n); x = UN(np.cross(d, n)); V, U, NN = [], [], []
    for a, e in ((0, 0), (.5, .30), (1, 1)):
        c = o + d * (l * a)[:, None] - n * (l * curl * e * a)[:, None]
        for sd in (-1, 1): V.append(c + x * (sd * w * .5 * (1 - .15 * a))[:, None]); U.append(np.stack([np.full(m, .5 + .5 * sd), np.full(m, a)], 1)); NN.append(UN(n + d * .25 + x * sd * .25))
    V, U, NN = [np.stack(q, 1).reshape(m * 6, -1) for q in (V, U, NN)]; b = np.arange(m)[:, None] * 6; I = np.concatenate([b + [0, 1, 3], b + [0, 3, 2], b + [2, 3, 5], b + [2, 5, 4]]); return V, NN, U, wind(V, NN, I)
def fur(P, NI, rows=8, per=58, l=.085, seed=5, upto=8):
    """Жүн жаға: шапанның иығына тігіледі"""
    r = np.random.default_rng(seed); nv, nu = P.shape[:2]; O, D, N_, K = [], [], [], []; dv = UN(np.gradient(P, axis=0)); n = UN(np.cross(np.gradient(P, axis=1), np.gradient(P, axis=0))); c = P.mean((0, 1)); n = -n if (n * (P - c)).sum(-1).mean() < 0 else n
    for j in range(rows):
        v = j / (rows - 1) * upto; m = per if j else per; u = np.clip((np.arange(m) + r.uniform(.1, .9, m)) / m * (nu - 1), 0, nu - 1.01); g = lambda A: (lambda a, b, i, k: (A[a, i] * (1 - k) + A[a, i + 1] * k) * (1 - b) + (A[min(a + 1, nv - 1), i] * (1 - k) + A[min(a + 1, nv - 1), i + 1] * k) * b)(int(v), v - int(v), u.astype(int), (u % 1)[:, None])
        o, d, nn = g(P), UN(g(dv)), UN(g(n)); lift = 1.15 if j == 0 else (.62 if j == 1 else .40); sd = UN(np.cross(d, nn)); O.append(o + nn * .004); D.append(d * (.45 if j == 0 else 1) + nn * lift + sd * r.uniform(-.35, .35, (m, 1)) + ([0, .30, 0] if j == 0 else [0, 0, 0])); K.append(np.full(m, .62 if j == 0 else .85 if j == 1 else 1.)); N_.append(nn)
    O, D, N_, K = map(np.concatenate, (O, D, N_, K)); V, NN, U, I = cards(O, D, UN(N_ + UN(D) * -.0), r.uniform(.75, 1.2, len(O)) * l * K, r.uniform(.8, 1.25, len(O)) * l * .62, r); bi = np.zeros((len(V), 4), "i4"); w = np.zeros((len(V), 4), "f4"); bi[:, 0] = NI["chest"]; w[:, 0] = 1
    return ["fur", V, NN, U, None, I, bi, w]
def braid(path, NI, r0=.024, r1=.015, amp=.021, pitch=.118, sides=8, tuft=.13, seed=2):
    """Үш тарам бұрым: path жолымен (жоғарыдан төмен). Соңы байланған, ұшы ағытылған."""
    path = np.asarray(path, "f8"); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]); end = L[-1] - tuft; m = int(end / pitch * 9); a = np.linspace(0, end, m); C = PchipInterpolator(L, path, axis=0); c = C(a); T = UN(np.gradient(c, axis=0)); X = UN(np.cross(np.array([0, 0, 1.]), T)); O = np.cross(T, X); O = np.where((O[:, 2:] < 0), -O, O)
    u = a / end; R = r0 + (r1 - r0) * u; A = amp * (R / r0); th = np.arange(sides + 1) / sides * 2 * np.pi; V, N_, U, I = [], [], [], []
    for j in range(3):
        q = 2 * np.pi * (a / pitch + j / 3); s = c + X * (A * np.sin(q))[:, None] + O * (A * .52 * np.sin(2 * q))[:, None]; ts = UN(np.gradient(s, axis=0)); xs = UN(X - ts * (X * ts).sum(1, keepdims=True)); os_ = np.cross(ts, xs); os_ = np.where((os_ * O).sum(1, keepdims=True) < 0, -os_, os_)
        nn = xs[:, None] * np.cos(th)[None, :, None] + os_[:, None] * np.sin(th)[None, :, None]; v = s[:, None] + (xs[:, None] * np.cos(th)[None, :, None] * 1.12 + os_[:, None] * np.sin(th)[None, :, None] * .86) * R[:, None, None]; b = sum(map(len, V)); V.append(v.reshape(-1, 3)); N_.append(nn.reshape(-1, 3)); U.append(np.stack([np.tile(np.arange(sides + 1) / sides, m) + np.repeat(a * 3.2, sides + 1), np.repeat(a * 4.0 + j * .31, sides + 1)], 1)); I.append(grid(sides + 1, m) + b)
    V, N_, U, I = map(np.concatenate, (V, N_, U, I)); I = wind(V, N_, I); rng = np.random.default_rng(seed); k = 26; e = C(end); d = UN(C(L[-1]) - e); an = np.arange(k) / k * 2 * np.pi; o_ = X[-1] * np.cos(an)[:, None] + O[-1] * np.sin(an)[:, None]
    tv, tn, tu, ti = cards(e + o_ * r1 * .7, d + o_ * rng.uniform(.08, .30, (k, 1)), o_, rng.uniform(.8, 1.15, k) * tuft, np.full(k, .030), rng, .10); rg = np.stack([e + d * y + o_ * (r1 * 1.55) for y in (-.012, .012)]).reshape(-1, 3); rn = np.tile(o_, (2, 1)); a_ = np.arange(k); b_ = (a_ + 1) % k; ri = wind(rg, rn, np.concatenate([np.stack([a_, b_, b_ + k], 1), np.stack([a_, b_ + k, a_ + k], 1)]))
    def skin(v, q): t = np.clip(q, 0, 1); bi = np.zeros((len(v), 4), "i4"); w = np.zeros((len(v), 4), "f4"); bi[:, 0], bi[:, 1], bi[:, 2] = NI["head"], NI["chest"], NI["hips"]; h = 1 - SM(0, .13, t); g = .5 * SM(.3, 1, t); w[:, 0], w[:, 1], w[:, 2] = h, (1 - h) * (1 - g), (1 - h) * g; return bi, w
    top = path[0][1]; H = top - path[-1][1]; col = lambda v: np.stack([SM(.10, 1.1, (top - v[:, 1]) / H), v[:, 0] * 0 + 1, v[:, 0] * 0, v[:, 0] * 0 + 1], 1); f = lambda v: skin(v, (top - v[:, 1]) / H)
    return [["braid", V, N_, U, col(V), I, *f(V)], ["tuft", tv, tn, tu, col(tv), ti, *f(tv)], ["tie", rg, rn, rn[:, :2] * .02 + .5, col(rg), ri, *f(rg)]]
def strands(path, tint, size=(512, 512), n=150, seed=1, tuft=True, var=.42, fat=1.):
    """Талдардың суреті. tuft: ұшына қарай сиреген тұтам (мөлдір), әйтпесе бойымен қайталанатын өрім талы."""
    r = np.random.default_rng(seed); h, w = size; tint = np.array(tint); im = np.zeros((h, w, 3), "f4"); al = np.zeros((h, w), "f4"); y = np.arange(h)
    if not tuft:
        g = np.zeros((h, w), "f4"); x = np.arange(w)
        for o, a in ((6, .5), (17, .8), (41, .9), (97, .6)): z = r.normal(size=(5, o)); z = np.concatenate([z, z[:, :1]], 1); q = np.array([np.interp(x / w * o, np.arange(o + 1), t) for t in z]); v = (y / h)[:, None] * 5; i = v.astype(int); f = v - i; g += a * (q[i[:, 0] % 5] * (1 - f) + q[(i[:, 0] + 1) % 5] * f)
        g = g / g.std(); im = np.exp(np.clip(g, -2.4, 2.2) * .36)[..., None] * tint; al += 1
    else:
        for i in range(n):
            x0 = w * (.5 + r.uniform(-.36, .36)); x1 = x0 + w * r.normal(0, .10) + (x0 - w * .5) * .30; L = h * r.uniform(.55, .985); c = r.normal(0, .06) * w; t = np.linspace(0, 1, 26); xx = x0 + (x1 - x0) * t + c * np.sin(t * np.pi); y0 = h * r.uniform(0, .10) if fat != 1 else 0; yy = y0 + t * (L - y0); k = np.exp(r.normal(0, var)); th = r.uniform(2.2, 5.0) * w / 512 * fat
            for a in range(25): z = max(1, int(round(th * (1 - .82 * t[a] ** 1.6) * 1.6))); p0, p1 = (int(xx[a]), int(yy[a])), (int(xx[a + 1]), int(yy[a + 1])); cv2.line(im, p0, p1, tuple(float(q) for q in tint * k * (.50 + .75 * t[a])), z, cv2.LINE_AA); cv2.line(al, p0, p1, 1., z, cv2.LINE_AA)
        f = cv2.GaussianBlur(im, (0, 0), 14) / np.maximum(cv2.GaussianBlur((al > .5).astype("f4"), (0, 0), 14), .02)[..., None]; im = np.where(al[..., None] > .5, im, np.clip(f, 0, 3))
    rgb = np.clip(im, 0, 1) ** (1 / 2.2); from PIL import Image; Image.fromarray((np.concatenate([rgb, np.clip(al, 0, 1)[..., None]], 2) * 255).astype("u1")).save(path, quality=92, method=6)
