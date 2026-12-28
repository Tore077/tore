"""Жер текстуралары: тас, қиыршық, құм, қар, шөп, орман, топырақ, лава. Бәрі есептеп шығарылады, жиегі жалғасады.
Әр сурет RGBA: нормаль x, нормаль y, биіктік, жарықтық."""
from common import *
import numba as nb
N = 1024
def pn(f, seed, o=1, ridge=False, wx=0., wy=0.):
    """Периодты шу: f рет қайталанады, жиегі жалғасады."""
    y, x = np.mgrid[0:N, 0:N].astype("f4") / N; t, a, s = 0, 1., 0
    for i in range(o):
        F = f * 2 ** i; r = np.random.default_rng(seed + i); g = r.uniform(0, 2 * np.pi, (F, F)); gx, gy = np.cos(g).astype("f4"), np.sin(g).astype("f4"); X, Y = (x + wx) * F, (y + wy) * F; xi, yi = np.floor(X).astype(int), np.floor(Y).astype(int); u, v = X - xi, Y - yi; q = lambda t: t * t * t * (t * (t * 6 - 15) + 10); d = lambda a, b: gx[(yi + b) % F, (xi + a) % F] * (u - a) + gy[(yi + b) % F, (xi + a) % F] * (v - b); U, V = q(u), q(v); n = (d(0, 0) * (1 - U) + d(1, 0) * U) * (1 - V) + (d(0, 1) * (1 - U) + d(1, 1) * U) * V; n = n * 1.5; t = t + a * ((1 - 2 * np.abs(n)) if ridge else n); s += a; a *= .5
    return (t / s).astype("f4")
@nb.njit(parallel=True, cache=True)
def vor(n, c, px, py, wx, wy):
    f1, f2, id_ = np.zeros((n, n), np.float32), np.zeros((n, n), np.float32), np.zeros((n, n), np.int32)
    for i in nb.prange(n):
        for j in range(n):
            x, y = (j / n + wx[i, j]) * c, (i / n + wy[i, j]) * c; a, b = int(np.floor(x)), int(np.floor(y)); m1 = m2 = 1e9; k = 0
            for v in range(b - 1, b + 2):
                for u in range(a - 1, a + 2):
                    q = (v % c) * c + (u % c); d = ((u + px[q] - x) ** 2 + (v + py[q] - y) ** 2) ** .5
                    if d < m1: m2 = m1; m1 = d; k = q
                    elif d < m2: m2 = d
            f1[i, j], f2[i, j], id_[i, j] = m1, m2, k
    return f1, f2, id_
def cells(c, seed, warp=.0):
    r = np.random.default_rng(seed); wx, wy = pn(6, seed + 50, 3) * warp, pn(6, seed + 60, 3) * warp; return vor(N, c, r.random(c * c), r.random(c * c), wx.astype("f8"), wy.astype("f8"))
