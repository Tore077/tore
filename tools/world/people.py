"""Адамдар: MakeHuman (CC0) денелері ойынның сүйегіне отырғызылады -> world/data/people.dat/json, суреттері world/data/people/*.webp.
Керек: pip install bpy; MPFB кеңейтпесі (extensions.blender.org) пен MakeHuman топтамалары (static.makehumancommunity.org/assets/assetpacks.html):
system assets, suits02, shoes01, bodyparts05, hair01, skins01, skins02. Бәрі CC0.
  MPFB_EXT=<ішінде user_default/mpfb бар папка> MH_DATA=<ашылған топтамалар> python3 tools/world/people.py [eren,qyrau]
"""
import os, re, sys, glob
EXT = os.environ.get("MPFB_EXT", "/tmp/bl/ext"); D = os.environ.get("MH_DATA", "/tmp/dl/mhp/data").rstrip("/") + "/"
os.environ["BLENDER_USER_EXTENSIONS"] = EXT; os.environ.setdefault("BLENDER_USER_RESOURCES", "/tmp/bl/res")
from common import *
from meshio import Pack
import sew, sauyt, sauyt_er, shash, bet
from scipy.spatial import cKDTree
from PIL import Image
import bpy, addon_utils
from mathutils import Vector, Matrix
addon_utils.enable("bl_ext.user_default.mpfb", default_set=True)
from bl_ext.user_default.mpfb.services import HumanService as HS, TargetService as TS
OUT = DATA / "people"; OUT.mkdir(exist_ok=True)
C = lambda n: f"clothes/{n}/{n}.mhclo"
H = lambda n: f"hair/{n}/{n}.mhclo"
GREY = (.235, .23, .22)
# терінің реңкі: суреттер экранға арналған, ойынның күнінде екі есе ақшыл көрінеді
TAN = dict(eren=[.55, .51, .60], kid=[.58, .615, .70], qyrau=[.80, .775, .83], tuime=[.675, .74, .81], qaisar=[.487, .517, .566], bota=[.62, .66, .74], toqpaq=[.60, .62, .68], ana=[.60, .63, .70], ake=[.50, .52, .57], albasty=[.60, .72, .86], gulbala=[.70, .77, .92], narin=[.60, .66, .70], elf=[.52, .55, .58], qart0=[.68, .82, 1.04], qart1=[.66, .74, .88], saule0=[.62, .66, .74], saule1=[.60, .63, .70], saule2=[.58, .60, .66])
#  аты: дене өлшемі, терісі, көзі, бет ерекшелігі, заттары: материал -> (файл, реңк немесе None, күңгірттік, бедер)
VIK = dict(tunic=(C("rehmanpolanski_viking_tunic"), None, .72, 2.2), pants=(C("rehmanpolanski_viking_pants"), (.115, .085, .062), .88, 2.0), boots=(C("rehmanpolanski_viking_boots"), (.13, .080, .045), .70, 2.4))
ROBE = lambda c: dict(robe=(C("donitz_monk_robe"), c, .95, 1.5), pants=(C("rehmanpolanski_viking_pants"), (.030, .028, .030), .9, 2.), boots=(C("toigo_ankle_boots_male"), (.09, .06, .04), .65, 2.))
M = lambda g, age, mus, wei, hei, asia=.3, pro=.72, **k: dict(gender=g, age=age, muscle=mus, weight=wei, height=hei, proportions=pro, race=dict(asian=asia, caucasian=1 - asia, african=0.), **k)
EARS = {f"{s}-ear-{k}": v for s in "lr" for k, v in {"scale-incr": 1.8, "shape-pointed": 1.7, "scale-vert-incr": 1.6, "wing-incr": 1.2, "rot-backward": .5}.items()}
GOB = {**EARS, "nose-scale-depth-incr": 1., "nose-point-down": .8, "nose-hump-incr": .9, "nose-scale-vert-incr": .6, "chin-prominent-incr": .8, "chin-triangle": .8, "mouth-scale-horiz-incr": .9}
def goblin(c, cloth, cp, age, wei, **k): return dict(m=M(1., age, .62, wei, .0, .3, .1), skin="old_caucasian_male", skin_c=c, eye="brownlight", brow="eyebrow008", brow_c=(.03, .025, .02), t={**GOB, "head-scale-horiz-incr": .9, "head-scale-vert-incr": .5, "head-scale-depth-incr": .8, **k}, bald=True, wear=dict(tunic=(C("rehmanpolanski_viking_tunic"), cloth, .9, 2.4), pants=(C("rehmanpolanski_viking_pants"), tuple(x * .8 for x in cloth), .95, 2.), boots=(C("rehmanpolanski_viking_boots"), (.09, .055, .03), .8, 2.4)), cape=dict(tone=cp, lining=[x * .6 for x in cp], cut=dict(hem=.55, rag=.05, wide=.88, folds=4.5, seed=int(age * 100))))
ELF = {f"{s}-ear-{k}": v for s in "lr" for k, v in {"scale-vert-incr": 1.5, "shape-pointed": 1.5, "scale-incr": .7, "wing-incr": .35, "rot-backward": .9}.items()}          # элфтің құлағы: гоблиндікінен жіңішке, артқа қарай
LR = lambda d: {f"{e}-{k}": v for e in "lr" for k, v in d.items()}          # беттің екі жағына бірдей
WHO = {
    "eren": dict(m=M(1., .74, .66, .40, .52, .22), skin="old_caucasian_male", eye="bluegreen", brow="eyebrow008", brow_c=(.13, .125, .118), t={}, wear=dict(hair=(H("culturalibre_hair_02"), (.150, .148, .146), .6, 0), beard=(C("grinsegold_beard_sigmund_wip"), GREY, .8, 0), **{**VIK, "pants": (VIK["pants"][0], (.040, .035, .033), .88, 2.0), "boots": (VIK["boots"][0], (.050, .034, .024), .66, 2.4)}), plate="er", cape=dict(tone=[.165, .150, .156], lining=sauyt_er.RED, trim=[.20, .125, .06], fur=(.034, .029, .027), long=.100, cut=dict(wide=.78, folds=5.5, rag=.020, hem=.30))),
    "kid": dict(m=M(1., .13, .5, .45, .5, .30, .5), skin="young_caucasian_male", eye="bluegreen", brow="eyebrow001", brow_c=(.10, .06, .035), t={}, wear=dict(hair=(H("cortu_short_messy_hair"), (.10, .058, .032), .6, 0), tunic=(C("toigo_fisherman_sweater"), (.30, .22, .13), .95, 1.8), pants=(C("rehmanpolanski_viking_pants"), (.13, .10, .07), .9, 2.), boots=(C("rehmanpolanski_viking_boots"), (.15, .095, .055), .75, 2.4))),
    "tuime": dict(m=M(0., .56, .72, .72, .0, .25, .35, cupsize=.55), skin="toigo_light_skin_female_ginger", eye="green", brow="eyebrow003", brow_c=(.22, .08, .03), t={"head-scale-horiz-incr": .6, "head-scale-vert-incr": .5, "head-scale-depth-incr": .5, "nose-scale-horiz-incr": .4}, wear=dict(hair=(H("elvs_double_mh_braid"), (.30, .075, .022), .6, 0), tunic=(C("rehmanpolanski_viking_tunic"), (.055, .13, .125), .8, 2.2), pants=(C("rehmanpolanski_viking_pants"), (.12, .075, .045), .9, 2.), boots=(C("rehmanpolanski_viking_boots"), (.12, .06, .03), .7, 2.4))),
    "qaisar": dict(m=M(1., .36, .55, .40, .45, .30, .6), skin="young_caucasian_male", eye="brown", brow="eyebrow001", brow_c=(.05, .035, .025), t={}, wear=dict(hair=(H("cortu_short_messy_hair"), (.035, .026, .022), .6, 0), tunic=(C("toigo_fisherman_sweater"), (.10, .13, .055), .95, 1.8), pants=(C("rehmanpolanski_viking_pants"), (.09, .075, .055), .9, 2.), boots=(C("rehmanpolanski_viking_boots"), (.10, .065, .04), .75, 2.4)), cape=dict(tone=[.25, .30, .16], lining=[.22, .17, .10], trim=[.34, .30, .16], cut=dict(hem=.36, seed=8))),
    "gob0": goblin((.105, .135, .045), (.17, .10, .045), [.34, .23, .14], .62, .55),
    "gob1": goblin((.155, .15, .05), (.12, .055, .045), [.30, .16, .13], .85, .80, **{"nose-scale-horiz-incr": 1.}),
    "gob2": goblin((.075, .115, .07), (.075, .095, .065), [.23, .25, .19], .72, .35),
    "qyrau": dict(m=M(0., .50, .50, .30, .59, .50, 1., cupsize=.5), skin="young_caucasian_female", eye="lightblue", brow="eyebrow004", brow_c=(.040, .052, .070), lash="eyelashes03", t={"upperlegs-height-incr": .16, "lowerlegs-height-incr": .13, "measure-waist-circ-decr": .5, "measure-shoulder-dist-decr": .3, "neck-scale-horiz-decr": .5, "neck-scale-depth-decr": .3,
        # беті (2027-01-02, үшінші рет): иегі үшкір, маңдайы аласа, көзі ірі, мұрны кіші, ерні толық
        "chin-width-decr": .7, "chin-triangle": .35, "chin-bones-decr": .5, "chin-height-decr": .6, "head-scale-horiz-decr": .4, "head-oval": .6, "head-fat-decr": .25, "forehead-scale-vert-decr": .6, "nose-scale-horiz-decr": .55, "nose-volume-decr": .45, "nose-width1-decr": .4, "nose-point-width-decr": .35, "nose-scale-vert-decr": .7, "nose-point-up": .3, "nose-scale-depth-decr": .5, "nose-width2-decr": .3,
        "mouth-scale-horiz-decr": .1, "mouth-angles-up": .5, "mouth-upperlip-volume-incr": .4, "mouth-lowerlip-volume-incr": .2, "mouth-cupidsbow-incr": .5, "eyebrows-angle-up": .3, **LR({"eye-scale-incr": 1.7, "eye-height2-decr": .45, "cheek-bones-incr": .1, "cheek-volume-incr": .2, "eye-trans-down": .5, "eye-corner2-up": .6})},
        paint=dict(lip=.0632, blush_k=.30, lid_k=.30, tone=(1.06, .985, .93)), iris=dict(big=1.28, glow=1.05, col=(.06, .22, .62), k=.62), plate=True, shine=True, wear=dict(hair=(H("ponytail01"), (.135, .255, .40), .5, 0), tunic=(C("rehmanpolanski_viking_tunic"), (.050, .058, .072), .80, 2.2), pants=(C("rehmanpolanski_viking_pants"), (.028, .032, .042), .9, 2.), boots=(C("rehmanpolanski_viking_boots"), (.10, .055, .032), .7, 2.4))),
    # 1-тараудың үшінші бөлігі, Тұман: Қайсардың қарындасы Бота, түстегі Тоқпақ (гоблинге айналмай тұрғандағы), Ереннің анасы мен әкесі, Албасты
    "bota": dict(m=M(0., .11, .45, .48, .5, .30, .5), skin="young_caucasian_female", eye="brown", brow="eyebrow001", brow_c=(.06, .04, .03), t={}, wear=dict(hair=(H("toigo_blunt_bob_with_bangs"), (.075, .042, .026), .55, 0), **{**ROBE((.25, .055, .040)), "boots": (C("toigo_ankle_boots_female"), (.12, .07, .04), .7, 2.)})),
    "gulbala": dict(shine=True, m=M(0., .075, .45, .52, .45, .35, .5), skin="young_caucasian_female", eye="ice", brow="eyebrow001", brow_c=(.085, .11, .145), t={}, wear=dict(hair=(H("toigo_blunt_bob_with_bangs"), (.135, .255, .40), .5, 0), **{**ROBE((.16, .25, .36)), "boots": (C("toigo_ankle_boots_female"), (.16, .12, .09), .7, 2.)})),
    "toqpaq": dict(m=M(1., .55, .80, .74, .0, .22, .3), skin="toigo_light_skin_male_ginger", eye="green", brow="eyebrow008", brow_c=(.20, .075, .03), t={"head-scale-horiz-incr": .6, "head-scale-vert-incr": .4, "head-scale-depth-incr": .5, "nose-scale-horiz-incr": .7}, wear=dict(hair=(H("rehmanpolanski_hair_bun_brown"), (.135, .052, .024), .6, 0), beard=(C("rehmanpolanski_beard_viking"), (.14, .052, .023), .8, 0), tunic=(C("rehmanpolanski_viking_tunic"), (.15, .075, .035), .8, 2.2), pants=(C("rehmanpolanski_viking_pants"), (.10, .070, .045), .9, 2.), boots=(C("rehmanpolanski_viking_boots"), (.10, .055, .03), .7, 2.4))),
    "ana": dict(m=M(0., .55, .5, .45, .52, .28, .75, cupsize=.45), skin="young_caucasian_female2", eye="bluegreen", brow="eyebrow001", brow_c=(.09, .055, .032), t={}, wear=dict(hair=(H("culturalibre_hair_01"), (.12, .066, .034), .55, 0), **{**ROBE((.42, .33, .20)), "boots": (C("toigo_ankle_boots_female"), (.12, .07, .04), .7, 2.)})),
    "ake": dict(m=M(1., .56, .66, .46, .62, .22, .65), skin="young_caucasian_male2", eye="bluegreen", brow="eyebrow008", brow_c=(.07, .042, .024), t={}, wear=dict(hair=(H("culturalibre_hair_02"), (.085, .048, .026), .6, 0), beard=(C("wdg_scruffy_beard"), (.085, .048, .026), .8, 0), tunic=(C("rehmanpolanski_viking_tunic"), (.20, .16, .10), .75, 2.2), pants=(C("rehmanpolanski_viking_pants"), (.11, .085, .06), .88, 2.), boots=(C("rehmanpolanski_viking_boots"), (.12, .075, .04), .7, 2.4)), cape=dict(tone=[.42, .36, .28], lining=[.22, .28, .36], trim=[.60, .48, .26], cut=dict(hem=.30, seed=5))),
    "albasty": dict(m=M(0., .52, .30, .16, .97, .30, .95, cupsize=.3), skin="young_caucasian_female", eye="ice", brow="eyebrow003", brow_c=(.45, .44, .38), t={"head-scale-vert-incr": .3}, wear=dict(hair=(H("long01"), (.62, .58, .44), .5, 0), **ROBE((.62, .66, .68)))),
    # 1-тараудың төртінші бөлігі, Мәңгі ағаш: элф Нәрін (қырық жыл отырған: иығын мүк басқан), қақпа күзетшісі, қарттар, Сәуленің үш жасы
    "narin": dict(m=M(0., .50, .42, .26, .74, .42, .95, cupsize=.35), skin="onlytheghosts_young_eurasian_female", eye="brownlight", brow="eyebrow001", brow_c=(.055, .035, .024), lash="eyelashes02", t={**ELF, **LR({"eye-scale-incr": .22, "cheek-bones-incr": .45}), "chin-width-decr": .35, "head-oval": .4, "nose-scale-horiz-decr": .25, "neck-scale-vert-incr": .3}, wear=dict(hair=(H("o4saken_long01"), (.060, .034, .020), .5, 0), **{**ROBE((.085, .135, .060)), "boots": (C("toigo_ankle_boots_female"), (.11, .075, .045), .7, 2.)}), cape=dict(tone=[.17, .22, .10], lining=[.30, .24, .12], trim=[.48, .44, .20], fur=(.085, .145, .030), long=.060, cut=dict(hem=.16, seed=21))),
    "elf": dict(m=M(1., .52, .56, .28, .84, .38, .85), skin="young_caucasian_male2", eye="green", brow="eyebrow001", brow_c=(.16, .12, .07), t={**ELF, "chin-width-decr": .3, "head-oval": .3}, wear=dict(hair=(H("o4saken_long01"), (.30, .225, .125), .5, 0), tunic=(C("rehmanpolanski_viking_tunic"), (.060, .115, .060), .8, 2.2), pants=(C("rehmanpolanski_viking_pants"), (.085, .075, .050), .9, 2.), boots=(C("rehmanpolanski_viking_boots"), (.11, .075, .040), .7, 2.4)), cape=dict(tone=[.16, .24, .13], lining=[.26, .22, .12], trim=[.50, .46, .22], cut=dict(hem=.22, seed=14))),
    "qart0": dict(m=M(1., .90, .36, .30, .80, .40, .8), skin="onlytheghosts_old_eurasian_male", eye="green", brow="eyebrow008", brow_c=(.42, .42, .38), t=dict(ELF), wear=dict(hair=(H("o4saken_long01"), (.52, .52, .47), .6, 0), beard=(C("grinsegold_beard_sigmund_wip"), (.50, .50, .45), .8, 0), **ROBE((.20, .215, .13)))),
    "qart1": dict(m=M(0., .90, .32, .34, .70, .40, .8, cupsize=.3), skin="onlytheghosts_old_eurasian_female", eye="bluegreen", brow="eyebrow001", brow_c=(.40, .40, .36), t=dict(ELF), wear=dict(hair=(H("long01"), (.50, .50, .46), .6, 0), **ROBE((.16, .20, .17)))),
    "saule0": dict(shine=True, m=M(0., .075, .45, .46, .5, .32, .5), skin="young_caucasian_female", eye="brown", brow="eyebrow001", brow_c=(.07, .045, .03), t={}, wear=dict(hair=(H("elvs_double_mh_braid"), (.10, .055, .03), .5, 0), **{**ROBE((.42, .30, .14)), "boots": (C("toigo_ankle_boots_female"), (.16, .12, .09), .7, 2.)})),
    "saule1": dict(shine=True, m=M(0., .54, .48, .42, .50, .32, .7, cupsize=.45), skin="young_caucasian_female", eye="brown", brow="eyebrow001", brow_c=(.07, .045, .03), t={}, wear=dict(hair=(H("elvs_french_braid_variation"), (.10, .055, .03), .5, 0), **{**ROBE((.42, .30, .14)), "boots": (C("toigo_ankle_boots_female"), (.16, .12, .09), .7, 2.)})),
    "saule2": dict(m=M(0., .95, .22, .44, .30, .32, .6, cupsize=.45), skin="old_caucasian_female", eye="brown", brow="eyebrow001", brow_c=(.45, .44, .42), t={}, wear=dict(hair=(H("elvs_reverse_french_braid_bun"), (.55, .54, .52), .6, 0), **{**ROBE((.34, .25, .14)), "boots": (C("toigo_ankle_boots_female"), (.16, .12, .09), .7, 2.)})),
}
def tex(path, name, tint=None, size=1024, alpha=False, gam=.55, bump=0.):
    """Сурет: өлшемін кішірейтеді, түсін ауыстырады, бедерін (нормаль картасын) шығарады."""
    im = Image.open(path); has = im.mode in ("RGBA", "LA", "P"); im = im.convert("RGBA"); s = size / max(im.size); im = im.resize((size, size), Image.LANCZOS) if im.size != (size, size) else im
    a = np.asarray(im).astype("f4") / 255; A_ = a[..., 3:]; k = A_[..., 0] > .35; lin = a[..., :3] ** 2.2; l = lin @ np.array([.3, .59, .11], "f4"); m = l[k].mean() if k.any() else l.mean()
    if alpha and k.any() and size > 512:          # шаш: салынған жылтырды алып, талдарын ғана қалдырамыз
        kf = k.astype("f4"); B_ = lambda x, r: cv2.GaussianBlur(x * kf, (0, 0), r) / np.maximum(cv2.GaussianBlur(kf, (0, 0), r), .02); d = np.log(l + .0015); mu = B_(d, size / 90); sd = np.sqrt(np.maximum(B_((d - mu) ** 2, size / 60), 1e-4)); l = np.where(k, np.exp(np.clip((d - mu) / sd, -2.2, 1.8) * .34) * m, l); gam = 1.
    if tint is not None: lin = np.clip((np.maximum(l, .004) / m) ** gam, .15, 1.7 if alpha else 3.2)[..., None] * np.array(tint, "f4")
    rgb = np.clip(lin, 0, 1) ** (1 / 2.2)
    if alpha and k.any(): w = A_; f = cv2.GaussianBlur(rgb * w, (0, 0), 12) / np.maximum(cv2.GaussianBlur(w[..., 0], (0, 0), 12), 1e-3)[..., None]; far = cv2.GaussianBlur(w[..., 0], (0, 0), 12)[..., None] < .01; f = np.where(far, rgb[k].mean(0), f); rgb = np.where(w > .5, rgb, f)
    o = np.concatenate([rgb, A_ if alpha else np.ones_like(A_)], 2); Image.fromarray((np.clip(o, 0, 1) * 255).astype("u1")).save(OUT / f"{name}.webp", quality=92, method=6) if alpha else Image.fromarray((np.clip(rgb, 0, 1) * 255).astype("u1")).save(OUT / f"{name}.webp", quality=92, method=6)
    if bump:
        h = cv2.GaussianBlur(np.log(l + .02), (0, 0), 1.); h -= cv2.GaussianBlur(h, (0, 0), 24); gx = cv2.Sobel(h, cv2.CV_32F, 1, 0, scale=.25) * bump; gy = cv2.Sobel(h, cv2.CV_32F, 0, 1, scale=.25) * bump; n = np.stack([-gx, gy, np.ones_like(h)], 2); n /= np.linalg.norm(n, axis=2, keepdims=True)
        Image.fromarray(((n * .5 + .5) * 255).astype("u1")).save(OUT / f"{name}_n.webp", quality=92, method=6)
    return name
