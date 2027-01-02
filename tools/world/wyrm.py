"""Айдаһардың негізгі денесі. Дене тегіс біріккен пішіндерден құралады, сүйегі бар.
FOUR: төрт аяқ пен иықтың үстінен шығатын бөлек екі қанат. Біздің айдаһарлардың бәрі осындай (drakes.py осыдан алады).
Бұл файл өзі іске қосылса, жау вивернді жасайды: екі аяғы бар, қолының орнына қанат. Айдаһар мен виверннің айырмасы осы.
Осьтер Godot-тағыдай: алға -Z, жоғары +Y. Ұзындығы 16 м, қанат құлашы 20 м."""
from common import *
from skimage.measure import marching_cubes
from meshio import Pack
FOUR = __name__ != "__main__" and not os.environ.get("EKI")          # EKI: jau.py екі аяқты негізді сұрайды
V = lambda *a: np.array(a, "f8")
#  сүйек: (ата-анасы, басы, ұшы)
BONES = {"root": (None, V(0, 0, 1.2), V(0, .05, .3)), "spine": ("root", V(0, .05, .3), V(0, .12, -.7)), "chest": ("spine", V(0, .12, -.7), V(0, .25, -1.55)), "neck0": ("chest", V(0, .25, -1.55), V(0, .52, -2.2)), "neck1": ("neck0", V(0, .52, -2.2), V(0, .88, -2.8)), "neck2": ("neck1", V(0, .88, -2.8), V(0, 1.22, -3.42)), "neck3": ("neck2", V(0, 1.22, -3.42), V(0, 1.46, -4.05)), "neck4": ("neck3", V(0, 1.46, -4.05), V(0, 1.55, -4.70)), "head": ("neck4", V(0, 1.55, -4.70), V(0, 1.42, -6.20)), "jaw": ("head", V(0, 1.36, -4.85), V(0, 1.18, -6.0)),
    "tail0": ("root", V(0, -.02, 2.0), V(0, -.10, 3.0)), "tail1": ("tail0", V(0, -.10, 3.0), V(0, -.15, 4.1)), "tail2": ("tail1", V(0, -.15, 4.1), V(0, -.16, 5.2)), "tail3": ("tail2", V(0, -.16, 5.2), V(0, -.13, 6.3)), "tail4": ("tail3", V(0, -.13, 6.3), V(0, -.09, 7.4)), "tail5": ("tail4", V(0, -.09, 7.4), V(0, -.04, 8.5)), "tail6": ("tail5", V(0, -.04, 8.5), V(0, 0, 9.9))}
HIP_, KNEE, ANK, FOOT_, TOE_ = V(.56, -.10, 1.25), V(.95, -1.12, .60), V(.90, -2.02, 1.62), V(.90, -2.62, 1.12), V(.90, -2.74, .50)
SHO, ELB, WRI = V(.62, .52, -.86), V(2.35, .92, -.06), V(4.50, 1.14, -1.42); FL = 1.16          # иық, шынтақ, білезік; FL: саусақтары бастапқы сызбадан қанша ұзын
if FOUR: SHO, ELB, WRI = V(.46, .80, -.52), V(2.18, 1.26, .28), V(4.32, 1.48, -1.08)          # қанаты арқасынан шығады, астында алдыңғы аяғына орын қалады
FSH, FEL, FWR, FPA, FTO = V(.60, -.28, -1.14), V(.98, -1.24, -.56), V(.93, -2.24, -1.04), V(.93, -2.62, -1.20), V(.93, -2.74, -1.82)          # алдыңғы аяғы: иық, шынтақ, білезік, алақан, саусақ
FRONT = ("f_thigh", "f_shin", "f_foot", "f_toe")
FING = {"fa": ((3.25, .10, -.20), (6.55, -.16, .90)), "fb": ((2.65, .02, 1.65), (4.95, -.26, 3.85)), "fc": ((1.45, -.10, 2.49), (2.55, -.38, 5.29)), "fd": ((.07, -.18, 2.63), (-.23, -.49, 5.53))}
for s, k in ((1, "L"), (-1, "R")):          # L: +X
    m = lambda v: V(s * v[0], v[1], v[2]); BONES |= {f"thigh{k}": ("root", m(HIP_), m(KNEE)), f"shin{k}": (f"thigh{k}", m(KNEE), m(ANK)), f"foot{k}": (f"shin{k}", m(ANK), m(FOOT_)), f"toe{k}": (f"foot{k}", m(FOOT_), m(TOE_)),
        f"arm{k}": ("chest", m(SHO), m(ELB)), f"fore{k}": (f"arm{k}", m(ELB), m(WRI)), f"thumb{k}": (f"fore{k}", m(WRI), m(WRI + V(.15, .14, -.60)))}
    for i, (n, (p, q)) in enumerate(FING.items()): w = WRI + V(-.03, -.02, .05) * i; p, q = WRI + V(*p) * FL, WRI + V(*q) * FL; BONES |= {n + k: (f"fore{k}", m(w), m(p)), n + "2" + k: (n + k, m(p), m(q))}
