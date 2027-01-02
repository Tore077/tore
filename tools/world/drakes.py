"""Жабайы айдаһарлардың бес түрі, қарт Ұлан, балапан: төрт аяқты, бөлек қанатты, әрқайсысының өз денесі бар.
Негізі wyrm.py жасаған дене: сүйектерін созып, жуандатып, басын жаңадан мүсіндеп, мүйізін, жалын, тасын, мұзын қосамыз.
Іске қосу: python3 tools/world/drakes.py [аты ...]  (алдымен wyrm.py)"""
from common import *
import zlib
from wyrm import V, BONES, smin, rcone, ell, surf, grad, thin, spike, ridge, claws, webs, FRONT, SHO, WRI, ELB
from meshio import Pack, tangent_free
from beings import Rig, join, feathers
import qabyr as Q_; PI = math.pi
WING = ("arm", "fore", "thumb", "fa", "fa2", "fb", "fb2", "fc", "fc2", "fd", "fd2"); LEG = ("thigh", "shin", "foot", "toe"); LIMB = WING + LEG + FRONT; NAMES = list(BONES); BI = {n: i for i, n in enumerate(NAMES)}
stem = lambda n: n[:-1] if n[-1] in "LR" else n
_raw = zlib.decompress((DATA / "wyrm.dat").read_bytes()); _idx = json.loads((DATA / "wyrm.json").read_text())
def load(name):
    o = {}
    for s in _idx[name]["s"]:
        g = lambda k, t, w, n=s["v"]: np.frombuffer(_raw, t, n * w, s[k]).reshape(n, w).copy(); o[s["m"]] = [g("p", "<f4", 3).astype("f8"), g("n", "<f4", 3).astype("f8"), g("u", "<f4", 2), g("c", "<f4", 4), np.frombuffer(_raw, "<i4", s["ni"], s["i"]).reshape(-1, 3).copy(), g("b", "<i4", 4), g("w", "<f4", 4)]
    return o
LONG = {} if os.environ.get("EKI") else {"spine": 1.7, "root": 1.3}          # алдыңғы мен артқы аяғының арасы: екі аяқты негізден ұзынырақ
class Warp:
    """Әр сүйекке (x, y, z) созылуын береміз, балалары соңынан ереді."""
    def __init__(s, k):
        s.d, s.na, s.b = {}, {}, {}
        for n, (p, a, b) in BONES.items():
            q = stem(n); q = "tail" if q.startswith("tail") and q not in k else "neck" if q.startswith("neck") and q not in k else "wing" if q in WING else "leg" if q in LEG else ("fleg" if "fleg" in k else "leg") if q in FRONT else "head" if q == "jaw" else q; s.d[n] = np.array(k.get(q, (1, 1, 1)), "f8") * (1, 1, LONG.get(q, 1)); s.na[n] = a if p is None else s.t(p, a); s.b[n] = (p, s.na[n], s.t(n, b))
    def t(s, n, v): return s.na[n] + s.d[n] * (v - BONES[n][1])
    def pts(s, v, b, w):
        o = np.zeros_like(v)
        for i, n in enumerate(NAMES):
            m = ((b == i) * w).sum(1)
            if m.any(): o += m[:, None] * s.t(n, v)
        return o / w.sum(1)[:, None]
