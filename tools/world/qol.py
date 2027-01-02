"""Саусақ сүйектері: алақан жұмылады, зат ұстайды. world/data/people.dat ішіндегі дайын денеге қосылады, MakeHuman керек емес.
Әр қолға алты сүйек: kn (төрт саусақтың түбі), f0..f3 (ортаңғы буындары: сұқ саусақтан шынашаққа), th (бас бармақ). Оларды WRig.curl() бүгеді.
  python3 tools/world/qol.py        people.py-дан кейін өзі де шақырылады; екінші рет іске қоссаң, ештеңе өзгермейді
"""
import json, zlib
import numpy as np
from common import *
SM = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def islands(n, tri, ok):
    """ok нүктелерінің байланысқан бөліктері: төрт саусақ бөлек-бөлек шығады"""
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components as CC
    t = tri[ok[tri].all(1)]; r = np.r_[t[:, 0], t[:, 1]]; c = np.r_[t[:, 1], t[:, 2]]; return CC(coo_matrix((np.ones(len(r)), (r, c)), shape=(n, n)))[1]
def weld(p):
    return np.unique(np.round(p * 20000).astype(int), axis=0, return_inverse=True)[1].reshape(-1)
def joints(p, tri, w, A, B, e, cut=-.785):
    """Қолдың терісінен буындардың орнын табады. e: +1 L жағы, -1 R жағы"""
    L = np.linalg.norm(B - A); q = (p - A) * np.array([e, 1, 1]) / L          # өлшемсіз: білезік (0,0,0), ортаңғы саусақтың екінші буыны ~(0,-1,-.14)
    g = weld(p); T = g[tri]; n = g.max() + 1; P = np.zeros((n, 3)); P[g] = q; W = np.zeros(n); np.maximum.at(W, g, w)
    ok = (W > .5) & (P[:, 1] < cut); lb = islands(n, T, ok); f = []
    for i in np.unique(lb[ok]):
        m = ok & (lb == i)
        if m.sum() > 25: f.append((P[m][:, 2].mean(), m))
    f.sort(key=lambda x: x[0]); assert len(f) == 4, len(f); out = []
    for _, m in f:
        r = P[m]; k = r[r[:, 1] > r[:, 1].max() - .07].mean(0); d = np.linalg.norm(r - k, axis=1); tip = r[d > d.max() * .93].mean(0); u = np.linalg.norm(tip - k); band = r[(d > .40 * d.max()) & (d < .58 * d.max())]; out.append((k, band.mean(0), d.max()))
    return L, out
