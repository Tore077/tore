"""Қала халқы: MakeHuman (CC0) денелері, people.py сияқты, бірақ көшеде жүз шақты адам жүретіндей жеңіл -> world/data/crowd.dat/json, world/data/crowd/*.webp.
Әр адамның үш көшірмесі бар (жақын, орта, алыс), бәрінің терісі, киімі, шашы бір суретте (1024). Киім мен шаштың суреті түссіз:
реңкін ойында folk.gdshader әр адамға бөлек береді. Сүйегі UV2 ішінде тығыз жазылған: x төрт сүйектің нөмірі, y салмағы.
  MPFB_EXT=... MH_DATA=... python3 tools/world/crowd.py [m0,f0]          (не керегі people.py басында жазылған)
"""
import people as PE
from people import C, M, EARS, goblin, NAMES
from common import *
from meshio import Pack
from PIL import Image
OUT = DATA / "crowd"; OUT.mkdir(exist_ok=True); DYE = (.22, .22, .22)          # түссіз сурет: орташа жарығы .22
T = lambda b=1.8: (C("rehmanpolanski_viking_tunic"), DYE, .85, b); SW = (C("toigo_fisherman_sweater"), DYE, .95, 1.8); RO = (C("donitz_monk_robe"), DYE, .95, 1.6); PA = (C("rehmanpolanski_viking_pants"), DYE, .9, 2.)
BO = (C("rehmanpolanski_viking_boots"), (.11, .068, .04), .75, 2.4); SH = (C("toigo_ankle_boots_male"), (.085, .058, .04), .7, 2.); hair = lambda n: (PE.H(n), DYE, .6, 0); beard = lambda n: (C(n), DYE, .8, 0)
def man(m, skin, brow, wear, t={}, **k): return dict(m=m, skin=skin, eye=k.pop("eye", "brown"), brow=brow, brow_c=DYE, t=t, wear=wear, **k)
FINE = {"l-ear-shape-pointed": 1.6, "r-ear-shape-pointed": 1.6, "l-ear-scale-vert-incr": .9, "r-ear-scale-vert-incr": .9, "head-scale-horiz-decr": .3}; STOUT = {"head-scale-horiz-incr": .8, "head-scale-vert-incr": .6, "head-scale-depth-incr": .7, "nose-scale-horiz-incr": .8, "nose-scale-depth-incr": .5}
WHO = {
    "m0": man(M(1., .42, .58, .48, .50, .25, .6), "young_caucasian_male", "eyebrow001", dict(hair=hair("cortu_short_messy_hair"), tunic=SW, pants=PA, boots=BO)),
    "m1": man(M(1., .68, .60, .74, .46, .25, .5), "middleage_caucasian_male", "eyebrow008", dict(hair=hair("short04"), beard=beard("culturalibre_faun_beard"), tunic=T(), pants=PA, boots=BO), eye="green"),
    "m2": man(M(1., .80, .45, .40, .44, .30, .5), "old_caucasian_male", "eyebrow008", dict(hood=(C("donitz_monk_robe_hood"), DYE, .95, 1.6), beard=beard("rehmanpolanski_beard_viking"), robe=RO, pants=PA, boots=SH), eye="bluegreen"),
    "f0": man(M(0., .42, .48, .45, .48, .30, .7, cupsize=.45), "young_caucasian_female", "eyebrow003", dict(hair=hair("braid01"), robe=RO, pants=PA, boots=SH), eye="green"),
    "f1": man(M(0., .66, .52, .68, .42, .25, .5, cupsize=.55), "middleage_caucasian_female", "eyebrow003", dict(hood=(C("donitz_monk_robe_hood"), DYE, .95, 1.6), robe=RO, pants=PA, boots=SH)),
    "k0": man(M(1., .13, .5, .45, .5, .30, .5), "young_caucasian_male", "eyebrow001", dict(hair=hair("culturalibre_hair_05"), tunic=SW, pants=PA, boots=BO)),
    "e0": man(M(1., .46, .52, .32, .78, .35, .9), "young_caucasian_male", "eyebrow001", dict(hair=hair("faydaen_hair_1"), robe=RO, pants=PA, boots=SH), FINE, eye="ice"),
    "e1": man(M(0., .44, .46, .34, .74, .35, .95, cupsize=.35), "young_caucasian_female", "eyebrow003", dict(hair=hair("long01"), robe=RO, pants=PA, boots=SH), FINE, eye="ice"),
    "d0": man(M(1., .62, .90, .86, .0, .20, .3), "middleage_caucasian_male", "eyebrow008", dict(hair=hair("short04"), beard=beard("rehmanpolanski_beard_viking"), tunic=T(), pants=PA, boots=BO), STOUT),
    "d1": man(M(0., .56, .72, .76, .0, .25, .35, cupsize=.55), "toigo_light_skin_female_ginger", "eyebrow003", dict(hair=hair("elvs_double_mh_braid"), tunic=T(), pants=PA, boots=BO), {k: v * .8 for k, v in STOUT.items()}, eye="green"),
}
for k, a in (("g0", ((.105, .135, .045), .62, .55)), ("g1", ((.155, .15, .05), .85, .80)), ("g2", ((.075, .115, .07), .72, .35))): g = goblin(a[0], DYE, [.3, .3, .3], a[1], a[2]); g.pop("cape"); g["wear"] = dict(tunic=T(2.2), pants=PA, boots=BO); g["brow_c"] = DYE; WHO[k] = g
TAN = dict(m0=(.50, .53, .58), m1=(.52, .52, .58), m2=(.55, .51, .60), f0=(.70, .76, .86), f1=(.62, .64, .72), k0=(.58, .615, .70), e0=(.62, .67, .76), e1=(.80, .88, 1.0), d0=(.50, .49, .53), d1=(.675, .74, .81))
#  үш көшірменің үшбұрыш саны
GOAL = [dict(head=1500, arms=640, eye=150, brow=64, hair=1000, beard=420, hood=420, tunic=1250, robe=1500, pants=420, boots=560), dict(head=340, arms=150, eye=40, hair=280, beard=120, hood=130, tunic=330, robe=430, pants=130, boots=150), dict(head=86, arms=40, hair=70, beard=30, hood=40, tunic=100, robe=130, pants=48, boots=44)]
RECT = dict(face=(0, 0, 320, 512), neck=(320, 0, 192, 112), mouth=(320, 112, 80, 64), inR=(400, 112, 56, 64), inL=(456, 112, 56, 64), handL=(320, 176, 192, 168), handR=(320, 344, 192, 168), tunic=(512, 0, 512, 512), robe=(512, 0, 512, 512), hair=(0, 512, 512, 256), hood=(0, 512, 512, 256), beard=(512, 512, 256, 256), eye=(768, 512, 128, 128), brow=(896, 512, 128, 64), foreL=(768, 640, 128, 128), foreR=(896, 640, 128, 128), pants=(0, 768, 256, 256), boots=(256, 768, 256, 256))
MAT = dict(tunic=0, robe=0, hood=0, pants=1, boots=2, head=3, arms=3, hair=4, beard=4, brow=4, eye=5)
#  MakeHuman терісінің суреті бәрінде бірдей: әр бөлігі өз жерінде тұр
SKIN = dict(head=dict(neck=lambda u: (u[:, 0] < .6) & (u[:, 1] < .3), mouth=lambda u: (u[:, 0] > .6) & (u[:, 1] > .856), inL=lambda u: (u[:, 0] < .08) & (u[:, 1] > .3), inR=lambda u: (u[:, 0] >= .08) & (u[:, 0] < .3) & (u[:, 1] > .3)), arms=dict(handL=lambda u: (u[:, 0] < .56) & (u[:, 1] > .5), handR=lambda u: (u[:, 0] >= .56) & (u[:, 1] > .5), foreL=lambda u: (u[:, 0] < .4) & (u[:, 1] <= .5), foreR=lambda u: (u[:, 0] >= .4) & (u[:, 1] <= .5)))
def parts(k, uv):
    if k not in SKIN: return [(k, np.ones(len(uv), bool))]
    o = [(n, f(uv)) for n, f in SKIN[k].items()]
    if k == "head": o.append(("face", ~np.any([m for _, m in o], 0)))
    return [(n, m) for n, m in o if m.any()]
