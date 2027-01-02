"""Пырақ: барокко атының бітімі. Мойны биік, иілген, жуан; кеудесі терең; белі қысқа; бөксесі дөңгелек; басы құрғақ, түзу; тұяғын шашақ жапқан.
beings.py pyraq шақырады. Тез сынау: JYLDAM=1 python3 tools/world/beings.py pyraq. Жүрісі: world/hoof.gd, мінісі: world/steed.gd.
Сүйектері нағыз аттікіндей: жауырын (fup), тізе (claw), тілерсек (paw), бақай мен тұяқ (hoof, fhoof)."""
import os
from multiprocessing import get_context
from beings import *
FAST = bool(os.environ.get("JYLDAM"))
m_ = lambda s, x, y, z: V(s * x, y, z)
#  ------------------------------------------------ басының өз осі: u желкесінен тұмсығына, v маңдайына қарай
TILT = math.radians(54); O_ = V(0, 2.49, -1.10); U_ = V(0, -math.sin(TILT), -math.cos(TILT)); W_ = V(0, math.cos(TILT), -math.sin(TILT))
def H(x, u, v): p = O_ + U_ * u + W_ * v; return V(x, p[1], p[2])
EYE, EYE_R = (.062, .232, .024), .0335          # көз алмасы (x, u, v)
B = {"hips": (None, V(0, 1.50, .75), V(0, 1.50, .10)), "chest": ("hips", V(0, 1.50, .10), V(0, 1.55, -.60)), "neck": ("chest", V(0, 1.66, -.50), V(0, 2.08, -.78)), "nape": ("neck", V(0, 2.08, -.78), V(0, 2.44, -1.04)), "head": ("nape", V(0, 2.44, -1.04), H(0, .74, -.02)), "tail0": ("hips", V(0, 1.64, 1.04), V(0, 1.10, 1.34)), "tail1": ("tail0", V(0, 1.10, 1.34), V(0, .45, 1.44))}
for s, k in ((1, "L"), (-1, "R")): B |= {f"thigh{k}": ("hips", m_(s, .20, 1.40, .72), m_(s, .22, 1.00, .60)), f"shin{k}": (f"thigh{k}", m_(s, .22, 1.00, .60), m_(s, .20, .56, .92)), f"paw{k}": (f"shin{k}", m_(s, .20, .56, .92), m_(s, .20, .20, .865)), f"hoof{k}": (f"paw{k}", m_(s, .20, .20, .865), m_(s, .20, .02, .76)), f"fup{k}": ("chest", m_(s, .17, 1.62, -.42), m_(s, .19, 1.10, -.50)), f"fleg{k}": (f"fup{k}", m_(s, .19, 1.10, -.50), m_(s, .19, .655, -.53)), f"claw{k}": (f"fleg{k}", m_(s, .19, .655, -.53), m_(s, .19, .20, -.52)), f"fhoof{k}": (f"claw{k}", m_(s, .19, .20, -.52), m_(s, .19, .02, -.61)), f"ear{k}": ("head", H(s * .050, .015, .050), H(s * .050, .015, .050) + V(s * .022, .18, -.02)), f"arm{k}": ("chest", m_(s, .24, 1.80, -.38), m_(s, 1.05, 2.04, -.08)), f"fore{k}": (f"arm{k}", m_(s, 1.05, 2.04, -.08), m_(s, 1.95, 2.12, -.53)), f"hand{k}": (f"fore{k}", m_(s, 1.95, 2.12, -.53), m_(s, 2.85, 2.07, -.42))}
SOFT = dict(hips=.2, chest=.24, neck=.13, nape=.09, thigh=.08, fup=.07, head=.05)
#  ------------------------------------------------ денесі
CREST = [V(0, 1.93, -.30), V(0, 2.02, -.40), V(0, 2.24, -.57), V(0, 2.44, -.77), V(0, 2.55, -.95), V(0, 2.56, -1.06)]          # жалдың түбі: шоқтықтан желкеге
def way(P, L):          # нүктеден сынық сызыққа дейін
    d = None
    for a, b in zip(L, L[1:]): a, b = np.asarray(a, "f8"), np.asarray(b, "f8"); ab = b - a; t = np.clip(((P - a) @ ab) / (ab @ ab), 0, 1); q = np.linalg.norm(P - a - t[..., None] * ab, axis=-1); d = q if d is None else np.minimum(d, q)
    return d
