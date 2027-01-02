"""Пырақтың терісі: бүйірінен түсірілген екі сурет. at_n: бедері (ny, nz), көлеңкесі, беттің тереңдігі x; at_c: түсі.
Пішіні at.py ішіндегі формуладан алынады, үстіне жүннің бағыты, тамыр, сіңір, қатпар салынады. Бөтен фото жоқ. python3 tools/world/at_teri.py [өлшемі]"""
import sys, cv2, numpy as np
from multiprocessing import get_context
import at
from at import V, H, ss, way, DATA
Z0, Y1, SPAN = -1.75, 2.95, 3.10          # суреттің шеті: coat.gdshader ішінде де осы
body = lambda P: at.fn(P, False)
def grid(n): a = (np.arange(n) + .5) / n * SPAN; z, y = np.meshgrid(Z0 + a, Y1 - a); return y, z
def march(a):
    y, z, x0, it, top = a; x = x0.copy(); live = x > -1
    for _ in range(it):
        f = body(np.stack([x, y, z], -1)); x = x - np.clip(f, -.02, .06) * .85
    return x, np.abs(body(np.stack([x, y, z], -1)))
def shape(a):          # беттің нормалі мен көлеңкесі
    x, y, z = a; P = np.stack([x, y, z], -1); n = at.grad(body, P, .0022); return n
def dark(a):
    x, y, z, n = a; P = np.stack([x, y, z], -1); o = np.zeros(len(P)); r = np.random.default_rng(1); W = 0
    for d, w in ((.012, 1.), (.03, .8), (.07, .65), (.15, .5), (.30, .35)): o += w * np.clip(1 - body(P + n * d) / d, 0, 1); W += w
    a1 = 1 - o / W; u = r.normal(size=(10, 3)); u /= np.linalg.norm(u, axis=1, keepdims=True); s = 0.
    for q in u:
        d = n * 1.05 + q; d /= np.linalg.norm(d, axis=1, keepdims=True); hit = np.ones(len(P))
        for t in (.05, .12, .26, .5): hit = np.minimum(hit, np.clip(body(P + d * t) / (t * .35), 0, 1))
        s = s + hit
    return np.stack([a1, s / 10], -1)
def par(pool, f, arr, *k, n=16): m = len(arr[0]); c = np.array_split(np.arange(m), n); R = pool.map(f, [tuple(q[i] for q in arr) + k for i in c]); return tuple(np.concatenate([r[j] for r in R]) for j in range(len(R[0]))) if isinstance(R[0], tuple) else np.concatenate(R)
def spread(a, ok):          # пішіннің сыртын жақын нүктенің мәнімен толтыру
    from scipy.ndimage import distance_transform_edt as E
    i = E(~ok, return_distances=False, return_indices=True); return a[i[0], i[1]]
def flow(y, z):          # жүннің жатқан бағыты (y, z)
    D = lambda a, b: np.array([a, b], float) / np.hypot(a, b); u = (z - at.O_[2]) * at.U_[2] + (y - at.O_[1]) * at.U_[1]; v = (z - at.O_[2]) * at.W_[2] + (y - at.O_[1]) * at.W_[1]
    F = np.zeros(y.shape + (2,)) + D(-.34, 1); F += (D(-1, .55) - D(-.34, 1)) * ss(-.25, -.60, z)[..., None]          # денесі: артқа, кеуде мен мойын: төмен
    neck = ss(1.72, 1.95, y - .5 * (z + .5)) * ss(-.35, -.6, z); F += (D(-.9, .75) - F) * neck[..., None]; F += (D(-1, .12) - F) * ss(1.22, 1.02, y)[..., None]; hd = ss(.02, .10, u) * ss(-.34, -.24, v) * (y > 1.7); F += (D(at.U_[1], at.U_[2]) * .9 + D(at.W_[1], at.W_[2]) * -.35 - F) * hd[..., None]
    F += (D(-.55, 1) - F) * (ss(.40, .75, z) * ss(1.2, 1.5, y))[..., None] * .7; w = cv2.GaussianBlur(np.random.default_rng(3).normal(size=y.shape).astype("f4"), (0, 0), y.shape[0] / 60); w = w / w.std() * .16; c, s = np.cos(w), np.sin(w); F = np.stack([F[..., 0] * c - F[..., 1] * s, F[..., 0] * s + F[..., 1] * c], -1); return F / np.linalg.norm(F, axis=-1, keepdims=True), hd
