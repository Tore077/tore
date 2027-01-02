"""3-қадам: жерді аяқтау. Алыптар, жанартау аузы, құм төбе, каньон, өзен, көл, жаға, теңіз түбі, қалалардың орны. Тор 5 м."""
from common import *
import numba as nb
from relief import SPEC, GIANTS, SIDE, BACK, palm, stamp, slide, cone, fill
@nb.njit(parallel=True, fastmath=True, cache=True)
def rain(h, n, seed, can, life=48):
    """Су тамшылары беткейден ағып, жыра қазады, төменде шөгінді қалдырады."""
    ny, nx = h.shape
    for q in nb.prange(n):
        s = (q * 2654435761 + seed * 97) % 4294967296; s = (s * 1664525 + 1013904223) % 4294967296; x = 3 + (s / 4294967296.) * (nx - 7); s = (s * 1664525 + 1013904223) % 4294967296; y = 3 + (s / 4294967296.) * (ny - 7)
        if can[int(y), int(x)] < .05: continue
        dx = dy = 0.; v = 1.; w = 1.; sed = 0.
        for _ in range(life):
            i, j = int(y), int(x); u, t = x - j, y - i; a, b, c, d = h[i, j], h[i, j + 1], h[i + 1, j], h[i + 1, j + 1]; gx = (b - a) * (1 - t) + (d - c) * t; gy = (c - a) * (1 - u) + (d - b) * u; z = a * (1 - u) * (1 - t) + b * u * (1 - t) + c * (1 - u) * t + d * u * t
            dx = dx * .12 - gx * .88; dy = dy * .12 - gy * .88; l = (dx * dx + dy * dy) ** .5
            if l < 1e-6: break
            dx /= l; dy /= l; x += dx; y += dy
            if x < 3 or y < 3 or x > nx - 4 or y > ny - 4: break
            i2, j2 = int(y), int(x); u2, t2 = x - j2, y - i2; z2 = h[i2, j2] * (1 - u2) * (1 - t2) + h[i2, j2 + 1] * u2 * (1 - t2) + h[i2 + 1, j2] * (1 - u2) * t2 + h[i2 + 1, j2 + 1] * u2 * t2; dz = z2 - z; k = can[i, j]
            if k < .02: break
            cap = max(-dz, .02) * v * w * 2.6
            if sed > cap or dz > 0:
                p = min(dz, sed) if dz > 0 else (sed - cap) * .3; sed -= p; h[i, j] += p * (1 - u) * (1 - t); h[i, j + 1] += p * u * (1 - t); h[i + 1, j] += p * (1 - u) * t; h[i + 1, j + 1] += p * u * t
            else:
                e = min((cap - sed) * .28, -dz) * k; sed += e
                for a_ in range(-1, 3):
                    for b_ in range(-1, 3):
                        r = 2.1 - ((a_ - t) ** 2 + (b_ - u) ** 2) ** .5
                        if r > 0: h[i + a_, j + b_] -= e * r * .115
            v = min((v * v + max(-dz, 0.) * .5) ** .5, 6.); w *= .985
    return h
def poly_dist(q, ext=60.):
    """Сынық сызыққа дейінгі қашықтық пен бойлық орны (0..n-1), тек маңайы есептеледі."""
    d = np.full((H * K, W * K), 1e6, "f4"); t = np.zeros((H * K, W * K), "f4")
    for i in range(len(q) - 1):
        a, b = q[i], q[i + 1]; x0, x1 = int(max(0, (min(a[0], b[0]) - ext) * K)), int(min(W * K, (max(a[0], b[0]) + ext) * K)); y0, y1 = int(max(0, (min(a[1], b[1]) - ext) * K)), int(min(H * K, (max(a[1], b[1]) + ext) * K)); yy, xx = np.mgrid[y0:y1, x0:x1].astype("f4") / K; v = b - a; s = np.clip(((xx - a[0]) * v[0] + (yy - a[1]) * v[1]) / (v @ v + 1e-9), 0, 1); e = np.hypot(xx - a[0] - v[0] * s, yy - a[1] - v[1] * s); D = d[y0:y1, x0:x1]; m = e < D; D[m] = e[m]; t[y0:y1, x0:x1][m] = (i + s)[m]
    return d, t