def diffuse(f):
    """.mhclo не .mhmat ішінен негізгі суретін табады"""
    f = pathlib.Path(D + f if not str(f).startswith("/") else f)
    if f.suffix == ".mhclo": f = f.parent / re.search(r"^material\s+(\S.*)$", f.read_text(errors="ignore"), re.M).group(1).strip()
    return f.parent / re.search(r"^diffuseTexture\s+(\S.*)$", f.read_text(errors="ignore"), re.M).group(1).strip()
BONES = json.loads((DATA / "beings.json").read_text())["eren"]["bones"]; NAMES = [b["n"] for b in BONES]; NI = {n: i for i, n in enumerate(NAMES)}
def ours(b):
    s = {"r": "L", "l": "R"}.get(b[-1], "") if b[-2:-1] == "_" else ""          # ойында L: +x жағы, яғни кейіпкердің оң қолы
    b = b[:-2] if s else b
    return {"pelvis": "hips", "Root": "hips", "spine_01": "spine", "spine_02": "chest", "spine_03": "chest", "clavicle": "chest", "neck_01": "neck", "head": "head", "upperarm": "arm" + s, "lowerarm": "fore" + s, "thigh": "thigh" + s, "calf": "shin" + s, "foot": "foot" + s, "ball": "foot" + s}.get(b, "hand" + s)
