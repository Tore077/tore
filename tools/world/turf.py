"""Нағыз шөп, гүл, қырыққұлақ, бұта (Poly Haven фотосканы, CC0): world/data/turf.dat, turf.webp (түсі + мөлдірі), turf_n.webp.
16 қабат: 0-7 өсімдіктің өз суреті (жақыннан көрінетін жеңіл моделі содан алады), 8-15 бір шоқ өсімдіктің бүйірінен түсірілген суреті (алыс шөп, айқасқан тік суреттер).
Модельдер репозиторийде жоқ: SCAN қалтасына https://polyhaven.com сайтынан gltf 2k жүктеледі, мөлдір бөлігі (alpha) png болып бөлек тұрады."""
from common import *
import os, bpy, math
from pathlib import Path
from meshio import Pack
from scan import arrays, light
SRC = Path(os.environ.get("SCAN", "/tmp/dl/ph/mod")); N = 1024
TEX = ["grass_medium_01", "grass_medium_02", "fern_02", "celandine_01", "dandelion_01", "weed_plant_02", "shrub_03", "shrub_02"]
#         аты: [(өсімдік, бөлігі, үшбұрышы, x, z, үлкейту)]
g1, g2 = "grass_medium_01", "grass_medium_02"
NEAR = {"turf0": [(g1, "_tall_a", 290, 0, 0, 1), (g1, "_tiny_a", 79, .09, .05, 1.2), (g1, "_tiny_e", 62, -.08, .06, 1.2)],
        "turf1": [(g1, "_tall_b", 300, 0, 0, 1), (g1, "_tiny_c", 40, .08, -.06, 1.3), (g1, "_tiny_f", 60, -.07, -.05, 1.2)],
        "turf2": [(g1, "_tall_c", 300, .02, 0, 1), (g1, "_small_b", 150, -.06, .05, 1)],
        "turf3": [(g2, "_a", 380, 0, 0, 1.1), (g1, "_tiny_d", 32, .09, .03, 1.2)],
        "fern": [("fern_02", "_a", 520, 0, 0, 1)], "celandine": [("celandine_01", "_a", 360, 0, 0, 1)], "celandine2": [("celandine_01", "_b", 360, 0, 0, 1)],
        "dandelion": [("dandelion_01", "_d", 560, 0, 0, 1)], "weed": [("weed_plant_02", "_c", 420, 0, 0, 1)], "herb": [("shrub_03", "_a", 620, 0, 0, 1)]}
#         аты: ені, биіктігі (м), [(өсімдік, бөліктері, саны, үлкейту аралығы)]
CARD = [("sod", 1.10, .36, [(g1, ["_tall_a", "_tall_b", "_tall_c"], 30, (.75, 1.1)), (g1, ["_mid_a", "_mid_b", "_mid_c"], 12, (.7, 1.1)), (g1, ["_small_a", "_small_b"], 12, (.8, 1.3))]),
        ("sod2", 1.10, .42, [(g2, ["_a", "_b", "_c", "_d"], 15, (.75, 1.2)), (g1, ["_mid_a", "_mid_b"], 10, (.8, 1.1)), (g1, ["_tall_a", "_tall_b"], 12, (.8, 1.15))]),
        ("tall", 1.00, .56, [(g1, ["_tall_a", "_tall_b", "_tall_c"], 30, (1.0, 1.7)), (g2, ["_e", "_c"], 5, (.9, 1.25))]),
        ("bloom", 1.00, .34, [("celandine_01", ["_a", "_b", "_c", "_e"], 8, (.8, 1.25)), ("dandelion_01", ["_c", "_d", "_e"], 4, (.9, 1.5)), ("periwinkle_plant", ["_03", "_04", "_05"], 4, (.6, 1.0)), (g1, ["_tall_a", "_tall_c"], 8, (.6, .95))]),
        ("weeds", 1.00, .42, [("nettle_plant", ["_tall_a", "_tall_b", "_medium_a"], 9, (1.2, 1.9)), ("shrub_03", ["_b", "_c", "_d"], 4, (.7, 1.1)), (g1, ["_mid_a", "_tall_b"], 8, (.7, 1.1))]),
        ("bush", 2.00, 1.80, [("shrub_02", ["_a"], 1, (1, 1)), ("shrub_02", ["_b", "_d"], 2, (.8, .95))]),
        ("heath", 1.10, .62, [("wild_rooibos_bush", ["_a", "_b"], 2, (1, 1.1)), ("wild_rooibos_bush", ["_c", "_d", "_e"], 3, (.8, 1.1))]),
        ("ferns", 1.50, .56, [("fern_02", ["_a", "_b", "_c", "_d"], 6, (.8, 1.2))])]
