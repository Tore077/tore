"""Жақыннан көрінетін текстуралар: тас, ағаш, шатыр, қабырға, мата, былғары (2026-12-28 жаңартылды).
tiles.py мен skins.py осыдан алады. Көру: python3 tools/world/detail.py, суреті /tmp/detail.png"""
from tiles import *
Y, X = np.mgrid[0:N, 0:N].astype("f4") / N

def pa(fx, fy, seed, o=1, wx=0., wy=0.):
    """Созылған шу: көлденеңінен fx, тігінен fy рет қайталанады (ағаштың талшығы сияқты)."""
    t, a, s = 0, 1., 0
    for i in range(o):
        F, G = fx * 2 ** i, fy * 2 ** i; g = np.random.default_rng(seed + i).random((G, F)).astype("f4") * 2 - 1
        x, y = (X + wx) * F, (Y + wy) * G; xi, yi = np.floor(x).astype(int), np.floor(y).astype(int); u, v = x - xi, y - yi; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
        t = t + a * ((g[yi % G, xi % F] * (1 - u) + g[yi % G, (xi + 1) % F] * u) * (1 - v) + (g[(yi + 1) % G, xi % F] * (1 - u) + g[(yi + 1) % G, (xi + 1) % F] * u) * v); s += a; a *= .55
    return (t / s).astype("f4")

def cavity(h, s):
    return h - cv2.GaussianBlur(np.pad(h.astype("f4"), 64, "wrap"), (0, 0), s)[64:-64, 64:-64]

def rows(n, m, seed, jit):
    """n қатар, әрқайсысында m бөлік, ені әртүрлі. Қайтарады: бөліктің ішіндегі орны (u 0..1), ені, қатар ішіндегі орны (v), кездейсоқ нөмірі."""
    r = np.random.default_rng(seed); yy = (Y + pn(5, seed + 1, 2) * .006) % 1 * n; k = np.floor(yy).astype(int) % n; v = yy % 1
    u, wd, id_ = np.zeros((N, N), "f4"), np.zeros((N, N), "f4"), np.zeros((N, N), "f4"); xx = (X + pn(9, seed + 2, 2) * .004) % 1
    for i in range(n):
        e = np.arange(m) + r.uniform(-jit, jit, m) + (.5 if i % 2 else 0); e = np.sort((e / m) % 1); q = k == i; x = xx[q]; j = np.searchsorted(e, x, "right") - 1
        a, b = e[j % m], e[(j + 1) % m]; w = (b - a) % 1; u[q] = ((x - a) % 1) / w; wd[q] = w; id_[q] = r.random(m)[j % m]
    return u, wd, v, id_

def rock():
    w = pn(4, 105, 4) * .05; ly = (Y + pn(2, 109, 4) * .09) * 13; f = ly % 1; k = np.floor(ly).astype(int) % 13; r = np.random.default_rng(12); hard = r.uniform(.25, 1, 13).astype("f4")[k]
    ledge = np.where(f < .86, f / .86, (1 - f) / .14) * hard                                              # қабат-қабат: бірі шығыңқы, бірі мүжілген
    a1, c1, i1 = facet(5, 101, .05); a2, c2, i2 = facet(13, 102, .04); a3, c3, i3 = facet(34, 103, .03); rd = pn(6, 107, 6, True, w, w); g = pn(90, 108, 3); chip = np.abs(pn(22, 111, 4))
    cr = (1 - ss(0, .035, c1)) * ss(-.05, .2, pn(5, 114, 3)) * .5 + (1 - ss(0, .04, c2)) * ss(.08, .3, pn(6, 115, 3)) * .16
    h = a1 * .55 + a2 * .42 + a3 * .20 + ledge * .55 + rd * .45 - chip * .35 + g * .05 - cr
    stain = pa(40, 3, 116, 4) * .35; return h, cavity(h, 7) * 1.5 + i1 * .10 + i2 * .14 + i3 * .10 + hard * .22 + stain + g * .35 + pn(3, 117, 4) * .25, 15