G = lambda v: np.stack([-v[..., 0], v[..., 2], v[..., 1]], -1)                    # Blender -> ойын
def pose(r):
    """Денені ойынның бастапқы қалпына қояды: қолы төмен, саусағы сәл бүгулі."""
    P = r.pose.bones; up = lambda: bpy.context.view_layer.update(); d = {b["n"]: np.array(b["b"]) - np.array(b["a"]) for b in BONES}; back = lambda g: Vector((-g[0], g[2], g[1])).normalized()
    def turn(b, q): M_ = b.matrix.copy(); t = M_.to_translation(); b.matrix = Matrix.Translation(t) @ q.to_matrix().to_4x4() @ Matrix.Translation(-t) @ M_; up()
    for s, k in (("r", "L"), ("l", "R")):
        for a, c, n in (("upperarm", "lowerarm", "arm"), ("lowerarm", "hand", "fore"), ("thigh", "calf", "thigh"), ("calf", "foot", "shin")):
            b = P[f"{a}_{s}"]; v = (P[f"{c}_{s}"].head - b.head).normalized(); turn(b, v.rotation_difference(back(d[n + k])))
        h = P[f"hand_{s}"]; v = (P[f"middle_01_{s}"].head - h.head).normalized(); turn(h, v.rotation_difference(back(d["hand" + k])))
        w = (P[f"index_01_{s}"].head - P[f"pinky_01_{s}"].head).normalized(); f = (P[f"middle_01_{s}"].head - h.head).normalized(); pn = f.cross(w); inw = Vector((1 if s == "r" else -1, 0, 0)); 
        for fn, base in (("index", 14), ("middle", 20), ("ring", 26), ("pinky", 30)):
            for j in (1, 2, 3):
                b = P[f"{fn}_0{j}_{s}"]; ax = f.cross(inw).normalized(); from_ = math.radians(base * (1.2 if j == 2 else 1)); from mathutils import Quaternion; turn(b, Quaternion(ax, from_))
