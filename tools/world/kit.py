"""Ғимарат жинағыш. Метрмен, y жоғары, алды +Z. Әр бет өз материалын (қабат) және реңкін сақтайды, сондықтан бір модель бір рет қана салынады."""
from common import *
from contextlib import contextmanager
from meshio import Pack
LAY = {n: i for i, n in enumerate("scales fur cloth leather web wood wall roof rock scree sand snow grass forest dirt lava win glow metal plaster thatch bark bone ice glass ghost sail gold paint".split())}
CLEAR = ("ghost",)
V = lambda *a: np.array(a, "f8")
def rot(yaw=0, pitch=0, roll=0):
    a, b, c = map(math.radians, (yaw, pitch, roll)); ca, sa, cb, sb, cc, sc = math.cos(a), math.sin(a), math.cos(b), math.sin(b), math.cos(c), math.sin(c)
    return np.array([[ca, 0, sa], [0, 1, 0], [-sa, 0, ca]]) @ np.array([[1, 0, 0], [0, cb, -sb], [0, sb, cb]]) @ np.array([[cc, -sc, 0], [sc, cc, 0], [0, 0, 1]])
class Kit:
    def __init__(s, seed=1): s.S = {False: [], True: []}; s.M = np.eye(4); s.fine = False; s.r = np.random.default_rng(seed); s.lamps, s.fires, s.smokes = [], [], []; s.tint = V(1, 1, 1)
    @contextmanager
    def at(s, x=0, y=0, z=0, yaw=0, pitch=0, roll=0, k=1.):
        o = s.M; m = np.eye(4); m[:3, :3] = rot(yaw, pitch, roll) @ np.diag(np.broadcast_to(k, 3).astype(float)); m[:3, 3] = x, y, z; s.M = o @ m
        try: yield s
        finally: s.M = o
    @contextmanager
    def detail(s):
        """Ұсақ бөлшек: алыстан қарағанда салынбайды."""
        o = s.fine; s.fine = True
        try: yield s
        finally: s.fine = o
    @contextmanager
    def distant(s):
        """Тек алыстағы жеңіл модельге кіреді (detail-ге ауыстырма)."""
        o = s.fine; s.fine = None
        try: yield s
        finally: s.fine = o
    def w(s, p): return np.asarray(p, float) @ s.M[:3, :3].T + s.M[:3, 3]
    def _add(s, P, N, U, I, lay, tint, wave=0.):
        n = len(P); t = np.broadcast_to(np.asarray(tint, float) * s.tint, (n, 3)); s.S[lay in CLEAR].append((P, N, U, np.concatenate([t, np.full((n, 1), LAY[lay] / 255.)], 1), np.broadcast_to(np.asarray(wave, float), (n,)), np.asarray(I, int).reshape(-1, 3), s.fine))
    def poly(s, pts, lay, tint=(1, 1, 1), uv=None, wave=0., out=None):
        """Жазық көпбұрыш, сыртынан қарағанда сағат тіліне қарсы. out берілсе, нормалі сол жаққа қарайды."""
        p = s.w(pts); q = np.roll(p, -1, 0); n = V(((p[:, 1] - q[:, 1]) * (p[:, 2] + q[:, 2])).sum(), ((p[:, 2] - q[:, 2]) * (p[:, 0] + q[:, 0])).sum(), ((p[:, 0] - q[:, 0]) * (p[:, 1] + q[:, 1])).sum()); l = np.linalg.norm(n)
        if l < 1e-7: return
        n /= l
        if out is not None and n @ (s.M[:3, :3] @ np.asarray(out, float)) < 0: p, n = p[::-1], -n; uv = None if uv is None else np.asarray(uv)[::-1]
        if uv is None: t = V(1, 0, 0) if abs(n[1]) > .96 else np.cross((0, 1, 0), n); t /= np.linalg.norm(t); b = np.cross(n, t); uv = np.stack([p @ t, -(p @ b)], 1)
        s._add(p, np.repeat(n[None], len(p), 0), np.asarray(uv, float), [(0, i, i + 1) for i in range(1, len(p) - 1)], lay, tint, wave)
    def box(s, x0, x1, y0, y1, z0, z1, lay, tint=(1, 1, 1), skip="b", top=None):
        a, b, c, d, e, f, g, h = [(x, y, z) for y in (y0, y1) for z in (z0, z1) for x in (x0, x1)]
        for k, q in dict(b=(a, b, d, c), t=(e, g, h, f), s=(c, d, h, g), n=(b, a, e, f), l=(a, c, g, e), r=(d, b, f, h)).items():
            if k not in skip: s.poly(q, (top or lay) if k == "t" else lay, tint)
    def taper(s, w0, d0, w1, d1, y0, y1, lay, tint=(1, 1, 1), cap=True):
        """Жоғары қарай тарылатын төртқырлы дене."""
        A_ = [V(x * w0 / 2, y0, z * d0 / 2) for x, z in ((-1, 1), (1, 1), (1, -1), (-1, -1))]; B_ = [V(x * w1 / 2, y1, z * d1 / 2) for x, z in ((-1, 1), (1, 1), (1, -1), (-1, -1))]
        for i in range(4): j = (i + 1) % 4; s.poly([A_[i], A_[j], B_[j], B_[i]] if w1 > .01 or d1 > .01 else [A_[i], A_[j], B_[i]], lay, tint)
        if cap and w1 > .01 and d1 > .01: s.poly(B_, lay, tint)
    def beam(s, a, b, w, h=None, lay="wood", tint=(1, 1, 1), up=(0, 1, 0), ends=True):
        a, b, h = np.asarray(a, float), np.asarray(b, float), h or w; d = b - a; L = np.linalg.norm(d); d = d / max(L, 1e-9); u = np.asarray(up, float); u = V(1, 0, 0) if abs(u @ d) > .98 else u; x = np.cross(u, d); x /= np.linalg.norm(x); y = np.cross(d, x); o = [(x * i * w + y * j * h) / 2 for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        for i in range(4): j = (i + 1) % 4; wd = (w, h)[i % 2]; s.poly([a + o[j], a + o[i], b + o[i], b + o[j]], lay, tint, [(wd, 0), (0, 0), (0, L), (wd, L)], out=o[i] + o[j])
        if ends: s.poly([a + q for q in o], lay, tint, out=-d); s.poly([b + q for q in o], lay, tint, out=d)
    def gable(s, w, d, h, over=.45, eave=.35, th=.16, lay="roof", tint=(1, 1, 1), wall="plaster", wt=(1, 1, 1), y=0., hip=0.):
        """Екі беткейлі шатыр: жотасы x бойымен. hip: шетін қаншаға қисайтады (0..1)."""
        W2, D2 = w / 2 + over, d / 2 + eave; k = h / (d / 2); yo = -eave * k; hx = hip * D2
        for z in (1, -1):
            a, b, c, e = V(-W2, y + yo, z * D2), V(W2, y + yo, z * D2), V(W2 - hx, y + h, 0), V(-W2 + hx, y + h, 0); t = V(0, th, 0); s.poly([a + t, b + t, c + t, e + t], lay, tint, out=(0, 1, z)); s.poly([a, b, c, e], "wood", (.55, .5, .45), out=(0, -1, -z)); s.poly([a, b, b + t, a + t], "wood", (.6, .5, .4), out=(0, 0, z))
        for x in (1, -1):
            if hip: s.poly([V(x * W2, y + yo + th, D2), V(x * W2, y + yo + th, -D2), V(x * (W2 - hx), y + h + th, 0)], lay, tint, out=(x, .5, 0)); s.poly([V(x * W2, y + yo, D2), V(x * W2, y + yo, -D2), V(x * W2, y + yo + th, -D2), V(x * W2, y + yo + th, D2)], "wood", (.6, .5, .4), out=(x, 0, 0))
            else:
                s.poly([V(x * w / 2, y, d / 2), V(x * w / 2, y, -d / 2), V(x * w / 2, y + h, 0)], wall, wt, out=(x, 0, 0))
                for z in (1, -1): s.poly([V(x * W2, y + yo, z * D2), V(x * W2, y + yo + th + .1, z * D2), V(x * W2, y + h + th + .1, 0), V(x * W2, y + h - .1, 0)], "wood", (.62, .5, .38), out=(x, 0, 0))
        with s.detail(): s.beam(V(-W2 + hx, y + h + th, 0), V(W2 - hx, y + h + th, 0), .28, .16, lay, np.asarray(tint) * .8)
    def lathe(s, prof, n, lay, tint=(1, 1, 1), arc=360, smooth=True, squash=1., cap=True, a0=0.):
        """(радиус, биіктік) нүктелерін айналдырады. Мұнара, құдық, бөшке."""
        a = np.radians(a0 + np.linspace(0, arc, n + 1)); prof = [(max(r, 0), y) for r, y in prof]; R0 = max(r for r, _ in prof)
        for (r0, y0), (r1, y1) in zip(prof[:-1], prof[1:]):
            sl = V(y1 - y0, r0 - r1); L = np.linalg.norm(sl)
            if L < 1e-6: continue
            sl = sl / L; P = np.concatenate([np.stack([np.sin(a) * r, np.full(n + 1, y), np.cos(a) * r * squash], 1) for r, y in ((r0, y0), (r1, y1))]); N_ = np.tile(np.stack([np.sin(a) * sl[0], np.full(n + 1, sl[1]), np.cos(a) * sl[0]], 1), (2, 1)); c = a * max(r0, r1) if abs(y1 - y0) > .3 * abs(r1 - r0) else a * R0; U = np.concatenate([np.stack([c, np.full(n + 1, -y0)], 1), np.stack([c, np.full(n + 1, -y0 - L * np.sign(y1 - y0 + 1e-6))], 1)]); I = [q for i in range(n) for q in ((i, i + 1, n + 1 + i), (i + 1, n + 2 + i, n + 1 + i))]
            if not smooth:
                for i in range(n): q = [P[i], P[i + 1], P[n + 2 + i], P[n + 1 + i]]; q = q[:2] + q[3:] if r1 < 1e-4 else q[1:] if r0 < 1e-4 else q; s.poly(q, lay, tint, out=N_[i] + N_[i + 1])
            else: s._sm(P, N_, U, I, lay, tint)
        if cap and prof[-1][0] > 1e-3 and arc == 360: r, y = prof[-1]; s.poly([(math.sin(t) * r, y, math.cos(t) * r * squash) for t in a[:-1]], lay, tint, out=(0, 1, 0))
    def _sm(s, P, N_, U, I, lay, tint, wave=0., keep=False):
        A3 = s.M[:3, :3]; n = N_ @ np.linalg.inv(A3); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); p = s.w(P); I = np.asarray(I).reshape(-1, 3); f = np.cross(p[I[:, 1]] - p[I[:, 0]], p[I[:, 2]] - p[I[:, 0]]); g = np.linalg.norm(f, axis=1) > 1e-10; I, f = I[g], f[g]; bad = (f * n[I].sum(1)).sum(1) < 0; bad = np.full(len(bad), bad.mean() > .5) if keep and len(bad) else bad; I = np.where(bad[:, None], I[:, ::-1], I); s._add(p, n, U, I, lay, tint, wave)
    def tube(s, pts, r, n=8, lay="bark", tint=(1, 1, 1), cap=True, uvk=1.):
        """Нүктелер бойымен түтік. r: сан не тізім."""
        p = np.asarray(pts, float); m = len(p); r = np.broadcast_to(np.asarray(r, float), (m,)); t = np.gradient(p, axis=0); t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-9); u = V(0, 1, 0) if abs(t[0][1]) < .9 else V(1, 0, 0); P, N_, U = [], [], []; L = 0
        for i in range(m):
            u = u - t[i] * (u @ t[i]); u /= np.linalg.norm(u); w = np.cross(t[i], u); L += 0 if i == 0 else np.linalg.norm(p[i] - p[i - 1])
            for j in range(n + 1): a = j / n * 2 * np.pi; d = u * math.cos(a) + w * math.sin(a); P.append(p[i] + d * r[i]); N_.append(d); U.append((j / n * 2 * np.pi * max(r.mean(), .05) * uvk, L))
        I = [q for i in range(m - 1) for j in range(n) for q in ((i * (n + 1) + j, i * (n + 1) + j + 1, (i + 1) * (n + 1) + j), (i * (n + 1) + j + 1, (i + 1) * (n + 1) + j + 1, (i + 1) * (n + 1) + j))]; s._sm(np.array(P), np.array(N_), np.array(U), I, lay, tint)
        if cap and r[-1] > .02: q = m - 1; s.poly([P[q * (n + 1) + j] for j in range(n)], lay, tint, out=t[-1])
    def sheet(s, f, nu, nv, lay, tint=(1, 1, 1), wave=None, uv=None, two=False, out=None):
        """f(u, v) -> нүкте. Желкен, ту, қисық бет. wave(u, v): желге қаншалық толқиды."""
        G = np.array([[f(i / nu, j / nv) for j in range(nv + 1)] for i in range(nu + 1)], float); du, dv = np.gradient(G, axis=0), np.gradient(G, axis=1); N_ = np.cross(du, dv).reshape(-1, 3); N_ /= np.maximum(np.linalg.norm(N_, axis=1, keepdims=True), 1e-9); P = G.reshape(-1, 3)
        if out is not None:                    # сырты қай жақта: вектор не "r" (өз осінен сыртқа)
            ref = P - G.mean(1)[:, None].repeat(nv + 1, 1).reshape(-1, 3) if isinstance(out, str) else np.asarray(out, float); N_ = -N_ if (N_ * ref).sum() < 0 else N_
        ul, vl = np.linalg.norm(np.diff(G, axis=0), axis=2).sum(0).mean(), np.linalg.norm(np.diff(G, axis=1), axis=2).sum(1).mean(); U = np.array([(i / nu * ul, j / nv * vl) if uv is None else uv(i / nu, j / nv) for i in range(nu + 1) for j in range(nv + 1)]); W_ = 0. if wave is None else np.array([wave(i / nu, j / nv) for i in range(nu + 1) for j in range(nv + 1)]); I = [q for i in range(nu) for j in range(nv) for q in ((i * (nv + 1) + j, (i + 1) * (nv + 1) + j, i * (nv + 1) + j + 1), ((i + 1) * (nv + 1) + j, (i + 1) * (nv + 1) + j + 1, i * (nv + 1) + j + 1))]; s._sm(P, N_, U, I, lay, tint, W_, True)
        if two: s._sm(P - N_ * .004, -N_, U, I, lay, tint, W_, True)
    def lump(s, r, lay="rock", tint=(1, 1, 1), seed=0, rough=.22, n=12, squash=(1, 1, 1), flat=False, cut=.0, freq=1.6):
        """Тас, қар үйіндісі, күмбезсіз дөңес: шуылмен бұзылған шар."""
        a, b = np.meshgrid(np.linspace(0, np.pi, n // 2 + 2), np.linspace(0, 2 * np.pi, n + 1), indexing="ij"); d = np.stack([np.sin(a) * np.cos(b), np.cos(a), np.sin(a) * np.sin(b)], -1); o = seed * 17.3 + 40; q = lambda f, e: A.perlin(d[..., 0] * f + d[..., 1] * 1.3 + o, d[..., 2] * f - d[..., 1] * .9 + o * 1.7, 300 + seed + e); k = 1 + (q(freq, 0) + q(freq * 2.3, 1) * .5) * rough * 2.2
        rr = np.random.default_rng(seed + 5)
        for _ in range(int(cut)): c = rr.normal(size=3); c /= np.linalg.norm(c); m = d @ c; k = np.minimum(k, rr.uniform(.72, .95) / np.maximum(m, .05))
        G = d * k[..., None] * r * np.array(squash); G[:, -1] = G[:, 0]; G[0], G[-1] = G[0, 0], G[-1, 0]; I = [(i * (n + 1) + j, i * (n + 1) + j + 1, (i + 1) * (n + 1) + j) if e == 0 else (i * (n + 1) + j + 1, (i + 1) * (n + 1) + j + 1, (i + 1) * (n + 1) + j) for i in range(n // 2 + 1) for j in range(n) for e in (0, 1)]; P = G.reshape(-1, 3)
        if flat:
            for t in I: q_ = P[list(t)]; s.poly(q_, lay, tint, out=q_.mean(0) / np.array(squash) ** 2)
        else: Nn = np.zeros_like(P); f = np.cross(P[np.array(I)[:, 1]] - P[np.array(I)[:, 0]], P[np.array(I)[:, 2]] - P[np.array(I)[:, 0]]); [np.add.at(Nn, np.array(I)[:, c], f) for c in range(3)]; Nn = Nn.reshape(G.shape); Nn[:, 0] = Nn[:, -1] = Nn[:, 0] + Nn[:, -1]; Nn[0], Nn[-1] = Nn[0].sum(0), Nn[-1].sum(0); Nn = Nn.reshape(-1, 3); Nn = np.where((Nn * P).sum(1)[:, None] < 0, -Nn, Nn); s._sm(P, Nn / np.maximum(np.linalg.norm(Nn, axis=1, keepdims=True), 1e-9), np.stack([b.ravel() * r, a.ravel() * r], 1), I, lay, tint)
    def mesh(s, p, n, i, lay, tint=(1, 1, 1), k=.0):
        """Дайын тор (SDF-тен шыққан мүсін): UV орнына үш жақтан түсіру керек материалдар үшін."""
        s._sm(np.asarray(p, float), np.asarray(n, float), np.asarray(p, float)[:, [0, 1]] * [1, -1], i, lay, tint)
    # ---- құрама бөлшектер
    def win(s, x, y, z, w=.9, h=1.2, face=0, lit=(1., .62, .28), bars=1, frame=(.42, .32, .22), sill=True):
        """Терезе: face градус, 0 = +Z жаққа қарайды."""
        with s.at(x, y, z, yaw=face):
            s.poly([(-w / 2, 0, .02), (w / 2, 0, .02), (w / 2, h, .02), (-w / 2, h, .02)], "win", lit, [(0, 1), (1, 1), (1, 0), (0, 0)], out=(0, 0, 1))
            with s.detail():
                t = .09
                for a, b in (((-w / 2 - t / 2, -t / 2, .05), (-w / 2 - t / 2, h + t / 2, .05)), ((w / 2 + t / 2, -t / 2, .05), (w / 2 + t / 2, h + t / 2, .05)), ((-w / 2 - t, h + t / 2, .05), (w / 2 + t, h + t / 2, .05))): s.beam(a, b, t, .10, "wood", frame, ends=False)
                if sill: s.box(-w / 2 - .14, w / 2 + .14, -.12, 0, 0, .20, "wood", frame, skip="n")
                for i in range(bars): q = -w / 2 + w * (i + 1) / (bars + 1); s.beam((q, 0, .04), (q, h, .04), .04, .05, "wood", frame, ends=False)
                s.beam((-w / 2, h * .55, .04), (w / 2, h * .55, .04), .04, .05, "wood", frame, ends=False)
    def door(s, x, y, z, w=1.0, h=2.05, face=0, tint=(.45, .30, .18), arch=False, frame=(.40, .30, .20)):
        with s.at(x, y, z, yaw=face):
            top = [(math.cos(t) * w / 2, h - w / 2 + math.sin(t) * w / 2, .05) for t in np.linspace(0, np.pi, 9)] if arch else [(w / 2, h, .05), (-w / 2, h, .05)]; s.poly([(-w / 2, 0, .05), (w / 2, 0, .05)] + top, "wood", tint, out=(0, 0, 1))
            with s.detail():
                if arch:
                    for a, b in zip(top[:-1], top[1:]): s.beam(np.array(a) * [1.1, 1.02, 1], np.array(b) * [1.1, 1.02, 1], .16, .14, "wall", (.8, .78, .74), ends=False)
                for q in (-1, 1): s.beam((q * (w / 2 + .07), 0, .05), (q * (w / 2 + .07), h - (w / 2 if arch else 0), .05), .14, .14, "wood", frame)
                if not arch: s.beam((-w / 2 - .16, h + .08, .05), (w / 2 + .16, h + .08, .05), .16, .16, "wood", frame)
                s.box(-w / 2 - .2, w / 2 + .2, -.25, .0, 0, .5, "wall", (.7, .68, .64)); s.beam((w * .32, h * .48, .10), (w * .32, h * .53, .10), .05, .05, "metal", (.3, .28, .25))
    def steps(s, w, n, rise=.18, run=.28, lay="wall", tint=(.8, .78, .74)):
        for i in range(n): s.box(-w / 2, w / 2, -.6, rise * (n - i), i * run, (i + 1) * run + .001, lay, tint, skip="bn")
    def crenel(s, a, b, y, th=.45, h=.9, w=1.1, gap=.7, lay="wall", tint=(1, 1, 1)):
        a, b = np.asarray(a, float), np.asarray(b, float); L = np.linalg.norm(b - a); n = max(1, int(L / (w + gap))); d = (b - a) / L; yaw = math.degrees(math.atan2(-d[1], d[0]))
        with s.at(a[0], y, a[1], yaw=yaw):
            for i in range(n): x = (i + .5) * L / n; s.box(x - w / 2, x + w / 2, 0, h, -th / 2, th / 2, lay, tint)
    def lamp(s, x, y, z, col=(1., .6, .28), e=1.): s.lamps.append((*s.w([(x, y, z)])[0], *col, e))
    def fire(s, x, y, z, k=1.): s.fires.append((*s.w([(x, y, z)])[0], k)); s.lamps.append((*(s.w([(x, y, z)])[0] + V(0, k * .8, 0)), 1., .5, .2, 1.4 * k))
    def smoke(s, x, y, z, k=1.): s.smokes.append((*s.w([(x, y, z)])[0], k))
    def tris(s, fine=True): return sum(len(q[5]) for L in s.S.values() for q in L if (q[6] is not None if fine else not q[6]))
    def out(s, pk, name, **meta):
        """name: толық модель, name~: алысқа арналған жеңілі."""
        for tag, fine in (("", True), ("~", False)):
            o = []
            for clear, L in s.S.items():
                L = [q for q in L if (q[6] is not None if fine else not q[6])]
                if not L: continue
                b, I = 0, []
                for q in L: I.append(q[5] + b); b += len(q[0])
                c = np.concatenate([q[3] for q in L]); c[:, :3] = np.clip(c[:, :3] * .5, 0, 1); o.append(("clear" if clear else "solid", np.concatenate([q[0] for q in L]), np.concatenate([q[1] for q in L]), np.concatenate([q[2] for q in L]), c, np.concatenate(I)[:, ::-1], None, None, np.concatenate([q[4] for q in L])))
            if o: pk.add(name + tag, o, **(meta if not tag else {}))
        s.name = name; return s
def bar(y): return y