def combed(F, n, steps, seed, fat=1.):          # жүн: ақ шу бағыт бойымен созылады
    r = np.random.default_rng(seed).normal(size=(n, n)).astype("f4"); r = cv2.GaussianBlur(r, (0, 0), fat) if fat > .3 else r; j, i = np.meshgrid(np.arange(n, dtype="f4"), np.arange(n, dtype="f4")); o = r.copy(); dx, dy = F[..., 1].astype("f4"), -F[..., 0].astype("f4")
    for sg in (1, -1):
        px, py = j.copy(), i.copy()
        for _ in range(steps): fx = cv2.remap(dx, px, py, cv2.INTER_LINEAR); fy = cv2.remap(dy, px, py, cv2.INTER_LINEAR); px += fx * sg; py += fy * sg; o += cv2.remap(r, px, py, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    return o / o.std()
def curve(pts, k=14):          # нүктелерден тегіс қисық
    from scipy.interpolate import PchipInterpolator
    p = np.array(pts, float); l = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]; return PchipInterpolator(l, p)(np.linspace(0, l[-1], k * (len(p) - 1)))
def line(hm, pts, wd, am, n, wob=0., seed=0, flat=False):          # hm: бедер картасы; pts: (z, y); wd, am метр
    q = curve(pts); r = np.random.default_rng(seed); m = len(q); t = np.linspace(0, 1, m); q = q + np.stack([np.sin(t * 19 + r.random() * 6) + .6 * np.sin(t * 41 + r.random() * 6), np.sin(t * 23 + r.random() * 6) + .6 * np.sin(t * 37 + r.random() * 6)], 1) * wob
    px = np.stack([(q[:, 0] - Z0) / SPAN * n - .5, (Y1 - q[:, 1]) / SPAN * n - .5], 1); w = wd / SPAN * n; a, b = np.maximum(px.min(0) - 5 * w, 0).astype(int), np.minimum(px.max(0) + 5 * w + 1, n).astype(int); j, i = np.meshgrid(np.arange(a[0], b[0]), np.arange(a[1], b[1])); P = np.stack([j, i], -1).astype(float); d = np.full(j.shape, 1e9); T = np.zeros(j.shape)
    for k in range(m - 1): u = px[k + 1] - px[k]; s = np.clip(((P - px[k]) @ u) / max(u @ u, 1e-9), 0, 1); e = np.linalg.norm(P - px[k] - s[..., None] * u, axis=-1); c = e < d; d[c] = e[c]; T[c] = (k + s[c]) / (m - 1)
    f = np.exp(-(d / w) ** (4 if flat else 2)) * (1 if flat else np.clip(np.minimum(T, 1 - T) * 7, 0, 1)); hm[a[1]:b[1], a[0]:b[0]] += am * f
