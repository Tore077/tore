"""Суреттердің кішірейтілген көшірмесін (mipmap) қосады. Онсыз алыстағы шаш пен киім ұсақ нүктеге айналып жыпылықтайды.
Жаңа сурет қосылған соң: godot --headless --import, сосын осы файл, сосын тағы бір рет --import. Түзететіні болмаса, ештеңе жазбайды."""
import sys
from pathlib import Path
R = Path(__file__).resolve().parents[2] / "world/data"; n = 0
for d in ("people", "crowd", ""):
    for f in sorted((R / d).glob("*.import")) if d else [R / "jal.webp.import", R / "qabyr.webp.import"]:
        s = f.read_text(); t = s
        for a, b in (("mipmaps/generate=false", "mipmaps/generate=true"), ("compress/mode=0", "compress/mode=2"), ("compress/high_quality=false", "compress/high_quality=true"), *([("compress/normal_map=0", "compress/normal_map=1")] if f.name.endswith("_n.webp.import") else [])): t = t.replace(a, b)
        if t != s:
            n += 1
            if "--check" not in sys.argv: f.write_text(t)
print(n, "сурет түзетілді" if "--check" not in sys.argv else "сурет түзетуді керек етеді"); sys.exit(1 if n and "--check" in sys.argv else 0)