def tube(P, pts, rad, sc=1., k=5):          # нүктелер арқылы өтетін тегіс түтік: буынында қыр қалмайды. sc: ені биіктігінің қанша бөлігі
    from scipy.interpolate import PchipInterpolator
    L = np.array(pts, float); l = np.r_[0, np.cumsum(np.linalg.norm(np.diff(L, axis=0), axis=1))]; t = np.linspace(0, l[-1], k * (len(L) - 1) + 1); C = PchipInterpolator(l, L)(t); r = PchipInterpolator(l, rad)(t); q = np.array([1 / sc, 1, 1]); P = P * q; C = C * q; d = None
    for i in range(len(C) - 1): ab = C[i + 1] - C[i]; u = np.clip(((P - C[i]) @ ab) / (ab @ ab), 0, 1); e = np.linalg.norm(P - C[i] - u[..., None] * ab, axis=-1) - (r[i] + (r[i + 1] - r[i]) * u); q_ = np.exp(np.clip(-e / .016, -60, 40)); d = q_ if d is None else d + q_
    return np.where(d > 1e-20, -.016 * np.log(np.maximum(d, 1e-26)), .9) * (sc + 1) / 2
def groove(P, L, wd):          # 0..1: сызықтың бойында терең, екі ұшында жоғалады
    L = [np.asarray(q, "f8") for q in L]; ln = [np.linalg.norm(b - a) for a, b in zip(L, L[1:])]; T = sum(ln); s0 = 0; d = None
    for a, b, n in zip(L, L[1:], ln):
        ab = b - a; t = np.clip(((P - a) @ ab) / (ab @ ab), 0, 1); q = np.linalg.norm(P - a - t[..., None] * ab, axis=-1); u = (s0 + t * n) / T; s0 += n
        if d is None: d, w = q, u
        else: c = q < d; d = np.where(c, q, d); w = np.where(c, u, w)
    return np.exp(-(d / wd) ** 2) * np.sin(np.pi * np.clip(w, 0, 1)) ** 1.3
CUTS = [          # бұлшық еттің арасы: (сызығы, тереңдігі, ені)
    ([(.17, 1.86, -.46), (.245, 1.66, -.62), (.27, 1.46, -.76), (.25, 1.36, -.84)], .011, .040), ([(.21, 1.74, -.24), (.30, 1.52, -.26), (.315, 1.30, -.34), (.28, 1.14, -.40)], .012, .040), ([(.30, 1.44, -.52), (.325, 1.34, -.42)], .008, .024),
    ([(.15, 1.66, -.84), (.145, 1.92, -.93), (.125, 2.12, -1.00)], .013, .026), ([(.13, 2.02, -.52), (.165, 2.10, -.70), (.13, 2.34, -.90)], .007, .030), ([(0, 1.22, -.92), (0, 1.56, -.94)], .014, .032),
    ([(.27, 1.70, .90), (.285, 1.42, .90), (.27, 1.14, .84), (.24, .96, .84)], .014, .026), ([(.20, 1.80, .46), (.30, 1.62, .47), (.32, 1.40, .46), (.30, 1.16, .44)], .010, .045), ([(.26, 1.66, .62), (.325, 1.40, .66)], .007, .032),
    ([(0, 1.90, .42), (0, 1.90, .70), (0, 1.80, .98)], .013, .030), ([(.31, 1.06, -.50), (.27, .80, -.53)], .007, .013), ([(.25, 1.02, -.62), (.235, .80, -.58)], .006, .012), ([(.33, 1.00, .70), (.28, .74, .84)], .008, .015), ([(.20, .58, -.478), (.255, .44, -.49), (.255, .28, -.49)], .005, .010), ([(.25, .50, .94), (.25, .28, .905)], .005, .010)]