if FOUR:          # ең соңына қосылады: қалған сүйектердің нөмірі вивернмен бірдей қалады
    for s, k in ((1, "L"), (-1, "R")):
        J = [V(s * q[0], q[1], q[2]) for q in (FSH, FEL, FWR, FPA, FTO)]; BONES |= {n + k: ("chest" if i == 0 else FRONT[i - 1] + k, J[i], J[i + 1]) for i, n in enumerate(FRONT)}
NAMES = list(BONES); BI = {n: i for i, n in enumerate(NAMES)}
smin = lambda a, b, k: np.minimum(a, b) - np.maximum(k - np.abs(a - b), 0) ** 2 / (4 * k)
def rcone(P, a, b, ra, rb, sq=(1, 1)):     # екі ұшының жуандығы әр түрлі сүйір түтік; sq: x, y бойынша қысу
    q = np.array([1 / sq[0], 1 / sq[1], 1]); p, a, b = P * q, a * q, b * q; ab = b - a; t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1); return np.linalg.norm(p - a - t[..., None] * ab, axis=-1) - (ra + (rb - ra) * t)
def ell(P, c, r, rot=0.):
    d = P - c
    if rot: co, si = math.cos(rot), math.sin(rot); d = np.stack([d[..., 0], d[..., 1] * co - d[..., 2] * si, d[..., 1] * si + d[..., 2] * co], -1)
    r = np.asarray(r); k0 = np.linalg.norm(d / r, axis=-1); k1 = np.linalg.norm(d / r ** 2, axis=-1); return k0 * (k0 - 1) / np.maximum(k1, 1e-6)
NK = [V(0, .16, -1.30), V(0, .48, -2.2), V(0, .84, -2.8), V(0, 1.18, -3.42), V(0, 1.42, -4.05), V(0, 1.50, -4.68)]; NR = [.90, .70, .565, .46, .385, .32] if FOUR else [.84, .665, .555, .475, .405, .325]          # мойны кеудеден басталып, басына дейін біртіндеп жіңішкереді
def trunk(P):
    """Аяқ пен қанатсыз дене: терең кеуде, тартылған бел, жуан мойын. Қабыршақ осының бетіне қойылады."""
    x = np.abs(P[..., 0]); Q = np.stack([x, P[..., 1], P[..., 2]], -1); f = ell(Q, V(0, .04, -.66), (.90, 1.08, 1.32)); f = smin(f, ell(Q, V(0, .03, .55), (.56, .57, 1.3)) if FOUR else ell(Q, V(0, -.02, .55), (.58, .62, 1.3)), .35); f = smin(f, ell(Q, V(0, .02, 1.40), (.66, .70, 1.06) if FOUR else (.62, .66, .98)), .3); f = smin(f, ell(Q, *((V(0, -.48, -.86), (.42, .62, 1.10)) if FOUR else (V(0, -.58, -.98), (.42, .66, .96)))), .32)
    if FOUR: f = smin(f, ell(Q, V(.40, .62, -.46), (.42, .44, .84), .1), .25); f = smin(f, ell(Q, V(.50, -.10, -1.10), (.45, .80, .60), -.15), .22)          # қанаттың түбі жотада, жауырыны алдыңғы аяққа түседі
    else: f = smin(f, ell(Q, V(.52, .44, -.66), (.48, .46, .80), .2), .25); f = smin(f, ell(Q, V(.47, -.28, -1.12), (.45, .68, .70)), .20)
    for i in range(5): f = smin(f, rcone(Q, NK[i], NK[i + 1], NR[i], NR[i + 1], (.84, 1.06)), .20)
    tl = [V(0, -.02, 1.9)] + [BONES[f"tail{i}"][2] for i in range(7)]; tr = [.66, .575, .475, .37, .27, .185, .11, .022] if FOUR else [.57, .45, .35, .262, .19, .13, .078, .020]          # төрт аяқтының құйрығы түбінде бөксесіндей жуан
    for i in range(7): f = smin(f, rcone(Q, tl[i], tl[i + 1], tr[i], tr[i + 1], (.88, 1.05)), .12)
    return f
