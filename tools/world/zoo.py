"""Жер аңдары мен құбыжықтар: қой, бұғы, түлкі, қасқыр; үкіаю, гидра, василиск, мантикора.
Пішіндері осы жерде нөлден жасалады. Құбыжықтардың идеясы D&D SRD 5.2.1 (CC BY 4.0) құжатынан, лицензиясы world/CREDITS.txt ішінде.
Осьтер: алға -Z, жоғары +Y, өлшемі метрмен. Іске қосу: python3 tools/world/zoo.py [аты ...]"""
from common import *
from wyrm import V, smin, rcone, ell, surf, grad, thin, spike
from meshio import Pack, tangent_free
from beings import Rig, join, feathers, tube_uv
side = lambda P: np.stack([np.abs(P[..., 0]), P[..., 1], P[..., 2]], -1)
class S:
    """Бірігетін пішін: b.e(орталығы, радиусы, жұмсақтығы), b.c(басы, ұшы, r0, r1, жұмсақтығы), b.cut(...)."""
    def __init__(s, P): s.P = P; s.f = np.full(P.shape[:-1], 9.)
    def e(s, c, r, k=.05, rot=0.): s.f = smin(s.f, ell(s.P, V(*c), r, rot), k); return s
    def c(s, a, b, r0, r1, k=.04, sq=(1, 1)): s.f = smin(s.f, rcone(s.P, V(*a), V(*b), r0, r1, sq), k); return s
    def cut(s, c, r, rot=0.): s.f = np.maximum(s.f, -ell(s.P, V(*c), r, rot)); return s
def shape(rig, base, fn, lo, hi, st, n, soft={}, only=None, ban=None, under=None, parts=()):
    """Бір бетті бірнеше материалға бөледі. parts: [(материал, v -> маска)]"""
    v, t = surf(fn, lo, hi, st); v, t = thin(v, t, n); nn = grad(fn, v, st * .4); f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); t = np.where(((f * nn[t[:, 0]]).sum(1) > 0)[:, None], t, t[:, ::-1])
    b, w = rig.w(v, soft, only=only, ban=ban); c = np.concatenate([nn * .5 + .5, np.zeros((len(v), 1))], 1)
    if under is not None: c[:, 3] = np.clip(under(v, nn), 0, 1)
    c_ = v[t].mean(1); m = np.zeros(len(t), int); mats = [base] + [q[0] for q in parts]
    for i, q in enumerate(parts): m[q[1](c_)] = i + 1
    o = []
    for i, k in enumerate(mats):
        q = t[m == i]
        if len(q) == 0: continue
        u, inv = np.unique(q, return_inverse=True); o.append((k, v[u], nn[u], tube_uv(v[u]), c[u], inv.reshape(-1, 3)[:, ::-1], b[u], w[u]))
    return o