def facet(c, seed, warp):
    r = np.random.default_rng(seed + 9); f1, f2, k = cells(c, seed, warp); a = r.uniform(0, 6.28, c * c); s = r.uniform(.2, 1, c * c); y, x = np.mgrid[0:N, 0:N] / N * c; rr = np.random.default_rng(seed); px, py = rr.random(c * c), rr.random(c * c); dx = (x - (k % c + px[k]) + c / 2) % c - c / 2; dy = (y - (k // c + py[k]) + c / 2) % c - c / 2; return (dx * np.cos(a[k]) + dy * np.sin(a[k])) * s[k] + r.uniform(-.5, .5, c * c)[k], f2 - f1, r.random(c * c)[k]
def pack(name, h, lum, k):
    h = h.astype("f4"); gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k; n = 1 / np.sqrt(gx * gx + gy * gy + 1); q = lambda a: np.clip((a - a.min()) / (np.quantile(a, .998) - a.min()), 0, 1); l = lum - lum.mean(); l = np.clip(.5 + l / (l.std() * 5.5), 0, 1); o = np.dstack([.5 - gx * n * .5, .5 - gy * n * .5, q(h), l]); o = np.clip(o * 255 + .5, 0, 255).astype("u1"); np.save(CACHE / f"tile_{name}.npy", o); return o
def stones(cnt, lo, hi, seed, base):
    """Домалақ тастар: ірісі астында, ұсағы үстінде."""
    r = np.random.default_rng(seed); h = base.copy(); lum = np.zeros((N, N), "f4") + .3; sz = np.sort(r.uniform(0, 1, cnt) ** 2.2)[::-1] * (hi - lo) + lo
    for s in sz:
        cx, cy, a = r.integers(0, N), r.integers(0, N), r.uniform(0, 3.14); e = r.uniform(.6, 1); m = int(s) + 2; yy, xx = np.mgrid[-m:m + 1, -m:m + 1].astype("f4"); u, v = (xx * math.cos(a) + yy * math.sin(a)) / s, (-xx * math.sin(a) + yy * math.cos(a)) / (s * e); q = (np.abs(u) ** 2.6 + np.abs(v) ** 2.6); z = np.sqrt(np.clip(1 - q, 0, 1)) * s * .55; ys, xs = (np.arange(-m, m + 1) + cy) % N, (np.arange(-m, m + 1) + cx) % N; ix = np.ix_(ys, xs); H_ = h[ix]; b = H_[m, m] * .55 + s * .10; k = (z + b > H_) & (q < 1); H_[k] = (z + b)[k]; h[ix] = H_; L = lum[ix]; L[k] = r.uniform(.25, 1) + (z[k] / (s * .55)) * .18; lum[ix] = L
    return h, lum
def wraps(x, y, m=96):
    """Жиекке жақын сызықты арғы шетіне де саламыз: әйтпесе текстураның жігі қара жолақ болып көрінеді."""
    return [(a, b) for a in (-N, 0, N) for b in (-N, 0, N) if 0 <= x + a < N + 2 * m and 0 <= y + b < N + 2 * m]
def strokes(cnt, l0, l1, w, seed, h, lum, bend=.5, lr=(.2, 1.)):
    r = np.random.default_rng(seed); H3, L3 = np.pad(h, 96, "wrap"), np.pad(lum, 96, "wrap")
    for i in range(cnt):
        x, y, a, l = r.uniform(96, N + 96), r.uniform(96, N + 96), r.uniform(0, 6.28), r.uniform(l0, l1); b = r.uniform(-bend, bend); p = [(x + math.cos(a + b * t) * l * t, y + math.sin(a + b * t) * l * t) for t in (0, .35, .7, 1)]; z = i / cnt; c = float(r.uniform(*lr))
        q = [(int(u * 16), int(v * 16)) for u, v in p]
        for ox, oy in wraps(x, y):
            for j in range(3): e0, e1 = ((k[0] + ox * 16, k[1] + oy * 16) for k in q[j:j + 2]); cv2.line(H3, e0, e1, float(.25 + z * .75), max(1, w - (j == 2)), cv2.LINE_8, 4); cv2.line(L3, e0, e1, c * (.6 + .4 * z) * (.62 + .20 * j), max(1, w - (j == 2)), cv2.LINE_8, 4)
    f = lambda A_: A_[96:N + 96, 96:N + 96]; return f(H3).copy(), f(L3).copy()
def main():
    b = pn(5, 11, 4) * 5; h, l = stones(5200, 4, 46, 12, b.astype("f4")); scree = pack("scree", h, l + pn(80, 13, 3) * .25, .62)
    h = np.zeros((N, N), "f4"); l = np.full((N, N), .16, "f4"); h, l = strokes(26000, 16, 58, 3, 41, h, l, .9); h2 = h + pn(6, 42, 4) * .5; h2, l = (cv2.GaussianBlur(np.pad(q, 8, "wrap"), (0, 0), .7)[8:-8, 8:-8] for q in (h2, l)); grass = pack("grass", h2, l + pn(5, 43, 4) * .18, 1.5)
    h, l = np.zeros((N, N), "f4") + pn(8, 51, 4) * .3, np.full((N, N), .22, "f4") + pn(30, 52, 3) * .2; r = np.random.default_rng(5); h, l = np.pad(h, 96, "wrap"), np.pad(l, 96, "wrap")
    for i in range(15000):          # жапырақ
        x, y, a, s = r.uniform(96, N + 96), r.uniform(96, N + 96), r.uniform(0, 180), r.uniform(5, 15); z = .15 + .85 * i / 15000; c = r.uniform(.15, 1); rt = r.uniform(.7, 1.2); d = math.radians(a); u, v = math.cos(d) * s, math.sin(d) * s
        for ox, oy in wraps(x, y): X, Y = x + ox, y + oy; q = ((X, Y), (s * 2, s * rt), a); cv2.ellipse(h, q, z, -1); cv2.ellipse(l, q, c * (.55 + .45 * z), -1); cv2.line(l, (int(X - u), int(Y - v)), (int(X + u), int(Y + v)), c * .7, 1)
    h, l = h[96:N + 96, 96:N + 96].copy(), l[96:N + 96, 96:N + 96].copy(); h, l = strokes(420, 40, 95, 4, 53, h, l, .3, (.1, .5)); forest = pack("forest", h + pn(5, 54, 4) * .5, l, 1.4)
    a1, c1, i1 = facet(9, 71, .10); a2, c2, i2 = facet(24, 72, .08); h = a1 * .7 + a2 * .5 - (1 - ss(0, .14, c1)) * .5 - (1 - ss(0, .2, c2)) * .2 + np.abs(pn(48, 73, 3)) * .5 + pn(8, 74, 5) * .5; lava = pack("lava", h, i1 * .3 + i2 * .4 + h * .35, 11); say("текстура")
    import detail; rock, snow, dirt, sand = (detail.make(k) for k in ("rock", "snow", "dirt", "sand"))          # жаңа түрі detail.py ішінде
    T = [rock, scree, sand, snow, grass, forest, dirt, lava]; from PIL import Image; Image.fromarray(np.vstack([np.hstack(T[i:i + 2]) for i in range(0, 8, 2)]), "RGBA").save(DATA / "tiles.webp", quality=93, alpha_quality=93, method=4, exact=True); S = []
    for t in T: n = t[..., :2] / 255. * 2 - 1; nz = np.sqrt(np.clip(1 - (n ** 2).sum(-1), 0, 1)); s = np.clip(n[..., 0] * -.5 + n[..., 1] * -.5 + nz * .7, 0, 1.3); S.append(np.clip(t[..., 3] * s, 0, 255).astype("u1")[:512, :512])
    cv2.imwrite("/tmp/tiles.png", np.vstack([np.hstack(S[:4]), np.hstack(S[4:])])); say("дайын", round((DATA / "tiles.webp").stat().st_size / 1e6, 1), "МБ")
if __name__ == "__main__": main()