def main():
    idx = json.loads((DATA / "people.json").read_text()); raw = bytearray(zlib.decompress((DATA / "people.dat").read_bytes())); N = lambda s, k, t, c: np.frombuffer(raw, t, s["v"] * c, s[k]).reshape(-1, c)
    ref = {}; E = idx["eren"]; H = {b["n"]: b for b in E["bones"]}; names = [b["n"] for b in E["bones"]]; sk = next((s for s in E["s"] if s["m"] == "glove"), None) or next(s for s in E["s"] if s["m"] == "skin"); tri = np.frombuffer(raw, "<i4", sk["ni"], sk["i"]).reshape(-1, 3)          # Ереннің қолғабы да өз қолының пішінінде
    if all("knL" in [b["n"] for b in d["bones"]] for w, d in idx.items() if w[0] != "_"): return
    grp = lambda sd: [i for i, n in enumerate(names) if n[-1] == sd and n[:-1] in ("hand", "kn", "f0", "f1", "f2", "f3", "th")]
    for e, sd in ((1, "L"), (-1, "R")): ref[sd] = joints(N(sk, "p", "<f4", 3).astype("f8"), tri, (N(sk, "w", "<f4", 4) * np.isin(N(sk, "b", "<i4", 4), grp(sd))).sum(1), np.array(H["hand" + sd]["a"]), np.array(H["hand" + sd]["b"]), e, -.805 if sk["m"] == "glove" else -.785)[1]
    for who, d in idx.items():
        if who[0] == "_" or "knL" in [b["n"] for b in d["bones"]]: continue
        names = [b["n"] for b in d["bones"]]; B_ = {b["n"]: b for b in d["bones"]}
        for e, sd in ((1, "L"), (-1, "R")):
            h = names.index("hand" + sd); A, B = np.array(B_["hand" + sd]["a"]), np.array(B_["hand" + sd]["b"]); sk = next(s for s in d["s"] if s["m"] == "skin")
            mass = lambda s: (N(s, "w", "<f4", 4) * (N(s, "b", "<i4", 4) == h)).sum(1); tri = np.frombuffer(raw, "<i4", sk["ni"], sk["i"]).reshape(-1, 3)
            try: L, J = joints(N(sk, "p", "<f4", 3).astype("f8"), tri, mass(sk), A, B, e)
            except AssertionError: L, J = np.linalg.norm(B - A), ref[sd]          # саусақтары жабысып тұр не қолғап киген: Ереннің буындары, өз қолының өлшемімен
            back = lambda q: (A + q * np.array([e, 1, 1]) * L).round(4).tolist(); kn = np.mean([j[0] for j in J], 0); n0 = len(d["bones"]); t0, t1 = np.array([-.13, -.30, -.27]), np.array([-.36, -.73, -.66])
            d["bones"] += [dict(n="kn" + sd, p="hand" + sd, a=back(kn), b=back(np.mean([j[1] for j in J], 0)))] + [dict(n=f"f{i}{sd}", p="kn" + sd, a=back(j[1]), b=back(j[1] + np.array([-.25, -.2, 0]))) for i, j in enumerate(J)] + [dict(n="th" + sd, p="hand" + sd, a=back(t0), b=back(t1))]
            for s in d["s"]:
                if "b" not in s: continue
                m = mass(s)
                if not (m > .02).any(): continue
                q = (N(s, "p", "<f4", 3) - A) * np.array([e, 1, 1]) / L; u = t1 - t0; l = np.clip((q - t0) @ u / (u @ u), 0, 1.2); rad = np.linalg.norm(q - t0 - l[:, None] * u, axis=1); th = SM(.02, .42, l) * SM(.24, .17, rad) * (q[:, 1] > -.80)
                k = SM(-.725, -.815, q[:, 1]) * (1 - th); D = np.stack([np.linalg.norm((q - j[0]) * np.array([.55, .35, 1.6]), axis=1) for j in J], 1); D2 = np.stack([np.minimum(np.linalg.norm((q - j[1]) * np.array([.3, .3, 1.5]), axis=1), D[:, i]) for i, j in enumerate(J)], 1); who_ = D2.argmin(1); K = np.stack([j[0] for j in J])[who_]; R = np.array([j[2] for j in J])[who_]; f2 = SM(.38, .60, np.linalg.norm(q - K, axis=1) / R) * k * (q[:, 1] < -.70)
                bi, wt = N(s, "b", "<i4", 4).copy(), N(s, "w", "<f4", 4).copy(); full = np.zeros((len(m), len(names) + 12), "f4"); np.add.at(full, (np.arange(len(m))[:, None], bi), wt); H = full[:, h].copy(); o = n0
                full[:, h] = H * (1 - k - th * (1 - k)); full[:, o] += H * (k - f2); full[np.arange(len(m)), o + 1 + who_] += H * f2; full[:, o + 5] += H * th * (1 - k)
                top = np.argsort(-full, 1)[:, :4]; w4 = np.take_along_axis(full, top, 1); w4 /= w4.sum(1, keepdims=True); raw[s["b"]:s["b"] + len(m) * 16] = top.astype("<i4").tobytes(); raw[s["w"]:s["w"] + len(m) * 16] = w4.astype("<f4").tobytes()
            names = [b["n"] for b in d["bones"]]
        print(who, "саусақ сүйектері қосылды:", len(names))
    idx["_z"] = len(raw); (DATA / "people.dat").write_bytes(zlib.compress(bytes(raw), 7)); (DATA / "people.json").write_text(json.dumps(idx, separators=(",", ":"), ensure_ascii=False))
if __name__ == "__main__": main()