TOES4 = ((-.42, -.64, .135), (-.15, -.92, .152), (.15, -.92, .152), (.43, -.64, .135), (-.28, .32, .100))          # алдыңғы табаны: төрт саусақ, артында бір кішкентайы
HTOE = ((-.36, -.84, .150), (.02, -1.04, .168), (.40, -.82, .150), (.02, .58, .125)) if FOUR else ((-.26, -.72, .125), (.02, -.88, .140), (.30, -.70, .125), (.02, .50, .105))          # артқы табаны
def body(P):
    Q = np.stack([np.abs(P[..., 0]), P[..., 1], P[..., 2]], -1); f = trunk(P)
    u = 1.42 if FOUR else 1.          # төрт аяқтының артқы аяғы құстікіндей жіңішке емес
    a, b, c, d = HIP_, KNEE, ANK, FOOT_; f = smin(f, ell(Q, a * .62 + b * .38 + V(-.02, .02, .10), (.50, 1.02, .92) if FOUR else (.38, .82, .62), -.45), .22); f = smin(f, rcone(Q, a, b, (.62) if FOUR else .50, .290 * u), .16); f = smin(f, rcone(Q, b, c, .265 * u, .150 * u), .09); f = smin(f, ell(Q, b * .68 + c * .32 + V(.02, 0, .08), (.20 * u, .46 * u ** .4, .25 * u), -.75), .10); f = smin(f, ell(Q, b, (.23 * u, .22 * u, .22 * u)), .08); f = smin(f, rcone(Q, c, d, .150 * u, .160 * u), .06)          # саны ірі, балтыры етті, тобығы сом
    for dx, dz, l in HTOE: t = d + V(dx, -.11, dz); f = smin(f, rcone(Q, d, (d + t) / 2 + V(0, .05 if FOUR else .03, 0), .19 if FOUR else .155, l), .07); f = smin(f, rcone(Q, (d + t) / 2 + V(0, .03, 0), t, l, l * .72), .04)
    if FOUR:
        a, b, c, d = FSH, FEL, FWR, FPA; f = smin(f, ell(Q, a * .66 + b * .34 + V(-.02, .02, .02), (.42, .86, .62), .42), .20); f = smin(f, rcone(Q, a, b, .48, .34), .14); f = smin(f, ell(Q, a * .30 + b * .70 + V(.02, 0, .16), (.25, .46, .30), .35), .12); f = smin(f, ell(Q, b + V(0, .02, .06), (.27, .27, .27)), .10)          # иығы етті, шынтағы артқа қарайды
        f = smin(f, rcone(Q, b, c, .32, .205), .10); f = smin(f, ell(Q, b * .72 + c * .28 + V(.02, 0, -.06), (.31, .52, .35), .40), .11); f = smin(f, ell(Q, c, (.235, .22, .24)), .07); f = smin(f, rcone(Q, c, d, .205, .22), .06)
        for dx, dz, l in TOES4: t = d + V(dx, -.11, dz); m = (d + t) / 2 + V(0, .05, 0); f = smin(f, rcone(Q, d, m, .20, l), .07); f = smin(f, rcone(Q, m, t, l, l * .74), .04)
    s, e, w = SHO, ELB, WRI; f = smin(f, rcone(Q, s, e, *((.36, .200) if FOUR else (.46, .235))), .24); f = smin(f, ell(Q, s * .60 + e * .40 + V(0, .05, .02), (.62, .25, .29) if FOUR else (.68, .31, .36)), .14); f = smin(f, rcone(Q, e, w, .225, .150), .08); f = smin(f, ell(Q, e * .70 + w * .30 + V(0, .04, 0), (.80, .215, .26)), .10); f = smin(f, ell(Q, e, (.25, .24, .25)), .07); f = smin(f, ell(Q, w, (.23, .19, .25)), .07)          # иығы мен білегі дененің салмағын көтеретіндей
    for n, r0, r1 in (("fa", .118, .076), ("fb", .098, .064), ("fc", .088, .056), ("fd", .082, .052)): f = smin(f, rcone(Q, BONES[n + "L"][1], BONES[n + "L"][2], r0, r1), .04); f = smin(f, rcone(Q, BONES[n + "2L"][1], BONES[n + "2L"][2], r1 * 1.12, .050 if FOUR else .016), .02)
    return smin(f, rcone(Q, w, BONES["thumbL"][2], .115, .045), .05)
def skull(P):
    x = np.abs(P[..., 0]); Q = np.stack([x, P[..., 1], P[..., 2]], -1); f = ell(Q, V(0, 1.56, -4.92), (.335, .30, .52)); f = smin(f, rcone(Q, V(0, 1.53, -5.15), V(0, 1.42, -6.08), .27, .135, (1.0, .82)), .14); f = smin(f, rcone(Q, V(.17, 1.66, -5.62), V(.30, 1.795, -4.74), .035, .10), .12); f = smin(f, ell(Q, V(.27, 1.45, -4.82), (.15, .20, .34)), .10); f = smin(f, rcone(Q, V(.085, 1.60, -5.45), V(.05, 1.545, -6.02), .045, .040), .06); f = smin(f, ell(Q, V(.095, 1.515, -6.06), (.062, .055, .085)), .05); f = smin(f, rcone(Q, V(.21, 1.40, -5.0), V(.125, 1.33, -6.05), .07, .045), .06)
    f = np.maximum(f, -(ell(Q, V(.285, 1.665, -5.10), (.085, .062, .105)))); f = np.maximum(f, -ell(Q, V(.105, 1.535, -6.135), (.030, .022, .035))); return np.maximum(f, 1.312 + .10 * np.clip((P[..., 2] + 5.1) / .5, 0, 1) - P[..., 1] - .5 * np.clip(P[..., 2] + 4.86, 0, None))
