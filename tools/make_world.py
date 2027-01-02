"""Unreal картасының деректерін есептейді: жер бедері, жол, өзен, орман, тас, шөп.
    python3 tools/make_world.py
Координат Godot-тағыдай: x оңға, y жоғары, z оңтүстікке қарай, өлшемі метр."""
import json, math, pathlib, struct
import numpy as np
from PIL import Image
OUT = pathlib.Path(__file__).parent.parent / "unreal/SongyAidahar/WorldData"
S = 3.2                       # ойындағы аңғардан неше есе үлкен
RX, RZ, CZ = 108 * S, 142 * S, -8 * S
rng = np.random.default_rng(7)

# ---------------------------------------------------------------- шу
def perlin(x, y, seed):
    r = np.random.default_rng(seed); p = r.permutation(256); p = np.concatenate([p, p]); g = r.uniform(0, 2 * np.pi, 256)
    xi, yi = np.floor(x).astype(int), np.floor(y).astype(int); xf, yf = x - xi, y - yi; xi &= 255; yi &= 255
    f = lambda t: t * t * t * (t * (t * 6 - 15) + 10); u, v = f(xf), f(yf)
    def d(ix, iy, dx, dy): a = g[p[p[ix & 255] + (iy & 255)]]; return np.cos(a) * dx + np.sin(a) * dy
    a = d(xi, yi, xf, yf); b = d(xi + 1, yi, xf - 1, yf); c = d(xi, yi + 1, xf, yf - 1); e = d(xi + 1, yi + 1, xf - 1, yf - 1)
    return (a + u * (b - a) + v * ((c + u * (e - c)) - (a + u * (b - a)))) * 1.5
def fbm(x, z, f, o, seed, ridge=False):
    t = 0; a = 1; n = 0
    for i in range(o):
        v = perlin(x * f + 37.1 * i, z * f - 11.7 * i, seed + i); t = t + (1 - 2 * np.abs(v) if ridge else v) * a; n += a; a *= .5; f *= 2.03
    return t / n
def eroded(x, z, f, o, seed):
    """Эрозия ізі бар тау: тік жерде ұсақ шу әлсірейді, жоталар мен сайлар шығады."""
    x, z = x + fbm(x, z, f * .7, 3, seed + 90) * .22 / f, z + fbm(x, z, f * .7, 3, seed + 95) * .22 / f; t = 0; a = 1; gx = gz = 0; n = 0
    for i in range(o):
        u, w = x * f + 13.7 * i, z * f - 9.1 * i; h = .01; v = perlin(u, w, seed + i); gx = gx + (perlin(u + h, w, seed + i) - v) / h * a * .8; gz = gz + (perlin(u, w + h, seed + i) - v) / h * a * .8
        r = 1 - np.abs(v) * 1.6; t = t + a * r / (1 + gx * gx + gz * gz); n += a; a *= .47; f *= 2.05
    return t / n
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
mix = lambda a, b, t: a + (b - a) * t

