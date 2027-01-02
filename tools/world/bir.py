"""Бірдей суреттерді біреуге біріктіреді: он төрт адамның шалбарының бедері бір файл болған, сонда әрқайсысы видеокартада да, zip ішінде де бөлек орын алатын.
people.py соңында өзі шақырады. Ортақ суреттің аты ortaq_*.webp, кім қайсысын киетіні people.json ішінде (t суреті, nf бедері)."""
import hashlib, json, re
from pathlib import Path
DATA = Path(__file__).resolve().parents[2] / "world/data"; P = DATA / "people"
def main():
    idx = json.loads((DATA / "people.json").read_text()); use = {}
    for who, d in idx.items():
        if not isinstance(d, dict): continue
        for k, q in d.get("mats", {}).items():
            use.setdefault(q["t"], []).append((q, "t"))
            if q.get("n"): use.setdefault(q.get("nf", q["t"] + "_n"), []).append((q, "nf"))
    for q, n in [(q, n) for n, u in use.items() for q, k in u if k == "nf"]: q["nf"] = n          # t ауысса да, бедері жоғалмасын
    same = {}
    for n in use: same.setdefault(hashlib.md5((P / f"{n}.webp").read_bytes()).hexdigest(), []).append(n)
    cut = 0
    for h, ns in same.items():
        if len(ns) < 2: continue
        o = next((n for n in ns if n.startswith("ortaq_")), None)
        if o is None:
            o = "ortaq_" + re.sub(r"^(skin_)?[a-z0-9]+_", r"\1", ns[0]).removesuffix("_n") + "_" + h[:4] + ("_n" if ns[0].endswith("_n") else "")
            s = P / f"{ns[0]}.webp"; i = P / f"{ns[0]}.webp.import"; s.rename(P / f"{o}.webp"); ns = ns[1:] + ns[:1]
            if i.exists():                                # баптауы (қысу түрі) сақталады, қалғанын Godot өзі толтырады
                t = i.read_text(); i.unlink(); (P / f"{o}.webp.import").write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://world/data/people/%s.webp"\n\n' % o + t[t.index("[params]"):])
        for n in ns:
            for q, k in use[n]: q[k] = o
            if n != o:
                cut += 1
                for x in (f"{n}.webp", f"{n}.webp.import"): (P / x).unlink(missing_ok=True)
    live = {q[k] for u in use.values() for q, k in u}
    for f in P.glob("ortaq_*.webp"):
        if f.stem not in live: f.unlink(); Path(str(f) + ".import").unlink(missing_ok=True)
    for who, d in idx.items():                                # өз атынан шығатын бедерді жазып әурелемейміз
        for q in (d.get("mats", {}).values() if isinstance(d, dict) else ()):
            if q.get("nf") == q["t"] + "_n": del q["nf"]
    (DATA / "people.json").write_text(json.dumps(idx, separators=(",", ":"))); print("бірдей сурет біріктірілді:", cut)
if __name__ == "__main__": main()
