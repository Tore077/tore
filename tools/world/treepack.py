"""Ағаштарды жинайды: жақын және орта модель, алыс сурет (жарты сфера 8x8 бұрыш)."""
from common import *
import numba as nb
from meshio import Pack
from PIL import Image
SRC, EZ = (pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2]) / "src/lib/assets") if len(sys.argv) > 2 else (None, None); G, FR = 8, 128
#  аты: (модель, биіктік м, қабық, жапырақ қабаты, қабық үшбұрышының шегі LOD0/1)
KIND = dict(oak=("oak", 17, "oak", 0), ash=("ash", 19, "willow", 1), aspen=("aspen", 16, "birch", 2), pine=("pine", 23, "pine", 3), giant=("giant", 92, "oak", 0), bush=("bush", 3.2, "willow", 1), dead=("dead", 14, "willow", 1)); LEAF = ["oak", "ash", "aspen", "pine"]; BARK = ["birch", "oak", "pine", "willow"]
@nb.njit(cache=True)
def raster(P, U, N_, T, tex, lay, buf, z, S):
    """P экран (x, y, тереңдік); tex альфасы бар сурет; buf: түс 3, альфа, нормаль 3."""
    th, tw = tex.shape[0], tex.shape[1]
    for t in range(len(T)):
        a, b, c = T[t]; x0, y0, x1, y1, x2, y2 = P[a, 0], P[a, 1], P[b, 0], P[b, 1], P[c, 0], P[c, 1]; ar = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if abs(ar) < 1e-9: continue
        for j in range(max(0, int(min(y0, y1, y2))), min(S - 1, int(max(y0, y1, y2)) + 1) + 1):
            for i in range(max(0, int(min(x0, x1, x2))), min(S - 1, int(max(x0, x1, x2)) + 1) + 1):
                px, py = i + .5, j + .5; w0 = ((x1 - px) * (y2 - py) - (x2 - px) * (y1 - py)) / ar; w1 = ((x2 - px) * (y0 - py) - (x0 - px) * (y2 - py)) / ar; w2 = 1 - w0 - w1
                if w0 < 0 or w1 < 0 or w2 < 0: continue
                d = w0 * P[a, 2] + w1 * P[b, 2] + w2 * P[c, 2]
                if d >= z[j, i]: continue
                u = w0 * U[a, 0] + w1 * U[b, 0] + w2 * U[c, 0]; v = w0 * U[a, 1] + w1 * U[b, 1] + w2 * U[c, 1]; q = tex[int((v % 1) * th) % th, int((u % 1) * tw) % tw]
                if q[3] < .4: continue
                z[j, i] = d; buf[j, i, 0:3] = q[:3]; buf[j, i, 3] = 1
                for k in range(3): buf[j, i, 4 + k] = w0 * N_[a, k] + w1 * N_[b, k] + w2 * N_[c, k]
def hemi(i, j):                             # тор ұяшығы -> жоғарғы жарты сферадағы бағыт
    x, y = (i + .5) / G * 2 - 1, (j + .5) / G * 2 - 1; a, b = (x + y) / 2, (x - y) / 2; v = np.array([a, 1 - abs(a) - abs(b), b]); return v / np.linalg.norm(v)
