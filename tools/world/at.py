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
EYE, EYE_R, EAR = (.071, .226, .022), .039, .185; HK = 1.06          # HK: бастың үлкендігі, желкесінен бастап          # көз алмасы (x, u, v)
B = {"hips": (None, V(0, 1.50, .75), V(0, 1.50, .10)), "chest": ("hips", V(0, 1.50, .10), V(0, 1.55, -.60)), "neck": ("chest", V(0, 1.66, -.50), V(0, 2.08, -.78)), "nape": ("neck", V(0, 2.08, -.78), V(0, 2.44, -1.04)), "head": ("nape", V(0, 2.44, -1.04), H(0, .74, -.02)), "tail0": ("hips", V(0, 1.64, 1.04), V(0, 1.10, 1.34)), "tail1": ("tail0", V(0, 1.10, 1.34), V(0, .45, 1.44))}
for s, k in ((1, "L"), (-1, "R")): B |= {f"thigh{k}": ("hips", m_(s, .20, 1.40, .72), m_(s, .22, 1.00, .60)), f"shin{k}": (f"thigh{k}", m_(s, .22, 1.00, .60), m_(s, .20, .56, .92)), f"paw{k}": (f"shin{k}", m_(s, .20, .56, .92), m_(s, .20, .20, .865)), f"hoof{k}": (f"paw{k}", m_(s, .20, .20, .865), m_(s, .20, .02, .76)), f"fup{k}": ("chest", m_(s, .17, 1.62, -.42), m_(s, .19, 1.10, -.50)), f"fleg{k}": (f"fup{k}", m_(s, .19, 1.10, -.50), m_(s, .19, .655, -.53)), f"claw{k}": (f"fleg{k}", m_(s, .19, .655, -.53), m_(s, .19, .20, -.52)), f"fhoof{k}": (f"claw{k}", m_(s, .19, .20, -.52), m_(s, .19, .02, -.61)), f"ear{k}": ("head", H(s * .052, .020, .045), H(s * .052, .020, .045) + V(s * .012, .18, -.03)), f"arm{k}": ("chest", m_(s, .24, 1.80, -.38), m_(s, 1.05, 2.04, -.08)), f"fore{k}": (f"arm{k}", m_(s, 1.05, 2.04, -.08), m_(s, 1.95, 2.12, -.53)), f"hand{k}": (f"fore{k}", m_(s, 1.95, 2.12, -.53), m_(s, 2.85, 2.07, -.42))}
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
    ([(.214, 1.55, -.86), (.179, 1.78, -.84), (.130, 1.98, -.86), (.080, 2.10, -.92)], .006, .030), ([(.147, 2.02, -.55), (.137, 2.16, -.68), (.103, 2.33, -.86)], .006, .034), ([(0, 1.24, -.842), (0, 1.40, -.940), (0, 1.54, -1.004)], .012, .032),
    ([(.27, 1.70, .90), (.285, 1.42, .90), (.27, 1.14, .84), (.24, .96, .84)], .014, .026), ([(.20, 1.80, .46), (.30, 1.62, .47), (.32, 1.40, .46), (.30, 1.16, .44)], .010, .045), ([(.26, 1.66, .62), (.325, 1.40, .66)], .007, .032),
    ([(0, 1.90, .42), (0, 1.90, .70), (0, 1.80, .98)], .013, .030), ([(.31, 1.06, -.50), (.27, .80, -.53)], .007, .013), ([(.25, 1.02, -.62), (.235, .80, -.58)], .006, .012), ([(.33, 1.00, .70), (.28, .74, .84)], .008, .015), ([(.20, .58, -.478), (.255, .44, -.49), (.255, .28, -.49)], .005, .010), ([(.25, .50, .94), (.25, .28, .905)], .005, .010)]