def wood():
    m = 7; p = X * m; k = np.floor(p).astype(int) % m; u = p % 1; r = np.random.default_rng(151); cut = r.random(m).astype("f4")[k]; yy = (Y + cut) % 1; half = (yy > .5).astype(int); pid = r.random((m, 2)).astype("f4")[k, half]
    gap = np.minimum(np.minimum(ss(0, .030, u), ss(1, .970, u)), ss(0, .004, np.minimum(np.abs(yy - .5), np.minimum(yy, 1 - yy))))
    off = np.zeros((N, N), "f4"); knot = np.zeros((N, N), "f4")
    for i in range(9):                                                                                     # бұтақтың көзі: талшық соны айналып өтеді
        cx, cy, s = (r.integers(0, m) + r.uniform(.3, .7)) / m, r.random(), r.uniform(.009, .017); dx = X - cx; dy = (Y - cy + .5) % 1 - .5; d = np.sqrt(dx * dx + (dy * .45) ** 2) / s; same = k == int(cx * m); off += np.where(same, np.sign(dx) * np.exp(-d * .9) * s * 1.6, 0); knot = np.maximum(knot, np.where(same, np.exp(-(d * .95) ** 4), 0))
    gx = u + pid * 7 - off * m; bend = pa(3, 3, 152, 3) * .16; ring = (gx + bend) * 7.; ring = ring + pa(7, 2, 153, 2) * .5; f = ring % 1; late = ss(.45, .93, f) * ss(1., .95, f)
    fib = pa(190, 7, 154, 2); pore = ss(.35, .75, pa(260, 14, 155)); wear = ss(.1, .6, pa(9, 3, 156, 3))
    h = gap * 1.7 + late * .16 + fib * .10 - pore * .14 - knot * .15 - wear * .10; l = pid * .75 - late * .42 + fib * .34 - pore * .30 - knot * .9 + gap * 1.0 + pn(3, 157, 4) * .30 + pa(24, 2, 158, 3) * .35
    for a in range(m):
        for q in (.47, .53, .97, .03):                                                                     # шеге
            for s in (.22, .78): cx, cy = (a + s) / m, (q - float(cut[0, int((a + .5) / m * N)])) % 1; d = np.hypot(X - cx, (Y - cy + .5) % 1 - .5) * N; h = np.where(d < 5, 1.55, h); l = l - (d < 5) * 1.1 - np.exp(-np.maximum(d - 5, 0) / 6) * .35
    return h, l, 3.4

def wall():
    n = 11; u, w, v, id_ = rows(n, 5, 161, .30); e = np.minimum(np.minimum(u, 1 - u) * w * n, np.minimum(v, 1 - v)); e = e + pn(26, 163, 4) * .055 + pn(7, 164, 2) * .03; rnd = ss(.035, .17, e); r2 = (id_ * 57.3) % 1; r3 = (id_ * 131.7) % 1
    tilt = (u - .5) * (r2 - .5) * .5 + (v - .5) * (r3 - .5) * .5; pit = ss(.18, .5, pn(38, 165, 3)); chis = np.abs(pa(34, 34, 166, 3)); grain = pn(120, 167, 2); mort = pn(70, 168, 3) * .10
    h = np.where(rnd > .02, rnd * (1.05 + id_ * .30) + tilt + pn(14, 169, 5) * .34 - pit * .16 + chis * .10, mort); l = rnd * (.45 + id_ * .62) + (1 - rnd) * .30 + grain * .22 + pn(12, 170, 5) * .55 - pit * .22 + pa(18, 3, 171, 4) * .30 + pn(4, 172, 4) * .25 - (1 - ss(0, .06, np.abs(e - .03))) * .25
    return h, l, 5.0

def roof():
    n = 14; u, w, v, id_ = rows(n, 11, 181, .28); r2 = (id_ * 71.9) % 1; low = 1 - .16 * r2 - np.abs(pn(40, 183, 2)) * .10 - ((u - .5) * (r2 - .5)) * .18; slab = ss(0, .012, low - v); side = np.minimum(ss(0, .05, u), ss(1, .95, u))
    gr = pa(150, 10, 184, 3); split = ss(.58, .8, pa(75, 4, 185, 2)) * ss(.3, .9, v); lift = v ** 1.3 * (.75 + r2 * .5)
    h = (lift + gr * .07 - split * .22) * side * slab; l = id_ * .75 + gr * .50 - split * .5 + side * .30 + slab * .55 + v * .22 - ss(.80, .98, v / np.maximum(low, .2)) * .40 + pn(5, 186, 5) * .45 + pa(30, 2, 187, 3) * .25
    return h, l, 4.4