# ---------------------------------------------------------------- орындар
P = {k: np.array(v, float) * S for k, v in dict(start=(0, 100), ambush=(4, 72), cross=(8, 46), camp=(-62, 36), lake=(66, 18), stones=(50, -54), hand=(-58, -36), gate=(0, -91), auyl=(56, 74), grove=(-40, -78), smith=(38, -84), nest_ice=(84, -34), nest_stone=(-30, -50), nest_wood=(-66, 80), fire2=(22, -26), fire3=(-6, -74)).items()}
P["mouth"] = P["start"]; P["arena"] = P["gate"] + (0, -25); P["giant"] = P["hand"] + (-40, -6); P["ribbon"] = P["cross"]
LAKE_R = 52.0
FLAT = [("start", 16, 7), ("ambush", 16, 5), ("cross", 14, 4), ("camp", 24, 10), ("lake", LAKE_R + 6, 0), ("stones", 18, 15), ("hand", 18, 17), ("giant", 24, 17), ("gate", 9, 10), ("arena", 20, 10), ("auyl", 30, 7), ("grove", 20, 14), ("smith", 16, 12), ("nest_ice", 14, 26), ("nest_stone", 13, 22), ("nest_wood", 14, 13), ("fire2", 10, 8), ("fire3", 10, 10)]
W = lambda *a: np.array(a, float) * S
TRAILS = [("start", "ambush"), ("ambush", "cross"), ("cross", W(-28, 44)), (W(-28, 44), "camp"), ("cross", W(34, 32)), (W(34, 32), "lake"), ("cross", W(2, 8)), (W(2, 8), "fire2"), ("fire2", "stones"), (W(2, 8), W(-34, -14)), (W(-34, -14), "hand"), ("fire2", "fire3"), ("fire3", "gate"), ("gate", "arena"), ("ambush", "auyl"), ("auyl", W(34, 32)), ("fire3", "grove"), ("fire3", "smith"), ("smith", "stones"), ("stones", "nest_ice"), (W(-34, -14), "nest_stone"), ("camp", "nest_wood")]
at = lambda q: P[q] if isinstance(q, str) else q
# Өзен: көлден шығып, тауға ҚАРАЙ ағады
RIVER = np.array([P["lake"] + (30, -44), P["lake"] + (58, -88), P["lake"] + (52, -150), P["lake"] + (86, -215), P["lake"] + (150, -270), P["lake"] + (205, -345), P["lake"] + (290, -400), P["lake"] + (372, -470)])
def smooth_line(pts, n):
    t = np.linspace(0, len(pts) - 1, n); i = np.clip(t.astype(int), 0, len(pts) - 2); u = (t - i)[:, None]
    g = lambda k: pts[np.clip(k, 0, len(pts) - 1)]
    a, b, c, d = g(i - 1), g(i), g(i + 1), g(i + 2)
    return .5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u ** 2 + (3 * b - a - 3 * c + d) * u ** 3)
river = smooth_line(RIVER, 220)
def seg_dist(x, z, a, b):
    d = b - a; t = np.clip(((x - a[0]) * d[0] + (z - a[1]) * d[1]) / (d @ d), 0, 1); return np.hypot(x - a[0] - d[0] * t, z - a[1] - d[1] * t)
def trail(x, z):
    wx = x + fbm(x, z, .018, 2, 61) * 9; wz = z + fbm(x, z, .018, 2, 71) * 9; d = np.full(np.shape(x), 1e3)
    for a, b in TRAILS: d = np.minimum(d, seg_dist(wx, wz, at(a), at(b)))
    return d
def river_dist(x, z):
    d = np.full(np.shape(x), 1e3)
    for a, b in zip(river[:-1:4], river[4::4]): d = np.minimum(d, seg_dist(x, z, a, b))
    return d
edge = lambda x, z: np.hypot(x / RX, (z - CZ) / RZ)
dist = lambda x, z, k: np.hypot(x - P[k][0], z - P[k][1])
def raw(x, z):
    e = edge(x, z); h = 9 + fbm(x, z, .0042, 4, 21) * 30 + fbm(x, z, .021, 3, 31) * 4.5
    # Аңғар -> орманды етек -> биік таулар: алысырақ әрі биігірек, көз тоятын көлем
    foot = ss(.9, 2.2, e) * (fbm(x, z, .0024, 5, 45) * 70 + 75)
    peak = np.clip(eroded(x, z, .00052, 9, 41) * 1.55 - .10, 0, None) ** 1.15 * 1250
    return h + foot + ss(1.25, 4.4, e) * peak
def height(x, z):
    x, z = np.asarray(x, float), np.asarray(z, float); h = raw(x, z)
    for k, r, y in FLAT:
        d = dist(x, z, k); h = mix(y + fbm(x, z, .12, 2, 51) * .18, h, ss(r, r + 46, d))
    a = dist(x, z, "arena"); door = np.where(z > P["arena"][1], 1 - ss(3.5, 9, np.abs(x - P["arena"][0])), 0)
    h = h + ss(18, 26, a) * (1 - ss(30, 58, a)) * 13 * (1 - door)
    h = h - (1 - ss(LAKE_R - 10, LAKE_R + 2, dist(x, z, "lake"))) * 3.0
    rd = river_dist(x, z); h = h - (1 - ss(3.2, 8.5, rd)) * 2.0
    return h