def jaw(P):
    x = np.abs(P[..., 0]); Q = np.stack([x, P[..., 1], P[..., 2]], -1); f = rcone(Q, V(.16, 1.30, -4.80), V(.085, 1.215, -5.92), .135, .075); f = smin(f, rcone(Q, V(0, 1.24, -4.9), V(0, 1.19, -5.95), .15, .085), .09); f = smin(f, ell(Q, V(.24, 1.38, -4.78), (.10, .16, .17)), .06); return np.maximum(f, P[..., 1] - 1.300 - .16 * np.clip((P[..., 2] + 5.05) / .3, 0, 1))
def surf(fn, lo, hi, st):
    ax = [np.arange(lo[i], hi[i] + st, st) for i in range(3)]; F = np.empty([len(a) for a in ax], "f4")
    for k in range(0, len(ax[2]), 24): g = np.stack(np.meshgrid(ax[0], ax[1], ax[2][k:k + 24], indexing="ij"), -1); F[:, :, k:k + 24] = fn(g)
    v, t, _, _ = marching_cubes(F, 0., spacing=(st,) * 3); v = v + np.array(lo); return v, t[:, ::-1]
def grad(fn, v, e=.012): n = np.stack([fn(v + e * np.eye(3)[i]) - fn(v - e * np.eye(3)[i]) for i in range(3)], -1); return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
def thin(v, t, n):                          # Blender арқылы үшбұрышты азайту
    import bpy; bpy.ops.wm.read_factory_settings(use_empty=True); m = bpy.data.meshes.new("a"); m.from_pydata(v.tolist(), [], t.tolist()); o = bpy.data.objects.new("a", m); bpy.context.collection.objects.link(o); bpy.context.view_layer.objects.active = o; d = o.modifiers.new("d", "DECIMATE"); d.ratio = min(1, n / len(t)); d.use_symmetry = True; d.symmetry_axis = "X"; bpy.ops.object.modifier_apply(modifier="d"); m = o.data; m.calc_loop_triangles(); V_ = np.empty(len(m.vertices) * 3, "f4"); m.vertices.foreach_get("co", V_); T_ = np.empty(len(m.loop_triangles) * 3, "i4"); m.loop_triangles.foreach_get("vertices", T_); return V_.reshape(-1, 3), T_.reshape(-1, 3)
def weights(v, only=None, pw=5.):
    D = np.full((len(v), len(NAMES)), 1e6); R_ = dict(f_thighL=.34, f_thighR=.34, root=.58, spine=.66, chest=.85, neck0=.62, neck1=.50, neck2=.42, neck3=.36)
    for n, (_, a, b) in BONES.items():
        if only and n not in only: continue
        if not only and n in ("head", "jaw"): continue
        ab = b - a; t = np.clip(((v - a) @ ab) / (ab @ ab), 0, 1); d = np.linalg.norm(v - a - t[:, None] * ab, axis=1); D[:, BI[n]] = np.maximum(d - R_.get(n, .30 if n.startswith(("neck", "tail0", "tail1", "thigh")) else .1) * .55, .01)
        if n[-1] in "LR" and n not in ("root",): D[(v[:, 0] * (1 if n[-1] == "L" else -1)) < -.02, BI[n]] = 1e6
        if n.startswith("arm"):
            if FOUR: q = np.clip(trunk(v) / .16, 0, 1); D[:, BI[n]] = np.where((q < .12) | (np.abs(v[:, 0]) < .30), 1e6, D[:, BI[n]] / np.maximum(q, .05))          # арқаның терісі қанатпен бірге созылмайды: қанатының түбі денеде айналады
            else: D[np.abs(v[:, 0]) < .54, BI[n]] = 1e6
        if n.startswith("f_"): D[(np.abs(v[:, 0]) < .34) | (v[:, 1] > .22), BI[n]] = 1e6
        if n.startswith("thigh"): D[(np.abs(v[:, 0]) < .30) | (v[:, 1] > .25), BI[n]] = 1e6
    w = 1 / D ** pw; o = np.argsort(-w, 1)[:, :4]; q = np.take_along_axis(w, o, 1); q[q < q[:, :1] * .02] = 0; return o, q / q.sum(1, keepdims=True)