def cloth():
    F = 84; wx, wy = pn(7, 191, 3) * .0035, pn(7, 192, 3) * .0035; a, b = (X + wx) * F, (Y + wy) * F; ia, ib = np.floor(a).astype(int) % F, np.floor(b).astype(int) % F; r = np.random.default_rng(193); ta, tb = r.uniform(-1, 1, F).astype("f4")[ia], r.uniform(-1, 1, F).astype("f4")[ib]
    over = ((ia + ib) % 4) < 2; ha, hb = np.sin(np.pi * (a % 1)), np.sin(np.pi * (b % 1)); wv = np.where(over, ha * (.8 + .2 * hb), hb * (.55 + .2 * ha)); tw = np.where(over, np.sin((a + b * 3) * 6.283), np.sin((b + a * 3) * 6.283)) * .10             # сиырқұйрық тоқыма
    nap = pn(200 // 2, 194, 2); h = wv * .55 + tw * .5 + nap * .16 + pn(9, 195, 4) * .20; l = wv * .55 + tw + np.where(over, ta, tb) * .06 + nap * .30 + pn(6, 196, 5) * .16; return h, l, 2.6

def leather():
    f1, f2, k = cells(64, 201, .035); g1, g2, k2 = cells(21, 202, .07); fine = ss(0, .28, f2 - f1); big = ss(0, .16, g2 - g1); crease = pn(5, 203, 5, True); cr = ss(.55, .86, crease); id_ = np.random.default_rng(204).random(64 * 64).astype("f4")[k]
    h = fine * .42 + big * .30 - cr * .55 + pn(8, 205, 4) * .45; l = fine * .30 + big * .16 + id_ * .16 - cr * .16 + pn(7, 206, 5) * .22 + pn(110, 207, 2) * .22
    sh, sl = strokes(90, 30, 120, 1, 208, np.zeros((N, N), "f4"), np.zeros((N, N), "f4"), .25, (.3, 1.)); return h - ss(0, .4, sh) * .12, l + sl * .30, 3.6

def dirt():
    f1, f2, k = cells(120, 211, .02); crumb = (1 - f1) * np.random.default_rng(212).random(120 * 120).astype("f4")[k]; b = pn(5, 213, 6) * 3.2; h, l = stones(260, 5, 17, 214, (b + crumb * 1.6).astype("f4")); 
    f1, f2, k = cells(13, 216, .06); cr = (1 - ss(0, .035, f2 - f1)) * ss(0, .22, pn(3, 217, 3)); h = h - cr * 2.2; fib = strokes(260, 14, 44, 2, 218, np.zeros((N, N), "f4"), np.zeros((N, N), "f4"), .8, (.5, 1.))[1]          # түйір топырақ, жарық, ұсақ тас, сабан
    return h, l * .75 + crumb * .55 + pn(6, 219, 5) * .45 + pn(120, 220, 2) * .25 - cr * .5 + fib * .30 + b * .05, .85

def snow():
    dr = pn(4, 221, 4); w = pn(5, 222, 3) * .05; rp = np.abs(((Y + w + dr * .06) * 17 + pn(4, 223, 3) * .8) % 1 - .5) * 2; gr = pn(120, 224, 2); f1, _, _ = cells(90, 225, .03); sp = np.random.default_rng(226).random((N, N)) ** 90
    h = dr * .9 + rp * .10 * ss(-.2, .3, pn(3, 227, 2)) + gr * .05 + (1 - f1) * .05; return h, h * .55 + gr * .22 + sp * 1.3 + (1 - f1) * .12, 5

def sand():
    w = pn(4, 231, 4) * .055; k = 26; ph = (Y + w) * k + pn(3, 232, 3) * .9; f = ph % 1; rp = np.where(f < .70, ss(0, .70, f), ss(1, .70, f)); am = ss(-.35, .25, pn(4, 233, 3)); r = np.random.default_rng(234); gr = cv2.GaussianBlur(np.pad(r.normal(0, 1, (N, N)).astype("f4"), 8, "wrap"), (0, 0), .8)[8:-8, 8:-8]          # жел салған толқын мен құм түйірі
    peb = stones(150, 2, 5, 235, np.zeros((N, N), "f4"))[0]; h = rp * (.25 + am * .75) * .9 + pn(5, 236, 4) * .55 + gr * .10 + peb * .10; return h, rp * am * .35 + gr * .55 + pn(6, 237, 5) * .35 - ss(.6, 1, f) * am * .30 + np.minimum(peb, 1) * (r.random() + .2), 5.5

ALL = dict(rock=rock, wood=wood, wall=wall, roof=roof, cloth=cloth, leather=leather, dirt=dirt, snow=snow, sand=sand)
def make(name): return pack(name, *ALL[name]())
def lit(t): n = t[..., :2] / 255. * 2 - 1; nz = np.sqrt(np.clip(1 - (n ** 2).sum(-1), 0, 1)); s = np.clip(n[..., 0] * -.5 + n[..., 1] * -.5 + nz * .7, 0, 1.3); return np.clip(t[..., 3] * s, 0, 255).astype("u1")
if __name__ == "__main__":
    S = [lit(make(k)) for k in ALL]; cv2.imwrite("/tmp/detail.png", np.vstack([np.hstack(S[i:i + 3]) for i in range(0, 9, 3)])); say("дайын")