def slope(x, z, h=1.5): return np.hypot(height(x + h, z) - height(x - h, z), height(x, z + h) - height(x, z - h)) / (2 * h)

# ---------------------------------------------------------------- glb
def glb(path, prims):
    """prims: [(материал, нүктелер, нормальдар, uv, үшбұрыштар)]"""
    bin_, views, acc, pr, mats = b"", [], [], [], []
    def add(a, target, typ, comp, mm=False):
        nonlocal bin_
        raw_ = a.tobytes(); bin_ += b"\0" * (-len(bin_) % 4); views.append(dict(buffer=0, byteOffset=len(bin_), byteLength=len(raw_), target=target)); bin_ += raw_
        d = dict(bufferView=len(views) - 1, componentType=comp, count=len(a) if a.ndim > 1 else a.size, type=typ)
        if mm: d.update(min=[float(v) for v in a.min(0)], max=[float(v) for v in a.max(0)])
        acc.append(d); return len(acc) - 1
    for name, v, n, uv, f in prims:
        v, n, uv = (np.asarray(q, "<f4") for q in (v, n, uv)); f = np.asarray(f).reshape(-1)
        big = len(v) > 65535
        pr.append(dict(attributes=dict(POSITION=add(v, 34962, "VEC3", 5126, True), NORMAL=add(n, 34962, "VEC3", 5126), TEXCOORD_0=add(uv, 34962, "VEC2", 5126)), indices=add(f.astype("<u4" if big else "<u2"), 34963, "SCALAR", 5125 if big else 5123), material=len(mats)))
        mats.append(dict(name=name, doubleSided=True, pbrMetallicRoughness=dict(baseColorFactor=[.6, .6, .6, 1])))
    js = dict(asset=dict(version="2.0", generator="make_world.py"), scene=0, scenes=[dict(nodes=[0])], nodes=[dict(mesh=0, name=path.stem)], meshes=[dict(name=path.stem, primitives=pr)], materials=mats, buffers=[dict(byteLength=len(bin_))], bufferViews=views, accessors=acc)
    j = json.dumps(js, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4); bin_ += b"\0" * (-len(bin_) % 4)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(bin_)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(bin_), 0x004E4942) + bin_)
class Soup:
    """Қырлы модель жинағыш: әр үшбұрыштың нормалі бөлек."""
    def __init__(s): s.m = {}
    def tri(s, mat, a, b, c, ua=(0, 0), ub=(0, 0), uc=(0, 0)):
        a, b, c = map(np.asarray, (a, b, c)); n = np.cross(b - a, c - a); l = np.linalg.norm(n)
        if l < 1e-9: return
        n = n / l; q = s.m.setdefault(mat, ([], [], [])); q[0].extend([a, b, c]); q[1].extend([n] * 3); q[2].extend([ua, ub, uc])
    def save(s, path): glb(path, [(k, np.array(v), np.array(n), np.array(u), np.arange(len(v))) for k, (v, n, u) in s.m.items()])
