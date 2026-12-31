"""Ереннің айдаһары: физикамен ұшатын Wyrm (scripts/wyrm.gd) денесінің терісі.
Сүйектері Wyrm._bones() ішіндегідей болуы керек: ұзындықтарын өзгертсең, екі жерде де өзгерт.
Ұланның баласы: мүйізі сол пішінді, бірақ жас, жалы әлі өспеген. Қабыршағы жез түсті, ойығында Ұланның көк-жасыл реңкі.
Мұнда басы -z жаққа қарайды (qabyr.py солай күтеді), Wyrm ішінде 180 градус бұрылады. x > 0 жағы: R.
Іске қосу: python3 tools/world/bizdin.py  -> world/data/bizdin.dat"""
import hashlib
from drakes import *
#  ---------------------------------------------------------------- сүйектері (Wyrm._bones)
NECK, TAIL, SN, ST = 8, 13, .40, .50; ARM_, FORE_, TH, SH_, ME = 1.65, 2.45, 1.25, 1.2, .62; TOP = 1.9 + NECK * SN
FING = [((1., 0, -.10), 4.7), ((.80, 0, -.60), 4.5), ((.44, 0, -.90), 3.9), ((.06, 0, -1.), 3.3)]
unit = lambda v: V(*v) / np.linalg.norm(v); turn = lambda v: V(-v[0], v[1], -v[2])          # Wyrm өлшемінен осында
def bones():
    B = {}; add = lambda n, a, b: B.__setitem__(n, (None, turn(a), turn(b))); z = lambda q: (0, 0, q)
    for i in range(TAIL): add(f"t{i}", z(-1.7 - (i + 1) * ST), z(-1.7 - i * ST))
    add("hip", z(-1.7), z(-.5)); add("belly", z(-.5), z(.7)); add("chest", z(.7), z(1.9))
    for i in range(NECK): add(f"n{i}", z(1.9 + i * SN), z(1.9 + (i + 1) * SN))
    add("head", z(TOP), z(TOP + 1.6)); add("jaw", (0, -.12, TOP + .3), (0, -.2, TOP + 1.5))
    for s, k in ((-1, "R"), (1, "L")):
        sh = V(.58 * s, .42, 1.25); a = unit((s, 0, -.25)); f = unit((s, 0, .35)); el = sh + a * ARM_; w = el + f * FORE_; add("arm" + k, sh, el); add("fore" + k, el, w); add("palm" + k, w, w + f * .3)
        for i, (d, l) in enumerate(FING): d = unit((d[0] * s, d[1], d[2])); add(f"f{i}a{k}", w, w + d * l * .5); add(f"f{i}b{k}", w + d * l * .5, w + d * l)
        h = V(.5 * s, -.2, -1.35); d = V(0, -1, 0); add("thigh" + k, h, h + d * TH); add("shin" + k, h + d * TH, h + d * (TH + SH_)); add("meta" + k, h + d * (TH + SH_), h + d * (TH + SH_ + ME)); add("foot" + k, h + d * (TH + SH_ + ME), h + d * (TH + SH_ + ME) + V(0, 0, .5))
    return B
