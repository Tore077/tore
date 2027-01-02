"""Модельдер жинағы: world/data/<аты>.dat + <аты>.json. Godot оны WMesh арқылы оқиды."""
from common import *
class Pack:
    def __init__(s, small=False, uvq=128, pq=512): s.pq = pq; s.b = bytearray(); s.idx = {}; s.small = small; s.uvq = uvq; s.q = (lambda a, k: np.round(np.asarray(a, 'f8') * k) / k) if small else (lambda a, k: a)          # small: дәлдігін қысқартып, қысып сақтайды
    def add(s, name, surfs, **meta):
        """surfs: [(материал, p, n, uv, түс немесе None, индекс[, сүйек, салмақ])]"""
        o = []
        for q in surfs:
            m, p, n, uv, c, i = q[:6]; p = np.asarray(p, "<f4").reshape(-1, 3); d = dict(m=m, v=len(p)); put = lambda k, a, t: (d.__setitem__(k, len(s.b)), s.b.extend(np.asarray(a, t).tobytes()))
            put("p", s.q(p, s.pq), "<f4"); put("n", s.q(n, 128), "<f4"); put("u", s.q(uv, s.uvq), "<f4")
            if c is not None: put("c", np.clip(np.asarray(c, "f4").reshape(-1, 4), 0, 1), "<f4")
            i = np.asarray(i, "<i4").ravel(); d["ni"] = len(i); put("i", i, "<i4")
            if len(q) > 6 and q[6] is not None: put("b", q[6], "<i4"); put("w", q[7], "<f4")
            if len(q) > 8 and np.any(q[8]): put("e", q[8] if np.ndim(q[8]) == 2 else np.stack([q[8], np.zeros(len(p))], 1), "<f4")
            if len(q) > 9 and q[9] is not None: [put(f"m{j}", np.asarray(q[9], "f4")[:, j * 4:j * 4 + 4], "<f2") for j in range(4)]          # беттің қалыптары (people.py: morphs)
            o.append(d)
        s.idx[name] = dict(s=o, **meta)
    def keep(s, name, skip):
        """Дайын жинақтан skip-тен басқа модельдің бәрін сол күйінде көшіреді: бір модельді ғана қайта жасағанда керек."""
        import zlib; raw = (DATA / f"{name}.dat").read_bytes(); raw = zlib.decompress(raw) if s.small else raw; idx = json.loads((DATA / f"{name}.json").read_text())
        for k, d in idx.items():
            if k == "_z" or k in skip: continue
            for q in d["s"]:
                for a, n in dict(p=q["v"] * 12, n=q["v"] * 12, u=q["v"] * 8, c=q["v"] * 16, i=q["ni"] * 4, b=q["v"] * 16, w=q["v"] * 16, e=q["v"] * 8, m0=q["v"] * 8, m1=q["v"] * 8, m2=q["v"] * 8, m3=q["v"] * 8).items():
                    if a in q: o = q[a]; q[a] = len(s.b); s.b.extend(raw[o:o + n])
            s.idx[k] = d
    def save(s, name):
        import zlib; raw = bytes(s.b); (DATA / f"{name}.dat").write_bytes(zlib.compress(raw, 7) if s.small else raw); (DATA / f"{name}.json").write_text(json.dumps({**s.idx, **({"_z": len(raw)} if s.small else {})}, separators=(",", ":"), ensure_ascii=False)); say(name, len(s.idx), "модель,", round(len(s.b) / 1e6, 1), "МБ")
def tangent_free(p, i):
    p = np.asarray(p, "f4").reshape(-1, 3); i = np.asarray(i).reshape(-1, 3); f = np.cross(p[i[:, 1]] - p[i[:, 0]], p[i[:, 2]] - p[i[:, 0]]); n = np.zeros_like(p); [np.add.at(n, i[:, k], f) for k in range(3)]; return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