def lump(r, rough, seed, seg=18, squash=(1, 1, 1)):
    th = np.linspace(0, np.pi, seg // 2 + 1); ph = np.linspace(0, 2 * np.pi, seg + 1); T, F = np.meshgrid(th, ph, indexing="ij")
    v = np.stack([np.sin(T) * np.cos(F), np.cos(T), np.sin(T) * np.sin(F)], -1)
    k = perlin(v[..., 0] * 1.4 + v[..., 1] + 50, v[..., 2] * 1.4 - v[..., 1] * .8 + 50, seed) + .4 * perlin(v[..., 0] * 3.1 + v[..., 1] * 2 + 90, v[..., 2] * 3.1 + 90, seed + 1)
    v = v * (1 + k[..., None] * rough) * r * np.array(squash); v[:, -1] = v[:, 0]; v[0] = v[0, 0]; v[-1] = v[-1, 0]; return v
def add_grid(s, mat, v, off=(0, 0, 0), uv=(0, 0)):
    v = v + np.array(off)
    for i in range(v.shape[0] - 1):
        for j in range(v.shape[1] - 1):
            a, b, c, d = v[i, j], v[i, j + 1], v[i + 1, j], v[i + 1, j + 1]; s.tri(mat, a, b, c, uv, uv, uv); s.tri(mat, b, d, c, uv, uv, uv)
def tube(s, mat, pts, r0, r1, n=8, uv0=(0, 0), uv1=(0, 0)):
    pts = [np.array(p, float) for p in pts]; rings = []
    for i, p in enumerate(pts):
        t = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]; t /= np.linalg.norm(t); u = np.cross(t, [1, 0, 0] if abs(t[0]) < .8 else [0, 1, 0]); u /= np.linalg.norm(u); w = np.cross(t, u); k = i / (len(pts) - 1)
        rings.append([p + (u * math.cos(a) + w * math.sin(a)) * mix(r0, r1, k) for a in np.linspace(0, 2 * math.pi, n, endpoint=False)])
    for i in range(len(rings) - 1):
        a_, b_ = (tuple(mix(np.array(uv0), np.array(uv1), k / (len(rings) - 1))) for k in (i, i + 1))
        for j in range(n):
            q = (j + 1) % n; s.tri(mat, rings[i][j], rings[i + 1][j], rings[i][q], a_, b_, a_); s.tri(mat, rings[i][q], rings[i + 1][j], rings[i + 1][q], a_, b_, b_)

# ---------------------------------------------------------------- өсімдік пен тас
def pine(seed):   # uv.x: ұшындағы қар/жарық, uv.y: 0 қабық, 1 жапырақ
    r = np.random.default_rng(seed); s = Soup(); H = r.uniform(8, 11); tube(s, "leaf", [(0, -.8, 0), (0, H * .5, .05), (0, H * .95, 0)], .27, .04, 8)
    for t in range(12):
        u = t / 11; y = mix(1.3, H * .95, u); R = mix(2.7, .3, u ** .85) * r.uniform(.88, 1.1); n = 14 - int(u * 6); turn = r.uniform(0, 6.28); top = np.array([0, y + .55 + R * .3, 0])
        for i in range(n):
            a = turn + 2 * math.pi * i / n; h = math.pi / n; rr = R * r.uniform(.8, 1.12); c = lambda q, l, yy: np.array([math.cos(q) * l, yy, math.sin(q) * l])
            tip = c(a, rr, y - rr * .32); l = c(a - h, R * .6, y); q = c(a + h, R * .6, y); ridge = (top + tip) / 2 + (0, R * .1, 0); sn = r.uniform(.35, .95)
            for f in ((top, l, ridge), (l, tip, ridge), (top, ridge, q), (q, ridge, tip)):
                s.tri("leaf", *f, *[((sn if v is ridge or v is top else .25 if v is tip else 0.), 1.) for v in f])
    return s
def bloom(seed):  # Тылсым жайлаудың гүлдеген ағашы
    r = np.random.default_rng(seed); s = Soup()
    def branch(p, d, l, w, k):
        q = p + d * l; tube(s, "leaf", [p, (p + q) / 2 + r.uniform(-.2, .2, 3) * l * .3, q], w, w * .6, 7)
        if k == 0 or l < .9: 
            for _ in range(42):   # гүл шоғыры: ұсақ ромб жапырақтар
                n = r.normal(0, 1, 3); n /= np.linalg.norm(n); c = q + n * r.uniform(.35, 1.25) * (1.15, .8, 1.15); u = np.cross(n, r.normal(0, 1, 3)); u /= np.linalg.norm(u); w_ = np.cross(n, u); k_ = r.uniform(.13, .26); t_ = (r.uniform(0, 1), 1)
                s.tri("leaf", c - u * k_, c - w_ * k_ * .6, c + u * k_, t_, t_, t_); s.tri("leaf", c - u * k_, c + u * k_, c + w_ * k_ * .6, t_, t_, t_)
            return
        for _ in range(3): e = d * .55 + r.normal(0, .55, 3) + (0, .25, 0); branch(q, e / np.linalg.norm(e), l * r.uniform(.6, .8), w * .6, k - 1)
    branch(np.array([0, -.5, 0]), np.array([.08, 1, .04]), 3.6, .5, 3); return s