def spike(base, d, side, h, r, curl, bone, seg=4, rad=5, flat=.45):
    """Мүйіз, тікен, тырнақ, тіс: сүйір конус."""
    d = d / np.linalg.norm(d); side = side - d * (side @ d); side /= np.linalg.norm(side); up_ = np.cross(d, side); P, N_, I = [], [], []
    for i in range(seg + 1):
        t = i / seg; c = base + d * h * t + curl * t * t; rr = r * (1 - t) ** .85 + .002
        for j in range(rad): a = j / rad * 2 * np.pi; o = side * math.cos(a) * rr * flat + up_ * math.sin(a) * rr; P.append(c + o); N_.append(side * math.cos(a) / flat + up_ * math.sin(a))
    for i in range(seg):
        for j in range(rad): a, b, c, e = i * rad + j, i * rad + (j + 1) % rad, (i + 1) * rad + j, (i + 1) * rad + (j + 1) % rad; I += [(a, c, b), (b, c, e)]
    N_ = np.array(N_); N_ /= np.linalg.norm(N_, axis=1, keepdims=True); P = np.array(P); f = np.cross(P[I[0][1]] - P[I[0][0]], P[I[0][2]] - P[I[0][0]]); I = np.array(I); I = I if f @ N_[I[0][0]] > 0 else I[:, ::-1]; return P, N_, I, bone, np.repeat(np.linspace(0, 1, seg + 1), rad)
def ridge(L):
    """Жотаның нүктелері: биіктігін дененің өзінен аламыз, бітімі өзгерсе, тікені ауада қалмайды."""
    o = []
    for n, p in L:
        if n not in ("head",) and p[2] < 9: y = np.linspace(p[1] - 1.2, p[1] + 1.2, 600); q = trunk(np.stack([y * 0, y, y * 0 + p[2]], 1)); p = V(0, y[np.nonzero(q < 0)[0][-1]], p[2])
        o.append((n, p))
    return o
def claws():
    """Аяғының тырнағы, қанатының буынындағы тырнақ пен шынтақтың тікені."""
    S = []; X = V(1, 0, 0)
    for s in (1, -1):
        m = lambda x, y, z: V(s * x, y, z); k = "L" if s > 0 else "R"
        for q, pre, L in ((FOOT_, "", [t[:2] for t in HTOE]),) + (((FPA, "f_", [t[:2] for t in TOES4]),) if FOUR else ()):
            for dx, dz in L: S.append(spike(m(q[0] + dx, q[1] - .085, q[2] + dz * .97), m(0, -.12, 1 if dz > 0 else -1), X, (.34 if abs(dz) > .33 else .22) * (1.45 if FOUR else 1), (.080 if abs(dz) > .33 else .055) * (1.25 if FOUR else 1), V(0, -.16 if FOUR else -.13, 0), f"{pre}toe{k}" if dz < 0 else f"{pre}foot{k}", 4, 6, .8))
        S.append(spike(m(*(WRI + V(.14, .12, -.55))), m(.12, .35, -1), X, .46, .078, V(0, -.20, 0), f"thumb{k}", 4, 6, .8))
        if FOUR:          # саусақтарының ұшы жарғақтан шығып тұрады: иілген қара тырнақ
            for f in FING: a, b = BONES[f + "2" + k][1:]; d = (b - a) / np.linalg.norm(b - a); S.append(spike(b - d * .30, d, V(0, 1, 0), .95, .085, V(-s * .10, -.22, .04), f + "2" + k, 5, 6, .8))
        S.append(spike(m(*(ELB + V(0, .08, .16))), m(.1, .3, 1), X, .40, .085, V(0, 0, 0), f"fore{k}", 3, 6, .8))
    return S