LUMPS = [((.30, 1.60, .06), .18, .006), ((.33, 1.32, -.06), .16, .007), ((.27, 1.44, -.62), .09, .012), ((.30, 1.24, -.50), .09, .010), ((.30, 1.58, .74), .13, .010), ((.30, 1.22, .74), .12, .010), ((.17, 1.84, -.60), .12, .010), ((.16, 2.20, -.76), .10, .006)]
def leg(Q, f):          # сүйегі, артындағы сіңірі мен олардың арасындағы ойығы бөлек көрінеді
    C = lambda f, a, b, r0, r1, k, sc=(1, 1): smin(f, rcone(Q, V(*a), V(*b), r0, r1, sc), k); E = lambda f, a, r, k: smin(f, ell(Q, V(*a), r), k)
    f = E(f, (.222, 1.30, .68), (.160, .38, .31), .08); f = E(f, (.165, 1.47, .95), (.145, .27, .17), .07); f = E(f, (.245, 1.16, .54), (.085, .19, .14), .09); f = E(f, (.190, 1.24, .88), (.105, .27, .135), .07); f = C(f, (.236, 1.10, .58), (.208, .66, .885), .122, .054, .06); f = E(f, (.236, 1.00, .70), (.096, .23, .150), .05); f = C(f, (.226, .92, .70), (.204, .62, .915), .082, .050, .035)
    f = C(f, (.212, 1.06, .85), (.200, .715, .978), .062, .026, .045); f = C(f, (.212, .98, .80), (.202, .70, .935), .060, .036, .040); f = E(f, (.200, .712, .990), (.029, .050, .034), .018); f = E(f, (.202, .600, .912), (.053, .082, .058), .022); f = E(f, (.226, .620, .900), (.030, .040, .034), .016)          # тілерсек
    f = C(f, (.200, .56, .888), (.200, .23, .850), .048, .043, .020); f = C(f, (.200, .60, .954), (.200, .24, .904), .028, .026, .018); f = C(f, (.200, .54, .922), (.200, .26, .880), .027, .025, .008); f = E(f, (.200, .212, .866), (.056, .062, .060), .030); f = E(f, (.200, .214, .900), (.040, .046, .034), .030); f = C(f, (.200, .20, .860), (.200, .11, .795), .046, .056, .030); f = E(f, (.200, .125, .835), (.046, .040, .036), .025)
    f = E(f, (.222, 1.48, -.52), (.100, .28, .15), .06); f = C(f, (.195, 1.76, -.38), (.245, 1.38, -.70), .095, .115, .06, (.72, 1)); f = E(f, (.235, 1.27, -.47), (.092, .20, .17), .05); f = E(f, (.205, 1.16, -.55), (.105, .22, .15), .06); f = C(f, (.200, 1.06, -.52), (.194, .70, -.528), .112, .054, .035); f = E(f, (.222, .97, -.580), (.062, .17, .052), .022); f = E(f, (.205, .98, -.455), (.070, .17, .050), .024)
    f = E(f, (.191, .668, -.546), (.058, .070, .052), .032); f = E(f, (.191, .626, -.548), (.053, .038, .046), .024); f = E(f, (.190, .685, -.486), (.027, .042, .030), .026)          # тізе
    f = C(f, (.190, .62, -.546), (.190, .23, -.538), .047, .043, .020); f = C(f, (.190, .63, -.482), (.190, .24, -.484), .027, .026, .018); f = C(f, (.190, .58, -.512), (.190, .27, -.510), .027, .025, .008); f = E(f, (.190, .210, -.526), (.055, .061, .058), .030); f = E(f, (.190, .212, -.490), (.039, .045, .033), .030); f = C(f, (.190, .20, -.530), (.190, .11, -.584), .045, .055, .030); return E(f, (.190, .125, -.548), (.045, .040, .036), .025)
def horn(Q): return np.minimum(rcone(Q, V(.200, .125, .800), V(.200, .02, .766), .066, .098), rcone(Q, V(.190, .125, -.580), V(.190, .02, -.612), .064, .097))          # тұяқ
def head(P, Q):
    d = P - O_; q = np.stack([np.abs(P[..., 0]), d @ U_, d @ W_], -1); C = lambda f, a, b, r0, r1, k, sc=(1, 1): smin(f, rcone(q, V(*a), V(*b), r0, r1, sc), k); E = lambda f, a, r, k: smin(f, ell(q, V(*a), r), k)
    f = ell(q, V(0, .125, -.012), (.090, .165, .102)); f = C(f, (0, .15, .016), (0, .60, -.026), .088, .061, .04, (.84, 1)); f = E(f, (.042, .200, -.100), (.050, .150, .124), .030); f = C(f, (.036, .29, -.138), (.016, .60, -.086), .038, .031, .060)          # маңдай, қыр, жақ, астыңғы жақ
    f = E(f, (0, .655, -.030), (.063, .085, .064), .03); f = E(f, (0, .712, -.040), (.048, .042, .050), .022); f = E(f, (0, .628, -.106), (.036, .046, .028), .020); f = E(f, (0, .692, -.094), (.037, .036, .022), .012)          # тұмсық, үстіңгі ерін, иек, астыңғы ерін
    f = E(f, (.058, .200, .050), (.040, .075, .028), .022); f = C(f, (.084, .235, -.016), (.050, .46, -.026), .007, .003, .050); f = C(f, (.030, .30, .060), (.022, .56, .020), .022, .016, .03)          # қас үсті, бет сүйегі, мұрын қыры
    f = f + .010 * np.exp(-(np.linalg.norm(q - V(.070, .130, .060), axis=-1) / .030) ** 2) + .0035 * np.exp(-(way(q, [(.062, .38, -.002), (.046, .58, -.008)]) / .026) ** 2) + .006 * np.exp(-(way(q, [(.10, .30, -.11), (.085, .34, -.06)]) / .02) ** 2)
    f = E(f, (.046, .672, -.006), (.022, .042, .030), .014); f = -smin(-f, ell(q, V(.068, .680, -.002), (.020, .027, .012)), .006); f = f + .007 * np.exp(-(way(q, [(.062, .560, -.080), (.050, .63, -.082), (.030, .752, -.078)]) / .0062) ** 2)          # танау, ауыз
    e = V(*EYE); g = q - e; f = np.maximum(f, -(np.linalg.norm(g, axis=-1) - EYE_R * 1.06)); lid = np.maximum(np.linalg.norm(g, axis=-1) - EYE_R * 1.27, (1 - ((g[..., 1] / (EYE_R * 1.25)) ** 2 + ((g[..., 2] + .0035) / (EYE_R * .70)) ** 2)) * .012); lid = np.where(g[..., 0] > 0, lid, np.linalg.norm(g, axis=-1) - EYE_R * 1.27); f = smin(f, np.maximum(lid, -(np.linalg.norm(g, axis=-1) - EYE_R * 1.02)), .010); f = np.minimum(f, np.linalg.norm(g, axis=-1) - EYE_R)          # қабақ пен көз
    a, b = H(.050, .015, .046), H(.050, .015, .046) + V(.016, .100, -.006); c = H(.050, .015, .046) + V(.004, .195, -.030); o = rcone(Q, a, b, .030, .032, (1, 1)); o = smin(o, rcone(Q, b, c, .032, .005), .01); i = smin(rcone(Q, a + V(.010, .045, -.026), b + V(.006, .010, -.026), .016, .024), rcone(Q, b + V(.006, .010, -.026), c + V(.002, -.030, -.014), .024, .003), .01); return smin(f, np.maximum(o, -i), .012)
