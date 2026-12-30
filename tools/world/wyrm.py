"""Айдаһар (виверн пішінді): екі аяқ, екі қанат. Дене тегіс біріккен пішіндерден құралады, сүйегі бар.
Осьтер Godot-тағыдай: алға -Z, жоғары +Y. Ұзындығы 16 м, қанат құлашы 20 м."""
from common import *
from skimage.measure import marching_cubes
from meshio import Pack
V = lambda *a: np.array(a, "f8")
#  сүйек: (ата-анасы, басы, ұшы)
BONES = {"root": (None, V(0, 0, 1.2), V(0, .05, .3)), "spine": ("root", V(0, .05, .3), V(0, .12, -.7)), "chest": ("spine", V(0, .12, -.7), V(0, .25, -1.55)), "neck0": ("chest", V(0, .25, -1.55), V(0, .52, -2.2)), "neck1": ("neck0", V(0, .52, -2.2), V(0, .88, -2.8)), "neck2": ("neck1", V(0, .88, -2.8), V(0, 1.22, -3.42)), "neck3": ("neck2", V(0, 1.22, -3.42), V(0, 1.46, -4.05)), "neck4": ("neck3", V(0, 1.46, -4.05), V(0, 1.55, -4.70)), "head": ("neck4", V(0, 1.55, -4.70), V(0, 1.42, -6.20)), "jaw": ("head", V(0, 1.36, -4.85), V(0, 1.18, -6.0)),
    "tail0": ("root", V(0, -.02, 2.0), V(0, -.10, 3.0)), "tail1": ("tail0", V(0, -.10, 3.0), V(0, -.15, 4.1)), "tail2": ("tail1", V(0, -.15, 4.1), V(0, -.16, 5.2)), "tail3": ("tail2", V(0, -.16, 5.2), V(0, -.13, 6.3)), "tail4": ("tail3", V(0, -.13, 6.3), V(0, -.09, 7.4)), "tail5": ("tail4", V(0, -.09, 7.4), V(0, -.04, 8.5)), "tail6": ("tail5", V(0, -.04, 8.5), V(0, 0, 9.9))}
for s, k in ((1, "L"), (-1, "R")):          # L: +X
    m = lambda x, y, z: V(s * x, y, z); BONES |= {f"thigh{k}": ("root", m(.52, -.10, 1.25), m(.88, -1.05, .72)), f"shin{k}": (f"thigh{k}", m(.88, -1.05, .72), m(.84, -1.78, 1.55)), f"foot{k}": (f"shin{k}", m(.84, -1.78, 1.55), m(.84, -2.30, 1.12)), f"toe{k}": (f"foot{k}", m(.84, -2.30, 1.12), m(.84, -2.42, .55)),
        f"arm{k}": ("chest", m(.58, .52, -.80), m(2.15, .86, -.10)), f"fore{k}": (f"arm{k}", m(2.15, .86, -.10), m(4.05, 1.08, -1.35)), f"thumb{k}": (f"fore{k}", m(4.05, 1.08, -1.35), m(4.20, 1.22, -1.95)), f"fa{k}": (f"fore{k}", m(4.05, 1.08, -1.35), m(7.3, 1.18, -1.55)), f"fa2{k}": (f"fa{k}", m(7.3, 1.18, -1.55), m(10.6, .92, -.45)), f"fb{k}": (f"fore{k}", m(4.05, 1.08, -1.30), m(6.7, 1.10, .35)), f"fb2{k}": (f"fb{k}", m(6.7, 1.10, .35), m(9.0, .82, 2.55)), f"fc{k}": (f"fore{k}", m(4.02, 1.06, -1.24), m(5.5, .98, 1.25)), f"fc2{k}": (f"fc{k}", m(5.5, .98, 1.25), m(6.6, .70, 4.05)), f"fd{k}": (f"fore{k}", m(3.98, 1.04, -1.18), m(4.05, .86, 1.45)), f"fd2{k}": (f"fd{k}", m(4.05, .86, 1.45), m(3.75, .55, 4.35))}