_got = {}
def tex(a, k):
    f = sorted((SRC / a / "textures").glob(f"*_{k}_*.jpg")); i = cv2.imread(str(f[0])) if f else None; return None if i is None else cv2.resize(i, (N, N), interpolation=cv2.INTER_AREA)
def alpha(a): i = cv2.imread(str(SRC / a / "textures" / f"{a}_alpha.png"), cv2.IMREAD_UNCHANGED); i = i[..., 0] if i.ndim == 3 else i; i = (i / (65535. if i.dtype == np.uint16 else 255.)).astype("f4"); return cv2.resize(i, (N, N), interpolation=cv2.INTER_AREA)
def parts(a):
    if a not in _got:
        old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=str(SRC / a / f"{a}.gltf")); new = [o for o in bpy.data.objects if o not in old]; _got[a] = {}
        for o in new:
            if o.type != "MESH": continue
            M = o.matrix_world.copy(); M.translation = (0, 0, 0); o.parent = None; o.data.transform(M); o.matrix_world.identity(); o.location = (0, 0, 0); k = o.name.replace(a, "").replace("_LOD0", ""); _got[a][k] = o; o.hide_render = True
            v = np.empty(len(o.data.vertices) * 3, "f4"); o.data.vertices.foreach_get("co", v); v = v.reshape(-1, 3); low = v[v[:, 2] < v[:, 2].min() + .02]; c = low.mean(0); v -= (c[0], c[1], 0); o.data.vertices.foreach_set("co", v.ravel()); o.data.update()
        if a == "periwinkle_plant": _mat(a, False)
    return _got[a]
def _mat(a, nrm):
    """Суретке түсіретін материал: жарықсыз, тек түсі не беткейдің бағыты"""
    n = f"{a}|{nrm}"; m = bpy.data.materials.get(n)
    if m: return m
    m = bpy.data.materials.new(n); m.use_nodes = True; T = m.node_tree; T.nodes.clear(); L = T.links.new; o = T.nodes.new("ShaderNodeOutputMaterial"); e = T.nodes.new("ShaderNodeEmission")
    if nrm:
        g = T.nodes.new("ShaderNodeNewGeometry"); v = T.nodes.new("ShaderNodeVectorMath"); v.operation = "MULTIPLY_ADD"; v.inputs[1].default_value = v.inputs[2].default_value = (.5, .5, .5); L(g.outputs["Normal"], v.inputs[0]); L(v.outputs[0], e.inputs[0])
    else:
        i = T.nodes.new("ShaderNodeTexImage"); i.image = bpy.data.images.load(str(sorted((SRC / a / "textures").glob("*_diff_*.jpg"))[0])); L(i.outputs[0], e.inputs[0])
    f = SRC / a / "textures" / f"{a}_alpha.png"
    if f.exists():
        k = T.nodes.new("ShaderNodeTexImage"); k.image = bpy.data.images.load(str(f)); k.image.colorspace_settings.name = "Non-Color"; t = T.nodes.new("ShaderNodeBsdfTransparent"); x = T.nodes.new("ShaderNodeMixShader"); L(k.outputs[0], x.inputs[0]); L(t.outputs[0], x.inputs[1]); L(e.outputs[0], x.inputs[2]); L(x.outputs[0], o.inputs[0])
    else: L(e.outputs[0], o.inputs[0])
    return m
def shoot(w, h, list_, seed):
    R = np.random.default_rng(seed); S = bpy.context.scene; made = []
    for a, ks, cnt, (s0, s1) in list_:
        P = parts(a)
        for j in range(cnt):
            o = P[ks[j % len(ks)]].copy(); S.collection.objects.link(o); o.hide_render = False; s = R.uniform(s0, s1); r = min(max(o.dimensions.x, o.dimensions.y) * s * .5, w * .46); x = 0 if cnt == 1 else ((j + R.uniform(.1, .9)) / cnt - .5) * (w - 2 * r)
            o.location = (x, R.uniform(-.12, .12), -.005); o.rotation_mode = "XYZ"; o.rotation_euler = (0, 0, R.uniform(0, 6.28)); o.scale = (s, s, s); made.append((o, a))
    if "cam" not in bpy.data.objects:
        c = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); S.collection.objects.link(c); S.camera = c; c.data.type = "ORTHO"; S.render.engine = "CYCLES"; S.cycles.samples = 20; S.cycles.use_denoising = False; S.cycles.transparent_max_bounces = 64; S.cycles.max_bounces = 0; S.render.film_transparent = True; S.render.image_settings.file_format = "PNG"; S.render.image_settings.color_mode = "RGBA"; S.view_settings.look = "None"
    c = bpy.data.objects["cam"]; c.location = (0, -6, h / 2); c.rotation_euler = (math.pi / 2, 0, 0); c.data.ortho_scale = max(w, h); S.render.resolution_x = 1400; S.render.resolution_y = int(1400 * h / w); S.render.resolution_percentage = 100; out = []
    for nrm in (False, True):
        S.view_settings.view_transform = "Raw" if nrm else "Standard"
        for o, a in made:
            if a + str(nrm) not in _got: _got[a + str(nrm)] = 1
            for sl in o.material_slots: sl.link = "OBJECT"; sl.material = _mat(a, nrm)
        S.render.filepath = "/tmp/turf_shot.png"; bpy.ops.render.render(write_still=True); i = cv2.imread("/tmp/turf_shot.png", cv2.IMREAD_UNCHANGED).astype("f4") / 255.; out.append(cv2.resize(i, (N, N), interpolation=cv2.INTER_AREA))
    for o, a in made: bpy.data.objects.remove(o)
    c, n = out; al = c[..., 3]; fill = lambda q: _grow(q[..., :3], al); return fill(c)[..., ::-1], al, fill(n)[..., ::-1]