def fn(P, wings=True, bas=True):
    Q = np.stack([np.abs(P[..., 0]), P[..., 1], P[..., 2]], -1); C = lambda f, a, b, r0, r1, k, sc=(1, 1): smin(f, rcone(Q, V(*a), V(*b), r0, r1, sc), k); E = lambda f, a, r, k: smin(f, ell(Q, V(*a), r), k)
    f = ell(Q, V(0, 1.45, -.34), (.315, .430, .48)); f = E(f, (0, 1.405, .16), (.350, .360, .60), .16); f = E(f, (0, 1.64, .24), (.210, .215, .58), .12); f = E(f, (0, 1.52, .66), (.290, .340, .40), .12); f = E(f, (.140, 1.57, .70), (.175, .265, .33), .09); f = E(f, (0, 1.64, .96), (.085, .150, .130), .10); f = E(f, (0, 1.79, -.25), (.088, .155, .30), .10)          # кеуде, қарын, сауыр, бөксе, шоқтық
    f = E(f, (0, 1.50, -.60), (.235, .32, .27), .14); f = E(f, (0, 1.64, -.72), (.17, .24, .17), .16); f = E(f, (.120, 1.43, -.70), (.140, .25, .160), .09)          # төсі
    f = smin(f, tube(Q, [(0, 1.60, -.46), (0, 1.94, -.67), (0, 2.22, -.86), (0, 2.42, -1.03)], (.325, .262, .182, .118), .66), .12)          # мойны
    f = smin(f, tube(Q, [q - V(0, .065, -.04) for q in CREST], (.070, .072, .070, .060, .050, .040), .62), .09)          # жал асты
    f = leg(Q, f)
    for L, dp, wd in CUTS: f = f + 1.5 * dp * groove(Q, L, wd)
    for c, r, am in LUMPS: f = f - am * np.exp(-((Q - V(*c)) ** 2).sum(-1) / r ** 2)
    if bas: f = smin(f, head(P, Q), .045)
    f = np.minimum(f, np.maximum(horn(Q), .012 - P[..., 1]))
    if not wings: return f
    s, e, w, t = V(.20, 1.74, -.34), V(1.05, 2.02, -.08), V(1.95, 2.10, -.53), V(2.85, 2.05, -.42); f = E(f, (.215, 1.68, -.26), (.125, .20, .28), .08); f = smin(f, rcone(Q, s, e, .155, .066), .10); f = smin(f, rcone(Q, e, w, .066, .048), .03); return smin(f, rcone(Q, w, t, .046, .015), .02)
def tone(v, n):          # тұяғы, тізесі, тұмсығы, құлағының ұшы қою
    y = v[:, 1]; d = v - O_; u = d @ U_; leg_ = np.abs(v[:, 0]) < .5; up = leg_ & (y > 1.75) & (v[:, 2] < -.9); return np.maximum(np.where(leg_, np.where(y < .135, 1., .55 * ss(.95, .30, y)), 0), np.where(up, np.maximum(np.maximum(.46 * ss(.46, .70, u), .6 * ss(2.66, 2.76, y)), .42 * ss(2.58, 2.63, y) * ss(.35, .75, -n[:, 2])), 0))
def ban(n):
    if n[:-1] == "arm": return lambda v: np.abs(v[:, 0]) < .20
    if n in ("neck", "nape", "chest"): return lambda v: ((v - O_) @ U_ > .05) & ((v - O_) @ W_ > -.215)          # жағы мойнымен бірге созылмайды
    if n == "head" or n[:-1] == "ear": return lambda v: ((v - O_) @ W_ < -.235) & ((v - O_) @ U_ > -.02)
    if n[:-1] in ("fup", "fleg"): return lambda v: v[:, 1] > 1.95
