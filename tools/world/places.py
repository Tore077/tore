"""Картадағы әр орынды салады: көше, қабырға, үйлер, айлақ, ғажайыптар. Шығысы: world/data/places.dat + places.json."""
from common import *
import zlib
MET = json.loads((CACHE / "props.json").read_text()); INFO = json.loads((DATA / "world.json").read_text()); PL = {p["id"]: p for p in INFO["places"]}
_im = cv2.imdecode(np.frombuffer((DATA / "height.dat").read_bytes(), "u1"), cv2.IMREAD_UNCHANGED); G_ = _im.reshape(3200, 6600, -1) if _im.ndim == 3 else _im
if _im.ndim == 3 and _im.shape[2] >= 3: G_ = _im[..., 0].astype("i4") + _im[..., -1].astype("i4") * 256          # "LA": төменгі байт сұр, жоғарғысы альфа
HM = np.asarray(G_, "f4") / 32. - 256.
def hgt(x, z):
    """Godot-тағы WGround.height-пен бірдей."""
    u = np.clip((np.asarray(x, "f8") + 16500) / 5 - .5, 0, 6598.99); v = np.clip((np.asarray(z, "f8") + 8000) / 5 - .5, 0, 3198.99); i, j = u.astype(int), v.astype(int); a, b = u - i, v - j; return (HM[j, i] * (1 - a) + HM[j, i + 1] * a) * (1 - b) + (HM[j + 1, i] * (1 - a) + HM[j + 1, i + 1] * a) * b
OUT, TREES = {}, []
BIG = {"mangi", "ordatas"}
class Site:
    """Жергілікті остер: +Z орынның қарайтын жағы (теңізге не төменге), метр."""
    def __init__(s, id_, cx=None, cz=None, dir_=None, R=None):
        p = PL.get(id_, {}); s.id = id_; s.cx = cx if cx is not None else p["at"][0] * 10 - 16500; s.cz = cz if cz is not None else p["at"][1] * 10 - 8000; s.dir = p.get("dir", 0) if dir_ is None else dir_; s.R = R or (p.get("r") or 5) * 10; a = math.radians(s.dir); s.c, s.s = math.cos(a), math.sin(a); s.r = np.random.default_rng(abs(hash_(id_))); s.it, s.lamps, s.fires, s.smokes, s.leaf = {}, [], [], [], []; n = int(s.R * 2 + 80); s.n = n; s.occ = np.zeros((n, n), "u1"); s.paths = []; s.extra = {}; s.h0 = float(hgt(s.cx, s.cz)); OUT[id_] = s
    def w(s, x, z): return s.cx + x * s.c + z * s.s, s.cz - x * s.s + z * s.c
    def loc(s, X, Z): dx, dz = X - s.cx, Z - s.cz; return dx * s.c - dz * s.s, dx * s.s + dz * s.c
    def h(s, x, z): return hgt(*s.w(np.asarray(x, "f8"), np.asarray(z, "f8")))
    def px(s, P): return np.round(np.asarray(P, float) + s.n / 2).astype("i4")
    def quad(s, x, z, w, d, yaw, m=0.): a = math.radians(yaw); c, q = math.cos(a), math.sin(a); return np.array([(x + u * c + v * q, z - u * q + v * c) for u, v in ((-w / 2 - m, -d / 2 - m), (w / 2 + m, -d / 2 - m), (w / 2 + m, d / 2 + m), (-w / 2 - m, d / 2 + m))])
    def free(s, q): m = np.zeros_like(s.occ); cv2.fillConvexPoly(m, s.px(q), 1); return not (s.occ & m).any() and m.any()
    def mark(s, q): cv2.fillConvexPoly(s.occ, s.px(q), 1)
    def disc(s, x, z, r): cv2.circle(s.occ, tuple(int(t) for t in s.px((x, z))), int(r), 1, -1)
    def line(s, P, w): s.paths.append((np.array([s.w(*q) for q in P]), w)); cv2.polylines(s.occ, [s.px(P)], False, 1, max(1, int(round(w))))
    def size(s, part): f = MET[part]["fx"]; return f[1] - f[0], f[3] - f[2]
    def put(s, part, x, z, yaw=0., k=1., y=None, dy=0., col=(1, 1, 1), spin=0., tilt=(0, 0), base="lo", mark=False):
        """y берілмесе жерге қояды: үйдің төрт бұрышын тексереді."""
        k3 = np.broadcast_to(np.asarray(k, float), 3)
        if y is None:
            w, d = s.size(part); q = s.quad(x, z, min(w * k3[0], 60), min(d * k3[2], 60), yaw); H_ = np.append(s.h(q[:, 0], q[:, 1]), s.h(x, z)); y = {"lo": min(H_.max(), H_.min() + 1.5), "min": H_.min(), "mid": H_[-1], "max": H_.max()}[base]
        if mark: s.mark(s.quad(x, z, s.size(part)[0] * k3[0], s.size(part)[1] * k3[2], yaw, .6))
        X, Z = s.w(x, z); a, b, c = math.radians(yaw + s.dir), math.radians(tilt[0]), math.radians(tilt[1]); ca, sa, cb, sb, cc, sc = math.cos(a), math.sin(a), math.cos(b), math.sin(b), math.cos(c), math.sin(c); M = np.array([[ca, 0, sa], [0, 1, 0], [-sa, 0, ca]]) @ np.array([[1, 0, 0], [0, cb, -sb], [0, sb, cb]]) @ np.array([[cc, -sc, 0], [sc, cc, 0], [0, 0, 1]]) @ np.diag(k3); o = np.array([X, y + dy, Z]); s.it.setdefault(part, []).append([*M[0], o[0], *M[1], o[1], *M[2], o[2], *col, spin]); q = float(k3.mean())
        for L in MET[part]["lamps"]: s.lamps.append([*(M @ L[:3] + o), *L[3:6], L[6] * min(q, 3)])
        for L in MET[part]["fires"]: s.fires.append([*(M @ L[:3] + o), L[3] * q])
        for L in MET[part]["smokes"]: s.smokes.append([*(M @ L[:3] + o), L[3] * q])
        return y + dy
    def tree(s, kind, x, z, k=1., tint=0, v=0): X, Z = s.w(x, z); TREES.append([(X + 16500) / 10, (Z + 8000) / 10, kind, k, tint, v]); return float(hgt(X, Z))
def hash_(t): return sum(ord(c) * 131 ** i for i, c in enumerate(t)) % (2 ** 31)
def jit(r, a=.12): v = r.uniform(1 - a, 1 + a); return tuple(np.round(v * r.uniform(1 - a * .5, 1 + a * .5, 3), 3))
def gates(s, R):
    """Жолдар қала шетін қай бұрышта кесіп өтеді."""
    A_ = []
    for rd in INFO["roads"]:
        if s.id not in (rd["a"], rd["b"]): continue
        P = np.array(rd["p"]) * 10 - (16500, 8000); x, z = s.loc(P[:, 0], P[:, 1]); d = np.hypot(x, z); i = np.flatnonzero((d[:-1] - R) * (d[1:] - R) <= 0)
        if len(i): j = i[-1] if rd["a"] == s.id else i[0]; A_.append(math.degrees(math.atan2(x[j], z[j])))
    o = []
    for a in A_:
        if all(abs((a - b + 180) % 360 - 180) > 28 for b in o): o.append(a)
    return o
P2 = lambda a, r: (math.sin(math.radians(a)) * r, math.cos(math.radians(a)) * r)
def rows(s, street, w, houses, wt, gap=(.6, 2.6), end=0., tries=5, col=.12):
    """Көшенің екі жағына үй тізеді."""
    street = np.asarray(street, float); seg = np.linalg.norm(np.diff(street, axis=0), axis=1); L = np.concatenate([[0], np.cumsum(seg)]); n = 0
    for sd in (-1, 1):
        t = 2.
        while t < L[-1] - end:
            ok = False
            for _ in range(tries):
                part = s.r.choice(houses, p=np.array(wt) / sum(wt)); W, D = s.size(part); c = t + W / 2
                if c > L[-1]: break
                x, z = np.interp(c, L, street[:, 0]), np.interp(c, L, street[:, 1]); x1, z1 = np.interp(min(c + 2, L[-1]), L, street[:, 0]), np.interp(min(c + 2, L[-1]), L, street[:, 1]); x0, z0 = np.interp(c - 2, L, street[:, 0]), np.interp(c - 2, L, street[:, 1]); dx, dz = x1 - x0, z1 - z0; q = math.hypot(dx, dz) or 1; nx, nz = -dz / q * sd, dx / q * sd; o = w / 2 + D / 2 + s.r.uniform(.4, 1.8); hx, hz = x + nx * o, z + nz * o; yaw = math.degrees(math.atan2(-nx, -nz)) + s.r.uniform(-4, 4); Q = s.quad(hx, hz, W, D, yaw, .1)
                if s.free(Q) and np.ptp(s.h(Q[:, 0], Q[:, 1])) < 4.5: s.put(part, hx, hz, yaw, col=jit(s.r, col)); s.mark(s.quad(hx, hz, W, D, yaw, .7)); t += W + s.r.uniform(*gap); ok = True; n += 1; break
            if not ok: t += 2.5
    return n