def horns():
    S = claws(); X = V(1, 0, 0); ln = ridge([("head", V(0, 1.84, -4.75)), ("neck4", V(0, 1.86, -4.35)), ("neck3", V(0, 1.72, -3.75)), ("neck2", V(0, 1.42, -3.1)), ("neck1", V(0, 1.10, -2.5)), ("neck0", V(0, .82, -1.9)), ("chest", V(0, .96, -1.1)), ("spine", V(0, .92, -.2)), ("root", V(0, .66, .8)), ("root", V(0, .50, 1.7)), ("tail0", V(0, .36, 2.5)), ("tail1", V(0, .20, 3.6)), ("tail2", V(0, .10, 4.7)), ("tail3", V(0, .04, 5.8)), ("tail4", V(0, .02, 6.9)), ("tail5", V(0, .01, 8.0)), ("tail6", V(0, .02, 9.1))]); P = np.array([p for _, p in ln])
    for i in range(46):
        t = i / 45 * (len(ln) - 1); j = min(int(t), len(ln) - 2); f = t - j; p = P[j] * (1 - f) + P[j + 1] * f; h = (.17 + .20 * math.exp(-((t - 4.5) / 2.6) ** 2) + .07 * math.exp(-((t - 9) / 3) ** 2)) * (1 - .45 * t / 16) * (1.15 if i % 2 else .82); S.append(spike(p - V(0, .09, 0), V(0, 1, .75), X, h + .10, .10 + h * .22, V(0, -.02, .10) * h * 2, ln[j if f < .5 else j + 1][0], 3, 6, .22))
    for s in (1, -1):
        m = lambda x, y, z: V(s * x, y, z); k = "L" if s > 0 else "R"; S += [spike(m(.19, 1.78, -4.72), m(.28, .30, 1), X, 1.30, .105, m(.16, .02, .10), "head", 9, 8, .9), spike(m(.27, 1.62, -4.62), m(.62, .10, 1), X, .72, .070, m(.10, -.04, .06), "head", 6, 7, .9), spike(m(.27, 1.42, -4.58), m(.72, -.18, 1), X, .46, .052, m(.05, -.05, .04), "head", 4, 6, .9), spike(m(.26, 1.30, -4.72), m(.66, -.55, .8), X, .30, .040, m(.0, -.03, .05), "jaw", 3, 6, .9), spike(m(.29, 1.86, -5.0), m(.35, .55, 1), X, .26, .042, m(.0, 0, .05), "head", 3, 6, .8), spike(m(.13, 1.13, -5.55), m(.25, -1, .45), X, .17, .034, m(0, 0, .03), "jaw", 3, 5, .9), spike(m(.10, 1.12, -5.85), m(.15, -1, .3), X, .13, .028, m(0, 0, .03), "jaw", 3, 5, .9)]
        for i in range(11): t = i / 10; z = -6.10 + 1.02 * t; x = .115 + .115 * t ** .8; b = 1.7 if i in (1, 3) else 1.; S.append(spike(m(x, 1.335 + .02 * t, z), m(.10, -1, .05), X, .085 * b * (1.1 - .4 * t), .020 * b ** .5, m(0, 0, .02), "head", 2, 5, .9)); S.append(spike(m(x * .82 - .005, 1.285, z + .05), m(.08, 1, .0), X, .075 * (1.5 if i == 2 else 1) * (1.1 - .4 * t), .018, m(0, 0, .015), "jaw", 2, 5, .9))
        for j in range(5): S.append(spike(m(.30 + .02 * j, 1.44 + .02 * j, -4.35 + .42 * j) + V(0, -.25 * j, 0), m(.9, .15, .7), X, .20 - .02 * j, .05, V(0, 0, .04), f"neck{4 - min(j, 4)}", 2, 5, .6))
    return S
