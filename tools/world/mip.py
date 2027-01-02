"""Суреттердің кішірейтілген көшірмесін (mipmap) қосады. Онсыз алыстағы шаш пен киім ұсақ нүктеге айналып жыпылықтайды.
Жаңа сурет қосылған соң: godot --headless --import, сосын осы файл, сосын тағы бір рет --import. Түзететіні болмаса, ештеңе жазбайды."""
import sys
from pathlib import Path
LIGHT = {f"skin_{q}_n" for q in ("gob0", "gob1", "gob2", "toigo_light_skin_male_ginger", "young_caucasian_female2", "young_caucasian_male2", "onlytheghosts_old_eurasian_male", "onlytheghosts_old_eurasian_female", "onlytheghosts_young_eurasian_female", "old_caucasian_female", "young_caucasian_male")}          # кейінгі қатардағылардың бедері жеңіл түрде (BC1): ойын файлы 524 МБ-тан аспауы керек
SMALL = {"skin_toigo_light_skin_male_ginger", "skin_toigo_light_skin_male_ginger_n"}          # Тоқпақ: түсте ғана көрінеді, жартылай көлем жетеді
R = Path(__file__).resolve().parents[2] / "world/data"; n = 0
for d in ("people", "crowd", ""):
    for f in sorted((R / d).glob("*.import")) if d else [R / "jal.webp.import", R / "atjal.webp.import", R / "at_n.webp.import", R / "at_c.webp.import", R / "qabyr.webp.import"]:
        s = f.read_text(); t = s
        for a, b in (("mipmaps/generate=false", "mipmaps/generate=true"), ("compress/mode=0", "compress/mode=2"), ("compress/high_quality=false", "compress/high_quality=true"), *([("compress/normal_map=0", "compress/normal_map=1")] if f.name.endswith("_n.webp.import") else [])): t = t.replace(a, b)
        if f.name.split(".")[0] in LIGHT: t = t.replace("compress/high_quality=true", "compress/high_quality=false").replace("compress/normal_map=1", "compress/normal_map=2")
        if f.name.split(".")[0] in SMALL: t = t.replace("process/size_limit=0", "process/size_limit=1024")
        if t != s:
            n += 1
            if "--check" not in sys.argv: f.write_text(t)
print(n, "сурет түзетілді" if "--check" not in sys.argv else "сурет түзетуді керек етеді"); sys.exit(1 if n and "--check" in sys.argv else 0)
