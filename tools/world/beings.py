"""Ерен және Тылсымның жаратылыстары: грифон, пырақ, алып құс. Бәрі айдаһар сияқты тегіс пішіндерден құралады, сүйегі бар."""
from common import *
from wyrm import V, smin, rcone, ell, surf, grad, thin, spike
from meshio import Pack, tangent_free
def tube_uv(P): return np.stack([np.arctan2(P[:, 0], P[:, 2]) / np.pi, P[:, 1]], 1)
class Rig:
    def __init__(s, bones): s.b = bones; s.names = list(bones); s.i = {n: k for k, n in enumerate(s.names)}
    def w(s, v, soft={}, pw=5., only=None, ban=None):
        D = np.full((len(v), len(s.names)), 1e6)
        for n, (_, a, b) in s.b.items():
            if only and n not in only: continue
            ab = b - a; t = np.clip(((v - a) @ ab) / (ab @ ab), 0, 1); D[:, s.i[n]] = np.maximum(np.linalg.norm(v - a - t[:, None] * ab, axis=1) - soft.get(n, soft.get(n[:-1], .03)), .004)
            if n[-1] in "LR": D[(v[:, 0] * (1 if n[-1] == "L" else -1)) < -.01, s.i[n]] = 1e6
            if ban and ban(n) is not None: D[ban(n)(v), s.i[n]] = 1e6
        w = 1 / D ** pw; o = np.argsort(-w, 1)[:, :4]; q = np.take_along_axis(w, o, 1); q[q < q[:, :1] * .03] = 0; return o, q / q.sum(1, keepdims=True)
    def meta(s): return [dict(n=n, p=q[0], a=q[1].round(4).tolist(), b=q[2].round(4).tolist()) for n, q in s.b.items()]
def lump(rig, mat, fn, lo, hi, st, n, soft={}, only=None, ban=None, col=None, scale=1.):
    v, t = surf(fn, lo, hi, st); v, t = thin(v, t, n); nn = grad(fn, v, st * .4); f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); t = np.where(((f * nn[t[:, 0]]).sum(1) > 0)[:, None], t, t[:, ::-1]); b, w = rig.w(v, soft, only=only, ban=ban); c = np.concatenate([nn * .5 + .5, np.ones((len(v), 1))], 1)
    if col is not None: c[:, 3] = col(v, nn)
    return (mat, v, nn, tube_uv(v), c, t[:, ::-1], b, w)
def join(rig, mat, S):
    P, N_, I, B, C, o = [], [], [], [], [], 0
    for q in S: P.append(q[0]); N_.append(q[1]); I.append(q[2] + o); B += [rig.i[q[3]]] * len(q[0]); C.append(q[4]); o += len(q[0])
    c = np.concatenate(C); B = np.array(B); return (mat, np.vstack(P), np.vstack(N_), np.stack([c, c], 1), np.stack([c, c, c, c * 0 + 1], 1), np.vstack(I)[:, ::-1], np.stack([B, B * 0, B * 0, B * 0], 1), np.tile([1, 0, 0, 0], (len(B), 1)))
def feathers(rig, mat, L):
    """Қауырсындар: (түбі, ұшы, ені, қай жаққа қарайды, түбінің сүйегі, ұшының сүйегі, иілуі)"""
    P, U, C, I, B, W_ = [], [], [], [], [], []; r = np.random.default_rng(4)
    for a, b, wd, nrm, b0, b1, bend, tone in L:
        d = b - a; l = np.linalg.norm(d); d /= l; s = np.cross(d, nrm); s /= np.linalg.norm(s); n = np.cross(s, d); o = len(P)
        for i in range(6):
            t = i / 5; c = a + d * l * t + n * (-bend * l * t * t); w = wd * (.55 + .9 * math.sin(math.pi * min(t * .62 + .22, 1)) if t < .98 else .35) * .72
            for e in (-1, 1): P.append(c + s * w * e * .5 + n * (.02 * wd)); U.append((e * .5 + .5, t)); C.append((t, tone, r.random(), 1)); q = max(0., min(1., (t - .1) * 1.6)) if b0 != b1 else 0; B.append([rig.i[b0], rig.i[b1], 0, 0]); W_.append([1 - q * .0, q * .0, 0, 0])
        for i in range(5): k = o + i * 2; I += [(k, k + 1, k + 2), (k + 1, k + 3, k + 2)]
    P = np.array(P); I = np.array(I); n = tangent_free(P, I); n = np.where(n[:, 1:2] < 0, -n, n); return (mat, P, n, np.array(U), np.array(C), I, np.array(B), np.array(W_))