#  ------------------------------------------------ тері: денесі ірі, басы ұсақ тормен жасалады, екеуінің беті бір
near_head = lambda v, e=0.: ((v - O_) @ U_ > e - .035) & ((v - O_) @ W_ > e - .30) & (v[:, 1] > 1.7) & (np.abs(v[:, 0]) < .3)
LEG = .98
def job(a):
    lo, hi, st, n, part = a; v, t = surf(fn, lo, hi, st); c = v[t].mean(1); hd = near_head(c, .025 if part == "body" else 0.)          # екі тор жиегінде сәл қабаттасады, арасы ашылмайды
    lo_ = c[:, 1] < (LEG if part == "leg" else LEG - .010)
    t = t[{"body": ~hd & ~lo_, "leg": lo_, "head": hd, "wing": np.abs(c[:, 0]) > .395, "all": hd | True}[part]]; i = np.unique(t); k = np.zeros(len(v), int); k[i] = np.arange(len(i)); v, t = thin(v[i], k[t], n); return v, t
def skin(rig, parts):
    import hashlib, pickle; from pathlib import Path; Q = Path("/tmp/qabyr"); Q.mkdir(exist_ok=True); Q = Q / ("atskin_%s.pkl" % hashlib.md5(Path(__file__).read_bytes().split(b"#  ------------------------------------------------ \xd0\xb6\xd0\xb0\xd0\xbb")[0] + repr(parts).encode()).hexdigest()[:10])          # пішіні өзгермесе, торы қайта қолданылады
    if Q.exists(): return pickle.loads(Q.read_bytes())
    with get_context("fork").Pool(4) as p: R = p.map(job, parts, 1)
    S = []
    for (v, t), a in zip(R, parts):
        nn = grad(fn, v, a[2] * .4); f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); t = np.where(((f * nn[t[:, 0]]).sum(1) > 0)[:, None], t, t[:, ::-1]); b, w = rig.w(v, SOFT, ban=ban); S.append((v, nn, tube_uv(v), np.concatenate([nn * .5 + .5, tone(v, nn)[:, None]], 1), t[:, ::-1], b, w))
    o = np.cumsum([0] + [len(q[0]) for q in S]); G = ("coat", *(np.concatenate([q[i] + (o[j] if i == 4 else 0) for j, q in enumerate(S)]) for i in range(7))); Q.write_bytes(pickle.dumps(G)); return G
#  ------------------------------------------------ жал, кекіл, құйрық, шашақ: суреті бар жұқа тасмалар (mane.gdshader)
body = lambda P: fn(P, False)
trunk = lambda P: fn(P, False, False)
def fall(rig, roots, dirs, L, g, m, off, wave, r, body=body, stiff=0., floor=-9.):
    """Шаштың жолы: түбінен шығып, өз салмағымен төмен түседі, денеге кірмейді. wave: (толқынның ені, саны)"""
    n = len(roots); P = np.zeros((n, m, 3)); p = np.array(roots, float); d = UN_(np.array(dirs, float)); h = np.asarray(L)[:, None] / (m - 1); P[:, 0] = p
    for i in range(1, m):
        d = UN_(d + np.atleast_2d(g) * (1 - stiff * i / m)); p = p + d * h
        for _ in range(2): f = body(p); q = np.maximum(off * min(1., i / 3) - f, 0)[:, None]; p = p + grad(body, p) * q
        p[:, 1] = np.maximum(p[:, 1], floor + .004 * r.random(n)); d = UN_(p - P[:, i - 1]); P[:, i] = p
    for _ in range(4):
        P[:, 1:-1] = (P[:, :-2] + 2 * P[:, 1:-1] + P[:, 2:]) / 4; Z = P.reshape(-1, 3); Z = Z + grad(body, Z) * np.maximum((off * np.minimum(1., np.arange(m) / 3.))[None].repeat(n, 0).ravel() - body(Z), 0)[:, None]; P = Z.reshape(P.shape)
    t = np.linspace(0, 1, m)[None, :, None]; T = UN_(np.gradient(P, axis=1)); N = grad(body, P.reshape(-1, 3), .03).reshape(P.shape); X = UN_(np.cross(T, N)); a = r.uniform(.6, 1.3, (n, 1, 1)) * wave[0] * t ** .8; ph = r.uniform(0, 6.3, (n, 1, 1)); k = wave[1] * r.uniform(.8, 1.25, (n, 1, 1)); P = P + X * a * np.sin(ph + 6.28 * k * t) + N * a * .45 * (1 + np.sin(ph * 2 + 6.28 * k * t)); P[..., 1] = np.maximum(P[..., 1], floor); return P, N