def at(a, x, y): return cv2.remap(a if a.dtype == np.float32 else a.astype("f4"), np.atleast_1d(np.asarray(x, "f4") * K).reshape(1, -1), np.atleast_1d(np.asarray(y, "f4") * K).reshape(1, -1), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE).ravel()
def local(x, y, r):                       # терезе: (кесінді, x, y) карта бірлігімен
    x0, x1, y0, y1 = int(max(0, (x - r) * K)), int(min(W * K, (x + r) * K)), int(max(0, (y - r) * K)), int(min(H * K, (y + r) * K)); yy, xx = np.mgrid[y0:y1, x0:x1].astype("f4") / K; return (slice(y0, y1), slice(x0, x1)), xx, yy
#  орын: (тегіс радиусы, шеті) карта бірлігімен, қалай іздейді: (радиус, жағаға м, биіктік м, беткей ең көбі)
SITE = dict(ordatas=(25, 15, None), eskikopir=(8, 6, (260, (25, 55), (1, 12), .5)), tuzaqala=(12, 9, None), sarqyt=(10, 8, (190, (25, 60), (1, 12), .5)), ushyrau=(9, 9, None), atagash=(12, 12, (24, (300, 9999), (40, 120), .5)), tasqaqpa=(9, 7, (110, (25, 60), (1, 14), .5)), aiday=(4, 5, None),
    qaqpatau=(11, 6, (70, (250, 9999), (150, 420), 1.1)), saghat=(10, 6, (45, (300, 9999), (330, 620), 1.0)), korikti=(11, 8, (60, (150, 9999), (120, 380), .7)), tuime=(5, 6, (40, (150, 9999), (60, 260), .5)), jelqala=(17, 14, None), oshaq=(10, 8, (90, (25, 55), (1, 10), .5)), tynyq=(8, 10, None),
    aqjar=(10, 3.5, (30, (90, 170), (110, 330), 2.)), shamqorgan=(8, 3.5, (40, (80, 170), (90, 330), 2.)), kesh=(8, 5, (60, (20, 55), (1, 25), 1.2)), shynyqala=(12, 10, None), atbazar=(12, 8, (40, (200, 9999), (60, 260), .55)), tottemir=(9, 6, (40, (90, 9999), (25, 160), .6)), qyraukent=(12, 9, (50, (200, 9999), (40, 260), .5)), algashqy=(9, 9, (40, (300, 9999), (100, 330), .5)), aiazana=(5, 6, (30, (200, 9999), (40, 260), .5)),
    jetikapitan=(8, 6, (60, (22, 55), (1, 14), .7)), tynyshtyq=(4, 6, (18, (60, 9999), (15, 90), .6)), qashqyn=(6, 5, (20, (40, 9999), (5, 40), .5)), qoishy=(5, 7, None), argy=(13, 9, (40, (300, 9999), (100, 420), .7)), adal=(3, 3, (25, (200, 9999), (150, 420), .9)), jangyryq=(5, 6, None), qyzyl=(4, 4, None), samuryq=(6, 7, None), qauyrsyn=(3, 4, None), lager=(11, 9, None), ungir=(5, 4, (60, (400, 9999), (90, 260), 1.0)), jaga=(6, 5, (40, (22, 50), (1, 12), 1.)), suiek=(9, 9, None))