def make(J):
    """Денені, киімін, сүйегін Blender ішінде құрып, ойынның бастапқы қалпына қояды"""
    bpy.ops.wm.read_factory_settings(use_empty=True); addon_utils.enable("bl_ext.user_default.mpfb", default_set=True)
    m = TS.get_default_macro_info_dict(); m.update(J["m"]); b = HS.create_human(macro_detail_dict=m); b.name = "body"
    for k, v in J["t"].items():
        f = glob.glob(f"{EXT}/user_default/mpfb/data/targets/*/{k}.target.gz") or glob.glob(f"{EXT}/user_default/mpfb/data/targets/expression/units/caucasian/{k}.target.gz"); assert f, k; TS.load_target(b, f[0], weight=1, name=k); kb = [x for x in b.data.shape_keys.key_blocks if x.name.endswith(k)][-1]; kb.slider_max = 2; kb.value = v
    r = HS.add_builtin_rig(b, "game_engine"); O = {"skin": b}; add = lambda f, t="Clothes": HS.add_mhclo_asset(D + f, b, asset_type=t, subdiv_levels=0, material_type="NONE")
    O["eye"] = add("eyes/high-poly/high-poly.mhclo", "Eyes"); O["brow"] = add(f"eyebrows/{J['brow']}/{J['brow']}.mhclo", "Eyebrows"); la = J.get("lash", "eyelashes02"); O["lash"] = add(f"eyelashes/{la}/{la}.mhclo", "Eyelashes")
    if J.get("talk"): O["teeth"] = add("teeth/teeth_base/teeth_base.mhclo", "Teeth"); O["tongue"] = add("tongue/tongue01/tongue01.mhclo", "Tongue")
    for k, q in J["wear"].items(): O[k] = add(q[0], "Hair" if k == "hair" else "Clothes")
    if J["m"]["gender"] > .5: O.pop("lash")          # еркектерде қою кірпік бояу сияқты көрінеді
    if "robe" in O: skirt(O["robe"], r)
    pose(r); return r, O
# Беттің қалыптары: көзін жұму, сөйлегенде ашылған ауыз, күлкі, мұң, қабақ түю (кері жүрсе таңдану), ернін дөңгелету (о, ө, ұ, ү)
FACE = dict(shut={"eye-left-closure": 1., "eye-right-closure": 1.}, jaw={"mouth-open": .75}, smile={"mouth-corner-puller": 1., "eye-left-slit": .3, "eye-right-slit": .3},
            sad={"eyebrows-left-inner-up": 1.2, "eyebrows-right-inner-up": 1.2, "mouth-depression": .7}, brow={"eyebrows-left-down": 1., "eyebrows-right-down": 1.}, purse={"mouth-pursing": 1.})
SOFT = ("skin", "brow", "lash", "beard", "teeth", "tongue")
def morphs(J):
    """Әр қалып үшін бетті қайта құрып, нүктелерін алады; бастапқыдан айырмасын take() жазады. Ойында оларды face.gdshaderinc араластырады"""
    K = {**J, "wear": {k: q for k, q in J["wear"].items() if k != "hair"}}; o = {}          # киімі де керек: кейбірі астындағы теріні алып тастайды, нүктелер саны бірдей болсын
    for n, t in FACE.items():
        r, O = make({**K, "t": {**J["t"], **t}}); dg = bpy.context.evaluated_depsgraph_get(); o[n] = {}
        for k in SOFT:
            if k in O: e = O[k].evaluated_get(dg); me = e.to_mesh(); c = np.empty(len(me.vertices) * 3, "f4"); me.vertices.foreach_get("co", c); w = np.array(e.matrix_world); o[n][k] = G(c.reshape(-1, 3) @ w[:3, :3].T + w[:3, 3])
    return o
def cavity(p, tri, jaw):
    """Ауыздың іші: алдынан ерін жауып тұрған нүктелер. 1 сыртта, терең болса күңгірт (COLOR.a)"""
    a = np.ones(len(p), "f4"); f = np.flatnonzero((np.abs(p[:, 0]) < .012) & (jaw[:, 1] < -.004)); zf = p[f, 2].min(); low = f[p[f, 2] < zf + .022]; ym = p[low, 1].max()          # ерні түйісетін жер
    c = np.flatnonzero((np.abs(p[:, 0]) < .042) & (np.abs(p[:, 1] - ym) < .034) & (p[:, 2] > zf + .004) & (p[:, 2] < zf + .09)); T = p[tri]; T = T[(np.abs(T[:, :, 0]).min(1) < .06) & (np.abs(T[:, :, 1] - ym).min(1) < .05) & (T[:, :, 2].min(1) < zf + .09)]
    A, B, C = T[:, 0], T[:, 1], T[:, 2]; d = (B[:, 0] - A[:, 0]) * (C[:, 1] - A[:, 1]) - (C[:, 0] - A[:, 0]) * (B[:, 1] - A[:, 1]); ok = np.abs(d) > 1e-12; A, B, C, d = A[ok], B[ok], C[ok], d[ok]
    for v in c:          # нүктеден алдыға (-Z) сәуле: бет жолықса, нүкте соның артында
        x, y, z = p[v]; u = ((x - A[:, 0]) * (C[:, 1] - A[:, 1]) - (C[:, 0] - A[:, 0]) * (y - A[:, 1])) / d; w = ((B[:, 0] - A[:, 0]) * (y - A[:, 1]) - (x - A[:, 0]) * (B[:, 1] - A[:, 1])) / d; hit = (u > 1e-4) & (w > 1e-4) & (u + w < 1 - 1e-4)
        if hit.any():
            zz = (A[:, 2] + u * (B[:, 2] - A[:, 2]) + w * (C[:, 2] - A[:, 2]))[hit]; dep = z - zz.min()
            if dep > .003: a[v] = max(.06, 1 - (dep - .003) / .012)
    return a
