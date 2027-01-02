"""Нағыз жартастың пішіні. Тегіс шар тәрізді мүсінді жарылған кесекке айналдырады: әр кесек жазық, шеті өткір, бірі шығып, бірі кіріп тұрады.
Сурет жапсырылған қабырға болып көрінбеуі үшін жарықшақ торда шынымен болуы керек (иесі, 2027-01-02: «стенаға сурет салып қойғандай»).
crag(fn, ...) -> (нүкте, нормаль, үшбұрыш, аспанның көрінуі 0..1). Соңғысы үңгірдің іші терең сайын қараюына керек (build.gdshader: UV2.y)."""
from common import *
from scipy.ndimage import map_coordinates
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
from wyrm import V, thin

def slope(fn, p, e=.08): return np.stack([fn(p + e * np.eye(3)[i]) - fn(p - e * np.eye(3)[i]) for i in range(3)], -1) / (2 * e)
def stones(fn, lo, hi, size, seed, near):
    """Беттің бойына шашылған кесектер: ортасы, жазығы."""
    r = np.random.default_rng(seed); ax = [np.arange(lo[i], hi[i] + size[i], size[i]) for i in range(3)]; c = np.stack(np.meshgrid(*ax, indexing="ij"), -1).reshape(-1, 3); c = c + r.uniform(-.48, .48, c.shape) * size
    f = fn(c); c, f = c[np.abs(f) < near], f[np.abs(f) < near]; g = slope(fn, c); l = np.maximum((g ** 2).sum(1), 1e-4); c = c - g * (f / l)[:, None]; return c, slope(fn, c), r
def break_(fn, lo, hi, big=(6.6, 3.1, 6.6), mid=(2.3, 1.15, 2.3), out=(.62, .15), tilt=(.15, .13), seed=1, dip=(.10, .06)):
    """fn: тегіс пішіннің қашықтығы. Қайтарады: кесектелген пішін. dip: қабаттардың көлбеуі."""
    L = []
    for q, (size, o, t) in enumerate(((big, out[0], tilt[0]), (mid, out[1], tilt[1]))):
        size = V(*size); c, g, r = stones(fn, lo, hi, size, seed + q, size.max() * .9); T = r.normal(0, t, (len(c), 3)); T -= g * ((T * g).sum(1) / np.maximum((g ** 2).sum(1), 1e-4))[:, None]; L.append((cKDTree(c / size), c, g, T, r.uniform(-o, o * .8, len(c)), size))
    def f(P):
        P = np.asarray(P, "f8"); s = P.shape[:-1]; Q = P.reshape(-1, 3); d = np.asarray(fn(Q), "f8").copy(); m = np.abs(d) < 3.2
        if m.any():
            X = Q[m]; e = d[m]; Y = X + np.stack([X[:, 1] * 0, X[:, 0] * dip[0] + X[:, 2] * dip[1], X[:, 1] * 0], -1)          # жарықтар бір жаққа сәл көлбеу
            (K, c, g, T, o, size), (K2, c2, g2, T2, o2, s2) = L; h, i = K.query(Y / size, k=2, workers=-1); a = i[:, 0]; w = X - c[a]
            flat = ((g[a] + T[a]) * w).sum(1); flat = np.clip(flat, e - 1.5, e + 1.5); e2 = e * .22 + flat * .78 + o[a]; gap = h[:, 1] - h[:, 0]; e2 += .75 * np.clip(1 - gap / .07, 0, 1) * (np.sin(a * 1.7 + i[:, 1]) > .1)          # ірі жарық: кесектердің арасы
            h, j = K2.query(Y / s2, k=2, workers=-1); b = j[:, 0]; w = X - c2[b]; e2 += np.clip((T2[b] * w).sum(1), -.5, .5) + o2[b] + .22 * np.clip(1 - (h[:, 1] - h[:, 0]) / .09, 0, 1); d[m] = e + (e2 - e) * np.clip((3.2 - np.abs(e)) / 1.2, 0, 1)
        return d.reshape(s)
    return f
def open_sky(F, lo, st, p, n, rays=44, floor=0., far=70.):
    """Нүктеден аспанның қаншасы көрінеді: торды сәулемен жүріп шығамыз."""
    r = np.random.default_rng(3); k = np.arange(rays) + .5; z = np.sqrt(1 - k / rays); a = k * 2.399963; D = np.stack([np.sqrt(1 - z * z) * np.cos(a), np.sqrt(1 - z * z) * np.sin(a), z], -1); O = np.zeros(len(p)); hi = np.array(F.shape) - 1.
    for s in range(0, len(p), 6000):
        q, m = p[s:s + 6000], n[s:s + 6000]; u = np.cross(m, np.where(np.abs(m[:, 1:2]) < .9, V(0, 1, 0), V(1, 0, 0))); u /= np.linalg.norm(u, axis=1, keepdims=True); w = np.cross(m, u); d = (D[None, :, 0:1] * u[:, None] + D[None, :, 1:2] * w[:, None] + D[None, :, 2:3] * m[:, None]).reshape(-1, 3); x = np.repeat(q + m * st * 1.3, rays, 0); t = np.zeros(len(x)); live = np.arange(len(x)); hit = np.zeros(len(x), bool)
        for _ in range(64):
            y = x[live] + d[live] * t[live, None]; g = (y - lo) / st; gone = ((g < 0) | (g > hi)).any(1) & (y[:, 1] > floor); v = map_coordinates(F, g.T, order=1, mode="nearest"); blk = (v < 0) | (y[:, 1] < floor); hit[live[blk & ~gone]] = True; t[live] += np.maximum(v * .8, st * .7); live = live[~(blk | gone) & (t[live] < far)]
            if not len(live): break
        O[s:s + 6000] = 1 - hit.reshape(-1, rays).mean(1)
    return O
def crag(fn, lo, hi, st, n, sky=True, **k):
    lo, hi = V(*lo), V(*hi); f = break_(fn, lo, hi, **k); ax = [np.arange(lo[i], hi[i] + st, st) for i in range(3)]; F = np.empty([len(a) for a in ax], "f4")
    for q in range(0, len(ax[2]), 16): F[:, :, q:q + 16] = f(np.stack(np.meshgrid(ax[0], ax[1], ax[2][q:q + 16], indexing="ij"), -1))
    v, t, _, _ = marching_cubes(F, 0., spacing=(st,) * 3); v, t = thin(v + lo, t[:, ::-1], n); g = slope(f, v, st * .45); g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
    #  қыры өткір қалсын: нормальді үшбұрыштың өзінен де аламыз. Үшбұрыштың бағыты тордың бәрінде бірдей, бөлек аударсақ, тесік пайда болады
    c = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    if ((c * g[t[:, 0]]).sum(1) > 0).mean() < .5: t, c = t[:, ::-1], -c
    m = np.zeros_like(v); [np.add.at(m, t[:, i], c) for i in range(3)]; m /= np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-9); g = np.where((g * m).sum(1, keepdims=True) > .2, g * .3 + m * .7, m); g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
    say("  жартас", F.shape, len(t)); o = open_sky(F[::2, ::2, ::2], lo, st * 2, v, g) if sky else np.ones(len(v)); say("  аспаны", round(float(o.mean()), 2)); return v, g, t, o