NAMES = list(BONES); BI = {n: i for i, n in enumerate(NAMES)}
smin = lambda a, b, k: np.minimum(a, b) - np.maximum(k - np.abs(a - b), 0) ** 2 / (4 * k)
def rcone(P, a, b, ra, rb, sq=(1, 1)):     # екі ұшының жуандығы әр түрлі сүйір түтік; sq: x, y бойынша қысу
    q = np.array([1 / sq[0], 1 / sq[1], 1]); p, a, b = P * q, a * q, b * q; ab = b - a; t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1); return np.linalg.norm(p - a - t[..., None] * ab, axis=-1) - (ra + (rb - ra) * t)
def ell(P, c, r, rot=0.):
    d = P - c
    if rot: co, si = math.cos(rot), math.sin(rot); d = np.stack([d[..., 0], d[..., 1] * co - d[..., 2] * si, d[..., 1] * si + d[..., 2] * co], -1)
    r = np.asarray(r); k0 = np.linalg.norm(d / r, axis=-1); k1 = np.linalg.norm(d / r ** 2, axis=-1); return k0 * (k0 - 1) / np.maximum(k1, 1e-6)
def body(P):
    x = np.abs(P[..., 0]); Q = np.stack([x, P[..., 1], P[..., 2]], -1); f = ell(Q, V(0, .12, -.66), (.74, .84, 1.30)); f = smin(f, ell(Q, V(0, -.02, .55), (.58, .62, 1.3)), .35); f = smin(f, ell(Q, V(0, -.02, 1.35), (.56, .62, .95)), .3); f = smin(f, ell(Q, V(0, -.34, -.80), (.34, .50, .95)), .3)
    f = smin(f, ell(Q, V(.50, .42, -.70), (.42, .40, .66), .2), .25); f = smin(f, ell(Q, V(.44, -.16, -.86), (.34, .52, .60)), .22); nk = [V(0, .22, -1.35), V(0, .52, -2.2), V(0, .88, -2.8), V(0, 1.22, -3.42), V(0, 1.46, -4.05), V(0, 1.55, -4.72)]; nr = [.60, .44, .375, .33, .30, .27]
    for i in range(5): f = smin(f, rcone(Q, nk[i], nk[i + 1], nr[i], nr[i + 1], (.82, 1.05)), .16)
    tl = [V(0, -.02, 1.9)] + [BONES[f"tail{i}"][2] for i in range(7)]; tr = [.50, .385, .30, .225, .165, .115, .070, .018]
    for i in range(7): f = smin(f, rcone(Q, tl[i], tl[i + 1], tr[i], tr[i + 1], (.88, 1.05)), .10)
    a, b, c, d = V(.52, -.10, 1.25), V(.88, -1.05, .72), V(.84, -1.78, 1.55), V(.84, -2.30, 1.12); f = smin(f, ell(Q, V(.66, -.45, 1.08), (.33, .66, .48), -.45), .22); f = smin(f, rcone(Q, a, b, .40, .22), .16); f = smin(f, rcone(Q, b, c, .215, .115), .07); f = smin(f, ell(Q, V(.87, -1.30, 1.02), (.15, .36, .19), -.75), .08); f = smin(f, rcone(Q, c, d, .118, .125), .05)
    for dx, dz, l in ((-.22, -.62, .10), (.02, -.74, .115), (.26, -.60, .10), (.02, .42, .085)): t = V(.84 + dx, -2.40, 1.12 + dz); f = smin(f, rcone(Q, d, (d + t) / 2 + V(0, .02, 0), .12, l), .06); f = smin(f, rcone(Q, (d + t) / 2 + V(0, .02, 0), t, l, l * .72), .04)
    s, e, w = V(.52, .50, -.80), V(2.15, .86, -.10), V(4.05, 1.08, -1.35); f = smin(f, rcone(Q, s, e, .36, .17), .22); f = smin(f, ell(Q, V(1.15, .66, -.56), (.52, .20, .26)), .12); f = smin(f, rcone(Q, e, w, .165, .115), .06); f = smin(f, ell(Q, V(2.75, .95, -.52), (.55, .13, .17)), .08); f = smin(f, ell(Q, w, (.17, .15, .19)), .06)
    for n, r0, r1 in (("fa", .092, .062), ("fb", .078, .052), ("fc", .070, .046), ("fd", .066, .042)): f = smin(f, rcone(Q, BONES[n + "L"][1], BONES[n + "L"][2], r0, r1), .035); f = smin(f, rcone(Q, BONES[n + "2L"][1], BONES[n + "2L"][2], r1 * 1.12, .014), .02)
    return smin(f, rcone(Q, w, V(4.20, 1.22, -1.95), .085, .03), .04)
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
    D = np.full((len(v), len(NAMES)), 1e6); R_ = dict(root=.55, spine=.62, chest=.7)
    for n, (_, a, b) in BONES.items():
        if only and n not in only: continue
        if not only and n in ("head", "jaw"): continue
        ab = b - a; t = np.clip(((v - a) @ ab) / (ab @ ab), 0, 1); d = np.linalg.norm(v - a - t[:, None] * ab, axis=1); D[:, BI[n]] = np.maximum(d - R_.get(n, .30 if n.startswith(("neck", "tail0", "tail1", "thigh")) else .1) * .55, .01)
        if n[-1] in "LR" and n not in ("root",): D[(v[:, 0] * (1 if n[-1] == "L" else -1)) < -.02, BI[n]] = 1e6
        if n.startswith("arm"): D[np.abs(v[:, 0]) < .50, BI[n]] = 1e6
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
def horns():
    S = []; X = V(1, 0, 0); ln = [("head", V(0, 1.84, -4.75)), ("neck4", V(0, 1.86, -4.35)), ("neck3", V(0, 1.72, -3.75)), ("neck2", V(0, 1.42, -3.1)), ("neck1", V(0, 1.10, -2.5)), ("neck0", V(0, .82, -1.9)), ("chest", V(0, .96, -1.1)), ("spine", V(0, .92, -.2)), ("root", V(0, .66, .8)), ("root", V(0, .50, 1.7)), ("tail0", V(0, .36, 2.5)), ("tail1", V(0, .20, 3.6)), ("tail2", V(0, .10, 4.7)), ("tail3", V(0, .04, 5.8)), ("tail4", V(0, .02, 6.9)), ("tail5", V(0, .01, 8.0)), ("tail6", V(0, .02, 9.1))]; P = np.array([p for _, p in ln])
    for i in range(46):
        t = i / 45 * (len(ln) - 1); j = min(int(t), len(ln) - 2); f = t - j; p = P[j] * (1 - f) + P[j + 1] * f; h = (.17 + .20 * math.exp(-((t - 4.5) / 2.6) ** 2) + .07 * math.exp(-((t - 9) / 3) ** 2)) * (1 - .45 * t / 16) * (1.15 if i % 2 else .82); S.append(spike(p - V(0, .09, 0), V(0, 1, .75), X, h + .10, .10 + h * .22, V(0, -.02, .10) * h * 2, ln[j if f < .5 else j + 1][0], 3, 6, .22))
    for s in (1, -1):
        m = lambda x, y, z: V(s * x, y, z); k = "L" if s > 0 else "R"; S += [spike(m(.19, 1.78, -4.72), m(.28, .30, 1), X, 1.30, .105, m(.16, .02, .10), "head", 9, 8, .9), spike(m(.27, 1.62, -4.62), m(.62, .10, 1), X, .72, .070, m(.10, -.04, .06), "head", 6, 7, .9), spike(m(.27, 1.42, -4.58), m(.72, -.18, 1), X, .46, .052, m(.05, -.05, .04), "head", 4, 6, .9), spike(m(.26, 1.30, -4.72), m(.66, -.55, .8), X, .30, .040, m(.0, -.03, .05), "jaw", 3, 6, .9), spike(m(.29, 1.86, -5.0), m(.35, .55, 1), X, .26, .042, m(.0, 0, .05), "head", 3, 6, .8), spike(m(.13, 1.13, -5.55), m(.25, -1, .45), X, .17, .034, m(0, 0, .03), "jaw", 3, 5, .9), spike(m(.10, 1.12, -5.85), m(.15, -1, .3), X, .13, .028, m(0, 0, .03), "jaw", 3, 5, .9)]
        for i in range(11): t = i / 10; z = -6.10 + 1.02 * t; x = .115 + .115 * t ** .8; b = 1.7 if i in (1, 3) else 1.; S.append(spike(m(x, 1.335 + .02 * t, z), m(.10, -1, .05), X, .085 * b * (1.1 - .4 * t), .020 * b ** .5, m(0, 0, .02), "head", 2, 5, .9)); S.append(spike(m(x * .82 - .005, 1.285, z + .05), m(.08, 1, .0), X, .075 * (1.5 if i == 2 else 1) * (1.1 - .4 * t), .018, m(0, 0, .015), "jaw", 2, 5, .9))
        for dx, dz in ((-.22, -.62), (.02, -.74), (.26, -.60), (.02, .42)): S.append(spike(m(.84 + dx, -2.385, 1.12 + dz * .97), m(0, -.12, 1 if dz > 0 else -1), X, .26, .060, V(0, -.11, 0), f"toe{k}" if dz < 0 else f"foot{k}", 4, 6, .8))
        S.append(spike(m(4.19, 1.20, -1.90), m(.12, .35, -1), X, .34, .055, V(0, -.16, 0), f"thumb{k}", 4, 6, .8)); S.append(spike(m(2.15, .90, .02), m(.1, .3, 1), X, .34, .07, V(0, 0, 0), f"fore{k}", 3, 6, .8))
        for j in range(5): S.append(spike(m(.30 + .02 * j, 1.44 + .02 * j, -4.35 + .42 * j) + V(0, -.25 * j, 0), m(.9, .15, .7), X, .20 - .02 * j, .05, V(0, 0, .04), f"neck{4 - min(j, 4)}", 2, 5, .6))
    return S