UN_ = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
def strip(rig, P, N, wd, col, wt, r, shade=1., thin_=1):
    P, N = P[:, ::thin_], N[:, ::thin_]; m, k = P.shape[:2]; t = UN_(np.gradient(P, axis=1)); x = UN_(np.cross(t, N)); n = np.cross(x, t); e = np.array([-1., 0, 1.]); q = np.linspace(0, 1, k); w = np.asarray(wd)[:, None] * (.62 + .55 * np.sin(np.pi * np.minimum(q * .62 + .20, 1)))[None] * (1.25 if thin_ > 1 else 1); Y = P[:, :, None] + x[:, :, None] * (w[..., None] * .5 * e)[..., None] - n[:, :, None] * (w[..., None] * .12 * np.abs(e))[..., None]; M = UN_(n[:, :, None] + x[:, :, None] * (.38 * e)[None, None, :, None])
    u = (np.asarray(col)[:, None, None] + .03 + .94 * np.broadcast_to((e + 1) / 2, (m, k, 3))) / 4; v = np.broadcast_to(np.linspace(.01, .99, k)[None, :, None], (m, k, 3)); ln = np.linalg.norm(np.diff(P, axis=1), axis=-1).sum(1); C = np.stack([np.broadcast_to(q[None, :, None], (m, k, 3)), np.broadcast_to(r.random((m, 1, 1)), (m, k, 3)), np.broadcast_to(np.clip(ln, 0, 1)[:, None, None], (m, k, 3)), np.broadcast_to(np.asarray(shade, float).reshape(-1, 1, 1) if np.ndim(shade) else shade, (m, k, 3))], -1)
    a = (np.arange(k - 1)[:, None] * 3 + np.array([0, 1])[None]).ravel(); I = np.stack([a, a + 1, a + 3, a + 1, a + 4, a + 3], -1).reshape(-1, 3); I = (np.arange(m)[:, None, None] * k * 3 + I[None]).reshape(-1, 3); b, w4 = wt(P, q); rep = lambda z: np.repeat(z.reshape(m * k, 1, 4), 3, 1).reshape(-1, 4); return Y.reshape(-1, 3), M.reshape(-1, 3), np.stack([u, v], -1).reshape(-1, 2), C.reshape(-1, 4), I, rep(b), rep(w4)