def skirt(o, r):
    """Ұзын көйлектің етегі екі шалбар болып бөлінбесін: екі санның арасы біртіндеп ауысады, тізеден төмен балтырға ілеседі"""
    W_ = r.matrix_world; at = lambda n: np.array(W_ @ r.data.bones[n].head_local); hip, kn = at("thigh_l"), at("calf_l"); half = abs(hip[0]) * 1.5; vg = {g.name: g for g in o.vertex_groups}; nm = {g.index: g.name for g in o.vertex_groups}; arm = ("arm", "hand", "clav", "index", "thumb", "middle", "ring", "pinky")
    for n in ("pelvis", "thigh_l", "thigh_r", "calf_l", "calf_r"): vg[n] = vg.get(n) or o.vertex_groups.new(name=n)
    side = np.sign(hip[0]); ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
    for v in o.data.vertices:
        c = np.array(o.matrix_world @ v.co); k = float(ss(hip[2] + .07, hip[2] - .10, c[2])); old = {nm[g.group]: g.weight for g in v.groups}
        if k <= 0 or sum(w for n, w in old.items() if n.startswith(arm)) > .3: continue
        l = float(ss(-half, half, c[0] * side)); down = float(ss(kn[2] + .10, kn[2] - .30, c[2])) * .72; pel = float(ss(hip[2] - .40, hip[2] + .05, c[2])) * .55 + .12; new = dict(pelvis=pel, thigh_l=(1 - pel) * l * (1 - down), thigh_r=(1 - pel) * (1 - l) * (1 - down), calf_l=(1 - pel) * l * down, calf_r=(1 - pel) * (1 - l) * down)
        for n in set(old) | set(new): vg[n].add([v.index], old.get(n, 0) * (1 - k) + new.get(n, 0) * k, "REPLACE")
def lean(o, dg, n, keep=None):
    """Киімді, шашты n үшбұрышқа дейін жеңілдетеді; суреттің жатысы мен сүйегі сақталады. keep(p, w): тек осы нүктелер қалады"""
    import bmesh; m = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg); q = bpy.data.objects.new("lean", m); q.matrix_world = o.matrix_world.copy(); bpy.context.scene.collection.objects.link(q)
    if not len(q.vertex_groups): [q.vertex_groups.new(name=g.name) for g in o.vertex_groups]
    if keep: b = bmesh.new(); b.from_mesh(m); b.verts.ensure_lookup_table(); ok = keep(m, q); bmesh.ops.delete(b, geom=[v for v in b.verts if not ok[v.index]], context="VERTS"); b.to_mesh(m); b.free()
    # әр бөлегі (көйлегі, белбеуі, бұрымы) бөлек жеңілдейді: әйтпесе ұсақ белбеу бүкіл көйлектің үлесін жеп қояды
    b = bmesh.new(); b.from_mesh(m); b.verts.ensure_lookup_table(); lab = -np.ones(len(b.verts), "i8"); k = 0
    for v in b.verts:
        if lab[v.index] >= 0: continue
        st = [v]; lab[v.index] = k
        while st:
            for e in st.pop().link_edges:
                for z in e.verts:
                    if lab[z.index] < 0: lab[z.index] = k; st.append(z)
        k += 1
    ar = np.zeros(k); [ar.__setitem__(lab[f.verts[0].index], ar[lab[f.verts[0].index]] + f.calc_area()) for f in b.faces]; b.free(); big = np.argsort(-ar)[:10]; big = big[ar[big] > ar.sum() * .012]; kin = [np.isin(lab, [i]) for i in big]; rest = ~np.isin(lab, big); ra = ar.sum() - ar[big].sum()
    sh = [ar[i] ** .75 for i in big] + ([ra ** .75] if rest.any() and ra > ar.sum() * .03 else []); kin += [rest] if len(sh) > len(big) else []; F = bmesh.new()
    for mask, w in zip(kin, sh):
        b = bmesh.new(); b.from_mesh(m); b.verts.ensure_lookup_table(); bmesh.ops.delete(b, geom=[v for v in b.verts if not mask[v.index]], context="VERTS"); c = bpy.data.meshes.new("part"); b.to_mesh(c); b.free(); x = bpy.data.objects.new("part", c); x.matrix_world = o.matrix_world.copy(); bpy.context.scene.collection.objects.link(x); [x.vertex_groups.new(name=g.name) for g in o.vertex_groups]
        c.calc_loop_triangles(); d = x.modifiers.new("d", "DECIMATE"); d.ratio = min(1., n * w / sum(sh) / max(len(c.loop_triangles), 1)); d.use_collapse_triangulate = True; bpy.context.view_layer.update(); g2 = bpy.context.evaluated_depsgraph_get(); F.from_mesh(bpy.data.meshes.new_from_object(x.evaluated_get(g2), preserve_all_data_layers=True, depsgraph=g2)); bpy.data.objects.remove(x)
    F.to_mesh(m); F.free(); m.update(); bpy.context.view_layer.update(); return q, bpy.context.evaluated_depsgraph_get()
