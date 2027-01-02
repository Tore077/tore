"""Үйдің материалдары: сабан шатыр, дала тасы, кесме тас, тақтай, жаңқа шатыр, сылақ, сабанның шеті, бөрене.
Екі сурет: walls.webp (түсі + биіктігі) пен walls_n.webp (нормаль, көлеңке, бұдыры). Көру: python3 tools/world/walls.py, суреті /tmp/walls.png"""
from detail import *
def lab(h): return np.asarray([int(h[i:i + 2], 16) / 255. for i in (0, 2, 4)], "f4")
def mix(a, b, t): t = np.asarray(t, "f4"); t = t[..., None] if t.ndim else t; return a * (1 - t) + b * t
def blur(a, s): return cv2.GaussianBlur(np.pad(a.astype("f4"), [(64, 64), (64, 64)] + [(0, 0)] * (a.ndim - 2), "wrap"), (0, 0), s)[64:-64, 64:-64]
def ramp(t, *c): t = np.clip(t, 0, .9999) * (len(c) - 1); i = t.astype(int); c = np.stack([lab(q) if isinstance(q, str) else np.asarray(q, "f4") for q in c]); return mix(c[i], c[i + 1], (t - i))
def shade(h, s, k): return np.clip(1 + (h - blur(h, s)) * k, .30, 1.25)
def straws(n, crs, seed, l0, l1, w, spread, clump, cols, ends=True):
    """Сабан: әр түйірі бөлек сызық. Төменгі ұшы үстіңгі қабатта, сондықтан қабаттың шеті жыртық болып көрінеді."""
    r = np.random.default_rng(seed); m = 200; H_ = np.full((N + 2 * m, N + 2 * m), -.2, "f4"); C_ = np.zeros((N + 2 * m, N + 2 * m, 3), "f4") + lab("2a2116"); S = []
    ck = r.uniform(-1, 1, (crs, clump)); cd = r.normal(0, spread * .7, (crs, clump)); ct = r.uniform(0, 1, (crs, clump)); cy = r.uniform(-1, 1, (crs, clump))
    for i in range(n):
        c = int(r.integers(0, crs)); b = int(r.integers(0, clump)); x = (b + .5 + r.normal(0, .42)) / clump * N + (c % 2) * N / clump * .5; ln = r.uniform(l0, l1); a = cd[c, b] + r.normal(0, spread); end = (c + 1) / crs * N + ck[c, b] * 82 + r.normal(0, 24) + (r.uniform(-1, 0) ** 3) * 60
        S.append((x, end, a, ln, c, b, r.random(), r.random()))
    P = []
    for x, e, a, ln, c, b, q1, q2 in S:
        k = 6; t = np.linspace(0, 1, k + 1); bow = (q2 - .5) * 7; xs = x - np.sin(a) * ln * (1 - t) + bow * np.sin(t * 3.14); ys = e - np.cos(a) * ln * (1 - t); z0 = q1 * .22 + ct[c, b] * .10
        for j in range(k): P.append((t[j] * .72 + z0 + (.06 if j == k - 1 else 0), xs[j], ys[j], xs[j + 1], ys[j + 1], q2, ct[c, b], j, q1))
    P.sort(); pal = [lab(q) for q in cols]
    for z, x0, y0, x1, y1, q, cc, j, q1 in P:
        g = np.clip(.5 * q + .5 * cc, 0, .999) * (len(pal) - 1); i = int(g); col = pal[i] + (pal[i + 1] - pal[i]) * (g - i); lum = (.66 + .36 * z) * (.76 + .46 * q1); col = col * lum * (1.12 if j == 5 else 1); ww = w + (q1 > .72)
        for ox in (0, N, -N):
            for oy in (0, N, -N):
                X, Y_ = x0 + ox + m, y0 + oy + m
                if -90 < X < N + 2 * m + 90 and -90 < Y_ < N + 2 * m + 90: a, b = (int(X * 16), int(Y_ * 16)), (int((x1 + ox + m) * 16), int((y1 + oy + m) * 16)); cv2.line(H_, a, b, float(z), ww, cv2.LINE_8, 4); cv2.line(C_, a, b, tuple(map(float, col)), ww, cv2.LINE_AA, 4)
    f = lambda a: a[m:-m, m:-m].copy(); return f(H_), f(C_)
