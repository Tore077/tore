"""Айдаһардың ұсақ бітімі: мойын сіңірі, терінің қатпары, қабырғасы, бірінің үстіне бірі жатқан нағыз қабыршақ, бауырының тақтасы.
drakes.py шақырады. Өлшемнің бәрі wyrm.py дегі бастапқы денеде беріледі, созуды drakes.Warp өзі жасайды.
Әр түрдің мінезі FLESH кестесінде: функция (P, s, th, r) алып, терінің қай жері қанша көтерілетінін қайтарады.
  s   бастан құйрыққа дейінгі жол, метр (мойын 0..3.6, кеуде 4.4, жамбас 6.9, құйрық ұшы 14.9)
  th  омыртқадан айналу бұрышы: 0 жотасы, pi/2 бүйірі, pi бауыры
UV.x: ойықтың тереңдігі (0 қатпардың түбі, 1 ашық жер). UV.y: 0 дене, 1 аяқ пен қол (қабыршағы төмен қарайды), 2..3 қабыршақ (түбінен ұшына)"""
from common import *
import hashlib
from scipy.ndimage import map_coordinates
from scipy.spatial import cKDTree
from wyrm import V, BONES, smin, rcone, ell, surf, grad, thin, body, weights
NAMES = list(BONES); BI = {n: i for i, n in enumerate(NAMES)}; PI = math.pi
_lat = np.random.default_rng(77).random((4, 32, 32, 32)).astype("f4")
def noise(P, f, k=0): return map_coordinates(_lat[k], np.moveaxis(np.asarray(P) * f, -1, 0) % 32, order=1, mode="grid-wrap") * 2 - 1
gauss = lambda x, w: np.exp(-(x / w) ** 2)
#  ---------------------------------------------------------------- дененің осі
CL = np.array([(0, 1.55, -4.72), (0, 1.46, -4.05), (0, 1.22, -3.42), (0, .88, -2.8), (0, .52, -2.2), (0, .20, -1.4), (0, .05, -.6), (0, 0, .5), (0, -.02, 1.9)] + [tuple(BONES[f"tail{i}"][2]) for i in range(7)], "f8")
SEG = np.linalg.norm(np.diff(CL, axis=0), axis=1); SS_ = np.concatenate([[0], np.cumsum(SEG)]); TAN = np.diff(CL, axis=0) / SEG[:, None]
def axis(s):
    """s жеріндегі ось нүктесі мен бағыты (артқа қарай)."""
    s = np.asarray(s, "f8"); c = np.stack([np.interp(s, SS_, CL[:, k]) for k in range(3)], -1); m = (SS_[1:] + SS_[:-1]) / 2; t = np.stack([np.interp(s, m, TAN[:, k]) for k in range(3)], -1); return c, t / np.linalg.norm(t, axis=-1, keepdims=True)
def frame(P):
    """Нүктенің (s, th, r) орны."""
    best = np.full(P.shape[:-1], 1e9); S, U = np.zeros_like(best), np.zeros_like(best)
    for i in range(len(SEG)):
        q = P - CL[i]; t = np.clip(q @ TAN[i], 0, SEG[i]); w = q - t[..., None] * TAN[i]; d = (w ** 2).sum(-1); m = d < best; best = np.where(m, d, best); S = np.where(m, SS_[i] + t, S); U = np.where(m, w[..., 1] * TAN[i][2] - w[..., 2] * TAN[i][1], U)
    return S, np.arctan2(np.abs(P[..., 0]), U), np.sqrt(best)