def wing(s, k):
    """Қанат жарғағы: саусақтардың арасындағы жұқа тері, шеті ойық, іші салбырап тұрады."""
    P, U, W_, I, C = [], [], [], [], []; b = lambda n, t: BONES[n + k][1] * (1 - t) + BONES[n + k][2] * t; ln = lambda n: lambda t: b(n, t * 2) if t < .5 else b(n + "2", t * 2 - 1); bw = lambda n: lambda t: {BI[n + k]: 1 - ss(.44, .56, t), BI[n + "2" + k]: ss(.44, .56, t)}
    def flank(t):
        if not FOUR: return V(s * (.66 + .06 * math.sin(t * 3)), .34 - .32 * t, -.35 + 2.75 * t)
        y, z = .66 - .42 * t, -.12 + 2.40 * t; x = np.linspace(0, 1.2, 240); q = trunk(np.stack([x, x * 0 + y, x * 0 + z], 1)); return V(s * (x[np.nonzero(q < -.03)[0][-1]]), y, z)          # жарғағы арқасының екі жағына жабысады
    fl = (lambda t: flank(t) if t > 0 else flank(0)); arm = lambda t: b("arm", t) if t <= 1 else 0
    edges = [(ln("fa"), bw("fa"), 0.), (ln("fb"), bw("fb"), .33), (ln("fc"), bw("fc"), .62), (ln("fd"), bw("fd"), .84)]
    def patch(ea, wa, eb, wb, ua, ub, dip, sag, nu=9, nv=16):
        o = len(P); reach = 1.; rag = np.zeros(nu + 1)
        if FOUR and nu == 9: nu, reach = 22, .90; rag = np.random.default_rng(int(ua * 100) + 3).uniform(0, 1, nu + 1) ** 1.6 * np.sin(np.linspace(0, np.pi, nu + 1)) ** .5 * .085          # шеті жыртық, саусақтың ұшы ашық
        for i in range(nu + 1):
            u = i / nu
            for j in range(nv + 1):
                v = j / nv; vv = v * reach * (1 - dip * math.sin(math.pi * u) * v ** 2.2 - rag[i] * v ** 3); p = ea(vv) * (1 - u) + eb(vv) * u; p = p + V(0, sag * math.sin(math.pi * u) * math.sin(math.pi * min(v * 1.02, 1) * .9 + .1), 0); P.append(p); U.append((ua + (ub - ua) * u, v)); w = {}
                for q, m in ((wa(vv), 1 - u), (wb(vv), u)):
                    for a, c in q.items(): w[a] = w.get(a, 0) + c * m
                W_.append(w); C.append((abs(u - .5) * 2, v, 0, 1))
        for i in range(nu):
            for j in range(nv): a, c = o + i * (nv + 1) + j, o + (i + 1) * (nv + 1) + j; I.extend([(a, c, a + 1), (a + 1, c, c + 1)] if s > 0 else [(a, a + 1, c), (a + 1, c + 1, c)])
    for (a, wa, ua), (c, wc, uc), dip in zip(edges[:-1], edges[1:], (.17, .19, .20)): patch(a, wa, c, wc, ua, uc, dip, .10)
    inner = lambda t: b("fd", 0) * (1 - t) + b("arm", 1) * t                                  # білек пен дене арасы
    patch(edges[3][0], edges[3][1], fl, lambda t: {BI["chest"]: 1 - ss(.15, .45, t), BI["spine"]: ss(.15, .45, t) * (1 - ss(.55, .85, t)), BI["root"]: ss(.55, .85, t)}, .84, 1.35, .24, .06, 13, 16)
    o = len(P); n = 12                      # білек пен иықтың артын толтыратын үшбұрыш
    for i in range(n + 1):
        u = i / n; f = b("fore", 1 - u * 2) if u < .5 else b("arm", 1 - (u - .5) * 2); w = {BI["fore" + k]: 1.} if u < .42 else {BI["fore" + k]: .5, BI["arm" + k]: .5} if u < .58 else {BI["arm" + k]: 1.}; g = b("fd", 0) * (1 - u) + flank(0) * u
        for j in range(4): v = j / 3; P.append(f * (1 - v) + g * v); U.append((.84 + .5 * u, .02 * j)); q = {a: c * (1 - v) for a, c in w.items()}; q[BI["fore" + k]] = q.get(BI["fore" + k], 0) + v * (1 - u); q[BI["chest"]] = q.get(BI["chest"], 0) + v * u; W_.append(q); C.append((1, 0, 0, 1))
    for i in range(n):
        for j in range(3): a, c = o + i * 4 + j, o + (i + 1) * 4 + j; I.extend([(a, c, a + 1), (a + 1, c, c + 1)] if s > 0 else [(a, a + 1, c), (a + 1, c + 1, c)])
    o = len(P); nk = V(s * .40, .84, -1.18) if FOUR else V(s * .50, .56, -1.38); n = 10           # алдыңғы жарғақ: мойыннан білезікке
    for i in range(n + 1):
        u = i / n; bk = b("arm", u * 2) if u < .5 else b("fore", u * 2 - 1); w = {BI["arm" + k]: 1.} if u < .45 else {BI["fore" + k]: 1.}; fr = nk * (1 - u) ** 1.0 + b("fore", 1) * u + V(0, 0, .55 * math.sin(math.pi * u))
        for j in range(4):
            v = j / 3; P.append(bk * (1 - v) + fr * v); U.append((1.4 + .3 * u, .3 + .1 * j)); q = {a: c * (1 - v) for a, c in w.items()}
            for z, e in (("chest", (1 - u) ** 2.2), ("arm" + k, 1 - (1 - u) ** 2.2 - u ** 2.2), ("fore" + k, u ** 2.2)): q[BI[z]] = q.get(BI[z], 0) + v * e
            W_.append(q); C.append((.9, .3, 0, 1))          # алдыңғы шеті қанат жиналғанда шынтаққа қарай тартылады
    for i in range(n):
        for j in range(3): a, c = o + i * 4 + j, o + (i + 1) * 4 + j; I.extend([(a, a + 1, c), (a + 1, c + 1, c)] if s > 0 else [(a, c, a + 1), (a + 1, c, c + 1)])
    B, Wt = np.zeros((len(P), 4), "i4"), np.zeros((len(P), 4), "f4")
    for i, w in enumerate(W_):
        q = sorted(w.items(), key=lambda t: -t[1])[:4]; t = sum(c for _, c in q)
        for j, (a, c) in enumerate(q): B[i, j], Wt[i, j] = a, c / t
    return np.array(P), np.array(U), np.array(I), B, Wt, np.array(C)
def webs():
    ws = [wing(1, "L"), wing(-1, "R")]; o = len(ws[0][0]); return [np.vstack([ws[0][j], ws[1][j] + (o if j == 2 else 0)]) for j in range(6)]