def take(r, O, goal=None, bare=(.155, .115), face={}):
    """Модельді сандарға айналдырады. goal: {зат: үшбұрыш саны} берілсе, соған дейін жеңілдетеді, ал терісі бет (head) пен қолға (arms) бөлінеді. bare: мойыннан төмен қанша тері көрінеді (ені, биіктігі). face: morphs() берген қалыптар"""
    dg = bpy.context.evaluated_depsgraph_get(); W_ = r.matrix_world; J_ = lambda n, t=0: G(np.array(W_ @ (r.pose.bones[n].tail if t else r.pose.bones[n].head)))
    feet = 1e9; S = []; neck = J_("neck_01"); bn = {x.name for x in r.data.bones}
    def mass(m, q): g = {v.index: v.name for v in q.vertex_groups}; w = np.zeros((len(m.vertices), len(NAMES)), "f4"); [w.__setitem__((v.index, NI[ours(g[x.group])]), w[v.index, NI[ours(g[x.group])]] + x.weight) for v in m.vertices for x in v.groups if g.get(x.group) in bn]; return w
    def part(head):
        def f(m, q): w = mass(m, q); p = G(np.array([q.matrix_world @ v.co for v in m.vertices], "f4")); return (p[:, 1] > neck[1] - bare[1]) & (np.abs(p[:, 0]) < np.where(p[:, 1] > neck[1] + .02, .155, bare[0])) & (w[:, NI["armL"]] + w[:, NI["armR"]] < .3) if head else w[:, [NI["handL"], NI["handR"]]].sum(1) > .04
        return f
    knee = J_("calf_l")[1] - .04; shin = lambda m, q: G(np.array([q.matrix_world @ v.co for v in m.vertices], "f4"))[:, 1] < knee          # ұзын көйлектің астында шалбардың тізеден төмені ғана керек
    ks = 1.          # MakeHuman қалыптары бас үлкендігіне қарамайды: баланың жағы иегінен асып ашылмасын
    if face: e = O["eye"].evaluated_get(dg); me = e.to_mesh(); ks = float(np.clip(np.mean([abs((e.matrix_world @ v.co)[0]) for v in me.vertices]) * 2 / .058, .55, 1)); e.to_mesh_clear()
    items = list(O.items()) if goal is None else [(k, O["skin" if k in ("head", "arms") else k]) for k in goal if goal[k] and (k in ("head", "arms") or k in O)]
    for k, o in items:
        if goal is None: e = o.evaluated_get(dg)
        else: o, dg_ = lean(o, dg, goal[k], part(k == "head") if k in ("head", "arms") else shin if k == "pants" and "robe" in O else None); e = o.evaluated_get(dg_)
        me = e.to_mesh(); me.calc_loop_triangles(); nv = len(me.vertices); mw = np.array(e.matrix_world); co = np.empty(nv * 3, "f4"); me.vertices.foreach_get("co", co); p = G(co.reshape(-1, 3) @ mw[:3, :3].T + mw[:3, 3])
        if k == "pants" and "robe" in O:          # көйлектің астынан шығып тұрмас үшін балақ балтырға жабысады
            for x in "lr": a, b = J_(f"calf_{x}"), J_(f"foot_{x}"); c = a + (b - a) * np.clip((p[:, 1:2] - a[1]) / (b[1] - a[1]), 0, 1); p = np.where(p[:, :1] * a[0] > 0, c + (p - c) * [.56, 1, .56], p).astype("f4")
        no = np.empty(nv * 3, "f4"); me.vertices.foreach_get("normal", no); n = G(no.reshape(-1, 3) @ mw[:3, :3].T); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        w = np.zeros((nv, len(NAMES)), "f4"); g = {v.index: v.name for v in o.vertex_groups}
        for v in me.vertices:
            for q in v.groups:
                if g.get(q.group) in bn: w[v.index, NI[ours(g[q.group])]] += q.weight
        t = np.empty(len(me.loop_triangles) * 3, "i4"); me.loop_triangles.foreach_get("vertices", t); L = np.empty(len(t), "i4"); me.loop_triangles.foreach_get("loops", L); uv = np.empty(len(me.loops) * 2, "f4"); me.uv_layers.active.data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)[L]
        if k == "skin":                                                                       # киім астындағы тері керек емес
            hand = w[:, [NI["handL"], NI["handR"]]].sum(1) > .3; top = (p[:, 1] > neck[1] - .115) & (np.abs(p[:, 0]) < .155) & (w[:, NI["armL"]] + w[:, NI["armR"]] < .3); arm = w[:, [NI["foreL"], NI["foreR"]]].sum(1) > .6; ok = hand | top | arm; q = ok[t.reshape(-1, 3)].all(1).repeat(3); t, uv = t[q], uv[q]
        if k == "pants" and "robe" in O and goal is None: q = (p[t.reshape(-1, 3)][:, :, 1].max(1) < knee).repeat(3); t, uv = t[q], uv[q]
        if k == "teeth":          # азу тістер көрінбейді; жоғарғы мен төменгі қызыл иекті жалғап тұрған үшбұрыш ауыз ашылғанда баған болып созылады
            T3 = t.reshape(-1, 3); q = p[T3][:, :, 2].max(1) < p[:, 2].min() + .022
            if face: dj = (face["jaw"][k] - p)[:, 1][T3]; q &= (dj.max(1) - dj.min(1) < .0045) & ((dj.min(1) > -.003) | (p[T3][:, :, 2].max(1) < p[:, 2].min() + .013))
            q = q.repeat(3); t, uv = t[q], uv[q]
        if k == "eye": q = ~((uv[:, 0] > .85) & (uv[:, 1] < .15)).reshape(-1, 3).all(1).repeat(3); t, uv = t[q], uv[q]          # көздің мөлдір қабығы: суретте қара дақ
        if k not in ("skin", "head", "arms", "teeth", "tongue"): feet = min(feet, p[:, 1].min())
        key = np.concatenate([t[:, None].astype("f8"), np.round(uv * 8192)], 1); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); vi = t[first]; w = w[vi]; w[w.sum(1) < 1e-5, NI["hips"]] = 1; od = np.argsort(-w, 1)[:, :4]; ww = np.take_along_axis(w, od, 1); ww /= ww.sum(1, keepdims=True)
        lid = M_ = None
        if face and k in face["shut"]:
            assert len(face["shut"][k]) == nv, k
            D = {m: (face[m][k] - p) * (1. if m == "shut" else ks) for m in face}; D["jaw"] = D["jaw"] * (ks if k in ("teeth", "tongue") else 1.); ao = cavity(p, t.reshape(-1, 3), D["jaw"]) if k == "skin" else 1 - .88 * np.clip((p[:, 2] - p[:, 2].min()) / (.017 if k == "teeth" else .030), 0, 1) if k in ("teeth", "tongue") else np.ones(nv)
            if k == "teeth":          # әр тіс тұтас қозғалады: астыңғысы жақпен бірге түседі, үстіңгісі орнында
                from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components as CC; T3 = t.reshape(-1, 3); lb = CC(coo_matrix((np.ones(len(T3) * 2), (np.r_[T3[:, 0], T3[:, 1]], np.r_[T3[:, 1], T3[:, 2]])), (nv, nv)), directed=False)[1]
                for i in range(lb.max() + 1):
                    if 3 < (lb == i).sum() < 200: D["jaw"][lb == i] = np.median(D["jaw"][lb == i], 0)
                low = D["jaw"][:, 1:2] < -.003; drop = D["jaw"][low[:, 0]].mean(0); ao = ao * np.where(low[:, 0], .6, 1); p = p + np.where(low, [0, -.0062 * ks, .0010], [0, -.0044 * ks, 0]).astype("f4")          # сөйлегенде үстіңгі тістің ұшы ғана көрінеді, астыңғысы ерінмен тең
            if k == "tongue": p = p + np.array([0, -.0065 * ks, .012 * ks], "f4"); D["jaw"] = np.tile(drop * .96, (nv, 1))          # тіл төменгі жақпен бірге түседі
            lid = np.concatenate([D["shut"][vi] / .04 + .5, ao[vi][:, None]], 1); M_ = np.concatenate([D["jaw"], D["purse"][:, :1], D["smile"], D["purse"][:, 1:2], D["sad"], D["purse"][:, 2:], D["brow"], np.zeros((nv, 1))], 1)[vi]
        S.append([k, p[vi], n[vi], np.stack([uv[first][:, 0], 1 - uv[first][:, 1]], 1), lid, inv.reshape(-1, 3)[:, ::-1] * 1, od, ww, None, M_]); e.to_mesh_clear()
    # үшбұрыштың айналу бағыты: нормальмен сәйкес (Godot сағат тілімен)
    for q in S: f = np.cross(q[1][q[5][:, 1]] - q[1][q[5][:, 0]], q[1][q[5][:, 2]] - q[1][q[5][:, 0]]); q[5] = q[5][:, ::-1] if (f * q[2][q[5][:, 0]]).sum(1).mean() > 0 else q[5]; q[1] = q[1] - np.array([0, feet, 0])
    P = dict(hips=("pelvis", "spine_01"), spine=("spine_01", "spine_02"), chest=("spine_02", "neck_01"), neck=("neck_01", "head"))
    for s, k in (("r", "L"), ("l", "R")): P |= {f"arm{k}": (f"upperarm_{s}", f"lowerarm_{s}"), f"fore{k}": (f"lowerarm_{s}", f"hand_{s}"), f"hand{k}": (f"hand_{s}", f"middle_02_{s}"), f"thigh{k}": (f"thigh_{s}", f"calf_{s}"), f"shin{k}": (f"calf_{s}", f"foot_{s}"), f"foot{k}": (f"foot_{s}", f"ball_{s}")}
    y = np.array([0, feet, 0]); bones = [dict(n=x["n"], p=x["p"], a=(J_(P[x["n"]][0] if x["n"] in P else "head") - y).round(4).tolist(), b=(J_(P[x["n"]][1]) - y if x["n"] in P else J_("head", 1) - y).round(4).tolist()) for x in BONES]
    return S, bones, feet
# Гүлімайдың шашы. ALTYN (иесі, 2027-01-02): жайылған, толқынды, түгел алтын (Tripo-да өзі жасаған рыцарь қыздың реңкі; shash.tolqyn). Бұрынғысы (көк, желкеде байланған) керек болса: KOK=1 python3 tools/world/people.py qyrau
if os.environ.get("KOK") != "1":
    WHO["qyrau"]["ends"] = [(0, (.27, .125, .036)), (.2, (.47, .240, .072)), (.5, (.70, .385, .135)), (.8, (.84, .475, .215)), (1, (.90, .455, .260))]; WHO["qyrau"]["brow_c"] = (.085, .044, .020); WHO["qyrau"]["wear"]["hair"] = (WHO["qyrau"]["wear"]["hair"][0], (.42, .42, .42), .5, 0)