def trunk(P):
    """Аяқ пен қанатсыз дене: қабыршақ осының бетіне қойылады."""
    x = np.abs(P[..., 0]); Q = np.stack([x, P[..., 1], P[..., 2]], -1); f = ell(Q, V(0, .12, -.66), (.74, .84, 1.30)); f = smin(f, ell(Q, V(0, -.02, .55), (.58, .62, 1.3)), .35); f = smin(f, ell(Q, V(0, -.02, 1.35), (.56, .62, .95)), .3); f = smin(f, ell(Q, V(0, -.34, -.80), (.34, .50, .95)), .3); f = smin(f, ell(Q, V(.50, .42, -.70), (.42, .40, .66), .2), .25); f = smin(f, ell(Q, V(.44, -.16, -.86), (.34, .52, .60)), .22)
    nk = [V(0, .22, -1.35), V(0, .52, -2.2), V(0, .88, -2.8), V(0, 1.22, -3.42), V(0, 1.46, -4.05), V(0, 1.55, -4.72)]; nr = [.60, .44, .375, .33, .30, .27]
    for i in range(5): f = smin(f, rcone(Q, nk[i], nk[i + 1], nr[i], nr[i + 1], (.82, 1.05)), .16)
    tl = [V(0, -.02, 1.9)] + [BONES[f"tail{i}"][2] for i in range(7)]; tr = [.50, .385, .30, .225, .165, .115, .070, .018]
    for i in range(7): f = smin(f, rcone(Q, tl[i], tl[i + 1], tr[i], tr[i + 1], (.88, 1.05)), .10)
    return f
#  ---------------------------------------------------------------- түрлердің еті мен терісі
def cables(s, th, L):
    """Мойынның сіңірі: иектің астынан иыққа қарай созылған жуан жолдар. L: (бұрышы, ені, биіктігі, қиғаштығы)"""
    h = 0.; m = ss(.05, .5, s) * ss(4.3, 3.1, s)
    for j, (a, w, k, sl) in enumerate(L): h = h + k * gauss(th - (a + sl * (s - 1.8) + .05 * np.sin(s * 2.3 + j * 1.9)), w)
    return h * m
def pleats(x, k=.35): return 1 - np.abs(np.sin(PI * x)) ** k          # жіңішке терең сызық: 1 сызықтың түбі
def common_flesh(P, s, th, r, old=0.):
    """Бәріне ортақ: омыртқа түйіндері, қабырға, аяқ-қолдың бұлшық еті, майда бұдыр."""
    Q = np.stack([np.abs(P[..., 0]), P[..., 1], P[..., 2]], -1); h = .022 * gauss(th, .22) * (.5 + .5 * np.cos(2 * PI * s / .34)) * ss(12, 9, s)
    rib = (.5 + .5 * np.cos(2 * PI * (s + .30 * th) / .31)) ** 1.6; h = h + (.016 + .016 * old) * (rib - .4) * ss(4.0, 4.6, s) * ss(6.9, 6.1, s) * ss(.6, 1.0, th) * ss(2.6, 2.1, th)
    limb = ss(.62, .95, Q[..., 0]); st = np.stack([Q[..., 0] * .5, Q[..., 1] * 1.6, Q[..., 2] * 1.6], -1); fin = ss(1.9, 1.3, Q[..., 0]); h = h + limb * (.2 + .8 * fin) * (.016 * noise(st, 3.4, 1) + .010 * noise(Q, 8., 2))          # саусағы жіңішке: бұдыры аз
    return h + (.15 + .85 * fin) * ((.008 + .006 * old) * noise(Q, 5., 0) + .006 * noise(Q, 10.5, 3))
def ulan_flesh(P, s, th, r):
    """Қарт: арық, қабырғасы білініп тұр, тамағының терісі салбыраған, мойны сіңірлі."""
    h = common_flesh(P, s, th, r, 1.) + cables(s, th, [(.62, .13, .040, .06), (1.10, .15, .055, .10), (1.62, .13, .045, .13), (2.12, .15, .050, .10)])
    n = noise(np.stack([s * 1.3, th * 1.2, s * 0], -1), 1.0, 1); h = h - .030 * pleats((s + .10 * n + .16 * np.sin(th * 2.2)) / .185) * ss(1.45, 2.2, th) * ss(.0, .3, s) * ss(4.1, 3.3, s)          # тамақтың көлденең қатпары
    return h - .016 * pleats((s * .75 + th * .55 + .16 * n) / .24) * ss(.3, .7, th) * ss(1.7, 1.2, th) * ss(3.0, 3.6, s) * ss(4.9, 4.3, s)          # иықтың алдындағы қиғаш қатпар
def dewlap(P, s, th, r, a, b, depth):
    """Тамақтан салбыраған жұқа тері."""
    dn = -np.cos(th) * r; q = np.clip((s - a) / (b - a), 0, 1); D = depth * np.sin(PI * q ** .85) ** .7 * (1 + .13 * np.sin(s * 7.3) + .06 * np.sin(s * 17. + 1)); R = .30 + .10 * ss(1.5, 3.6, s); wv = .040 * np.sin(s * 6.1) * ss(R, R + depth, dn); return np.maximum(np.abs(P[..., 0] - wv) - (.040 + .05 * ss(R + .15, R - .1, dn)), dn - R - D) + (D < .02) * .2