def tuft(seed, n, tall, wide):
    r = np.random.default_rng(seed); s = Soup()
    for _ in range(n):
        a = r.uniform(0, 6.28); d = np.array([math.cos(a), 0, math.sin(a)]); o = d * r.uniform(.02, wide); e = np.array([-d[2], 0, d[0]]) * .02; h = tall * r.uniform(.5, 1.2); mid = o + d * h * .12 + (0, h * .55, 0); top = o + d * h * .42 + (.05, h, 0)
        s.tri("grass", o - e, o + e, mid - e * .8, (0, 0), (0, 0), (.5, 0)); s.tri("grass", o + e, mid + e * .8, mid - e * .8, (0, 0), (.5, 0), (.5, 0)); s.tri("grass", mid - e * .8, mid + e * .8, top, (.5, 0), (.5, 0), (1, 0))
    return s
def flower(seed):
    r = np.random.default_rng(seed); s = Soup()
    for _ in range(5):
        a = r.uniform(0, 6.28); o = np.array([math.cos(a), 0, math.sin(a)]) * r.uniform(0, .3); h = r.uniform(.35, .7); q = o + (r.uniform(-.1, .1), h, r.uniform(-.1, .1)); tube(s, "grass", [o, (o + q) / 2, q], .009, .007, 4)
        for i in range(6): b = i * math.pi / 3; e = lambda t, l, y: q + (math.cos(t) * l, y, math.sin(t) * l); s.tri("glow", q, e(b - .4, .07, .035), e(b, .13, .07)); s.tri("glow", q, e(b, .13, .07), e(b + .4, .07, .035))
    return s
def crystal(seed):
    r = np.random.default_rng(seed); s = Soup()
    for i in range(7): a = r.uniform(0, 6.28); d = np.array([math.cos(a) * .35, 1, math.sin(a) * .35]); h = r.uniform(.8, 2.6); p = np.array([math.cos(a), 0, math.sin(a)]) * r.uniform(0, .5); w = h * .13; tube(s, "crystal", [p - (0, .3, 0), p + d * h * .75], w, w * .9, 6); tube(s, "crystal", [p + d * h * .75, p + d * h], w * .9, .01, 6)
    return s
def isle(seed):   # қалқыған арал
    r = np.random.default_rng(seed); s = Soup(); top = lump(9, .25, seed, 26, (1, .16, 1)); add_grid(s, "turf", top)
    v = lump(8.4, .4, seed + 5, 26, (1, 1, 1)); v[..., 1] = np.where(v[..., 1] > 0, v[..., 1] * .1, v[..., 1] * r.uniform(1.0, 1.5)); k = np.clip(1 + v[..., 1:2] / 14, .15, 1); v[..., [0, 2]] *= k; add_grid(s, "rock", v, (0, -.4, 0)); return s
def cloud(seed):  # жайлауға қонып ұйықтаған бұлт
    r = np.random.default_rng(seed); s = Soup()
    for i in range(9): a = i * 2.4; add_grid(s, "cloud", lump(r.uniform(2.2, 4.2), .16, seed + i, 20, (1.15, .62, 1)), (math.cos(a) * i * .75, 1.1 + r.uniform(0, 1.2) * (1 - i / 10), math.sin(a) * i * .6))
    return s
V = OUT / "veg"
for i in range(3): pine(30 + i).save(V / f"pine_{i}.glb")
for i in range(2): bloom(50 + i).save(V / f"bloom_{i}.glb"); tuft(70 + i, 22, .6, .3).save(V / f"grass_{i}.glb"); cloud(120 + i * 20).save(V / f"cloud_{i}.glb"); isle(150 + i).save(V / f"isle_{i}.glb")
tuft(80, 13, .75, .24).save(V / "dry_0.glb"); flower(90).save(V / "flower_0.glb"); crystal(95).save(V / "crystal_0.glb")
for i in range(3): s = Soup(); add_grid(s, "rock", lump(1, .55, 40 + i * 3, 26)); s.save(V / f"rock_{i}.glb")
s = Soup(); [s.tri("rock", *f) for f in [np.array(q, float) for q in (((8, 19, 29), (12, 19, 29), (8, 21, 29)), ((12, 21, 31), (8, 21, 31), (12, 19, 31)), ((8, 19, 29), (8, 21, 31), (12, 19, 31)))]]; s.save(OUT / "calibration.glb")