def wingfold(s, body, edge, low, S=1.):
    """Жиналған қанат: денені бойлай жатқан қатар-қатар қауырсын. body: дененің SDF-і (қанатсыз), edge: алдыңғы жиегі (z, y) төменнен жоғары, low: ең ұзын қауырсындардың түбі (z, y)."""
    r = np.random.default_rng(5); xs = np.linspace(0, .75, 151); E = np.array(edge, float); l = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(E, axis=0).T))]); l /= l[-1]; out = []
    def X(y, z): i = np.nonzero(body(np.stack([xs, xs * 0 + y, xs * 0 + z], -1)) < 0)[0]; return xs[i[-1]] if len(i) else 0.
    def put(z, y, sl, L, w, off, tn, i):
        m = 8 if L < .8 else 13; q = np.linspace(0, 1, m); c = L / math.hypot(1, sl); Z = z + c * q; Y = y + c * sl * q - .035 * L * q * q; x = np.maximum([X(b, a) for a, b in zip(Z, Y)], .16 * S); x = np.max([np.r_[x[1:], x[-1]], x, np.r_[x[0], x[:-1]]], 0)          # сан қанаттан шығып тұрмасын
        for _ in range(3): x[1:-1] = (x[:-2] + 2 * x[1:-1] + x[2:]) / 4
        out.append((np.stack([s * (x + S * (off * ss(0, .20, q) + .010 * q + .004 * (i % 2))), Y, Z], 1), w, tn + r.uniform(-.05, .05)))
    for i in range(9): put(low[0] + .045 * S * i, low[1] + .030 * S * i, .02 - .014 * i, (1.50 - .055 * i) * S, .150 * S, .028, .14 + .08 * (i % 2), i)
    for n, o, L0, L1, w, off, tn in ((13, .40, .92, .60, .152, .046, .30), (16, .24, .50, .42, .122, .064, .46), (18, .12, .34, .30, .102, .080, .58), (20, .03, .25, .22, .086, .092, .68), (22, -.05, .17, .16, .072, .100, .78)):
        for i in range(n): t = i / (n - 1); sl = -.02 - .32 * t; c = V(1, sl) / math.hypot(1, sl); put(np.interp(t, l, E[:, 0]) + c[0] * o * S, np.interp(t, l, E[:, 1]) + c[1] * o * S, sl, (L0 * (1 - t) + L1 * t) * S * r.uniform(.94, 1.06), w * S, off, tn, i)
    for n, o, L0, w, off in ((30, -.085, .13, .062, .072), (34, -.125, .10, .052, .040)):          # жиектегі ұсақ мамық: қанаттың алдыңғы шеті тік кесілген болып көрінбейді
        for i in range(n): t = (i + r.uniform(-.3, .3)) / (n - 1); a, b = np.interp(t, l, E[:, 0]), np.interp(t, l, E[:, 1]); j = (np.interp(t + .03, l, E[:, 0]) - np.interp(t - .03, l, E[:, 0]), np.interp(t + .03, l, E[:, 1]) - np.interp(t - .03, l, E[:, 1])); h = math.hypot(*j) + 1e-6; sl = np.clip(-j[0] / max(j[1], 1e-3), -1.1, .8) * .8 + r.uniform(-.18, .18); put(a - abs(j[1]) / h * -o * S, b + j[0] / h * -o * S * .6, sl, L0 * S * r.uniform(.85, 1.2), w * S, off, .82, i)
    return out
def fluff(rig, mat, base, want, flow, size, tone, gap=.44, lift=.020, seed=3):
    """Денені жапқан ұсақ қауырсын. base: lump беті; want(v): қай жерге; size(v): ұзындығы; tone(v): реңкі. Терімен бірге қозғалады."""
    from scipy.spatial import cKDTree
    v, nn, bi, bw = base[1], base[2], base[6], base[7]; r = np.random.default_rng(seed); T = cKDTree(v); hid = np.zeros(len(v), bool); flow = np.array(flow, float); P, N_, U, C, I, B, W_ = [], [], [], [], [], [], []
    for k in r.permutation(np.nonzero(want(v))[0]):
        if hid[k]: continue
        L = size(v[k]) * r.uniform(.85, 1.15); hid[T.query_ball_point(v[k], L * gap)] = True; f = flow + r.normal(0, .10, 3); o = len(P); h = r.random(); tn = tone(v[k]) + r.uniform(-.12, .12); p = v[k].copy()
        for i, t in enumerate((0, .36, .72, 1.)):
            j = T.query(p)[1]; n = nn[j]; d = f - n * (f @ n); d /= np.linalg.norm(d) + 1e-6; s_ = np.cross(d, n); q = p + n * ((v[j] - p) @ n + lift * (L / .15) * (.15 + t)); w = L * .62 * (.70, 1., .92, .45)[i]
            for e in (-1, 1): P.append(q + s_ * w * e * .5 - n * (.006 if i else .012)); N_.append(n); U.append((e * .5 + .5, t)); C.append((t, tn, h, 1)); B.append(bi[j]); W_.append(bw[j])
            p = p + d * L * .34
        I += [q for i in range(3) for q in ((o + i * 2, o + i * 2 + 1, o + i * 2 + 2), (o + i * 2 + 1, o + i * 2 + 3, o + i * 2 + 2))]
    return (mat, np.array(P), np.array(N_), np.array(U), np.array(C), np.array(I), np.array(B), np.array(W_))
def plumage(rig, mat, L, bone="chest", tilt=.11):
    """Дайын жолмен жатқан қауырсындар: (нүктелер, ені, реңкі). Көршісінің үстіне сәл көтеріле жабылады."""
    P, N_, U, C, I = [], [], [], [], []; r = np.random.default_rng(6)
    for Q, wd, tone in L:
        d = np.gradient(Q, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); o = len(P); m = len(Q); h = r.random()
        for i in range(m):
            t = i / (m - 1); n = V(np.sign(Q[0, 0]), .22, 0); s_ = np.cross(d[i], n); s_ /= np.linalg.norm(s_); n = np.cross(s_, d[i]); s_ = s_ * math.cos(tilt) + n * math.sin(tilt); n = np.cross(s_, d[i]); w = wd * (.62 + .62 * math.sin(math.pi * min(t * .62 + .22, 1)) if t < .98 else .35) * .74
            for e in (-1, 1): P.append(Q[i] + s_ * w * e * .5); N_.append(n); U.append((e * .5 + .5, t)); C.append((t, tone, h, 1))
        for i in range(m - 1): k = o + i * 2; I += [(k, k + 1, k + 2), (k + 1, k + 3, k + 2)]
    n = len(P); return (mat, np.array(P), np.array(N_), np.array(U), np.array(C), np.array(I), np.tile([rig.i[bone], 0, 0, 0], (n, 1)), np.tile([1., 0, 0, 0], (n, 1)))