LUMPS = [((.30, 1.60, .06), .18, .006), ((.33, 1.32, -.06), .16, .007), ((.27, 1.44, -.62), .09, .012), ((.30, 1.24, -.50), .09, .010), ((.30, 1.58, .74), .13, .010), ((.30, 1.22, .74), .12, .010), ((.17, 1.84, -.60), .12, .010), ((.16, 2.20, -.76), .10, .006)]
# мойын: бүйірінен қарағандағы екі сызық (үсті, тамақ жағы), көлденең қимасы сопақ
NECK_T = [(1.80, -.12), (1.93, -.27), (2.13, -.47), (2.33, -.64), (2.49, -.80), (2.565, -.95), (2.55, -1.08)]          # (y, z)
NECK_B = [(1.22, -.78), (1.46, -1.00), (1.68, -1.02), (1.90, -.975), (2.06, -.955), (2.19, -.985), (2.36, -1.08)]
NECK_W = [.235, .222, .185, .148, .112, .088, .072]          # жарты ені
def neck(Q):          # алыстағы нүктеге қораптың қашықтығы ғана: тез болсын
    S = Q.reshape(-1, 3); d = np.linalg.norm(np.maximum(0, np.maximum(NECK_LO - S, S - NECK_HI)), axis=1) + .12; near = d < .1201; f = d
    if near.any(): f[near] = neck_(S[near])
    return f.reshape(Q.shape[:-1])
NECK_LO, NECK_HI = np.array([-.01, 1.12, -1.22]), np.array([.34, 2.68, 0.0])
def neck_(Q):
    i, T, B, W, C, R, poly = NECK; P = Q[:, 1:3]; d = np.full(len(P), 1e9); ins = np.zeros(len(P), bool)
    for a, b in zip(poly, np.roll(poly, -1, 0)):
        ab = b - a; u = np.clip(((P - a) @ ab) / (ab @ ab), 0, 1); d = np.minimum(d, np.hypot(P[:, 0] - a[0] - u * ab[0], P[:, 1] - a[1] - u * ab[1]))
        if ab[0]: ins ^= ((a[0] > P[:, 0]) != (b[0] > P[:, 0])) & (P[:, 1] < a[1] + ab[1] * (P[:, 0] - a[0]) / ab[0])
    e = np.full(len(P), 1e9); s = np.zeros(len(P))
    for k in range(len(C) - 1):
        a, ab = C[k], C[k + 1] - C[k]; u = np.clip(((P - a) @ ab) / (ab @ ab), 0, 1); q = np.hypot(P[:, 0] - a[0] - u * ab[0], P[:, 1] - a[1] - u * ab[1]); c = q < e; e = np.where(c, q, e); s = np.where(c, k + u, s)
    r = np.interp(s, i, R); w = np.interp(s, i, W); a = np.where(ins, d, -d); x = np.abs(Q[:, 0]) / w; h = np.maximum(1 - a / r, 0); f = (np.sqrt(x ** 2 + h ** 2.4) - 1) * np.minimum(w, r); f = np.maximum(f, -a); return np.where(ins, f, np.maximum(f, d))
def neck_build():
    from scipy.interpolate import PchipInterpolator
    k = np.arange(len(NECK_W)); t = np.linspace(0, k[-1], 61); T = PchipInterpolator(k, NECK_T)(t); B = PchipInterpolator(k, NECK_B)(t); W = PchipInterpolator(k, NECK_W)(t); return np.arange(len(t)), T, B, W, (T + B) / 2, np.linalg.norm(T - B, axis=1) / 2, np.concatenate([T, B[::-1]])