def hd(u, v): p = H(0, u, v); return (p[2], p[1])
def relief(n):
    h = np.zeros((n, n))
    for i, (p, w, a) in enumerate([          # тамырлар
        ([hd(.30, -.045), hd(.37, -.030), hd(.44, -.040), hd(.52, -.020)], .0036, .0022), ([hd(.37, -.030), hd(.42, .000), hd(.50, .010), hd(.58, .004)], .0030, .0018), ([hd(.25, -.16), hd(.33, -.115), hd(.37, -.07)], .0040, .0022), ([hd(.16, .050), hd(.20, .075), hd(.28, .060)], .0026, .0014),
        ([(-.93, 2.06), (-.88, 1.86), (-.82, 1.66)], .011, -.0045), ([(-.30, 1.30), (-.10, 1.20), (.14, 1.17), (.36, 1.22)], .0050, .0030), ([(-.02, 1.19), (.08, 1.26), (.20, 1.30)], .0038, .0018), ([(-.58, 1.20), (-.60, 1.06), (-.57, .92), (-.55, .78)], .0044, .0028), ([(-.60, 1.06), (-.54, .98), (-.50, .88)], .0034, .0020),
        ([(.62, 1.34), (.68, 1.20), (.66, 1.06), (.74, .92), (.84, .78)], .0046, .0028), ([(.66, 1.06), (.60, .98), (.62, .88)], .0034, .0018), ([(.92, .50), (.89, .38), (.872, .28)], .0030, .0016), ([(-.508, .52), (-.506, .40), (-.505, .28)], .0030, .0016), ([(-.56, 1.62), (-.48, 1.50), (-.46, 1.36)], .0042, .0018)]): line(h, p, w, a * .62, n, .0012, i)
    for i, (p, w, a) in enumerate([          # қатпарлар: шап, шынтақ, мойын түбі, жақтың арты, тізе мен тілерсек
        ([(.42, 1.54), (.49, 1.40), (.51, 1.26), (.47, 1.16)], .040, -.008), ([(-.34, 1.28), (-.37, 1.16), (-.43, 1.07)], .020, -.007), ([(-.58, 1.93), (-.52, 1.78), (-.50, 1.66)], .016, -.005), ([(-1.02, 2.30), (-.99, 2.20), (-1.02, 2.11)], .007, -.004), ([(-1.00, 2.33), (-.965, 2.22), (-.985, 2.10)], .006, -.003),
        ([(-.57, .175), (-.53, .168), (-.48, .178)], .004, -.0016), ([(.81, .172), (.85, .165), (.90, .178)], .004, -.0016)]): line(h, p, w, a, n, 0., 40 + i)
    for i in range(9): z = -.12 + i * .068; line(h, [(z - .03, 1.66), (z + .02, 1.48), (z + .035, 1.30)], .020, .0022, n, .002, 80 + i)          # қабырғасы сәл білінеді
    for i in range(7): line(h, [hd(.655 + i * .012, -.060 + i * .004), hd(.660 + i * .012, -.045 + i * .004), hd(.655 + i * .013, -.030 + i * .004)], .0016, -.0011, n, .001, 100 + i)          # тұмсығының әжімі
    for i in range(4): line(h, [hd(.175 + i * .004, .035 + i * .008), hd(.20, .052 + i * .0075), hd(.235 + i * .004, .050 + i * .007)], .0018, -.0014, n, .0005, 120 + i)          # қабағының үсті
    return h
def cells(y, z, size, seed):          # дақ: біркелкі емес ұяшық, ортасына дейінгі қашықтық
    r = np.random.default_rng(seed); q = np.stack([y, z], -1) / size; i = np.floor(q).astype(int); f = q - i; J = r.random((64, 64, 3)); d1 = np.full(y.shape, 9.); d2 = d1.copy(); k = np.zeros(y.shape)
    for a in (-1, 0, 1):
        for b in (-1, 0, 1): j = J[(i[..., 0] + a) % 64, (i[..., 1] + b) % 64]; d = np.hypot(a + .1 + j[..., 0] * .8 - f[..., 0], b + .1 + j[..., 1] * .8 - f[..., 1]); c = d < d1; d2 = np.where(c, d1, np.minimum(d2, d)); k = np.where(c, j[..., 2], k); d1 = np.where(c, d, d1)
    return d1, d2, k