SPINE = ridge([("head", V(0, 1.84, -4.75)), ("neck4", V(0, 1.86, -4.35)), ("neck3", V(0, 1.72, -3.75)), ("neck2", V(0, 1.42, -3.1)), ("neck1", V(0, 1.10, -2.5)), ("neck0", V(0, .82, -1.9)), ("chest", V(0, .96, -1.1)), ("spine", V(0, .92, -.2)), ("root", V(0, .66, .8)), ("root", V(0, .50, 1.7)), ("tail0", V(0, .36, 2.5)), ("tail1", V(0, .20, 3.6)), ("tail2", V(0, .10, 4.7)), ("tail3", V(0, .04, 5.8)), ("tail4", V(0, .02, 6.9)), ("tail5", V(0, .01, 8.0)), ("tail6", V(0, .02, 9.1))])
X = V(1, 0, 0)
class H:
    """Мүсінші: бір түрдің қосымша бөліктерін жинайды. Бастағы нүктелер ескі өлшеммен беріледі, өзі созады."""
    def __init__(s, w, seed, kind=""): s.w = w; s.kind = kind; s.r = np.random.default_rng(seed); s.S = {}; s.F = {}; s.hair = {}
    def add(s, mat, *q): s.S.setdefault(mat, []).extend(q)
    def at(s, t, dy=0.):                     # омыртқа бойы: 0 бас, 16 құйрық ұшы
        j = min(int(t), len(SPINE) - 2); f = t - j; a, b = (s.w.t(*SPINE[i]) for i in (j, j + 1)); return a * (1 - f) + b * f + V(0, dy, 0), SPINE[j if f < .5 else j + 1][0]
    def horn(s, mat, pts, r, bone="head", rad=8, flat=1., seg=5, tip=.12, warp=True, ring=0.):
        """Иілген мүйіз: нүктелер арқылы өтетін сүйір түтік."""
        p = np.array([s.w.t(bone, V(*q)) if warp else V(*q) for q in pts]); n = len(p); T = np.linspace(0, n - 1, (n - 1) * seg + 1); e = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]]); C = []
        for t in T: i = min(int(t), n - 2); f = t - i; a, b, c, d = e[i:i + 4]; C.append(.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
        C = np.array(C); D = np.gradient(C, axis=0); D /= np.linalg.norm(D, axis=1, keepdims=True); u = np.cross(D[0], V(0, 1, .01) if abs(D[0][1]) < .9 else X); P, N_, I, U = [], [], [], []
        for i, c in enumerate(C):
            u = u - D[i] * (u @ D[i]); u /= np.linalg.norm(u); w = np.cross(D[i], u); t = i / (len(C) - 1); rr = r * ((1 - t) ** .8 * (1 - tip) + tip * ((1 - t) if tip < .5 else 1)) + .003; rr *= 1 + ring * (.5 - abs((i * .34) % 1 - .5) * 2) * (1 - t * .6)
            for j in range(rad): a = j / rad * 2 * np.pi; o = u * math.cos(a) * flat + w * math.sin(a); P.append(c + o * rr * (1 + .05 * math.sin(i * 2.1))); N_.append(o); U.append(t)
        for i in range(len(C) - 1):
            for j in range(rad): a, b, c, d = i * rad + j, i * rad + (j + 1) % rad, (i + 1) * rad + j, (i + 1) * rad + (j + 1) % rad; I += [(a, c, b), (b, c, d)]
        s.solid(mat, P, N_, I, bone, U)
    def solid(s, mat, P, N_, I, bone, U):
        P, N_, I = np.array(P), np.array(N_), np.array(I); N_ = N_ / np.maximum(np.linalg.norm(N_, axis=1, keepdims=True), 1e-9); f = np.cross(P[I[:, 1]] - P[I[:, 0]], P[I[:, 2]] - P[I[:, 0]]); I = I if (f * N_[I[:, 0]]).sum() > 0 else I[:, ::-1]; s.add(mat, (P, N_, I, bone, np.array(U, "f8")))
    def crystal(s, base, d, h, r, bone, mat="gem", side=6):
        """Мұз кристалы: алты қырлы, қыры өткір."""
        d = d / np.linalg.norm(d); u = np.cross(d, X if abs(d[0]) < .8 else V(0, 1, 0)); u /= np.linalg.norm(u); w = np.cross(d, u); a0 = s.r.uniform(0, 6); P, N_, I, U = [], [], [], []; k = s.r.uniform(.60, .78); off = (u * s.r.uniform(-.3, .3) + w * s.r.uniform(-.3, .3)) * r
        R = [[base - d * r * .6 + (u * math.cos(a0 + j * 2 * np.pi / side) + w * math.sin(a0 + j * 2 * np.pi / side)) * r * q + d * (h * z + r * .6 * (z > 0)) for j in range(side)] for q, z in ((.80, 0), (1.0, k))]; tip = base + d * h + off
        for j in range(side):
            a, b, c, e = R[0][j], R[0][(j + 1) % side], R[1][j], R[1][(j + 1) % side]
            for tri, uu in (((a, b, c), (0, 0, k)), ((b, e, c), (0, k, k)), ((c, e, tip), (k, k, 1))):
                n = np.cross(tri[1] - tri[0], tri[2] - tri[0]); n = n / np.linalg.norm(n); m = sum(tri) / 3 - base; n = n if n @ (m - d * (m @ d)) > 0 else -n; o = len(P); P += list(tri); N_ += [n] * 3; U += list(uu); I.append((o, o + 1, o + 2) if np.cross(tri[1] - tri[0], tri[2] - tri[0]) @ n > 0 else (o, o + 2, o + 1))
        s.add(mat, (np.array(P), np.array(N_), np.array(I), bone, np.array(U)))
    def rock(s, c, r, bone, mat="rock", up=V(0, 1, 0)):
        """Қырлы тас: шар емес, жарылған кесек."""
        n = 26; q = s.r.normal(size=(n, 3)); q /= np.linalg.norm(q, axis=1, keepdims=True); q = q * s.r.uniform(.86, 1.08, (n, 1)); from_ = __import__("scipy.spatial", fromlist=["ConvexHull"]).ConvexHull(q * np.asarray(r) + c); P, N_, I, U = [], [], [], []
        for t in from_.simplices:
            a = from_.points[t]; k = np.cross(a[1] - a[0], a[2] - a[0]); k /= np.linalg.norm(k); f = k @ (a.mean(0) - c) > 0; k = k if f else -k; o = len(P); P += list(a); N_ += [k] * 3; U += list(np.clip((a - c) @ up / np.max(r) * .5 + .5, 0, 1)); I.append((o, o + 1, o + 2) if f else (o, o + 2, o + 1))
        s.add(mat, (np.array(P), np.array(N_), np.array(I), bone, np.array(U)))
    def tuft(s, mat, a, d, l, wd, nrm, bone, bend=.15, tone=None, head=False):
        a = s.w.t(bone, a) if head else a; d = d / np.linalg.norm(d); s.F.setdefault(mat, []).append((a, a + d * l, wd, nrm, bone, bone, bend, s.r.uniform(.1, .9) if tone is None else tone))
    def skin(s, d, th, sx):
        """Терінің бетіндегі нүкте: d бастан құйрыққа дейінгі жол, th омыртқадан бұрышы. Қайтарады: (созылған орны, сүйегі, сыртқа бағыты)"""
        p = Q_.cast(Q_.flesh(s.kind, Q_.trunk), np.array([d]), np.array([th]), np.array([sx or 1.]))[0]; c, _ = Q_.axis(np.array([d])); b, w = Q_.weights(p); o = (p - c)[0]; return s.w.pts(p, b, w)[0], NAMES[b[0, 0]], o / np.linalg.norm(o)
    def ring(s, t, n, rr, mat, l, wd, back, low=-1., k=1.):
        """Мойынды айнала шыққан жал. back: артқа жатуы"""
        p, bone = s.at(t); q, _ = s.at(t + .2); f = (q - p) / np.linalg.norm(q - p); c = p - V(0, rr[1] * .92, 0)
        for i in range(n):
            a = (i + s.r.uniform(-.4, .4)) / n * 2 * np.pi; o = V(math.sin(a), math.cos(a), 0)
            if o[1] < low: continue
            s.tuft(mat, c + o * V(rr[0], rr[1], 0) * .93 + f * s.r.uniform(-.12, .12), o * k + f * back + V(0, -.25, 0), l * s.r.uniform(.75, 1.2), wd * s.r.uniform(.8, 1.25), o, bone, .18)
def head_(fn, jaw, lod, n=(9000, 3200), lo=(-.95, .75, -7.2), hi=(.95, 2.5, -4.2)):
    o = []
    for f, k, st, m in ((fn, "head", .024, n[0]), (jaw, "jaw", .026, n[1])):
        st = st if lod == 0 else st * 2.2; m = m if lod == 0 else m // 7; v, t = surf(f, lo, hi, st); v, t = thin(v, t, m); nn = grad(f, v); c = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); t = np.where(((c * nn[t[:, 0]]).sum(1) > 0)[:, None], t, t[:, ::-1]); o.append((v, nn, t[:, ::-1], k))
    return o
def side(P): return np.stack([np.abs(P[..., 0]), P[..., 1], P[..., 2]], -1)
class S:
    def __init__(s, P): s.P = side(P); s.y = P[..., 1]; s.z = P[..., 2]; s.f = np.full(P.shape[:-1], 9.)
    def e(s, c, r, k=.08, rot=0.): s.f = smin(s.f, ell(s.P, V(*c), r, rot), k); return s
    def c(s, a, b, r0, r1, k=.08, sq=(1, 1)): s.f = smin(s.f, rcone(s.P, V(*a), V(*b), r0, r1, sq), k); return s
    def cut(s, c, r, rot=0.): s.f = np.maximum(s.f, -ell(s.P, V(*c), r, rot)); return s
    def mouth(s, y=1.312, up=.10): s.f = np.maximum(s.f, y + up * np.clip((s.z + 5.1) / .5, 0, 1) - s.y - .5 * np.clip(s.z + 4.86, 0, None)); return s.f
    def lip(s, y=1.300): return np.maximum(s.f, s.y - y - .16 * np.clip((s.z + 5.05) / .3, 0, 1))
def teeth(h, zs, xf, l, r, y=1.325, big=()):
    for sx in (1, -1):
        for i, z in enumerate(zs):
            b = 1.9 if i in big else 1.; x = xf(z); m = lambda a, b_, c: V(sx * a, b_, c)
            h.add("horn", spike(h.w.t("head", m(x, y, z)), m(.10, -1, .05), X, l * b * h.w.d["head"][1], r * b ** .5 * h.w.d["head"][0], m(0, 0, .02), "head", 2, 5, .9), spike(h.w.t("jaw", m(x * .86, y - .045, z + .05)), m(.08, 1, 0), X, l * .85 * h.w.d["head"][1], r * .9 * h.w.d["head"][0], m(0, 0, .015), "jaw", 2, 5, .9))
#  ---------------------------------------------------------------- мұз: ұзын мойын, инедей тұмсық, басында мұз тәж
def ice_head(P): return S(P).e((0, 1.56, -4.92), (.29, .26, .55)).c((0, 1.53, -5.1), (0, 1.40, -6.34), .262, .118, .14, (1, .82)).c((.14, 1.68, -5.75), (.29, 1.82, -4.60), .045, .11, .10).e((.27, 1.45, -4.82), (.14, .20, .35)).c((.06, 1.62, -5.5), (.03, 1.50, -6.22), .04, .035, .05).cut((.262, 1.655, -5.12), (.08, .055, .12)).cut((.085, 1.480, -6.30), (.026, .020, .05)).mouth()
def ice_jaw(P): return S(P).c((.16, 1.29, -4.80), (.075, 1.215, -6.22), .14, .070).c((0, 1.22, -4.9), (0, 1.18, -6.22), .155, .085).e((.24, 1.37, -4.78), (.10, .17, .18), .06).e((0, 1.10, -6.16), (.07, .10, .10), .07).lip()
def ice(h, lod):
    r = h.r
    for s_ in (1, -1):                       # аппақ тікен жал: желкесінен артқа қарай қат-қат, арасынан мұз шығып тұрады
        m = lambda *a: [(s_ * x, y, z) for x, y, z in a]
        h.horn("horn", m((.17, 1.82, -4.76), (.27, 2.12, -4.22), (.33, 2.44, -3.66), (.34, 2.86, -3.24)), .125, rad=9, seg=6, ring=.05); h.horn("horn", m((.33, 1.62, -4.66), (.60, 1.72, -4.10), (.78, 1.90, -3.56)), .085, rad=8, ring=.04)
        crown(h, s_, lod, 11, (.62, 1.12), ((.30, 16, .62), (.70, 15, .66), (1.10, 13, .56), (1.48, 9, .40))); K = "LR"[s_ < 0]
        for j in range(5): h.add("horn", spike(h.w.t("head", V(s_ * (.20 + .035 * j), 1.78 + .022 * j, -5.62 + .21 * j)), V(s_ * .5, .85, .8), X, .20 + .05 * j, .045, V(0, 0, .04), "head", 3, 6, .9))
        for j in range(4): h.add("horn", spike(h.w.t("jaw", V(s_ * (.13 + .035 * j), 1.10, -6.05 + .34 * j)), V(s_ * .45, -1, .5), X, .22 + .06 * j, .048, V(0, 0, .06), "jaw", 3, 6, .9))
        for j in range(5): h.add("horn", spike(h.w.t("arm" + K, V(s_ * 1, 1, 1) * (SHO * (.72 - .16 * j) + ELB * (.28 + .16 * j)) + V(0, .18, 0)), V(s_ * .3, 1, .6), X, .44 - .05 * j, .07, V(0, 0, .06), "arm" + K, 3, 6, .7))
    for i in range(9):                       # бастың артындағы мұз тәж
        a = (i / 8 - .5) * 2.3; b = h.w.t("head", V(math.sin(a) * .25, 1.60 + math.cos(a) * .22, -4.62)); l = (1.05 - .40 * abs(a) / 1.2) * (1 if i % 2 == 0 else .66); h.crystal(b, V(math.sin(a), math.cos(a) * .95 + .1, 1.35), l, .075 if i % 2 == 0 else .055, "head")
    for s_ in (1, -1):
        for j in range(3): h.crystal(h.w.t("jaw", V(s_ * .17, 1.20, -5.0 - j * .30)), V(s_ * .5, -1, .7), .34 - .07 * j, .045, "jaw")
        for j in range(3): h.crystal(h.w.t("head", V(s_ * (.30 - .05 * j), 1.76, -5.05 - j * .22)), V(s_ * .45, .8, .8), .30 - .06 * j, .035, "head")
    for i in range(54 if lod == 0 else 20):
        t = .9 + 15.1 * i / (53 if lod == 0 else 19); p, b = h.at(t); z = (.42 + .75 * math.exp(-((t - 6.4) / 1.6) ** 2) + .30 * math.exp(-((t - 2.5) / 2) ** 2)) * r.uniform(.6, 1.15) * (1 - .035 * t); h.crystal(p - V(0, .12, 0), V(r.uniform(-.28, .28), 1, r.uniform(.45, .95)), z + .10, .045 + z * .10, b)
    for s_ in (1, -1):
        for i in range(12): p = h.w.t("chest", V(s_ * r.uniform(.35, .70), .75 - .05 * r.random(), r.uniform(-1.35, -.3))); h.crystal(p - V(s_ * .1, .12, 0), V(s_ * r.uniform(.4, .9), 1, r.uniform(.4, .9)), r.uniform(.35, .85), r.uniform(.05, .10), "chest")
        h.crystal(h.w.t("fore" + "LR"[s_ < 0], V(s_ * WRI[0], WRI[1] + .08, WRI[2])), V(s_ * .3, .5, -1), .55, .07, "fore" + "LR"[s_ < 0])
    p = h.w.t("tail6", V(0, .0, 9.6))
    for i in range(9): a = (i / 8 - .5) * 2.5; h.crystal(p - V(0, 0, .5 + .2 * abs(a)), V(math.sin(a), .12 * (i % 2), math.cos(a)), 1.45 - .45 * abs(a), .085, "tail6")
    teeth(h, np.linspace(-6.26, -5.1, 13), lambda z: .090 + .11 * (z + 6.26) / 1.16, .098, .021, big=(1, 3))
#  ---------------------------------------------------------------- тас: төрт аяқты, арқасы жартас, құйрығы шоқпар
def stone_head(P): return S(P).e((0, 1.54, -4.92), (.44, .38, .58), .1).c((0, 1.50, -5.1), (0, 1.44, -5.72), .37, .27, .2, (1.05, .85)).e((0, 1.40, -5.90), (.25, .24, .20), .12).e((.30, 1.78, -5.10), (.19, .10, .30), .10, -.2).e((.36, 1.40, -4.78), (.15, .24, .34), .12).e((0, 1.78, -5.45), (.14, .09, .28), .1).cut((.375, 1.635, -5.24), (.085, .062, .095)).cut((.12, 1.50, -6.05), (.045, .035, .06)).mouth(1.30, .08)
def stone_jaw(P): return S(P).c((.24, 1.24, -4.80), (.14, 1.18, -5.80), .20, .13, .1).c((0, 1.17, -4.9), (0, 1.14, -5.78), .22, .15, .12).e((.33, 1.34, -4.78), (.13, .20, .22), .08).e((0, 1.05, -5.72), (.13, .13, .16), .1).lip(1.288)
def stone(h, lod):
    r = h.r; q = 1 if lod == 0 else 3
    for i in range(0, 34, q):                 # арқадағы жартастар: ортасы биік
        t = .7 + 14.3 * i / 33; p, b = h.at(t); m = .30 + .55 * math.exp(-((t - 7.2) / 2.4) ** 2); 
        h.rock(p + V(r.uniform(-.08, .08), m * .22, 0), (m * r.uniform(.5, .7), m * r.uniform(.8, 1.25), m * r.uniform(.55, .8)), b)
        for s_ in (1, -1):
            w = {"chest": .62, "spine": .66, "root": .60}.get(b, .30 if b.startswith("neck") else .26 - .02 * max(0, t - 10)); h.rock(p + V(s_ * (w + r.uniform(0, .15)), -.10 - w * .30, r.uniform(-.2, .2)), (m * .55, m * r.uniform(.35, .6), m * .6), b)
            if b in ("chest", "spine", "root"): h.rock(p + V(s_ * r.uniform(.95, 1.08), -.62, r.uniform(-.2, .2)), (.20, .30, .34), b)
    for s_ in (1, -1):
        K = "LR"[s_ < 0]
        for n, a, z in (("thigh", (.98, -.35, 1.15), (.20, .42, .38)), ("shin", (.92, -1.15, .82), (.15, .24, .2)), ("f_thigh", (.96, -.42, -1.05), (.19, .40, .34)), ("f_shin", (1.14, -1.34, -.72), (.12, .24, .18))): h.rock(h.w.t(n + K, V(s_ * a[0], a[1], a[2])), z, n + K)
        for j in range(4): h.rock(h.w.t("head", V(s_ * (.33 + .03 * j), 1.86 - .13 * j, -4.98 + .10 * j)), (.13, .10, .17), "head")
        h.rock(h.w.t("jaw", V(s_ * .33, 1.12, -4.95)), (.12, .12, .22), "jaw")
    h.rock(h.w.t("head", V(0, 1.92, -4.85)), (.24, .15, .32), "head"); h.rock(h.w.t("head", V(0, 1.76, -5.62)), (.10, .16, .13), "head")
    p = h.w.t("tail6", V(0, .0, 9.2))
    for d, z in ((V(0, .05, 0), .62), (V(.42, .1, .1), .42), (V(-.42, .05, .15), .42), (V(0, .42, .1), .38), (V(.1, -.2, .5), .40), (V(-.15, .1, -.5), .40)): h.rock(p + d, (z, z * .9, z), "tail6")
    if lod == 0:
        for i in range(260):                  # тастың арасындағы мүк пен шөп
            t = r.uniform(3.5, 13); p, b = h.at(t); x = r.uniform(-.75, .75) * (1 if b in ("chest", "spine", "root") else .4); h.tuft("moss", p + V(x, .12 - x * x * .5, 0), V(x * .5 + r.uniform(-.4, .4), 1, r.uniform(-.4, .4)), r.uniform(.18, .42), .10, V(r.uniform(-1, 1), .1, r.uniform(-1, 1)), b, .2)
#  ---------------------------------------------------------------- от: кең кеуде, алып қанат, мүйізден тәж, жарығынан от көрінеді
def fire_head(P): return S(P).e((0, 1.58, -4.90), (.38, .34, .54), .1).c((0, 1.55, -5.1), (0, 1.44, -6.05), .31, .195, .16, (1, .85)).c((.18, 1.70, -5.75), (.36, 1.86, -4.70), .06, .125, .10).e((.33, 1.44, -4.80), (.17, .25, .36), .1).e((.11, 1.56, -6.02), (.085, .08, .12), .06).c((.25, 1.40, -5.0), (.175, 1.33, -6.0), .09, .06, .06).e((0, 1.72, -5.85), (.06, .09, .16), .07).cut((.325, 1.690, -5.14), (.085, .060, .115)).cut((.135, 1.585, -6.12), (.035, .028, .05)).mouth()
def fire_jaw(P): return S(P).c((.21, 1.27, -4.80), (.13, 1.18, -5.95), .175, .11, .08).c((0, 1.19, -4.9), (0, 1.14, -5.95), .19, .12, .1).e((.30, 1.36, -4.78), (.12, .20, .20), .06).e((0, 1.08, -5.90), (.10, .12, .12), .08).lip()
def crown(h, s_, lod, n=8, L=(.50, .95), rows=((.36, 15, .52), (.80, 14, .58), (1.24, 11, .44)), mat="horn", skin=None, hw=None):
    """Желкесінен артқа жығылған тікен жал: басының артында доға болып шығады, мойнының екі жағымен азая түседі"""
    for j in range(n):
        a = .22 + 1.95 * j / (n - 1); o = V(s_ * math.sin(a), math.cos(a), 0); l = (L[1] - (L[1] - L[0]) * abs(j / (n - 1) - .35) / .65) * h.r.uniform(.88, 1.12); h.add(mat, spike(h.w.t("head", V(0, 1.55, -4.62) + o * V(.37, .34, 0)), o * .80 + V(0, .05, 1), V(0, 0, 1) - o, l, .055 + .02 * l, o * .10 + V(0, .04, 0), "head", 5 if lod == 0 else 3, 6, .7))
    if lod: return
    for th, m, l0 in rows:
        for j in range(m): s = .34 + 3.2 * (j + .5 * (th > .5)) / m; k = 1 - .62 * j / m; p, b, o = (skin or h.skin)(s, th + h.r.uniform(-.06, .06), s_); q = V(0, 0, 1) * .9 + V(0, -.34, 0); h.add(mat, spike(p - o * .05, o * .80 + q, np.cross(o, q), l0 * k * h.r.uniform(.8, 1.2) + .08, .052 + .034 * k, o * -.02 + V(0, -.04, .03), b, 3, 5, .6))
def fire(h, lod):
    for s_ in (1, -1):
        m = lambda *a: [(s_ * x, y, z) for x, y, z in a]
        h.horn("horn", m((.18, 1.82, -4.78), (.32, 2.10, -4.12), (.46, 2.26, -3.34), (.56, 2.48, -2.62), (.55, 2.88, -2.12)), .150, rad=10, seg=7, ring=.08); h.horn("horn", m((.31, 1.70, -4.68), (.58, 1.84, -4.05), (.80, 1.90, -3.42), (.90, 2.08, -2.94)), .108, rad=9, ring=.06); h.horn("horn", m((.36, 1.50, -4.62), (.62, 1.48, -4.10), (.80, 1.44, -3.60), (.88, 1.54, -3.24)), .080)          # мүйіздері артқа жығылған
        crown(h, s_, lod); h.horn("horn", m((.33, 1.28, -4.62), (.60, 1.05, -4.25), (.78, 1.0, -3.9)), .06, "jaw")
        h.horn("horn", m((.10, 1.72, -5.72), (.13, 1.94, -5.62), (.12, 2.05, -5.45)), .05)
        for j in range(3): h.add("horn", spike(h.w.t("jaw", V(s_ * (.16 + .03 * j), 1.10, -5.80 + .28 * j)), V(s_ * .4, -1, .35), X, .34 - .05 * j, .055, V(0, 0, .05), "jaw", 3, 6, .9))
        for j in range(4): h.add("horn", spike(h.w.t("head", V(s_ * (.24 + .035 * j), 1.80 + .025 * j, -5.45 + .19 * j)), V(s_ * .5, .8, .7), X, .20 + .03 * j, .045, V(0, 0, .04), "head", 3, 6, .9))
        K = "LR"[s_ < 0]
        for j in range(5): h.add("horn", spike(h.w.t("arm" + K, V(s_ * 1, 1, 1) * (SHO * (.72 - .16 * j) + ELB * (.28 + .16 * j)) + V(0, .20, 0)), V(s_ * .3, 1, .5), X, .42 - .05 * j, .075, V(0, 0, .06), "arm" + K, 3, 6, .7))
        h.add("horn", spike(h.w.t("fore" + K, V(s_ * WRI[0], WRI[1] + .10, WRI[2] - .05)), V(s_ * .2, .55, -1), X, .75, .085, V(0, -.25, 0), "fore" + K, 5, 6, .8))
    n = 40 if lod == 0 else 20
    for i in range(n):                        # арқасындағы биік жүздер
        t = .8 + 15.1 * i / (n - 1); p, b = h.at(t); z = (.34 + .52 * math.exp(-((t - 5.6) / 2.4) ** 2) + .16 * math.exp(-((t - 11) / 3) ** 2)) * (1.12 if i % 2 else .78) * (1 - .03 * t); h.add("horn", spike(p - V(0, .12, 0), V(0, 1, .62), X, z + .12, .11 + z * .22, V(0, -.05, .22) * z * 1.6, b, 4, 6, .20))
    p = h.w.t("tail6", V(0, 0, 9.5))
    for s_ in (1, -1): h.add("horn", spike(p - V(0, 0, .3), V(s_ * .55, .1, 1), V(0, 1, 0), 1.0, .14, V(-s_ * .15, 0, .1), "tail6", 4, 6, .3), spike(p - V(0, 0, .9), V(s_ * .9, .1, .8), V(0, 1, 0), .62, .10, V(0, 0, .1), "tail6", 3, 6, .3))
    teeth(h, np.linspace(-6.12, -5.05, 11), lambda z: .16 + .11 * (z + 6.12) / 1.07, .105, .026, big=(1, 3))
#  ---------------------------------------------------------------- орман: ұсақ, бұғыдай, мүйізі бұтақ, жалы жапырақ
def wood_head(P): return S(P).e((0, 1.60, -4.90), (.30, .30, .44), .1).c((0, 1.55, -5.1), (0, 1.40, -5.80), .235, .115, .14, (1, .92)).e((0, 1.415, -5.80), (.115, .09, .11), .05).e((.24, 1.47, -4.78), (.12, .18, .28), .1).c((.14, 1.75, -5.42), (.24, 1.84, -4.85), .03, .07, .08).cut((.262, 1.665, -5.10), (.10, .092, .125)).cut((.062, 1.455, -5.90), (.024, .022, .04)).mouth(1.318, .09)
def wood_jaw(P): return S(P).c((.13, 1.30, -4.80), (.06, 1.245, -5.72), .11, .055).c((0, 1.24, -4.9), (0, 1.22, -5.72), .12, .065).e((.20, 1.38, -4.76), (.09, .15, .15), .06).lip(1.306)
def wood(h, lod):
    r = h.r
    for s_ in (1, -1):
        L = []
        def branch(a, d, l, rr, n):
            d = d / np.linalg.norm(d); b = a + d * l * .5 + V(*r.uniform(-.09, .09, 3)) * l; c = a + d * l + V(0, .10 * l, 0); h.horn("bark", [a, b, c], rr, seg=3, rad=6, tip=.45, warp=False); L.append((b, d)); L.append((c, d))
            if n == 0: return
            for k in range(2 if n < 3 else 3): branch(b * (.5 - .2 * k) + c * (.5 + .2 * k) if k else c, d + V(s_ * r.uniform(-.25, .75), r.uniform(.0, .8), r.uniform(-.75, .6)), l * r.uniform(.60, .80), rr * .62, n - 1)
        branch(h.w.t("head", V(s_ * .17, 1.82, -4.76)), V(s_ * .55, 1, .45), .85, .085, 3 if lod == 0 else 2)
        for p, d in L:
            for j in range(6 if lod == 0 else 2): h.tuft("leaf", p, d + V(*r.uniform(-1, 1, 3)), r.uniform(.16, .28), .13, V(*r.uniform(-1, 1, 3)) + V(0, .6, 0), "head", .15)
        for j in range(7): h.tuft("leaf", V(s_ * .28, 1.66 + .02 * j, -4.72), V(s_ * 1.1, .42 - .10 * j, .8), .75 - .05 * j, .26, V(0, 1, .3), "head", .12, head=True)          # құлағы
        for j in range(12): h.tuft("leaf", V(s_ * r.uniform(.02, .14), 1.20, r.uniform(-5.6, -4.9)), V(s_ * .2, -1, .5), r.uniform(.25, .45), .13, V(0, .2, -1), "jaw", .1, head=True)
    k = 1 if lod == 0 else 3
    for i in range(0, 44, k): h.ring(.8 + i * .118, 24 // k, (.25 + .0071 * i, .30 + .0083 * i), "leaf", .34 + .007 * i, .145 * k ** .5, 1.0, k=1.15)
    for i in range(0, 520, k * k):
        t = r.uniform(6, 15.5); p, b = h.at(t); x = r.uniform(-1, 1); w = .42 if b in ("chest", "spine", "root") else .16; h.tuft("leaf", p + V(x * w, -.05 - x * x * w * .4, 0), V(x * .9, .75, 1.1), r.uniform(.20, .36), .125 * k ** .5, V(x, 1, -.3), b, .2)
    p = h.w.t("tail6", V(0, 0, 9.3))
    for i in range(110 // k): a = r.uniform(-1.2, 1.2); h.tuft("leaf", p - V(0, 0, r.uniform(-.3, 1.1)), V(math.sin(a), r.uniform(-.35, .45), math.cos(a)), r.uniform(.35, .70), .17 * k ** .5, V(0, 1, .1), "tail6", .1)
    teeth(h, np.linspace(-5.75, -5.3, 4), lambda z: .075 + .05 * (z + 5.75) / .45, .04, .012)
#  ---------------------------------------------------------------- дала: төрт қанат, алтын жал, қыран тұмсық, киік мүйіз
def steppe_head(P): return S(P).e((0, 1.58, -4.90), (.32, .32, .50), .1).c((0, 1.58, -5.1), (0, 1.52, -5.75), .27, .17, .16, (.95, 1)).c((0, 1.53, -5.72), (0, 1.33, -6.08), .155, .045, .08, (.8, 1)).c((.13, 1.74, -5.55), (.29, 1.84, -4.75), .045, .095, .10).e((.26, 1.46, -4.80), (.13, .20, .32), .1).cut((.275, 1.690, -5.12), (.082, .060, .105)).cut((.115, 1.575, -5.70), (.035, .026, .06)).mouth(1.312, .10)
def steppe_jaw(P): return S(P).c((.15, 1.29, -4.80), (.07, 1.265, -5.80), .13, .06).c((0, 1.23, -4.9), (0, 1.25, -5.82), .14, .07).e((.22, 1.38, -4.76), (.10, .17, .17), .06).lip(1.306)
def steppe(h, lod):
    r = h.r; k = 1 if lod == 0 else 7; w = k ** .5; g = 9 if lod == 0 else 4
    for s_ in (1, -1):
        m = lambda *a: [(s_ * x, y, z) for x, y, z in a]
        h.horn("horn", m((.17, 1.84, -4.80), (.27, 2.30, -4.50), (.42, 2.75, -3.95), (.40, 3.10, -3.15), (.30, 3.55, -2.55)), .095, rad=11 if lod == 0 else 7, seg=g, ring=.10)
        for j in range(5): z = -5.42 + .14 * j; h.horn("horn", m((.215 + .02 * j, 1.80 + .012 * j, z), (.250 + .022 * j, 1.86 + .016 * j, z + .08), (.255 + .026 * j, 1.89 + .022 * j, z + .17)), .022 + .003 * j, rad=6, seg=3)
    chin = lambda g_, m: ((lambda z, sd: (np.stack([sd * g_.uniform(0, .13, m), np.full(m, 1.18), z], 1), np.stack([sd * g_.uniform(.05, .3, m), np.full(m, -1.), g_.uniform(.2, .6, m)], 1)))(g_.uniform(-5.55, -4.75, m), g_.choice([-1., 1.], m)))
    cheek = lambda g_, m: ((lambda y, sd: (np.stack([sd * g_.uniform(.24, .33, m), y, g_.uniform(-4.85, -4.55, m)], 1), np.stack([sd * g_.uniform(.5, 1.0, m), g_.uniform(-.4, .5, m), np.full(m, 1.)], 1)))(g_.uniform(1.25, 1.80, m), g_.choice([-1., 1.], m)))
    tuft = lambda g_, m: ((lambda a: (np.stack([.05 * np.sin(a), .05 * np.cos(a), g_.uniform(8.7, 9.8, m)], 1), np.stack([np.sin(a) * .55, np.cos(a) * .55, np.full(m, 1.)], 1)))(g_.uniform(0, 6.28, m)))
    lay = lambda n, a, b, L, sp, li, sd, wd=.17, f=.22, back=1.: Q_.mane("steppe", n // k, a, b, L, spread=sp, fall=f, low=3.05, bk=back, wide=wd * w, lift=li, seed=sd, k=10, lie=True)
    h.hair["mane"] = Q_.sheaf([lay(520, .05, 4.5, ((0, .5, 1), (.9, 1.2, .9)), 3.0, .07, 11, .20), lay(420, .05, 4.1, ((0, .4, 1), (1.0, 1.45, 1.1)), 3.0, .17, 12), lay(240, .05, 3.6, ((0, .4, 1), (1.0, 1.5, 1.2)), 2.2, .27, 13, .15),
        lay(260, 4.2, 9.0, ((0, 1), (.95, .55)), .75, .10, 14, .13, .5), lay(150, 9.0, 13.9, ((0, 1), (.55, .7)), .8, .08, 15, .10, .5),
        Q_.beard(70 // k, chin, lambda p, g_: g_.uniform(.40, .75, len(p)), "jaw", .6, .12 * w), Q_.beard(90 // k, cheek, lambda p, g_: g_.uniform(.60, 1.0, len(p)), "head", 1.6, .13 * w, 6), Q_.beard(150 // k, tuft, lambda p, g_: g_.uniform(.8, 1.4, len(p)), "tail6", 2.2, .16 * w, 7)])
#  ---------------------------------------------------------------- Ұлан: қарт, сақалды, мүйізі өскен
UL_EYE = (.226, 1.660, -5.12)
def ulan_head(P):
    q = S(P).e((0, 1.57, -4.90), (.30, .27, .50), .1).c((0, 1.53, -5.12), (0, 1.43, -6.18), .235, .118, .12, (1, .85)).c((0, 1.665, -5.30), (0, 1.560, -6.02), .080, .050, .09).c((.205, 1.750, -5.46), (.322, 1.815, -4.72), .038, .072, .05).e((.285, 1.47, -4.88), (.10, .15, .30), .08).c((.285, 1.540, -5.26), (.135, 1.455, -5.80), .046, .028, .05).e((.098, 1.535, -6.14), (.066, .062, .105), .05).c((.190, 1.378, -5.10), (.080, 1.350, -6.22), .048, .044, .04).e((0, 1.365, -6.27), (.075, .070, .070), .06).e((.17, 1.86, -4.72), (.11, .08, .17), .07).cut((.300, 1.655, -5.12), (.105, .085, .130)).cut((.128, 1.545, -6.20), (.030, .022, .050), .5)
    q.f = smin(q.f, Q_.lids(q.P, UL_EYE, .086, (.030, .046)), .016); return q.mouth()
def ulan_jaw(P): return S(P).c((.17, 1.29, -4.80), (.072, 1.222, -6.08), .115, .060).c((0, 1.23, -4.9), (0, 1.185, -6.12), .13, .072).e((.258, 1.38, -4.80), (.09, .15, .16), .06).e((0, 1.135, -6.06), (.065, .055, .09), .05).lip()
def ulan_face(P):
    """Беттің терісі: көздің айналасы мен тұмсықтың әжімі, еріннің тіс басқан ізі, самайы мен ұрты кәріліктен ойылған."""
    Q = side(P); x, y, z = Q[..., 0], Q[..., 1], Q[..., 2]; g = lambda c, r: np.exp(-((Q - V(*c)) ** 2 / np.array(r) ** 2).sum(-1)); a = np.arctan2(y - 1.66, z + 5.12); d = np.hypot(y - 1.66, z + 5.12)
    h = -.045 * g((.24, 1.735, -4.86), (.10, .07, .16)) - .040 * g((.20, 1.47, -5.42), (.08, .06, .22)) - .020 * g((.10, 1.66, -5.62), (.05, .06, .20))
    h = h + .010 * np.cos(a * 11) * np.exp(-((d - .165) / .045) ** 2) * (x > .12); h = h - .013 * Q_.pleats((z * .9 + y * 1.1 + .05 * Q_.noise(Q, 6.)) / .062, .5) * ss(-5.45, -5.60, z) * ss(-6.12, -6.0, z) * ss(1.44, 1.52, y)
    h = h + .010 * np.cos(z * 2 * PI / .092) * np.exp(-((y - 1.365) / .035) ** 2) * ss(-5.0, -5.2, z) - .012 * Q_.pleats((z + .5 * y) / .085, .5) * ss(1.27, 1.20, y) * ss(-6.0, -5.8, z); return h + .005 * Q_.noise(Q, 14.) + .004 * Q_.noise(Q, 27., 1)
def ulan_scales(v, n, k):
    """Бастың қай жеріне қандай қабыршақ: тұмсықта ұсақ, желке мен жақта ірі. Көз, ерін, танау бос."""
    x, y, z = np.abs(v[:, 0]), v[:, 1], v[:, 2]; e = np.hypot(np.hypot((y - 1.66), (z + 5.12)), x * .6 - .157); gap = .029 + .028 * ss(-5.6, -4.6, z) + .006 * Q_.noise(v, 5.)
    if k == "jaw": return (y < 1.235) & (z > -6.02), gap
    lip = 1.312 + .10 * np.clip((z + 5.1) / .5, 0, 1); return (e > .128) & (y > lip + .080) & (z > -6.13) & (z < -4.50), gap
def ulan(h, lod):
    r = h.r; k = 1 if lod == 0 else 7; g = 9 if lod == 0 else 4; rd = 12 if lod == 0 else 7
    for s_ in (1, -1):
        m = lambda *a: [(s_ * x, y, z) for x, y, z in a]; big = m((.18, 1.80, -4.70), (.40, 2.08, -4.05), (.70, 2.28, -3.35), (.96, 2.66, -2.95), (.98, 3.15, -3.05))
        if s_ > 0: h.horn("horn", big, .125, rad=rd, seg=g, ring=.10)
        else: h.horn("horn", big[:3] + [(-.80, 2.40, -3.17)], .125, rad=rd, seg=g, ring=.10, tip=.62); h.horn("horn", [(-.78, 2.38, -3.20), (-.83, 2.44, -3.12), (-.85, 2.52, -3.10)], .062, rad=5, seg=2)          # сынған мүйіз: ескі шайқастың ізі
        h.horn("horn", m((.27, 1.64, -4.62), (.60, 1.70, -4.05), (.92, 1.64, -3.6), (1.12, 1.82, -3.25)), .080, rad=rd - 2, seg=g, ring=.08); h.horn("horn", m((.27, 1.46, -4.62), (.50, 1.40, -4.22), (.70, 1.24, -3.95), (.80, 1.22, -3.70)), .056, rad=8, seg=g, ring=.06)
        h.horn("horn", m((.11, 1.44, -6.12), (.42, 1.33, -6.25), (.80, 1.02, -5.95), (1.02, .55, -5.45), (.98, .15, -5.1)), .020, rad=5)          # мұрты
        for j in range(7): a = j / 6; h.horn("horn", m((.06 + .20 * a, 1.86 - .05 * a, -4.66), (.09 + .30 * a, 2.00 + .02 * (j % 2) - .10 * a, -4.42), (.12 + .42 * a, 2.05 + .10 * (j % 2) - .18 * a, -4.10 - .10 * (j % 2))), .042 - .010 * (j % 2), rad=7, seg=4)          # мүйіздің арасындағы кіші тәж
        for j in range(6): z = -5.40 + .115 * j; h.horn("horn", m((.215 + .018 * j, 1.765 + .012 * j, z), (.250 + .022 * j, 1.835 + .016 * j, z + .07), (.262 + .026 * j, 1.875 + .026 * j, z + .16)), .026 + .003 * j, rad=6, seg=3)          # қастың тікені
        for j in range(9): z = -5.95 + .135 * j; x = .095 + .018 * j; h.horn("horn", m((x, 1.20 + .004 * j, z), (x + .035, 1.11 + .006 * j, z + .06), (x + .055, 1.045 + .012 * j - .03 * (j % 2), z + .17)), .026 + .002 * j, bone="jaw", rad=6, seg=3)          # иектің тікені
    for i in range(0, 96 if lod == 0 else 40):          # жотаның үш қатар тікені
        t = i / (95 if lod == 0 else 39); s = .10 + 14.2 * t; big = .13 + .19 * math.exp(-((s - 3.6) / 1.9) ** 2) + .10 * math.exp(-((s - 8.2) / 2.2) ** 2)
        for q in (0, 1, -1):
            if q and (lod or s > 11): continue
            z = big * (1 - .55 * t) * (1.18 if i % 2 else .78) * (.55 if q else 1.) * r.uniform(.85, 1.12); z *= .35 if r.random() < .07 else 1.; p, b_, d = h.skin(s + (.07 if q else 0), .24 * abs(q), q); h.add("horn", spike(p - d * .05, d + V(q * .25, 0, .85), X, z + .06, .040 + z * .20, V(0, -.03, .16) * z * 2, b_, 4 if lod == 0 else 2, 7 if lod == 0 else 5, .30))
    teeth(h, np.linspace(-6.16, -5.18, 15), lambda z: .092 + .100 * (z + 6.16), .080, .017, big=(1, 3))
    #  жалы мен сақалы: Q_.locks тасмалары
    chin = lambda g, m: ((lambda z, sd: (np.stack([sd * g.uniform(.01, .125, m), np.full(m, 1.165), z], 1), np.stack([sd * g.uniform(.05, .35, m), np.full(m, -1.), g.uniform(.0, .35, m)], 1)))(g.uniform(-6.05, -5.0, m), g.choice([-1., 1.], m)))
    cheek = lambda g, m: ((lambda y, sd: (np.stack([sd * g.uniform(.26, .32, m), y, g.uniform(-4.80, -4.62, m)], 1), np.stack([sd * g.uniform(.35, .7, m), g.uniform(-.5, .3, m), np.full(m, 1.)], 1)))(g.uniform(1.25, 1.60, m), g.choice([-1., 1.], m)))
    h.hair["mane"] = Q_.sheaf([Q_.mane("ulan", 330 // k, .30, 4.3, ((0, .3, .75, 1), (1.1, 1.55, 1.25, .6)), wide=.17 * k ** .5), Q_.mane("ulan", 150 // k, .28, 3.6, ((0, 1), (.7, .6)), spread=.22, fall=.75, wide=.13 * k ** .5, seed=12, lift=.15),
        Q_.beard(105 // k, chin, lambda p, g: (1.45 - .85 * np.abs(p[:, 2] + 5.72)) * g.uniform(.65, 1.1, len(p)), "jaw", .30, .15 * k ** .5), Q_.beard(44 // k, cheek, lambda p, g: g.uniform(.45, .85, len(p)), "head", 1.1, .11 * k ** .5, 6)])
#  ---------------------------------------------------------------- балапан: Ерен өсіретін кішкентайы. Басы мен көзі үлкен, тұмсығы қысқа, мүйізі енді шығып келе жатыр
def bala_head(P): return S(P).e((0, 1.60, -4.94), (.33, .31, .47), .1).c((0, 1.52, -5.15), (0, 1.425, -5.60), .220, .128, .16, (1.05, .85)).c((.200, 1.835, -5.18), (.290, 1.83, -4.78), .030, .055, .12).e((.255, 1.46, -4.92), (.12, .15, .28), .10).e((.070, 1.50, -5.64), (.055, .046, .075), .05).e((0, 1.375, -5.67), (.075, .062, .055), .06).cut((.085, 1.515, -5.70), (.020, .016, .035), .5).mouth()
def bala_jaw(P): return S(P).c((.17, 1.29, -4.80), (.070, 1.235, -5.55), .115, .062).c((0, 1.24, -4.9), (0, 1.205, -5.58), .14, .075).e((.240, 1.38, -4.80), (.10, .14, .16), .06).lip()
def bala(h, lod):
    r = h.r; g = 6 if lod == 0 else 3; rd = 10 if lod == 0 else 6
    for s_ in (1, -1):
        m = lambda *a: [(s_ * x, y, z) for x, y, z in a]; h.horn("horn", m((.165, 1.84, -4.78), (.205, 1.935, -4.68), (.245, 1.995, -4.56), (.260, 2.05, -4.46)), .058, rad=rd, seg=g, ring=.06, tip=.22); h.horn("horn", m((.28, 1.62, -4.64), (.345, 1.645, -4.53), (.395, 1.645, -4.44)), .040, rad=8, seg=4, tip=.22)
        for j in range(3): z = -5.12 + .15 * j; h.horn("horn", m((.232 + .018 * j, 1.835 + .006 * j, z), (.245 + .02 * j, 1.862 + .008 * j, z + .03), (.249 + .022 * j, 1.874 + .010 * j, z + .06)), .019, rad=6, seg=2, tip=.3)
    for i in range(30 if lod == 0 else 14):
        t = i / (29 if lod == 0 else 13); s = .15 + 13.6 * t; z = .15 * (1 - .45 * t) * r.uniform(.9, 1.1); p, b_, d = h.skin(s, 0., 1); h.add("horn", spike(p - d * .05, d + V(0, 0, .75), X, z + .06, .075, V(0, -.02, .10) * z * 2, b_, 4 if lod == 0 else 2, 7 if lod == 0 else 5, .42))
    a, b, c, e, u, d = V(0, 0, 8.80), V(-.24, .01, 9.30), V(.24, .01, 9.30), V(0, .02, 9.98), V(0, .095, 9.30), V(0, -.075, 9.30); P = []; N_ = []          # құйрық ұшының жебесі
    for x, y in ((a, b), (b, e), (e, c), (c, a)):
        for w in (u, d): n_ = np.cross(y - x, w - x); n_ /= np.linalg.norm(n_); n_ = n_ if n_[1] * (w[1] - .02) > 0 else -n_; P += [x, y, w]; N_ += [n_] * 3
    I = np.arange(len(P)).reshape(-1, 3); P = np.array([h.w.t("tail6", q) for q in P]); f = np.cross(P[I[:, 1]] - P[I[:, 0]], P[I[:, 2]] - P[I[:, 0]]); I = np.where(((f * np.array(N_)[::3]).sum(1) > 0)[:, None], I, I[:, ::-1]); h.add("horn", (P, np.array(N_), I, "tail6", np.repeat(.6, len(P))))
    teeth(h, np.linspace(-5.60, -5.18, 7), lambda z: .098 + .09 * (z + 5.60) / .5, .038, .011)
#  ---------------------------------------------------------------- бәріне ортақ: қабағы, бетінің терісі, басының қабыршағы
def lidded(fn, E, R, H=(.036, .044), tilt=.18):
    """Дайын басқа терең көз ұясы мен қабақ қосады."""
    def f(P): Q = side(P); q = np.maximum(fn(P), -ell(Q, V(E[0] + R * .85, E[1], E[2]), (R * 1.22, R * 1.0, R * 1.5))); return smin(q, Q_.lids(Q, E, R + .001, H, R * 1.22, tilt), .016)
    return f
def face_of(E, z0, z1, lip=1.365, a=1., knob=.092, hollow=1., bump=1.):
    """Беттің терісі: көз айналасы, тұмсықтың әжімі (z0..z1), еріннің тіс басқан ізі."""
    def f(P):
        Q = side(P); x, y, z = Q[..., 0], Q[..., 1], Q[..., 2]; g = lambda c, r: np.exp(-((Q - V(*c)) ** 2 / np.array(r) ** 2).sum(-1)); u = np.arctan2(y - E[1], z - E[2]); d = np.hypot(y - E[1], z - E[2])
        h = hollow * (-.030 * g((E[0] - .02, E[1] + .08, E[2] + .26), (.10, .07, .16)) - .026 * g((E[0] - .05, E[1] - .19, E[2] - .30), (.08, .06, .20))) + a * .010 * np.cos(u * 11) * np.exp(-((d - .165) / .045) ** 2) * (x > .12)
        h = h - a * .013 * Q_.pleats((z * .9 + y * 1.1 + .05 * Q_.noise(Q, 6.)) / .062, .5) * ss(z0, z0 - .15, z) * ss(z1, z1 + .12, z) * ss(lip + .075, lip + .155, y); h = h + a * .010 * np.cos(z * 2 * PI / knob) * np.exp(-((y - lip) / .035) ** 2) * ss(-5.0, -5.2, z)
        return h - a * .012 * Q_.pleats((z + .5 * y) / .085, .5) * ss(1.27, 1.20, y) * ss(z1 + .1, z1 + .3, z) + bump * (.005 * Q_.noise(Q, 14.) + .004 * Q_.noise(Q, 27., 1))
    return f
def scales_of(E, gap, z1, lipy=.080, jaw=1.235, back=-4.50, clear=.128):
    """Бастың қабыршағы: gap = (тұмсықта, желкеде) арақашықтығы. Көз, ерін, танау бос."""
    def f(v, n, k):
        x, y, z = np.abs(v[:, 0]), v[:, 1], v[:, 2]; e = np.hypot(np.hypot((y - E[1]), (z - E[2])), (x - E[0]) * .6 - .02); g = gap[0] + (gap[1] - gap[0]) * ss(-5.6, -4.6, z) + gap[0] * .2 * Q_.noise(v, 5.)
        if k == "jaw": return (y < jaw) & (z > z1 + .1), g
        return (e > clear) & (y > 1.312 + .10 * np.clip((z + 5.1) / .5, 0, 1) + lipy) & (z > z1) & (z < back), g
    return f
#  қабыршағы: n мойын мен денеде айналасына нешеу, nt құйрықта; lim қай бұрышқа дейін; back жотадағысы қанша ірі; belly бауыр тақтасы (басы, аяғы, ені)
def cfg(n, nt, lift, face, step=.80, ln=1.62, back=.35, lost=.0, lim=((0, 2.6, 3.8, 7, 9, 15), (1.95, 2.0, 2.15, 2.0, 2.5, 2.7)), belly=((.25, 8.8, ((0, 2.5, 4.2, 6.5, 8.8), (.75, .80, .85, .75, .60)), .135),), limb=1., frm=.12, **k): return dict(k, n=n, nt=nt, step=step, len=ln, lift=lift, back=back, lost=lost, lim=lim, face=face, belly=belly, limb=limb, to=14.3, **{"from": frm})
EY = {"fire": ((.292, 1.688, -5.14), .080), "ice": ((.222, 1.655, -5.12), .074), "stone": ((.335, 1.640, -5.235), .074), "wood": ((.205, 1.665, -5.10), .096), "steppe": ((.236, 1.688, -5.12), .078), "bala": ((.243, 1.664, -5.19), .132)}
FILM = {
    "ulan": (ulan_head, ulan_jaw, ulan_face, cfg(36, 26, .30, ulan_scales, lost=.02, lim=((0, 2.6, 3.8, 7, 9, 15), (1.75, 1.75, 2.15, 2.0, 2.5, 2.7)), belly=((3.35, 8.8, ((3.3, 4.2, 6.5, 8.8), (.45, .80, .75, .60)), .155),))),
    "fire": (lidded(fire_head, *EY["fire"], (.034, .040), .30), fire_jaw, face_of(EY["fire"][0], -5.40, -6.02, 1.36, 1.1), cfg(28, 22, .40, scales_of(EY["fire"][0], (.044, .080), -6.04), back=.55, step=.78, ln=1.75, limb=1.25)),
    "ice": (lidded(ice_head, *EY["ice"], (.034, .036)), ice_jaw, face_of(EY["ice"][0], -5.45, -6.24, 1.36, .8, .10, .9, .8), cfg(31, 24, .36, scales_of(EY["ice"][0], (.038, .068), -6.20, .074), ln=1.85, back=.45, step=.80, limb=1.1, flift=.28)),
    "stone": (lidded(stone_head, *EY["stone"], (.032, .040), .05), stone_jaw, face_of(EY["stone"][0], -5.35, -5.98, 1.36, 1.6, .12, 1.2, 1.6), cfg(19, 16, .34, scales_of(EY["stone"][0], (.052, .092), -5.98), ln=1.45, back=.25, lost=.06, limb=1.45, belly=((.3, 8.8, ((0, 2.5, 4.2, 6.5, 8.8), (.60, .70, .80, .70, .55)), .22),))),
    "wood": (lidded(wood_head, *EY["wood"], (.056, .056)), wood_jaw, face_of(EY["wood"][0], -5.35, -5.72, 1.36, .7, .10, .8, .8), cfg(24, 18, .26, scales_of(EY["wood"][0], (.034, .062), -5.74), ln=2.7, back=.25, step=.95, limb=1.0, flift=.20)),
    "bala": (lidded(bala_head, *EY["bala"], (.100, .078), -.12), bala_jaw, face_of(EY["bala"][0], -5.42, -5.57, 1.36, .4, .10, .5, .4), cfg(28, 20, .17, scales_of(EY["bala"][0], (.021, .036), -5.55, clear=.155), ln=1.40, back=.20, limb=1.0, flift=.12, thin=2, belly=((.25, 8.8, ((0, 2.5, 4.2, 6.5, 8.8), (.80, .85, .90, .80, .65)), .20),))),
    "steppe": (lidded(steppe_head, *EY["steppe"], (.036, .042), .28), steppe_jaw, face_of(EY["steppe"][0], -5.35, -5.70, 1.36, .7, .10, 1., .7), cfg(42, 28, .20, scales_of(EY["steppe"][0], (.028, .050), -5.66, .075), ln=1.8, back=.25, limb=.85, flift=.18))}
#                 созылуы (x, y, z), басы, жағы, қосымшасы, көзі (орны, радиусы)
KIND = {
    "ice": (dict(neck=(1.06, 1.16, 1.24), head=(1.04, 1.04, 1.04), chest=(1.10, 1.08, 1.10), spine=(1.02, 1.03, 1.12), root=(1.0, 1.0, 1.08), tail=(1.02, 1.02, 1.30), wing=(1.16, 1.04, 1.06), leg=(1.06, 1.03, 1.04)), ice_head, ice_jaw, ice, ((.232, 1.655, -5.12), .060)),
    "stone": (dict(neck=(1.38, 1.22, .88), head=(1.22, 1.18, 1.18), chest=(1.36, 1.20, 1.12), spine=(1.48, 1.30, 1.12), root=(1.42, 1.25, 1.08), tail=(1.45, 1.42, .82), tail5=(2.0, 2.0, .8), tail6=(2.6, 2.6, .8), wing=(.92, .95, .98), leg=(1.25, .95, 1.22)), stone_head, stone_jaw, stone, ((.345, 1.640, -5.235), .058)),
    "fire": (dict(neck=(1.18, 1.16, 1.12), head=(1.06, 1.06, 1.06), chest=(1.24, 1.20, 1.10), spine=(1.16, 1.12, 1.06), root=(1.08, 1.08, 1.05), tail=(1.12, 1.12, 1.16), wing=(1.22, 1.12, 1.26), leg=(1.14, 1.04, 1.10)), fire_head, fire_jaw, fire, ((.300, 1.686, -5.14), .062)),
    "wood": (dict(neck=(.78, 1.24, 1.06), head=(.92, .92, .92), chest=(.80, .86, .96), spine=(.76, .82, .95), root=(.80, .86, .95), tail=(.74, .8, 1.10), wing=(1.02, 1, .98), leg=(.84, 1.06, .88)), wood_head, wood_jaw, wood, ((.215, 1.665, -5.10), .088)),
    "steppe": (dict(neck=(.92, 1.16, 1.04), head=(.98, .98, .98), chest=(1.0, 1.02, 1.06), spine=(.90, .92, 1.10), root=(.90, .92, 1.06), tail=(.80, .84, 1.22), wing=(1.30, 1.02, .88), leg=(.98, 1.06, .98)), steppe_head, steppe_jaw, steppe, ((.245, 1.686, -5.12), .060)),
    "bala": (dict(neck=(1.10, 1.06, .74), head=(1.05, 1.05, 1.05), chest=(1.02, .98, .86), spine=(1.08, 1.04, .80), root=(1.06, 1.02, .86), tail=(1.12, 1.12, .82), wing=(.80, .95, .80), leg=(1.06, .92, 1.06)), None, None, bala, None),
    "ulan": (dict(neck=(.96, 1.06, 1.12), head=(.96, .96, .96), tail=(1, 1, 1.1)), None, None, ulan, (UL_EYE, .085))}
def base(lod):
    """Мүсінделмейтін бөліктері: тырнақ, қанат жарғағы, көз."""
    S_ = claws(); T_ = join(Rig(BONES), "horn", S_)[1:]; p, u, i, b, w, c = webs(); return dict(horn=list(T_), web=[p, p * 0, u, c, i[:, ::-1], b, w], eye=load(f"wyrm_{lod}")["eye"])
def build(kind, lod):
    k, hf, jf, ex, eye = KIND[kind]; w = Warp(k); D = base(lod); bones = dict(w.b); out = []; HI, JI = BI["head"], BI["jaw"]; extra = []          # extra: [(қайдан, қайда, жылжуы, кішіреюі)], тек қанат
    if kind == "steppe": extra = [("wing", "h_", V(0, -.16, 1.95), .74)]
    for grp, pre, sh, sc in extra:
        for K in "LR":
            L = WING; o = w.b[L[0] + K][1]; f = lambda v: o + (v - o) * sc + sh
            for n in L: p, a, b = w.b[n + K]; bones[pre + n + K] = ((pre + p) if stem(p) in L else "root", f(a), f(b))
    rig = Rig(bones); h = H(w, sum(map(ord, kind)), kind)
    head_only = lambda b, wt: np.isin(b[np.arange(len(b)), wt.argmax(1)], (HI, JI)) & (wt.max(1) > .99)
    def dup(p, n, u, c, i, b, wt, web=False):          # қосымша қанат: сол дененің көшірмесі
        P, N_, U, C, I, B, W_ = [p], [n], [u], [c], [i], [b], [wt]; off = len(p)
        for grp, pre, sh, sc in extra:
            for K in "LR":
                L = [x + K for x in WING]; S_ = {BI[x]: rig.i[pre + x] for x in L}; mine = np.isin(b, list(S_)); m = (mine * wt).sum(1); near = (m > .02) | ((np.abs(p[:, 0]) > .3) & (p[:, 0] * (1 if K == "L" else -1) > 0) & web); t = i[near[i].all(1)]
                if not len(t): continue
                q, inv = np.unique(t, return_inverse=True); o = w.b[L[0]][1]; P.append(o + (p[q] - o) * sc + sh); N_.append(n[q]); U.append(u[q]); C.append(c[q]); I.append(inv.reshape(-1, 3) + off); home = rig.i["root"]; B.append(np.vectorize(lambda x: S_.get(x, home))(b[q])); W_.append(wt[q]); off += len(q)
        return [np.concatenate(x) for x in (P, N_, U, C, I, B, W_)]
    #  тері: ескі басын алып тастап, жаңасын қоямыз. FILM ішіндегі түрдің денесін түгел qabyr.py мүсіндейді
    film = kind in FILM
    if film:
        fh, fj, ff, cf = FILM[kind]; D["skin"] = Q_.grow(kind, lod, cf, fh, fj, ff); hf = None
        if kind in EY: eye = EY[kind]
    p, n, u, c, i, b, wt = D["skin"]; f = head_only(b, wt); keep = i if hf is None else i[~f[i].all(1)]; p2 = w.pts(p, b, wt)
    q, inv = np.unique(keep, return_inverse=True); i = inv.reshape(-1, 3); p, n, u, c, b, wt = p2[q], n[q], u[q], c[q], b[q], wt[q]; nn = tangent_free(p, i[:, ::-1]); nn = np.where(((nn * n).sum(1) < 0)[:, None], -nn, nn); g = np.linalg.norm(nn, axis=1) < .5; nn[g] = n[g]
    f = head_only(b, wt) & (not film); nn = np.where(f[:, None], n, nn); c = c.copy(); c[:, :3] = nn * .5 + .5; body = [p, nn, u, c, i, b, wt]; body = dup(*body)
    if hf:
        for v, hn, t, bn in head_(hf, jf, lod): dd = w.d[bn]; hn = hn / dd; hn /= np.linalg.norm(hn, axis=1, keepdims=True); o = len(body[0]); m = len(v); be = ss(.15, -.75, hn[:, 1]); body = [np.concatenate(x) for x in zip(body, (w.t(bn, v), hn, np.zeros((m, 2)), np.concatenate([hn * .5 + .5, be[:, None]], 1), t + o, np.tile([rig.i[bn], 0, 0, 0], (m, 1)), np.tile([1., 0, 0, 0], (m, 1))))]
    out.append(("skin",) + tuple(body))
    #  тырнақтары қалады, мүйізі мен тісі жаңадан
    p, n, u, c, i, b, wt = D["horn"]; m = np.isin(b[:, 0], [BI[x] for x in NAMES if stem(x) in LIMB]) if hf or film else np.ones(len(p), bool)
    i = i[m[i].all(1)]; claws = [np.zeros((0, 3))] * 2
    if len(i): claws = dup(w.pts(p, b, wt), n, u, c, i, b, wt)
    ex(h, lod); J = {m_: join(rig, m_, L) for m_, L in h.S.items()}
    if len(i): J["horn"] = ("horn",) + tuple(claws) if "horn" not in J else ("horn",) + tuple(np.concatenate([x, y + (len(claws[0]) if z == 4 else 0)]) for z, (x, y) in enumerate(zip(claws, J["horn"][1:])))
    out += list(J.values()); out += [feathers(rig, m_, L) for m_, L in h.F.items()]; out += [(m_, w.pts(q[0], q[5], q[6]), q[1], q[2], q[3], q[4][:, ::-1], q[5].astype("i4"), q[6].astype("f4")) for m_, q in h.hair.items()]
    if "web" in D: p, n, u, c, i, b, wt = D["web"]; p = w.pts(p, b, wt); n = tangent_free(p, i[:, ::-1]); n = np.where(n[:, 1:2] < 0, -n, n); out.append(("web",) + tuple(dup(p, n, u, c, i, b, wt, True)))
    if "eye" in D:
        p, n, u, c, i, b, wt = D["eye"]
        if eye: s = np.sign(p[:, :1]); o = V(.255, 1.660, -5.10); p = n * eye[1] + np.concatenate([s * eye[0][0], s * 0 + eye[0][1], s * 0 + eye[0][2]], 1)
        out.append(("eye", w.t("head", p), n, u, c, i, b, wt))
    p, b, wt = out[0][1], out[0][6], out[0][7]; belly = -float(p[np.isin(b[np.arange(len(b)), wt.argmax(1)], (rig.i["root"], rig.i["chest"], rig.i["spine"]) if "spine" in rig.i else (rig.i["root"], rig.i["chest"])), 1].min())          # жатқанда жерге тиетін жері
    def low(L): return -min((float(x[1][m, 1].min()) for x in out if x[0] in ("skin", "horn") for m in [np.isin(x[6][np.arange(len(x[6])), x[7].argmax(1)], [rig.i[n + K] for n in L for K in "LR" if n + K in rig.i])] if m.any()), default=0.)
    return out, rig, (low(LEG), belly, low(FRONT))          # артқы табаны, бауыры, алдыңғы табаны ортасынан қанша төмен
def shrine(pk):
    """Ғибадат орнының тастары: тік тас, айдаһар басты баған, қақпа."""
    w = Warp({}); rig = Rig(BONES); base = load("wyrm_0"); p, n, u, c, i, b, wt = base["skin"]; f = np.isin(b[np.arange(len(b)), wt.argmax(1)], (BI["head"], BI["jaw"])) & (wt.max(1) > .99); t = i[f[i].all(1)]; q, inv = np.unique(t, return_inverse=True); hp, hn, hi = p[q], n[q], inv.reshape(-1, 3)
    hr = base["horn"]; m = np.isin(hr[5][:, 0], (BI["head"], BI["jaw"])); ht = hr[4][m[hr[4]].all(1)]; hq, hv = np.unique(ht, return_inverse=True); hp, hn, hi = np.concatenate([hp, hr[0][hq]]), np.concatenate([hn, hr[1][hq]]), np.concatenate([hi, hv.reshape(-1, 3) + len(hp)])
    def pillar(h, y0, y1, rx, rz, tx, bend=0., x0=0.):        # қатпарланған, желге мүжілген тік тас
        L = np.linspace(0, 1, 7)
        for a, e in zip(L[:-1], L[1:]):
            k = 1 + (tx - 1) * (a + e) / 2; ym = y0 + (y1 - y0) * (a + e) / 2; h.rock(V(x0 + bend * ((a + e) / 2) ** 2 + h.r.uniform(-.07, .07), ym, h.r.uniform(-.04, .04)), (rx * k, (y1 - y0) / 5.6, rz * k), "root")
    def put(name, h, extra=None):
        s = list(join(rig, "rock", h.S["rock"]))
        if extra: P, N_, I = extra; o = len(s[1]); s = ["rock", np.concatenate([s[1], P]), np.concatenate([s[2], N_]), np.concatenate([s[3], np.zeros((len(P), 2))]), np.concatenate([s[4], np.concatenate([np.clip(N_[:, 1:2] * .5 + .3, 0, 1)] * 3 + [np.ones((len(P), 1))], 1)]), np.concatenate([s[5], I + o]), np.concatenate([s[6], np.zeros((len(P), 4), int)]), np.concatenate([s[7], np.tile([1, 0, 0, 0], (len(P), 1))])]
        P = s[1]; pk.add(name, [tuple(s)], lo=P.min(0).round(2).tolist(), hi=P.max(0).round(2).tolist())
    for j, (y, r, bd) in enumerate(((5.2, .85, .3), (6.6, .75, -.4), (4.0, 1.05, .1))): h = H(w, 40 + j); pillar(h, -1.0, y, r, r * .62, .62, bd); put(f"menhir{j}", h)
    h = H(w, 50); pillar(h, -1.0, 6.2, .95, .95, .80); h.rock(V(0, 6.35, 0), (1.15, .32, 1.15), "root"); h.rock(V(0, .1, 0), (1.5, .55, 1.5), "root"); k = 1.55; put("idol", h, ((hp - V(0, 1.25, -4.75)) * k + V(0, 6.75, .35), hn, hi))
    h = H(w, 60); pillar(h, -1.0, 8.4, 1.15, .95, .85, 0, -5.2); pillar(h, -1.0, 8.4, 1.15, .95, .85, 0, 5.2)
    for x in np.linspace(-5.6, 5.6, 6): h.rock(V(x, 9.0 + .55 * math.cos(x / 5.6 * 1.5), 0), (1.35, .75, 1.05), "root")
    put("tor", h, ((hp - V(0, 1.25, -4.75)) * 1.9 + V(0, 10.1, .6), hn, hi))
ROUGH = bool(os.environ.get("JYLDAM"))          # JYLDAM=1: дененің жеңіл түрін ғана мүсіндейді, пішінін тез көруге
def main(only=()):
    pk = Pack(True); only = [k for k in only if k in KIND]
    if only: pk.keep("drake", {f"{k}_{l}" for k in only for l in (0, 1)} | {"menhir0", "menhir1", "menhir2", "idol", "tor"})
    shrine(pk)
    for k in only or KIND:
        for lod in (0, 1):
            o, rig, foot = build(k, 1 if ROUGH else lod); say(k, lod, [(q[0], len(q[5])) for q in o], "аяғы", np.round(foot, 2)); pk.add(f"{k}_{lod}", o, **(dict(bones=rig.meta(), foot=round(foot[0], 3), belly=round(foot[1], 3), paw=round(foot[2], 3)) if lod == 0 else {}))
    if not (DATA / "qabyr.webp").exists(): Q_.tile()
    if not (DATA / "jal.webp").exists(): from shash import picture; picture(DATA / "jal.webp", (.62, .62, .60), 9)          # жал мен сақалдың суреті, түсін WLook береді
    pk.save("drake")
if __name__ == "__main__": main(sys.argv[1:])