def birdwing(s, k, sh, el, wr, tip, z, S, fine=False):
    """Құс қанаты: алғашқы, екінші қатар және жабын қауырсындар."""
    L = []; m = V(0, 1, 0); back = V(0, 0, 1)
    for i in range(10): t = i / 9; a = wr * (1 - t * .9) + tip * (t * .9); ang = math.radians(8 + 74 * (1 - t) ** 1.15); d = V(s * math.cos(ang), 0, math.sin(ang)); L.append((a, a + d * S * (1.30 - .38 * abs(t - .55)), S * .20, m, f"hand{k}", f"hand{k}", .05, .15 + .1 * (i % 2)))
    for i in range(13): t = i / 12; a = el * (1 - t) + wr * t; d = back * 1. + V(s * (.05 + .30 * t), 0, 0); d /= np.linalg.norm(d); L.append((a, a + d * S * (.86 + .16 * t), S * .19, m, f"fore{k}", f"fore{k}", .06, .30 + .08 * (i % 2)))
    for i in range(7): t = i / 6; a = sh * (1 - t) + el * t; L.append((a, a + (back + V(-s * .10 * (1 - t), 0, 0)) * S * (.78 + .06 * t), S * .21, m, f"arm{k}", f"arm{k}", .06, .38))
    for row, (off, ln, tn) in enumerate(((.0, .52, .50), (-.01, .36, .66), (-.03, .22, .80)) if fine else ((.0, .50, .55), (-.02, .30, .72))):
        for i in range(M_ := 26 if fine else 16): t = i / (M_ - 1); seg = (sh, el, f"arm{k}", 0., .36) if t < .36 else (el, wr, f"fore{k}", .36, .72) if t < .72 else (wr, tip, f"hand{k}", .72, 1.0); q = (t - seg[3]) / (seg[4] - seg[3]); a = seg[0] * (1 - q) + seg[1] * q + V(0, .022 * S * (row + 1), off * S); d = back + V(s * (.1 + 1.1 * max(0, t - .7) * 2), 0, 0); d /= np.linalg.norm(d); L.append((a, a + d * S * ln * (1 - .25 * t), S * (.125 - .012 * row if fine else .17), m, seg[2], seg[2], .05, tn))
    return L