NECK = neck_build()
def leg(Q, f):          # сүйегі, артындағы сіңірі мен олардың арасындағы ойығы бөлек көрінеді
    C = lambda f, a, b, r0, r1, k, sc=(1, 1): smin(f, rcone(Q, V(*a), V(*b), r0, r1, sc), k); E = lambda f, a, r, k: smin(f, ell(Q, V(*a), r), k)
    f = E(f, (.222, 1.30, .68), (.160, .38, .31), .08); f = E(f, (.165, 1.47, .95), (.145, .27, .17), .07); f = E(f, (.245, 1.16, .54), (.085, .19, .14), .09); f = E(f, (.190, 1.24, .88), (.105, .27, .135), .07); f = C(f, (.236, 1.10, .58), (.208, .66, .885), .122, .054, .06); f = E(f, (.236, 1.00, .70), (.096, .23, .150), .05); f = C(f, (.226, .92, .70), (.204, .62, .915), .082, .050, .035)
    f = C(f, (.212, 1.06, .85), (.200, .715, .978), .062, .026, .045); f = C(f, (.212, .98, .80), (.202, .70, .935), .060, .036, .040); f = E(f, (.200, .712, .990), (.029, .050, .034), .018); f = E(f, (.202, .600, .912), (.053, .082, .058), .022); f = E(f, (.226, .620, .900), (.030, .040, .034), .016)          # тілерсек
    f = C(f, (.200, .56, .888), (.200, .23, .850), .048, .043, .020); f = C(f, (.200, .60, .954), (.200, .24, .904), .028, .026, .018); f = C(f, (.200, .54, .922), (.200, .26, .880), .027, .025, .008); f = E(f, (.200, .212, .866), (.056, .062, .060), .030); f = E(f, (.200, .214, .900), (.040, .046, .034), .030); f = C(f, (.200, .20, .860), (.200, .11, .795), .046, .056, .030); f = E(f, (.200, .125, .835), (.046, .040, .036), .025)
    f = E(f, (.222, 1.48, -.52), (.100, .28, .15), .06); f = C(f, (.195, 1.76, -.38), (.245, 1.38, -.70), .095, .115, .06, (.72, 1)); f = E(f, (.235, 1.27, -.47), (.092, .20, .17), .05); f = E(f, (.205, 1.16, -.55), (.105, .22, .15), .06); f = C(f, (.200, 1.06, -.52), (.194, .70, -.528), .112, .054, .035); f = E(f, (.222, .97, -.580), (.062, .17, .052), .022); f = E(f, (.205, .98, -.455), (.070, .17, .050), .024)
    f = E(f, (.191, .668, -.546), (.058, .070, .052), .032); f = E(f, (.191, .626, -.548), (.053, .038, .046), .024); f = E(f, (.190, .685, -.486), (.027, .042, .030), .026)          # тізе
    f = C(f, (.190, .62, -.546), (.190, .23, -.538), .047, .043, .020); f = C(f, (.190, .63, -.482), (.190, .24, -.484), .027, .026, .018); f = C(f, (.190, .58, -.512), (.190, .27, -.510), .027, .025, .008); f = E(f, (.190, .210, -.526), (.055, .061, .058), .030); f = E(f, (.190, .212, -.490), (.039, .045, .033), .030); f = C(f, (.190, .20, -.530), (.190, .11, -.584), .045, .055, .030); return E(f, (.190, .125, -.548), (.045, .040, .036), .025)
def horn(Q): return np.minimum(rcone(Q, V(.200, .125, .800), V(.200, .02, .766), .066, .098), rcone(Q, V(.190, .125, -.580), V(.190, .02, -.612), .064, .097))          # тұяқ
UN_ = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
NOS = [(0, .692, -.001), (0, .680, .021), (0, .662, .034), (0, .648, .037)]; MOUTH = [(.742, -.050), (.704, -.061), (.662, -.064), (.628, -.054)]          # танаудың саңылауы, ауыз (u, v)
def rbox(q, c, h, r): d = np.abs(q - V(*c)) - (V(*h) - r); return np.linalg.norm(np.maximum(d, 0), axis=-1) + np.minimum(d.max(-1), 0) - r
def arc(q, pts): return way(q * V(0, 1, 1), [(0, u, v) for u, v in pts])          # бүйірден қарағандағы сызыққа дейін (u, v)
def ear(P):          # жапырақ пішінді, ұшы ішке иілген, алдында ойығы бар
    a = H(.052, .022, .040); e = UN_(H(.064, -.096, .168) - a); n = UN_(H(.34, .50, .075) - H(0, 0, 0)); n = UN_(n - e * (n @ e)); s = np.cross(e, n)
    if s[0] < 0: s = -s          # s сыртқа қарайды
    d = P - a; t = (d @ e) / EAR; tc = np.clip(t, 0, 1); x = d @ s + .018 * tc ** 2.4; z = d @ n - .006 * np.sin(np.pi * tc)
    w = .0165 + .0255 * np.sin(np.pi * np.minimum(tc * .80 + .06, 1)) ** 1.2 - .0165 * tc ** 3; dp = w * (.86 - .34 * ss(.15, .55, tc))
    o = (np.sqrt((x / w) ** 2 + (z / dp) ** 2) - 1) * np.minimum(w, dp); o = np.maximum(o, (t - 1) * EAR); o = np.maximum(o, -t * EAR - .02)
    wi = w * .66; zi = z - dp * .95; i = (np.sqrt((x / wi) ** 2 + (zi / (dp * .95)) ** 2) - 1) * np.minimum(wi, dp); i = np.maximum(i, np.maximum((t - .88) * EAR, (.16 - t) * EAR))
    return np.maximum(o, -i)