def main():
    land, reg, di, do = (load(n) for n in ("land", "reg", "di", "do")); n1, n2, n3, n4, n5 = (load(n) for n in ("n1", "n2", "n3", "n4", "n5")); wm = np.load(CACHE / "wmagic.npy", mmap_mode="r"); say("жүктелді"); info = {}
    h = np.zeros((H, W), "f4"); ar = np.ones((H, W), "f4")
    for k in SPEC: d = np.load(CACHE / f"r_{k}.npz"); x0, y0, x1, y1 = d["box"]; m = d["mine"]; h[y0:y1, x0:x1][m] = d["h"][m]; ar[y0:y1, x0:x1][m] = d["a"][m]
    h = np.maximum(up(h), 0) * land; ar = up(np.log10(ar), i=cv2.INTER_LINEAR); is_ = lambda k: reg == R[k]; W_ = lambda k: np.asarray(wm[MAGIC.index(k)]); say("бедер жиналды")
    soft = np.zeros(h.shape, "f4")
    for k, v in dict(taj=.8, dala=.85, alyp=.55, sybyr=.4, tuman=.3).items(): soft[is_(k)] = v
    soft = np.maximum(soft, W_("tylsym") * .85 + W_("pyraq") * .7 + W_("qus") * .4); h = mix(h, blur(h, 9), soft) + soft * land * (np.clip(n4 + .25, 0, 1) * 16 + n5 * 1.5) * ss(2, 22, di)
    y, x = np.mgrid[0:H * K, 0:W * K].astype("f4") / K; info["lakes"], info["lava"], info["craters"] = [], [], []
    # ---- алыптар
    can = np.ones(h.shape, "f4"); giant = np.zeros(h.shape, "f4")
    for cx, cy, L, deg, pose in GIANTS:
        cy = cy if pose is SIDE and L > 90 else cy; s, X, Y = local(cx, cy, L * .85); z = blur(stamp(X, Y, cx, cy, L, 4 if L > 90 else deg, pose, .026).clip(-30, None), 1.6); g = blur(h, 40)[s] * .45 + 6; q = np.maximum(z, -20) + g; m = ss(-14, 10, z) * ss(0, 6, di[s]); h[s] = mix(h[s], np.maximum(q, h[s] * .4), m); giant[s] = np.maximum(giant[s], m * (z > 0))
    s, X, Y = local(1785, 442, 34); z = blur(stamp(X, Y, 1785, 442, 36, 200, palm, .026).clip(-30, None), 1.4); u = np.hypot(X - 1785, Y - 442); z = np.where(u < 9, np.minimum(z, 30.), z); m = ss(-14, 8, z); h[s] = mix(h[s], np.maximum(z, -10) + 16, m); giant[s] = np.maximum(giant[s], m * (z > 0)); say("алыптар")
    # ---- жанартаулар
    h += cone(np.hypot(x - 2894, y - 548) * (1 + n2 * .22), 47, 330, 1.45)
    for i, (cx, cy, r) in enumerate(A.VOLC):
        s, X, Y = local(cx, cy, r * 1.6); b = blur(h[s], 10); j = np.unravel_index(np.argmax(b - np.hypot(X - cx, Y - cy) * 2), b.shape); px, py = float(X[j]), float(Y[j]); rc = r * (.40 if i == 0 else .46); s, X, Y = local(px, py, rc * 4); d = np.hypot(X - px, Y - py) * (1 + n2[s] * .28); rim = float(np.median(h[s][(d > rc * .9) & (d < rc * 1.15)])); deep = 95 if i in (0, 3) else 52
        bowl = rim + 16 * np.exp(-((d - rc) / (rc * .28)) ** 2) + n5[s] * 10 - deep * (1 - ss(rc * .42, rc * .98, d)); m = 1 - ss(rc * 1.02, rc * 1.5, d); h[s] = mix(h[s], bowl, m); lv = rim - deep + 9; info["craters"].append(dict(at=[px, py], r=rc * .62, level=lv, rim=rim)); can[s] *= ss(rc * .9, rc * 1.6, d)
        bl_ = h.copy(); s_, _, _ = local(px, py, 150); bl_[s_] = blur(h[s_], 5); ld_ = land.astype('f4')
        for q in range(4 if i == 0 else 2):                     # лава беткейден төмен ағады
            a = [2.3, 3.7, .4, 5.3][q] + i; p = np.array([px + math.cos(a) * rc * 1.02, py + math.sin(a) * rc * 1.02]); path = [p.copy()]; bl = bl_; v = np.array([math.cos(a), math.sin(a)])
            for _ in range(170 if i in (0, 3) else 90):
                e = .7; gx = (at(bl, p[0] + e, p[1]) - at(bl, p[0] - e, p[1]))[0]; gy = (at(bl, p[0], p[1] + e) - at(bl, p[0], p[1] - e))[0]; g = -np.array([gx, gy]); g /= np.linalg.norm(g) + 1e-6; v = v * .55 + g * .45; v /= np.linalg.norm(v); p = p + v * .8; path.append(p.copy())
                if at(ld_, *p)[0] < .5: break
            info["lava"].append([[round(float(c), 2) for c in q_] for q_ in path[::2]])
    g_ = blur(giant, 3) > .02; ys, xs = np.nonzero(g_); s = (slice(ys.min() - 9, ys.max() + 9), slice(xs.min() - 9, xs.max() + 9)); h[s] = np.where(g_[s], slide(h[s].astype("f8"), np.full(h[s].shape, 1.15), PX, 24), h[s]); say("жанартау")
    # ---- шөл: құм төбелер мен шыны алаң
    m = is_("shol") * land * (1 - ss(45, 110, blur(h, 12))) * ss(5, 22, di); h = mix(h, blur(h, 34) * .8, m); a = .45; u = x * math.cos(a) + y * math.sin(a) + n1 * 30 + n4 * 26; f = np.mod(u / 17, 1); pr = np.where(f < .72, (1 - np.cos(np.pi * f / .72)) / 2, (1 + np.cos(np.pi * (f - .72) / .28)) / 2); u2 = x * math.cos(a + .5) + y * math.sin(a + .5) + n2 * 9 + n4 * 14; f2 = np.mod(u2 / 7.3, 1); p2 = np.where(f2 < .7, f2 / .7, (1 - f2) / .3); amp = np.clip(.72 + n3 * 1.1 + n4 * 1.0, .16, 1.25)
    gl = np.exp(-(np.hypot(x - 1410, y - 1300) * (1 + n2 * .35) / 40) ** 4) * is_("shol"); h = h + m * (1 - gl) * (pr * 34 * amp + p2 * 5 * amp); h = mix(h, blur(h, 30) * .6 + 3 + 5 * np.exp(-(np.hypot(x - 1410, y - 1300) / 6) ** 2) * -1 + np.cos(np.hypot(x - 1410, y - 1300) * 1.1) * .9, gl); save("glass", (np.maximum(gl, m * ss(.30, .42, n5) * ss(-.1, .2, n3))).astype("f4")); dune = m * (1 - gl); say("құм")
    # ---- каньон сатылары
    t = W_("wyvern") * land * ss(4, 16, di); hh = blur(h, 3.2) * 1.30 + n4 * 34 + n2 * 10; st = 46.; fr = hh / st - np.floor(hh / st); te = st * (np.floor(hh / st) + ss(.66, .97, fr)); h = mix(h, np.maximum(te - n4 * 12, 2), np.clip(t * 1.25, 0, 1) * ss(18, 50, hh)); t = W_("griffin") * .3 * land * ss(6, 20, di); st = 62.; hh = h + n4 * 30; fr = hh / st - np.floor(hh / st); h = mix(h, st * (np.floor(hh / st) + ss(.45, .95, fr)) - n4 * 30, t * ss(60, 120, h))
    rng = np.random.default_rng(77); pil = []                     # грифон бағаналарының орны
    for _ in range(9000):
        q = rng.uniform([2370, 470], [2690, 720]); i, j = int(q[1] * K), int(q[0] * K)
        if W_("griffin")[i, j] > .8 and di[i, j] > 3 and h[i, j] < 330 and n4[i, j] > -.12 and all((q[0] - a) ** 2 + (q[1] - b) ** 2 > (r + 5.4) ** 2 for a, b, r, _ in pil): r = rng.uniform(2.2, 5.2); pil.append((float(q[0]), float(q[1]), float(r), float(rng.uniform(.6, 1.)))) if len(pil) < 170 else None
    for a, b, r, _ in pil: s, X, Y = local(a, b, r * 3.2); h[s] += 20 * np.exp(-(np.hypot(X - a, Y - b) / (r * 1.35)) ** 2) * r / 4
    info["pillars"] = pil; say("каньон, бағана", len(pil))
    # ---- тасты беткейдің ұсақ бедері, жауын мүжуі
    gx, gy = np.gradient(h, PX); sl = np.hypot(gx, gy); rough = ss(.35, 1.0, blur(sl, 2)) * land; yy, xx = y, x; h += rough * (load("ridge50") * 7 + A.fbm(x[::1], y, .16, 3, 701, True) * 4.5); can *= land * (1 - np.clip(dune * 1.5, 0, 1)) * (1 - giant * .75) * (1 - W_("wyvern") * .55) * (1 - soft * .6) * (.25 + .75 * ss(.12, .7, sl)); say("ұсақ бедер"); can *= np.clip(.35 + n4 * 2.2 + n2 * .8, .08, 1); h = mix(h, rain(h.astype("f8"), 7_000_000, 11, can.astype("f8")).astype("f4"), .62); say("жауын")
    save("h_a", h); save("ar", ar); save("giant", giant); save("dune", dune.astype("f4")); save("can", can.astype("f4")); (CACHE / "info_a.json").write_text(json.dumps(info)); say("сақталды")
if __name__ == "__main__": main()