#  ------------------------------------------------ Ерен
def eren(pk, who="eren"):
    q_ = who == "qyrau"
    m = lambda s, x, y, z: V(s * x, y, z); B = {"hips": (None, V(0, .96, 0), V(0, 1.10, 0)), "spine": ("hips", V(0, 1.10, 0), V(0, 1.28, .01)), "chest": ("spine", V(0, 1.28, .01), V(0, 1.48, .01)), "neck": ("chest", V(0, 1.48, .01), V(0, 1.58, -.01)), "head": ("neck", V(0, 1.58, -.01), V(0, 1.80, -.01))}
    for s, k in ((1, "L"), (-1, "R")): B |= {f"thigh{k}": ("hips", m(s, .10, .94, 0), m(s, .11, .52, -.015)), f"shin{k}": (f"thigh{k}", m(s, .11, .52, -.015), m(s, .11, .10, .02)), f"foot{k}": (f"shin{k}", m(s, .11, .10, .02), m(s, .125, .035, -.15)), f"arm{k}": ("chest", m(s, .185, 1.43, .01), m(s, .30, 1.17, .025)), f"fore{k}": (f"arm{k}", m(s, .30, 1.17, .025), m(s, .365, .93, -.03)), f"hand{k}": (f"fore{k}", m(s, .365, .93, -.03), m(s, .385, .82, -.05))}
    R_ = Rig(B); soft = dict(hips=.08, spine=.09, chest=.09, thigh=.05, shin=.03, arm=.03); side = lambda P: np.stack([np.abs(P[..., 0]), P[..., 1], P[..., 2]], -1); arms = lambda n: (lambda v: np.abs(v[:, 0]) < .15) if n[:-1] == "arm" else (lambda v: v[:, 1] > .97) if n[:-1] == "thigh" else None
    def cloth(P):
        Q = side(P); f = ell(Q, V(0, 1.30, .01), (.185, .24, .125)); f = smin(f, ell(Q, V(0, 1.07, .0), (.155, .20, .115)), .08); f = smin(f, ell(Q, V(.13, 1.42, .01), (.10, .075, .085)), .05); f = smin(f, rcone(Q, V(.185, 1.42, .01), V(.30, 1.17, .025), .068, .052), .04); f = smin(f, rcone(Q, V(.30, 1.17, .025), V(.355, .965, -.022), .056, .046), .02); y = P[..., 1]; r = .155 + .13 * np.clip(.98 - y, 0, .4); an = np.arctan2(P[..., 0], P[..., 2]); d = np.hypot(P[..., 0] * .92, P[..., 2] * 1.25) - r - .010 * np.sin(an * 9 + y * 7) * np.clip((1.0 - y) * 4, 0, 1); sk = np.maximum(np.maximum(d, y - 1.02), .66 + .02 * np.sin(an * 5) - y); f = smin(f, np.maximum(sk, -(d + .035) - np.clip(y - .92, 0, 1) * 9), .03); f = smin(f, rcone(Q, V(.10, .90, 0), V(.11, .50, -.015), .088, .062), .03); return smin(f, rcone(Q, V(.11, .50, -.015), V(.11, .30, .01), .062, .056), .02)
    def leather(P):
        Q = side(P); f = rcone(Q, V(.11, .46, -.01), V(.11, .10, .02), .073, .052); f = smin(f, rcone(Q, V(.11, .075, .035), V(.125, .048, -.13), .052, .044, (1.05, .8)), .03); f = np.minimum(f, rcone(Q, V(.11, .455, -.01), V(.11, .425, -.008), .080, .080)); f = np.minimum(f, rcone(Q, V(.333, 1.05, .0), V(.365, .93, -.03), .054, .040)); f = smin(f, ell(Q, V(.375, .875, -.042), (.030, .058, .042)), .02); f = smin(f, rcone(Q, V(.36, .90, -.06), V(.352, .845, -.088), .016, .012), .01)
        y = P[..., 1]; an = np.arctan2(P[..., 0], P[..., 2]); belt = np.maximum(np.abs(np.hypot(P[..., 0] * .92, P[..., 2] * 1.25) - .166) - .012, np.abs(y - 1.035) - .030); f = np.minimum(f, belt); f = np.minimum(f, np.maximum(np.maximum(np.abs(P[..., 0]) - .032, np.abs(y - 1.035) - .036), np.abs(P[..., 2] + .142) - .012)); f = np.minimum(f, ell(P, V(-.16, .97, -.03), (.055, .065, .045))); return np.minimum(f, rcone(P, V(-.06, 1.02, .20), V(.16, 1.50, .19), .052, .060))
    def face(P):
        Q = side(P); f = ell(Q, V(0, 1.685, .005), (.078, .105, .098)); f = smin(f, ell(Q, V(0, 1.625, -.045), (.055, .055, .050)), .04); f = smin(f, rcone(Q, V(0, 1.695, -.095), V(0, 1.652, -.118), .010, .016), .018); f = smin(f, ell(Q, V(.032, 1.712, -.082), (.026, .009, .018)), .015); f = np.maximum(f, -ell(Q, V(.032, 1.692, -.100), (.018, .011, .014))) ; f = smin(f, ell(Q, V(.045, 1.655, -.062), (.022, .025, .030)), .02); f = smin(f, ell(Q, V(.079, 1.68, .012), (.010, .030, .018)), .008); return smin(f, rcone(Q, V(0, 1.47, .015), V(0, 1.60, .005), .058, .052), .03)
    def hair(P):
        Q = side(P)
        if q_: u = .004 * np.sin(P[..., 0] * 190) + .003 * np.sin(P[..., 1] * 60); f = np.maximum(ell(Q, V(0, 1.705, .012), (.092, .112, .110)), -(P[..., 2] + .058) + np.clip(P[..., 1] - 1.735, -.3, 0) * -1.0); f = smin(f, rcone(Q, V(.070, 1.72, -.055), V(.082, 1.56, -.030), .020, .010), .02); return smin(f, ell(Q, V(0, 1.665, .085), (.055, .070, .045)), .03) + u
        w = .006 * np.sin(P[..., 0] * 160 + P[..., 1] * 30) * np.cos(P[..., 2] * 120); f = ell(Q, V(0, 1.612, -.066), (.058, .060, .042)); f = smin(f, ell(Q, V(0, 1.555, -.080), (.034, .055, .026)), .03); f = smin(f, rcone(Q, V(.012, 1.640, -.112), V(.045, 1.622, -.092), .010, .008), .01); f = smin(f, ell(Q, V(.062, 1.64, -.03), (.022, .045, .035)), .02); h = np.maximum(ell(Q, V(0, 1.70, .018), (.088, .112, .106)), -(P[..., 2] + .052) + np.clip(P[..., 1] - 1.70, -.2, 0) * .8 * -1); return np.minimum(f, h) + w
    S = [lump(R_, "cloth", cloth, (-.46, .28, -.30), (.46, 1.54, .32), .0125, 11000, soft, ban=arms), lump(R_, "leather", leather, (-.46, -.02, -.24), (.46, 1.60, .30), .0115, 9000, soft, ban=arms), lump(R_, "face", face, (-.12, 1.42, -.16), (.12, 1.82, .13), .0068, 5000, soft, ["head", "neck", "chest"]), lump(R_, "hair", hair, (-.12, 1.46, -.17), (.12, 1.84, .14), .0072, 3600, soft, ["head"])]
    if q_:                                  # тізеге дейін түсетін бір бұрым
        def braid(P):
            f = np.full(P.shape[:-1], 9.)
            for i in range(17): y = 1.62 - i * .062; z = .125 + .055 * math.sin(min(i / 5, 1) * 1.57) + .012 * i / 16; x = .016 * (1 if i % 2 else -1); f = smin(f, ell(P, V(x, y, z), (.034 - .0009 * i, .044, .030 - .0008 * i)), .012)
            return smin(f, rcone(P, V(0, .60, .20), V(0, .50, .205), .020, .004), .02)
        S.append(lump(R_, "hair", braid, (-.08, .46, .04), (.08, 1.70, .26), .0075, 3000, soft, ["head", "chest", "spine", "hips"]))
    P, U, C, I, W_ = [], [], [], [], []; nu, nv = 40, 26                          # шапан мен капюшон
    for i in range(nu + 1):
        a = (i / nu * 2 - 1) * math.radians(118)
        for j in range(nv + 1): t = j / nv; y = 1.505 - (.62 if q_ else 1.20) * t; fo = math.sin(a * 11 + .6) * .5 + math.sin(a * 19 + 1.3) * .3; rx = .115 + .135 * ss(0, .13, t) + .10 * t + fo * .035 * ss(.10, .7, t); rz = .085 + .085 * ss(0, .16, t) + .17 * t + fo * .04 * ss(.10, .7, t); P.append(V(math.sin(a) * rx, y - .035 * ss(0, .12, t) * abs(math.sin(a)) ** 2, .012 + math.cos(a) * rz)); U.append((i / nu * 3, t * 2.4)); C.append((t, .5 + .5 * fo, 0, 1)); W_.append("chest")
    for i in range(nu):
        for j in range(nv): k = i * (nv + 1) + j; I += [(k, k + nv + 1, k + 1), (k + 1, k + nv + 1, k + nv + 2)]
    o = len(P); nu, nv = 30, 18
    if q_: nu = -1
    for i in range(nu + 1):
        a = (i / nu * 2 - 1) * math.radians(152)
        for j in range(nv + 1): t = j / nv; ph = t * math.radians(166) - math.radians(6); r = .150 + .012 * math.sin(a * 3); pt = V(math.sin(a) * math.sin(ph) * r * (.90 + .10 * t), 1.690 + math.cos(ph) * r * 1.18 - .035 * t * t, .036 + math.cos(a) * math.sin(ph) * r * 1.08 + .028 * math.cos(ph) * (math.cos(ph) > 0)); fr = ss(120, 152, abs(math.degrees(a))); pt += V(0, -.012, -.030) * fr * math.sin(ph); P.append(pt); U.append((i / nu * 2 + 5, t)); C.append((0, .5, 1, 1)); W_.append("head" if t < .72 else "chest")
    for i in range(nu):
        for j in range(nv): k = o + i * (nv + 1) + j; I += [(k, k + nv + 1, k + 1), (k + 1, k + nv + 1, k + nv + 2)]
    P, I = np.array(P), np.array(I); n = tangent_free(P, I); c = V(0, 1.2, .0); n = np.where(((n * (P - np.array([0, 0, .0]) * 0 - np.stack([np.zeros(len(P)), P[:, 1], np.full(len(P), .01)], 1))).sum(1) < 0)[:, None], -n, n); b = np.array([R_.i[q] for q in W_]); S.append(("cape", P, n, np.array(U), np.array(C), I, np.stack([b, b * 0, b * 0, b * 0], 1), np.tile([1, 0, 0, 0], (len(b), 1))))
    pk.add(who, S, bones=R_.meta()); say(who, [len(q[5]) for q in S])