# ---------------------------------------------------------------- жер торы
def axis(lo, hi, end0, end1, step=2.5, grow=1.04):
    mid = np.arange(lo, hi + .1, step); out = []
    for sgn, start, end in ((-1, mid[0], end0), (1, mid[-1], end1)):
        d, p, q = step, start, []
        while (p > end if sgn < 0 else p < end): d = min(d * grow, 34); p += sgn * d; q.append(p)
        out.append(q)
    a = np.array(out[0][::-1] + list(mid) + out[1]); n = (len(a) - 1) // 8 * 8 + 1; return a[:n]
xs = axis(-385, 385, -3300, 3300); zs = axis(-500, 440, -3500, 3400)
X, Z = np.meshgrid(xs, zs); Y = height(X, Z); dzdz, dydx = np.gradient(Y, zs, xs); N = np.stack([-dydx, np.ones_like(Y), -dzdz], -1); N /= np.linalg.norm(N, axis=-1, keepdims=True)
nx, nz = (len(xs) - 1) // 8, (len(zs) - 1) // 8; terrain = []
for j in range(8):
    for i in range(8):
        sl = np.s_[j * nz:(j + 1) * nz + 1, i * nx:(i + 1) * nx + 1]; w = nx + 1; k = (np.arange(nz)[:, None] * w + np.arange(nx)).ravel()
        f = np.stack([k, k + w, k + 1, k + 1, k + w, k + w + 1], -1); v = np.stack([X[sl], Y[sl], Z[sl]], -1).reshape(-1, 3)
        name = f"land_{j}{i}"; glb(OUT / "land" / f"{name}.glb", [("ground", v, N[sl].reshape(-1, 3), v[:, [0, 2]] / 100, f)]); terrain.append(name)
# Маска: R жол, G орман, B өзен мен көл жағасы
B0, B1, M = -1400., 1400., 2048
gx, gz = np.meshgrid((np.arange(M) + .5) / M * (B1 - B0) + B0, (np.arange(M) + .5) / M * (B1 - B0) + B0); grove = lambda x, z: fbm(x, z, .0075, 3, 77) + ss(.72, 1.0, edge(x, z)) * .3 - .05
r_ = 1 - ss(1.0, 3.4, trail(gx, gz)); plaza = np.zeros_like(r_)
for k, r in (("camp", 13), ("auyl", 14), ("cross", 6), ("smith", 8), ("arena", 12), ("start", 7), ("fire2", 5), ("fire3", 5)): plaza = np.maximum(plaza, (1 - ss(r * .5, r * 1.3, dist(gx, gz, k))) * .75)
g_ = np.clip(grove(gx, gz) * 2.2 + .35, 0, 1); b_ = np.maximum(1 - ss(4, 13, river_dist(gx, gz)), 1 - ss(LAKE_R, LAKE_R + 12, dist(gx, gz, "lake")))
Image.fromarray((np.stack([np.maximum(r_, plaza), g_, b_], -1) * 255).astype("u1")).save(OUT / "T_Mask.png")
Image.fromarray(np.clip((Y - Y.min()) / (Y.max() - Y.min()) * 65535, 0, 65535).astype("<u2")).save(OUT / "height_preview.png")
# Өзен таспасы мен көл беті
L = np.r_[0, np.cumsum(np.hypot(*np.diff(river, axis=0).T))]; T = np.gradient(river, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); W_ = np.stack([-T[:, 1], T[:, 0]], -1)
ry = np.maximum.accumulate(np.maximum(height(river[:, 0], river[:, 1]) + .9, .02)); v, uv, f = [], [], []
for i in range(len(river)):
    for j in range(5): q = river[i] + W_[i] * (j / 4 - .5) * 11; v.append((q[0], ry[i], q[1])); uv.append((j / 4, L[i] / 10))