B_ = bones(); NM = list(B_); IX = {n: i for i, n in enumerate(NM)}; CHAIN = [f"t{i}" for i in range(TAIL - 1, -1, -1)] + ["hip", "belly", "chest"] + [f"n{i}" for i in range(NECK)] + ["head"]
CZ = np.array([-B_[n][1][2] for n in CHAIN])          # буындардың орны Wyrm өсінде, құйрықтан басқа қарай өседі
#  ---------------------------------------------------------------- денесі
#           орны (Wyrm z), ені, үсті, асты
PROF = np.array([(-8.25, .012, .02, .012), (-7.4, .055, .07, .055), (-5.6, .14, .17, .145), (-3.6, .285, .33, .30), (-2.5, .47, .51, .51), (-1.6, .62, .64, .66), (-.6, .58, .64, .62), (.3, .76, .78, 1.02), (.95, .88, .82, 1.26), (1.55, .82, .78, 1.14), (2.2, .60, .66, .80), (3.0, .465, .54, .58), (4.0, .365, .42, .43), (4.7, .305, .35, .345), (5.3, .285, .30, .30)])
from scipy.interpolate import PchipInterpolator
_pr = PchipInterpolator(PROF[:, 0], PROF[:, 1:])
def trunk(P):
    z = -P[..., 2]; k = _pr(np.clip(z, -8.25, 5.3)); a = k[..., 0]; b = np.where(P[..., 1] > 0, k[..., 1], k[..., 2]); x, y = P[..., 0], P[..., 1]; q = np.hypot(x / a, y / b); d = q * (q - 1) / np.maximum(np.hypot(x / a ** 2, y / b ** 2), 1e-6); d = np.where(q < .02, -np.minimum(a, b), d); o = np.maximum(np.abs(z + 1.475) - 6.775, 0); f = np.where(o > 0, np.hypot(np.maximum(d, 0), o), d); Q = side(P)
    f = smin(f, ell(Q, V(.50, .42, -1.12), (.46, .42, .80), .15), .24); f = smin(f, ell(Q, V(.44, -.50, -1.10), (.46, .64, .80)), .22); return smin(f, ell(Q, V(.42, -.04, 1.28), (.42, .58, .82)), .25)
def limbs(P):
    """Қанатының сүйегі мен аяғы: бұлшық еті түбінде жуан, буыны сүйекті."""
    Q = side(P); g = lambda n, e: B_[n + "R"][e]; f = rcone(Q, g("arm", 1), g("arm", 2), .40, .225); a, e, w = g("arm", 1), g("arm", 2), g("fore", 2); f = smin(f, ell(Q, a * .55 + e * .45 + V(0, .05, .02), (.62, .30, .33)), .16); f = smin(f, rcone(Q, e, w, .215, .150), .08); f = smin(f, ell(Q, e * .72 + w * .28 + V(0, .03, 0), (.74, .210, .25)), .12); f = smin(f, ell(Q, e, (.25, .235, .25)), .07); f = smin(f, ell(Q, w, (.215, .175, .22)), .06)
    for i in range(4): p, m, t = g(f"f{i}a", 1), g(f"f{i}a", 2), g(f"f{i}b", 2); f = smin(f, rcone(Q, p, m, .106, .068), .035); f = smin(f, rcone(Q, m, t, .068, .017), .02); f = smin(f, ell(Q, m, (.088,) * 3), .03)
    f = smin(f, rcone(Q, w, w + V(.10, .02, -.34), .10, .055), .05)
    h, k, n, m = g("thigh", 1), g("thigh", 2), g("shin", 2), g("meta", 2); l = rcone(Q, h, k, .50, .275); l = smin(l, ell(Q, h * .62 + k * .38 + V(.03, 0, -.05), (.40, .70, .58)), .18); l = smin(l, rcone(Q, k, n, .260, .150), .10); l = smin(l, ell(Q, k * .68 + n * .32 + V(0, 0, .08), (.215, .46, .27)), .12); l = smin(l, ell(Q, k + V(0, 0, -.06), (.22, .22, .21)), .07); l = smin(l, rcone(Q, n, m + V(0, .10, 0), .155, .140), .07); l = smin(l, ell(Q, n + V(0, 0, .05), (.165, .18, .19)), .06); l = smin(l, ell(Q, m + V(0, .10, -.06), (.185, .115, .23)), .08)
    for t, r in TOES: d = V(-math.sin(t), 0, -math.cos(t)); c = m + V(0, .10, 0); l = smin(l, rcone(Q, c, c + d * r * .55 + V(0, .02, 0), .10, .080), .05); l = smin(l, rcone(Q, c + d * r * .55 + V(0, .02, 0), c + d * r + V(0, -.03, 0), .078, .062), .04)
    return np.minimum(f, l)