def thatch():
    h, c = straws(30000, 4, 301, 150, 330, 2, .050, 38, ("5c4d33", "7a6741", "8f7a4e", "9d875b", "786a4e", "686253", "877248"))
    c = c * shade(h, 9, .60)[..., None]; h = blur(h, .6) + pn(5, 302, 4) * .22; g = pn(4, 303, 5); moss = ss(.20, .55, g) * .34; damp = ss(.0, .5, pn(3, 304, 4))
    c = mix(c, c.mean(-1, keepdims=True) * lab("b8ac90") * 1.35, .25 + .35 * damp) * .92; c = mix(c, (c.mean(-1, keepdims=True) * 1.25 + .03) * lab("7c7c48"), moss); return c, h, .95, 2.8
def straw_end():
    """Шатырдың кесілген шеті: сабанның дөңгелек ұштары."""
    r = np.random.default_rng(311); h = np.zeros((N, N), "f4"); c = np.zeros((N, N, 3), "f4") + lab("3a2d1c"); pal = [lab(q) for q in ("7d6a45", "94804f", "a8925f", "74633f", "8a7853", "685a3e")]
    for i in range(26000):
        x, y, z = r.uniform(0, N), r.uniform(0, N), i / 26000; s = r.uniform(3.0, 6.2); a = r.uniform(0, 180); e = r.uniform(.55, 1); col = pal[r.integers(0, 6)] * (.60 + .45 * z) * r.uniform(.80, 1.12)
        for ox in (0, N, -N):
            for oy in (0, N, -N):
                X_, Y_ = x + ox, y + oy
                if -8 < X_ < N + 8 and -8 < Y_ < N + 8: q = ((X_, Y_), (s * 2, s * 2 * e), a); cv2.ellipse(h, q, float(.2 + .8 * z), -1); cv2.ellipse(c, q, tuple(map(float, col)), -1); cv2.ellipse(c, ((X_, Y_), (s * .9, s * .9 * e), a), tuple(map(float, col * .62)), -1)
    c = c * shade(h, 6, .45)[..., None]; return c, h * .8 + pn(4, 312, 3) * .3, .97, 2.2
def relax(n, seed, ax, it=7):
    """Тастың орындары: бір-біріне тығыз, бірақ қатар емес. ax: тастың ені биіктігінен қанша есе үлкен."""
    r = np.random.default_rng(seed); p = r.random((n, 2)); g = 160; yy, xx = np.mgrid[0:g, 0:g] / g; w = r.uniform(.55, 1.6, n)
    for _ in range(it):
        dx = (xx[..., None] - p[:, 0] + .5) % 1 - .5; dy = (yy[..., None] - p[:, 1] + .5) % 1 - .5; k = ((dx / ax) ** 2 + dy ** 2) ** .5 / w; k = k.argmin(-1).ravel(); c = np.maximum(np.bincount(k, minlength=n), 1); q = np.arange(g * g); p[:, 0] = (p[:, 0] + np.bincount(k, dx.reshape(-1, n)[q, k], n) / c) % 1; p[:, 1] = (p[:, 1] + np.bincount(k, dy.reshape(-1, n)[q, k], n) / c) % 1
    return p, w
@nb.njit(parallel=True, cache=True)
def vorw(n, px, py, w, ax, wx, wy):
    f1, f2, id_ = np.zeros((n, n), np.float32), np.zeros((n, n), np.float32), np.zeros((n, n), np.int32); m = len(px)
    for i in nb.prange(n):
        for j in range(n):
            x, y = j / n + wx[i, j], i / n + wy[i, j]; a = b = 1e9; k = 0
            for q in range(m):
                dx = (x - px[q] + .5) % 1. - .5; dy = (y - py[q] + .5) % 1. - .5; d = (abs(dx / ax) ** 2.6 + abs(dy) ** 2.6) ** (1 / 2.6) / w[q]
                if d < a: b = a; a = d; k = q
                elif d < b: b = d
            f1[i, j], f2[i, j], id_[i, j] = a, b, k
    return f1, f2, id_
def field(n, seed, ax, warp, gap, rnd):
    """Тас қалау: тастың пішіні, шеті, нөмірі."""
    p, w = relax(n, seed, ax); wx, wy = pn(9, seed + 1, 4) * warp, pn(9, seed + 2, 4) * warp; f1, f2, k = vorw(N, p[:, 0], p[:, 1], w, ax, wx.astype("f8"), wy.astype("f8")); e = (f2 - f1) * n ** .5; r = np.random.default_rng(seed + 3); a, s = r.uniform(0, 6.28, n), r.uniform(0, 1, n); dx = ((X - p[k, 0] + .5) % 1 - .5) * n ** .5; dy = ((Y - p[k, 1] + .5) % 1 - .5) * n ** .5
    return ss(gap, gap + rnd, e), e, k, (dx * np.cos(a[k]) + dy * np.sin(a[k])) * (s[k] - .3), r