def fill(s, houses, wt, R, n, streets, m=1.2, col=.12):
    c = 0; pts = np.vstack([np.asarray(q, float) for q in streets]) if streets else np.zeros((1, 2))
    for _ in range(n):
        a, d = s.r.uniform(0, 360), R * math.sqrt(s.r.random()); x, z = P2(a, d); part = s.r.choice(houses, p=np.array(wt) / sum(wt)); W, D = s.size(part); j = pts[np.argmin(np.hypot(pts[:, 0] - x, pts[:, 1] - z))]; yaw = math.degrees(math.atan2(j[0] - x, j[1] - z)) + s.r.uniform(-8, 8); Q = s.quad(x, z, W, D, yaw, m)
        if np.hypot(*Q.T).max() < R and s.free(Q) and np.ptp(s.h(Q[:, 0], Q[:, 1])) < 4.5: s.put(part, x, z, yaw, col=jit(s.r, col)); s.mark(Q); c += 1
    return c
def ringwall(s, R, G_a, wall="wall10", tower="wtower", gate="gate", every=5, L=10., gw=9., col=(1, 1, 1), arc=None):
    n = int(round(2 * math.pi * R / L)); y = []
    for i in range(n):
        a = i * 360 / n
        if any(abs((a - g + 180) % 360 - 180) < math.degrees(gw / R) for g in G_a): continue
        if arc and not arc(a): continue
        x, z = P2(a, R)
        if s.h(x, z) < .2: continue
        s.put(wall, x, z, a, base="mid", dy=-.3, col=col, k=(2 * math.pi * R / n / L, 1, 1))
        if every and i % every == 0 and tower: x, z = P2(a + 180 / n, R + .4); s.put(tower, x, z, a, base="mid", col=col)
    if gate: [s.put(gate, *P2(g, R), g, base="mid", col=col) for g in G_a]
def street(s, a, r0, r1, bend=.12, n=9):
    t = np.linspace(0, 1, n); k = s.r.uniform(-bend, bend); return [P2(a + math.degrees(k) * math.sin(math.pi * q), r0 + (r1 - r0) * q) for q in t]
def dress(s, streets, w, lamp="post", step=26, props=("crates", "barrels", "cart"), dens=.5):
    for st in streets:
        st = np.asarray(st, float); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(st, axis=0), axis=1))]); t = 6.; sd = 1
        while t < L[-1] - 4:
            x, z = np.interp(t, L, st[:, 0]), np.interp(t, L, st[:, 1]); x1, z1 = np.interp(min(t + 1, L[-1]), L, st[:, 0]), np.interp(min(t + 1, L[-1]), L, st[:, 1]); q = math.hypot(x1 - x, z1 - z) or 1; nx, nz = -(z1 - z) / q * sd, (x1 - x) / q * sd
            if lamp: s.put(lamp, x + nx * (w / 2 - .3), z + nz * (w / 2 - .3), math.degrees(math.atan2(-nx, -nz)) - 90, base="mid")
            if props and s.r.random() < dens: s.put(s.r.choice(props), x - nx * (w / 2 - .9), z - nz * (w / 2 - .9), s.r.uniform(0, 360), base="mid")
            t += step; sd = -sd
