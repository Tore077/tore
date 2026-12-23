"""Модельдер жинағы: world/data/<аты>.dat + <аты>.json. Godot оны WMesh арқылы оқиды."""
from common import *
class Pack:
    def __init__(s): s.b = bytearray(); s.idx = {}
    def add(s, name, surfs, **meta):
        """surfs: [(материал, p, n, uv, түс немесе None, индекс[, сүйек, салмақ])]"""
        o = []
        for q in surfs:
            m, p, n, uv, c, i = q[:6]; p = np.asarray(p, "<f4").reshape(-1, 3); d = dict(m=m, v=len(p)); put = lambda k, a, t: (d.__setitem__(k, len(s.b)), s.b.extend(np.asarray(a, t).tobytes()))
            put("p", p, "<f4"); put("n", n, "<f4"); put("u", uv, "<f4")
            if c is not None: put("c", np.clip(np.asarray(c, "f4").reshape(-1, 4), 0, 1), "<f4")
            i = np.asarray(i, "<i4").ravel(); d["ni"] = len(i); put("i", i, "<i4")
            if len(q) > 6: put("b", q[6], "<i4"); put("w", q[7], "<f4")
            o.append(d)
        s.idx[name] = dict(s=o, **meta)
    def save(s, name):
        (DATA / f"{name}.dat").write_bytes(bytes(s.b)); (DATA / f"{name}.json").write_text(json.dumps(s.idx, separators=(",", ":"), ensure_ascii=False)); say(name, len(s.idx), "модель,", round(len(s.b) / 1e6, 1), "МБ")
def tangent_free(p, i):
    p = np.asarray(p, "f4").reshape(-1, 3); i = np.asarray(i).reshape(-1, 3); f = np.cross(p[i[:, 1]] - p[i[:, 0]], p[i[:, 2]] - p[i[:, 0]]); n = np.zeros_like(p); [np.add.at(n, i[:, k], f) for k in range(3)]; return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