def head(P, Q):
    P = O_ + (P - O_) / HK; Q = np.stack([np.abs(P[..., 0]), P[..., 1], P[..., 2]], -1); d = P - O_; q = np.stack([np.abs(P[..., 0]), d @ U_, d @ W_], -1); C = lambda f, a, b, r0, r1, k, sc=(1, 1): smin(f, rcone(q, V(*a), V(*b), r0, r1, sc), k); E = lambda f, a, r, k: smin(f, ell(q, V(*a), r), k); G = lambda a, r: np.exp(-(np.linalg.norm(q - V(*a), axis=-1) / r) ** 2)
    f = ell(q, V(0, .125, -.028), (.098, .175, .118)); f = C(f, (0, .15, .010), (0, .36, .020), .094, .069, .045, (1.08, 1)); f = C(f, (0, .34, .022), (0, .625, .002), .068, .064, .040, (.96, 1))          # маңдай, мұрын қыры: түзу, сәл дөңес
    f = E(f, (.028, .245, -.105), (.062, .140, .112), .045)          # жақ сүйегі
    f = E(f, (.066, .182, -.122), (.044, .120, .112), .012)          # дөңгелек жақ: жайпақ табақ
    f = C(f, (.030, .28, -.120), (.022, .50, -.075), .050, .034, .055); f = C(f, (0, .38, -.040), (0, .60, -.048), .056, .058, .05, (.88, 1))          # астыңғы жақ, тұмсыққа қарай жіңішкереді
    f = E(f, (0, .642, -.034), (.064, .082, .068), .035); f = E(f, (.034, .670, .006), (.032, .052, .040), .025); f = smin(f, rbox(q, (0, .708, -.014), (.050, .030, .048), .024), .028)          # тұмсық, танаудың дөңесі, шаршылау үстіңгі ерін
    f = E(f, (0, .660, -.078), (.044, .044, .028), .016); f = E(f, (0, .624, -.096), (.042, .052, .038), .040)          # астыңғы ерін, иек
    f = E(f, (.074, .170, .052), (.030, .062, .022), .028); f = C(f, (.086, .265, -.026), (.065, .38, -.028), .004, .001, .055)          # қас сүйегі, бет қыры
    f = f + .011 * G((.096, .128, .062), .030) + .003 * G((.070, .40, -.072), .060) + .004 * G((.066, .50, .006), .045)          # көз үстіндегі шұңқыр, беттің ойысы
    back = [(.050, -.145), (.105, -.200), (.185, -.232), (.265, -.222), (.325, -.180), (.365, -.130)]          # жақтың артқы доға шеті
    f = f + .0030 * np.exp(-(arc(q, [(u + .004, v + .030) for u, v in back[1:]]) / .016) ** 2) * ss(.03, .055, q[..., 0])
    # танау: жұмсақ үтір. Кең жағы алдында, жоғары-артқа қарай жіңішкеріп, қатпарға кетеді; жиегі тек алдыңғы-үстіңгі жағында сәл көтерілген
    side = ss(.022, .040, q[..., 0]); q1 = q * V(0, 1, 1); nd = way(q1, NOS); f = f - .0042 * np.exp(-(way(q1, [(0, .712, .006), (0, .694, .036), (0, .668, .052)]) / .012) ** 2) * side
    w = np.clip((q[..., 1] - .650) / .040, 0, 1); hole = np.maximum(nd - (.0050 + .0090 * w), .046 - q[..., 0]); f = -smin(-f, hole, .014); f = f + .004 * np.exp(-(way(q1, [NOS[-1], (0, .632, .036), (0, .610, .026)]) / .008) ** 2) * side
    f = f + .0085 * np.exp(-(arc(q, MOUTH) / .0062) ** 2) + .002 * np.exp(-(arc(q, [(.640, -.102), (.664, -.108), (.690, -.098)]) / .008) ** 2)          # ауыз саңылауы, иектің қатпары
    # көз: жергілікті осьтер a (алдыңғы бұрышқа), b (жоғары). Үстіңгі қабақ қалың, алманың бестен бірін жабады; астыңғысы жұқа
    e = V(*EYE); g = q - e; r = np.linalg.norm(g, axis=-1); R = EYE_R; a = (.96 * g[..., 1] + .27 * g[..., 2]) / R; b = (-.27 * g[..., 1] + .96 * g[..., 2]) / R; k = np.maximum(1 - (a / 1.12) ** 2, 0)
    ap = np.maximum(b - (.60 * k + .05 * a), -.55 * k - b) * R; out = g[..., 0] > -.01; up = ss(-.1, .3, b); near = np.exp(-((r / R - 1.2) / .55) ** 4) * out
    f = np.maximum(f, -(r - R * 1.07)); lid = np.maximum(r - R * (1.09 + .15 * up), -(r - R * .99)); lid = np.maximum(lid, np.where(out, -ap, -1.)); f = smin(f, lid, .012)
    f = f + (.0030 * np.exp(-((b - .94) / .11) ** 2) - .0036 * np.exp(-((b - 1.33) / .19) ** 2)) * np.exp(-(a / 1.05) ** 4) * near; f = np.minimum(f, r - R)          # қабақтың қатпары
    return smin(f, ear(Q), .013) * HK
