"""4-қадам: көл, өзен, қалалардың алаңы, жағалау, теңіз түбі, жолдар. Соңында h (биіктік, м) дайын болады."""
from common import *
import numba as nb
from ground import SITE, at, local, poly_dist, slide, R
from relief import BACK, stamp
WATER = {"Ұзынсу": 3.6, "Қарасу": 2.4, "Жапырақты": 2.4, "Желсу": 2.8, "Мұзарық": 2.6, "Кері өзен": 3.4, "Шағала": 2.6, "Ұйқысу": 3.0}
#        аты, x, y, радиус x, y, бұрыш, тереңдік м
LAKES = [("Жарқырақ көл", 2713, 762, 52, 33, 20, 26), ("Пырақ айдыны", 2542, 838, 24, 15, -15, 8), ("Тәж көлі", 1185, 905, 24, 15, -20, 12)]
@nb.njit(cache=True)
def route(cost, sy, sx, ty, tx):
    """Ең жеңіл жол: тік беткей мен суды айналып өтеді (Дейкстра, шелектермен)."""
    ny, nx = cost.shape; D = np.full((ny, nx), 1e18); P = np.full((ny, nx), -1, np.int32); D[sy, sx] = 0; q = 1.; B = [[(sy, sx)]]; k = 0; empty = 0
    while k < len(B):
        L = B[k]; i = 0
        while i < len(L):
            y, x = L[i]; i += 1; d = D[y, x]
            if int(d / q) != k: continue
            if y == ty and x == tx: k = 10 ** 9; break
            for a in range(-1, 2):
                for b in range(-1, 2):
                    v, u = y + a, x + b
                    if (a or b) and 0 <= v < ny and 0 <= u < nx:
                        e = d + (cost[y, x] + cost[v, u]) * .5 * (1.41421 if a and b else 1.)
                        if e < D[v, u] - 1e-9 and cost[v, u] < 1e6:
                            D[v, u] = e; P[v, u] = y * nx + x; j = int(e / q)
                            while len(B) <= j: B.append([(-1, -1)]); B[-1].pop()
                            B[j].append((v, u))
        k += 1
    o = []; y, x = ty, tx
    while P[y, x] >= 0: o.append((y, x)); y, x = P[y, x] // nx, P[y, x] % nx
    o.append((y, x)); return o[::-1]
