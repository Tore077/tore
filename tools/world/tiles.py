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
def strokes(cnt, l0, l1, w, seed, h, lum, bend=.5, lr=(.2, 1.)):
    r = np.random.default_rng(seed); H3, L3 = np.pad(h, 96, "wrap"), np.pad(lum, 96, "wrap")
    for i in range(cnt):
        x, y, a, l = r.uniform(96, N + 96), r.uniform(96, N + 96), r.uniform(0, 6.28), r.uniform(l0, l1); b = r.uniform(-bend, bend); p = [(x + math.cos(a + b * t) * l * t, y + math.sin(a + b * t) * l * t) for t in (0, .35, .7, 1)]; z = i / cnt; c = float(r.uniform(*lr))
        q = [(int(u * 16), int(v * 16)) for u, v in p]
        for j in range(3): cv2.line(H3, q[j], q[j + 1], float(.25 + z * .75), w, cv2.LINE_8, 4); cv2.line(L3, q[j], q[j + 1], c * (.6 + .4 * z) * (.75 + .12 * j), w, cv2.LINE_8, 4)
    f = lambda A_: A_[96:N + 96, 96:N + 96]; return f(H3).copy(), f(L3).copy()
def main():
    a1, c1, i1 = facet(4, 1, .22); a2, c2, i2 = facet(9, 2, .16); a3, c3, i3 = facet(23, 3, .10); w = pn(4, 5, 4) * .07; r_ = pn(4, 7, 7, True, w, w); g = pn(64, 8, 4); y, x = np.mgrid[0:N, 0:N].astype("f4") / N; ly = (y + pn(3, 9, 5) * .10) * 11; f = ly % 1; lay = np.where(f < .78, f / .78, (1 - f) / .22) * (.4 + .6 * ss(-.15, .3, pn(3, 10, 3))); br = ss(.0, .3, pn(5, 14, 3)); cr = lambda c, s: (1 - ss(0, s, c)) * br
    h = a1 * .8 + a2 * .5 + a3 * .20 + r_ * .75 + lay * .42 + g * .07 - cr(c1, .05) * .22 - cr(c2, .07) * .10; cav = h - cv2.GaussianBlur(np.pad(h, 40, "wrap"), (0, 0), 9)[40:-40, 40:-40]; rock = pack("rock", h, i1 * .10 + i2 * .16 + i3 * .12 + cav * 1.6 + r_ * .5 + g * .5 + pn(3, 15, 5) * .6, 15)
    b = pn(5, 11, 4) * 5; h, l = stones(5200, 4, 46, 12, b.astype("f4")); scree = pack("scree", h, l + pn(80, 13, 3) * .25, .62)
    w = pn(5, 21, 3) * .035; y, x = np.mgrid[0:N, 0:N] / N; ph = (y + w) * 13 + pn(3, 22, 3) * .5; f = ph % 1; rp = np.where(f < .68, f / .68, (1 - f) / .32); h = ss(0, 1, rp) * .8 * (.6 + pn(4, 23, 2) * .9) + pn(128, 24, 2) * .05 + pn(16, 27, 3) * .16; rng = np.random.default_rng(3); sand = pack("sand", h, h * .5 + rng.normal(0, .22, (N, N)) + pn(8, 25, 4) * .5, 6.5)
    h = pn(6, 31, 5) * .8 + pn(40, 32, 3) * .10; sp = rng.random((N, N)) ** 60; snow = pack("snow", h, h * .6 + sp * 1.2 + rng.normal(0, .05, (N, N)), 5)
    h = np.zeros((N, N), "f4"); l = np.full((N, N), .16, "f4"); h, l = strokes(26000, 16, 58, 3, 41, h, l, .9); h2 = h + pn(6, 42, 4) * .5; grass = pack("grass", h2, l + pn(5, 43, 4) * .18, 1.5)
    h, l = np.zeros((N, N), "f4") + pn(8, 51, 4) * .3, np.full((N, N), .22, "f4") + pn(30, 52, 3) * .2; r = np.random.default_rng(5); h, l = np.pad(h, 96, "wrap"), np.pad(l, 96, "wrap")
    for i in range(15000): x_, y_, a, s = r.uniform(60, N + 130), r.uniform(60, N + 130), r.uniform(0, 180), r.uniform(5, 15); z = .15 + .85 * i / 15000; c = r.uniform(.15, 1); q = ((x_, y_), (s * 2, s * r.uniform(.7, 1.2)), a); cv2.ellipse(h, q, z, -1); cv2.ellipse(l, q, c * (.55 + .45 * z), -1); d = math.radians(a); cv2.line(l, (int(x_ - math.cos(d) * s), int(y_ - math.sin(d) * s)), (int(x_ + math.cos(d) * s), int(y_ + math.sin(d) * s)), c * .7, 1)
    h, l = h[96:N + 96, 96:N + 96].copy(), l[96:N + 96, 96:N + 96].copy(); h, l = strokes(420, 40, 95, 4, 53, h, l, .3, (.1, .5)); forest = pack("forest", h + pn(5, 54, 4) * .5, l, 1.4)
    f1, f2, k = cells(17, 61, .05); b = pn(5, 62, 6) * 4 - (1 - ss(0, .07, f2 - f1)) * .7 * ss(-.1, .2, pn(3, 66, 2)); h, l = stones(700, 2, 13, 63, b.astype("f4")); dirt = pack("dirt", h + pn(90, 64, 3) * .5, l * .55 + pn(7, 65, 6) * .9 + b * .06, .85)
    a1, c1, i1 = facet(9, 71, .10); a2, c2, i2 = facet(24, 72, .08); h = a1 * .7 + a2 * .5 - (1 - ss(0, .14, c1)) * .5 - (1 - ss(0, .2, c2)) * .2 + np.abs(pn(48, 73, 3)) * .5 + pn(8, 74, 5) * .5; lava = pack("lava", h, i1 * .3 + i2 * .4 + h * .35, 11); say("текстура")
    T = [rock, scree, sand, snow, grass, forest, dirt, lava]; from PIL import Image; Image.fromarray(np.vstack([np.hstack(T[i:i + 2]) for i in range(0, 8, 2)]), "RGBA").save(DATA / "tiles.webp", quality=93, alpha_quality=93, method=4, exact=True); S = []
    for t in T: n = t[..., :2] / 255. * 2 - 1; nz = np.sqrt(np.clip(1 - (n ** 2).sum(-1), 0, 1)); s = np.clip(n[..., 0] * -.5 + n[..., 1] * -.5 + nz * .7, 0, 1.3); S.append(np.clip(t[..., 3] * s, 0, 255).astype("u1")[:512, :512])
    cv2.imwrite("/tmp/tiles.png", np.vstack([np.hstack(S[:4]), np.hstack(S[4:])])); say("дайын", round((DATA / "tiles.webp").stat().st_size / 1e6, 1), "МБ")
if __name__ == "__main__": main()