def fn(P, wings=True, bas=True):
    Q = np.stack([np.abs(P[..., 0]), P[..., 1], P[..., 2]], -1); C = lambda f, a, b, r0, r1, k, sc=(1, 1): smin(f, rcone(Q, V(*a), V(*b), r0, r1, sc), k); E = lambda f, a, r, k: smin(f, ell(Q, V(*a), r), k)
    f = ell(Q, V(0, 1.45, -.34), (.315, .430, .48)); f = E(f, (0, 1.405, .16), (.350, .360, .60), .16); f = E(f, (0, 1.64, .24), (.210, .215, .58), .12); f = E(f, (0, 1.52, .66), (.290, .340, .40), .12); f = E(f, (.140, 1.57, .70), (.175, .265, .33), .09); f = E(f, (0, 1.64, .96), (.085, .150, .130), .10); f = E(f, (0, 1.79, -.25), (.088, .155, .30), .10)          # кеуде, қарын, сауыр, бөксе, шоқтық
    f = E(f, (0, 1.50, -.60), (.235, .32, .27), .14); f = E(f, (0, 1.64, -.72), (.17, .24, .17), .16); f = E(f, (.120, 1.43, -.70), (.140, .25, .160), .09)          # төсі
    f = smin(f, neck(Q), .10)          # мойны
    f = smin(f, tube(Q, [q - V(0, .065, -.04) for q in CREST], (.070, .072, .070, .060, .050, .040), .62), .09)          # жал асты
    f = leg(Q, f)
    for L, dp, wd in CUTS: f = f + 1.5 * dp * groove(Q, L, wd)
    for c, r, am in LUMPS: f = f - am * np.exp(-((Q - V(*c)) ** 2).sum(-1) / r ** 2)
    if bas:
        f = smin(f, head(P, Q), .040); d = (P - O_) / HK; q = np.stack([Q[..., 0] / HK, d @ U_, d @ W_], -1); J = [(.030, -.145), (.095, -.212), (.185, -.244), (.275, -.232), (.340, -.180)]; sd = ss(.22, .12, q[..., 0]) * ss(1.88, 1.98, P[..., 1]); f = f + (.007 * np.exp(-(arc(q, J) / .019) ** 2) - .003 * np.exp(-(arc(q, [(u, v + .038) for u, v in J]) / .020) ** 2) * ss(.02, .05, q[..., 0])) * sd          # жақ пен мойынның арасындағы жіңішке тамақ
    f = np.minimum(f, np.maximum(horn(Q), .012 - P[..., 1]))
    if not wings: return f
    s, e, w, t = V(.20, 1.74, -.34), V(1.05, 2.02, -.08), V(1.95, 2.10, -.53), V(2.85, 2.05, -.42); f = E(f, (.215, 1.68, -.26), (.125, .20, .28), .08); f = smin(f, rcone(Q, s, e, .155, .066), .10); f = smin(f, rcone(Q, e, w, .066, .048), .03); return smin(f, rcone(Q, w, t, .046, .015), .02)
def tone(v, n):          # тұяғы, тізесі, тұмсығы, құлағының ұшы қою
    y = v[:, 1]; d = v - O_; u = d @ U_; leg_ = np.abs(v[:, 0]) < .5; up = leg_ & (y > 1.75) & (v[:, 2] < -.9); return np.maximum(np.where(leg_, np.where(y < .135, 1., .55 * ss(.95, .30, y)), 0), np.where(up, np.maximum(np.maximum(.46 * ss(.46, .70, u), .6 * ss(2.66, 2.76, y)), .42 * ss(2.58, 2.63, y) * ss(.35, .75, -n[:, 2])), 0))
