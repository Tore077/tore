"""build_map.py скриптін жалған Unreal ішінде толық жүргізеді:
    python3 unreal/tests/run_fake.py UNREAL_STUB/unreal.py [осьтер нұсқасы 0|1|2]"""
import sys, pathlib, json, struct, math, collections, tempfile
H = pathlib.Path(__file__).parent; PROJ = H.parent / "SongyAidahar"; sys.path[:0] = [str(H), str(PROJ / "Content/Python")]
import fake_unreal as F
u = F.make(sys.argv[1]); sys.modules["unreal"] = u; Obj = F.Obj; SAVED = tempfile.mkdtemp() + "/"
# Импорттаушының мүмкін болатын үш мінезі: осьтер мен масштаб әртүрлі
MAP = [([[1, 0, 0], [0, 0, 1], [0, 1, 0]], 100.), ([[0, 0, -1], [1, 0, 0], [0, 1, 0]], 100.), ([[1, 0, 0], [0, 0, 1], [0, 1, 0]], 1.)][int(sys.argv[2]) if len(sys.argv) > 2 else 0]
assets, spawned, inst, dialogs = {}, [], collections.Counter(), []
def head(p): b = open(p, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; return json.loads(b[20:20 + n])
def imp(self, tasks):
    for t in tasks:
        p = pathlib.Path(t._v["filename"]); assert p.exists(), p; d = t._v["destination_path"]
        if p.suffix == ".png": assets[f"{d}/{p.stem}"] = Obj("Texture2D"); continue
        if p.parent.name == "dragon": assets.update({f"{d}/SK": Obj("SkeletalMesh"), f"{d}/Dragon_Flying": Obj("AnimSequence"), f"{d}/Dragon_Hit": Obj("AnimSequence")}); continue
        j = head(p); acc = j["accessors"]; lo, hi = [1e9] * 3, [-1e9] * 3
        for q in j["meshes"][0]["primitives"]: a = acc[q["attributes"]["POSITION"]]; lo = [min(x, y) for x, y in zip(lo, a["min"])]; hi = [max(x, y) for x, y in zip(hi, a["max"])]
        M, k = MAP; c1, c2 = ([sum(r[i] * v[i] for i in range(3)) * k for r in M] for v in (lo, hi)); mn, mx = map(min, c1, c2), map(max, c1, c2)
        mats = [Obj("StaticMaterial", material_slot_name=j["materials"][q["material"]]["name"], imported_material_slot_name="") for q in j["meshes"][0]["primitives"]]
        sm = Obj("StaticMesh", static_materials=mats); sm.box = None; F.object.__setattr__(sm, "_box", (list(mn), list(mx))); F.object.__setattr__(sm, "_n", p.stem); assets[f"{d}/StaticMeshes/{p.stem}"] = sm; assets[f"{d}/Materials/x"] = Obj("MaterialInstanceConstant")
F.object = object
CDO = []
def tag(o, k): object.__setattr__(o, "_k", k); return o
V = lambda a: Obj("Vector", x=a[0], y=a[1], z=a[2])
def Obj_setattr(self, n, v):
    if n == "box": return
    self.set_editor_property(n, v)
Obj.__setattr__ = Obj_setattr
def spawn(self, what, loc, rot=None, transient=False):
    c = what._c if isinstance(what, Obj) else what.__name__; a = Obj("StaticMeshActor" if c == "StaticMesh" else c); object.__setattr__(a, "_what", getattr(what, "_n", c)); object.__setattr__(a, "_loc", loc); spawned.append(a); return a
def expr(self, mat, cls, x=0, y=0): return Obj(cls.__name__, material_expression_editor_y=y)
def connect(self, a, ao, b, bi):
    if b._c == "MaterialExpressionCustom": assert bi in [i._v["input_name"] for i in b._v["inputs"]], bi
    return True
def create(self, name, path, cls, fac, ctx="None"): o = Obj(cls.__name__); assets[f"{path}/{name}"] = o; return o
def inset(self, tr, idx, ws=False, nav=True): inst["n"] += len(tr); return []
F.HOOK.update(import_asset_tasks=imp, get_bounding_box=lambda s: Obj("Box", min=V(s._box[0]), max=V(s._box[1])), list_assets=lambda s, d, r=True, f=False: [k for k in assets if k.startswith(d + "/")], load_asset=lambda s, p: assets[p], does_asset_exist=lambda s, p: p in assets, does_directory_exist=lambda s, d: any(k.startswith(d + "/") for k in assets), delete_asset=lambda s, p: bool(assets.pop(p, None)),
    create_asset=create, create_material_expression=expr, connect_material_expressions=connect, spawn_actor_from_class=spawn, spawn_actor_from_object=spawn, get_component_by_class=lambda s, c=None: Obj(c.__name__), k2_gather_subobject_data_for_instance=lambda s, a: [Obj("SubobjectDataHandle")], k2_gather_subobject_data_for_blueprint=lambda s, b: [Obj("SubobjectDataHandle"), Obj("SubobjectDataHandle")], add_new_subobject=lambda s, p: (tag(Obj("SubobjectDataHandle"), p._v["new_class"].__name__), ""), get_data=lambda s, h: tag(Obj("SubobjectData"), h._k), get_object_for_blueprint=lambda s, d, b: Obj(d._k), get_bounds=lambda s: Obj("BoxSphereBounds", box_extent=V((150., 200., 160.))), generated_class=lambda s, b: Obj("Class"), get_default_object=lambda c: Obj("DefaultPawn", movement_component=Obj("FloatingPawnMovement")) if not CDO.append(1) and len(CDO) % 2 else Obj("GameModeBase"), get_editor_world=lambda s: Obj("World"), get_world_settings=lambda s: Obj("WorldSettings"), get_object=lambda s, d, e=False: Obj("HierarchicalInstancedStaticMeshComponent"),
    add_instances=inset, project_dir=lambda s: str(PROJ) + "/", project_saved_dir=lambda s: SAVED, convert_relative_path_to_full=lambda s, p, b="": p, get_editor_subsystem=lambda c: Obj(c.__name__), get_engine_subsystem=lambda c: Obj(c.__name__), show_message=lambda s, t, m, *a: dialogs.append(m), new_level=lambda s, p, w=False: assets.__setitem__(p, Obj("World")) or True, get_all_level_actors=lambda s: list(spawned), log=lambda t: None, get_material_name=None,
    make_rotation_from_axes=lambda s, x, y, z: check_axes(x, y, z), get_editor_property=None)
F.HOOK = {k: v for k, v in F.HOOK.items() if v}
def check_axes(x, y, z):
    a, b, c = ([q._v[k] for k in "xyz"] for q in (x, y, z)); cr = [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
    assert max(abs(p - q) for p, q in zip(cr, c)) < .02, ("бұрылу дұрыс емес", a, b, c); return Obj("Rotator", roll=0., pitch=0., yaw=0.)
class Slow:
    def __init__(s, n, t): s.left = n
    def __enter__(s): return s
    def __exit__(s, *a): return False
    def make_dialog(s, c=False): pass
    def enter_progress_frame(s, n=1, t=""): s.left -= n
u.ScopedSlowTask = Slow
import build_map; build_map.main()
log = open(SAVED + "aidahar_log.txt", encoding="utf8").read()
print(log[-1500:] if build_map.errors else log.split("\n")[1]); print("қате:", len(build_map.errors), build_map.errors[:6])
c = collections.Counter(a._c for a in spawned); print("актёрлер:", dict(c)); print("дана:", inst["n"]); print("соңғы хабар:", dialogs[-1][:60].replace("\n", " "))
first = len(spawned); build_map.main(True); print("қайта құру қатесіз:", not build_map.errors)
# Бірінші іске қосу: init_unreal.py
ticks = []; F.HOOK["register_slate_post_tick_callback"] = lambda f: ticks.append(f) or 1; F.HOOK["is_loading_assets"] = lambda s: False; import init_unreal; [ticks[0](.1) for _ in range(95)] ; print("init_unreal: өтті")
sys.exit(bool(build_map.errors))