TOES = ((-.5, .52), (0., .62), (.5, .52), (PI, .34))
def body_(P): return smin(trunk(P), limbs(P), .20)
def weights_(v, only=None, pw=4.):
    """Денесі Wyrm._spine_w() сияқты екі көрші буынға бөлінеді, аяқ-қолы ең жақын сүйегіне."""
    z = np.clip(-v[:, 2], CZ[0], None); i = np.clip(np.searchsorted(CZ, z, "right") - 1, 0, len(CZ) - 1); e = np.append(CZ, CZ[-1] + .5); t = np.clip((z - CZ[i]) / (e[i + 1] - CZ[i]), 0, 1); lo = t < .5; j = np.clip(np.where(lo, i - 1, i + 1), 0, len(CZ) - 1); a = np.where(lo, .5 + t, 1.5 - t); ci = np.array([IX[n] for n in CHAIN]); W = np.zeros((len(v), len(NM))); r = np.arange(len(v)); T = np.ones(len(v)) if only else 1 / (np.maximum(trunk(v), 0) + .03) ** pw
    np.add.at(W, (r, ci[i]), T * a); np.add.at(W, (r, ci[j]), T * (1 - a))
    if not only:
        for n, (_, p, q) in B_.items():
            if n[-1] not in "LR" or n in CHAIN: continue
            q = p + V(.10 * (1 if n[-1] == 'R' else -1), .02, -.36) if n[:4] == 'palm' else q; ab = q - p; u = np.clip(((v - p) @ ab) / (ab @ ab), 0, 1); d = np.linalg.norm(v - p - u[:, None] * ab, axis=1); R = dict(thig=.34, shin=.14, meta=.11, foot=.10, armR=.20, armL=.20, fore=.13, palm=.10).get(n[:4], .05); w = 1 / (np.maximum(d - R, 0) + .03) ** pw; W[:, IX[n]] = np.where(v[:, 0] * (1 if n[-1] == "R" else -1) > .02, w, 0)
    o = np.argsort(-W, 1)[:, :4]; q = np.take_along_axis(W, o, 1); q[q < q[:, :1] * .02] = 0; return o, q / q.sum(1, keepdims=True)
def hero_flesh(P, s, th, r):
    """Жас, шымыр: сіңірі білінеді, қатпары аз."""
    return .85 * Q_.common_flesh(P, s, th, r) + Q_.cables(s, th, [(.60, .14, .036, .05), (1.15, .16, .042, .10), (1.75, .15, .036, .10)]) - .012 * Q_.pleats((s + .15 * np.sin(th * 2)) / .24) * ss(1.8, 2.4, th) * ss(.1, .4, s) * ss(4.0, 3.2, s)
#  qabyr.py енді осы денемен жұмыс істейді
Q_.CL = np.array([(0, 0, z) for z in np.linspace(-TOP, 8.25, 29)]); Q_.SEG = np.linalg.norm(np.diff(Q_.CL, axis=0), axis=1); Q_.SS_ = np.concatenate([[0], np.cumsum(Q_.SEG)]); Q_.TAN = np.diff(Q_.CL, axis=0) / Q_.SEG[:, None]
Q_.trunk = trunk; Q_.weights = weights_; Q_.BI = IX; Q_.FLESH["hero"] = hero_flesh; Q_.flesh.__defaults__ = (body_,)
#  ---------------------------------------------------------------- басы (drakes.py өлшемінде мүсінделеді, HS есе үлкейеді)
HS = 1.05; C0, C1 = V(0, 1.55, -4.72), V(0, 0, -TOP); EYE, ER = (.222, 1.668, -5.12), .092
def head_h(P): return S(P).e((0, 1.57, -4.90), (.29, .26, .50), .1).c((0, 1.54, -5.12), (0, 1.41, -6.10), .230, .105, .12, (1, .85)).c((0, 1.665, -5.30), (0, 1.545, -5.95), .072, .044, .09).c((.195, 1.760, -5.48), (.318, 1.835, -4.70), .036, .066, .05).e((.275, 1.47, -4.88), (.10, .15, .30), .08).c((.28, 1.54, -5.26), (.13, 1.45, -5.75), .044, .026, .05).e((.085, 1.51, -6.04), (.062, .056, .10), .05).c((.185, 1.38, -5.10), (.075, 1.35, -6.12), .044, .040, .04).e((0, 1.365, -6.15), (.070, .066, .065), .06).cut((.108, 1.528, -6.11), (.026, .020, .048), .5).mouth()
def jaw_h(P): return S(P).c((.17, 1.29, -4.80), (.068, 1.225, -6.00), .115, .056).c((0, 1.23, -4.9), (0, 1.190, -6.04), .13, .068).e((.250, 1.38, -4.80), (.09, .15, .16), .06).e((0, 1.145, -5.98), (.060, .048, .08), .05).lip()
class Fit:
    """drakes.H күтетін Warp орнына: бас сүйегіндегі нүктені орнына апарады."""
    d = {n: V(HS, HS, HS) if n in ("head", "jaw") else V(1, 1, 1) for n in NM}
    def t(s, n, v): return (v - C0) * HS + C1 if n in ("head", "jaw") else v
    def pts(s, v, b, w): return v