def build(who):
    import tempfile; J = WHO[who]; tmp = pathlib.Path(tempfile.mkdtemp()); PE.OUT = tmp; r, O = PE.make(J); both = "robe" in J["wear"] and "tunic" in J["wear"]; rect = dict(RECT)
    if both: rect["robe"] = (512, 768, 512, 256)
    sk = PE.diffuse(f"skins/{J['skin']}/{J['skin']}.mhmat"); pic = dict(skin=PE.tex(sk, "skin", J.get("skin_c"), 2048, gam=1.5, bump=1.3), eye=PE.tex(PE.diffuse(f"eyes/materials/{J['eye']}.mhmat"), "eye", None, 512), brow=PE.tex(PE.diffuse(f"eyebrows/{J['brow']}/{J['brow']}.mhclo"), "brow", DYE, 512, True, .4))
    for k, q in J["wear"].items(): fur = k in ("hair", "beard"); pic[k] = PE.tex(PE.diffuse(q[0]), k, q[1], 1024, fur, .45 if fur else .6, 0 if fur else q[3])
    A, N_ = np.zeros((1024, 1024, 4), "u1"), np.zeros((1024, 1024, 3), "u1"); N_[:] = (128, 128, 255); done = {}
    def lay(k, uv, name):          # суреттің керек бөлігін ортақ суретке көшіреді
        x, y, w, h = rect[name]; im = Image.open(tmp / f"{pic[k]}.webp").convert("RGBA"); a, b = (uv.min(0) - .006, uv.max(0) + .006) if k == "skin" else (np.zeros(2), np.ones(2)); W, H_ = im.size; box = (a[0] * W, a[1] * H_, b[0] * W, b[1] * H_); c = np.asarray(im.resize((w, h), Image.LANCZOS, box=tuple(np.clip(box, 0, W)))); A[y:y + h, x:x + w] = c
        if k not in ("hair", "beard", "brow"): A[y:y + h, x:x + w, 3] = 255
        f = tmp / f"{pic[k]}_n.webp"
        if f.exists(): N_[y:y + h, x:x + w] = np.asarray(Image.open(f).convert("RGB").resize((w, h), Image.LANCZOS, box=tuple(np.clip(box, 0, W))))
        done[name] = (np.clip(a, 0, 1), np.clip(b, 0, 1))
    pk = Pack(True); pk.q = lambda a, k: np.round(np.asarray(a, "f8") * k * 16) / (k * 16)
    for lod, goal in enumerate(GOAL):
        S, bones, _ = PE.take(r, O, {k: (v * 2 // 3 if both and k == "robe" else v) for k, v in goal.items()}, (.13, .115) if J["wear"].get("tunic", SW) != SW else (.085, .055)); out = []; o = 0
        for k, p, n, uv, _, I, b, w in (x[:8] for x in S):
            if k in ("hair", "hood"): p = p + n * (.004, .009, .018)[lod]          # жеңілдеген шаштан бастың терісі шықпасын
            uv = np.asarray(uv, "f8"); names = parts(k, uv); src = "skin" if k in ("head", "arms") else k; q = np.zeros_like(uv)
            for nm, m in names:
                if nm not in done:
                    lay(src, uv[m], nm)
                    if k in ("tunic", "robe", "hood", "pants", "hair", "beard"):          # орташа жарығы .22 болсын: суреттің киім тұрған жері ғана есепке кіреді
                        x, y, w_, h_ = rect[nm]; g = (A[y:y + h_, x:x + w_, :3] / 255.) ** 2.2; ij = np.clip(uv, 0, .9999) * [w_, h_]; v = g[ij[:, 1].astype(int), ij[:, 0].astype(int), 1]; g *= .22 / max(np.median(v) if k == "tunic" else v.mean(), .02); g = np.where(g > .22, .22 + (g - .22) * .12, g) if k == "tunic" else g; A[y:y + h_, x:x + w_, :3] = (np.clip(g, 0, 1) ** (1 / 2.2) * 255).astype("u1")
                a, z = done[nm]; x, y, w_, h_ = rect[nm]; pad = 2.; t = np.clip((uv[m] - a) / (z - a), 0, 1); q[m] = (np.array([x, y]) + pad + t * (np.array([w_, h_]) - 2 * pad)) / 1024
            b, w = np.asarray(b), np.asarray(w, "f8"); w = np.where(w < .06, 0, w); w /= w.sum(1, keepdims=True); wi = np.round(w * 63).astype("i8"); bi = np.where(wi > 0, b, 0).astype("i8"); e = np.stack([(bi << np.array([0, 5, 10, 15])).sum(1), (wi << np.array([0, 6, 12, 18])).sum(1)], 1).astype("f8")
            col = np.stack([np.full(len(p), MAT[k] / 8), np.clip(p[:, 1] / 2, 0, 1), np.zeros(len(p)), np.ones(len(p))], 1); out.append((k, p, n, q, col, np.asarray(I) + o, e)); o += len(p)
        j = lambda i: np.concatenate([a[i] for a in out]); pk.add(f"{who}_{lod}", [("folk", j(1), j(2), j(3), j(4), j(5), None, None, j(6))], **(dict(bones=bones, h=round(float(j(1)[:, 1].max()), 3)) if lod == 0 else {})); say(who, lod, "үшбұрыш", len(j(5)), "нүкте", o)
    if who in TAN:
        for nm in ("face", "neck", "handL", "handR", "foreL", "foreR"): x, y, w, h = rect[nm]; c = (A[y:y + h, x:x + w, :3] / 255.) ** 2.2 * np.array(TAN[who]); A[y:y + h, x:x + w, :3] = (np.clip(c, 0, 1) ** (1 / 2.2) * 255).astype("u1")
    Image.fromarray(A, "RGBA").save(OUT / f"{who}.webp", quality=92, method=6, exact=True); Image.fromarray(N_).save(OUT / f"{who}_n.webp", quality=90, method=6); return pk
def main():
    if "--part" in sys.argv: w = sys.argv[-1]; build(w).save(f"part_{w}"); return
    import subprocess; from concurrent.futures import ThreadPoolExecutor
    only = sys.argv[1].split(",") if len(sys.argv) > 1 else list(WHO); pk = Pack(True)
    if (DATA / "crowd.json").exists(): pk.keep("crowd", [f"{w}_{l}" for w in only for l in range(3)])
    with ThreadPoolExecutor(4) as ex: list(ex.map(lambda w: subprocess.run([sys.executable, __file__, "--part", w], check=True), only))
    for w in only:
        pk.keep(f"part_{w}", [])
        for x in ("dat", "json"): (DATA / f"part_{w}.{x}").unlink()
    pk.save("crowd")
if __name__ == "__main__": main()