def stone_skin(seed, k, n, r, cols, var=.16):
    """Тастың беті: түйірі, жарығы, қынасы, әрқайсысының өз түсі."""
    t = r.random(n); q = r.uniform(1 - var, 1 + var, n); c = ramp(t, *cols)[k] * q[k][..., None]; g1, g2 = pn(34, seed, 5), pn(130, seed + 1, 2); v = pn(7, seed + 2, 6, True, pn(4, seed + 3, 3) * .05, 0.); c = c * (1 + g1[..., None] * .55 + g2[..., None] * .22); c = mix(c, c * lab("b89c78") * 1.25, ss(.1, .5, pn(11, seed + 4, 4)) * .55); lich = ss(.30, .46, pn(24, seed + 5, 5) + pn(5, seed + 6, 2) * .5); c = mix(c, lab("a9aa92") * (1 + g2[..., None] * .4), lich * .55); return c, g1 * .22 + g2 * .05 - ss(.82, .97, v) * .22 + lich * .03
def rubble():
    m, e, k, tilt, r = field(74, 321, 1.55, .012, .055, .30); n = 74; c, s = stone_skin(322, k, n, r, ("6d675d", "8a8276", "9a8f7c", "7a7873", "a3957c", "857a68", "5e5c58")); chip = pn(17, 328, 5); h = m ** .55 * (.95 + r.uniform(-.16, .16, n)[k]) + tilt * .30 * m + s * m + chip * .16 * m
    mt = pn(60, 329, 4); mo = ramp(.5 + mt * .9, "4d4335", "6a5d49", "857760"); h = np.where(m > .02, h, 0) + (1 - ss(0, .25, m)) * (.10 + mt * .10); c = mix(mo * .82, c, ss(.02, .20, m)); moss = ss(.20, .6, pn(5, 330, 5) + (1 - m) * .26) * ss(1.2, .5, h) * .7; c = mix(c, lab("474d28") * (.75 + pn(110, 331, 2)[..., None] * .9), moss * .60); h = h + moss * (.05 + pn(120, 332, 2) * .08); return c * shade(h, 12, .55)[..., None], h, .92, 7.5
def ashlar():
    n = 9; u, w, v, id_ = rows(n, 5, 161, .30); e = np.minimum(np.minimum(u, 1 - u) * w * n * 1.0, np.minimum(v, 1 - v)) + pn(26, 163, 4) * .050 + pn(7, 164, 2) * .03; m = ss(.030, .15, e); q = (np.floor(id_ * 9999) % 97).astype(int); r = np.random.default_rng(341); c, s = stone_skin(342, q, 97, r, ("8b857a", "9c9586", "a89d88", "8f8c86", "b0a48c", "938873"), .11)
    r2, r3 = (id_ * 57.3) % 1, (id_ * 131.7) % 1; tilt = (u - .5) * (r2 - .5) * .4 + (v - .5) * (r3 - .5) * .4; chis = np.abs(pa(60, 24, 343, 3)); pit = ss(.18, .5, pn(38, 165, 3)); mt = pn(70, 344, 3); h = m ** .6 * (1 + id_ * .22) + tilt * m + (s * .8 - pit * .12 - chis * .06) * m + (1 - m) * mt * .08; c = c * (1 - pit[..., None] * .16) * (1 - chis[..., None] * .18); c = mix(ramp(.5 + mt, "5a5144", "7a6f5d", "8c806b") * .85, c, ss(.03, .22, m)); run = ss(.05, .6, pa(26, 2, 345, 4)); c = c * (1 - run[..., None] * .20); return c * shade(h, 11, .5)[..., None], h, .90, 6.5
def plank():
    h, l, _ = wood(); m = 7; k = np.floor(X * m).astype(int) % m; r = np.random.default_rng(351); t = r.random(m)[k]; l = (l - l.mean()) / l.std(); c = ramp(np.clip(.46 + l * .17 + (t - .5) * .5, 0, 1), "2a2019", "4a3a2c", "6b5742", "857058", "9b8a72"); g = ss(-.1, .5, pn(4, 352, 4) + pa(18, 2, 353, 3) * .5); c = mix(c, c.mean(-1, keepdims=True) * lab("b9b6ac") * 1.45, .18 + g * .40); return c, h, .86, 4.2
