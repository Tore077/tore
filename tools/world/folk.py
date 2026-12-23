"""Қала халқы: ер мен әйел. Сүйегі жоқ, аяқ-қолын шейдер қозғайды (COLOR.r мүшесі, COLOR.g материалы)."""
from common import *
from wyrm import V, smin, rcone, ell, surf, grad, thin
from meshio import Pack
#   мүше: 0 дене, 1 сол аяқ, 2 оң аяқ, 3 сол қол, 4 оң қол.   материал: 0 киім, 1 шалбар не етек, 2 етік, 3 тері, 4 шаш, 5 белбеу
def parts(w):
    sd = lambda P: np.stack([np.abs(P[..., 0]), P[..., 1], P[..., 2]], -1); an = lambda P: np.arctan2(P[..., 0], P[..., 2]); L = []
    def skirt(P): y = P[..., 1]; r = .150 + (.62 if w else .20) * np.clip(1.00 - y, 0, 1) ** 1.05 * (.42 if w else 1); d = np.hypot(P[..., 0], P[..., 2] * 1.22) - r - .012 * np.sin(an(P) * 8 + y * 5) * np.clip((1.0 - y) * 2, 0, 1); return np.maximum(np.maximum(d, y - 1.02), (.10 if w else .72) - y)
    L.append((0, 0, lambda P: smin(ell(P, V(0, 1.27, 0), (.175 if not w else .155, .25, .115)), ell(P, V(0, 1.10, 0), (.150, .16, .115)), .06))); L.append((0, 1 if w else 0, skirt)); L.append((0, 5, lambda P: np.maximum(np.abs(np.hypot(P[..., 0], P[..., 2] * 1.22) - .152) - .014, np.abs(P[..., 1] - 1.03) - .028)))
    L.append((0, 3, lambda P: smin(ell(P, V(0, 1.660, -.005), (.074, .102, .092)), rcone(P, V(0, 1.44, .01), V(0, 1.58, 0), .052, .048), .03))); L.append((0, 3, lambda P: rcone(P, V(0, 1.668, -.088), V(0, 1.640, -.110), .010, .014)))
    L.append((0, 4, lambda P: np.maximum(ell(P, V(0, 1.690, .018), (.088, .108, .104)), -(P[..., 2] + .040) + np.clip(P[..., 1] - 1.70, -.2, 0) * -.9))); L.append((0, 4, (lambda P: rcone(P, V(0, 1.66, .085), V(0, 1.30, .125), .062, .034)) if w else (lambda P: ell(P, V(0, 1.595, -.072), (.052, .052, .034)))))
    for s, a in ((1, 1), (-1, 2)):
        if not w: L.append((a, 1, lambda P, s=s: rcone(P, V(s * .095, .92, 0), V(s * .10, .42, -.01), .083, .058)))
        L.append((a, 2, lambda P, s=s: smin(rcone(P, V(s * .10, .44, -.008), V(s * .10, .09, .02), .064, .050), rcone(P, V(s * .10, .070, .03), V(s * .115, .045, -.125), .050, .042), .03)))
    for s, a in ((1, 3), (-1, 4)): L.append((a, 0, lambda P, s=s: smin(rcone(P, V(s * .170, 1.43, .005), V(s * .255, 1.17, .02), .062, .050), rcone(P, V(s * .255, 1.17, .02), V(s * .285, .95, -.03), .050, .040), .03))); L.append((a, 3, lambda P, s=s: ell(P, V(s * .292, .885, -.04), (.028, .055, .040))))
    return L
def main():
    pk = Pack(True)
    for w in (0, 1):
        L = parts(w); fn = lambda P: (lambda D: __import__("functools").reduce(lambda a, b: smin(a, b, .018), D))([f(P) for _, _, f in L]); v, t = surf(fn, (-.36, -.02, -.30), (.36, 1.83, .34), .0155)
        for lod, n in ((0, 2600), (1, 420)):
            a, b = thin(v, t, n); nn = grad(fn, a, .006); f = np.cross(a[b[:, 1]] - a[b[:, 0]], a[b[:, 2]] - a[b[:, 0]]); b = np.where(((f * nn[b[:, 0]]).sum(1) > 0)[:, None], b, b[:, ::-1]); D = np.stack([f_(a) for _, _, f_ in L], 1); j = D.argmin(1); limb = np.array([q[0] for q in L])[j]; mat = np.array([q[1] for q in L])[j]; pk.add(f"folk{w}_{lod}", [("folk", a, nn, a[:, [0, 1]], np.stack([limb / 8, mat / 8, np.zeros(len(a)), np.ones(len(a))], 1), b[:, ::-1])]); say(w, lod, len(b))
    pk.save("folk")
if __name__ == "__main__": main()