def soft(n, s, seed): a = cv2.GaussianBlur(np.random.default_rng(seed).normal(size=(n, n)).astype("f4"), (0, 0), s * n / SPAN, borderType=cv2.BORDER_REFLECT); return a / a.std()
def colour(y, z, x, ao, h, F, hd_, n):
    c = lambda *a: np.array(a, float); u = (z - at.O_[2]) * at.U_[2] + (y - at.O_[1]) * at.U_[1]; v = (z - at.O_[2]) * at.W_[2] + (y - at.O_[1]) * at.W_[1]
    jet, net, pale = c(.0095, .0086, .0088), c(.0190, .0178, .0185), c(.130, .127, .126)          # қара, қою көк сұр, күміс
    w1, w2 = soft(n, .030, 11) * .016, soft(n, .030, 12) * .016; d1, d2, k = cells(y + w1, z + w2, .070, 5); e1, e2, k2 = cells(y + w2 * .6, z + w1 * .6, .044, 9); r1, r2 = .30 + .18 * k, .28 + .18 * k2; dap = np.exp(-(d1 / r1) ** 2.2) * (.25 + .75 * k); small = np.exp(-(e1 / r2) ** 2.2) * (.2 + .8 * k2)          # жұмсақ дөңгелек дақ: шеті бұлдыр, үлкендігі әр түрлі
    zone = ss(1.02, 1.36, y) * ss(-.62, -.10, z) * (1 - .55 * ss(1.72, 1.92, y)); zone *= .55 + .45 * np.clip(soft(n, .16, 13) * .5 + .6, 0, 1); front = ss(1.15, 1.40, y) * ss(-.10, -.35, z) * ss(-.72, -.50, z) * ss(2.00, 1.70, y) * .28          # дағы бөксесі мен бүйірінде анық, иығында әлсіз
    m = np.clip(dap * zone * .85 + small * front * .8 + .16 * zone * (.7 + soft(n, .05, 14) * .4), 0, 1); m = np.maximum(m, hd_ * .07 * ss(.62, .30, u) * ss(-.14, .02, v)); m = np.maximum(m, .10 * ss(1.55, 1.25, y) * ss(1.05, 1.15, y))          # маңдайы мен қарны сәл ақшыл
    C = jet + (net - jet) * np.clip(ss(.62, 1.25, y) * (1 - .5 * hd_) + .12, 0, 1)[..., None]; C = C + (pale - C) * (m ** 1.15)[..., None]
    sun = np.clip(soft(n, .22, 15) * .5 + .35, 0, 1) * ss(1.0, 1.4, y); C = C * (1 + sun[..., None] * c(.50, .18, -.06))          # күнге оңған қоңыр реңк
    hair, tuft, grizzle = combed(F, n, 9, 21, .55), combed(F, n, 26, 22, 1.5), combed(F, n, 12, 23, .30); C *= np.exp(np.clip(hair * .10 + tuft * .06, -.5, .5))[..., None]; C += (np.clip(grizzle - 1.35, 0, 2) * (.010 + .034 * m))[..., None] * c(1, .98, .97)          # ақ талдар
    nose = ss(.56, .70, u) * (y > 1.7) * ss(-.2, -.1, v); C = C * (1 - nose[..., None]) + nose[..., None] * (c(.0105, .0092, .0095) * (1 + .5 * np.clip(soft(n, .012, 16), -1, 2)[..., None]))
    dust = ss(.62, .08, y) * np.clip(soft(n, .05, 17) * .35 + .45, 0, 1) * .32; C += (c(.050, .039, .028) - C) * dust[..., None]; hoof = ss(.155, .135, y); C = C * (1 - hoof[..., None]) + hoof[..., None] * c(.020, .0172, .015) * (1 + .22 * np.sin(y * 900 + soft(n, .02, 18) * 1.5) + .10 * soft(n, .006, 19))[..., None]
    C *= (1 + np.clip(h * 55, -.35, .25))[..., None]; return C * (.55 + .45 * ao)[..., None], hair, tuft