for i in range(len(river) - 1):
    for j in range(4): a = i * 5 + j; f += [(a, a + 1, a + 5), (a + 1, a + 6, a + 5)]
glb(OUT / "land" / "river.glb", [("water", v, np.tile([0, 1, 0], (len(v), 1)), uv, f)])
A = np.linspace(0, 2 * np.pi, 97); v = [(P["lake"][0], .0, P["lake"][1])] + [(P["lake"][0] + math.cos(a) * (LAKE_R + 3), .0, P["lake"][1] + math.sin(a) * (LAKE_R + 3)) for a in A]
glb(OUT / "land" / "lake.glb", [("water", v, np.tile([0, 1, 0], (len(v), 1)), [(q[0] / 40, q[2] / 40) for q in v], [(0, i + 1, i) for i in range(1, 97)])])

# ---------------------------------------------------------------- шашу
free = lambda x, z: np.minimum.reduce([trail(x, z) - 4.5, river_dist(x, z) - 9] + [dist(x, z, k) - r - 2 for k, r, _ in FLAT])
def scatter(n, box, keep):
    x, z = rng.uniform(box[0], box[1], n), rng.uniform(box[2], box[3], n); m = keep(x, z); return x[m], z[m]
def rows(x, z, s0, s1, sink=0., tall=1.12):
    k = rng.uniform(s0, s1, len(x)); return np.stack([x, height(x, z) - sink, z, rng.uniform(0, 360, len(x)), k, k * rng.uniform(.9, tall, len(x))], -1).astype("<f4")
bank = {}
def put(name, r):
    (OUT / "scatter").mkdir(exist_ok=True); (OUT / "scatter" / f"{name}.bin").write_bytes(r.tobytes()); bank[name] = len(r)
big = (-1150, 1150, -1350, 1250)
x, z = scatter(150000, big, lambda x, z: (free(x, z) > 1) & (grove(x, z) + rng.uniform(-.14, .1, len(x)) > .03) & (slope(x, z) < .95) & (height(x, z) < 250 + rng.normal(0, 25, len(x)))); sel = rng.permutation(len(x))[:30000]; x, z = x[sel], z[sel]
for i in range(3): put(f"pine_{i}", rows(x[i::3], z[i::3], .65, 1.4, .3, 1.2))
x, z = scatter(9000, big, lambda x, z: (edge(x, z) < 1.2) & (free(x, z) > 3)); sel = rng.permutation(len(x))[:900]; x, z = x[sel], z[sel]
for i in range(3): q = rows(x[i::3], z[i::3], .5, 3.2, .2); q[:, 5] *= .75; put(f"rock_{i}", q)
open_ = lambda x, z: (edge(x, z) < 1.02) & (trail(x, z) > 1.6) & (dist(x, z, "lake") > LAKE_R + 3) & (river_dist(x, z) > 6) & (slope(x, z) < .8)
meadow = lambda x, z: open_(x, z) & (grove(x, z) < .1)
x, z = scatter(60000, (-350, 350, -480, 430), meadow); put("dry_0", rows(x[:14000], z[:14000], .7, 1.5, .04))
x, z = scatter(150000, (-350, 350, -480, 430), lambda x, z: open_(x, z) & (fbm(x, z, .03, 2, 88) + rng.uniform(-.3, .3, len(x)) > -.08))
for i in range(2): put(f"grass_{i}", rows(x[i::2][:32000], z[i::2][:32000], .8, 1.8, .04))
x, z = scatter(60000, (-350, 350, -480, 430), lambda x, z: open_(x, z) & (fbm(x, z, .022, 2, 99) > .12)); put("flower_0", rows(x[:12000], z[:12000], .8, 1.7, .02))
x, z = scatter(4000, (-340, 340, -470, 420), lambda x, z: (edge(x, z) < .95) & (free(x, z) > 2)); put("crystal_0", rows(x[:130], z[:130], .6, 2.0, .1))
x, z = scatter(6000, (-340, 340, -470, 420), lambda x, z: (edge(x, z) < .92) & (free(x, z) > 6) & (grove(x, z) < .06) & (slope(x, z) < .4))
for i in range(2): put(f"bloom_{i}", rows(x[i:90:2], z[i:90:2], .8, 1.7, .2)); put(f"cloud_{i}", rows(x[100 + i:124:2], z[100 + i:124:2], .8, 1.7, .3))
isles = []
for i in range(16): a = i * 2.4; r = 90 + i * 17; q = (math.cos(a) * r * .8, math.sin(a) * r - 40); isles.append((q[0], float(height(*q)) + rng.uniform(45, 120), q[1], rng.uniform(0, 360), rng.uniform(.6, 2.0), rng.uniform(.6, 1.4)))
isles = np.array(isles, "<f4"); put("isle_0", isles[::2]); put("isle_1", isles[1::2]); q = isles.copy(); q[:, 1] += 1.2 * q[:, 5]; q[:, 4] *= .55; q[:, 5] = q[:, 4]; put("bloom_isle", q)
flock = P["cross"] + rng.normal(0, 9, (26, 2)); put("sheep", rows(flock[:, 0], flock[:, 1], .9, 1.1))