def shingle():
    h, l, _ = roof(); u, w, v, id_ = rows(14, 11, 181, .28); l = (l - l.mean()) / l.std(); c = ramp(np.clip(.45 + l * .15 + (id_ - .5) * .5, 0, 1), "2b231d", "4b3c31", "6a5646", "7d6d5c", "8f8475"); g = ss(.02, .5, pn(5, 361, 5)); c = mix(c, lab("5a6238") * (.7 + pn(90, 362, 3)[..., None]), ss(.10, .5, pn(6, 363, 5) - v * .12) * .60); return mix(c, c.mean(-1, keepdims=True) * lab("b4b3ae") * 1.4, g * .4), h, .90, 5.0
def daub():
    """Сылақ: қолмен жағылған, жарығы бар, сабан қосылған."""
    f1, f2, k = cells(7, 371, .10); cr = (1 - ss(0, .016, f2 - f1)) * ss(.0, .3, pn(3, 372, 4)); tr = pa(7, 5, 373, 4); g = pn(90, 374, 3); st = strokes(300, 10, 34, 1, 375, np.zeros((N, N), "f4"), np.zeros((N, N), "f4"), .8, (.5, 1.))[1]; h = tr * .75 + pn(5, 376, 4) * .6 + g * .10 - cr * .45 + np.abs(pn(16, 377, 3)) * .25; c = ramp(np.clip(.55 + pn(3, 378, 5) * .8 + g * .22 + tr * .25, 0, 1), "a08f73", "bdae92", "cdc1a8", "d8cfba"); c = mix(c, lab("8b7552"), st * .45); drip = ss(.15, .7, pa(20, 2, 379, 4)); return c * (1 - cr[..., None] * .55) * (1 - drip[..., None] * .16), h, .94, 5.0
def log():
    """Бөрене мен арқалық: бойлай жарылған, күнге сұрланған."""
    b = pa(3, 2, 381, 3) * .10; f = pa(120, 5, 382, 3); s = pa(34, 3, 383, 4); cr = ss(.50, .72, pa(26, 2, 384, 3) + b) ; h = f * .22 + s * .55 - cr * .95 + pn(6, 385, 4) * .3; c = ramp(np.clip(.52 + s * .5 + f * .34, 0, 1), "33271d", "55432f", "756048", "8f7b60"); c = mix(c, c.mean(-1, keepdims=True) * lab("bcb8ac") * 1.45, .20 + .4 * ss(-.1, .5, pn(4, 386, 4))); return c * (1 - cr[..., None] * .62), h, .88, 3.6
ALL2 = dict(thatch=thatch, rubble=rubble, ashlar=ashlar, plank=plank, shingle=shingle, daub=daub, straw_end=straw_end, log=log)
def bake(name):
    c, h, ro, k = ALL2[name](); h = h.astype("f4"); lo, hi = np.quantile(h, (.002, .998)); gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k; n = 1 / np.sqrt(gx * gx + gy * gy + 1); H1 = np.clip((h - lo) / (hi - lo), 0, 1); ao = np.clip(1 + (h - blur(h, 14)) / (hi - lo) * 1.5 + (h - blur(h, 4)) / (hi - lo) * 1.2, 0, 1); lum = c.mean(-1); lum = (lum - lum.mean()) / max(lum.std(), 1e-6); rg = np.clip(ro - lum * .035 - (1 - ao) * .02, 0, 1)
    q = lambda a: np.clip(a * 255 + .5, 0, 255).astype("u1"); say(name, "түсі", np.round(c.mean((0, 1)), 2)); return q(np.dstack([c, H1])), q(np.dstack([.5 - gx * n * .5, .5 - gy * n * .5, ao, rg]))
def main():
    from concurrent.futures import ProcessPoolExecutor
    from PIL import Image
    with ProcessPoolExecutor(4) as ex: R = list(ex.map(bake, ALL2))
    for j, f in enumerate(("walls", "walls_n")): T = [r[j] for r in R]; Image.fromarray(np.vstack([np.hstack(T[i:i + 2]) for i in range(0, 8, 2)]), "RGBA").save(DATA / f"{f}.webp", quality=93, alpha_quality=93, method=4, exact=True)
    S = []
    for a, b in R: n = b[..., :2] / 255. * 2 - 1; nz = np.sqrt(np.clip(1 - (n ** 2).sum(-1), 0, 1)); s = np.clip(n[..., 0] * -.45 + n[..., 1] * -.55 + nz * .75, 0, 1.4) * (b[..., 2] / 255.); S.append(np.clip(a[..., :3][..., ::-1] * s[..., None] * 1.25, 0, 255).astype("u1"))
    cv2.imwrite("/tmp/walls.png", np.vstack([np.hstack(S[:4]), np.hstack(S[4:])])); say("дайын")
if __name__ == "__main__": main()