def lids(P, c, R, H=(.050, .046), wide=.105, tilt=.18, th=.015):
    """Қабақ: көз алмасын орап тұрған жұқа қабық, ортасы бадам пішінді ойық. H: үсті мен астының ашылуы."""
    q = P - np.array(c); z, y = q[..., 2], q[..., 1] - tilt * q[..., 2]; e = np.clip(1 - (z / wide) ** 2, 0, 1) ** .75; op = np.where(y > 0, H[0], H[1]) * e - np.abs(y); return np.maximum(np.abs(np.linalg.norm(q, axis=-1) - R - th) - th, op)
def fire_flesh(P, s, th, r):
    """Қуатты: мойны жуан сіңірлі, кеудесі бұлшық етті, терісі сом."""
    return common_flesh(P, s, th, r) + cables(s, th, [(.55, .17, .050, .05), (1.15, .19, .060, .12), (1.80, .18, .050, .10)]) - .016 * pleats((s + .2 * np.sin(th * 2)) / .26) * ss(1.7, 2.3, th) * ss(.1, .4, s) * ss(4.1, 3.3, s)
def ice_flesh(P, s, th, r):
    """Сұңғақ: терісі тартылған, сіңірі жіңішке, қатпары аз."""
    return .7 * common_flesh(P, s, th, r) + cables(s, th, [(.75, .09, .026, .04), (1.25, .08, .024, .07), (1.75, .09, .024, .06)])
def stone_flesh(P, s, th, r):
    """Пілдей: терісі қалың, ірі қатпарлы, буыны салбыраған."""
    n = noise(np.stack([s * 1.1, th, s * 0], -1), 1.0, 1); limb = ss(.55, .85, np.abs(P[..., 0])); return 1.5 * common_flesh(P, s, th, r) - .040 * pleats((s + .12 * n + .10 * np.sin(th * 3)) / .34, .5) * ss(.7, 1.4, th) * ss(.0, .4, s) * ss(7.2, 6.4, s) - .022 * limb * pleats((P[..., 1] + .06 * n) / .21, .5) * (P[..., 1] < .1)
def wood_flesh(P, s, th, r):
    """Діңдей: бойлай есілген, түйінді."""
    a = np.sin(th * 7 + s * 1.9 + 1.2 * noise(np.stack([s, th, s * 0], -1), .9, 2)); return common_flesh(P, s, th, r) + .020 * a * ss(.1, .5, s) * ss(9.5, 7.5, s) + cables(s, th, [(1.0, .13, .040, .16), (1.7, .13, .036, .14)])
def steppe_flesh(P, s, th, r):
    """Жүйріктей: құрғақ, бұлшық еті бедерлі, терісі жұқа."""
    return 1.15 * common_flesh(P, s, th, r) + cables(s, th, [(.9, .14, .036, .08), (1.5, .13, .034, .09)])
def bala_flesh(P, s, th, r):
    """Балапан: терісі жұмсақ, бұлшық еті жоқ, бауыры мен тамағында майда қатпар."""
    return .45 * common_flesh(P, s, th, r) - .012 * pleats((s + .1 * np.sin(th * 2)) / .30, .5) * ss(1.3, 2.0, th) * ss(.1, .4, s) * ss(4.1, 3.3, s)
FLESH = {"bala": bala_flesh, "ulan": ulan_flesh, "fire": fire_flesh, "ice": ice_flesh, "stone": stone_flesh, "wood": wood_flesh, "steppe": steppe_flesh}
def flesh(kind, base=body):
    fl = FLESH[kind]
    def f(P):
        P = np.asarray(P, "f8"); d = base(P); m = np.abs(d) < .30
        if not m.any(): return d
        Q = P[m]; s, th, r = frame(Q); e = d[m]
        if kind == "ulan": e = smin(e, dewlap(Q, s, th, r, .25, 3.1, .34), .10)
        d[m] = e - fl(Q, s, th, r) * ss(.30, .12, np.abs(d[m])); return d
    return f