#  ------------------------------------------------ грифон, пырақ, құс
def bones4(s): return {}
def griffin(pk):
    m = lambda s, x, y, z: V(s * x, y, z); B = {"hips": (None, V(0, 1.45, .95), V(0, 1.48, .25)), "chest": ("hips", V(0, 1.48, .25), V(0, 1.55, -.65)), "neck": ("chest", V(0, 1.55, -.65), V(0, 2.05, -1.10)), "head": ("neck", V(0, 2.05, -1.10), V(0, 2.12, -1.62)), "tail0": ("hips", V(0, 1.45, 1.05), V(0, 1.25, 1.75)), "tail1": ("tail0", V(0, 1.25, 1.75), V(0, 1.15, 2.7))}
    for s, k in ((1, "L"), (-1, "R")): B |= {f"thigh{k}": ("hips", m(s, .26, 1.35, .85), m(s, .30, .80, .65)), f"shin{k}": (f"thigh{k}", m(s, .30, .80, .65), m(s, .29, .38, 1.02)), f"paw{k}": (f"shin{k}", m(s, .29, .38, 1.02), m(s, .29, .06, .78)), f"fleg{k}": ("chest", m(s, .26, 1.28, -.55), m(s, .28, .72, -.42)), f"claw{k}": (f"fleg{k}", m(s, .28, .72, -.42), m(s, .28, .06, -.62)), f"arm{k}": ("chest", m(s, .28, 1.78, -.45), m(s, 1.15, 2.00, -.15)), f"fore{k}": (f"arm{k}", m(s, 1.15, 2.00, -.15), m(s, 2.10, 2.08, -.62)), f"hand{k}": (f"fore{k}", m(s, 2.10, 2.08, -.62), m(s, 3.05, 2.04, -.50))}
    R_ = Rig(B); sd = lambda P: np.stack([np.abs(P[..., 0]), P[..., 1], P[..., 2]], -1)
    def fn(P, wings=True):
        Q = sd(P); f = ell(Q, V(0, 1.42, -.40), (.36, .44, .62)); f = smin(f, ell(Q, V(0, 1.42, .45), (.30, .34, .72)), .18); f = smin(f, ell(Q, V(0, 1.40, .95), (.30, .36, .42)), .15); f = smin(f, rcone(Q, V(0, 1.58, -.62), V(0, 2.05, -1.10), .32, .19), .15); f = smin(f, ell(Q, V(0, 2.10, -1.20), (.165, .165, .22)), .10); f = smin(f, ell(Q, V(.10, 2.14, -1.32), (.05, .03, .09)), .04); a = V(.26, 1.32, .90); f = smin(f, ell(Q, V(.28, 1.10, .82), (.17, .36, .27)), .10); f = smin(f, rcone(Q, V(.30, .85, .68), V(.29, .38, 1.02), .115, .062), .06); f = smin(f, rcone(Q, V(.29, .38, 1.02), V(.29, .09, .84), .062, .066), .03); f = smin(f, ell(Q, V(.29, .07, .74), (.085, .065, .14)), .04); f = smin(f, ell(Q, V(.27, 1.15, -.50), (.15, .32, .22)), .10); f = smin(f, rcone(Q, V(.28, .88, -.42), V(.28, .12, -.56), .092, .046), .06)
        for dx, dz in ((-.09, -.17), (0, -.22), (.09, -.17), (0, .13)): f = smin(f, rcone(Q, V(.28, .10, -.56), V(.28 + dx, .035, -.56 + dz), .042, .026), .02)
        f = smin(f, rcone(Q, V(0, 1.42, 1.15), V(0, 1.22, 1.80), .07, .038), .06); f = smin(f, rcone(Q, V(0, 1.22, 1.80), V(0, 1.13, 2.62), .038, .028), .02); f = smin(f, ell(Q, V(0, 1.12, 2.78), (.075, .075, .20)), .05)
        if not wings: return f
        s, e, w, t = V(.24, 1.76, -.42), V(1.15, 2.0, -.15), V(2.10, 2.08, -.62), V(3.05, 2.04, -.50); f = smin(f, rcone(Q, s, e, .15, .075), .10); f = smin(f, rcone(Q, e, w, .075, .055), .03); return smin(f, rcone(Q, w, t, .052, .018), .02)
    beak = lambda P: smin(rcone(sd(P), V(0, 2.10, -1.36), V(0, 2.04, -1.60), .095, .035, (.72, 1.1)), rcone(sd(P), V(0, 2.04, -1.60), V(0, 1.95, -1.62), .034, .012), .03); col = lambda v, n: ss(-.05, .35, v[:, 2] - .1 + .25 * np.sin(v[:, 1] * 9) * .3); S = [lump(R_, "hide", fn, (-3.2, -.05, -1.6), (3.2, 2.35, 3.05), .036, 15000, dict(hips=.2, chest=.25, neck=.12, thigh=.08), ban=lambda n: (lambda v: np.abs(v[:, 0]) < .22) if n[:-1] == "arm" else None, col=col), lump(R_, "beak", beak, (-.14, 1.88, -1.72), (.14, 2.24, -1.24), .012, 700, only=["head"], ban=None)]; L = []; h = []
    for s, k in ((1, "L"), (-1, "R")):
        L += birdwing(s, k, *(m(s, *q) for q in ((.30, 1.78, -.40), (1.15, 2.02, -.13), (2.10, 2.10, -.60), (3.05, 2.05, -.48))), 0, 1.55)
        for dx, dz in ((-.09, -.17), (0, -.22), (.09, -.17), (0, .13)): h.append(spike(m(s, .28 + dx, .040, -.56 + dz), V(0, -.2, -1 if dz < 0 else 1), V(1, 0, 0), .10, .022, V(0, -.03, 0), f"claw{k}", 3, 5, .8))
        h.append(spike(m(s, .10, 2.24, -1.10), m(s, .25, .8, .8), V(1, 0, 0), .30, .05, V(0, 0, .05), "head", 3, 5, .5))
    Z = lambda v: v[2] + .45 * (v[1] - 1.5)          # бастан кеудеге қарай ұзарады
    ruff = fluff(R_, "ruff", S[0], lambda v: (v[:, 2] < -.02 + .10 * np.sin(v[:, 1] * 11)) & (v[:, 1] > 1.02 + .5 * np.maximum(0, v[:, 2] + .55)) & (np.abs(v[:, 0]) < .40) & (v[:, 2] > -1.40), (0, -.70, .71), lambda v: np.interp(v[2] - .5 * (v[1] - 1.5), (-1.62, -1.2, -.55), (.065, .12, .20)), lambda v: .30 + .45 * ss(1.75, 1.15, v[1]))
    F = [q for s in (1, -1) for q in wingfold(s, lambda P: fn(P, False), ((-.44, 1.16), (-.64, 1.28), (-.73, 1.46), (-.67, 1.62), (-.48, 1.76), (-.22, 1.83), (.08, 1.81)), (-.18, 1.16), 1.12)]; S += [feathers(R_, "feather", L), join(R_, "horn", h), plumage(R_, "folded", F), ruff]; pk.add("griffin", S, bones=R_.meta()); say("грифон", [len(q[5]) for q in S])