def scar(S, top=(.0345, 1.6410), end=(.0425, 1.6195), wd=.0019):
    """Қасты кесіп өткен ескі тыртық: терінің үстіне жатқан жіңішке жолақ, беттің қимылымен бірге қозғалады. Керек болмаса: WHO["qyrau"]["scar"] = False"""
    kr = lambda a, b: a[..., 0] * b[..., 1] - a[..., 1] * b[..., 0]; q = next(q for q in S if q[0] == "skin"); p, T = q[1].astype("f8"), q[5]; c = p[T]; k = (np.linalg.norm(c.mean(1)[:, :2] - np.mean([top, end], 0), axis=1) < .03) & (c[:, :, 2].mean(1) < p[:, 2].min() + .09); T, c = T[k], c[k]
    t = np.linspace(0, 1, 15); A_, B_ = np.array(top), np.array(end); d = (B_ - A_) / np.linalg.norm(B_ - A_); s_ = np.array([-d[1], d[0]]); mid = A_ + (B_ - A_) * t[:, None] + s_ * (.0016 * np.sin(t * np.pi) + .0004 * np.sin(t * 19))[:, None]; w = wd * (.25 + .75 * np.sin(np.pi * t) ** .6) * (1 + .25 * np.sin(t * 23)); xy = (mid[:, None] + s_ * (w[:, None] * np.array([-.5, 0, .5]))[..., None]).reshape(-1, 2)
    a, b, e = c[:, 0, :2], c[:, 1, :2], c[:, 2, :2]; ar = kr(b - a, e - a); out = []
    for m in xy:
        u = np.stack([kr(b - m, e - m), kr(e - m, a - m), kr(a - m, b - m)], 1) / np.where(np.abs(ar) < 1e-12, 1e-12, ar)[:, None]; h = np.where(u.min(1) > -1e-6)[0]; i = h[np.argmin((u[h] * c[h][:, :, 2]).sum(1))]; out.append((T[i], u[i]))
    I, U_ = np.stack([o[0] for o in out]), np.stack([o[1] for o in out]); mix = lambda v: (v[I] * U_[..., None]).sum(1); n = sew.UN(mix(q[2].astype("f8"))); lift = np.tile([.0002, .0011, .0002], len(t)); side = np.tile([-1., 0, 1.], len(t))[:, None] * np.array([s_[0], s_[1], 0.]); near = I[np.arange(len(I)), U_.argmax(1)]
    V = mix(p) + n * lift[:, None]; F = sew.grid(3, len(t)); N = sew.UN(n + side * .55); return [["scar", V, N, mix(q[3]), mix(q[4]), sew.wind(V, N, F), q[6][near], q[7][near], None, mix(q[9])]]