def main():
    h = load("h_a"); land, reg, di, do = (load(n) for n in ("land", "reg", "di", "do")); n1, n2, n4, n5 = (load(n) for n in ("n1", "n2", "n4", "n5")); info = json.loads((CACHE / "info_a.json").read_text()); w = world(); wm = np.load(CACHE / "wmagic.npy", mmap_mode="r"); W_ = lambda k: np.asarray(wm[MAGIC.index(k)]); is_ = lambda k: reg == R[k]; say("жүктелді"); y, x = np.mgrid[0:H * K, 0:W * K].astype("f4") / K
    cc = cv2.connectedComponentsWithStats((~land).astype("u1"), connectivity=4); hole = np.isin(cc[1], [i for i in range(1, cc[0]) if cc[2][i, 4] < 9000]) & (reg != R["tuman"]) & (cv2.dilate((is_("tuman") & land).astype("u1"), np.ones((25, 25), "u1")) == 0)
    if hole.any():
        a_, b_ = h * (land & ~hole), (land & ~hole).astype("f4"); f_ = h.copy()
        for q in (40, 20, 10, 5): bw = blur(b_, q); f_ = np.where(hole & (bw > .02), blur(a_, q) / np.maximum(bw, 1e-4), f_)
        h = np.where(hole, f_, h); g_ = blur(hole.astype("f4"), 5); h = mix(h, blur(h, 7), np.clip(g_ * 2.5, 0, 1)); land = land | hole; di = cv2.distanceTransform(land.astype("u1"), cv2.DIST_L2, 5) / K; do = cv2.distanceTransform((~land).astype("u1"), cv2.DIST_L2, 5) / K
        save("land2", land); save("di2", di.astype("f4")); save("do2", do.astype("f4")); say("шұңқыр толтырылды", int(hole.sum()))
    keep = np.zeros(h.shape, "f4")                     # 1: енді тиіспейміз (алаң, өзен)
    # ---- жағалау: құмды жаға не жартас
    cl = np.zeros(h.shape, "f4")
    for k, v in dict(muztan=.62, terentau=.7, alyp=.42, sybyr=.3, taj=.3, dala=.42, shamshyraq=.95, tuman=0, shol=.3, kuldi=.8, aral=.2, griffin=1., pyraq=.8, wyvern=.95, ajdar=1., qus=.45, tylsym=.4).items(): cl[is_(k)] = v
    cl = np.clip(ss(.30, .62, blur(cl, 8) + n4 * .55 + n1 * .2), 0, 1); tall = np.clip(26 + n4 * 46 + n5 * 14 + (is_("shamshyraq") | is_("griffin") | is_("ajdar")) * 34, 9, 110); m_ = di * MU; beach = .5 + m_ * .042 + np.clip(m_ - 70, 0, None) * .16 + np.clip(m_ - 170, 0, None) * .5; h = np.where(land, mix(np.minimum(h, beach), np.maximum(h, tall * ss(.4, 2.6, di) * (.8 + n2 * .5)), cl), 0); sw = is_("tuman"); h = np.where(sw & land, .35 + np.clip(h, 0, 5) * .55 * ss(0, 6, di) - ss(.10, .22, load("pool")) * 2.4, h); say("жағалау")
    # ---- көлдер
    water = np.full(h.shape, -99., "f4"); info["lakes"] = []
    def lake(name, m, s, lv, bed):
        q = blur(m, 5) if m.any() else m; e = blur((m > .5).astype("f4"), 14); h[s] = np.where(m > .5, np.minimum(h[s], bed), np.maximum(mix(h[s], np.maximum(h[s], lv + 1.2), ss(.02, .4, e)), np.where(e > .02, lv + .5 + (1 - ss(.0, .5, e)) * 3, -1e9))); water[s] = np.where(cv2.dilate((m > .5).astype("u1"), np.ones((9, 9), "u1")) > 0, lv, water[s]); keep[s] = np.maximum(keep[s], ss(.0, .25, e)); info["lakes"].append(dict(n=name, level=float(lv), box=[int(s[1].start), int(s[0].start), int(s[1].stop), int(s[0].stop)]))
    for n, cx, cy, a, b, deg, dp in LAKES:
        s, X, Y = local(cx, cy, a * 2.8); c, q = math.cos(math.radians(deg)), math.sin(math.radians(deg)); u, v = (X - cx) * c + (Y - cy) * q, -(X - cx) * q + (Y - cy) * c; r = np.hypot(u / a, v / b) + n2[s] * .55 + n4[s] * .35; lv = float(np.percentile(h[s][(r > .95) & (r < 1.15)], 12)) - 1; lake(n, (r < 1).astype("f4"), s, lv, lv - .6 - dp * ss(1, .25, r)); e = 1 - ss(1.0, 1.9, r); h[s] = np.where(r >= 1, mix(h[s], np.minimum(h[s], lv + 1.4 + (r - 1) * a * MU * .16), e), h[s]); out = np.clip(r - 1, 0, None) * min(a, b) * MU; h[s] = np.where(r >= 1, np.maximum(h[s], lv + 1.1 - np.clip(out - 14, 0, None) * .055), h[s]); h[s] = np.where(r >= 1.02, mix(h[s], blur(h[s], 8), 1 - ss(1.2, 2.0, r)), h[s]); h[s] = np.where((r >= 1) & (r < 1.12), np.maximum(h[s], lv + .55), h[s])
    gi = load("giant").astype('f4'); h = h.astype('f4'); best = (-1e9,)                # алыптың ізі: жағадан да, басқа алыптардан да алыс жер
    for a_ in range(0, 180, 20):
        for ox in range(-46, 47, 6):
            for oy in range(-40, 41, 6):
                u_ = np.linspace(-.48, .42, 12) * 60; px, py = 1610 + ox + u_ * math.cos(math.radians(a_)), 442 + oy + u_ * math.sin(math.radians(a_)); e = at(di, px, py).min() - at(gi, px, py).max() * 40 - math.hypot(ox, oy) * .12 - np.ptp(at(h, px, py)) * .12
                if e > best[0]: best = (e, ox, oy, a_)
    cx, cy = 1610 + best[1], 442 + best[2]; info["imprint"] = [cx, cy, best[3]]; s, X, Y = local(cx, cy, 52); z = blur(stamp(X, Y, cx, cy, 60, best[3], BACK, .03).clip(-30, None), 1.6); lv = float(np.percentile(h[s][(z > -26) & (z < 2)], 25)); lake("Орнынан тұрған", (z > 2).astype("f4"), s, lv, lv - 1 - np.clip(z * .12, 0, 11)); say("көл", [(l["n"], round(l["level"])) for l in info["lakes"]])
    # ---- өзендер
    info["rivers"] = []; rv = np.full(h.shape, 1e6, "f4"); bh = blur(h, 5)
    for i, (n, pts) in enumerate(A.RIVERS.items()):
        q = A.curve(pts, 220, 9, i * 2); q = np.stack([np.convolve(np.pad(q[:, j], 6, 'edge'), np.hanning(15)[1:-1] / np.hanning(15).sum(), 'valid') for j in (0, 1)], 1); L_ = at(land.astype("f4"), q[:, 0], q[:, 1]); ok = np.flatnonzero(L_ > .5); q = q[ok[0]:min(ok[-1] + 6, len(q))]; g = at(bh, q[:, 0], q[:, 1]); g = np.maximum(g, .2); wq = at(water, q[:, 0], q[:, 1]); wq = np.where(wq > wq.max() - 1, wq, -99.) if wq.max() > 0 else wq; inl = wq > 0; g = np.where(inl, wq + 2.2, g); lv = np.minimum.accumulate(np.convolve(np.pad(g, 5, "edge"), np.ones(11) / 11, "valid")) - 2.2; end = np.linspace(0, 1, len(lv)); lv = np.maximum(lv, 0.05); lv = np.minimum(lv, 1 + (1 - end) * lv[0] * 1.6); sea_ = at(land.astype('f4'), *q[-1])[0] < .5; join = None if sea_ else next((r_ for r_ in info['rivers'] if np.hypot(*(np.array(r_['p']) - q[-1]).T).min() < 8), None); lv = lv * (1 - ss(.90, .985, end)) if sea_ else lv; lv = np.minimum.accumulate(lv)
        if join: jl = join['level'][int(np.hypot(*(np.array(join['p']) - q[-1]).T).argmin())]; lv = np.maximum(lv, jl) if lv[-1] < jl else mix(lv, np.maximum(jl, 0) + (lv - lv[-1]), ss(.55, 1, end))
        if inl.any(): i0, i1 = np.flatnonzero(inl)[[0, -1]]; top = float(wq.max()); lv[:i0] = np.maximum(lv[:i0], top); lv[i0:i1 + 1] = top; lv[i1 + 1:] = np.minimum(lv[i1 + 1:], top); say('  ', n, 'көл арқылы', round(top, 1))
        lv = np.minimum.accumulate(lv); wd = WATER[n] * (.42 + .58 * end ** .7) / 2
        d, t = poly_dist(q, 46); idx = np.clip(t, 0, len(q) - 1); lo = lambda a: np.interp(idx.ravel(), np.arange(len(a)), a).reshape(idx.shape).astype("f4"); m = d < 45; l, r = np.full(h.shape, 0, "f4"), np.full(h.shape, 1, "f4"); l[m], r[m] = np.interp(idx[m], np.arange(len(lv)), lv), np.interp(idx[m], np.arange(len(wd)), wd); dd = d + n5 * .25; bank = l + .7 + np.clip(dd - r, 0, None) * MU * (.10 + .32 * np.clip(blur(h, 12) / 400, 0, 1)); bed = l - (1.2 + r * MU * .16) * (1 - (dd / r) ** 2 * .85); f = 1 - ss(12, 44, d); inlake = water > -50; hn = np.where(dd < r, np.minimum(bed, l - .5), np.minimum(h, mix(h, bank, f))); hn = np.where(dd < r + 1.2, np.where(dd < r, hn, np.maximum(hn, l + .45)), hn); h = np.where(m & land & ~inlake, hn, h); rv = np.minimum(rv, np.where(m & ~inlake, dd - r, 1e6)); info["rivers"].append(dict(n=n, p=np.round(q, 2).tolist(), level=np.round(lv, 2).tolist(), w=np.round(wd, 2).tolist(), up=n == "Кері өзен"))
    keep = np.maximum(keep, 1 - ss(.5, 3, rv)); say("өзен")
    # ---- орындар: түріне лайық жер табу, алаңын тегістеу
    bh = blur(h, 3); sl = np.hypot(*np.gradient(blur(h, 4), PX)); rng = np.random.default_rng(3); info["places"] = {}; done = []
    for p in w["PLACES"]:
        id_ = p["id"]; cx, cy = map(float, p["at"])
        if id_ == "turegel": cx, cy = info["imprint"][:2]
        if id_ not in SITE: info["places"][id_] = dict(at=[cx, cy], h=float(at(h, cx, cy)[0]), dir=0.); continue
        r, e, find = SITE[id_]
        if find:
            rad, (d0, d1), (z0, z1), smax = find; s, X, Y = local(cx, cy, rad); near = np.hypot(X - cx, Y - cy); D = di[s] * MU; Z = bh[s]; pen = near / rad * 1.2 + np.clip(d0 - D, 0, None) / 30 + np.clip(D - d1, 0, None) / 60 + np.clip(z0 - Z, 0, None) / 15 + np.clip(Z - z1, 0, None) / 25 + np.clip(blur(sl[s], r * 1.2) - smax, 0, None) * 5 + (near > rad) * 50 + (~land[s]) * 90 + (reg[s] != R[p["r"]]) * 90 + (rv[s] < r * .8) * 6 + (water[s] > -50) * 90
            for a, b, q in done: pen += (np.hypot(X - a, Y - b) < r + q + 3) * 40
            j = np.unravel_index(np.argmin(pen), pen.shape); cx, cy = float(X[j]), float(Y[j])
        done.append((cx, cy, r)); s, X, Y = local(cx, cy, (r + e) * 1.3 + 30); gx = (at(bh, cx + 9, cy) - at(bh, cx - 9, cy))[0]; gy = (at(bh, cx, cy + 9) - at(bh, cx, cy - 9))[0]; ang = math.degrees(math.atan2(-gx, -gy))              # төмен қарайтын бағыт, 0 = оңтүстік
        if p["t"] == "port" or id_ in ("tasqaqpa", "eskikopir", "aqjar", "shamqorgan", "jaga"): sea = ~land[s]; dd = np.hypot(X - cx, Y - cy) + (~sea) * 1e6; k_ = dd < dd.min() + 6; ang = math.degrees(math.atan2(X[k_].mean() - cx, Y[k_].mean() - cy))
        d = np.hypot(X - cx, Y - cy) * (1 + n4[s] * .25); z = float(np.median(h[s][d < r * .7]))
        z = max(z, {"port": 2.6}.get(p["t"], 1.4)); z = min(z, 4.5) if p["t"] == "port" or id_ in ("eskikopir", "tasqaqpa", "jaga") else z
        if id_ == "ordatas": z += 14
        if id_ in ("aqjar", "shamqorgan"): z = float(np.percentile(h[s][d < r], 82))
        if id_ == "alaqan" or id_ == "iyq": info["places"][id_] = dict(at=[cx, cy], h=z, dir=ang, r=r); continue
        flat = z + (h[s] - blur(h[s], 8)) * .12
        if id_ == "qaqpatau": a = math.radians(ang); fw = (X - cx) * math.sin(a) + (Y - cy) * math.cos(a); sd = np.abs((X - cx) * math.cos(a) - (Y - cy) * math.sin(a)); flat = np.where(fw < -r * .55, z + 175 * ss(-r * .55, -r * .55 - 1.6, fw) * ss(r * 1.7, r * .8, sd) + (h[s] - z).clip(0, None) * .2, flat)
        f = 1 - ss(r, r + e, d); h[s] = np.where(land[s], mix(h[s], flat, f), h[s]); keep[s] = np.maximum(keep[s], 1 - ss(r, r + e * .5, d)); info["places"][id_] = dict(at=[round(cx, 1), round(cy, 1)], h=z, dir=round(ang, 1), r=r)
        if id_ == "saghat": q = np.hypot(X - cx, Y - cy); h[s] = np.where(q < 8.2, z - 150 * ss(8.2, 7.2, q), h[s]); info["places"][id_]["pit"] = 150
    say("орындар"); mv = {k: v["at"] for k, v in info["places"].items()}
    # ---- жолдар: құрлық ішінде жер бедерімен жүреді
    c = 2; hs = cv2.resize(h, (W, H), interpolation=cv2.INTER_AREA); g = np.hypot(*np.gradient(blur(hs, 1.5), MU)); ld = cv2.resize(land.astype("u1"), (W, H), interpolation=cv2.INTER_NEAREST) > 0; rs = cv2.resize(rv, (W, H), interpolation=cv2.INTER_AREA); wt = cv2.resize((water > -50).astype("u1"), (W, H), interpolation=cv2.INTER_NEAREST) > 0; cost = 1 + (g * 5.5) ** 2 + (rs < .2) * 22 + (cv2.resize(di, (W, H)) < 1.2) * 6; cost = np.where(ld & ~wt, cost, 1e9); info["roads"], info["bridges"] = [], []; road = np.full(h.shape, 1e6, "f4"); link = [(a, b) for r_ in A.ROADS for a, b in zip(r_[:-1], r_[1:])] + [("ordatas", "ushyrau"), ("tuzaqala", "eskikopir"), ("qaqpatau", "tuime"), ("tuime", "korikti"), ("qaqpatau", "saghat"), ("aqjar", "kesh"), ("jelqala", "tynyq"), ("oshaq", "tynyq"), ("atagash", "aiday"), ("shynyqala", "suiek"), ("iyq", "turegel"), ("tuspaq", "tuiyqport"), ("kesh", "shamqorgan"), ("atbazar", "janartau")]; rid = {p["id"]: p["r"] for p in w["PLACES"]}; seen = set()
    for a, b in link:
        if rid[a] != rid[b] or frozenset((a, b)) in seen or a not in mv or b not in mv: continue
        seen.add(frozenset((a, b))); p, q = mv[a], mv[b]; x0, x1, y0, y1 = int(max(0, min(p[0], q[0]) - 70)), int(max(p[0], q[0]) + 70), int(max(0, min(p[1], q[1]) - 70)), int(min(H, max(p[1], q[1]) + 70)); o = np.array(route(cost[y0:y1, x0:x1].astype("f8").copy(), int(p[1]) - y0, int(p[0]) - x0, int(q[1]) - y0, int(q[0]) - x0), float)
        if len(o) < 4: say("  жол жоқ:", a, b); continue
        o = o[:, ::-1] + (x0 + .5, y0 + .5); k_ = 7; o = np.stack([np.convolve(np.pad(o[:, i], k_ // 2, "edge"), np.ones(k_) / k_, "valid") for i in (0, 1)], 1)[::2]; o = np.vstack([o, [q]]); d, t = poly_dist(o, 5); road = np.minimum(road, d); info["roads"].append(dict(a=a, b=b, p=np.round(o, 1).tolist())); r_ = at(rv, o[:, 0], o[:, 1]); on = r_ < .1
        for g_ in np.split(np.flatnonzero(on), np.flatnonzero(np.diff(np.flatnonzero(on)) > 1) + 1):
            if len(g_): j = g_[len(g_) // 2]; j0, j1 = max(0, j - 3), min(len(o) - 1, j + 3); v = o[j1] - o[j0]; info["bridges"].append(dict(at=np.round(o[j], 1).tolist(), dir=round(math.degrees(math.atan2(v[0], v[1])), 1), span=round(float(len(g_) * 2 + 3.4), 1)))
    m = (road < 2.6) & land & (keep < .5); f = (1 - ss(.35, 2.6, road)) * m; h = mix(h, blur(h, 6), f * .85); say("жолдар", len(info["roads"]), "көпір", len(info["bridges"]))
    # ---- теңіз түбі
    d = do * MU; sea = 1.0 + 24 * (1 - np.exp(-d / (120 - 85 * blur(cl, 6)))) + 60 * ss(90, 900, d) + 70 * ss(700, 2600, d); sea = sea * (1 + n4 * .5) + n5 * 1.6 * ss(10, 60, d); h = np.where(land, np.maximum(h, np.where(sw | (rv < 0) | (water > -50), -9, .25)), -np.maximum(sea, .6)); e = blur(h, 1.2); h = np.where((di < 1.2) & (do < 1.2) & (cl < .4), e, h)
    save("h", h.astype("f4")); save("rv", rv); save("road", road); save("water", water); save("keep", keep); save("cliff", cl); (CACHE / "info.json").write_text(json.dumps(info, ensure_ascii=False)); say("дайын: ең биігі", round(float(h.max())), "м, ең тереңі", round(float(h.min())))
if __name__ == "__main__": main()
