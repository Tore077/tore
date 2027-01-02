"""Фотосканнан алынған нағыз тастар, түбірлер (Poly Haven, CC0): world/data/scan.dat, scan.webp (түсі + биіктіктен көлеңке), scan_n.webp.
Модельдер репозиторийде жоқ (ауыр): SCAN қалтасына https://polyhaven.com сайтынан gltf 2k жүктеледі. Әр модельдің үш жеңіл көшірмесі болады. Іске қосу: python3 scan.py"""
from common import *
import os, bpy
from pathlib import Path
from meshio import Pack
SRC = Path(os.environ.get("SCAN", "/tmp/dl/ph/mod")); N = 1024
#        аты, суретінің қабаты, [заттың бөлігі немесе None], үшбұрыш саны: жақын, орта, алыс
CLIFF = (5200, 1100, 220); ROCK = (1500, 320, 70); LOG = (2200, 420, 0)
LIST = [("mountainside", CLIFF), ("namaqualand_cliff_01", CLIFF), ("namaqualand_cliff_02", CLIFF), ("rock_face_01", CLIFF), ("rock_face_02", CLIFF), ("boulder_01", ROCK), ("namaqualand_boulder_02", ROCK), ("namaqualand_boulder_03", ROCK), ("namaqualand_boulder_04", ROCK), ("rock_moss_set_01", ROCK), ("rock_moss_set_02", ROCK), ("tree_stump_01", LOG), ("tree_stump_02", LOG), ("dead_tree_trunk", LOG), ("dead_tree_trunk_02", LOG), ("root_cluster_01", LOG)]
def load_(a):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=str(SRC / a / f"{a}.gltf")); return [o for o in bpy.data.objects if o.type == "MESH"]
def arrays(me):
    me.calc_loop_triangles(); t = np.empty(len(me.loop_triangles) * 3, "i4"); me.loop_triangles.foreach_get("loops", t); v = np.empty(len(me.loops), "i4"); me.loops.foreach_get("vertex_index", v); p = np.empty(len(me.vertices) * 3, "f4"); me.vertices.foreach_get("co", p); uv = np.empty(len(me.loops) * 2, "f4"); me.uv_layers[0].data.foreach_get("uv", uv)
    p = p.reshape(-1, 3)[:, [0, 2, 1]] * (1, 1, -1); uv = uv.reshape(-1, 2) * (1, -1) + (0, 1); f = v[t].reshape(-1, 3); fn = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]); nv = np.zeros_like(p); [np.add.at(nv, f[:, k], fn) for k in range(3)]; nv /= np.maximum(np.linalg.norm(nv, axis=1, keepdims=True), 1e-9)
    key = np.concatenate([p[v], nv[v], uv], 1); u, inv = np.unique(np.round(key[t], 5), axis=0, return_inverse=True); return u[:, :3], u[:, 3:6], u[:, 6:8], inv.reshape(-1, 3)[:, [0, 2, 1]]
def light(o, n):
    """Үшбұрышын n-ге дейін азайтады. Фотосканның жігі ашылып кетпесін деп алдымен нүктелерін біріктіреміз."""
    bpy.context.view_layer.objects.active = o; m = o.modifiers.new("w", "WELD"); m.merge_threshold = 1e-4; me = o.data; me.calc_loop_triangles(); k = len(me.loop_triangles); d = o.modifiers.new("d", "DECIMATE"); d.ratio = min(1., n / max(k, 1)); d.use_collapse_triangulate = True; dg = bpy.context.evaluated_depsgraph_get(); r = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear(); return r
def tex(a, k):
    f = sorted((SRC / a / "textures").glob(f"*_{k}_*.jpg")); i = cv2.imread(str(f[0])) if f else None; return None if i is None else cv2.resize(i, (N, N), interpolation=cv2.INTER_AREA)
def main():
    from PIL import Image; pk = Pack(True, 4096); A, B = [], []
    for L, (a, tri) in enumerate(LIST):
        d, n, r = tex(a, "diff")[..., ::-1], tex(a, "nor_gl")[..., ::-1], tex(a, "arm"); r = np.full((N, N, 3), 220, "u1") if r is None else r[..., ::-1]; n = n.copy(); n[..., 1] = 255 - n[..., 1]
        lin = (d / 255.) ** 2.2; mean = lin.mean((0, 1)); A.append(np.dstack([d, r[..., 0]])); B.append(np.dstack([n[..., 0], n[..., 1], r[..., 0], r[..., 1]]))
        for j, o in enumerate(load_(a)):
            M = np.array(o.matrix_world); o.data.transform(o.matrix_world); o.matrix_world = o.matrix_world.Identity(4) if hasattr(o.matrix_world, "Identity") else o.matrix_world
            P = None
            for l, cnt in enumerate(tri):
                if not cnt: continue
                p, nr, uv, ix = arrays(light(o, cnt))
                if P is None: lo, hi = p.min(0), p.max(0); P = np.array([(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2])
                pk.add(f"{a}{'_%d' % j if 'set' in a else ''}_{l}", [("rock", p - P, nr, uv, None, ix)], layer=L, size=[round(float(x), 3) for x in hi - lo], mean=[round(float(x), 4) for x in mean], tri=len(ix))
            say(a, j, len(ix), np.round(hi - lo, 2))
    pk.save("scan"); g = lambda Q: np.vstack([np.hstack(Q[i:i + 4]) for i in range(0, 16, 4)])
    for n, Q, q in (("scan", A, 88), ("scan_n", B, 90)): Image.fromarray(g(Q), "RGBA").save(DATA / f"{n}.webp", quality=q, alpha_quality=80, method=4, exact=True); say(n, round((DATA / f"{n}.webp").stat().st_size / 1e6, 1), "МБ"); (DATA / f"{n}.webp.import").write_text((DATA / "photo.webp.import").read_text().split("[deps]")[0].split("uid=")[0].rstrip() + "\n\n[deps]\n\nsource_file=\"res://world/data/%s.webp\"\n\n[params]\n\n" % n + (DATA / "photo.webp.import").read_text().split("[params]")[1].strip() + "\n")
if __name__ == "__main__": main()
