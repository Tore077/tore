"""Барлық бөлшекті құрып, world/data/props.dat ішіне жинайды. Шам, от, түтін орындарын build/world/props.json ішіне жазады."""
from kit import *
import importlib, multiprocessing as mp
def one(m):
    mod = importlib.import_module(m); o = []
    for n, f in mod.PARTS.items():
        k = f(); c = Pack(True); k.out(c, n); P = np.concatenate([q[0] for L in k.S.values() for q in L]); low = P[P[:, 1] < max(4., P[:, 1].min() + 3)] if len(P) else P; o.append((n, bytes(c.b), c.idx, dict(lo=P.min(0).round(2).tolist(), hi=P.max(0).round(2).tolist(), fx=[float(low[:, 0].min()), float(low[:, 0].max()), float(low[:, 2].min()), float(low[:, 2].max())], lamps=[list(map(float, q)) for q in k.lamps], fires=[list(map(float, q)) for q in k.fires], smokes=[list(map(float, q)) for q in k.smokes], tips=[list(map(float, q)) for q in getattr(k, "tips", [])], tris=k.tris(), far=k.tris(False))))
    return o
def main():
    pk = Pack(True); meta = {}
    with mp.Pool(4) as p:
        for L in p.imap(one, ["props_d", "props_b", "props_c", "props_a", "props_e", "props_f", "props_g"]):
            for n, b, idx, mt in L:
                off = len(pk.b); pk.b.extend(b); meta[n] = mt
                for nm, d in idx.items(): pk.idx[nm] = dict(s=[{k: (v + off if k in ("p", "n", "u", "c", "i", "e", "b", "w") else v) for k, v in s.items()} for s in d["s"]], r=round(float(np.abs([mt["lo"], mt["hi"]]).max()), 1)) if nm != n else dict(s=[{k: (v + off if k in ("p", "n", "u", "c", "i", "e", "b", "w") else v) for k, v in s.items()} for s in d["s"]], r=round(float(np.abs([mt["lo"], mt["hi"]]).max()), 1), lo=mt["lo"], hi=mt["hi"])
    pk.save("props"); (CACHE / "props.json").write_text(json.dumps(meta)); big = sorted(meta.items(), key=lambda t: -t[1]["tris"])[:12]; say("ең ауырлары", [(n, m["tris"], m["far"]) for n, m in big])
if __name__ == "__main__": main()