def cavity(kind, v):
    """Қатпардың түбі ме, ашық жер ме: көтерілуін айналасымен салыстырады."""
    s, th, r = frame(v); h = FLESH[kind](v, s, th, r); T = cKDTree(v); _, j = T.query(v, 24); return np.clip(.62 + (h - h[j].mean(1)) / .030, 0, 1)
#  ---------------------------------------------------------------- қабыршақ
#            көлденеңі, бойы, биіктігі, ұшына жақындығы
PLATE = np.array([(-.55, 0, -.6, 0), (0, 0, -.45, 0), (.55, 0, -.6, 0), (-1, .42, -.25, .62), (0, .42, .70, .30), (1, .42, -.25, .62), (-.66, .80, .05, .85), (0, .82, 1., .62), (.66, .80, .05, .85), (0, 1.12, .62, 1.)])
PT = np.array([(0, 1, 4), (0, 4, 3), (1, 2, 5), (1, 5, 4), (3, 4, 7), (3, 7, 6), (4, 5, 8), (4, 8, 7), (6, 7, 9), (7, 8, 9)])
def plates(p, n, d, w, l, h, R, b, wt, be):
    """Қабыршақтар: p түбі, n сыртқа, d артқа, w ені, l бойы, h биіктігі, R беттің қисықтық радиусы."""
    n = n / np.linalg.norm(n, axis=1, keepdims=True); d = d - n * (d * n).sum(1, keepdims=True); d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9); sd = np.cross(d, n); N_ = len(p); u, v, z, t = PLATE.T; x = u[None] * w[:, None] / 2; y = v[None] * l[:, None]
    P = p[:, None] + sd[:, None] * x[..., None] + d[:, None] * y[..., None] + n[:, None] * (z[None] * h[:, None] - x ** 2 / (2 * R[:, None]))[..., None]; I = (PT[None] + np.arange(N_)[:, None, None] * 10).reshape(-1, 3); P = P.reshape(-1, 3); f = np.cross(P[I[:, 1]] - P[I[:, 0]], P[I[:, 2]] - P[I[:, 0]]); nn = np.repeat(n, 10, 0); I = I if (f * nn[I[:, 0]]).sum() > 0 else I[:, ::-1]
    return P, nn, np.stack([np.ones(N_ * 10), 2 + np.tile(t, N_)], 1), np.repeat(be, 10), I, np.repeat(b, 10, 0), np.repeat(wt, 10, 0)
def cast(fn, s, th, sx):
    """Осьтен th бағытына сәуле жібереміз: терінің бетіндегі нүктені табамыз."""
    c, t = axis(s); o = np.stack([np.sin(th) * sx, t[:, 2] * np.cos(th), -t[:, 1] * np.cos(th)], 1); R = np.linspace(.004, 1.25, 72); F = fn(c[:, None] + o[:, None] * R[None, :, None]); k = np.argmax(F > 0, 1); k = np.maximum(k, 1); i = np.arange(len(s)); a, b = F[i, k - 1], F[i, k]; r = R[k - 1] + (R[k] - R[k - 1]) * np.clip(-a / np.where(np.abs(b - a) < 1e-9, 1, b - a), 0, 1); return c + o * r[:, None], r, t