FIT = Fit()
def extras(h, lod):
    r = h.r; g = 9 if lod == 0 else 4; rd = 12 if lod == 0 else 7
    for s_ in (1, -1):
        m = lambda *a: [(s_ * x, y, z) for x, y, z in a]
        h.horn("horn", m((.18, 1.80, -4.70), (.36, 2.03, -4.12), (.58, 2.15, -3.52), (.74, 2.38, -3.08), (.76, 2.70, -2.92)), .125, rad=rd, seg=g, ring=.10); h.horn("horn", m((.27, 1.64, -4.62), (.52, 1.68, -4.16), (.74, 1.63, -3.80), (.86, 1.74, -3.52)), .082, rad=rd - 2, seg=g, ring=.08); h.horn("horn", m((.27, 1.44, -4.62), (.46, 1.38, -4.28), (.60, 1.26, -4.02)), .058, rad=8, seg=5)
        for j in range(6): a = j / 5; h.horn("horn", m((.05 + .19 * a, 1.85 - .04 * a, -4.66), (.08 + .26 * a, 1.97 - .08 * a, -4.44), (.10 + .34 * a, 2.02 + .05 * (j % 2) - .14 * a, -4.18)), .042 - .008 * (j % 2), rad=7, seg=3)
        for j in range(6): z = -5.42 + .115 * j; h.horn("horn", m((.208 + .018 * j, 1.775 + .012 * j, z), (.242 + .022 * j, 1.835 + .016 * j, z + .07), (.254 + .026 * j, 1.865 + .026 * j, z + .15)), .028 + .003 * j, rad=6, seg=3)
        for j in range(7): z = -5.75 + .15 * j; x = .105 + .022 * j; h.horn("horn", m((x, 1.20 + .004 * j, z), (x + .035, 1.125 + .006 * j, z + .07), (x + .050, 1.085 + .010 * j, z + .16)), .028 + .002 * j, bone="jaw", rad=6, seg=3)
        k = "R" if s_ > 0 else "L"; f = B_["foot" + k][1] + V(0, .10, 0)
        for t, q in TOES: d = V(-math.sin(t) * s_, 0, -math.cos(t)); h.add("horn", spike(f + d * (q - .02) + V(0, -.01, 0), d + V(0, -.10, 0), V(0, 0, 1) if abs(d[2]) < .5 else X, .30, .062, V(0, -.10, 0), "foot" + k, 5, 8, .75))
        w = B_["palm" + k][1]; h.add("horn", spike(w + V(s_ * .10, .02, -.32), V(s_ * .15, .05, -1), X, .46, .066, V(0, -.20, 0), "palm" + k, 6, 8, .75)); e = B_["fore" + k][1]; h.add("horn", spike(e + V(0, .06, .12), V(s_ * .1, .45, 1), X, .40, .075, V(0, .06, 0), "fore" + k, 5, 7, .6))
    n = 74 if lod == 0 else 32
    for i in range(n):          # жотаның тікені: Ерен отыратын жерде жоқ
        t = i / (n - 1); s = .10 + 12.8 * t; big = .19 + .20 * math.exp(-((s - 1.5) / 1.2) ** 2) + .20 * math.exp(-((s - 6.6) / 2.0) ** 2)
        if 2.75 < s < 4.45: continue
        for q in (0, 1, -1):
            if q and (lod or s > 10.5): continue
            z = big * (1 - .50 * t) * (1.18 if i % 2 else .80) * (.5 if q else 1.) * r.uniform(.9, 1.1); p, b, d = skin_at(s + (.08 if q else 0), .26 * abs(q), q); h.add("horn", spike(p - d * .05, d + V(q * .25, 0, .95), X, z + .06, .042 + z * .20, V(0, -.03, .16) * z * 2, b, 4 if lod == 0 else 2, 7 if lod == 0 else 5, .30))
    a, b, c, e, u, d = V(0, 0, 7.75), V(-.24, 0, 8.22), V(.24, 0, 8.22), V(0, .02, 9.05), V(0, .065, 8.25), V(0, -.065, 8.25); P = []; N_ = []          # құйрық ұшының жебесі
    for x, y in ((a, b), (b, e), (e, c), (c, a)):
        for w in (u, d): n_ = np.cross(y - x, w - x); n_ /= np.linalg.norm(n_); n_ = n_ if n_[1] * w[1] > 0 else -n_; P += [x, y, w]; N_ += [n_] * 3
    I = np.arange(len(P)).reshape(-1, 3); P = np.array(P); f = np.cross(P[I[:, 1]] - P[I[:, 0]], P[I[:, 2]] - P[I[:, 0]]); I = np.where(((f * np.array(N_)[::3]).sum(1) > 0)[:, None], I, I[:, ::-1]); h.add("horn", (P, np.array(N_), I, "t12", np.clip((P[:, 2] - 7.7) / 1.4, 0, 1)))
    teeth(h, np.linspace(-6.08, -5.18, 14), lambda z: .086 + .100 * (z + 6.08), .080, .017, big=(1, 3))