def balls(rig, mat, L, seg=10):
    """Көз: (орталығы, радиусы, сүйегі)"""
    Q = []
    for c, r, bone in L:
        P, I = [], []
        for i in range(seg // 2 + 1):
            for j in range(seg): a, h = j / seg * 2 * np.pi, i / (seg // 2) * np.pi; P.append(V(math.sin(h) * math.cos(a), math.cos(h), math.sin(h) * math.sin(a)))
        for i in range(seg // 2):
            for j in range(seg): a, b = i * seg + j, i * seg + (j + 1) % seg; I += [(a, a + seg, b), (b, a + seg, b + seg)]
        P = np.array(P); Q.append((np.array(c) + P * r, P, np.array(I)[:, ::-1], bone, np.ones(len(P))))
    return join(rig, mat, Q)
sp = lambda a, d, h, r, bone, curl=(0, 0, 0), sd=(1, 0, 0), flat=.8, seg=3, rad=6: spike(V(*a), V(*d), V(*sd), h, r, V(*curl), bone, seg, rad, flat)
two = lambda f: [q for s, k in ((1, "L"), (-1, "R")) for q in f(s, k)]

#  ------------------------------------------------ төрт аяқтылар
def legs(H, zf, zb, wf, wb, F, Bk):
    """Аяқ сүйектері: алдыңғысы екі, артқысы үш буын."""
    B = {}
    for s, k in ((1, "L"), (-1, "R")):
        m = lambda x, y, z: V(s * x, y, z)
        B |= {f"thigh{k}": ("hips", m(wb, H * .90, zb), m(wb * 1.08, H * .56, zb - H * .13)), f"shin{k}": (f"thigh{k}", m(wb * 1.08, H * .56, zb - H * .13), m(wb, H * .30, zb + H * .13)), f"paw{k}": (f"shin{k}", m(wb, H * .30, zb + H * .13), m(wb, H * .04, zb + H * .05)),
              f"fleg{k}": ("chest", m(wf, H * .86, zf), m(wf, H * .44, zf + H * .03)), f"claw{k}": (f"fleg{k}", m(wf, H * .44, zf + H * .03), m(wf, H * .04, zf))}
    return B
def leg_shape(b, H, zf, zb, wf, wb, r, foot, hoof):
    """r: (сан, тізе үсті, жіліншік)"""
    a, k, h = r; b.e((wb * 1.0, H * .80, zb), (a * .92, H * .20, a * 1.45), a); b.c((wb * 1.03, H * .78, zb - H * .03), (wb * 1.08, H * .56, zb - H * .12), a * .86, k * 1.25, a * .8, (.85, 1.1)); b.c((wb * 1.08, H * .56, zb - H * .12), (wb, H * .31, zb + H * .13), k * 1.2, h * 1.15, k * .8); b.c((wb, H * .31, zb + H * .13), (wb, H * .07, zb + H * .05), h * 1.08, h, h * .4)
    b.c((wf * .92, H * .88, zf - H * .02), (wf, H * .62, zf + H * .03), a * .92, k * 1.35, a, (.85, 1.1)); b.c((wf, H * .62, zf + H * .03), (wf, H * .42, zf + H * .03), k * 1.3, h * 1.25, k * .8); b.c((wf, H * .42, zf + H * .03), (wf, H * .07, zf + H * .01), h * 1.1, h * .92, h * .4)
    for x, z in ((wb, zb + H * .04), (wf, zf)):
        if hoof: b.c((x, H * .075, z), (x, foot * .45, z - foot * .5), h * .95, foot * .62, h * .5)
        else: b.e((x, foot * .55, z - foot * .55), (foot * .82, foot * .58, foot * 1.25), h * .6)
    b.f = np.maximum(b.f, .004 - b.P[..., 1])
def beast(pk, name, H, zf, zb, wf, wb, r, foot, hoof, trunk, neck, head, hd, tail, lo, hi, st, n, under=None, parts=(), extra=None, soft=None, bump=None):
    B = {"hips": (None, V(0, H, zb), V(0, H * 1.02, (zf + zb) / 2)), "chest": ("hips", V(0, H * 1.02, (zf + zb) / 2), V(0, H, zf)), "neck": ("chest", V(*neck[0]), V(*neck[1])), "head": ("neck", V(*hd[0]), V(*hd[1])), "tail0": ("hips", V(*tail[0]), V(*tail[1])), "tail1": ("tail0", V(*tail[1]), V(*tail[2]))} | legs(H, zf, zb, wf, wb, None, None)
    R_ = Rig(B)
    def fn(P):
        Q = side(P); b = S(Q); trunk(b); leg_shape(b, H, zf, zb, wf, wb, r, foot, hoof); b.c(neck[0], neck[1], neck[2], neck[3], neck[2] * .5, neck[4] if len(neck) > 4 else (.8, 1.1)); head(b)
        b.c(tail[0], tail[1], tail[3], tail[4], tail[3] * .8); b.c(tail[1], tail[2], tail[4], tail[5], tail[4] * .5); return b.f + (bump(P) if bump else 0)
    lim = lambda q: (lambda v: v[:, 1] > H * .93) if q[:-1] in ("thigh", "fleg") else None
    so = dict(hips=r[0] * .9, chest=r[0] * .9, neck=neck[3] * .6, head=neck[3] * .5, thigh=r[0] * .4, fleg=r[0] * .4) | (soft or {})
    Z = shape(R_, "hide", fn, lo, hi, st, n, so, ban=lim, under=under, parts=parts)
    if extra: Z += extra(R_)
    pk.add(name, Z, bones=R_.meta()); say(name, [(q[0], len(q[5])) for q in Z])
def ears(b, a, t, r, cut=.6):
    e = rcone(b.P, V(*a), V(*t), r, r * .25, (1., .55)); d = V(0, .1, -r * .55); b.f = smin(b.f, np.maximum(e, -rcone(b.P, V(*a) + d, V(*t) + d * .7, r * cut, r * .1, (1., .6))), r * .35)
def sheep(pk):
    def trunk(b): b.e((0, .62, .0), (.265, .27, .46), .1); b.e((0, .64, .27), (.25, .26, .27), .1); b.e((0, .65, -.28), (.235, .26, .24), .1)
    def head(b):
        b.e((0, .93, -.60), (.072, .085, .11), .03); b.c((0, .925, -.62), (0, .845, -.775), .066, .040, .03, (.85, 1.)); b.e((.018, .845, -.795), (.026, .030, .026), .02); ears(b, (.066, .955, -.555), (.175, .915, -.535), .034); b.e((0, 1.0, -.535), (.085, .065, .085), .03)
    wool = lambda P: ss(.36, .47, P[..., 1]) * (1 - ss(-.545, -.60, P[..., 2]) * ss(1.06, .98, P[..., 1])) 
    def bump(P): x, y, z = (P[..., i] * 27 for i in range(3)); w = np.abs(np.sin(x + 1.3 * np.sin(z * .43)) * np.sin(y * 1.05 + 1.1 * np.sin(x * .37)) * np.sin(z + 1.2 * np.sin(y * .41))) ** .5; return -.032 * w * wool(P)
    dark = lambda v, n: 1 - wool(v)
    beast(pk, "sheep", .62, -.30, .30, .115, .125, (.085, .052, .030), .044, True, trunk, ((0, .72, -.36), (0, .90, -.54), .175, .105), head, ((0, .92, -.52), (0, .85, -.80)), ((0, .72, .50), (0, .62, .58), (0, .46, .60), .055, .050, .030), (-.42, -.02, -.90), (.42, 1.12, .72), .0125, 6500, dark, [("dark", lambda v: (v[:, 1] < .045) | (v[:, 2] < -.805))], bump=bump)
def deer_(pk, stag):
    k = 1.0
    def trunk(b): b.e((0, 1.02, -.02), (.185, .215, .50), .1); b.e((0, 1.05, .40), (.175, .205, .27), .1); b.e((0, 1.03, -.36), (.165, .235, .25), .1); b.e((0, 1.17, -.32), (.07, .09, .22), .08)
    def head(b):
        b.e((0, 1.665, -.80), (.066, .080, .105), .04); b.c((0, 1.655, -.84), (0, 1.565, -1.06), .062, .034, .03, (.82, 1.05)); b.e((0, 1.563, -1.075), (.034, .033, .030), .015); b.e((.048, 1.685, -.845), (.022, .022, .032), .02); ears(b, (.055, 1.73, -.755), (.185, 1.825, -.735), .040)
        if stag: b.e((0, 1.30, -.60), (.115, .20, .16), .08, -.6)
    belly = lambda v, n: np.maximum.reduce([ss(-.35, -.85, n[:, 1]) * (v[:, 1] > .6) * (v[:, 1] < 1.2), ss(.53, .60, v[:, 2]) * ss(.88, .98, v[:, 1]) * .95, ss(1.62, 1.55, v[:, 1]) * ss(-.92, -.98, v[:, 2]) * .8, ss(.35, .15, v[:, 1]) * .25])
    def antlers(R):
        L = [((.045, 1.735, -.775), (.13, 1.90, -.72), .023), ((.13, 1.90, -.72), (.29, 2.12, -.60), .020), ((.29, 2.12, -.60), (.33, 2.36, -.66), .017), ((.33, 2.36, -.66), (.27, 2.52, -.80), .013), ((.07, 1.79, -.76), (.12, 1.86, -.95), .013), ((.17, 1.955, -.69), (.24, 2.02, -.88), .012), ((.31, 2.22, -.62), (.43, 2.36, -.74), .012), ((.33, 2.38, -.67), (.40, 2.54, -.70), .010)]
        def fn(P):
            b = S(side(P))
            for a, t, r in L: b.c(a, t, r, r * .72, .012)
            return b.f
        return shape(R, "horn", fn, (-.48, 1.70, -1.0), (.48, 2.6, -.54), .0085, 3200, only=["head"])
    beast(pk, "stag" if stag else "deer", 1.0, -.36, .42, .095, .105, (.105, .055, .026), .036, True, trunk, ((0, 1.10, -.44), (0, 1.60, -.74), .185 if stag else .155, .095 if stag else .078, (.72, 1.15)), head, ((0, 1.63, -.74), (0, 1.57, -1.09)), ((0, 1.13, .62), (0, 1.05, .70), (0, .97, .72), .040, .032, .014), (-.30, -.02, -1.16), (.30, 1.90, .78), .0135, 7000, belly, [("dark", lambda v: (v[:, 1] < .06) | (v[:, 2] < -1.082))], antlers if stag else None)
def canine(pk, name, k, bushy, ear, thick):
    q = lambda *a: tuple(x * k for x in a); w_ = 1.12 if name == "wolf" else .92
    def trunk(b): b.e(q(0, .66, -.24), q(.145 * thick, .195, .25), .08 * k); b.e(q(0, .67, .05), q(.115 * thick, .145, .33), .08 * k); b.e(q(0, .67, .30), q(.115 * thick, .150, .19), .07 * k)
    def head(b):
        b.e(q(0, .895, -.62), q(.088, .082, .105), .04 * k); b.c(q(0, .878, -.67), q(0, .842, -.835), .058 * k * w_, .034 * k * w_, .035 * k, (1., .95)); b.e(q(0, .860, -.862), q(.021, .018, .018), .008 * k); b.e(q(.062, .865, -.61), q(.055, .06, .075), .04 * k); ears(b, q(.056, .955, -.585), q(.078, .955 + ear, -.575), .040 * k); b.cut(q(0, .826, -.81), q(.06, .004, .08))
    pale = lambda v, n: np.maximum.reduce([ss(-.2, -.8, n[:, 1]) * (v[:, 1] > .34 * k), ss(.880, .845, v[:, 1] / k) * ss(-.60, -.68, v[:, 2] / k), ss(.86, .74, v[:, 1] / k) * ss(-.36, -.50, v[:, 2] / k) * .95, ss(.98, 1.12, v[:, 2] / k) * (1. if name == "fox" else 0), (.5 * ss(.35, .2, v[:, 1] / k)) if name == "wolf" else 0 * v[:, 0]])
    ruff = lambda P: -.010 * k * np.abs(np.sin(P[..., 0] / k * 40 + P[..., 1] / k * 21) * np.sin(P[..., 2] / k * 24 - P[..., 1] / k * 17)) * ss(.45, .6, P[..., 1] / k) * ss(-.62, -.5, P[..., 2] / k)
    sock = .30 if name == "fox" else .035
    beast(pk, name, .66 * k, -.27 * k, .31 * k, .078 * k, .078 * k, q(.076, .042, .025), .044 * k, False, trunk, (q(0, .72, -.32), q(0, .875, -.56), .130 * k * thick, .088 * k * thick, (.9, 1.05)), head, (q(0, .88, -.56), q(0, .845, -.90)), (q(0, .72, .44), q(0, .56, .70), q(0, .46, 1.08), .042 * k, .068 * bushy * k, .030 * k), q(-.24, -.02, -.95), q(.24, 1.16, 1.18), .0105 * k, 6500, pale, [("dark", lambda v: ((v[:, 1] < sock * k) & (v[:, 2] < .5 * k)) | ((v[:, 2] < -.856 * k) & (v[:, 1] > .845 * k)) | ((v[:, 1] > (.955 + ear * .72) * k) & (name == "fox")))], bump=ruff)
#  ------------------------------------------------ үкі-аю
def owlbear(pk):
    H = 1.30
    def trunk(b): b.e((0, 1.32, -.42), (.50, .52, .56), .2); b.e((0, 1.22, .22), (.50, .50, .70), .2); b.e((0, 1.22, .66), (.47, .48, .42), .2); b.e((0, 1.66, -.42), (.30, .22, .38), .2)
    def head(b): b.e((0, 1.92, -1.12), (.37, .36, .31), .12); b.e((.165, 1.95, -1.33), (.165, .175, .085), .05); b.cut((.165, 1.955, -1.445), (.115, .12, .06)); b.e((0, 2.10, -1.34), (.08, .11, .10), .06)
    def extra(R):
        Z = shape(R, "beak", lambda P: S(side(P)).c((0, 1.94, -1.36), (0, 1.83, -1.54), .085, .040, .02, (.75, 1.1)).c((0, 1.83, -1.54), (0, 1.71, -1.545), .042, .010, .03).f, (-.12, 1.66, -1.62), (.12, 2.06, -1.28), .010, 700, only=["head"]); L, h = [], []
        r = np.random.default_rng(5)
        for ring, (rr, z, ln, n_) in enumerate(((.30, -1.30, .26, 30), (.36, -1.16, .34, 34), (.40, -.98, .44, 36), (.46, -.78, .52, 38))):          # бет шеңбері мен жағасы
            for i in range(n_): a = (i + ring * .5) / n_ * 2 * np.pi; d = V(math.sin(a), math.cos(a), 0); c = V(0, 1.92 - ring * .055, z); p = c + d * rr * V(1, .95, 1); L.append((p, p + d * ln * .34 + V(0, -.05 - .04 * ring, ln * .92), .15, d, "head" if ring < 3 else "neck", "neck", .10, r.uniform(.2, .75)))
        for i in range(150): z = r.uniform(-.75, .15); a = r.uniform(-1.9, 1.9); d = V(math.sin(a), math.cos(a), 0); p = V(0, 1.30, z) + d * V(.47, .50 + .14 * ss(.1, -.4, z), 1) * (1 - .10 * abs(z + .3)); L.append((p, p + d * .10 + V(0, -.10, .40), .19, d, "chest", "chest", .10, r.uniform(.2, .75)))
        for s, k in ((1, "L"), (-1, "R")):
            for i in range(6): p = V(s * (.17 + .02 * i), 2.20, -1.20 + .025 * i); L.append((p, p + V(s * (.16 + .03 * i), .36 - .04 * i, .16 + .04 * i), .10, V(s * .3, .3, -1), "head", "head", .05, .3))
            for i in range(5):
                x = (i - 2) * .062
                h.append(sp((s * .30 + x, .085, -.46 - .235 + abs(x) * .4), (0, -.35, -1), .17, .026, f"claw{k}", (0, -.05, 0))); h.append(sp((s * .31 + x, .075, .60 - .20 + abs(x) * .4), (0, -.35, -1), .12, .024, f"paw{k}", (0, -.03, 0)))
        return Z + [feathers(R, "feather", L), join(R, "horn", h), balls(R, "eye", [((s * .165, 1.955, -1.375), .078, "head") for s in (1, -1)], 14), balls(R, "pupil", [((s * .165, 1.955, -1.428), .038, "head") for s in (1, -1)])]
    shag = lambda P: -.028 * np.abs(np.sin(P[..., 0] * 13 + P[..., 1] * 8) * np.sin(P[..., 2] * 11 - P[..., 1] * 7)) * ss(.2, .6, P[..., 1]) * ss(-.95, -.7, P[..., 2])
    beast(pk, "owlbear", H, -.46, .60, .30, .31, (.25, .165, .125), .165, False, trunk, ((0, 1.45, -.62), (0, 1.86, -1.0), .42, .30, (.95, 1.05)), head, ((0, 1.88, -1.0), (0, 1.88, -1.5)), ((0, 1.40, 1.0), (0, 1.32, 1.14), (0, 1.22, 1.22), .12, .10, .05), (-.75, -.02, -1.55), (.75, 2.35, 1.35), .026, 15000, lambda v, n: np.maximum(ss(-.2, -.8, n[:, 1]) * .5, ss(-1.24, -1.32, v[:, 2])), extra=extra, bump=shag)
#  ------------------------------------------------ жер акуласы
def bulette(pk):
    H = 1.12
    def trunk(b): b.e((0, 1.18, .0), (.74, .62, 1.05), .2); b.e((0, 1.06, .85), (.56, .48, .75), .25); b.e((0, 1.12, -.75), (.60, .52, .70), .25)
    def head(b): b.c((0, 1.10, -1.05), (0, .88, -2.18), .52, .12, .2, (1.05, .80)); b.e((.30, 1.26, -1.42), (.12, .08, .20), .08)
    def plate(P):
        x, y, z = np.abs(P[..., 0]), P[..., 1], P[..., 2]; w = z * 2.6 + .5 * x + .1 * np.sin(y * 3); fr = w - np.floor(w); up = ss(.92, 1.12, y + .1 * z) * ss(-2.2, -1.7, z) * ss(1.7, 1.2, z); return -(.075 * fr * np.clip((1 - fr) * 12, 0, 1)) * up
    def extra(R):
        fin = lambda P: S(P).c((0, 1.60, .30), (0, 2.38, .66), .34, .035, .02, (.16, 1.)).c((0, 1.60, -.05), (0, 2.30, .62), .22, .03, .15, (.18, 1.)).f - .012 * np.abs(np.sin(P[..., 1] * 16 - P[..., 2] * 9)); Z = shape(R, "plate", fin, (-.16, 1.40, -.42), (.16, 2.55, 1.0), .018, 1500, only=["hips", "chest"]); h = []
        jaw = lambda P: S(side(P)).c((0, .80, -1.05), (0, .70, -1.95), .33, .10, .1, (1.15, .45)).f; Z += shape(R, "hide", jaw, (-.5, .45, -2.1), (.5, 1.05, -.6), .024, 1400, only=["jaw"], under=lambda v, n: v[:, 0] * 0 + .9)
        for s in (1, -1):
            for i in range(9): t = i / 8; x = s * (.36 - .27 * t); z = -1.18 - .92 * t; h.append(sp((x, .86 - .02 * t, z), (0, -1, -.1), .17 - .05 * t, .034, "head")); h.append(sp((x * .92, .76 - .03 * t, z + .05), (0, 1, 0), .13, .03, "jaw"))
        for s, k in ((1, "L"), (-1, "R")):
            for i in range(4): x = (i - 1.5) * .105; h.append(sp((s * .52 + x, .10, -.62 - .30), (0, -.3, -1), .26, .045, f"claw{k}", (0, -.07, 0))); h.append(sp((s * .46 + x, .09, .72 - .26), (0, -.3, -1), .18, .04, f"paw{k}", (0, -.05, 0)))
        return Z + [join(R, "horn", h), balls(R, "eye", [((s * .375, 1.19, -1.50), .052, "head") for s in (1, -1)])]
    B0 = legs
    def add_jaw(B): return B
    beast_jaw(pk, "bulette", H, -.62, .72, .52, .46, (.29, .19, .15), .19, trunk, ((0, 1.12, -.85), (0, 1.08, -1.15), .50, .46, (1., .85)), head, ((0, 1.08, -1.10), (0, .90, -2.2)), ((0, 1.0, 1.35), (0, .82, 1.95), (0, .60, 2.60), .30, .18, .04), (-.95, -.02, -2.35), (.95, 2.1, 2.7), .034, 15000, lambda v, n: ss(1.0, .75, v[:, 1] + .12 * np.abs(v[:, 2])), [("plate", lambda v: v[:, 1] + .10 * np.abs(v[:, 2]) - .10 * np.abs(v[:, 0]) > 1.10)], extra, plate, ("chest", V(0, .82, -1.0), V(0, .72, -2.0)))
def beast_jaw(pk, name, H, zf, zb, wf, wb, r, foot, trunk, neck, head, hd, tail, lo, hi, st, n, under, parts, extra, bump, jaw):
    global legs; old = legs
    def legs(*a): return {"jaw": ("head", jaw[1], jaw[2])} | old(*a)
    try: beast(pk, name, H, zf, zb, wf, wb, r, foot, False, trunk, neck, head, hd, tail, lo, hi, st, n, under, parts, extra, dict(jaw=-9.), bump)
    finally: legs = old
#  ------------------------------------------------ василиск: сегіз аяқ
def basilisk(pk):
    sx = [(-1.05, -.35), (-.38, -.10), (.32, .10), (1.0, .35)]          # аяқтардың z орны, қай жаққа қарайды
    B = {"hips": (None, V(0, .72, .95), V(0, .74, .0)), "chest": ("hips", V(0, .74, .0), V(0, .76, -1.15)), "neck": ("chest", V(0, .76, -1.15), V(0, .98, -1.75)), "head": ("neck", V(0, .98, -1.75), V(0, .92, -2.55)), "jaw": ("head", V(0, .86, -1.85), V(0, .78, -2.45)), "tail0": ("hips", V(0, .70, 1.15), V(0, .56, 2.0)), "tail1": ("tail0", V(0, .56, 2.0), V(0, .40, 2.9)), "tail2": ("tail1", V(0, .40, 2.9), V(0, .30, 3.9))}
    for i, (z, d) in enumerate(sx):
        for s, k in ((1, "L"), (-1, "R")): B |= {f"u{i}{k}": ("chest" if i < 2 else "hips", V(s * .34, .68, z), V(s * .86, .74, z + d * .5)), f"l{i}{k}": (f"u{i}{k}", V(s * .86, .74, z + d * .5), V(s * 1.02, .05, z + d * .5 - .05))}
    R_ = Rig(B)
    def fn(P):
        b = S(side(P)); b.e((0, .72, -.75), (.42, .34, .70), .15); b.e((0, .68, .15), (.46, .36, .85), .15); b.e((0, .70, .95), (.36, .32, .55), .15); b.c((0, .76, -1.2), (0, .98, -1.75), .30, .20, .12, (1., .95)); b.e((0, 1.0, -1.92), (.25, .18, .30), .08); b.c((0, .985, -2.05), (0, .90, -2.52), .19, .095, .06, (1.05, .72)); b.e((.175, 1.12, -1.98), (.085, .055, .13), .05); b.cut((.215, 1.075, -2.03), (.05, .042, .06))
        b.c((0, .70, 1.15), (0, .56, 2.0), .28, .19, .12); b.c((0, .56, 2.0), (0, .40, 2.9), .19, .11, .05); b.c((0, .40, 2.9), (0, .30, 3.95), .11, .015, .04)
        for z, d in sx:
            e, f = (.86, .74, z + d * .5), (1.02, .09, z + d * .5 - .05); b.c((.30, .66, z), e, .165, .088, .09); b.c(e, f, .088, .058, .04)
            for a in (-.10, 0, .10): b.c(f, (1.06 + abs(a) * -.4, .035, f[2] - .16 + abs(a) * .5 + 0 * a), .05, .03, .03) if a == 0 else b.c(f, (1.02 + a * 1.2, .035, f[2] - .12), .045, .026, .03)
        return np.maximum(b.f, np.where((P[..., 2] < -1.88) & (np.abs(P[..., 0]) < .4) & (P[..., 1] > .5), .885 - P[..., 1], -9.))
    jaw = lambda P: np.maximum(S(side(P)).c((0, .86, -1.80), (0, .82, -2.46), .185, .085, .05, (1.08, .55)).f, P[..., 1] - .878)
    up = lambda q: (lambda v: np.abs(v[:, 0]) < .22) if q[0] == "u" else None
    Z = shape(R_, "hide", fn, (-1.25, -.02, -2.7), (1.25, 1.25, 4.05), .026, 16000, dict(hips=.30, chest=.30, neck=.16, head=.14, tail0=.18, tail1=.10, u=.03), ban=lambda q: up(q) or ((lambda v: v[:, 1] < 9) if q == "jaw" else None), under=lambda v, n: ss(.1, -.6, n[:, 1]) * (np.abs(v[:, 0]) < .5)); Z += shape(R_, "hide", jaw, (-.3, .66, -2.62), (.3, .92, -1.55), .014, 1400, only=["jaw"], under=lambda v, n: v[:, 0] * 0 + .8); h = []
    for i in range(26):
        t = i / 25; z = -1.65 + 4.6 * t; y = 1.10 - .10 * t if z < -1 else 1.04 if z < 1 else 1.04 - (z - 1) * .29; bone = "neck" if z < -1.2 else "chest" if z < 0 else "hips" if z < 1.2 else "tail0" if z < 2.0 else "tail1"
        h.append(sp((0, y - .05, z), (0, 1, .55), .30 * math.sin(math.pi * min(1, t * .85 + .15)) + .06, .075, bone, (0, 0, .06), (1, 0, 0), .30, 3, 6))
        if i % 2 and -1.2 < z < 1.4: h += [sp((s * .26, y - .10, z), (s * .5, 1, .6), .13, .045, bone, flat=.6) for s in (1, -1)]
    for s in (1, -1): h += [sp((s * .13, 1.12, -1.72), (s * .35, .5, 1), .34, .055, "head", (0, .08, 0)), sp((s * .22, 1.0, -1.70), (s * .8, .1, 1), .22, .045, "head")]; h += [sp((s * (.15 - .008 * i), .895, -2.08 - .058 * i), (0, -1, 0), .055 + .03 * (i % 3 == 0), .014, "head", rad=4) for i in range(7)]; h += [sp((s * (.14 - .008 * i), .868, -2.05 - .058 * i), (0, 1, 0), .045, .012, "jaw", rad=4) for i in range(7)]
    Z += [join(R_, "horn", h), balls(R_, "eye", [((s * .205, 1.075, -2.03), .046, "head") for s in (1, -1)])]; pk.add("basilisk", Z, bones=R_.meta()); say("basilisk", [(q[0], len(q[5])) for q in Z])
#  ------------------------------------------------ гидра: бес бас
def hydra(pk):
    H = 1.75; N_ = []; B = {"hips": (None, V(0, H, 1.0), V(0, H, .1)), "chest": ("hips", V(0, H, .1), V(0, H + .1, -.9))} | legs(H, -.75, 1.05, .72, .70, None, None)
    for i in range(4): a = [(0, 1.62, 1.55), (0, 1.15, 2.75), (0, .72, 3.95), (0, .42, 5.1), (0, .30, 6.3)]; B[f"tail{i}"] = ("hips" if i == 0 else f"tail{i - 1}", V(*a[i]), V(*a[i + 1]))
    for i in range(5):
        a = math.radians((i - 2) * 30); d = V(math.sin(a), 0, -math.cos(a)); t = 1 - abs(i - 2) * .13; p = [V((i - 2) * .27, 1.95, -.95 + abs(i - 2) * .12)]; p += [p[0] + d * .55 + V(0, .62 * t, 0)]; p += [p[1] + d * .28 + V(0, .85 * t, 0)]; p += [p[2] + d * .22 + V(0, .72 * t, 0)]; h = p[3] + d * .95 + V(0, -.12, 0); N_.append((p, h, d, a))
        for j in range(3): B[f"n{i}{'abc'[j]}"] = ("chest" if j == 0 else f"n{i}{'abc'[j - 1]}", p[j], p[j + 1])
        B[f"h{i}"] = (f"n{i}c", p[3], h); B[f"j{i}"] = (f"h{i}", p[3] + d * .12 + V(0, -.10, 0), h + V(0, -.16, 0))
    R_ = Rig(B); loc = lambda P, i: (lambda q, a: np.stack([np.abs(q[..., 0] * math.cos(a) + q[..., 2] * math.sin(a)), q[..., 1], -q[..., 0] * math.sin(a) + q[..., 2] * math.cos(a)], -1))(P - N_[i][0][3], N_[i][3])          # бастың өз осьтері: алға -z
    def fn(P):
        b = S(side(P)); b.e((0, H, -.25), (.92, .82, 1.15), .3); b.e((0, H - .1, .75), (.85, .76, 1.05), .3); leg_shape(b, H, -.75, 1.05, .72, .70, (.36, .25, .19), .26, False); a = [(0, 1.62, 1.4), (0, 1.15, 2.75), (0, .72, 3.95), (0, .42, 5.1), (0, .30, 6.35)]; r = [.62, .42, .27, .15, .02]
        for i in range(4): b.c(a[i], a[i + 1], r[i], r[i + 1], .15)
        f = b.f
        for i, (p, h, d, _) in enumerate(N_):
            n = rcone(P, p[0], p[1], .37, .25); n = smin(n, rcone(P, p[1], p[2], .25, .20), .08); n = smin(n, rcone(P, p[2], p[3], .20, .18), .08); q = S(loc(P, i)); q.e((0, .03, -.10), (.235, .19, .32), .08); q.c((0, .02, -.30), (0, -.07, -.90), .19, .105, .08, (1.05, .75)); q.e((.13, .15, -.28), (.06, .05, .15), .05); q.f = np.maximum(q.f, np.where(q.P[..., 2] < -.10, -.075 - q.P[..., 1] + .05 * q.P[..., 2] * 0, -9.)); n = smin(n, q.f, .08); f = smin(f, n, .16)
        return f
    def jw(P):
        f = np.full(P.shape[:-1], 9.)
        for i in range(5): q = loc(P, i); f = np.minimum(f, np.maximum(rcone(q, V(0, -.11, -.02), V(0, -.14, -.84), .175, .085, (1.05, .55)), q[..., 1] + .085))
        return f
    Z = shape(R_, "hide", fn, (-2.6, -.02, -2.7), (2.6, 4.7, 6.45), .052, 26000, dict(hips=.6, chest=.65, thigh=.15, fleg=.12, tail0=.35, tail1=.22, tail2=.14, tail3=.08), ban=lambda q: (lambda v: v[:, 1] < 99) if q[0] == "j" else (lambda v: (v[:, 1] > H * .98) | (np.abs(v[:, 0]) < .3)) if q[:-1] in ("thigh", "fleg") else None, under=lambda v, n: np.maximum(ss(-.1, -.8, n[:, 1]) * .8 * (np.abs(v[:, 0]) < .55), ss(.25, .85, -n[:, 2]) * ss(1.7, 2.1, v[:, 1]) * .8)); h, ey = [], []
    for i in range(5): Z += shape(R_, "hide", lambda P: (lambda q: np.maximum(rcone(q, V(0, -.11, -.02), V(0, -.14, -.84), .175, .085, (1.05, .55)), q[..., 1] + .085))(loc(P, i)), N_[i][1] * .5 + N_[i][0][3] * .5 - .75, N_[i][1] * .5 + N_[i][0][3] * .5 + .75, .024, 700, only=[f"j{i}"], under=lambda v, n: v[:, 0] * 0 + .8)
    for i, (p, hh, d, a) in enumerate(N_):
        s_ = V(math.cos(a), 0, math.sin(a)); at = lambda x, y, z: p[3] + s_ * x + V(0, y, 0) + d * -z
        for s in (1, -1):
            ey.append((at(s * .165, .10, -.36), .042, f"h{i}")); h += [spike(at(s * .12, .16, .02), -d + V(0, .5, 0) + s_ * s * .3, s_, .36, .05, V(0, .08, 0), f"h{i}", 3, 6, .8), spike(at(s * .19, .05, .05), -d + s_ * s * .7, s_, .22, .04, V(0, 0, 0), f"h{i}", 3, 5, .8)]
            for j in range(6): h += [spike(at(s * (.155 - .014 * j), -.07, -.40 - .085 * j), V(0, -1, 0), s_, .085 + .04 * (j == 4), .018, V(0, 0, 0), f"h{i}", 2, 4, .8), spike(at(s * (.145 - .014 * j), -.09, -.36 - .085 * j), V(0, 1, 0), s_, .06, .015, V(0, 0, 0), f"j{i}", 2, 4, .8)]
        for j in range(3):
            for m in range(4): c = p[j] + (p[j + 1] - p[j]) * (m + .5) / 4 - d * (.30 - .05 * j) ; h.append(spike(c, -d + V(0, .5, 0), s_, .20, .06, V(0, 0, 0), f"n{i}{'abc'[j]}", 2, 5, .3))
    for j in range(22): t = j / 21; z = -.6 + 6.3 * t; y = np.interp(z, [-.6, 0, 1.2, 1.9, 2.75, 3.95, 5.1, 5.8], [2.5, 2.52, 2.36, 1.95, 1.54, .97, .56, .42]); h.append(sp((0, y - .05, z), (0, 1, .5), .34 * (1 - t * .7), .11 * (1 - t * .5), "chest" if z < .1 else "hips" if z < 1.55 else f"tail{min(3, int((z - 1.55) / 1.2))}", flat=.3))
    for s, k in ((1, "L"), (-1, "R")):
        for i in range(4): x = (i - 1.5) * .13; h += [sp((s * .72 + x, .12, -.75 - .42), (0, -.3, -1), .24, .05, f"claw{k}", (0, -.06, 0)), sp((s * .70 + x, .12, 1.12 - .42), (0, -.3, -1), .22, .05, f"paw{k}", (0, -.06, 0))]
    Z += [join(R_, "horn", h), balls(R_, "eye", ey)]; pk.add("hydra", Z, bones=R_.meta()); say("hydra", sum(len(q[5]) for q in Z))
#  ------------------------------------------------ мантикора: арыстан денесі, адам беті, жарғақ қанат, тікен құйрық
WG = {"arm": ((.26, 1.34, -.34), (1.02, 1.78, .02)), "fore": ((1.02, 1.78, .02), (1.86, 2.06, -.50)), "fa": ((1.86, 2.06, -.50), (3.60, 2.10, -.10)), "fb": ((1.86, 2.06, -.50), (3.15, 1.98, 1.05)), "fc": ((1.86, 2.06, -.50), (2.10, 1.80, 1.55))}
def manticore(pk):
    global legs; old = legs; H = 1.10
    def legs_(*a):
        B = {"tail2": ("tail1", V(0, 1.78, 1.86), V(0, 2.22, 1.42)), "tail3": ("tail2", V(0, 2.22, 1.42), V(0, 2.22, .86)), "jaw": ("head", V(0, 1.50, -1.02), V(0, 1.42, -1.30))}
        for s, k in ((1, "L"), (-1, "R")):
            for n, (a_, b_) in WG.items(): B[n + k] = ("chest" if n == "arm" else f"arm{k}" if n == "fore" else f"fore{k}", V(s * a_[0], *a_[1:]), V(s * b_[0], *b_[1:]))
        return B | old(*a)
    def trunk(b):
        b.e((0, 1.12, -.34), (.30, .37, .42), .12); b.e((0, 1.08, .14), (.24, .27, .52), .12); b.e((0, 1.10, .52), (.24, .29, .28), .12); b.e((.20, 1.30, -.34), (.12, .14, .22), .08)
        for n, r in (("arm", (.095, .055)), ("fore", (.055, .042)), ("fa", (.034, .010)), ("fb", (.030, .009)), ("fc", (.030, .009))): b.c(*WG[n], *r, .03)
        b.c((0, 1.10, 1.45), (0, 1.78, 1.86), .072, .068, .04); b.c((0, 1.78, 1.86), (0, 2.22, 1.42), .068, .075, .04); b.c((0, 2.22, 1.42), (0, 2.22, .98), .075, .13, .05); b.e((0, 2.20, .88), (.15, .14, .20), .05)
    def head(b):
        b.e((0, 1.66, -.98), (.165, .205, .20), .05); b.e((0, 1.59, -1.10), (.115, .125, .11), .04); b.e((.060, 1.742, -1.158), (.066, .026, .040), .02, .25); b.e((.085, 1.62, -1.115), (.055, .045, .055), .03); b.c((0, 1.715, -1.165), (0, 1.625, -1.235), .024, .040, .02); b.e((.030, 1.618, -1.215), (.020, .017, .022), .012); b.cut((.066, 1.700, -1.200), (.036, .020, .030)); b.cut((0, 1.548, -1.23), (.085, .012, .07)); ears(b, (.135, 1.78, -.96), (.235, 1.90, -.93), .055)
    def extra(R):
        h, M = [], []; r = np.random.default_rng(6)
        for ring, (rr, z, ln, n_) in enumerate(((.17, -1.03, .30, 46), (.20, -.92, .40, 50), (.24, -.78, .50, 52), (.28, -.62, .56, 52), (.31, -.46, .55, 46))):          # жалы
            for i in range(n_):
                a = (i + r.uniform(-.4, .4)) / n_ * 2 * np.pi
                if ring == 0 and math.cos(a) < -.55: continue
                d = V(math.sin(a), math.cos(a), 0); p = V(0, 1.66 - ring * .085, z) + d * rr * V(.95, 1.05, 1) * .92; M.append((p, p + d * ln * .50 + V(0, -.10 - ln * .45 * abs(math.sin(a)), ln * r.uniform(.45, .75)), r.uniform(.09, .15), d, "head" if ring < 2 else "neck" if ring < 4 else "chest", "neck", .16, r.uniform(.1, .9)))
        for i in range(130): a, t = r.uniform(-1, 1), r.random(); p = V(a * .15, 1.655 + .20 * math.sqrt(1 - a * a * .75) * (1 - .10 * t), -1.10 + .20 * t + .07 * abs(a)); M.append((p, p + V(a * .10, .035 - .05 * abs(a), r.uniform(.20, .32)), r.uniform(.06, .10), V(a, 1, -.3), "head", "head", .10, r.uniform(.1, .7)))          # шашы
        for i in range(60): a = r.uniform(-1, 1); p = V(a * .125, 1.535 - .03 * (1 - abs(a)), -1.165 + .13 * a * a); M.append((p, p + V(a * .06, -r.uniform(.22, .42) * (1.15 - .5 * abs(a)), -.02), r.uniform(.05, .08), V(a, .1, -1), "head", "head", .06, r.uniform(.1, .6)))          # сақалы
        for i in range(34): a = i * 2.4; t = i / 34; d = V(math.sin(a), math.cos(a), 0); q = V(0, 2.20, 1.06 - .34 * t); w = d * (.35 + .65 * (1 - t)) + V(0, 0, -.35 - 1.1 * t); h.append(spike(q + d * .10 * (1 - t * .6), w, V(d[1], -d[0], 0), .36 + .10 * t, .021, V(0, 0, 0), "tail3", 3, 5, 1.))          # құйрықтың тікендері
        for s, k in ((1, "L"), (-1, "R")):
            for i in range(4): x = (i - 1.5) * .046; h += [sp((s * .20 + x, .055, -.36 - .165), (0, -.3, -1), .085, .016, f"claw{k}", (0, -.03, 0)), sp((s * .19 + x, .055, .55 + .055 - .16), (0, -.3, -1), .07, .015, f"paw{k}", (0, -.03, 0))]
            h.append(spike(V(s * 1.86, 2.08, -.52), V(s * .1, .3, -1), V(1, 0, 0), .20, .03, V(0, -.06, 0), f"fore{k}", 3, 5, .8))
            for i in range(4): h.append(sp((s * (.014 + .020 * i), 1.556, -1.205 + .010 * i), (0, -1, 0), .030 + .024 * (i == 2), .0085, "head", rad=4))
        T = [side_wing(R, s, k) for s, k in ((1, "L"), (-1, "R"))]; off = len(T[0][1])
        web = ("web",) + tuple(np.concatenate([T[0][i], T[1][i] + (off if i == 5 else 0)]) for i in range(1, 8))
        return [feathers(R, "mane", M), join(R, "horn", h), web, balls(R, "eye", [((s * .066, 1.698, -1.158), .0245, "head") for s in (1, -1)]), balls(R, "pupil", [((s * .064, 1.698, -1.1745), .0125, "head") for s in (1, -1)])]
    def under(v, n): return np.maximum.reduce([ss(-.3, -.85, n[:, 1]) * (v[:, 1] < 1.2) * .8, (v[:, 2] < -.93) * (v[:, 1] > 1.3) * 1. * (np.abs(v[:, 0]) < .3)])
    ban_wing = [("limb", lambda v: (np.abs(v[:, 0]) > .55) | (v[:, 1] > 2.05) & (v[:, 2] > .4))]
    try:
        legs = legs_; beast(pk, "manticore", H, -.36, .55, .20, .19, (.155, .088, .062), .088, False, trunk, ((0, 1.24, -.55), (0, 1.60, -.92), .27, .15), head, ((0, 1.58, -.88), (0, 1.66, -1.24)), ((0, 1.20, .78), (0, 1.10, 1.45), (0, 1.78, 1.86), .080, .066, .064), (-3.7, -.02, -1.32), (3.7, 2.45, 2.0), .0195, 20000, under, ban_wing, extra, dict(arm=.05, tail2=.05, tail3=.12, chest=.24, hips=.22))
    finally: legs = old
def side_wing(R, s, k):
    """Мантикораның қанат жарғағы."""
    m = lambda q: V(s * q[0], q[1], q[2]); L = {n: (lambda t, a=m(a), b=m(b): a * (1 - t) + b * t) for n, (a, b) in WG.items()}; fl = lambda t: V(s * .24, 1.30 - .12 * t, -.20 + .95 * t); P, U, C, I, W_ = [], [], [], [], []
    def patch(e0, b0, e1, b1, u0, u1, dip, nu=8, nv=10, sag=.05):
        o = len(P)
        for i in range(nu + 1):
            u = i / nu
            for j in range(nv + 1): v = j / nv; w = v * (1 - dip * math.sin(math.pi * u) * v * v); P.append(e0(w) * (1 - u) + e1(w) * u + V(0, sag * math.sin(math.pi * u) * v, 0)); U.append((u0 + (u1 - u0) * u, v)); C.append((abs(u - .5) * 2, v, 0, 1)); W_.append([(R.i[n], c * z) for b_, z in ((b0(w), 1 - u), (b1(w), u)) for n, c in (b_ if isinstance(b_, dict) else {b_: 1}).items()])
        for i in range(nu):
            for j in range(nv): a, c = o + i * (nv + 1) + j, o + (i + 1) * (nv + 1) + j; I.extend([(a, c, a + 1), (a + 1, c, c + 1)] if s > 0 else [(a, a + 1, c), (a + 1, c + 1, c)])
    f = lambda n: (lambda w: n + k); patch(L["fa"], f("fa"), L["fb"], f("fb"), 0, .35, .16); patch(L["fb"], f("fb"), L["fc"], f("fc"), .35, .7, .18)
    patch(L["fc"], f("fc"), lambda w: L["fore"](1 - w), f("fore"), .7, 1.0, .0, sag=0.); patch(lambda w: L["fore"](0) * (1 - w) + L["fc"](1) * w, lambda w: {"fore" + k: 1 - w, "fc" + k: w}, lambda w: L["arm"](0) * (1 - w) + fl(1) * w, lambda w: {"chest": 1 - ss(.4, .8, w), "hips": ss(.4, .8, w)}, 1.0, 1.5, .22)
    P, I = np.array(P), np.array(I); B_ = np.array([[q[0] for q in w] + [0] * (4 - len(w)) for w in W_]); W_ = np.array([[float(q[1]) for q in w] + [0.] * (4 - len(w)) for w in W_]); return ("web", P, tangent_free(P, I), np.array(U), np.array(C), I, B_, W_)
#  ------------------------------------------------ ағаш алып
def treant(pk):
    B = {"hips": (None, V(0, 2.3, 0), V(0, 3.0, 0)), "chest": ("hips", V(0, 3.0, 0), V(0, 4.4, .05)), "head": ("chest", V(0, 4.4, .05), V(0, 5.6, .0))}
    for s, k in ((1, "L"), (-1, "R")): m = lambda x, y, z: V(s * x, y, z); B |= {f"thigh{k}": ("hips", m(.42, 2.35, 0), m(.62, 1.25, -.10)), f"shin{k}": (f"thigh{k}", m(.62, 1.25, -.10), m(.72, .10, .05)), f"arm{k}": ("chest", m(.70, 4.25, 0), m(1.75, 3.35, .05)), f"fore{k}": (f"arm{k}", m(1.75, 3.35, .05), m(2.0, 1.95, -.40)), f"hand{k}": (f"fore{k}", m(2.0, 1.95, -.40), m(2.05, 1.25, -.60))}
    R_ = Rig(B)
    def fn(P):
        b = S(side(P)); b.c((0, 2.35, 0), (0, 4.3, .05), .66, .74, .2, (1.05, .85)); b.c((0, 4.3, .05), (0, 5.9, .05), .66, .46, .25); b.c((.36, 2.4, 0), (.62, 1.25, -.10), .44, .32, .2); b.c((.62, 1.25, -.10), (.72, .25, .05), .32, .36, .1)
        for a in range(7): t = a / 7 * 2 * np.pi; b.c((.72, .30, .05), (.72 + math.sin(t) * .62, .03, .05 - math.cos(t) * .66), .20, .05, .12)
        b.c((.55, 4.25, .02), (1.75, 3.35, .05), .34, .22, .25); b.c((1.75, 3.35, .05), (2.0, 1.95, -.40), .22, .17, .08); b.e((1.78, 3.36, .06), (.28, .28, .27), .1)
        for x, y, z in ((-.22, -.75, -.30), (.02, -.85, -.32), (.24, -.75, -.22), (-.18, -.45, -.42)): b.c((2.0, 1.95, -.40), (2.0 + x * .6, 1.95 + y * .5, -.40 + z * .5), .13, .075, .06); b.c((2.0 + x * .6, 1.95 + y * .5, -.40 + z * .5), (2.0 + x * .7, 1.95 + y, -.40 + z * .7), .075, .02, .03)
        for a, t, r in (((.40, 4.5, .2), (.95, 5.5, .35), .15), ((.95, 5.5, .35), (1.2, 6.2, .2), .09), ((.2, 5.5, .2), (.55, 6.5, .45), .16), ((.75, 4.4, .15), (1.35, 4.95, .5), .12)): b.c(a, t, r, r * .5, .1)
        b.e((.21, 5.19, -.47), (.21, .085, .15), .08, .0); b.cut((.20, 5.02, -.60), (.125, .085, .17)); b.c((0, 5.05, -.52), (0, 4.62, -.72), .10, .13, .10); b.cut((0, 4.33, -.72), (.30, .055, .20)); b.e((.27, 4.68, -.46), (.15, .17, .14), .12)
        an = np.arctan2(P[..., 0], P[..., 2]); w = P[..., 1] * 1.1; return b.f - .045 * np.abs(np.sin(an * 9 + 1.6 * np.sin(w * 1.3) + P[..., 0] * 4)) ** .6 * (1 - .75 * ss(-.35, -.6, P[..., 2]) * ss(4.1, 4.4, P[..., 1])) - .02 * np.sin(P[..., 1] * 11 + 3 * np.sin(an * 5))
    Z = shape(R_, "hide", fn, (-2.6, -.05, -1.05), (2.6, 6.7, 1.05), .042, 24000, dict(hips=.5, chest=.55, head=.45, thigh=.2, shin=.15, arm=.12), ban=lambda q: (lambda v: v[:, 1] > 2.5) if q[:-1] == "thigh" else (lambda v: np.abs(v[:, 0]) < .55) if q[:-1] == "arm" else (lambda v: np.abs(v[:, 0]) < 1.0) if q[:-1] in ("hand", "fore") else None, under=lambda v, n: ss(.25, .9, n[:, 1]) * .9); r = np.random.default_rng(3); M = []          # мүк сақал
    for i in range(110): a = r.uniform(-1, 1); y = 4.28 - .10 * abs(a) - r.uniform(0, .25); p = V(a * .42, y, -.60 + .22 * a * a); M.append((p, p + V(a * .10 + r.uniform(-.05, .05), -r.uniform(.5, 1.25) * (1.1 - .6 * abs(a)), -.10), r.uniform(.07, .13), V(a, .1, -1), "head", "head", .05, r.uniform(.2, .8)))
    Z += [feathers(R_, "moss", M), balls(R_, "eye", [((s * .20, 5.02, -.50), .070, "head") for s in (1, -1)])]; pk.add("treant", Z, bones=R_.meta()); say("treant", [(q[0], len(q[5])) for q in Z])
#  ------------------------------------------------ тісті сандық
def mimic(pk):
    B = {"hips": (None, V(0, .05, .30), V(0, .40, .30)), "lid": ("hips", V(0, .44, .30), V(0, .60, -.30)), "tongue0": ("hips", V(0, .30, .10), V(0, .40, -.25)), "tongue1": ("tongue0", V(0, .40, -.25), V(0, .38, -.55)), "tongue2": ("tongue1", V(0, .38, -.55), V(0, .30, -.85))}
    R_ = Rig(B)
    def box(P, c, h, r): q = np.abs(P - V(*c)) - (V(*h) - r); return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r
    gro = lambda P: .008 * (np.abs(((P[..., 1] / .105) % 1) - .5) > .46)
    base = lambda P: np.maximum(box(P, (0, .235, 0), (.50, .205, .32), .015) + gro(P), -box(P, (0, .33, 0), (.455, .25, .275), .01))
    cyl = lambda P, r: np.hypot((P[..., 1] - .44) * 1.05, P[..., 2]) - r
    lid = lambda P: np.maximum(np.maximum(np.maximum(cyl(P, .32) + .006 * (np.abs((np.arctan2(P[..., 1] - .44, P[..., 2]) / .39 % 1) - .5) > .46), np.abs(P[..., 0]) - .50), .442 - P[..., 1]), -np.maximum(np.maximum(cyl(P, .275), np.abs(P[..., 0]) - .455), .40 - P[..., 1]))
    bx = lambda P: np.minimum(np.abs(np.abs(P[..., 0]) - .31), np.abs(np.abs(P[..., 0]) - .485)) - .032
    ib = lambda P: np.minimum(np.maximum(np.maximum(box(P, (0, .235, 0), (.516, .212, .336), .01), bx(P)), -box(P, (0, .33, 0), (.47, .30, .29), .01)), np.maximum(box(P, (0, .41, 0), (.514, .028, .334), .008), -box(P, (0, .4, 0), (.47, .2, .29), .01)))
    il = lambda P: np.minimum(np.maximum(np.maximum(np.maximum(cyl(P, .336), bx(P)), .444 - P[..., 1]), -cyl(P, .29)), box(P, (0, .455, -.335), (.075, .075, .025), .012))
    lo, hi = (-.56, .0, -.40), (.56, .84, .40); Z = shape(R_, "hide", base, lo, hi, .011, 2600, only=["hips"]) + shape(R_, "hide", lid, lo, hi, .011, 2600, only=["lid"]) + shape(R_, "iron", ib, lo, hi, .010, 2600, only=["hips"]) + shape(R_, "iron", il, lo, hi, .010, 2600, only=["lid"])
    Z += shape(R_, "flesh", lambda P: np.minimum(box(P, (0, .27, 0), (.45, .06, .27), .03) - .02 * np.sin(P[..., 0] * 22) * np.sin(P[..., 2] * 24), 9), (-.5, .1, -.32), (.5, .42, .32), .016, 900, only=["hips"]); Z += shape(R_, "flesh", lambda P: np.maximum(np.maximum(cyl(P, .272), np.abs(P[..., 0]) - .45), -cyl(P, .235)), (-.5, .42, -.32), (.5, .8, .32), .016, 900, only=["lid"])
    Z += shape(R_, "flesh", lambda P: S(P).c((0, .31, .12), (0, .40, -.25), .10, .11, .05, (1.2, .4)).c((0, .40, -.25), (0, .38, -.55), .11, .09, .05, (1.2, .4)).c((0, .38, -.55), (0, .30, -.88), .09, .02, .05, (1.2, .4)).f, (-.2, .2, -.95), (.2, .5, .3), .013, 1100, only=["tongue0", "tongue1", "tongue2"]); h = []
    for i in range(11): x = -.42 + .084 * i; e = .5 + .5 * (i % 2); h += [sp((x, .425, -.285), (0, 1, .10), .10 + .07 * e, .026, "hips", rad=5), sp((x + .042, .455, -.275), (0, -1, .10), .10 + .06 * (1 - e), .026, "lid", rad=5)]
    for i in range(5):
        z = -.20 + .10 * i
        for s in (1, -1): h += [sp((s * .465, .425, z), (-s * .1, 1, 0), .11, .024, "hips", rad=5, sd=(0, 0, 1)), sp((s * .46, .455, z + .05), (-s * .1, -1, 0), .10, .024, "lid", rad=5, sd=(0, 0, 1))]
    Z += [join(R_, "horn", h), balls(R_, "eye", [((s * .17, .625, -.165), .050, "lid") for s in (1, -1)]), balls(R_, "pupil", [((s * .17, .620, -.205), .022, "lid") for s in (1, -1)])]; pk.add("mimic", Z, bones=R_.meta()); say("mimic", sum(len(q[5]) for q in Z))
if __name__ == "__main__":
    ALL = dict(sheep=sheep, deer=lambda p: deer_(p, False), stag=lambda p: deer_(p, True), wolf=lambda p: canine(p, "wolf", 1.18, 1.0, .115, 1.1), fox=lambda p: canine(p, "fox", .58, 1.45, .150, .95), owlbear=owlbear, basilisk=basilisk, hydra=hydra, manticore=manticore); ALL_ = ALL | dict(bulette=bulette, treant=treant, mimic=mimic); W_ = sys.argv[1:] or list(ALL); pk = Pack(True)
    if len(W_) < len(ALL): pk.keep("zoo", W_)
    for k in W_: ALL_[k](pk)          # соңғы үшеуі әзірге ойында жоқ: атын жазса ғана жасалады
    pk.save("zoo"); say("дайын")