def pack(name, L): o = np.cumsum([0] + [len(q[0]) for q in L]); return (name, *(np.concatenate([q[i] + (o[j] if i == 4 else 0) for j, q in enumerate(L)]) for i in range(7)))
def hair(rig, k=1):
    r = np.random.default_rng(8); Z = np.array(CREST)[::-1]; l = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Z, axis=0), axis=1))]; l /= l[-1]; at = lambda t: np.stack([np.interp(t, l, Z[:, i]) for i in range(3)], -1); out = []; ys = np.linspace(-.12, .16, 141)
    def top(t): p = at(t); f = body(p[:, None] + np.stack([ys * 0, ys, ys * 0], -1)[None]); j = np.array([np.nonzero(q < 0)[0].max() if (q < 0).any() else 60 for q in f]); p[:, 1] += ys[j]; return p          # жотаның нақ төбесі
    bones = lambda only: (lambda P, q: rig.w(P.reshape(-1, 3), dict(neck=.12, nape=.09, head=.04, chest=.16), 4., only=only)); neck = bones(["chest", "neck", "nape"])
    def lay(n, L, wd, col, off, wave, side, shade, lo=0., hi=1.):
        t = lo + (hi - lo) * (np.arange(n) + r.uniform(-.4, .4, n)) / max(n - 1, 1); t = np.clip(t, 0, 1); s = np.array([side(i) for i in range(n)], float); p = top(t); p[:, 0] = s * .010; p[:, 1] += .003; P, N = fall(rig, p, np.stack([s * 1.0, .35 + 0 * t, .25 + .2 * t], 1), L(t) * r.uniform(.85, 1.15, n), np.stack([0 * t, 0 * t - .62, .15 - .12 * ss(.05, .60, t)], 1), 15, off, wave, r, trunk); out.append(strip(rig, P, N, r.uniform(*wd, n), r.integers(*col, n), neck, r, shade, k))
    for s in (1, -1): lay(20, lambda t: .46 + .16 * np.sin(t * 3.1), (.13, .17), (0, 2), .020, (.010, 1.2), lambda i: s, .62)          # астыңғы қалың қабаты
    lay(60, lambda t: .66 + .22 * np.sin(t * 2.9), (.10, .15), (0, 2), .042, (.028, 1.7), lambda i: 1 if i % 3 else -1, .88); lay(44, lambda t: .58 + .26 * np.sin(t * 2.8), (.06, .10), (1, 3), .064, (.034, 2.0), lambda i: 1 if i % 3 else -1, 1.)
    for n, L, wd, off, sh in ((9, .34, (.07, .10), .010, .75), (11, .42, (.035, .06), .022, 1.)):          # кекілі
        x = r.uniform(-.030, .030, n); p = np.stack([x, 0 * x + 2.575, 0 * x - 1.095], 1); P, N = fall(rig, p, np.stack([x * 9, .25 + 0 * x, -1 + 0 * x], 1), np.full(n, L) * r.uniform(.8, 1.15, n), (0, -.55, -.02), 10, off, (.014, 1.3), r); out.append(strip(rig, P, N, r.uniform(*wd, n), r.integers(0, 3, n), bones(["head"]), r, sh, k))
    for n, wd, col, R, sh in ((26, (.13, .18), (0, 2), .05, .62), (44, (.09, .14), (0, 3), .10, .86), (34, (.05, .08), (1, 4), .14, 1.)):          # құйрығы
        a = r.uniform(-2.2, 2.2, n); m = 18; q = np.linspace(0, 1, m)[None, :]; L = r.uniform(.84, 1.04, n)[:, None]; rad = (R * (.35 + 1.5 * np.sin(np.pi * np.minimum(q * .72 + .05, 1)))) * r.uniform(.7, 1.1, n)[:, None]; cz = 1.045 + .30 * np.sin(np.minimum(q * 2.1, 1.57)) + .05 * q; cy = 1.665 + .05 * np.sin(np.minimum(q * 9, 3.14)) - 1.50 * q ** 1.12 * L; P = np.stack([np.sin(a)[:, None] * rad * 1.1, cy, cz + np.cos(a)[:, None] * rad], -1); ph = r.uniform(0, 6.3, (n, 1)); P[..., 0] += .034 * q * np.sin(ph + 6.28 * 1.6 * q); P[..., 2] += .030 * q * np.sin(ph * 1.7 + 6.28 * 1.4 * q); P[..., 1] = np.maximum(P[..., 1], .035); N = UN_(np.stack([np.sin(a)[:, None] + 0 * q, .15 + 0 * rad, np.cos(a)[:, None] + .35 + 0 * q], -1))
        def tw(P, q): b = np.zeros((P.shape[0], P.shape[1], 4), int); w = np.zeros(b.shape); b[..., 0], b[..., 1], b[..., 2] = (rig.i[z] for z in ("hips", "tail0", "tail1")); y = P[..., 1]; h = 1 - ss(0, .10, np.broadcast_to(q[None], y.shape)); d = ss(1.34, .86, y) * (1 - h); w[..., 0], w[..., 1], w[..., 2] = h, 1 - h - d, d; return b.reshape(-1, 4), w.reshape(-1, 4)
        out.append(strip(rig, P, N, r.uniform(*wd, n), r.integers(*col, n), tw, r, sh, k))
    return pack("mane", out)
def fetlock(rig, k=1):          # тұяқтың шашағы: тізенің артынан басталып, бақайға дейін ұзара түседі. Тұяқтың алды ашық
    r = np.random.default_rng(12); out = []
    for s, K in ((1, "L"), (-1, "R")):
        for x, zc, zp, up, lo in ((.200, lambda y: np.interp(y, [.12, .21, .24, .56], [.800, .872, .872, .910]), .800, f"paw{K}", f"hoof{K}"), (.190, lambda y: np.interp(y, [.12, .21, .24, .60], [-.580, -.520, -.512, -.515]), -.580, f"claw{K}", f"fhoof{K}")):
            def fw(P, q, up=up, lo=lo): b = np.zeros((P.shape[0], P.shape[1], 4), int); w = np.zeros(b.shape); b[..., 0], b[..., 1] = rig.i[up], rig.i[lo]; d = ss(.25, .13, P[..., 1]); w[..., 0], w[..., 1] = 1 - d, d; return b.reshape(-1, 4), w.reshape(-1, 4)
            # (саны, бұрышы: 0 арты, биіктігі, ені, алыстығы, реңкі, ұшының биіктігі)
            for n, arc, y0, wd, off, sh, end, cols in ((56, 1.15, (.22, .54), (.034, .056), .007, .66, (.06, .14), (0, 2)), (60, 1.45, (.20, .48), (.026, .044), .018, .80, (.03, .10), (0, 3)), (80, 3.14, (.165, .30), (.030, .050), .008, .74, (.045, .085), (0, 2)),
                                                       (90, 3.14, (.175, .33), (.022, .038), .018, .88, (.030, .080), (0, 3)), (70, 3.14, (.19, .36), (.016, .028), .028, .95, (.020, .070), (1, 4)), (50, 1.50, (.24, .50), (.014, .024), .034, 1., (.015, .07), (2, 4))):
                a = r.uniform(-1, 1, n); a = np.sign(a) * np.abs(a) ** .85 * arc; y = r.uniform(*y0, n); c = np.stack([s * (x + np.sin(a) * .03), y, zc(y) + np.cos(a) * .035], 1)
                for _ in range(2): c = c - grad(body, c) * body(c)[:, None]
                fr = ss(1.5, 2.9, np.abs(a)); L = (y - r.uniform(*end, n)) * 1.12 * (1 - .10 * fr) + .01; P, N = fall(rig, c, np.stack([s * np.sin(a) * .35, -1. + 0 * a, np.cos(a) * .35 + .12], 1), L, (0, -.55, 0), 10, off, (.005, 1.1), r, floor=.010)
                out.append(strip(rig, P, N, r.uniform(*wd, n) * (.70 + .30 * np.clip(L / .25, 0, 1)), r.integers(*cols, n), fw, r, sh, k))
    return pack("shash", out)