def skin_at(s, th, sx):
    p = Q_.cast(Q_.flesh("hero", trunk), np.array([s]), np.array([th]), np.array([sx or 1.]))[0]; b, w = weights_(p, True); o = p[0] - V(0, 0, p[0][2]); return p[0], NM[b[0, 0]], o / np.linalg.norm(o)
CFG = dict(cfg(34, 24, .30, scales_of(EYE, (.031, .056), -5.98), step=.78, ln=1.78, back=.40, belly=((.20, 8.6, ((0, 2.5, 4.4, 6.5, 8.6), (.80, .85, .85, .75, .60)), .145),)), to=12.8)
def skin(lod):
    fl = Q_.flesh("hero"); fh, ff = lidded(head_h, EYE, ER, (.046, .050), .22), face_of(EYE, -5.42, -5.96, 1.36, .75, .10, .7, .6); G0 = np.random.default_rng(1); A_, H_ = G0.uniform((-1.5, -3.4, -5.6), (1.5, 1.2, 8.2), (30000, 3)), G0.uniform((-.5, .95, -6.4), (.5, 2.1, -4.3), (30000, 3)); W_ = G0.uniform((1.4, 0, -2.6), (8.6, .8, 4.), (30000, 3)); fp = b"".join(np.round(q, 4).astype("f4").tobytes() for q in (fl(A_), fl(W_), fh(H_), jaw_h(H_), ff(H_)))
    key = pathlib.Path(f"/tmp/qabyr/hero_{hashlib.md5(fp + bytes([lod, 1])).hexdigest()[:10]}.npz"); key.parent.mkdir(exist_ok=True); G = []; O = []
    if key.exists(): z = np.load(key); G = [(z[f"v{i}"], z[f"t{i}"], str(z["k"][i])) for i in range(len(z["k"]))]
    else:
        q, st = (1, .030) if lod == 0 else (9, .075)
        for lo, hi, s_, n in (((-1.48, -3.60, -5.45), (1.48, 1.36, 8.4), st, 62000), ((1.30, -.3, -2.9), (9.5, 1.05, 4.9), st * 1.2, 15000), ((-9.5, -.3, -2.9), (-1.30, 1.05, 4.9), st * 1.2, 15000)): v, t = surf(fl, lo, hi, s_); v, t = thin(v, t, n // q); G.append((v, t, "body")); say("  дене", len(t))
        for f, k, n in ((lambda P: fh(P) - ff(P), "head", 30000), (lambda P: jaw_h(P) - ff(P), "jaw", 12000)): v, t = surf(f, (-.62, .85, -6.45), (.62, 2.3, -4.15), .0125 if lod == 0 else .036); v, t = thin(v, t, n // (10 if lod else 1)); G.append((v, t, k)); say("  бас", len(t))
        np.savez(key, k=np.array([g[2] for g in G]), **{f"v{i}": g[0] for i, g in enumerate(G)}, **{f"t{i}": g[1] for i, g in enumerate(G)})
    DR = np.array([(B_[x][2] - B_[x][1]) / np.linalg.norm(B_[x][2] - B_[x][1]) for x in NM]); leg = [i for i, x in enumerate(NM) if x[:-1] in ("thigh", "shin", "meta", "foot")]; scl = [i for i, x in enumerate(NM) if x[:-1] in ("thigh", "shin", "meta", "arm", "fore")]; wn = [i for i, x in enumerate(NM) if x[:-1] in ("arm", "fore")]
    for v, t, k in G:
        v = v.astype("f8"); fn = fl if k == "body" else (lambda P, F=(fh if k == "head" else jaw_h): F(P) - ff(P)); n = grad(fn, v, .012); f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); t = np.where(((f * n[t[:, 0]]).sum(1) > 0)[:, None], t, t[:, ::-1])
        if k == "body": b, w = weights_(v); be = ss(.15, -.75, n[:, 1]) * ss(1.2, .4, np.abs(v[:, 0])) * ss(-1.3, -1.0, v[:, 1]); cv = Q_.cavity("hero", v); lb = np.isin(b[:, 0], leg) * 1.
        else: b = np.tile([IX[k], 0, 0, 0], (len(v), 1)); w = np.tile([1., 0, 0, 0], (len(v), 1)); be = ss(.15, -.75, n[:, 1]); cv = np.clip(.62 + ff(v) / .030, .30, 1); lb = np.zeros(len(v))
        L = [(v, n, np.stack([cv, lb], 1), be, t, b, w)]
        if lod == 0 and k == "body":
            bn = b[:, 0]; m = np.isin(bn, scl) & (trunk(v) > .015) & np.where(np.isin(bn, wn), n[:, 1] > -.15, True); s0 = np.array([{"thigh": .098, "shin": .074, "meta": .060, "arm": .088, "fore": .074}.get(x[:-1], .1) for x in NM])[bn]; L.append(Q_.scatter(v, n, m, s0, DR[bn], b, w, lift=.25))
        elif lod == 0: want, gap = CFG["face"](v, n, k); L.append(Q_.scatter(v, n, want, gap, np.tile(V(0, 0, 1.), (len(v), 1)), b, w, lift=.22, be=be))
        O += L if k == "body" else [(FIT.t("head", q[0]),) + q[1:] for q in L]
    if lod == 0: O.append(Q_.rows("hero", CFG)); O += [Q_.scutes("hero", *q) for q in CFG["belly"]]
    o = 0; T = []
    for q in O: T.append(q[4] + o); o += len(q[0])
    P, N_, U = (np.vstack([q[j] for q in O]) for j in range(3)); T = np.vstack(T)[:, ::-1]; nn = tangent_free(P, T[:, ::-1]); nn = np.where(((nn * N_).sum(1) < 0)[:, None], -nn, nn); g = np.linalg.norm(nn, axis=1) < .5; nn[g] = N_[g]; C = np.concatenate([nn * .5 + .5, np.concatenate([q[3] for q in O])[:, None]], 1); say("тері", len(T)); return ("skin", P, nn, U, C, T, np.vstack([q[5] for q in O]).astype("i4"), np.vstack([q[6] for q in O]).astype("f4"))
def make(lod):
    h = H(FIT, 21, "hero"); rig = type("R", (), dict(i=IX))(); extras(h, lod); o = [skin(lod)] + [join(rig, m, L) for m, L in h.S.items()]
    p, n, u, c, i, b, wt = load("wyrm_0")["eye"]; s = np.sign(p[:, :1]); p = n * ER + np.concatenate([s * EYE[0], s * 0 + EYE[1], s * 0 + EYE[2]], 1); o.append(("eye", FIT.t("head", p), n, u, c, i, np.tile([IX["head"], 0, 0, 0], (len(p), 1)), np.tile([1., 0, 0, 0], (len(p), 1)))); return o
if __name__ == "__main__":
    pk = Pack(True)
    for lod in (0, 1): o = make(lod); say(lod, [(q[0], len(q[5])) for q in o]); pk.add(f"hero_{lod}", o, bones=NM)
    pk.save("bizdin")