def main():
    from meshio import tangent_free; pk = Pack(True); v, t = surf(body, (-12.4, -3.05, -5.1), (12.4, 2.2, 10.2), .062); say("дене", len(t)); m = np.abs(v[:, 0]) >= 0
    parts = {}
    for lod, n in ((0, 30000), (1, 6500)):
        a, b = thin(v, t, n); hv, ht = surf(skull, (-.7, 1.0, -6.4), (.7, 2.1, -4.3), .022 if lod == 0 else .05); jv, jt = surf(jaw, (-.55, .95, -6.2), (.55, 1.7, -4.45), .024 if lod == 0 else .05); hv, ht = thin(hv, ht, 9000 if lod == 0 else 1200); jv, jt = thin(jv, jt, 3000 if lod == 0 else 500); say("LOD", lod, len(b), len(ht), len(jt))
        P, N_, I, B, Wt, o = [], [], [], [], [], 0
        for q, tr, fn, only in ((a, b, body, None), (hv, ht, skull, ["head"]), (jv, jt, jaw, ["jaw"])): bo, we = weights(q, only); P.append(q); N_.append(grad(fn, q)); I.append(tr + o); B.append(bo); Wt.append(we); o += len(q)
        P, N_, I, B, Wt = np.vstack(P), np.vstack(N_), np.vstack(I), np.vstack(B), np.vstack(Wt); belly = ss(.15, -.75, N_[:, 1]) * ss(1.2, .4, np.abs(P[:, 0])); col = np.concatenate([N_ * .5 + .5, belly[:, None]], 1); f = np.cross(P[I[:, 1]] - P[I[:, 0]], P[I[:, 2]] - P[I[:, 0]]); I = np.where(((f * N_[I[:, 0]]).sum(1) > 0)[:, None], I, I[:, ::-1]); s0 = ("skin", P, N_, np.zeros((len(P), 2)), col, I[:, ::-1], B, Wt)
        hp, hn, hi, hb, hu, o = [], [], [], [], [], 0
        for q in (horns() if lod == 0 else [h for h in horns() if len(h[0]) > 30]): hp.append(q[0]); hn.append(q[1]); hi.append(q[2] + o); hb += [BI[q[3]]] * len(q[0]); hu.append(q[4]); o += len(q[0])
        hp, hn, hi, hu = np.vstack(hp), np.vstack(hn), np.vstack(hi), np.concatenate(hu); s1 = ("horn", hp, hn, np.stack([hu, hu], 1), np.stack([hu, hu, hu, hu * 0 + 1], 1), hi[:, ::-1], np.stack([hb, np.zeros_like(hb), np.zeros_like(hb), np.zeros_like(hb)], 1), np.tile([1, 0, 0, 0], (len(hb), 1)))
        wp, wu, wi, wb, ww, wc = webs(); n_ = tangent_free(wp, wi); n_ = np.where(n_[:, 1:2] < 0, -n_, n_); s2 = ("web", wp, n_, wu, wc, wi[:, ::-1], wb, ww)
        ep, en, ei, eu, o = [], [], [], [], 0                    # көз
        for sx in (1, -1):
            th, ph = np.meshgrid(np.linspace(0, np.pi, 9), np.linspace(0, 2 * np.pi, 13), indexing="ij"); d = np.stack([np.cos(th) * sx, np.sin(th) * np.cos(ph), np.sin(th) * np.sin(ph)], -1).reshape(-1, 3); ep.append(d * [.062, .062, .062] + V(sx * .255, 1.660, -5.10)); en.append(d); eu.append(np.stack([d[:, 1], d[:, 2]], 1) * .5 + .5); q = np.array([(i * 13 + j, (i + 1) * 13 + j, i * 13 + j + 1, i * 13 + j + 1, (i + 1) * 13 + j, (i + 1) * 13 + j + 1) for i in range(8) for j in range(12)]).reshape(-1, 3); ei.append((q[:, ::-1] if sx > 0 else q) + o); o += len(d)
        ep, en, ei, eu = np.vstack(ep), np.vstack(en), np.vstack(ei), np.vstack(eu); s3 = ("eye", ep, en, eu, np.tile([1, 1, 1, 1], (len(ep), 1)), ei, np.tile([BI["head"], 0, 0, 0], (len(ep), 1)), np.tile([1, 0, 0, 0], (len(ep), 1)))
        pk.add(f"wyrm_{lod}", [s0, s1, s2, s3], bones=[dict(n=n, p=BONES[n][0], a=BONES[n][1].round(4).tolist(), b=BONES[n][2].round(4).tolist()) for n in NAMES] if lod == 0 else None); parts[lod] = (s0, s1, s2)
    pk.save("wyrm"); np.save("/tmp/wyrm.npy", np.array([(q[1], q[2], q[5]) for q in parts[0]], dtype=object), allow_pickle=True)
if __name__ == "__main__": main()