def wing(s, k):
    """Қанат жарғағы: саусақтардың арасындағы жұқа тері, шеті ойық, іші салбырап тұрады."""
    P, U, W_, I, C = [], [], [], [], []; b = lambda n, t: BONES[n + k][1] * (1 - t) + BONES[n + k][2] * t; ln = lambda n: lambda t: b(n, t * 2) if t < .5 else b(n + "2", t * 2 - 1); bw = lambda n: lambda t: {BI[n + k]: 1 - ss(.44, .56, t), BI[n + "2" + k]: ss(.44, .56, t)}
    def flank(t): return V(s * (.60 + .06 * math.sin(t * 3)), .34 - .32 * t, -.35 + 2.75 * t)
    fl = (lambda t: flank(t) if t > 0 else flank(0)); arm = lambda t: b("arm", t) if t <= 1 else 0
    edges = [(ln("fa"), bw("fa"), 0.), (ln("fb"), bw("fb"), .33), (ln("fc"), bw("fc"), .62), (ln("fd"), bw("fd"), .84)]
    def patch(ea, wa, eb, wb, ua, ub, dip, sag, nu=9, nv=16):
        o = len(P)
        for i in range(nu + 1):
            u = i / nu
            for j in range(nv + 1):
                v = j / nv; vv = v * (1 - dip * math.sin(math.pi * u) * v ** 2.2); p = ea(vv) * (1 - u) + eb(vv) * u; p = p + V(0, sag * math.sin(math.pi * u) * math.sin(math.pi * min(v * 1.02, 1) * .9 + .1), 0); P.append(p); U.append((ua + (ub - ua) * u, v)); w = {}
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
    o = len(P); nk = V(s * .30, .62, -2.0); n = 10           # алдыңғы жарғақ: мойыннан білезікке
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
def main():
    from meshio import tangent_free; pk = Pack(True); v, t = surf(body, (-11, -2.75, -5.0), (11, 2.2, 10.2), .062); say("дене", len(t)); m = np.abs(v[:, 0]) >= 0
    parts = {}
    for lod, n in ((0, 30000), (1, 6500)):
        a, b = thin(v, t, n); hv, ht = surf(skull, (-.7, 1.0, -6.4), (.7, 2.1, -4.3), .022 if lod == 0 else .05); jv, jt = surf(jaw, (-.55, .95, -6.2), (.55, 1.7, -4.45), .024 if lod == 0 else .05); hv, ht = thin(hv, ht, 9000 if lod == 0 else 1200); jv, jt = thin(jv, jt, 3000 if lod == 0 else 500); say("LOD", lod, len(b), len(ht), len(jt))
        P, N_, I, B, Wt, o = [], [], [], [], [], 0
        for q, tr, fn, only in ((a, b, body, None), (hv, ht, skull, ["head"]), (jv, jt, jaw, ["jaw"])): bo, we = weights(q, only); P.append(q); N_.append(grad(fn, q)); I.append(tr + o); B.append(bo); Wt.append(we); o += len(q)
        P, N_, I, B, Wt = np.vstack(P), np.vstack(N_), np.vstack(I), np.vstack(B), np.vstack(Wt); belly = ss(.15, -.75, N_[:, 1]) * ss(1.2, .4, np.abs(P[:, 0])); col = np.concatenate([N_ * .5 + .5, belly[:, None]], 1); f = np.cross(P[I[:, 1]] - P[I[:, 0]], P[I[:, 2]] - P[I[:, 0]]); I = np.where(((f * N_[I[:, 0]]).sum(1) > 0)[:, None], I, I[:, ::-1]); s0 = ("skin", P, N_, np.zeros((len(P), 2)), col, I[:, ::-1], B, Wt)
        hp, hn, hi, hb, hu, o = [], [], [], [], [], 0
        for q in (horns() if lod == 0 else [h for h in horns() if len(h[0]) > 30]): hp.append(q[0]); hn.append(q[1]); hi.append(q[2] + o); hb += [BI[q[3]]] * len(q[0]); hu.append(q[4]); o += len(q[0])
        hp, hn, hi, hu = np.vstack(hp), np.vstack(hn), np.vstack(hi), np.concatenate(hu); s1 = ("horn", hp, hn, np.stack([hu, hu], 1), np.stack([hu, hu, hu, hu * 0 + 1], 1), hi[:, ::-1], np.stack([hb, np.zeros_like(hb), np.zeros_like(hb), np.zeros_like(hb)], 1), np.tile([1, 0, 0, 0], (len(hb), 1)))
        ws = [wing(1, "L"), wing(-1, "R")]; o = len(ws[0][0]); wp, wu, wi, wb, ww, wc = np.vstack([ws[0][0], ws[1][0]]), np.vstack([ws[0][1], ws[1][1]]), np.vstack([ws[0][2], ws[1][2] + o]), np.vstack([ws[0][3], ws[1][3]]), np.vstack([ws[0][4], ws[1][4]]), np.vstack([ws[0][5], ws[1][5]]); n_ = tangent_free(wp, wi); n_ = np.where(n_[:, 1:2] < 0, -n_, n_); s2 = ("web", wp, n_, wu, wc, wi[:, ::-1], wb, ww)
        ep, en, ei, eu, o = [], [], [], [], 0                    # көз
        for sx in (1, -1):
            th, ph = np.meshgrid(np.linspace(0, np.pi, 9), np.linspace(0, 2 * np.pi, 13), indexing="ij"); d = np.stack([np.cos(th) * sx, np.sin(th) * np.cos(ph), np.sin(th) * np.sin(ph)], -1).reshape(-1, 3); ep.append(d * [.062, .062, .062] + V(sx * .255, 1.660, -5.10)); en.append(d); eu.append(np.stack([d[:, 1], d[:, 2]], 1) * .5 + .5); q = np.array([(i * 13 + j, (i + 1) * 13 + j, i * 13 + j + 1, i * 13 + j + 1, (i + 1) * 13 + j, (i + 1) * 13 + j + 1) for i in range(8) for j in range(12)]).reshape(-1, 3); ei.append((q[:, ::-1] if sx > 0 else q) + o); o += len(d)
        ep, en, ei, eu = np.vstack(ep), np.vstack(en), np.vstack(ei), np.vstack(eu); s3 = ("eye", ep, en, eu, np.tile([1, 1, 1, 1], (len(ep), 1)), ei, np.tile([BI["head"], 0, 0, 0], (len(ep), 1)), np.tile([1, 0, 0, 0], (len(ep), 1)))
        pk.add(f"wyrm_{lod}", [s0, s1, s2, s3], bones=[dict(n=n, p=BONES[n][0], a=BONES[n][1].round(4).tolist(), b=BONES[n][2].round(4).tolist()) for n in NAMES] if lod == 0 else None); parts[lod] = (s0, s1, s2)
    pk.save("wyrm"); np.save("/tmp/wyrm.npy", np.array([(q[1], q[2], q[5]) for q in parts[0]], dtype=object), allow_pickle=True)
if __name__ == "__main__": main()