props = json.loads((OUT / "props/props.json").read_text()); props["props"].pop("camp_05", None)
zone_y = {k: float(height(*P[k])) for k in P}; zone_y["lake"] = 0.
place = []
for n, p in props["props"].items():
    z_ = p["zone"]
    if not z_: continue
    k = 2.3 if z_ == "lake" and n != "lake" else 1.
    if n == "lake": continue              # мұз беті бөлек жасалды
    c = np.array([P[z_][0], zone_y[z_], P[z_][1]]) + np.array(p["at"]) * k
    place.append(dict(mesh=n, at=[round(float(q), 3) for q in c], basis=p["basis"], scale=k, zone=z_))
rot = lambda d: [[math.cos(math.radians(d)), 0, -math.sin(math.radians(d))], [0, 1, 0], [math.sin(math.radians(d)), 0, math.cos(math.radians(d))]]
place.append(dict(mesh="giant", at=[float(P["giant"][0]), zone_y["giant"] - 2, float(P["giant"][1])], basis=rot(82), scale=1.6, zone="giant"))
place.append(dict(mesh="griffin", at=[40., 120., 40.], basis=rot(40), scale=1.6, zone="sky"))
for k, o in (("cross", (3.2, 0)), ("fire2", (3.2, 0)), ("fire3", (3.2, 0)), ("auyl", (0, 0)), ("camp", (0, 0))): place.append(dict(mesh="campfire", at=[float(P[k][0] + o[0]), float(height(P[k][0] + o[0], P[k][1] + o[1])), float(P[k][1] + o[1])], basis=rot(0), scale=1., zone="fire")); props["lamps"].append(dict(zone=k, at=[o[0], 1.3, o[1]], color="ff9444", energy=4.5, reach=13))
lamps = [dict(at=[float(P[l["zone"]][0] + l["at"][0]), zone_y[l["zone"]] + l["at"][1], float(P[l["zone"]][1] + l["at"][2])], color=l["color"], energy=l["energy"], reach=l["reach"], zone=l["zone"]) for l in props["lamps"]]
world = dict(bounds=[B0, B1], terrain=terrain, scatter=bank, materials=props["materials"], place=place, lamps=lamps, start=[float(P["start"][0]), zone_y["start"], float(P["start"][1])], points={k: [float(v[0]), zone_y.get(k, 0), float(v[1])] for k, v in P.items()})
(OUT / "world.json").write_text(json.dumps(world, indent=1, ensure_ascii=False))
print("жер", X.size, "нүкте, биіктік", round(float(Y.min())), "...", round(float(Y.max())), "м; дана:", bank, "; орналасқан нысан:", len(place), "шам:", len(lamps))
# Әр glb-дегі материалдардың реті: Unreal слоттарын дәл сәйкестендіру үшін
def slots_of(p): b = p.read_bytes(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); return [j["materials"][q["material"]]["name"] for q in j["meshes"][0]["primitives"]]
(OUT / "slots.json").write_text(json.dumps({p.stem: slots_of(p) for d in ("land", "veg", "props") for p in sorted((OUT / d).glob("*.glb")) if (d, p.stem) != ("props", "lake")}))