def rows(kind, cfg, seed=5):
    """Жотадан бүйірге дейін қатар-қатар қабыршақ."""
    rg = np.random.default_rng(seed); tr = flesh(kind, trunk); full = flesh(kind); S, TH, W, X_ = [], [], [], []; s, j = cfg["from"], 0
    q = np.linspace(.02, 14.6, 240); rad = cast(tr, q, q * 0 + 1.2, 1)[1]
    while s < cfg["to"]:
        n = cfg["n"] if s < 7.4 else cfg["nt"]; w = 2 * PI * np.interp(s, q, rad) / n; w = max(w, .030); lim = np.interp(s, *cfg["lim"]); k = np.arange(-n // 2, n // 2 + 1) + .5 * (j % 2); th = k * 2 * PI / n; th = th[np.abs(th) < lim]; S += [s + rg.normal(0, .05 * w, len(th))]; TH += [th + rg.normal(0, .04 * 2 * PI / n, len(th))]; W += [np.full(len(th), w)]; X_ += [ss(lim, lim - .5, np.abs(th))]; s += w * cfg["step"]; j += 1
    s, th, w, ed = map(np.concatenate, (S, TH, W, X_)); p, r, t = cast(tr, s, np.abs(th), np.where(th < 0, -1, 1)); ok = full(p) > -.012; ok &= rg.random(len(s)) > cfg.get("lost", 0.); p, s, th, w, ed, t, r = (x[ok] for x in (p, s, th, w, ed, t, r)); n = grad(tr, p, .035); at = np.abs(th); big = 1 + cfg["back"] * gauss(at, .55); w = w * rg.uniform(.92, 1.10, len(s)) * (.72 + .28 * ed)
    b, wt = weights(p); d = t + rg.normal(0, .05, t.shape); say("  қабыршақ", len(p)); return plates(p - n * .004, n, d, w * 1.16 * big ** .5, w * cfg["len"] * big, w * cfg["lift"] * big * (.45 + .55 * ed) * rg.uniform(.75, 1.25, len(s)), np.maximum(r, .05), b, wt, .55 * ss(1.5, 2.4, at))
def scatter(v, n, want, gap, dirn, bones=None, w8=None, seed=9, lift=.26, ln=1.45, asp=1.05, be=0.):
    """Аяқ, қол, бас: шашыраңқы қабыршақ. gap: көршісіне дейінгі арақашықтық (нүкте сайын)."""
    rg = np.random.default_rng(seed); ix = np.nonzero(want)[0]; rg.shuffle(ix); keep = []; T = cKDTree(v[ix]); dead = np.zeros(len(ix), bool)
    for q, i in enumerate(ix):
        if dead[q]: continue
        keep.append(i); dead[T.query_ball_point(v[i], gap[i])] = True
    k = np.array(keep); g = gap[k]; say("  шашыраңқы", len(k)); return plates(v[k] - n[k] * .003, n[k], dirn[k] + rg.normal(0, .06, (len(k), 3)), g * asp * 1.12 * rg.uniform(.9, 1.1, len(k)), g * ln * rg.uniform(.9, 1.1, len(k)), g * lift * rg.uniform(.7, 1.3, len(k)), np.full(len(k), .35) if np.ndim(be) == 0 else np.full(len(k), .35), bones[k], w8[k], np.full(len(k), be) if np.ndim(be) == 0 else be[k])
def scutes(kind, a, b, half, w, lift=.028, m=9):
    """Бауырдың көлденең тақталары: бірі екіншісінің астынан шығады."""
    tr = flesh(kind, trunk); full = flesh(kind); s = np.arange(a, b, w); q = np.linspace(-1, 1, m); prof = ((-.10, -.012), (.35, .55), (.90, 1.), (1.12, .15)); P, U, I, BE = [], [], [], []
    for i, s0 in enumerate(s):
        hf = np.interp(s0, *half); o = len(P) * m
        for (v, z) in prof: th = PI - np.abs(q) * hf; pt, r, _ = cast(tr, np.full(m, s0 + v * w), th, np.where(q < 0, -1, 1)); c, _ = axis(np.full(m, s0 + v * w)); out = (pt - c) / np.linalg.norm(pt - c, axis=1, keepdims=True); pt = pt + out * (lift * z * (1 - .75 * np.abs(q) ** 3) - .02 * np.abs(q)[:, None][:, 0] ** 6)[:, None]; P.append(pt); U.append(np.stack([np.ones(m), 2 + np.clip(np.maximum(v * .8, np.abs(q) ** 4 * .7), 0, 1)], 1)); BE.append(np.ones(m))
        for y in range(len(prof) - 1):
            for x in range(m - 1): e = o + y * m + x; I += [(e, e + 1, e + m), (e + 1, e + m + 1, e + m)]
    P, U, I, BE = np.vstack(P), np.vstack(U), np.array(I), np.concatenate(BE); cen, _ = axis(np.interp(P[:, 2], CL[:, 2], SS_)); f = np.cross(P[I[:, 1]] - P[I[:, 0]], P[I[:, 2]] - P[I[:, 0]]); out = P[I[:, 0]] - cen[I[:, 0]]; I = I if (f * out).sum() > 0 else I[:, ::-1]; ok = full(P) > -.03; I = I[ok[I].any(1)]; b_, w_ = weights(P); n = P - cen; n /= np.linalg.norm(n, axis=1, keepdims=True); say("  бауыр тақтасы", len(s)); return P, n, U, BE, I, b_, w_
#  ---------------------------------------------------------------- жал мен сақал
def locks(C, nrm, wd, seed=3, shade=(.62, 1.)):
    """Тұтамдар: C[m,k,3] жолдары бойымен жатқан шаш суретті тасма. Қайтарады: (p, n, uv, түс, индекс)"""
    from shash import ribbon
    r = np.random.default_rng(seed); m, k = C.shape[:2]; col = r.choice(4, m, p=(.34, .30, .24, .12)); v, n, u, t = ribbon(C, nrm, wd, r, col, .16); q = np.repeat(r.uniform(*shade, m), k * 3) * np.tile(np.repeat(np.interp(np.linspace(0, 1, k), (0, .35, 1), (.55, 1, 1)), 3), m); return v, n, u, np.stack([q * 0 + .5, q * 0 + .5, q * 0 + .5, np.clip(q, 0, 1)], 1), t
def mane(kind, m, a, b, L, spread=.42, fall=1.25, low=2.0, bk=.80, wide=.16, seed=8, lift=.10, k=14, lie=False):
    """Жал: жотадан шығып, мойынның екі жағына төгіледі. a..b қай жерінен қай жеріне дейін. lie: арыстандікіндей мойынды түгел жауып, артқа тегіс жатады."""
    rg = np.random.default_rng(seed); fl = flesh(kind, trunk); s0 = a + (b - a) * np.sort(rg.random(m)); side = np.where(rg.random(m) < .5, -1., 1.); t0 = rg.uniform(0, spread, m) if lie else np.abs(rg.normal(0, spread * .5, m)); l = np.interp((s0 - a) / (b - a), *L) * rg.uniform(.7, 1.15, m); t = np.linspace(0, 1, k); end = np.clip(t0 + fall * rg.uniform(.45, 1.1, m), 0, low); s = s0[:, None] + l[:, None] * bk * t; th = t0[:, None] + (end - t0)[:, None] * t ** 1.25 + (.05 if lie else .10) * np.sin(t * (4 if lie else 7) + rg.uniform(0, 6, (m, 1))) * t; p, r, _ = cast(fl, s.ravel(), th.ravel(), np.repeat(side, k)); c, _ = axis(s.ravel()); o = p - c; o /= np.linalg.norm(o, axis=1, keepdims=True); up = lift * rg.uniform(.4, 1.5, (m, 1)) * np.clip((s0 - a) / .8, .25, 1)[:, None] * (ss(0, .45, t) * (1 - .45 * t) if lie else np.sin(PI * np.clip(t * .92 + .04, 0, 1))) + .010; C = (p + o * up.ravel()[:, None]).reshape(m, k, 3); C[:, 1:-1] = C[:, 1:-1] * .5 + (C[:, 2:] + C[:, :-2]) * .25; w = wide * rg.uniform(.7, 1.3, (m, 1)) * np.interp(t, (0, .25, .7, 1), (.55, 1, .85, .35)); q = locks(C, o.reshape(m, k, 3), w, seed); return q + weights(q[0], ["neck4", "neck3", "neck2", "neck1", "neck0", "chest", "spine", "root"] + [f"tail{i}" for i in range(7)])
def beard(m, root, L, bone, back=.45, wide=.13, seed=4, k=11):
    """Сақал: root(q) -> түбі мен бағыты, төмен қарай салбырап, артқа сәл иіледі."""
    rg = np.random.default_rng(seed); p, d = root(rg, m); l = L(p, rg); t = np.linspace(0, 1, k)[None, :, None]; d = d / np.linalg.norm(d, axis=1, keepdims=True); g = V(0, -1, back); C = p[:, None] + l[:, None, None] * (d[:, None] * (t - t * t * .5) + g * (t * t * .55)); ph = rg.uniform(0, 6, (m, 1)); C[..., 0] += l[:, None] * .05 * t[..., 0] * np.sin(t[..., 0] * 6 + ph); C[..., 2] += l[:, None] * .045 * t[..., 0] * np.sin(t[..., 0] * 5 + ph * 1.7); n = np.stack([np.sign(p[:, 0]) * .8 + rg.normal(0, .5, m), np.zeros(m), rg.normal(-.3, .5, m)], 1); n /= np.linalg.norm(n, axis=1, keepdims=True); w = wide * rg.uniform(.7, 1.3, (m, 1)) * np.interp(t[0, :, 0], (0, .3, .75, 1), (.6, 1, .8, .3)); q = locks(C, np.repeat(n[:, None], k, 1), w, seed); z = len(q[0]); return q + (np.tile([BI[bone], 0, 0, 0], (z, 1)), np.tile([1., 0, 0, 0], (z, 1)))
def sheaf(L):
    o = 0; T = []
    for q in L: T.append(q[4] + o); o += len(q[0])
    return [np.concatenate([q[j] for q in L]) for j in range(4)] + [np.vstack(T)] + [np.concatenate([q[j] for q in L]) for j in (5, 6)]
#  ---------------------------------------------------------------- ұсақ қабыршақтың суреті
def tile(n=(15, 18), seed=4, N=1024):
    """Кесірткенің терісіндей: дөңес, арасы ойық, ұшы (v өскен жағы) сәл көтеріңкі. RGBA: нормаль xy, биіктік, реңк."""
    from tiles import pn; from PIL import Image
    r = np.random.default_rng(seed); c, w = n; j, i = np.mgrid[0:w, 0:c]; pt = np.stack([((i + .5 * (j % 2)) / c + r.normal(0, .010, i.shape)) % 1, ((j + .5) / w + r.normal(0, .009, i.shape)) % 1], -1).reshape(-1, 2); y, x = np.mgrid[0:N, 0:N].astype("f8") / N; q = np.stack([(x + pn(7, 3, 2) * .006) % 1, (y + pn(7, 4, 2) * .006) % 1], -1).reshape(-1, 2); T = cKDTree(pt, boxsize=1.); d, k = T.query(q, 3); sz = r.uniform(.86, 1.14, len(pt)); d = d / sz[k]; o = np.argsort(d, 1); d = np.take_along_axis(d, o, 1); k = np.take_along_axis(k, o, 1); g = 1 / c
    dv = ((q - pt[k[:, 0]]) + .5) % 1 - .5; e = (d[:, 1] - d[:, 0]) / g; h = np.clip(e / .62, 0, 1); h = 1 - (1 - h) ** 2.6; h = h * (.74 + .55 * dv[:, 1] / g) + .10 * np.exp(-(dv[:, 0] / g / .10) ** 2) * h; h = h.reshape(N, N).astype("f4") + pn(70, 5, 3) * .05 + pn(24, 6, 2) * .05; gx, gy = ((np.roll(h, -1, a) - np.roll(h, 1, a)) * 11. for a in (1, 0)); z = 1 / np.sqrt(gx * gx + gy * gy + 1); lum = np.clip(.5 + (r.random(len(pt))[k[:, 0]].reshape(N, N) - .5) * .55 + pn(9, 8, 4) * .16, 0, 1)
    Image.fromarray((np.stack([.5 - gx * z * .5, .5 - gy * z * .5, np.clip(h / np.quantile(h, .995), 0, 1), lum], -1) * 255).astype("u1"), "RGBA").save(DATA / "qabyr.webp", quality=94, alpha_quality=94, method=4, exact=True); say("qabyr.webp")
#  ---------------------------------------------------------------- бәрін жинау
def grow(kind, lod, cfg, head, jaw, face):
    """Терінің бәрі бір бетте: дене, бас, қабыршақ. Қайтарады: (p, n, uv, түс, индекс, сүйек, салмақ) бастапқы өлшемде."""
    G0 = np.random.default_rng(1); A_, B_ = G0.uniform((-1.4, -2.4, -4.9), (1.4, 1.6, 9.), (30000, 3)), G0.uniform((-.5, .95, -6.6), (.5, 2.1, -4.3), (30000, 3)); fp = b"".join(np.round(q, 4).astype("f4").tobytes() for q in (flesh(kind)(A_), head(B_), jaw(B_), face(B_)))
    key = pathlib.Path(f"/tmp/qabyr/{kind}_{hashlib.md5(fp + str((lod, kind, 2)).encode()).hexdigest()[:10]}.npz"); key.parent.mkdir(exist_ok=True); O = []
    if key.exists(): z = np.load(key); G = [(z[f"v{i}"], z[f"t{i}"], str(z["k"][i])) for i in range(len(z["k"]))]
    else:
        fl = flesh(kind); st = .032 if lod == 0 else .075; G = []; q = cfg.get('thin', 1) if lod == 0 else 9
        for lo, hi, st_, n, k in (((-1.42, -2.75, -5.0), (1.42, 2.2, 10.2), st, 64000, "body"), ((1.24, .1, -2.3), (11., 1.6, 4.7), st * 1.35, 15000, "body"), ((-11., .1, -2.3), (-1.24, 1.6, 4.7), st * 1.35, 15000, "body")): v, t = surf(fl, lo, hi, st_); v, t = thin(v, t, n // q); G.append((v, t, k)); say("  дене", len(t))
        for f, k, n in ((lambda P: head(P) - face(P), "head", 30000), (lambda P: jaw(P) - face(P), "jaw", 12000)): v, t = surf(f, (-.62, .85, -7.05), (.62, 2.3, -4.15), .0125 if lod == 0 else .036); v, t = thin(v, t, n // (10 if lod else q)); G.append((v, t, k)); say("  бас", len(t))
        np.savez(key, k=np.array([g[2] for g in G]), **{f"v{i}": g[0] for i, g in enumerate(G)}, **{f"t{i}": g[1] for i, g in enumerate(G)})
    for v, t, k in G:
        v = v.astype("f8"); fn = flesh(kind) if k == "body" else (lambda P, F=(head if k == "head" else jaw): F(P) - face(P)); n = grad(fn, v, .012); f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); t = np.where(((f * n[t[:, 0]]).sum(1) > 0)[:, None], t, t[:, ::-1])
        if k == "body": b, w = weights(v); be = ss(.15, -.75, n[:, 1]) * ss(1.2, .4, np.abs(v[:, 0])); cv = cavity(kind, v); lb = np.isin(b[:, 0], [i for i, x in enumerate(NAMES) if x[:-1] in ("thigh", "shin", "foot", "toe")]) * 1.
        else: b = np.tile([BI[k], 0, 0, 0], (len(v), 1)); w = np.tile([1., 0, 0, 0], (len(v), 1)); be = ss(.15, -.75, n[:, 1]); cv = np.clip(.62 + face(v) / .030, .30, 1); lb = np.zeros(len(v))
        O.append((v, n, np.stack([cv, lb], 1), be, t, b, w))
        if lod == 0 and cfg:
            Z = V(0, 0, 1.)
            if k == "body":
                bn = b[:, 0]; dr = np.array([(BONES[x][2] - BONES[x][1]) / np.linalg.norm(BONES[x][2] - BONES[x][1]) for x in NAMES])[bn]; L = np.isin(bn, [i for i, x in enumerate(NAMES) if x[:-1] in ("thigh", "shin", "foot", "arm", "fore")]); r_ = trunk(v) > .015; s0 = np.array([{"thigh": .105, "shin": .080, "foot": .062, "arm": .100, "fore": .082}.get(x[:-1], .1) for x in NAMES])[bn]; up = np.where(np.isin(bn, [BI[x] for x in ("armL", "armR", "foreL", "foreR")]), n[:, 1] > -.15, True)
                if (L & r_).any(): O.append(scatter(v, n, L & r_ & up, s0 * cfg.get("limb", 1.), dr, b, w, lift=cfg["lift"] * .85))
            else:
                want, gap = cfg["face"](v, n, k); O.append(scatter(v, n, want, gap, np.tile(Z, (len(v), 1)) + n * 0, b, w, lift=cfg.get("flift", .22), be=be))
    if lod == 0 and cfg: O.append(rows(kind, cfg)); O += [scutes(kind, *q) for q in cfg.get("belly", ())]
    o = 0; T = []
    for q in O: T.append(q[4] + o); o += len(q[0])
    P, N_, U = (np.vstack([q[j] for q in O]) for j in range(3)); C = np.concatenate([N_ * .5 + .5, np.concatenate([q[3] for q in O])[:, None]], 1); T = np.vstack(T); say(kind, lod, "тері", len(T), "үшбұрыш"); return P, N_, U, C, T[:, ::-1], np.vstack([q[5] for q in O]).astype("i4"), np.vstack([q[6] for q in O]).astype("f4")