WHO["narin"]["ends"] = [(0, (.135, .125, .100)), (.25, (.24, .23, .19)), (.6, (.44, .44, .375)), (1, (.62, .63, .55))]; WHO["narin"]["brow_c"] = (.13, .12, .10); WHO["narin"]["cape"].pop("fur", None)          # күміс шаш: мың жыл өмір сүрген
WHO["elf"]["ends"] = [(0, (.055, .024, .012)), (.4, (.13, .058, .024)), (1, (.30, .145, .060))]; WHO["elf"]["brow_c"] = (.07, .035, .02)
WHO["qart0"]["brow_c"] = WHO["qart1"]["brow_c"] = (.20, .20, .18)
for q in ("qart0", "qart1"): WHO[q]["ends"] = [(0, (.34, .34, .31)), (.5, (.50, .50, .46)), (1, (.66, .66, .61))]
WHO["qyrau"]["scar"] = True          # қасындағы ескі тыртық: Claude-тың ұсынысы, иесі растаған жоқ
def build(pk, who, J):
    J = {**J, "talk": True}; import hashlib, pickle; qor = os.environ.get("ADAM_QOR"); f = pathlib.Path(qor or "/tmp") / (hashlib.md5(repr([J["m"], J["t"], J["skin"], J["eye"], J["brow"], *([J["lash"]] if "lash" in J else []), {k: q[0] for k, q in J["wear"].items()}]).encode()).hexdigest() + ".pkl")          # ADAM_QOR: денесі өзгермесе, дайынын алады (шапан, сауыт, түс сынағанда)
    if qor and f.exists(): S, bones, feet = pickle.loads(f.read_bytes())
    else:
        face = morphs(J); r, O = make(J); S, bones, feet = take(r, O, face=face)
        if qor: f.parent.mkdir(exist_ok=True); f.write_bytes(pickle.dumps((S, bones, feet)))
    mats = {}; sk = diffuse(f"skins/{J['skin']}/{J['skin']}.mhmat")
    mats["skin"] = dict(t=tex(sk, f"skin_{who}" if J.get("skin_c") else f"skin_{J['skin']}", J.get("skin_c"), 1024 if J.get("skin_c") else 2048, gam=1.5, bump=1.3), k="skin", r=.52, n=1, **({"c": TAN[who]} if who in TAN else {})); mats["eye"] = dict(t=tex(diffuse(f"eyes/materials/{J['eye']}.mhmat"), f"eye_{J['eye']}", None, 512), k="eye", r=.08)
    mats["brow"] = dict(t=tex(diffuse(f"eyebrows/{J['brow']}/{J['brow']}.mhclo"), f"{who}_brow", J["brow_c"], 256, True, .4), k="hair", r=.8); la = J.get("lash", "eyelashes02"); mats["lash"] = dict(t=tex(diffuse(f"eyelashes/{la}/{la}.mhclo"), "lash" if la == "eyelashes02" else "lash" + la[-1], (.02, .015, .012), 256, True, .3), k="hair", r=.8)
    mats["teeth"] = dict(t=tex(D + "teeth/teeth_base/teeth.png", "teeth", None, 512), k="mouth", r=.30, c=[.44, .41, .36]); mats["tongue"] = dict(t=tex(D + "tongue/tongue01/tongue01_diffuse.png", "tongue", None, 256), k="mouth", r=.35, c=[.50, .36, .34])
    if "paint" in J:          # бетінің бояуы мен көзі өз суретінде: bet.py
        q = next(q for q in S if q[0] == "skin"); e_ = next(q for q in S if q[0] == "eye")[1]; e_ = e_[e_[:, 0] > 0].mean(0); bet.skin(sk, OUT / f"skin_{who}.webp", q[1], q[3], e_, e_[1] - J["paint"]["lip"], **{k: v for k, v in J["paint"].items() if k != "lip"}); mats["skin"] |= dict(t=f"skin_{who}", nf=mats["skin"]["t"] + "_n"); bet.iris(diffuse(f"eyes/materials/{J['eye']}.mhmat"), OUT / f"eye_{who}.webp", **J.get("iris", {})); mats["eye"] |= dict(t=f"eye_{who}", v=1.)
    for k, q in J["wear"].items():
        fur = k in ("hair", "beard"); mats[k] = dict(t=tex(diffuse(q[0]), f"{who}_{k}", q[1], 1024, fur, .45 if fur else .6, 0 if fur else q[3]), k="hair" if fur else "cloth", r=q[2], **({"g": 1} if fur and J.get("shine") else {} if fur else {"n": 1}))
    if J.get("plate") == "er":          # Ереннің қара сауыты: sauyt_er.py
        BB = {x["n"]: x for x in bones}; sauyt_er.cinch(S, BB, NI); pl = sauyt_er.armour(S, BB, NI); sauyt_er.under(S, BB, NI); sauyt.join(pl, [sauyt.gloves(S, NI)]); S += pl; sauyt_er.pictures(OUT); mats |= sauyt_er.MATS
    elif J.get("plate"):          # сауыт пен шаш: sauyt.py
        BB = {x["n"]: x for x in bones}; sauyt.cinch(S, BB, NI); pl = sauyt.armour(S, BB, NI); sauyt.under(S, BB, NI); hr, (c, tg, X_, Z_, R_, tt, _) = shash.hair(S, BB, NI, [q for q in pl if q[0] in ("steel", "collar", "qara")], loose="ends" in J, wavy="ends" in J); col = J["wear"]["hair"][1]; sm = sauyt.Smith(NI); th = np.linspace(0, 2 * np.pi, 13)[:-1, None]
        for m, z, f_, w_ in () if "ends" in J else ([("glove", x, 1.16, .0034) for x in np.linspace(.008, .036, 6)] + [("brass", x, 1.24, .0021) for x in (.002, .042)]):          # құйрықты байлаған былғары мен екі жез сақина
            j = np.interp(z, np.r_[0, np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))], np.arange(len(c))); ip = lambda q: np.array([np.interp(j, np.arange(len(c)), q[:, i]) for i in range(3)]); d_ = ip(X_) * np.cos(th) + ip(Z_) * np.sin(th); sm.cord(m, ip(c) + d_ * .0125 * f_, d_, w_, lambda q: dict(head=np.ones(len(q))), True)
        sauyt.join(pl, [sauyt.gloves(S, NI)] + sm.out()); S += pl + hr; i = next(i for i, q in enumerate(S) if q[0] == "skin"); q = list(S[i]); hp = np.concatenate([h[1] for h in hr]); cc = np.array(q[4]); cc[:, 3] *= .55 + .45 * sew.SM(.002, .030, cKDTree(hp).query(q[1])[0]); q[4] = cc; S[i] = type(S[i])(q)          # шаштың бетке түсетін көлеңкесі: маңдай мен самай тегіс ақ болып қалмайды
        sauyt.pictures(OUT); mats |= sauyt.MATS; mats.pop("hair", None)
        (shash.strokes(OUT / f"{who}_lock.webp", J["ends"]) if "ends" in J else shash.picture(OUT / f"{who}_lock.webp", col)); mats["lock"] = dict(t=f"{who}_lock", k="hair", r=.45, g=2 if "ends" in J else 1); mats["tail"] = dict(t=f"{who}_lock", k="hair", r=.45, g=2 if "ends" in J else 1, sway=round(float(c[0][1]), 3)); sew.strands(OUT / f"{who}_cap.webp", J["ends"][0][1] if "ends" in J else col, (512, 256), seed=4, tuft=False); mats["cap"] = dict(t=f"{who}_cap", k="hair", r=.6)
    if J.get("cape"):          # шапан, жүн жаға, ұзын бұрым: sew.py
        sk_ = [q for q in S if q[0] in ("skin", "tunic", "pants", "robe", "boots", "steel", "lacquer", "qara")]; bp, bn = np.concatenate([q[1] for q in sk_]), np.concatenate([q[2] for q in sk_]); c_ = J["cape"]; BB = {x["n"]: x for x in bones}; q, (P_, P0_) = sew.cape(bp, bn, BB, NI, **c_.get("cut", {})); S.append(q)
        if "fur" in c_: S.append(sew.fur(P_, NI, l=c_.get("long", .085))); sew.strands(OUT / f"{who}_fur.webp", c_["fur"], seed=len(who)); mats["fur"] = dict(t=f"{who}_fur", k="hair", r=.9)
        if "braid" in c_:
            hp = [q for q in S if q[0] == "hair"][0][1]; hb = hp[hp[:, 2] > np.percentile(hp[:, 2], 60)]; y0 = hb[:, 1].min() + .05; z0 = hp[np.abs(hp[:, 1] - y0) < .02][:, 2].max() - .02; mid = P0_[:, P0_.shape[1] // 2]; mid = mid[np.argsort(mid[:, 1])]; ys = np.linspace(y0, c_["braid"], 14); zc = np.interp(ys, mid[:, 1], mid[:, 2]) + .062 + .045 * sew.SM(1.18, 1.34, ys); z = np.maximum(zc, z0 + (ys - y0) * -.12); z[0] = z0; z[1] = max(z0, z[1] - .02)
            S += sew.braid(np.stack([ys * 0, ys, z], 1), NI, r0=.029, r1=.017, amp=.026, pitch=.135); col = J["wear"]["hair"][1]; sew.strands(OUT / f"{who}_braid.webp", col, (512, 256), seed=4, tuft=False); sew.strands(OUT / f"{who}_tuft.webp", col, (512, 256), n=110, seed=6); mats["braid"] = dict(t=f"{who}_braid", k="hair", r=.5); mats["tuft"] = dict(t=f"{who}_tuft", k="hair", r=.6); mats["tie"] = dict(t=f"{who}_braid", k="hair", r=.6, c=[.42, .26, .16])
    if "ends" in J and not J.get("plate"):          # элфтердің ұзын шашы: Гүлімайдікіндей жеке тұтамдардан, шапанның үстіне түседі
        BB = {x["n"]: x for x in bones}; hr, (c, *_) = shash.hair(S, BB, NI, [q for q in S if q[0] in ("robe", "tunic", "cape")], loose=True, seed=20 + len(who)); cp = next((q[1] for q in S if q[0] == "cape"), None); ey = float(next(q for q in S if q[0] == "eye")[1][:, 1].mean()); hr = shash.elfears(hr, next(q for q in S if q[0] == "skin")[1].astype("f8"), ey, cp); S += hr; i = next(i for i, q in enumerate(S) if q[0] == "skin"); q = list(S[i]); hp = np.concatenate([h[1] for h in hr]); cc = np.array(q[4]); sh = .55 + .45 * sew.SM(.002, .030, cKDTree(hp).query(q[1])[0]); cc[:, 3] *= np.where((np.abs(q[1][:, 0]) > .066) & (q[1][:, 1] > ey - .08), np.maximum(sh, .93), sh); q[4] = cc; S[i] = type(S[i])(q); mats.pop("hair", None)          # құлағы қараймасын
        shash.picture(OUT / f"{who}_lock.webp", (.42, .42, .42), ends=J["ends"]); mats["lock"] = dict(t=f"{who}_lock", k="hair", r=.45, g=1); mats["tail"] = dict(t=f"{who}_lock", k="hair", r=.45, g=1, sway=round(float(c[0][1]), 3)); sew.strands(OUT / f"{who}_cap.webp", J["ends"][0][1], (512, 256), seed=4, tuft=False); mats["cap"] = dict(t=f"{who}_cap", k="hair", r=.6)
    if "hair" not in mats: (OUT / f"{who}_hair.webp").unlink(missing_ok=True)          # дайын шаштың суреті енді керек емес: ойын файлын бекерге үлкейтпесін
    if J.get("scar"): S += scar(S); mats["scar"] = dict(mats["skin"], r=.40, c=[1.02, .88, .86])
    pk.add(who, S, bones=bones, mats=mats, cloak=sauyt.CLOAK if J.get('plate') is True else {k: v for k, v in J.get('cape', {}).items() if k in ('tone', 'lining', 'trim')}, h=round(float(max(q[1][:, 1].max() for q in S)), 3)); hi = max(q[1][:, 1].max() for q in S); say(who, f"бойы {hi:.2f} м", {q[0]: len(q[5]) for q in S}, "үшбұрыш", sum(len(q[5]) for q in S))
def main():
    """Әр адам бөлек процесте (төртеуі қатар), сосын бір жинаққа біріктіріледі: python3 people.py [eren,kid]"""
    def fine(pk): pk.q = lambda a, k: np.round(np.asarray(a, "f8") * k * 32) / (k * 32); return pk          # сурет дәл жатуы үшін ұсағырақ
    if "--part" in sys.argv: w = sys.argv[-1]; pk = fine(Pack(True)); build(pk, w, WHO[w]); pk.save(f"part_{w}"); return
    import subprocess; from concurrent.futures import ThreadPoolExecutor
    only = sys.argv[1].split(",") if len(sys.argv) > 1 else list(WHO); pk = Pack(True)
    if (DATA / "people.json").exists(): pk.keep("people", only)
    with ThreadPoolExecutor(4) as ex: list(ex.map(lambda w: subprocess.run([sys.executable, __file__, "--part", w], check=True), only))
    for w in only:
        pk.keep(f"part_{w}", [])
        for x in ("dat", "json"): (DATA / f"part_{w}.{x}").unlink()
    pk.save("people"); import qol, bir; qol.main(); bir.main(); say("дайын", round((DATA / "people.dat").stat().st_size / 1e6, 1), "МБ", round(sum(f.stat().st_size for f in OUT.glob("*.webp")) / 1e6, 1), "МБ сурет")
if __name__ == "__main__": main()