def _grow(c, a):
    """Мөлдір жердің түсін көршісінен алады: әйтпесе жапырақтың шетінде қара жиек шығады"""
    m = (a > .5).astype("f4"); p = c * m[..., None]; o = c.copy(); got = m.copy()
    for k in (3, 7, 17, 41, 101, 257, 701):
        q, w = cv2.GaussianBlur(p, (0, 0), k / 2.), cv2.GaussianBlur(m, (0, 0), k / 2.); new = (got < .5) & (w > .004); o[new] = (q / np.maximum(w, 1e-4)[..., None])[new]; got[new] = 1
    o[got < .5] = p.sum((0, 1)) / max(m.sum(), 1); return o
def main():
    from PIL import Image; bpy.ops.wm.read_factory_settings(use_empty=True); pk = Pack(True, 4096, 8192); A, B, mean = [], [], []
    def put(c, al, nx, ny, ao, ro): lin = np.clip(c, 0, 1) ** 2.2; w = np.maximum(al, 1e-3)[..., None]; mean.append([round(float(x), 4) for x in (lin * w).sum((0, 1)) / w.sum()]); f = lambda q: (np.clip(q, 0, 1) * 255).astype("u1"); A.append(f(np.dstack([c, al]))); B.append(f(np.dstack([nx, ny, ao, ro])))
    for a in TEX: d, n, r = tex(a, "diff")[..., ::-1] / 255., tex(a, "nor_gl")[..., ::-1] / 255., tex(a, "arm")[..., ::-1] / 255.; put(d, alpha(a), n[..., 0], 1 - n[..., 1], r[..., 0], r[..., 1])
    for k, l in NEAR.items():
        V = [[], [], [], [], []]; b = 0
        for a, part, cnt, x, z, s in l:
            p, n, uv, i = arrays(light(parts(a)[part], cnt)); p = p * s + (x, 0, z); V[0].append(p); V[1].append(n); V[2].append(uv); V[3].append(i + b); b += len(p); V[4].append(np.tile([0, 0, TEX.index(a) / 16. + .03125, 1], (len(p), 1)))
        p = np.concatenate(V[0]); c = np.concatenate(V[4]); hi = p[:, 1].max(); c[:, 0] = np.clip(p[:, 1] / hi, 0, 1); i = np.concatenate(V[3]); pk.add(k, [("leaf", p, np.concatenate(V[1]), np.concatenate(V[2]), c, i)], tri=len(i), high=round(float(hi), 3), wide=round(float(np.abs(p[:, [0, 2]]).max()), 3)); say(k, len(i), round(float(hi), 2))
    for j, (k, w, h, l) in enumerate(CARD): c, al, n = shoot(w, h, l, 5 + j); put(c, al, n[..., 0], 1 - n[..., 2], np.ones((N, N)), np.full((N, N), .8)); pk.idx["#" + k] = dict(s=[], layer=8 + j, w=w, h=h, tri=0); say(k, round(float((al > .5).mean()), 2))
    for l in range(16): pk.idx.setdefault("mean", []).append(mean[l])
    pk.save("turf"); g = lambda Q: np.vstack([np.hstack(Q[i:i + 4]) for i in range(0, 16, 4)])
    for n, Q, q in (("turf", A, 90), ("turf_n", B, 86)): (Image.fromarray(g(Q), "RGBA") if n == "turf" else Image.fromarray(g(Q)[..., :3])).save(DATA / f"{n}.webp", quality=q, alpha_quality=90, method=4, exact=True); say(n, round((DATA / f"{n}.webp").stat().st_size / 1e6, 1))
if __name__ == "__main__": main()