def pyraq(pk):          # сүйектері нағыз аттікіндей: жауырын (fup), тізе (claw), тілерсек (paw), бақай мен тұяқ (hoof, fhoof). Қозғайтын: world/steed.gd
    m = lambda s, x, y, z: V(s * x, y, z); B = {"hips": (None, V(0, 1.50, .75), V(0, 1.50, .10)), "chest": ("hips", V(0, 1.50, .10), V(0, 1.55, -.60)), "neck": ("chest", V(0, 1.60, -.60), V(0, 1.875, -.86)), "nape": ("neck", V(0, 1.875, -.86), V(0, 2.15, -1.12)), "head": ("nape", V(0, 2.15, -1.12), V(0, 1.92, -1.68)), "tail0": ("hips", V(0, 1.58, .98), V(0, 1.10, 1.30)), "tail1": ("tail0", V(0, 1.10, 1.30), V(0, .55, 1.42))}
    for s, k in ((1, "L"), (-1, "R")): B |= {f"thigh{k}": ("hips", m(s, .20, 1.40, .72), m(s, .22, 1.00, .60)), f"shin{k}": (f"thigh{k}", m(s, .22, 1.00, .60), m(s, .20, .56, .92)), f"paw{k}": (f"shin{k}", m(s, .20, .56, .92), m(s, .20, .20, .865)), f"hoof{k}": (f"paw{k}", m(s, .20, .20, .865), m(s, .20, .02, .76)), f"fup{k}": ("chest", m(s, .17, 1.62, -.42), m(s, .19, 1.10, -.50)), f"fleg{k}": (f"fup{k}", m(s, .19, 1.10, -.50), m(s, .19, .655, -.53)), f"claw{k}": (f"fleg{k}", m(s, .19, .655, -.53), m(s, .19, .20, -.52)), f"fhoof{k}": (f"claw{k}", m(s, .19, .20, -.52), m(s, .19, .02, -.61)), f"ear{k}": ("head", m(s, .060, 2.20, -1.06), m(s, .082, 2.42, -1.045)), f"arm{k}": ("chest", m(s, .24, 1.78, -.40), m(s, 1.05, 2.02, -.10)), f"fore{k}": (f"arm{k}", m(s, 1.05, 2.02, -.10), m(s, 1.95, 2.10, -.55)), f"hand{k}": (f"fore{k}", m(s, 1.95, 2.10, -.55), m(s, 2.85, 2.05, -.44))}
    R_ = Rig(B); sd = lambda P: np.stack([np.abs(P[..., 0]), P[..., 1], P[..., 2]], -1)
    def fn(P, wings=True):
        Q = sd(P); C_ = lambda f, a, b, r0, r1, k, sc=(1, 1): smin(f, rcone(Q, V(*a), V(*b), r0, r1, sc), k); E_ = lambda f, a, r, k: smin(f, ell(Q, V(*a), r), k)
        f = ell(Q, V(0, 1.47, -.36), (.29, .37, .46)); f = E_(f, (0, 1.42, .18), (.315, .335, .62), .16); f = E_(f, (0, 1.53, .72), (.285, .33, .42), .12); f = E_(f, (.13, 1.56, .82), (.165, .25, .30), .08); f = E_(f, (0, 1.76, -.26), (.10, .12, .34), .12)          # кеуде, қарын, сауыр, шоқтық
        f = E_(f, (.10, 1.36, -.72), (.135, .19, .15), .09); f = C_(f, (0, 1.60, -.52), (0, 2.12, -1.04), .30, .150, .14, (.60, 1.20)); f = C_(f, (0, 1.88, -.40), (0, 2.27, -.98), .13, .075, .10, (.62, 1.2))          # төс бұлшық еті, мойын, жал асты
        f = C_(f, (0, 2.145, -1.10), (0, 1.905, -1.62), .124, .078, .05, (.76, 1.10)); f = E_(f, (.050, 1.998, -1.215), (.058, .178, .150), .045); f = E_(f, (.060, 2.040, -1.36), (.030, .035, .150), .035); f = E_(f, (0, 1.945, -1.42), (.058, .092, .150), .045); f = E_(f, (.052, 2.135, -1.27), (.042, .036, .075), .022); f = E_(f, (0, 1.900, -1.665), (.074, .076, .078), .035); f = E_(f, (0, 1.832, -1.645), (.046, .042, .058), .025)          # бас, жақ, қас, тұмсық, иек
        f = E_(f, (.040, 1.925, -1.705), (.026, .034, .030), .018); f = np.maximum(f, -ell(Q, V(.052, 1.922, -1.736), (.018, .025, .018))); f = np.maximum(f, -ell(Q, V(.05, 1.858, -1.69), (.05, .007, .066)))          # танау, ауыз
        ear = np.maximum(rcone(Q, V(.060, 2.22, -1.06), V(.082, 2.42, -1.045), .046, .010, (1., .8)), -rcone(Q, V(.066, 2.27, -1.095), V(.084, 2.40, -1.075), .026, .006)); f = smin(f, ear, .015)
        f = E_(f, (.215, 1.30, .70), (.145, .35, .29), .08); f = E_(f, (.16, 1.50, .95), (.13, .24, .15), .06); f = E_(f, (.215, 1.46, -.52), (.090, .26, .13), .05); f = E_(f, (.235, 1.20, -.60), (.075, .14, .12), .05); f = E_(f, (.225, 1.02, .66), (.085, .22, .145), .06); f = C_(f, (.222, .92, .68), (.202, .60, .925), .078, .056, .04); f = C_(f, (.200, .66, .985), (.200, .55, .905), .034, .050, .025); f = C_(f, (.200, .55, .905), (.200, .22, .86), .043, .036, .025); f = E_(f, (.200, .20, .865), (.050, .050, .058), .025); f = C_(f, (.200, .19, .85), (.200, .10, .79), .038, .044, .02); f = np.minimum(f, np.maximum(rcone(Q, V(.200, .12, .79), V(.200, .02, .755), .052, .076), .012 - P[..., 1]))          # артқы аяқ: сан, тілерсек, тұяқ
        f = E_(f, (.190, 1.24, -.50), (.115, .29, .18), .08); f = C_(f, (.190, 1.02, -.52), (.190, .70, -.525), .076, .052, .04); f = E_(f, (.190, .655, -.535), (.054, .070, .058), .03); f = C_(f, (.190, .62, -.525), (.190, .22, -.525), .041, .034, .025); f = E_(f, (.190, .20, -.52), (.048, .048, .055), .025); f = C_(f, (.190, .19, -.53), (.190, .10, -.58), .036, .042, .02); f = np.minimum(f, np.maximum(rcone(Q, V(.190, .12, -.58), V(.190, .02, -.61), .050, .074), .012 - P[..., 1]))
        if not wings: return f
        s, e, w, t = V(.20, 1.74, -.36), V(1.05, 2.02, -.10), V(1.95, 2.10, -.55), V(2.85, 2.05, -.44); f = E_(f, (.20, 1.66, -.32), (.12, .18, .26), .08); f = smin(f, rcone(Q, s, e, .13, .062), .09); f = smin(f, rcone(Q, e, w, .062, .046), .03); return smin(f, rcone(Q, w, t, .044, .015), .02)
    def tone(v, n): y, z = v[:, 1], v[:, 2]; leg = np.abs(v[:, 0]) < .5; return np.maximum(np.where(leg, np.where(y < .125, 1., .62 * ss(.95, .30, y)), 0), np.where(leg & (y > 1.7), np.maximum(.62 * ss(-1.56, -1.72, z), .7 * ss(2.33, 2.42, y)), 0))          # тұяғы, тізесі, тұмсығы, құлағының ұшы қою
    S = [lump(R_, "coat", fn, (-3., -.05, -1.85), (3., 2.50, 1.3), .015, 50000, dict(hips=.2, chest=.22, neck=.09, nape=.08, thigh=.07, fup=.06, head=.05), ban=lambda n: (lambda v: np.abs(v[:, 0]) < .20) if n[:-1] == "arm" else None, col=tone)]; L, M = [], []
    for s, k in ((1, "L"), (-1, "R")): L += birdwing(s, k, *(m(s, *q) for q in ((.26, 1.78, -.36), (1.05, 2.04, -.08), (1.95, 2.12, -.53), (2.85, 2.06, -.42))), 0, 1.45, True)
    r = np.random.default_rng(8)
    for i in range(170): t = i / 169; c = V(0, 2.39, -1.02) * (1 - t) + V(0, 2.03, -.42) * t; s = 1 if i % 4 else -1; M.append((c + V(-s * .012, .022, .012), c + V(s * r.uniform(.17, .30), -r.uniform(.30, .56), r.uniform(.02, .16)), r.uniform(.08, .13), V(s, .3, 0), "nape" if t < .45 else "neck" if t < .88 else "chest", "neck", -.16, r.uniform(.2, .8)))
    for i in range(9): M.append((V(0, 2.33, -1.08), V(r.uniform(-.06, .06), 2.33 - r.uniform(.16, .28), -1.30 + r.uniform(-.03, .03)), .05, V(0, .4, -1), "head", "head", -.10, r.uniform(.2, .8)))          # кекілі
    for i in range(70): a = r.uniform(-.6, .6); M.append((V(a * .06, 1.74 + r.uniform(-.06, .03), 1.02 + r.uniform(0, .05)), V(a * .46, .42 + r.uniform(0, .40), 1.46 + r.uniform(-.14, .20)), r.uniform(.07, .12), V(a, .2, 1), "tail0", "tail0", .24, r.uniform(.2, .8)))
    F = [q for s in (1, -1) for q in wingfold(s, lambda P: fn(P, False), ((-.26, 1.20), (-.42, 1.30), (-.49, 1.45), (-.45, 1.60), (-.30, 1.75), (-.08, 1.84), (.20, 1.88)), (-.02, 1.18))]; S += [feathers(R_, "feather", L), feathers(R_, "mane", M), plumage(R_, "folded", F)]; pk.add("pyraq", S, bones=R_.meta()); say("пырақ", [len(q[5]) for q in S])
    far = lump(R_, "coat", fn, (-3., -.05, -1.85), (3., 2.50, 1.3), .030, 7000, dict(hips=.2, chest=.22, neck=.09, nape=.08, thigh=.07, fup=.06, head=.05), ban=lambda n: (lambda v: np.abs(v[:, 0]) < .20) if n[:-1] == "arm" else None, col=tone); pk.add("pyraq_far", [far] + S[1:], bones=R_.meta())          # алыстан