def run(n=2048):
    from time import time; from pathlib import Path; import hashlib; t0 = time(); m = n // 4; qor = Path("/tmp/qabyr"); qor.mkdir(exist_ok=True); qor = qor / ("at%d_%s.npz" % (n, hashlib.md5(Path(at.__file__).read_bytes().split(b"def tone(")[0]).hexdigest()[:10]))          # пішіні өзгермесе, қайта есептелмейді
    if qor.exists(): q = np.load(qor); yy, zz = grid(n); return paint(n, yy, zz, *(q[k].astype("f8") for k in "XNA"), q["O"], t0)
    pool = get_context("fork").Pool(4); y, z = grid(m); s = y.shape; x, e = par(pool, march, (y.ravel(), z.ravel(), np.full(y.size, .46)), 34, 0); ok = ((e < .004) & (x > -.002)).reshape(s); x = np.where(ok, x.reshape(s), np.nan)
    big = cv2.dilate(np.where(ok, x, -1).astype("f4"), np.ones((3, 3))); yy, zz = grid(n); xx = cv2.resize(big, (n, n), interpolation=cv2.INTER_NEAREST); use = xx > -.5; X = np.zeros((n, n)); E = np.full((n, n), 9.); a, b = par(pool, march, (yy[use], zz[use], xx[use] + .012), 14, 0); X[use], E[use] = a, b; OK = (E < .003) & (X > 0)
    N = np.zeros((n, n, 3)); N[OK] = par(pool, shape, (X[OK], yy[OK], zz[OK])); X, N = spread(np.where(OK, X, 0), OK), spread(N, OK); N = cv2.GaussianBlur(N, (0, 0), n / 2048 * .8); print("пішіні %.0f с" % (time() - t0), OK.mean(), flush=True)
    sm = OK[2::4, 2::4]; A = np.ones((m, m, 2)); A[sm] = par(pool, dark, (X[2::4, 2::4][sm], yy[2::4, 2::4][sm], zz[2::4, 2::4][sm], N[2::4, 2::4][sm])); A = spread(A, sm); A = cv2.resize(cv2.GaussianBlur(A, (0, 0), .8), (n, n), interpolation=cv2.INTER_CUBIC); ao = np.clip(A[..., 0] * .55 + A[..., 1] * .60 + .02, 0, 1); pool.close(); print("көлеңкесі %.0f с" % (time() - t0), flush=True)
    np.savez(qor, X=X.astype("f4"), N=N.astype("f4"), A=ao.astype("f4"), O=OK); paint(n, yy, zz, X, N, ao, OK, t0)
def paint(n, yy, zz, X, N, ao, OK, t0):
    from time import time; F, hd_ = flow(yy, zz); h = relief(n); C, hair, tuft = colour(yy, zz, X, ao, h, F, hd_, n); px = SPAN / n; fur = (yy > .15); hh = h + (hair * .00007 + tuft * .00008) * fur * (1 - .6 * (hd_ > .5)) * (2048 / n); gy, gz = np.gradient(hh, px); gy = -gy; G = np.stack([0 * gy, gy, gz], -1); M = N / np.maximum(np.linalg.norm(N, axis=-1, keepdims=True), 1e-6); G = G - M * (G * M).sum(-1, keepdims=True); M = M - G; M /= np.linalg.norm(M, axis=-1, keepdims=True)
    from PIL import Image; q = lambda a: (np.clip(a, 0, 1) * 255 + .5).astype("u1")
    Image.fromarray(np.dstack([q(M[..., 1] * .5 + .5), q(M[..., 2] * .5 + .5), q(ao), q(X * 2)])).save(DATA / "at_n.webp", lossless=True, method=4, exact=True); C = spread(C, OK); Image.fromarray(q(np.clip(C, 0, 1) ** (1 / 2.2))).save(DATA / "at_c.webp", quality=95, method=6); print("дайын %.0f с" % (time() - t0), flush=True)
if __name__ == "__main__": run(int(sys.argv[1]) if len(sys.argv) > 1 else 2048)