#  ------------------------------------------------ қанаты
def wings(rig):
    L = []
    for s, k in ((1, "L"), (-1, "R")): L += birdwing(s, k, *(m_(s, *q) for q in ((.26, 1.80, -.34), (1.05, 2.06, -.06), (1.95, 2.14, -.51), (2.85, 2.08, -.40))), 0, 1.45, True)
    F = [q for s in (1, -1) for q in wingfold(s, body, ((-.30, 1.40), (-.44, 1.48), (-.52, 1.61), (-.48, 1.75), (-.34, 1.86), (-.10, 1.92), (.18, 1.90)), (-.06, 1.38), .94, .60)]; return [feathers(rig, "feather", L), plumage(rig, "folded", F)]
EDGE = [(.25, 1.36, -.24), (.25, 1.40, -.36), (.27, 1.48, -.47), (.27, 1.61, -.53), (.24, 1.75, -.49), (.20, 1.87, -.35), (.12, 1.94, -.12), (.10, 1.92, .12)]          # жиналған қанаттың алдыңғы шеті
def down(rig, base):          # қанаттың түбіндегі ұсақ мамық: терісі мен қауырсынының арасы білінбейді
    Q = lambda v: np.stack([np.abs(v[:, 0]), v[:, 1], v[:, 2]], 1); arm = [V(.26, 1.80, -.34), V(1.05, 2.04, -.08), V(1.95, 2.12, -.53), V(2.85, 2.07, -.42)]; d = lambda v: np.minimum(way(Q(v), EDGE), way(Q(v), arm) * .58)          # қанаттың сүйегін де түгел жабады
    sz = lambda p: .135 if abs(p[0]) > .36 else float(np.interp(way(np.abs(p[None]) * V(1, 1, 0) + p[None] * V(0, 0, 1), EDGE)[0], (0, .12), (.115, .070)))
    return fluff(rig, "ruff", base, lambda v: d(v) < .100 + .035 * np.sin(v[:, 1] * 23) * np.sin(v[:, 2] * 19), (0, -.22, 1.), sz, lambda p: .62 if abs(p[0]) > .36 else .74, .36, .040)
def pyraq(pk):
    R_ = Rig(B); st = 1.5 if FAST else 1.; S = [skin(R_, [((-.42, -.05, -1.35), (.42, 2.75, 1.30), .0125 * st, 30000, "body"), ((.10, -.02, -.75), (.36, 1.00, 1.10), .0070 * st, 15000, "leg"), ((-.36, -.02, -.75), (-.10, 1.00, 1.10), .0070 * st, 15000, "leg"), ((-.17, 1.74, -1.68), (.17, 2.78, -.92), .0060 * st, 20000, "head"), ((.38, 1.70, -.72), (2.95, 2.20, .16), .018 * st, 2200, "wing"), ((-2.95, 1.70, -.72), (-.38, 2.20, .16), .018 * st, 2200, "wing")])]
    W = wings(R_); S += W + [down(R_, S[0]), hair(R_), fetlock(R_)]; pk.add("pyraq", S, bones=R_.meta()); say("пырақ", [len(q[5]) for q in S])
    if FAST: pk.add("pyraq_far", S, bones=R_.meta()); return
    far = skin(R_, [((-.42, -.05, -1.75), (.42, 2.78, 1.30), .026, 6400, "all"), ((.38, 1.70, -.72), (2.95, 2.20, .16), .03, 500, "wing"), ((-2.95, 1.70, -.72), (-.38, 2.20, .16), .03, 500, "wing")]); pk.add("pyraq_far", [far] + W + [S[3], hair(R_, 2), fetlock(R_, 3)], bones=R_.meta())          # алыстан
if __name__ == "__main__":          # жал мен құйрықтың суреті: төрт баған, қалыңнан сирекке, айдаһардікінен жіңішке тал
    from shash import picture; c = (.62, .62, .62); picture(str(DATA / "atjal.webp"), c, 31, [(0, c), (1, c)])