def main():
    leaf = [np.asarray(Image.open(EZ / f"leaves/{n}_color.png").convert("RGBA").resize((512, 512), Image.LANCZOS), "f4") / 255 for n in LEAF]; bark = [np.asarray(Image.open(EZ / f"bark/{n}_color_1k.jpg").convert("RGB").resize((512, 512), Image.LANCZOS), "f4") / 255 for n in BARK]
    for l in leaf:                          # мөлдір жердің түсі жапырақ түсімен толады: жиегі ағармайды
        m = l[..., 3:] > .5; c = l[..., :3] * m; w = m * 1.; [None for _ in range(0)]
        for s in (3, 9, 27, 81): bc, bw = blur(l[..., :3] * m, s), blur(m.astype("f4")[..., 0], s)[..., None]; c = np.where(w > 0, c, np.where(bw > .01, bc / np.maximum(bw, 1e-5), 0)); w = np.maximum(w, bw > .01)
        l[..., :3] = c
    Image.fromarray(np.vstack([np.clip(l * 255, 0, 255).astype("u1") for l in leaf]), "RGBA").save(DATA / "leaves.webp", quality=90, exact=True); ao = [np.asarray(Image.open(EZ / f"bark/{n}_ao_1k.jpg").convert("L").resize((512, 512)), "f4") / 255 for n in BARK]
    Image.fromarray(np.vstack([np.clip(np.dstack([b * (.35 + .65 * a[..., None]), a]) * 255, 0, 255).astype("u1") for b, a in zip(bark, ao)]), "RGBA").save(DATA / "bark.webp", quality=88, exact=True); Image.fromarray(np.vstack([np.asarray(Image.open(EZ / f"bark/{n}_normal_1k.jpg").convert("RGB").resize((512, 512), Image.LANCZOS)) for n in BARK])).save(DATA / "bark_n.webp", quality=90)
    pk = Pack(True); A_, N__ = [], []; layer = 0
    for k, (src, hgt, bk, lf) in KIND.items():
        for v in range(2 if (SRC / f"{src}1_0.json").exists() else 1):
            for lod in (0, 1):
                j = json.loads((SRC / f"{src}{v}_{lod}.json").read_text()); P = np.array(j["bark"]["p"], "f4").reshape(-1, 3); top = max(P[:, 1].max(), 1); s = hgt / top; sf = []; lim = {("giant", 0): 3400, ("giant", 1): 900, ("dead", 0): 3000, ("dead", 1): 700, ("bush", 0): 260, ("bush", 1): 60, ("pine", 0): 2000, ("pine", 1): 260}.get((k, lod), (1900, 330)[lod])
                I = np.array(j["bark"]["i"]).reshape(-1, 3)[:lim]; use = np.unique(I); mp_ = np.zeros(len(P), "i4"); mp_[use] = np.arange(len(use)); U = np.array(j["bark"]["u"], "f4").reshape(-1, 2); Nn = np.array(j["bark"]["n"], "f4").reshape(-1, 3); wind_ = np.clip(P[use][:, 1] / top, 0, 1) ** 2 * .5; col = np.stack([wind_, wind_ * 0, wind_ * 0, wind_ * 0 + 1], 1); sf.append(("bark", P[use] * s, Nn[use], U[use] * [2, 1], col, mp_[I]))
                if j["leaf"]:
                    p = np.array(j["leaf"]["p"], "f4").reshape(-1, 3); u = np.array(j["leaf"]["u"], "f4").reshape(-1, 2); i = np.array(j["leaf"]["i"]).reshape(-1, 3); n = np.array(j["leaf"]["n"], "f4").reshape(-1, 3); q = 4 * (2 if lod == 0 else 1); nl = len(p) // q; r = np.random.default_rng(layer + v); keep = r.random(nl) < {("oak", 0): .50, ("ash", 0): .55, ("giant", 0): .75, ("bush", 0): .5, ("oak", 1): .95, ("ash", 1): .95, ("bush", 1): .5, ("pine", 0): .9}.get((k, lod), 1.); big = {0: 1.15, 1: .92}[lod] if k in ("oak", "ash", "bush") else 1.1
                    c0 = p.reshape(nl, q, 3)[:, :2].mean(1, keepdims=True); p = (c0 + (p.reshape(nl, q, 3) - c0) * big); sel = np.repeat(keep, q); idx = np.cumsum(sel) - 1; i = idx[i[sel[i[:, 0]]]]; p = p.reshape(-1, 3)[sel]; u = u[sel]; n = n[sel]; ce = np.array([0, p[:, 1].mean() * (.92 if k != "pine" else .0), 0]); d = p - ce
                    if k == "pine": d = np.stack([p[:, 0], np.full(len(p), .45 * np.hypot(p[:, 0], p[:, 2]).mean() + 1), p[:, 2]], 1)
                    d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-6); n = n * .30 + d * .85; n /= np.linalg.norm(n, axis=1, keepdims=True); rad = np.linalg.norm((p - ce) / np.ptp(p, axis=0) * 2, axis=1); occ = np.clip(.35 + .75 * rad, 0, 1); ph = np.repeat(r.random(keep.sum()), q); w = np.clip(p[:, 1] / top, 0, 1) ** 1.5 * .6 + .4 * u[:, 1].clip(0, 1); sf.append(("leaf", p * s, n, np.stack([u[:, 0], 1 - u[:, 1]], 1), np.stack([w, ph, occ, np.ones(len(p))], 1), i))
                pk.add(f"{k}{v}_{lod}", sf, leaf=lf, bark=BARK.index(bk), h=hgt, far=layer)
                if lod == 0 and v == 0 and k != "bush": view = sf
        if k == "bush": continue
        S = FR * 4; al, no = np.zeros((G * FR, G * FR, 4), "f4"), np.zeros((G * FR, G * FR, 3), "f4"); al_p = np.vstack([q[1] for q in view]); lo, hi = al_p.min(0), al_p.max(0); c = np.array([0, (hi[1] + max(lo[1], 0)) / 2, 0]); rad = float(np.linalg.norm(np.maximum(np.abs(al_p - c), 0), axis=1).max()) * .97
        for a in range(G):
            for b in range(G):
                f = hemi(a, b); up_ = np.array([0, 1., 0]) if abs(f[1]) < .98 else np.array([0, 0, -1.]); x = np.cross(up_, f); x /= np.linalg.norm(x); y = np.cross(f, x); buf, z = np.zeros((S, S, 7), "f4"), np.full((S, S), 1e9, "f4")
                for m, p, n, u, cc, i in view: q = p - c; Q = np.stack([(q @ x / rad * .5 + .5) * S, (.5 - q @ y / rad * .5) * S, -(q @ f)], 1).astype("f4"); tx = np.dstack([bark[BARK.index(bk)], np.ones((512, 512))]).astype("f4") if m == "bark" else leaf[lf].astype("f4"); raster(Q, np.asarray(u, "f4"), np.asarray(n, "f4"), np.asarray(i, "i4"), tx, 0, buf, z, S)
                o = buf.reshape(FR, 4, FR, 4, 7).mean((1, 3)); m = np.maximum(o[..., 3:4], 1e-3); al[b * FR:(b + 1) * FR, a * FR:(a + 1) * FR] = np.dstack([o[..., :3] / m, o[..., 3]]); nn = o[..., 4:] / m; nn /= np.maximum(np.linalg.norm(nn, axis=-1, keepdims=True), 1e-3); no[b * FR:(b + 1) * FR, a * FR:(a + 1) * FR] = nn * .5 + .5
        e = al[..., 3] > .15; c_ = al[..., :3] * e[..., None]
        for s in (2, 6, 18): bc, bw = blur(al[..., :3] * e[..., None], s), blur(e * 1., s)[..., None]; c_ = np.where((c_.sum(-1, keepdims=True) > 0), c_, np.where(bw > .02, bc / np.maximum(bw, 1e-5), 0))
        al[..., :3] = c_; A_.append(np.clip(al * 255, 0, 255).astype("u1")); N__.append(np.clip(no * 255, 0, 255).astype("u1")); pk.idx[f"{k}0_0"]["rad"] = rad; pk.idx[f"{k}0_0"]["cy"] = float(c[1]); say(k, "қабат", layer, "радиус", round(rad, 1)); layer += 1
    for lod, (n, sz) in enumerate(((300, 3.6), (70, 7.6))):          # Мәңгі ағаштың жапырақ шоғыры: радиусы 10 м шар
        r = np.random.default_rng(70 + lod); d = r.normal(size=(n, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True); d[:, 1] = np.abs(d[:, 1]) * r.choice([1, 1, 1, -.55], n); c = d * 10 * r.uniform(.45, 1., (n, 1)) ** .6; f = d + r.normal(0, .55, (n, 3)); f /= np.linalg.norm(f, axis=1, keepdims=True); a = np.cross(f, r.normal(size=(n, 3))); a /= np.linalg.norm(a, axis=1, keepdims=True); b = np.cross(f, a); s_ = sz * r.uniform(.7, 1.2, (n, 1)); p = np.stack([c + (-a - b) * s_ / 2, c + (a - b) * s_ / 2, c + (a + b) * s_ / 2, c + (-a + b) * s_ / 2], 1).reshape(-1, 3); nn = np.repeat(d * .8 + f * .25 + [0, .25, 0], 4, 0); nn /= np.linalg.norm(nn, axis=1, keepdims=True); occ = np.repeat(np.clip(np.linalg.norm(c, axis=1) / 10 * 1.05 - .05, .1, 1) * np.clip(.72 + d[:, 1] * .4, .3, 1), 4); ph = np.repeat(r.random(n), 4); i = np.arange(n)[:, None] * 4 + [0, 1, 2, 0, 2, 3]; pk.add(f"clump_{lod}", [("leaf", p, nn, np.tile([[0, 1], [1, 1], [1, 0], [0, 0]], (n, 1)), np.stack([np.full(n * 4, .35), ph, occ, np.ones(n * 4)], 1), i)], leaf=0, bark=1, h=20, far=0)
    Image.fromarray(np.vstack(A_), "RGBA").save(DATA / "far.webp", quality=88, alpha_quality=95, exact=True); Image.fromarray(np.vstack(N__)).save(DATA / "far_n.webp", quality=85); pk.save("trees"); Image.fromarray(np.vstack([np.hstack(A_[:3]), np.hstack(A_[3:6])])).resize((1536, 1024)).save("/tmp/far.png")
if __name__ == "__main__": main()