def bird(pk):
    m = lambda s, x, y, z: V(s * x, y, z); B = {"hips": (None, V(0, 0, .45), V(0, .02, -.05)), "chest": ("hips", V(0, .02, -.05), V(0, .06, -.50)), "neck": ("chest", V(0, .06, -.50), V(0, .16, -.86)), "head": ("neck", V(0, .16, -.86), V(0, .14, -1.20)), "tail0": ("hips", V(0, 0, .55), V(0, -.02, 1.3))}
    for s, k in ((1, "L"), (-1, "R")): B |= {f"thigh{k}": ("hips", m(s, .13, -.12, .28), m(s, .14, -.36, .42)), f"shin{k}": (f"thigh{k}", m(s, .14, -.36, .42), m(s, .14, -.52, .30)), f"arm{k}": ("chest", m(s, .16, .14, -.32), m(s, .72, .24, -.10)), f"fore{k}": (f"arm{k}", m(s, .72, .24, -.10), m(s, 1.42, .28, -.44)), f"hand{k}": (f"fore{k}", m(s, 1.42, .28, -.44), m(s, 2.15, .25, -.32))}
    R_ = Rig(B); sd = lambda P: np.stack([np.abs(P[..., 0]), P[..., 1], P[..., 2]], -1)
    def fn(P):
        Q = sd(P); f = ell(Q, V(0, .0, -.18), (.24, .25, .50)); f = smin(f, ell(Q, V(0, -.02, .30), (.18, .18, .42)), .15); f = smin(f, rcone(Q, V(0, .06, -.50), V(0, .15, -.84), .18, .115), .10); f = smin(f, ell(Q, V(0, .17, -.92), (.105, .105, .145)), .05); f = smin(f, ell(Q, V(.14, -.20, .33), (.085, .16, .12)), .06); f = smin(f, rcone(Q, V(.14, -.36, .42), V(.14, -.54, .30), .045, .026), .03)
        for dx, dz in ((-.06, -.12), (0, -.15), (.06, -.12), (0, .09)): f = smin(f, rcone(Q, V(.14, -.54, .30), V(.14 + dx, -.62, .30 + dz), .026, .012), .015)
        s, e, w, t = V(.14, .13, -.30), V(.72, .24, -.10), V(1.42, .28, -.44), V(2.15, .25, -.32); f = smin(f, rcone(Q, s, e, .10, .050), .06); f = smin(f, rcone(Q, e, w, .050, .036), .02); return smin(f, rcone(Q, w, t, .034, .010), .02)
    beak = lambda P: smin(rcone(sd(P), V(0, .165, -1.02), V(0, .13, -1.20), .058, .022, (.72, 1.1)), rcone(sd(P), V(0, .13, -1.20), V(0, .07, -1.215), .021, .006), .02); S = [lump(R_, "hide", fn, (-2.3, -.72, -1.15), (2.3, .42, .80), .024, 9000, dict(hips=.12, chest=.14, neck=.07), ban=lambda n: (lambda v: np.abs(v[:, 0]) < .13) if n[:-1] == "arm" else None, col=lambda v, n: v[:, 0] * 0), lump(R_, "beak", beak, (-.09, .03, -1.27), (.09, .26, -.94), .008, 500, only=["head"])]; L = []
    for s, k in ((1, "L"), (-1, "R")): L += birdwing(s, k, *(m(s, *q) for q in ((.18, .15, -.28), (.72, .255, -.08), (1.42, .295, -.42), (2.15, .26, -.30))), 0, 1.10)
    for i in range(12): a = (i / 11 * 2 - 1) * .42; L.append((V(a * .12, .0, .50), V(math.sin(a) * .95, -.03, .52 + math.cos(a) * .92), .19, V(0, 1, 0), "tail0", "tail0", .02, .3 + .1 * (i % 2)))
    for i in range(26): a = i * 2.4; t = i / 26; c = V(0, .04, -.46) * (1 - t) + V(0, .16, -.80) * t; r = .18 * (1 - t) + .11 * t; d = V(math.cos(a), math.sin(a), 0); L.append((c + d * r * .9, c + d * r * 1.2 + V(0, -.03, .20), .10, d, "neck" if t > .3 else "chest", "neck", .1, .75))
    S += [feathers(R_, "feather", L)]; pk.add("bird", S, bones=R_.meta()); say("құс", [len(q[5]) for q in S])
if __name__ == "__main__":
    ALL = dict(eren=eren, qyrau=lambda pk: eren(pk, "qyrau"), griffin=griffin, pyraq=pyraq, bird=bird); W_ = sys.argv[1:] or list(ALL); pk = Pack(True)          # beings.py pyraq: тек пырақты жаңартады
    if len(W_) < len(ALL): pk.keep("beings", W_ + [k + "_far" for k in W_])
    for k in W_: ALL[k](pk)
    pk.save("beings")