def town(s, houses, wt, R, wall=True, rc=20, ring=(.55,), sw=7., fillers=400, lamp="post", deco=("crates", "barrels", "cart"), wallkw={}, extra=3, G_a=None, col=.12):
    g = G_a if G_a is not None else gates(s, R) or [0.]; S = []
    for a in g: S.append(street(s, a, rc, R - 2))
    free_a = [a for a in np.arange(0, 360, 30) if all(abs((a - b + 180) % 360 - 180) > 26 for b in g)]; s.r.shuffle(free_a); chosen = []
    for a in free_a:
        if len(chosen) < extra and all(abs((a - b + 180) % 360 - 180) > 44 for b in chosen): chosen.append(a); S.append(street(s, a, rc, R - 14))
    for q in ring: S.append([P2(a, R * q * (1 + .05 * math.sin(math.radians(a * 3)))) for a in np.arange(0, 361, 10)])
    [s.line(q, sw) for q in S]; s.disc(0, 0, rc); s.paths.append((np.array([s.w(-1, 0), s.w(1, 0)]), rc * 1.7))
    if wall: cv2.circle(s.occ, (s.n // 2, s.n // 2), int(R + 3), 1, 9); ringwall(s, R, g, **wallkw)
    n = sum(rows(s, q, sw, houses, wt, col=col) for q in S); n += fill(s, houses, wt, R - 8, fillers, S, col=col); dress(s, S, sw, lamp, 27, deco); return n, g, S
def pier(s, x, z, yaw, n, ships=(), y=0., lamps=True):
    """Теңізге қарай пирс. yaw: қай бағытқа созылады."""
    for i in range(n): dx, dz = P2(yaw, 5 + i * 10); s.put("pier10", x + dx, z + dz, yaw, y=y)
    if lamps: [s.put("post", x + P2(yaw, 9 + i * 20)[0] + P2(yaw + 90, 1.7)[0], z + P2(yaw, 9 + i * 20)[1] + P2(yaw + 90, 1.7)[1], yaw, y=y + 1.6) for i in range(max(1, n // 2))]
    for part, along, side, turn in ships: dx, dz = P2(yaw, along); ex, ez = P2(yaw + 90, side); s.put(part, x + dx + ex, z + dz + ez, yaw + turn, y=0)
def shore(s, a, lo=5, hi=400, lvl=.6):
    """Ортадан a бағытымен жүргенде су қай жерде басталады."""
    d = np.arange(lo, hi, 2.); x, z = np.sin(np.radians(a)) * d, np.cos(np.radians(a)) * d; q = np.flatnonzero(s.h(x, z) < lvl); return float(d[q[0]]) if len(q) else None
def around(s, part, n, r0, r1, k=(1, 1), face=None, base="mid", dy=0., col=.1, tilt=0., gap=None, ok=None, tries=30):
    P, c = [], 0
    for _ in range(n * tries):
        if c >= n: break
        a, d = s.r.uniform(0, 360), math.sqrt(s.r.uniform(r0 ** 2, r1 ** 2)); x, z = P2(a, d)
        if gap and any((x - u) ** 2 + (z - v) ** 2 < gap ** 2 for u, v in P): continue
        if ok and not ok(x, z): continue
        q = part if isinstance(part, str) else s.r.choice(part); P.append((x, z)); c += 1; yaw = s.r.uniform(0, 360) if face is None else a + face; s.put(q, x, z, yaw, s.r.uniform(*k), base=base, dy=dy, col=jit(s.r, col), tilt=(s.r.uniform(-tilt, tilt), s.r.uniform(-tilt, tilt)))
    return P
TAJ, TW = ["taj0", "taj1", "taj2", "taj3", "taj4", "taj5"], [3, 3, 2, 3, 1.2, 2.5]
# ================================================================ Тәж
def ordatas():
    s = Site("ordatas"); R = 226; s.put("keep", 0, -26, 0, base="max", dy=.2); s.mark(s.quad(0, -26, 92, 80, 0)); s.put("nwall", 0, 56, 0, base="mid"); s.disc(0, 40, 34); s.put("hall", -62, 44, 60, mark=True); s.put("hall", 66, 40, -64, mark=True); s.put("well", 14, 34, 0, base="mid"); g = gates(s, R); S = []
    for a in g: x, z = P2(a, 62); S.append(street(s, a, 58, R - 2))
    [S.append(street(s, a, 60, R - 14)) for a in np.arange(15, 375, 45) if all(abs((a - b + 180) % 360 - 180) > 20 for b in g)]; S += [[P2(a, R * q) for a in np.arange(0, 361, 8)] for q in (.29, .52, .76)]
    [s.line(q, 7) for q in S]; s.paths.append((np.array([s.w(-1, 36), s.w(1, 36)]), 62)); cv2.circle(s.occ, (s.n // 2, s.n // 2), R + 3, 1, 9); ringwall(s, R, g); n = sum(rows(s, q, 7, TAJ, TW) for q in S); n += fill(s, TAJ + ["barn"], TW + [.5], R - 9, 900, S); dress(s, S, 7); [s.put("stall", *P2(a, 26 + 8 * (i % 2)), 180 + a, dy=0, base="mid", col=(.8 + .3 * (i % 3), .8 + .2 * (i % 2), .8)) for i, a in enumerate((52, 68, 84, -52, -68, -84)) if s.free(s.quad(*P2(a, 26 + 8 * (i % 2)), 2, 2, 0)) or True]; say("Ордатас", n, "үй,", len(g), "қақпа")
def eskikopir():
    s = Site("eskikopir"); s.line([(0, -60), (0, 40)], 17); s.disc(0, -70, 14); z0 = 30.; y = 0.; s.put("ebramp", 0, z0, 0, y=y, col=(1, 1, 1))
    for i in range(9): s.put("ebr", 0, z0 + 22 + i * 44, 0, y=y)
    s.put("ebrx", 0, z0 + 22 + 9 * 44, 0, y=y); town(s, TAJ + ["cot0", "cot1"], TW + [2, 2], 78, wall=False, rc=6, ring=(.62,), fillers=160, G_a=gates(s, 78)); q = shore(s, 38)
    if q: pier(s, *P2(38, q - 6), 38, 5, [("boat", 18, 4, 10), ("ship2", 40, -7, 180)])
def tuzaqala():
    s = Site("tuzaqala"); R = 112; n, g, S = town(s, ["shack", "taj0", "taj3", "barn", "cot1"], [4, 2, 2, 1.4, 2], R, True, 24, (.58,), wallkw=dict(wall="pal", tower="watch", gate=None, every=6, L=10.), deco=("crates", "barrels", "rack", "cart", "rack")); s.put("bassuiek", 0, 4, 0, 1.25, dy=1.2, base="mid"); s.put("camp", 9, 10); s.put("camp", -10, 8)
    [s.put("balli", *P2(a, R - 9), a, base="mid") for a in np.arange(20, 380, 45) if all(abs((a - b + 180) % 360 - 180) > 12 for b in g)]; [s.put("bassuiek", *P2(a + o, R + 2), a, .62, dy=4.8, base="mid") for a in g for o in (-6, 6)]; [s.put("rack", *P2(a, 17), a + 90, base="mid") for a in (100, 140, 220, 260)]; around(s, "bonepile", 8, 14, 60, (.6, .9))
def port(id_, houses, wt, piers, R=None, **kw):
    s = Site(id_); R = R or s.R; s.line([(-R, 14), (R, 14)], 8) if 0 else None; g = gates(s, R) or [180.]; n = town(s, houses, wt, R, wall=False, rc=13, ring=(.6,), fillers=220, G_a=g, extra=4, **kw)[0]
    for a, L, sh in piers:
        q = shore(s, a)
        if q: x, z = P2(a, q - 7); pier(s, x, z, a * .5, L, sh); s.put("crane", *P2(a, q - 14), a * .5 + 40, base="mid"); around_xy(s, ("crates", "barrels", "crates"), x, z, 9, 5)
    return s, n
def around_xy(s, parts, x, z, r, n): [s.put(s.r.choice(parts), x + s.r.uniform(-r, r), z - abs(s.r.uniform(0, r)), s.r.uniform(0, 360), base="mid") for _ in range(n)]
def sarqyt(): port("sarqyt", TAJ + ["cot1"], TW + [2], [(-34, 8, [("ship1", 34, -8, 180), ("ship2", 62, 7.5, 0)]), (6, 10, [("ship1", 40, 8, 0), ("ship1", 76, -8, 180), ("boat", 14, -4, 20)]), (44, 6, [("ship2", 34, 7, 180), ("boat", 16, 4, -10)])])
def ushyrau():
    s = Site("ushyrau"); town(s, ["cot0", "cot1", "cot2", "barn"], [4, 3, 4, 1], 84, wall=False, rc=14, ring=(.6,), fillers=60, deco=("hay", "cart", "barrels", "crates")); s.put("well", 0, 0, base="mid"); around(s, "hay", 9, 60, 92, gap=12); around(s, "fence", 26, 50, 90, gap=9)
def farms():
    s = Site("farms", 0, 0, 0, 40); r = np.random.default_rng(77); n = 0; taken = []
    for rd in INFO["roads"]:
        if PL[rd["a"]]["land"] != "taj": continue
        P = np.array(rd["p"]) * 10 - (16500, 8000); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); t = 330.
        while t < L[-1] - 330:
            i = min(np.searchsorted(L, t), len(P) - 2); d = P[i + 1] - P[i]; d = d / (np.linalg.norm(d) + 1e-6); sd = r.choice([-1, 1]); q = P[i] + np.array([-d[1], d[0]]) * sd * r.uniform(26, 46); h = hgt(q[0] + np.array([-14, 14, 0, 0]), q[1] + np.array([0, 0, -14, 14])); t += r.uniform(240, 460)
            if np.ptp(h) > 5 or h.min() < 3 or any(np.hypot(*(q - u)) < 160 for u in taken) or any(np.hypot(q[0] - (p["at"][0] * 10 - 16500), q[1] - (p["at"][1] * 10 - 8000)) < (p.get("r") or 0) * 10 + 60 for p in PL.values()): continue
            taken.append(q); y = math.degrees(math.atan2(-(-d[1]) * sd, -d[0] * sd)); X, Z = q; a = math.radians(y); f = lambda u, v: (X + u * math.cos(a) + v * math.sin(a), Z - u * math.sin(a) + v * math.cos(a)); s.put(r.choice(["cot0", "cot1", "cot2"]), *f(0, 0), y, col=jit(r)); s.put("barn", *f(17, -7), y - 90, col=jit(r)); s.put("hay", *f(8, -13), base="mid"); s.put("hay", *f(11.5, -14.5), base="mid"); s.put("cart", *f(7, 6), y + 40, base="mid"); s.put("post", *f(-3, 6), y, base="mid"); [s.put("fence", *f(-12 + i * 4.05, 10), y, base="mid") for i in range(8) if i != 3]; [s.put("fence", *f(-14, 8 - i * 4.05), y + 90, base="mid") for i in range(6)]; n += 1
    say("ферма", n)
def bridges():
    s = Site("bridges", 0, 0, 0, 40)
    for b in INFO["bridges"]:
        x, z = b["at"][0] * 10 - 16500, b["at"][1] * 10 - 8000; L = b["span"] * 10 * 1.12; a = math.radians(b["dir"]); e = [hgt(x + math.sin(a) * L / 2 * q, z + math.cos(a) * L / 2 * q) for q in (-1, 1)]; y = float(max(e)) + .15; s.put("arch60", x, z, b["dir"], (1.05, 1, L / 60), y=y)
# ================================================================ элфтер
def atagash():
    s = Site("atagash"); y = s.put("mangi", 0, 0, 0, base="mid", dy=-1); s.disc(0, 0, 62); X, Z = s.w(0, 0); a = math.radians(s.dir); c, q = math.cos(a), math.sin(a)
    for t in MET["mangi"]["tips"]: s.leaf.append([X + t[0] * c + t[2] * q, y + t[1], Z - t[0] * q + t[2] * c, t[3]])
    for i in range(15):
        b = i * 24 + s.r.uniform(-6, 6); d = s.r.uniform(84, 118); x, z = P2(b, d); h = s.tree(4, x, z, k := s.r.uniform(.82, 1.1), 1); s.disc(x, z, 8)
        for j in range(1 + (i % 3 > 0)): s.put("talan", x, z, s.r.uniform(0, 360), (1.0, 1, 1.0), y=h + 13 + j * 11 + s.r.uniform(-2, 3))
    n = fill(s, ["elf0", "elf1", "elf2"], [3, 2, 3], 122, 420, [[(0, 0)]], 2.6); [s.put("elfpost", *P2(b, d), b, base="mid") for d, st in ((66, 24), (100, 18)) for b in np.arange(0, 360, st)]; say("Мәңгі ағаш", n, "үй,", len(s.leaf), "жапырақ шоғыры")
def tasqaqpa():
    s = Site("tasqaqpa"); q = shore(s, 0) or 60; s.put("elfgate", 0, q - 16, 0, base="mid", dy=-.3); s.mark(s.quad(0, q - 16, 46, 20, 0)); s.line([(0, -80), (0, q)], 12); pier(s, 0, q - 7, 0, 9, [("ship2", 38, 8, 0), ("ship2", 66, -8, 180), ("boat", 16, 4, 0)], lamps=False); [s.put("elfpost", sx * 5, z, 90 * sx, base="mid") for sx in (-1, 1) for z in np.arange(-70, q - 24, 16)]; rows(s, [(0, -80), (0, q - 30)], 12, ["elf0", "elf1", "elf2"], [3, 2, 3], (4, 10)); fill(s, ["elf0", "elf2"], [1, 1], 80, 60, [[(0, 0)]], 4); [s.tree(4, sx * s.r.uniform(26, 46), q - 30 - i * 22, s.r.uniform(.6, .85), 1) for sx in (-1, 1) for i in range(3)]
def aiday(): s = Site("aiday"); s.tree(4, 0, 0, .44, 0); s.put("runes", 0, 0, 0, base="mid", k=(1, 1, 1)); [s.put("elfpost", *P2(a, 14), a, base="mid") for a in (40, 160, 280)]
# ================================================================ гномдар
DW, DWW = ["dw0", "dw1", "dw2", "forge"], [3, 3, 2.4, .5]
def qaqpatau():
    s = Site("qaqpatau"); z = -s.R * .55 - 4; s.put("dgate", 0, z, 0, base="mid", y=s.h0 + 3.2); s.mark(s.quad(0, z + 22, 70, 50, 0)); [s.put("dking40", sx * 53, z + 30, 0, y=float(s.h(sx * 53, z + 30))) or s.disc(sx * 53, z + 30, 13) for sx in (-1, 1)]; [s.put("dking40", sx * 34, 34 + i * 26, -90 * sx, .42) or s.disc(sx * 34, 34 + i * 26, 6) for sx in (-1, 1) for i in range(2)]; s.line([(0, z + 40), (0, 108)], 26); st = [[(sx * 40, z + 60), (sx * 46, 20), (sx * 40, 90)] for sx in (-1, 1)]; [s.line(q, 7) for q in st]; n = sum(rows(s, q, 7, DW, DWW) for q in st) + rows(s, [(0, 26), (0, 108)], 46, DW, DWW) + fill(s, DW, DWW, 106, 300, st); dress(s, st, 7, "post", 24, ("crates", "barrels")); say("Тауқақпа", n)
def saghat():
    s = Site("saghat"); H0 = PL["saghat"]["h"]; f = H0 - 150; s.put("dial", 0, 0, 0, 1.55, y=f + .4); s.put("hand1", 0, 0, 0, 1.6, y=f + 12, spin=-.105); s.put("hand2", 0, 0, 0, 1.6, y=f + 9.6, spin=-.0088)          # тілдің астымен адам еркін өтеді
    for y in (-3, -52, -102): s.put("balc", 0, 0, 0, (1.03, 1, 1.03), y=H0 + y)
    for part, a, d, y, sp in (("gear3", 20, 58, -26, .10), ("gear2", 66, 62, -23, -.1667), ("gear3", 150, 60, -74, -.10), ("gear2", 196, 61, -71, .1667), ("gear1", 226, 64, -70, -.273), ("gear3", 262, 58, -122, .10), ("gear2", 306, 62, -119, -.1667), ("gear1", 338, 65, -118, .273), ("gear2", 108, 63, -128, .15), ("gear1", 336, 66, -33, .20)): s.put(part, *P2(a, d), 0, y=H0 + y, spin=sp)
    for a, y, sp in ((0, -66, .1), (90, -38, -.1), (180, -110, .1), (270, -80, -.1)): s.put("gear2", *P2(a, 75), a, y=H0 + y, spin=sp, tilt=(90, 0))
    n = 330
    for i in range(n): a = i * 1080 / n; s.put("stepb", *P2(a, 70.5), a, y=H0 - 2 - 146 * i / n) if abs((146 * i / n) % 49 - 1) > .1 else None
    cv2.circle(s.occ, (s.n // 2, s.n // 2), 92, 1, -1); s.occ[:] = np.maximum(s.occ, 0); fill(s, DW, DWW, s.R + 32, 260, [[(0, 0)]], 2); [s.put("post", *P2(a, 86), a, base="mid") for a in np.arange(0, 360, 24)]
def korikti(): s = Site("korikti"); n = town(s, ["dw0", "dw1", "dw2", "forge"], [3, 3, 2, .9], 104, False, 22, (.6,), fillers=320, deco=("crates", "barrels", "cart"), extra=4)[0]; s.put("dking40", 0, 0, 0, .5, base="mid"); say("Көрікті", n)
def tuime(): s = Site("tuime"); s.put("forge", 0, 0, 0, mark=True); s.put("dw0", -16, -5, 25, mark=True); s.put("dw2", 15, -9, -30, mark=True); s.put("crates", 9, 8, 0, base="mid"); s.put("barrels", -8, 7, 0, base="mid"); s.put("cart", 13, 9, 50, base="mid"); s.put("post", 4, 11, 0, base="mid"); s.put("post", -5, 11, 0, base="mid"); s.put("bench", -4, 8, 180, base="mid"); [s.put("fence", -14 + i * 4.05, 18, 0, base="mid") for i in range(7) if i != 3]
# ================================================================ алыптар, дала
def slopes(s, R, n, parts, wt, lim=.62, gap=7.5, big=()):
    c, P = 0, []
    for _ in range(n * 40):
        if c >= n: break
        a, d = s.r.uniform(0, 360), R * math.sqrt(s.r.random()); x, z = P2(a, d); W = s.size(parts[0])[0]; q = s.h(np.array([x - 5, x + 5, x, x]), np.array([z, z, z - 5, z + 5])); g = math.hypot(q[1] - q[0], q[3] - q[2]) / 10
        if g > lim or q.min() < 2 or any((x - u) ** 2 + (z - v) ** 2 < gap ** 2 for u, v in P): continue
        P.append((x, z)); c += 1; dn = math.degrees(math.atan2(-(q[1] - q[0]), -(q[3] - q[2]))); part = s.r.choice(parts, p=np.array(wt) / sum(wt)); s.put(part, x, z, dn + s.r.uniform(-14, 14), base="mid", col=jit(s.r, .08))
        if g > .3 and part not in ("spire",): s.put("terrace", x, z, dn, (.72, 1, .8), y=float(q.mean()) + .1)
    return P
def iyq():
    s = Site("iyq", R=95); P = slopes(s, 92, 62, ["al0", "al1", "al2", "spire"], [4, 3, 4, 1.3], .7, 9.2); [s.put("post", x + 5, z + 5, 0, base="mid") for x, z in P[::3]]
    q = Site("iyq2", s.cx + 260, s.cz - 40, 200, 80); P = slopes(q, 78, 40, ["al0", "al1", "al2", "spire"], [4, 3, 4, 1.6], .7, 9.2); say("Иық", len(P))
def alaqan(): s = Site("alaqan", R=45); slopes(s, 42, 20, ["al1", "cot0", "cot2", "al0"], [2, 3, 3, 1], .5, 9.5); s.put("well", 0, 0, base="mid"); around(s, "post", 6, 8, 34)
def turegel(): s = Site("turegel"); s.put("sign", 40, 40, 20, base="mid"); around(s, "rock1", 14, 40, 240, (2, 7), dy=-.6, tilt=20)
SAIL = np.array([(1.08, 1.02, .90), (1.04, .92, .72), (.98, .74, .50), (.86, .52, .40), (.66, .72, .78), (.80, .76, .70), (.62, .52, .44)]); SAILP = np.array([5, 4, 2.4, 1.8, 1.4, 3, 1.4]) / 19.
def jelqala():
    s = Site("jelqala"); R = 168; r = s.r; c = 0; [s.put("wag3", *P2(a, 26), a + 90 + 14) or s.disc(*P2(a, 26), 17) for a in (10, 130, 250)]; s.disc(0, 0, 12); s.put("camp", 0, 0, 0, 1.6, base="mid"); g = gates(s, R); [s.line([P2(a, 0), P2(a, R)], 9) for a in g + [45, 135, 225, 315]]
    for d in np.arange(50, R, 9.4):
        n = int(2 * math.pi * d / 7.2)
        for i in range(n):
            a = i * 360 / n + r.uniform(-.6, .6); x, z = P2(a, d + r.uniform(-.9, .9)); part = r.choice(["wag0", "wag2", "wag1"], p=[.52, .36, .12]); W, D = s.size(part); yaw = a + 90 + r.uniform(-16, 16) + (0 if int(d / 9.4) % 2 else 180); Q = s.quad(x, z, min(W, 4.2), min(D, 12), yaw, .15)
            if r.random() < .93 and s.free(Q) and np.ptp(s.h(Q[:, 0], Q[:, 1])) < 2.4: s.put(part, x, z, yaw, base="mid", col=SAIL[r.choice(len(SAIL), p=SAILP)] * r.uniform(.86, 1.12)); s.mark(Q); c += 1
    around(s, "streamer", 26, 20, R, base="mid"); around(s, "camp", 18, 40, R - 10, ok=lambda x, z: s.free(s.quad(x, z, 3, 3, 0))); say("Желқала", c, "арба")
def oshaq():
    s, n = port("oshaq", ["wag0", "wag2", "shack", "barn"], [3, 2, 2, 1], [(-20, 6, [("ship2", 34, 8, 0), ("boat", 14, -4, 0)]), (24, 5, [("ship1", 34, -8, 180)])], deco=("crates", "barrels", "cart")); around(s, "pen", 5, 30, 88, gap=18, ok=lambda x, z: s.free(s.quad(x, z, 13, 13, 0))); around(s, "streamer", 8, 10, 90); s.put("camp", 0, 0, 0, 2.2, base="mid")
def tynyq(): s = Site("tynyq"); around(s, "wagx", 17, 12, 72, gap=13, tilt=4); around(s, "rock0", 9, 74, 80, (2.2, 4.4), dy=.8); around(s, "streamer", 6, 10, 60, tilt=9); s.put("rock3", 0, 0, 0, (4, 9, 4), base="mid", dy=3)
# ================================================================ Шамшырақ
def cliffpos(s, back=0.):
    """Жардың жиегін табады: одан ары биіктік күрт төмендейді."""
    d = np.arange(-60, 220, 2.); h = s.h(np.zeros_like(d), d); q = np.flatnonzero(h < s.h0 - 14); return float(d[q[0]]) - back if len(q) else 0.
def aqjar():
    s = Site("aqjar"); z = cliffpos(s, 20); s.put("aqjar", 0, z, 0, y=s.h0 + .5); s.mark(s.quad(0, z, 84, 70, 0)); s.line([(0, z - 30), (0, -98)], 8); rows(s, [(0, z - 40), (0, -98)], 8, ["fj0", "fj1", "fj2"], [3, 2, 2]); fill(s, ["fj0", "fj1", "fj2"], [3, 2, 2], 98, 160, [[(0, z - 40), (0, -60), (0, -98)]]); dress(s, [[(0, z - 40), (0, -98)]], 8, step=18)
def shamq(): s = Site("shamqorgan"); s.put("shamq", 0, cliffpos(s, 26), 0, y=s.h0 + .4); around(s, "wreck1", 2, 60, 80) if 0 else None
def kesh():
    s, n = port("kesh", ["fj0", "fj1", "fj2"], [3, 2.4, 2.4], [(-30, 6, [("boat", 14, 4, 0), ("ship2", 36, -7, 0)]), (18, 9, [("ship1", 44, 8, 180), ("boat", 14, -4, 9)])]); q = shore(s, -8)
    if q: [s.put("bench", -26 + i * 4.4, q - 11 - (i % 2) * 2.2, 0, base="mid") for i in range(12)]; [s.put("post", -28 + i * 13, q - 13.5, 0, base="mid") for i in range(5)]
    x, z = P2(62, 78); s.put("beacon", x, z, 0, y=max(float(s.h(x, z)), -2.5))
def beacons():
    s = Site("beacons", 0, 0, 0, 40); reg = np.frombuffer((DATA / "region.dat").read_bytes(), "u1").reshape(800, 1650) == R["shamshyraq"] + 1; ed = reg & (cv2.erode(reg.astype("u1"), np.ones((3, 3), "u1")) == 0); ys, xs = np.nonzero(ed); r = np.random.default_rng(5); P = []; k = cv2.blur(reg.astype("f4"), (25, 25))
    for i in np.argsort(k[ys, xs] + r.uniform(0, .05, len(xs))):       # теңізге ең көп шығып тұрған мүйістер
        x, z = xs[i] * 20 - 16500 + 10, ys[i] * 20 - 8000 + 10
        if len(P) >= 13: break
        if any(np.hypot(x - a, z - b) < 620 for a, b in P): continue
        c = [(x + dx, z + dz) for dx in range(-70, 71, 10) for dz in range(-70, 71, 10)]; h = np.array([hgt(a, b) for a, b in c]); g = np.array([np.ptp([hgt(a + 5, b), hgt(a - 5, b), hgt(a, b + 5), hgt(a, b - 5)]) for a, b in c]); q = np.where((h > 3) & (g < 5), h, -1)
        if q.max() < 0: continue
        j = int(q.argmax()); s.put("beacon", *c[j], 0, base="min", dy=.4); s.put("fj1", c[j][0] + 9, c[j][1] + 5, r.uniform(0, 360)); P.append((x, z))
    say("шамшырақ", len(P))
# ================================================================ тұман
def tuspaq():
    s = Site("tuspaq", R=170); P = []
    for a, d, part, k in [(0, 0, "dream1", 1.35)] + [(i * 60 + 12, 42, "dream3", 1.0) for i in range(6)] + [(i * 40, 78, ("dream0", "dream2", "dream1")[i % 3], 1.0) for i in range(9)] + [(i * 26 + 9, 122, ("dream3", "dream0", "dream2", "dream3")[i % 4], .9) for i in range(14)] + [(i * 51, 156, "dream2", .9) for i in range(7)]: s.put(part, *P2(a + s.r.uniform(-5, 5), d), a, k, y=0)
    [s.put("dream4", *P2(a, 60), a, y=0) for a in (20, 140, 260)]; [s.put("dream4", *P2(a, 100), a, (1, 1, 1.05), y=0) for a in (80, 200, 320)]
def water_ok(s, lim=-.35): return lambda x, z: s.h(x, z) < lim
BEDS = ("qaiyqs0", "qaiyqs1", "qaiyqs2"); AFLOAT = .15          # қайықтың судан көтеріңкілігі: едені судың бетінен жоғары
def afloat(s, P=BEDS):
    """Қайықтарды судың бетіне қояды, шамын жағады, ішінде жатқан адамның орнын жазады (WFolk)."""
    s.extra["beds"] = s.extra.get("beds", []); s.lamps = []
    for part in P:
        for q in s.it.get(part, []):
            q[7] = AFLOAT; M = np.array([q[0:3], q[4:7], q[8:11]]); o = np.array([q[3], AFLOAT, q[11]]); f = M @ V3(0, 1.188, 2.16) + o; s.it.setdefault("jalyn", []).append([*M[0], f[0], *M[1], f[1], *M[2], f[2], 1, 1, 1, 0]); s.lamps += [[*(M @ L[:3] + o), *L[3:]] for L in MET[part]["lamps"]]; s.extra["beds"] += np.round([*(M @ V3(0, .072, -1.40) + o), math.degrees(math.atan2(M[0, 2], M[2, 2]))], 2).tolist()
V3 = lambda *a: np.array(a, "f8")
def qaiyqtar(): s = Site("qaiyqtar", R=230); ok = water_ok(s); P = around(s, list(BEDS), 312, 0, 225, gap=7.2, ok=lambda x, z: ok(x, z) and jol_far(*s.w(x, z)) > 6.5, tries=60, tilt=2.2, col=.16); afloat(s); say("қайық", len(P))
JOL = np.array([(-8184, 4936), (-8187, 4916), (-8181, 4896), (-8186, 4874), (-8178, 4852), (-8171, 4830), (-8178, 4808), (-8190, 4788), (-8204, 4771), (-8214, 4754), (-8221, 4739)], "f8")
def spline(P, st=.25):
    """Нүктелерден өтетін жатық қисық (Catmull-Rom), әр st метр сайын: x, z, бағыты."""
    Q = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]]); o = [.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(Q[:-3], Q[1:-2], Q[2:-1], Q[3:]) for t in np.arange(0, 1, .01)] + [P[-1]]; o = np.array(o); L = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(o, axis=0).T))]); q = np.arange(0, L[-1], st); x, z = np.interp(q, L, o[:, 0]), np.interp(q, L, o[:, 1]); return np.stack([x, z, np.degrees(np.arctan2(np.gradient(x), np.gradient(z)))], 1), L[-1]
_JS = spline(JOL)[0]
def jol_far(x, z): return float(np.hypot(_JS[:, 0] - x, _JS[:, 1] - z).min())
DECK, SHAM = .46, (13., 50., 88., 128., 168.)          # тақтайдың биіктігі; шамдар жолдың нешінші метрінде
def uiqy():
    """Ұйқы батпағы (1-тараудың үшінші бөлігі, world/mist.gd): тақтай жол, сөніп қалған бес шам, ұйықтаған адамдардың қайықтары. Жолдың нүктелері мен шамдар places.json ішінде."""
    s = Site("uiqy", -8195, 4835, 0, 130); r = s.r; S, L = spline(JOL); at = lambda m: S[min(len(S) - 1, max(0, int(m / .25)))]; loc = lambda X, Z: (X - s.cx, Z - s.cz); h0 = float(hgt(*JOL[0])) + .07; top = lambda m: DECK + (h0 - DECK) * max(0, 1 - m / 7.) if m < 7 else DECK
    n = int(L // 3.86); st = L / n
    for i in range(n): m = (i + .5) * st; x, z, a = at(m); dy = top(m + 1.93) - top(m - 1.93); s.put(("jol0", "jol1", "jol0", "jol1", "jol2")[int(r.integers(0, 5))] if 3 < i < n - 3 else "jol0", *loc(x, z), a, y=top(m) + r.uniform(-.006, .006), tilt=(-math.degrees(math.atan2(dy, 3.86)), r.uniform(-.8, .8)), col=jit(r, .10))
    x, z, a = S[-1]; f = P2(a, 2.3); E_ = V3(x + f[0], z + f[1]); s.put("alan", *loc(*E_), a, y=DECK - .004); side = lambda u, v: E_ + V3(*P2(a, v)) + V3(*P2(a + 90, u)); s.put("qonbag", *loc(*side(-1.45, 1.35)), a + 90, y=DECK); s.put("qonyrau", *loc(*side(-1.45, 1.35)), a + 90, y=DECK + 2.165)
    bed = side(.55, 3.62); s.put("qaiyqs3", *loc(*bed), a + 84, y=AFLOAT, tilt=(1.2, 1.5)); B = [tuple(bed)]; lamps = []
    for j, m in enumerate(SHAM): x, z, a_ = at(m); sd = 1 if j % 2 else -1; q = V3(x, z) + V3(*P2(a_ + 90, sd * 1.02)); yaw = a_ + (180 if sd > 0 else 0); s.put("shambag", *loc(*q), yaw, y=DECK, tilt=(r.uniform(-2, 2), 0)); g = q + V3(*P2(yaw + 90, .328)); lamps += np.round([g[0], DECK + 2.195, g[1], yaw, m], 3).tolist(); B.append(tuple(q))
    near = []
    for i, m in enumerate(np.arange(20, L - 10, 8.6)):          # жол бойындағы қайықтар: ішіндегі адам анық көрінеді
        for _ in range(12):
            sd = (-1) ** i * (1 if r.random() < .85 else -1); x, z, a_ = at(m + r.uniform(-2.5, 2.5)); o = r.uniform(2.05, 3.3); q = V3(x, z) + V3(*P2(a_ + 90, sd * o)); yaw = a_ + r.uniform(-24, 24) + (180 if r.random() < .5 else 0); e = [q + V3(*P2(yaw, t)) for t in (-2.3, 0, 2.4)]
            if hgt(*q) < -.30 and all(jol_far(*u) > 1.72 for u in e) and all(math.hypot(u[0] - c[0], u[1] - c[1]) > (2.0 if c in B[:6] else 3.4) for c in B for u in e): break
        else: continue
        k = int(r.integers(0, 3)); s.put(BEDS[k], *loc(*q), yaw, y=0, tilt=(r.uniform(-1.8, 1.8), r.uniform(-2.5, 2.5)), col=jit(r, .16)); B.append(tuple(q)); near += np.round([*q, yaw, k, m], 2).tolist()
    c = 0
    for _ in range(4000):                    # тұманда қылаң берген алыс қайықтар
        q = V3(r.uniform(-8262, -8122), r.uniform(4700, 4930)); d = jol_far(*q)
        if c > 34 or hgt(*q) > -.32 or not 6 < d < 48 or any(math.hypot(q[0] - u, q[1] - v) < 7.5 for u, v in B): continue
        if q[1] < 4782 and d > 22: continue          # солтүстігінде «Ұйқыдағы қайықтар» тұр
        s.put(BEDS[int(r.integers(0, 3))], *loc(*q), r.uniform(0, 360), y=0, tilt=(r.uniform(-2, 2), r.uniform(-3, 3)), col=jit(r, .16)); B.append(tuple(q)); c += 1
    afloat(s); s.lamps, s.it["jalyn"] = [], []; del s.it["jalyn"]          # бұл жерде қайықтың шамы да сөніп қалған
    def strew(parts, n, lo, hi, d0, gap, k, y=None, dmax=60, tilt=0., tries=60):
        P = []
        for _ in range(n * tries):
            if len(P) >= n: break
            q = V3(r.uniform(-8268, -8118), r.uniform(4698, 4934)); h, d = float(hgt(*q)), jol_far(*q)
            if not lo < h < hi or not d0 < d < dmax or r.random() > math.exp(-max(0, d - 9) / 26) + .06 or any(math.hypot(q[0] - u, q[1] - v) < gap for u, v in P) or any(math.hypot(q[0] - u, q[1] - v) < 2.7 + gap * .2 for u, v in B): continue
            P.append(tuple(q)); s.put(str(r.choice(parts)), *loc(*q), r.uniform(0, 360), r.uniform(*k), y=(h if y is None else y), tilt=(r.uniform(-tilt, tilt), r.uniform(-tilt, tilt)), col=jit(r, .16))
        return P
    T_ = strew(["quagash0", "quagash1", "quagash2"], 15, -.8, .5, 3.6, 13, (.75, 1.2), dmax=55, tilt=4); B += T_; n1 = len(strew(["qamys0", "qamys1", "qamys2"], 190, -.75, .12, 1.75, 1.5, (.72, 1.25), y=0., tilt=3)); n2 = len(strew(["tungiyq0", "tungiyq1"], 62, -3, -.22, 2.3, 2.4, (.8, 1.35), y=.012))
    s.extra.update(way=np.round([v for i in range(0, len(S), 4) for v in (S[i, 0], top(i * .25), S[i, 1])], 2).tolist(), sham=lamps, near=near, end=np.round([E_[0], DECK, E_[1], a], 3).tolist(), bed=np.round([bed[0], AFLOAT + .072, bed[1], a + 84], 3).tolist()); say("Ұйқы батпағы: жол", round(L), "м, қайық", len(near) // 5, "+", c, "қамыс", n1, "жапырақ", n2)
def tuiyqport(): s = Site("tuiyqport", R=130); s.put("belfry", 0, 0, 12, y=-2.2, tilt=(4, -6)); P = around(s, ["sunk0", "sunk1", "sunk2"], 30, 16, 122, gap=14.5, ok=lambda x, z: s.h(x, z) < 1.2, tilt=9); [it.__setitem__(7, float(-1.8 - s.r.uniform(0, 3.6))) for k in ("sunk0", "sunk1", "sunk2") for it in s.it.get(k, [])]; around(s, list(BEDS), 7, 10, 90, ok=water_ok(s), dy=0); afloat(s)
# ================================================================ шөл
def shynyqala():
    s = Site("shynyqala"); s.put("obelisk", 0, 0, 0, 1.7, base="mid"); n, g, S = town(s, ["sand0", "sand1", "sand2", "sand3"], [3, 2.6, 2, 2], 112, False, 26, (.44, .76), fillers=420, extra=4, deco=("crates", "barrels", "stall", "stall")); [s.put("stall", *P2(a, 19), a + 180, base="mid", col=(.6 + .3 * (i % 3), 1.0, 1.2 - .2 * (i % 4))) for i, a in enumerate(np.arange(0, 360, 30))]; [s.put("obelisk", *P2(a + o, 114), a, base="mid") for a in g for o in (-5, 5)]; say("Айнабазар", n)
def shaiqas(): s = Site("shaiqas"); s.put("burst", 0, 0, 0, 1.5, base="mid", dy=.1); P = []; [s.put(s.r.choice(["shard0", "shard1", "shard1"]), *P2(s.r.uniform(0, 360), d := s.r.uniform(75, 330)), s.r.uniform(0, 360), s.r.uniform(.5, 1.5) * (1.4 - d / 420), base="mid") for _ in range(95)]; [s.put("shard2", *P2(a, s.r.uniform(90, 160)), 0, s.r.uniform(.8, 1.3), base="mid") for a in np.arange(0, 360, 52)]
def suiek(): s = Site("suiek"); [s.put(p, x, z, y, k, base="mid", dy=-1.2, tilt=(0, t)) for p, x, z, y, k, t in (("qangqa0", -6, 4, 25, 1.25, 4), ("qangqa1", 56, -30, 100, 1.2, -14), ("qangqa1", -70, 38, -40, 1.0, 10), ("qangqa0", 34, 74, 150, .85, -6), ("qangqa1", -48, -58, 70, 1.35, 16))]; [s.put("bassuiek", *P2(a, d), a + 40, k, base="mid", dy=.6) for a, d, k in ((70, 34, 1.1), (200, 60, 1.5), (310, 82, .9))]; around(s, "bonepile", 14, 8, 88, (.8, 1.8)); [s.put("tent0", *P2(a, 48), a + 180, base="mid") for a in (110, 120, 131)]; s.put("camp", *P2(120, 41), base="mid"); s.put("cart", *P2(104, 42), 30, base="mid")
# ================================================================ күлді өлке
def atbazar():
    s = Site("atbazar"); n, g, S = town(s, ["gob0", "gob1", "gob2"], [3, 3, 2], 108, True, 25, (.6,), fillers=300, lamp=None, deco=("namepost", "crates", "bonepile", "barrels"), wallkw=dict(wall="ironw", tower=None, gate=None, every=0, L=10.), extra=4); s.put("namepost", 0, 0, 0, 2.0, base="mid"); [s.put("stall", *P2(a, 17), a + 180, base="mid", col=(1.1, .55, .4)) for a in np.arange(0, 360, 36)]; [s.put("camp", *P2(a, 24), 0, 1.2, base="mid") for a in (18, 90, 162, 234, 306)]; around(s, "pen", 6, 40, 96, ok=lambda x, z: s.free(s.quad(x, z, 13, 13, 0)), gap=16); say("Атбазар", n)
def janartau():
    s = Site("janartau", R=60); c = INFO["craters"][0]; cx, cz = c["at"][0] * 10 - 16500, c["at"][1] * 10 - 8000; best = None
    for a in range(0, 360, 6):
        d = np.arange(20, 200, 2.); h = hgt(cx + np.sin(math.radians(a)) * d, cz + np.cos(math.radians(a)) * d); j = int(h.argmax())
        if best is None or h[j] < best[0]: best = (float(h[j]), a, float(d[j]))
    h, a, d = best; q = Site("aiqai", cx + math.sin(math.radians(a)) * (d - 2), cz + math.cos(math.radians(a)) * (d - 2), a + 180, 20); q.put("jetty", 0, 2, 0, y=h + .5); [q.put("gob0", x, -20 - abs(x) * .2, 0) for x in (-9, 9)]; q.put("namepost", 4, -7, 0, base="mid"); say("жанартау жиегі", round(h))
def tottemir(): s = Site("tottemir"); s.put("ironf", 0, 0, 0, base="mid"); s.disc(0, 0, 38); fill(s, ["gob0", "gob1", "gob2"], [1, 1, 1], 88, 60, [[(0, 0)]], 2.5); ringwall(s, 88, gates(s, 88) or [0], "ironw", None, None, 0); [s.put("camp", *P2(a, 60), 0, 1.3, base="mid") for a in (30, 150, 270)]
# ================================================================ Мұзтаң
def qyraukent():
    s = Site("qyraukent"); s.put("posttower", 0, 0, 0, base="mid"); n, g, S = town(s, ["ice0", "ice1", "ice2"], [3, 2.2, 3], 112, False, 20, (.5, .8), fillers=360, extra=4, deco=("parcels", "crates", "parcels")); [s.put("parcels", *P2(a, 13), a, s.r.uniform(.8, 1.2), base="mid") for a in np.arange(0, 360, 45)]; around(s, ["icicle0", "icicle1"], 16, 108, 128, (.6, 1.3)); say("Қыраукент", n)
def algashqy(): s = Site("algashqy"); s.put("algashqy", 0, 0, 180, 1.55, base="mid", dy=1); around(s, ["icicle1", "icicle2", "icicle0"], 20, 84, 118, (.6, 1.2))
def aiazana(): s = Site("aiazana"); s.put("ice0", 0, 0, 0); s.put("parcels", 8, 2, 20, .6, base="mid"); s.put("bench", -2.6, 5.4, 0, base="mid"); s.put("post", 3.4, 6, 0, base="mid"); s.put("camp", 0, 12, 0, .9, base="mid"); around(s, ["icicle0", "icicle1"], 9, 22, 48, (.5, 1.2)); [s.put("fence", -10 + i * 4.05, 17, 0, base="mid") for i in range(6) if i != 2]
# ================================================================ аралдар
def jetikapitan():
    s, n = port("jetikapitan", ["stilt0", "stilt1", "stilt2", "shack", "hullhouse"], [2, 2, 1.4, 1.6, 1], [(-38, 6, [("ship1", 34, -8, 0), ("boat", 12, 4, 0)]), (-6, 8, [("ship2", 40, 8, 180), ("ship1", 66, -8, 0)]), (32, 6, [("ship1", 34, 8, 180), ("ship2", 34, -8, 0)])]); [s.put("mastpole", *P2(a, 15), a, base="mid") for a in np.arange(0, 360, 360 / 7)]; s.put("camp", 0, 0, 0, 2., base="mid")
def tynyshtyq(): s = Site("tynyshtyq", R=60); fill(s, ["stilt0", "stilt1", "stilt2"], [1, 1, 1], 56, 60, [[(0, 0)]], 5); [s.put("totem", *P2(a, 9), a, base="mid") for a in np.arange(0, 360, 40)]; s.put("camp", 0, 0, 0, 1.2, base="mid")
def qashqyn(): s = Site("qashqyn"); fill(s, ["stilt0", "stilt1", "stilt2"], [1, 1, 1], 56, 90, [[(0, 40)]], 4); around(s, "namepost", 6, 10, 50); q = shore(s, 0); (pier(s, 0, q - 7, 0, 3, [("boat", 14, 4, 0), ("boat", 22, -4, 160)]) if q else None); s.put("camp", 0, 0, 0, 1.2, base="mid")
# ================================================================ Тылсым
def qoishy():
    s = Site("qoishy"); s.put("qoishy", 0, 0, 0, base="mid", dy=.12); a = 17.; [s.put("drywall", *q, y, base="mid") for q, y in [((-15, z), 90) for z in np.arange(-14, 15, 4.1)] + [((x, -17), 0) for x in np.arange(-13, 20, 4.1)] + [((21, z), 90) for z in np.arange(-14, 10, 4.1)] + [((x, 16.5), 0) for x in (-12.6, -8.5, 10.4, 14.5)]]; s.put("trough", 10, 2, 20, base="mid"); s.put("hay", 13, -9, 0, .8, base="mid"); s.put("well", -9, 6, 0, base="mid"); s.put("fence", 19.5, 13, 60, base="mid"); s.put("post", 2.2, 7.6, 0, base="mid"); s.tree(1, -11, -8, 1.15, 9); s.tree(0, 26, -20, 1.0, 4); L = np.array([2713, 762]) * 10. - (16500, 8000); d = L - (s.cx, s.cz); a = math.degrees(math.atan2(d[0], d[1])); t = np.arange(10, 700, 2.); lv = next(l["level"] for l in INFO["lakes"] if l["n"] == "Жарқырақ көл"); u = d / np.hypot(*d); hh = hgt(s.cx + u[0] * t, s.cz + u[1] * t); j = np.flatnonzero(hh < lv + .15)
    if len(j): q = s.loc(s.cx + u[0] * (t[j[0]] - 3), s.cz + u[1] * (t[j[0]] - 3)); s.put("oldboat", q[0], q[1], 40, y=lv + .55); ya = a - s.dir; [s.put("pier10", q[0] + P2(ya, 7 + i * 10)[0] + 8, q[1] + P2(ya, 7 + i * 10)[1], ya, (.6, 1, 1), y=lv - 1.0) for i in range(2)]
def jaga():
    s = Site("jaga"); q = shore(s, 0) or 50
    for i, (x, dz, y, p, t) in enumerate(((-52, -14, 30, "wreck1", 12), (-14, -4, -24, "wreck0", -15), (34, -16, 70, "wreck0", 10), (68, 6, 10, "wreck1", -18), (4, 34, 100, "wreck0", 20))): a = math.degrees(math.atan2(x, q)); zz = shore(s, a) or q; z = math.cos(math.radians(a)) * zz + dz; s.put(p, x, z, y, y=float(max(s.h(x, z), -2.6)) + .1, tilt=(0, t))
    for i in range(26): x, z = s.r.uniform(-80, 80), q + s.r.uniform(-34, -2); s.put(s.r.choice(["crates", "barrels", "bonepile"], p=[.4, .4, .2]), x, z, s.r.uniform(0, 360), base="mid", dy=-.25, tilt=(s.r.uniform(-18, 18), s.r.uniform(-18, 18)))
FLAG = [(1.10, .34, .28), (.38, .50, .86), (.42, .72, .44), (1.10, .90, .42), (.30, .30, .33), (1.18, 1.14, 1.05), (.62, .40, .70), (1.08, .62, .32), (.40, .74, .78), (.66, .48, .36), (.86, .50, .56)]
def lager():
    s = Site("lager"); R = 98; g = gates(s, R) or [0.]; ringwall(s, R, g, "pal", "watch", None, 7)
    s.put("camp", 0, 0, 0, 2.4, base="mid")
    for i, c in enumerate(FLAG):
        a = i * 360 / 11; x, z = P2(a, 38); s.put("tent2" if i == 0 else "tent1", x, z, a + 180, base="mid", col=c); s.disc(x, z, 9); s.put("flag14", *P2(a, 47), a + 180, base="mid", col=c); s.disc(*P2(a, 47), 3)
        for j in range(5): b, d = a + (j - 2) * 5.6, 62 + (j % 2) * 11; q = s.quad(*P2(b, d), 4, 5, b, .4); (s.put("tent0", *P2(b, d), b + 180 + s.r.uniform(-9, 9), base="mid", col=tuple(np.array(c) * .25 + .75)), s.mark(q)) if s.free(q) else None
        s.put("camp", *P2(a + 16, 55), 0, .9, base="mid"); s.put(s.r.choice(["crates", "barrels", "rack"]), *P2(a + 13, 80), s.r.uniform(0, 360), base="mid"); s.put("guard" if "guard" in MET else "barrels", *P2(a + 8, 50), a, base="mid")
    [s.put("balli", *P2(a, 88), a, base="mid") for a in (40, 110, 200, 290) if all(abs((a - b + 180) % 360 - 180) > 10 for b in g)]
def ungir(): s = Site("ungir"); s.put("ungir", 0, -14, 0, y=s.h0 - .2); around(s, "rock2", 26, 40, 76, (1.0, 4.6), dy=-.4, tilt=25, ok=lambda x, z: not (abs(x) < 13 and z > 10))
def argy():
    s = Site("argy"); s.put("hearth", 0, 0, 0, base="mid"); [s.put("bigdoor", *P2(a, 88), a + 180, base="mid", dy=-.5) for a in (0, 72, 144, 216, 288)]; [s.put("pylon", *P2(a + 36, 62), a + 216, base="mid") for a in (0, 72, 144, 216, 288)]; [s.put("drhall", *P2(a, 150), a, .9, base="mid") for a in (72, 216)]; [s.put("perch", *P2(a, 112), a, k, base="mid") for a, k in ((36, 1.1), (108, .85), (180, 1.3), (252, .9), (324, 1.05))]; around(s, "rubble", 16, 30, 130, (.7, 1.5), gap=14); [s.put("bigdoor", *P2(a, 168), a + 180 + 9, .8, base="mid", dy=-2, tilt=(3, 4)) for a in (150, 292)]
def adal(): s = Site("adal"); s.put("adal", 0, 0, 0, 1.3, base="mid", dy=-1)
def pillars():
    s = Site("pillars", 0, 0, 0, 40); r = np.random.default_rng(31); T = []
    for x, z, rad, k in INFO["pillars"]:
        X, Z = x * 10 - 16500, z * 10 - 8000; R_ = rad * 10 * .80; h = np.array([hgt(X + math.sin(a) * R_, Z + math.cos(a) * R_) for a in np.linspace(0, 6.28, 9)]); b = float(h.min()) - 3
        if h.max() < 1: continue
        if min(np.hypot(x - p["at"][0], z - p["at"][1]) - (p.get("r") or 2) for p in PL.values()) < rad + 1.5: continue
        H_ = (70 + 120 * r.random() ** 1.3) * (.55 + rad / 7.5) + (h.max() - h.min()) * .6; s.put(f"qada{r.integers(0, 4)}", X, Z, r.uniform(0, 360), (R_ / 22, H_ / 110, R_ / 22), y=b, col=jit(r, .06)); T.append((X, b + H_, Z, R_))
    q = Site("jelua", R=300); near = sorted(T, key=lambda t: math.hypot(t[0] - q.cx, t[2] - q.cz)); n = 0
    for X, Y, Z, R_ in near[:16]:
        for j in range(r.integers(2, 5)): a = r.uniform(0, 6.283); x, z = q.loc(X + math.sin(a) * (R_ * .92 + 4.4), Z + math.cos(a) * (R_ * .92 + 4.4)); q.put("hangn", x, z, r.uniform(0, 360), r.uniform(.8, 1.25), y=Y - r.uniform(2, 9)); n += 1
    for X, Y, Z, R_ in near[3:12:2]: x, z = q.loc(X, Z); q.put("redn1", x, z, 0, 1.2, y=Y - .4, col=(.8, .9, 1.))
    say("бағана", len(T), "ілулі ұя", n)
def jangyryq(): s = Site("jangyryq"); s.put("echo", 0, 0, 0, 1.15, base="min", dy=-2); around(s, "rock1", 18, 50, 90, (1.5, 5), dy=-.5, tilt=30)
def shatqal():
    """Виверн шатқалы (1-бөлік, world/tale.gd): x бойы, z=-120 басы, z=120 аяғы. SCREE мен POSTS tale.gd-мен бірдей."""
    s = Site("shatqal", 12480, -20, 75, 130); r = s.r
    for sd in (-1, 1):
        for i, z in enumerate(np.arange(-118, 122, 10.5)): s.put(f"col{(i + sd) % 4}", sd * (14.2 + r.uniform(-.6, 1.4)) + math.sin(z * .035) * 2.5, z, r.uniform(0, 360), (R_ := r.uniform(7.2, 9.2), r.uniform(20, 36), R_), base="min", dy=-1.5, col=(1.0, .80, .64))
    for z, sd in ((-52, -1), (-8, 1), (36, -1), (80, 1)): s.put("col1", sd * 6.6 + math.sin(z * .035) * 2.5, z, 40, (2.7, 7.0, 2.7), base="min", col=(1.0, .80, .64))
    for z, sd in ((-74, 1), (-30, -1), (14, 1), (58, -1), (98, 1)):
        for _ in range(46): a, d = r.uniform(0, 6.28), 3.6 * math.sqrt(r.random()); s.put(f"rock{r.integers(0, 4)}", sd * 2.2 + math.sin(z * .035) * 2.5 + math.cos(a) * d, z + math.sin(a) * d, r.uniform(0, 360), r.uniform(.10, .30), base="mid", col=(1.25, 1.12, .98))
def qyzyl(): s = Site("qyzyl", R=70); s.put("redn0", 0, 0, 0, 1.5, base="mid", dy=-.3); P = around(s, ["redn0", "redn1"], 9, 20, 78, (.8, 1.25), gap=17, dy=-.3); around(s, "bonepile", 14, 6, 70, (.8, 1.6)); around(s, "bassuiek", 2, 20, 50, (.4, .6), dy=.3)
def samuryq(): s = Site("samuryq"); s.put("goldn", 0, 0, 0, 1.25, base="min", dy=-1)
def qauyrsyn(): s = Site("qauyrsyn"); s.put("qauyr", 0, 0, 90, 1.1, base="min", dy=-1)
def streets():
    """Көшелердің жердегі ізі (paint.py бояйды): 5 м/пиксель, жиегі жұмсақ."""
    m = np.zeros((3200 * 2, 6600 * 2), "u1")
    for s in OUT.values():
        for P, w in s.paths: q = np.round(((P + (16500, 8000)) / 2.5) * 16).astype("i4"); cv2.polylines(m, [q.reshape(-1, 1, 2)], False, 255, max(1, int(round(w / 2.5))), cv2.LINE_AA, 4)
    np.save(CACHE / "street.npy", cv2.resize(m, (6600, 3200), interpolation=cv2.INTER_AREA))
def main():
    for f in (ordatas, eskikopir, tuzaqala, sarqyt, ushyrau, farms, bridges, atagash, tasqaqpa, aiday, qaqpatau, saghat, korikti, tuime, iyq, alaqan, turegel, jelqala, oshaq, tynyq, aqjar, shamq, kesh, beacons, tuspaq, qaiyqtar, uiqy, tuiyqport, shynyqala, shaiqas, suiek, atbazar, janartau, tottemir, qyraukent, algashqy, aiazana, jetikapitan, tynyshtyq, qashqyn, qoishy, jaga, lager, ungir, argy, adal, pillars, jangyryq, shatqal, qyzyl, samuryq, qauyrsyn): f()
    b, J = bytearray(), {}; reg = np.frombuffer((DATA / "region.dat").read_bytes(), "u1").reshape(800, 1650); tot = 0
    def put(a): a = np.round(np.asarray(a, "f8") * 1024) / 1024; o = len(b); b.extend(a.astype("<f4").tobytes()); return o
    # бір шаршыдағы (128 м) бірдей бөлшектер бір топ болады: алыстағысы жеңілге ауысады, көрінбейтіні салынбайды
    for id_, s in OUT.items():
        g = {}
        for part, L in s.it.items():
            for q in L: g.setdefault((part, int(q[3] // 128), int(q[11] // 128)), []).append(q)
        L = []
        for (part, _, _), Q in g.items(): a = np.array(Q); m = MET[part]; r_ = max(np.abs(m["lo"] + m["hi"]).max() * np.abs(a[:, [0, 1, 2, 4, 5, 6, 8, 9, 10]]).max(), 1); lo, hi = a[:, [3, 7, 11]].min(0) - r_, a[:, [3, 7, 11]].max(0) + r_; L.append([part, put(a), len(a), *np.round(lo).astype(int).tolist(), *np.round(hi).astype(int).tolist()]); tot += len(a)
        rg = int(reg[min(799, max(0, int((s.cz + 8000) / 20))), min(1649, max(0, int((s.cx + 16500) / 20)))]); J[id_] = dict(g=L, land=RID[rg - 1] if rg else PL.get(id_, {}).get("land", ""), lamps=[put(s.lamps), len(s.lamps)], fires=[put(s.fires), len(s.fires)], smokes=[put(s.smokes), len(s.smokes)], c=[round(s.cx, 1), round(s.cz, 1)], r=s.R, walk=[np.round(P, 1).ravel().tolist() for P, w_ in s.paths if w_ < 20 and len(P) > 1 and id_ not in ('eskikopir',)] + [np.round(P, 1).ravel().tolist() for P, w_ in s.paths[1:] if w_ < 20 and len(P) > 1 and id_ == 'eskikopir'], leaf=[put(s.leaf), len(s.leaf)], **s.extra)
    raw = bytes(b); (DATA / "places.dat").write_bytes(zlib.compress(raw, 9)); (DATA / "places.json").write_text(json.dumps(dict(size=len(raw), sites=J), separators=(",", ":"))); np.save(CACHE / "extra.npy", np.array(TREES, "f8")); streets(); say("барлығы", tot, "зат,", sum(len(j["g"]) for j in J.values()), "топ,", round(len(zlib.compress(raw, 9)) / 1e6, 2), "МБ; ағаш", len(TREES))
if __name__ == "__main__": main()