def ban(n):
    if n[:-1] == "arm": return lambda v: np.abs(v[:, 0]) < .20
    if n in ("neck", "nape", "chest"): return lambda v: ((v - O_) @ U_ > .05) & ((v - O_) @ W_ > -.255)          # жағы мойнымен бірге созылмайды
    if n == "head" or n[:-1] == "ear": return lambda v: ((v - O_) @ W_ < -.265) & ((v - O_) @ U_ > -.02)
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
        t = lo + (hi - lo) * (np.arange(n) + r.uniform(-.4, .4, n)) / max(n - 1, 1); t = np.clip(t, 0, 1); s = np.array([side(i) for i in range(n)], float); p = top(t); p[:, 0] = s * .010; p[:, 1] += .003; short = .58 + .42 * ss(.0, .20, t); bk = 1 - ss(.02, .26, t); P, N = fall(rig, p, np.stack([s * (1.0 - .5 * bk), .35 + 0 * t, .25 + .2 * t + .9 * bk], 1), L(t) * short * r.uniform(.85, 1.15, n), np.stack([0 * t, 0 * t - .62, .15 - .12 * ss(.05, .60, t) + .38 * bk], 1), 15, off, wave, r, trunk); out.append(strip(rig, P, N, r.uniform(*wd, n), r.integers(*col, n), neck, r, shade, k))
    for s in (1, -1): lay(20, lambda t: .46 + .16 * np.sin(t * 3.1), (.13, .17), (0, 2), .020, (.010, 1.2), lambda i: s, .62)          # астыңғы қалың қабаты
    lay(70, lambda t: .68 + .22 * np.sin(t * 2.9), (.10, .15), (0, 2), .042, (.028, 1.7), lambda i: 1 if i % 3 else -1, .88); lay(52, lambda t: .60 + .26 * np.sin(t * 2.8), (.06, .10), (1, 3), .064, (.034, 2.0), lambda i: 1 if i % 3 else -1, 1.)
    for n, L, wd, off, sh in ((9, .35, (.048, .070), .006, .66), (14, .41, (.026, .044), .013, .85), (12, .46, (.014, .026), .022, 1.)):          # кекілі: қалың, толқынды, көзінен төмен түседі
        x = r.uniform(-1, 1, n) * .028; c = H(0, .020, .092); p = np.stack([x, 0 * x + c[1], 0 * x + c[2]], 1); P, N = fall(rig, p, np.stack([x * 4, .10 + 0 * x, -.75 + 0 * x], 1), np.full(n, L) * r.uniform(.72, 1.15, n), (0, -.62, -.01), 14, off, (.019, 1.7), r); out.append(strip(rig, P, N, r.uniform(*wd, n), r.integers(0, 3, n), bones(["head"]), r, sh, k))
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
    R_ = Rig(B); st = 1.5 if FAST else 1.; S = [skin(R_, [((-.42, -.05, -1.35), (.42, 2.75, 1.30), .0125 * st, 30000, "body"), ((.10, -.02, -.75), (.36, 1.00, 1.10), .0070 * st, 15000, "leg"), ((-.36, -.02, -.75), (-.10, 1.00, 1.10), .0070 * st, 15000, "leg"), ((-.17, 1.74, -1.68), (.17, 2.78, -.78), .0060 * st, 22000, "head"), ((.38, 1.70, -.72), (2.95, 2.20, .16), .018 * st, 2200, "wing"), ((-2.95, 1.70, -.72), (-.38, 2.20, .16), .018 * st, 2200, "wing")])]
    W = wings(R_); S += W + [down(R_, S[0]), hair(R_), fetlock(R_)]; pk.add("pyraq", S, bones=R_.meta()); say("пырақ", [len(q[5]) for q in S])
    if FAST: pk.add("pyraq_far", S, bones=R_.meta()); return
    far = skin(R_, [((-.42, -.05, -1.75), (.42, 2.78, 1.30), .026, 6400, "all"), ((.38, 1.70, -.72), (2.95, 2.20, .16), .03, 500, "wing"), ((-2.95, 1.70, -.72), (-.38, 2.20, .16), .03, 500, "wing")]); pk.add("pyraq_far", [far] + W + [S[3], hair(R_, 2), fetlock(R_, 3)], bones=R_.meta())          # алыстан
if __name__ == "__main__":          # жал мен құйрықтың суреті: төрт баған, қалыңнан сирекке, айдаһардікінен жіңішке тал
    from shash import picture; c = (.62, .62, .62); picture(str(DATA / "atjal.webp"), c, 31, [(0, c), (1, c)])
