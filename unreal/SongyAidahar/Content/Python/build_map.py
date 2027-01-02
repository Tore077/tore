"""«Соңғы айдаһар» картасын құрады: бір жер, екі заман.

    /Game/Maps/Tylsym  - Тылсым жайлау (бала кез, ғажайып заман)
    /Game/Maps/Angar   - Ұмытылған аңғар (мыңдаған жылдан кейін)

Жоба алғаш ашылғанда өзі іске қосылады. Қайта құру үшін Output Log терезесінде
тізімді Cmd-ден Python-ға ауыстырып:  import build_map; build_map.main(True)
Барысы мен қателері Saved/aidahar_log.txt файлына жазылады.
"""
import json
import math
import os
import struct
import traceback

import unreal

ROOT = unreal.Paths.convert_relative_path_to_full(unreal.Paths.project_dir())
DATA = os.path.join(ROOT, "WorldData")
GAME = "/Game/Aidahar"
TAG = "aidahar"
LOG = os.path.join(unreal.Paths.convert_relative_path_to_full(unreal.Paths.project_saved_dir()), "aidahar_log.txt")
EAL = unreal.EditorAssetLibrary
MEL = unreal.MaterialEditingLibrary
MP = unreal.MaterialProperty
F1 = unreal.CustomMaterialOutputType.CMOT_FLOAT1
F3 = unreal.CustomMaterialOutputType.CMOT_FLOAT3
errors = []


def log(text):
    unreal.log("[Aidahar] " + text)
    try:
        os.makedirs(os.path.dirname(LOG), exist_ok=True)
        with open(LOG, "a", encoding="utf-8") as f:
            f.write(text + "\n")
    except OSError:
        pass


def attempt(what, fn, *args):
    """Бір қадам қате берсе, қалғаны тоқтап қалмайды."""
    try:
        return fn(*args)
    except Exception:
        errors.append(what)
        log("ҚАТЕ: %s\n%s" % (what, traceback.format_exc()))
        return None


def color(text, a=1.0):
    """sRGB он алтылық түс -> сызықтық."""
    v = [int(text[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    v = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in v]
    return unreal.LinearColor(v[0], v[1], v[2], a)


# ---------------------------------------------------------------- импорт
def import_files(files):
    tasks = []
    for path, dest in files:
        t = unreal.AssetImportTask()
        t.set_editor_property("filename", path)
        t.set_editor_property("destination_path", dest)
        t.set_editor_property("automated", True)
        t.set_editor_property("replace_existing", True)
        t.set_editor_property("save", False)
        tasks.append(t)
    if tasks:
        unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks(tasks)
    return tasks


def find_in(folder, cls):
    if not EAL.does_directory_exist(folder):
        return None
    for path in EAL.list_assets(folder, True, False):
        a = EAL.load_asset(path)
        if isinstance(a, cls):
            return a
    return None


def folder_of(name):
    return "%s/Meshes/%s" % (GAME, name)


# ---------------------------------------------------------------- координаттар
class Space:
    """Импорттаушы осьтерді қалай ауыстырғанын болжамаймыз: өлшеп аламыз.
    calibration.glb қорабының ортасы (10, 20, 30) метрде тұр."""

    def __init__(self, mesh):
        box = mesh.get_bounding_box()
        lo, hi = box.min, box.max
        c = [(lo.x + hi.x) / 2.0, (lo.y + hi.y) / 2.0, (lo.z + hi.z) / 2.0]
        self.k = max(abs(v) for v in c) / 30.0
        self.m = []
        for v in c:
            src = int(round(abs(v) / self.k / 10.0)) - 1
            row = [0.0, 0.0, 0.0]
            row[src] = 1.0 if v > 0 else -1.0
            self.m.append(row)
        log("Осьтер: %s, масштаб %.2f" % (self.m, self.k))

    def turn(self, p):
        return [sum(r[i] * p[i] for i in range(3)) for r in self.m]

    def vec(self, p):
        q = self.turn(p)
        return unreal.Vector(q[0] * self.k, q[1] * self.k, q[2] * self.k)

    def rotator(self, cols):
        """cols: ойындағы базистің X, Y, Z бағандары."""
        def world(axis):
            local = [sum(self.m[r][i] * axis[r] for r in range(3)) for i in range(3)]
            return self.turn([sum(cols[j][i] * local[j] for j in range(3)) for i in range(3)])
        x, y, z = (unreal.Vector(*world(a)) for a in ([1, 0, 0], [0, 1, 0], [0, 0, 1]))
        return unreal.MathLibrary.make_rotation_from_axes(x, y, z)

    def yaw(self, deg):
        a = math.radians(deg)
        cols = [[math.cos(a), 0, -math.sin(a)], [0, 1, 0], [math.sin(a), 0, math.cos(a)]]
        local = [self.m[0][i] for i in range(3)]
        v = self.turn([sum(cols[j][i] * local[j] for j in range(3)) for i in range(3)])
        return math.degrees(math.atan2(v[1], v[0]))


# ---------------------------------------------------------------- материалдар
NOISE = """
struct Noise {
  float h(float3 p) { p = frac(p * 0.3183099 + 0.1); p *= 17.0; return frac(p.x * p.y * p.z * (p.x + p.y + p.z)); }
  float n(float3 x) {
    float3 i = floor(x); float3 f = frac(x); f = f * f * (3.0 - 2.0 * f);
    return lerp(lerp(lerp(h(i), h(i + float3(1,0,0)), f.x), lerp(h(i + float3(0,1,0)), h(i + float3(1,1,0)), f.x), f.y),
                lerp(lerp(h(i + float3(0,0,1)), h(i + float3(1,0,1)), f.x), lerp(h(i + float3(0,1,1)), h(i + float3(1,1,1)), f.x), f.y), f.z);
  }
  float f(float3 p) { return n(p) * 0.5 + n(p * 2.03 + 7.1) * 0.27 + n(p * 4.11 + 3.7) * 0.15 + n(p * 8.3 + 1.3) * 0.08; }
  float3 bump(float3 p, float3 N, float amount) {
    float e = 0.07; float c = f(p);
    float3 g = float3(f(p + float3(e,0,0)) - c, f(p + float3(0,e,0)) - c, f(p + float3(0,0,e)) - c) / e;
    return normalize(N - (g - N * dot(g, N)) * amount);
  }
} q;
"""


class Mat:
    """Материалды кодпен құрастырушы."""

    def __init__(self, name, **props):
        path = "%s/Materials/%s" % (GAME, name)
        if EAL.does_asset_exist(path):
            EAL.delete_asset(path)
        self.m = unreal.AssetToolsHelpers.get_asset_tools().create_asset(name, GAME + "/Materials", unreal.Material, unreal.MaterialFactoryNew())
        for k, v in props.items():
            self.m.set_editor_property(k, v)
        for k in ("used_with_instanced_static_meshes", "used_with_nanite"):
            self.m.set_editor_property(k, True)
        self.y = 0

    def node(self, cls, **props):
        self.y += 140
        e = MEL.create_material_expression(self.m, cls, -900, self.y)
        for k, v in props.items():
            e.set_editor_property(k, v)
        return e

    def scalar(self, name, value):
        return self.node(unreal.MaterialExpressionScalarParameter, parameter_name=name, default_value=value)

    def vector(self, name, value):
        return self.node(unreal.MaterialExpressionVectorParameter, parameter_name=name, default_value=value)

    def world(self):
        """Дүниедегі орын, float дәлдігінде (UE5-тің үлкен координаттарынсыз)."""
        t = self.node(unreal.MaterialExpressionTruncateLWC)
        MEL.connect_material_expressions(self.node(unreal.MaterialExpressionWorldPosition), "", t, "")
        return t

    def code(self, text, out, **inputs):
        c = self.node(unreal.MaterialExpressionCustom, code=text, output_type=out)
        pins = []
        for n in inputs:
            i = unreal.CustomInput()
            i.set_editor_property("input_name", n)
            pins.append(i)
        c.set_editor_property("inputs", pins)
        for n, e in inputs.items():
            if not MEL.connect_material_expressions(e, "", c, n):
                log("  қосылмады: %s -> %s" % (n, self.m.get_name()))
        return c

    def out(self, e, prop):
        if not MEL.connect_material_property(e, "", prop):
            log("  шығыс қосылмады: %s" % self.m.get_name())

    def done(self):
        MEL.recompile_material(self.m)
        return self.m


def instance(name, parent, scalars=None, vectors=None):
    path = "%s/Materials/%s" % (GAME, name)
    if EAL.does_asset_exist(path):
        EAL.delete_asset(path)
    mi = unreal.AssetToolsHelpers.get_asset_tools().create_asset(name, GAME + "/Materials", unreal.MaterialInstanceConstant, unreal.MaterialInstanceConstantFactoryNew())
    MEL.set_material_instance_parent(mi, parent)
    for k, v in (scalars or {}).items():
        MEL.set_material_instance_scalar_parameter_value(mi, k, float(v))
    for k, v in (vectors or {}).items():
        MEL.set_material_instance_vector_parameter_value(mi, k, v)
    MEL.update_material_instance(mi)
    return mi


def make_materials(world, space, mask):
    lib = {}
    size = (world["bounds"][1] - world["bounds"][0]) * space.k
    # Дүние орны -> маска: ойындағы x пен z осьтері Unreal-да қайда тұр
    ax = unreal.LinearColor(*[space.m[r][0] / size * 1000.0 for r in range(3)], 0.0)
    az = unreal.LinearColor(*[space.m[r][2] / size * 1000.0 for r in range(3)], 0.0)

    m = Mat("M_Ground", tangent_space_normal=False)
    p, n = m.world(), m.node(unreal.MaterialExpressionVertexNormalWS)
    tex = m.node(unreal.MaterialExpressionTextureObjectParameter, parameter_name="Mask", texture=mask, sampler_type=unreal.MaterialSamplerType.SAMPLERTYPE_MASKS)
    winter, vx, vz = m.scalar("Winter", 1.0), m.vector("AxisX", ax), m.vector("AxisZ", az)
    head = NOISE + """
float3 p = P * 0.01; float3 N1 = normalize(N);
float2 uv = float2(dot(p, AX), dot(p, AZ)) * 0.1 + 0.5;
float4 m = Texture2DSample(T, TSampler, saturate(uv));
if (max(abs(uv.x - 0.5), abs(uv.y - 0.5)) > 0.495) { m = float4(0.0, 0.45, 0.0, 0.0); }
float a = q.f(p * 0.021), b = q.f(p * 0.17), c = q.f(p * 1.9);
float rock = smoothstep(0.80, 0.64, N1.z + (b - 0.5) * 0.24);
float path = saturate(m.r * 1.1 + (b - 0.5) * 0.7 * step(0.05, m.r));
float level = lerp(330.0, -60.0, W);
float cap = smoothstep(level, level + 170.0, p.z + (a - 0.5) * 190.0) * smoothstep(0.44, 0.72, N1.z + (c - 0.5) * 0.12);
"""
    pins = dict(P=p, N=n, T=tex, AX=vx, AZ=vz, W=winter)
    m.out(m.code(head + """
float3 gold = lerp(float3(0.155,0.128,0.034), float3(0.225,0.178,0.060), c);
float3 green = lerp(float3(0.048,0.078,0.018), float3(0.092,0.122,0.032), c);
float3 grass = lerp(gold, green, smoothstep(0.36, 0.62, a * 0.65 + b * 0.35));
grass = lerp(grass, lerp(float3(0.026,0.030,0.014), float3(0.052,0.044,0.022), c), saturate(m.g * 1.15 - 0.15));
grass = lerp(grass, grass * float3(0.80, 0.66, 0.60), smoothstep(150.0, 330.0, p.z));
float3 dirt = lerp(float3(0.052,0.036,0.022), float3(0.150,0.110,0.070), c * 0.6 + b * 0.4);
float bands = 0.5 + 0.5 * sin(p.z * 0.42 + b * 7.0 + a * 11.0);
float3 stone = lerp(float3(0.050,0.047,0.044), float3(0.205,0.192,0.172), saturate(c * 0.55 + bands * 0.25 + b * 0.25));
float3 snow = lerp(float3(0.56,0.63,0.74), float3(0.80,0.84,0.90), b);
float3 base = lerp(lerp(grass, dirt, path * 0.92), stone, rock);
return lerp(base, snow, cap * (1.0 - path * 0.55 * W));""", F3, **pins), MP.MP_BASE_COLOR)
    m.out(m.code(head + "return q.bump(p * 1.3, q.bump(p * 0.12, N1, lerp(0.35, 0.8, rock)), lerp(0.22, 0.55, max(path * 0.6, rock)) * (1.0 - cap * 0.75));", F3, **pins), MP.MP_NORMAL)
    m.out(m.code(head + "return lerp(lerp(0.93, 0.86, rock), 0.60, cap);", F1, **pins), MP.MP_ROUGHNESS)
    # Тылсым заманның белгісі: су жағасындағы әлсіз жарық, күндіз байқалмайды
    m.out(m.code(head + "return (1.0 - W) * m.b * smoothstep(0.45, 0.85, c) * float3(0.03, 0.26, 0.22) * (1.0 - rock);", F3, **pins), MP.MP_EMISSIVE_COLOR)
    ground = m.done()
    lib["ground"] = {t: instance("MI_Ground_" + t, ground, {"Winter": w}) for t, w in (("Tylsym", 0.0), ("Angar", 1.0))}

    m = Mat("M_Rock", two_sided=True, tangent_space_normal=False)
    pins = dict(P=m.world(), N=m.node(unreal.MaterialExpressionVertexNormalWS), Tint=m.vector("Tint", color("7d879c")), Deep=m.vector("Deep", color("262b3c")), Snow=m.scalar("Snow", 1.0), Size=m.scalar("Size", 0.2), Glow=m.scalar("Glow", 0.0), R=m.scalar("Rough", 0.85), W=m.scalar("Winter", 1.0))
    head = NOISE + "\nfloat3 p = P * 0.01; float3 N1 = normalize(N); float s = max(Size, 0.03) * 4.0; float b = q.f(p * s);\nfloat3 N2 = q.bump(p * s, N1, 0.3);\nfloat cap = smoothstep(0.45, 0.65, N2.z + (b - 0.5) * 0.5) * Snow;\nfloat3 c = lerp(Deep, Tint, smoothstep(0.30, 0.68, b));\n"
    m.out(m.code(head + "return lerp(c, lerp(float3(0.035,0.11,0.055), float3(0.68,0.76,0.90), W), cap * lerp(0.75, 1.0, W));", F3, **pins), MP.MP_BASE_COLOR)
    m.out(m.code(head + "return N2;", F3, **pins), MP.MP_NORMAL)
    m.out(m.code(head + "return lerp(R, 0.8, cap);", F1, **pins), MP.MP_ROUGHNESS)
    m.out(m.code(head + "return c * Glow * 6.0;", F3, **pins), MP.MP_EMISSIVE_COLOR)
    lib["M_Rock"] = m.done()

    m = Mat("M_Flat", two_sided=True)
    tint = m.vector("Tint", color("ffffff"))
    m.out(tint, MP.MP_BASE_COLOR)
    m.out(m.scalar("Rough", 0.8), MP.MP_ROUGHNESS)
    m.out(m.scalar("Metal", 0.0), MP.MP_METALLIC)
    m.out(m.code("return C * G * 6.0;", F3, C=tint, G=m.scalar("Glow", 0.0)), MP.MP_EMISSIVE_COLOR)
    lib["M_Flat"] = m.done()

    # Ағаш пен шөп. UV.x: ұшы (қар не жарық), UV.y: 0 қабық, 1 жапырақ
    m = Mat("M_Leaf", two_sided=True, shading_model=unreal.MaterialShadingModel.MSM_TWO_SIDED_FOLIAGE)
    pins = dict(U=m.node(unreal.MaterialExpressionTextureCoordinate), I=m.node(unreal.MaterialExpressionPerInstanceRandom), Bark=m.vector("Bark", color("33241f")), A=m.vector("LeafA", color("1d3f38")), B=m.vector("LeafB", color("37665a")), Tip=m.vector("Tip", color("cfdcf0")), Amount=m.scalar("TipAmount", 1.0), Glow=m.scalar("Glow", 0.0))
    text = "float3 leaf = lerp(A, B, frac(I * 7.31)); leaf = lerp(leaf, Tip, saturate(U.x * Amount)); float3 c = lerp(Bark, leaf, U.y);\n"
    m.out(m.code(text + "return c;", F3, **pins), MP.MP_BASE_COLOR)
    m.out(m.code(text + "return c * 0.35 * U.y;", F3, **pins), MP.MP_SUBSURFACE_COLOR)
    m.out(m.code(text + "return Tip * U.x * U.x * Glow * U.y;", F3, **pins), MP.MP_EMISSIVE_COLOR)
    m.out(m.scalar("Rough", 0.85), MP.MP_ROUGHNESS)
    lib["M_Leaf"] = m.done()

    m = Mat("M_Grass", two_sided=True, shading_model=unreal.MaterialShadingModel.MSM_TWO_SIDED_FOLIAGE)
    pins = dict(U=m.node(unreal.MaterialExpressionTextureCoordinate), I=m.node(unreal.MaterialExpressionPerInstanceRandom), A=m.vector("Root", color("1a3a2a")), B=m.vector("Tip", color("5fe0b8")), Glow=m.scalar("Glow", 0.0))
    text = "float3 c = lerp(A, B, U.x) * lerp(0.7, 1.2, I);\n"
    m.out(m.code(text + "return c;", F3, **pins), MP.MP_BASE_COLOR)
    m.out(m.code(text + "return c * 0.5;", F3, **pins), MP.MP_SUBSURFACE_COLOR)
    m.out(m.code(text + "return B * pow(U.x, 3.0) * Glow * step(0.35, I);", F3, **pins), MP.MP_EMISSIVE_COLOR)
    m.out(m.code("float t = Time * 1.6 + P.x * 0.004 + P.y * 0.003; return float3(sin(t) + 0.4 * sin(t * 2.7), cos(t * 0.8), 0.0) * U.x * U.x * 9.0;", F3, Time=m.node(unreal.MaterialExpressionTime), P=m.world(), U=pins["U"]), MP.MP_WORLD_POSITION_OFFSET)
    m.out(m.scalar("Rough", 0.9), MP.MP_ROUGHNESS)
    lib["M_Grass"] = m.done()

    # Су: Тылсымда тауға қарай ағып жарқырайды, аңғарда мұз болып қатқан
    m = Mat("M_Water", two_sided=True, tangent_space_normal=False)
    pins = dict(U=m.node(unreal.MaterialExpressionTextureCoordinate), P=m.world(), Time=m.node(unreal.MaterialExpressionTime), W=m.scalar("Winter", 1.0), Flow=m.scalar("Flow", 0.0))
    head = NOISE + "\nfloat3 p = float3(P.xy * 0.01, 0.0); float t = Time * (1.0 - W);\nfloat3 f = lerp(p * 0.8 + float3(0.0, 0.0, t * 0.25), float3(U.x * 5.0, U.y * 2.4 - t * 0.9, t * 0.12), Flow);\nfloat b = q.f(f); float crack = smoothstep(0.03, 0.0, abs(q.f(p * 0.22) - 0.5));\n"
    m.out(m.code(head + "return lerp(lerp(float3(0.004,0.018,0.020), float3(0.016,0.060,0.058), b), lerp(float3(0.030,0.085,0.140), float3(0.40,0.55,0.70), max(crack, smoothstep(0.55, 0.8, b) * 0.6)), W);", F3, **pins), MP.MP_BASE_COLOR)
    m.out(m.code(head + "return q.bump(f, float3(0.0, 0.0, 1.0), lerp(0.22, 0.05, W));", F3, **pins), MP.MP_NORMAL)
    m.out(m.code(head + "return (1.0 - W) * pow(saturate(b * 1.35), 7.0) * float3(0.05, 0.60, 0.55) * 0.8;", F3, **pins), MP.MP_EMISSIVE_COLOR)
    m.out(m.code("return lerp(0.06, 0.16, W);", F1, W=pins["W"]), MP.MP_ROUGHNESS)
    lib["M_Water"] = m.done()

    m = Mat("M_Veil", two_sided=True, blend_mode=unreal.BlendMode.BLEND_TRANSLUCENT, shading_model=unreal.MaterialShadingModel.MSM_UNLIT)
    m.out(m.vector("Tint", color("4cf2d8")), MP.MP_EMISSIVE_COLOR)
    m.out(m.scalar("Opacity", 0.12), MP.MP_OPACITY)
    lib["M_Veil"] = m.done()

    # Нысандардың түстері
    lib["props"] = {}
    for key, d in world["materials"].items():
        d.setdefault("tint", "b9b4aa")
        pair = {}
        for theme, w in (("Tylsym", 0.0), ("Angar", 1.0)):
            name = "MI_%s_%s" % (key, theme)
            if d["kind"] == "rock":
                pair[theme] = instance(name, lib["M_Rock"], {"Snow": d["snow"], "Size": d["size"], "Glow": d["glow"], "Rough": d["rough"], "Winter": w}, {"Tint": color(d["tint"]), "Deep": color(d["deep"])})
            elif d["kind"] == "clear":
                pair[theme] = instance(name, lib["M_Veil"], {"Opacity": d["alpha"]}, {"Tint": color(d["tint"])})
            else:
                pair[theme] = instance(name, lib["M_Flat"], {"Glow": d.get("glow", 0.0), "Metal": d.get("metal", 0.0), "Rough": 0.1 if d["kind"] == "ice" else 0.8}, {"Tint": color(d["tint"])})
        lib["props"][key] = pair

    def two(name, parent, tylsym, angar):
        return {t: instance("MI_%s_%s" % (name, t), lib[parent], *a) for t, a in (("Tylsym", tylsym), ("Angar", angar))}

    pine_t = ({"TipAmount": 0.35, "Glow": 0.0}, {"LeafA": color("26331a"), "LeafB": color("3c4a24"), "Tip": color("6f7a3e")})
    pine_a = ({"TipAmount": 1.0}, {"LeafA": color("243022"), "LeafB": color("37432f"), "Tip": color("d5dce6")})
    lib["pine"] = two("Pine", "M_Leaf", pine_t, pine_a)
    bloom_t = ({"TipAmount": 0.9, "Glow": 0.05}, {"Bark": color("3f3128"), "LeafA": color("d3a3a8"), "LeafB": color("e6c4c0"), "Tip": color("f7ece6")})
    lib["bloom"] = two("Bloom", "M_Leaf", bloom_t, bloom_t)
    lib["grass"] = two("Grass", "M_Grass", ({"Glow": 0.12}, {"Root": color("3a3d1a"), "Tip": color("b9a552")}), ({}, {}))
    lib["dry"] = two("Dry", "M_Grass", ({}, {}), ({}, {"Root": color("54452f"), "Tip": color("bda87c")}))
    lib["rock"] = two("Rock", "M_Rock", ({"Snow": 1.0, "Size": 0.3, "Winter": 0.0}, {"Tint": color("8a857b"), "Deep": color("3d3a35")}), ({"Snow": 1.0, "Size": 0.3, "Winter": 1.0}, {"Tint": color("7c7c7e"), "Deep": color("35353a")}))
    lib["turf"] = two("Turf", "M_Flat", ({}, {"Tint": color("6a6a34")}), ({}, {"Tint": color("cfdcf0")}))
    lib["glow"] = two("Glow", "M_Flat", ({"Glow": 0.15}, {"Tint": color("efe6c4")}), ({"Glow": 0.2}, {"Tint": color("d88bff")}))
    lib["crystal"] = two("Crystal", "M_Flat", ({"Glow": 0.12, "Rough": 0.12}, {"Tint": color("9fd3d8")}), ({"Glow": 0.1, "Rough": 0.15}, {"Tint": color("8fb8d0")}))
    lib["cloud"] = two("Cloud", "M_Flat", ({"Glow": 0.03, "Rough": 1.0}, {"Tint": color("f2f0ff")}), ({"Rough": 1.0}, {"Tint": color("e8ecf6")}))
    lib["lake"] = two("Lake", "M_Water", ({"Winter": 0.0}, {}), ({"Winter": 1.0}, {}))
    lib["river"] = two("River", "M_Water", ({"Winter": 0.0, "Flow": 1.0}, {}), ({"Winter": 1.0, "Flow": 1.0}, {}))
    return lib


# ---------------------------------------------------------------- модельдер
def slot_ids(mesh):
    out = []
    for s in mesh.get_editor_property("static_materials"):
        names = [str(s.get_editor_property("material_slot_name")), str(s.get_editor_property("imported_material_slot_name"))]
        out.append(names)
    return out


def pick(lib, name, slots, want):
    """Модельдің әр бөлігіне қай материал керек: [{заман: материал}]"""
    out = []
    for i, names in enumerate(slots):
        key = None
        for n in names:
            for w in want:
                if w == n or n.endswith("_" + w) or n.startswith(w + "_"):
                    key = w
        if key is None:
            key = want[min(i, len(want) - 1)]
        if key == "leaf":
            key = "bloom" if name.startswith("bloom") else "pine"
        elif key == "grass" and name.startswith("dry"):
            key = "dry"
        elif key == "water":
            key = name
        out.append(lib["props"].get(key) or lib[key])
    return out


def setup_mesh(mesh, mats, nanite, solid):
    for i, pair in enumerate(mats):
        mesh.set_material(i, pair["Angar"])
    if solid:
        body = mesh.get_editor_property("body_setup")
        if body:
            body.set_editor_property("collision_trace_flag", unreal.CollisionTraceFlag.CTF_USE_COMPLEX_AS_SIMPLE)
    if nanite:
        sub = unreal.get_editor_subsystem(unreal.StaticMeshEditorSubsystem)
        s = sub.get_nanite_settings(mesh)
        s.set_editor_property("enabled", True)
        s.set_editor_property("preserve_area", True)
        sub.set_nanite_settings(mesh, s, True)


# ---------------------------------------------------------------- деңгей
def actors():
    return unreal.get_editor_subsystem(unreal.EditorActorSubsystem)


def mark(actor, label, folder):
    actor.set_actor_label(label)
    actor.set_folder_path(folder)
    actor.set_editor_property("tags", [TAG])
    return actor


def spawn_mesh(mesh, mats, theme, label, folder, loc=None, rot=None, scale=1.0):
    a = actors().spawn_actor_from_object(mesh, loc or unreal.Vector(0, 0, 0), rot or unreal.Rotator())
    c = a.get_component_by_class(unreal.StaticMeshComponent)
    if theme != "Angar":
        for i, pair in enumerate(mats):
            c.set_material(i, pair[theme])
    if isinstance(scale, (int, float)):
        scale = [scale] * 3
    a.set_actor_scale3d(unreal.Vector(*scale))
    return mark(a, label, folder)


def spawn_many(mesh, mats, theme, label, folder, transforms, cull=0, shadow=True, solid=False):
    a = actors().spawn_actor_from_class(unreal.Actor, unreal.Vector(0, 0, 0), unreal.Rotator())
    mark(a, label, folder)
    sub = unreal.get_engine_subsystem(unreal.SubobjectDataSubsystem)
    lib = unreal.SubobjectDataBlueprintFunctionLibrary
    root = sub.k2_gather_subobject_data_for_instance(a)[0]
    params = unreal.AddNewSubobjectParams(parent_handle=root, new_class=unreal.HierarchicalInstancedStaticMeshComponent)
    handle, _why = sub.add_new_subobject(params)
    c = lib.get_object(lib.get_data(handle))
    c.set_editor_property("mobility", unreal.ComponentMobility.STATIC)
    c.set_static_mesh(mesh)
    for i, pair in enumerate(mats):
        c.set_material(i, pair[theme])
    if cull:
        c.set_cull_distances(int(cull * 0.7), int(cull))
    c.set_editor_property("cast_shadow", shadow)
    c.set_collision_enabled(unreal.CollisionEnabled.QUERY_AND_PHYSICS if solid else unreal.CollisionEnabled.NO_COLLISION)
    for i in range(0, len(transforms), 4000):
        c.add_instances(transforms[i:i + 4000], False, True)
    return a


def lights(theme, space, world):
    tylsym = theme == "Tylsym"
    sub = actors()
    up = unreal.Vector(0, 0, 3000)
    sun = mark(sub.spawn_actor_from_class(unreal.DirectionalLight, up, unreal.Rotator(roll=0.0, pitch=-24.0 if tylsym else -16.0, yaw=math.degrees(math.atan2(*reversed(space.turn([0.50, 0.0, 0.87])[:2]))))), "Kun", "Zharyq")
    c = sun.get_component_by_class(unreal.DirectionalLightComponent)
    c.set_mobility(unreal.ComponentMobility.MOVABLE)
    c.set_editor_property("atmosphere_sun_light", True)
    c.set_intensity(9.0 if tylsym else 8.0)
    c.set_light_color(color("fff0d6") if tylsym else color("ffe9d2"))
    c.set_editor_property("light_source_angle", 1.0)
    c.set_editor_property("volumetric_scattering_intensity", 1.6)
    c.set_editor_property("enable_light_shaft_bloom", True)
    c.set_editor_property("enable_light_shaft_occlusion", True)

    sky = mark(sub.spawn_actor_from_class(unreal.SkyAtmosphere, up), "Aspan", "Zharyq")
    a = sky.get_component_by_class(unreal.SkyAtmosphereComponent)
    a.set_editor_property("mie_scattering_scale", 0.012 if tylsym else 0.009)
    mark(sub.spawn_actor_from_class(unreal.VolumetricCloud, up), "Bulttar", "Zharyq")

    sl = mark(sub.spawn_actor_from_class(unreal.SkyLight, up), "Aspan zharygy", "Zharyq")
    c = sl.get_component_by_class(unreal.SkyLightComponent)
    c.set_mobility(unreal.ComponentMobility.MOVABLE)
    c.set_real_time_capture(True)
    c.set_intensity(1.0)

    fog = mark(sub.spawn_actor_from_class(unreal.ExponentialHeightFog, unreal.Vector(0, 0, 200)), "Tuman", "Zharyq")
    c = fog.get_component_by_class(unreal.ExponentialHeightFogComponent)
    c.set_fog_density(0.010 if tylsym else 0.013)
    c.set_editor_property("fog_height_falloff", 0.045)
    c.set_editor_property("start_distance", 2500.0)
    c.set_volumetric_fog(True)
    c.set_volumetric_fog_scattering_distribution(0.75)
    c.set_volumetric_fog_distance(22000.0)

    pp = mark(sub.spawn_actor_from_class(unreal.PostProcessVolume, up), "Kino reng", "Zharyq")
    pp.set_editor_property("unbound", True)
    s = pp.get_editor_property("settings")
    look = dict(auto_exposure_bias=0.15 if tylsym else 0.0, auto_exposure_speed_up=6.0, auto_exposure_speed_down=3.0, bloom_intensity=0.8, vignette_intensity=0.55,
                color_saturation=unreal.Vector4(0.94, 0.94, 0.94, 1.0), color_contrast=unreal.Vector4(1.10, 1.10, 1.10, 1.0), white_temp=6900.0, motion_blur_amount=0.0)
    for k, v in look.items():
        s.set_editor_property("override_" + k, True)
        s.set_editor_property(k, v)
    pp.set_editor_property("settings", s)

    for i, l in enumerate(world["lamps"]):
        if tylsym and l["zone"] not in KEEP:
            continue
        a = mark(sub.spawn_actor_from_class(unreal.PointLight, space.vec(l["at"])), "Sham_%02d" % i, "Zharyq/Shamdar")
        c = a.get_component_by_class(unreal.PointLightComponent)
        c.set_mobility(unreal.ComponentMobility.MOVABLE)
        c.set_editor_property("intensity_units", unreal.LightUnits.CANDELAS)
        c.set_intensity(l["energy"] * 14.0)
        c.set_light_color(color(l["color"]))
        c.set_attenuation_radius(l["reach"] * space.k * 1.5)
        c.set_cast_shadows(False)


# Тылсым заманда әлі салынбаған орындар көрінбейді
KEEP = ("mouth", "lake", "grove", "stones", "gate", "ribbon", "sky", "cross")
ONLY_TYLSYM = ("grass_0", "grass_1", "flower_0", "crystal_0", "bloom_0", "bloom_1", "bloom_isle", "isle_0", "isle_1", "sheep")
ONLY_ANGAR = ("dry_0",)
CULL = {"grass": 11000, "flower": 13000, "dry": 15000, "crystal": 60000, "sheep": 30000}


def sleeping_clouds(world, space, tylsym):
    """Жайлауға қонып ұйықтаған бұлттар: шынайы жергілікті тұман."""
    n = 0
    for name in ("cloud_0", "cloud_1"):
        for t in read_scatter(name, space):
            k = t.get_editor_property("scale3d").x
            at = t.get_editor_property("translation")
            a = mark(actors().spawn_actor_from_class(unreal.LocalFogVolume, at), "Bult_%02d" % n, "Zharyq/Bulttar")
            a.set_actor_scale3d(unreal.Vector(4.5 * k, 3.6 * k, 1.5 * k))
            c = a.get_component_by_class(unreal.LocalFogVolumeComponent)
            c.set_radial_fog_extinction(0.9 if tylsym else 0.35)
            c.set_height_fog_extinction(0.6 if tylsym else 0.3)
            c.set_fog_albedo(unreal.LinearColor(0.95, 0.96, 1.0, 1.0))
            n += 1


# ---------------------------------------------------------------- айдаһармен ұшу
def dragon_pawn(space):
    """Play басқанда бақылау айдаһарда болады: WASD, тышқан, Space пен C: биіктеу, төмендеу."""
    home = GAME + "/Dragon"
    tools = unreal.AssetToolsHelpers.get_asset_tools()
    if find_in(home + "/Model", unreal.SkeletalMesh) is None:
        import_files([(os.path.join(DATA, "dragon", "wyvern.glb"), home + "/Model")])
    body = find_in(home + "/Model", unreal.SkeletalMesh)
    fly = None
    for path in EAL.list_assets(home + "/Model", True, False):
        if "Flying" in path:
            x = EAL.load_asset(path)
            fly = x if isinstance(x, unreal.AnimSequence) else fly
    for name in ("BP_Aidahar", "BP_Oiyn"):
        if EAL.does_asset_exist(home + "/" + name):
            EAL.delete_asset(home + "/" + name)
    f = unreal.BlueprintFactory()
    f.set_editor_property("parent_class", unreal.DefaultPawn)
    bp = tools.create_asset("BP_Aidahar", home, unreal.Blueprint, f)
    sub = unreal.get_engine_subsystem(unreal.SubobjectDataSubsystem)
    lib = unreal.SubobjectDataBlueprintFunctionLibrary
    handles = sub.k2_gather_subobject_data_for_blueprint(bp)
    root = handles[1] if len(handles) > 1 else handles[0]

    def add(cls, parent):
        h, _why = sub.add_new_subobject(unreal.AddNewSubobjectParams(parent_handle=parent, new_class=cls, blueprint_context=bp))
        return h, lib.get_object_for_blueprint(lib.get_data(h), bp)

    arm_h, arm = add(unreal.SpringArmComponent, root)
    for k, v in dict(target_arm_length=1900.0, socket_offset=unreal.Vector(0, 0, 420), do_collision_test=False, enable_camera_lag=True, camera_lag_speed=5.0, enable_camera_rotation_lag=True, camera_rotation_lag_speed=6.0).items():
        arm.set_editor_property(k, v)
    add(unreal.CameraComponent, arm_h)
    if body:
        _h, sk = add(unreal.SkeletalMeshComponent, root)
        sk.set_editor_property("skeletal_mesh_asset", body)
        e = body.get_bounds().box_extent
        k = 620.0 / max(e.x, e.y, e.z, 0.001)
        ahead = space.turn([0, 0, 1])
        sk.set_editor_property("relative_scale3d", unreal.Vector(k, k, k))
        sk.set_editor_property("relative_rotation", unreal.Rotator(roll=0.0, pitch=0.0, yaw=-math.degrees(math.atan2(ahead[1], ahead[0]))))
        sk.set_editor_property("relative_location", unreal.Vector(0, 0, -300))
        if fly:
            play = unreal.SingleAnimationPlayData()
            play.set_editor_property("anim_to_play", fly)
            play.set_editor_property("saved_looping", True)
            play.set_editor_property("saved_playing", True)
            sk.set_editor_property("animation_mode", unreal.AnimationMode.ANIMATION_SINGLE_NODE)
            sk.set_editor_property("animation_data", play)
    unreal.BlueprintEditorLibrary.compile_blueprint(bp)
    pawn = unreal.BlueprintEditorLibrary.generated_class(bp)
    move = unreal.get_default_object(pawn).get_editor_property("movement_component")
    for k, v in dict(max_speed=6500.0, acceleration=3200.0, deceleration=1600.0, turning_boost=4.0).items():
        move.set_editor_property(k, v)

    f = unreal.BlueprintFactory()
    f.set_editor_property("parent_class", unreal.GameModeBase)
    gm = tools.create_asset("BP_Oiyn", home, unreal.Blueprint, f)
    unreal.BlueprintEditorLibrary.compile_blueprint(gm)
    mode = unreal.BlueprintEditorLibrary.generated_class(gm)
    unreal.get_default_object(mode).set_editor_property("default_pawn_class", pawn)
    return mode


def read_scatter(name, space):
    with open(os.path.join(DATA, "scatter", name + ".bin"), "rb") as f:
        raw = f.read()
    v = struct.unpack("<%df" % (len(raw) // 4), raw)
    y0 = space.yaw(0.0)
    sign = 1.0 if math.sin(math.radians(space.yaw(90.0) - y0)) > 0 else -1.0
    out = []
    for i in range(0, len(v), 6):
        out.append(unreal.Transform(location=space.vec(v[i:i + 3]), rotation=unreal.Rotator(roll=0.0, pitch=0.0, yaw=sign * v[i + 3]), scale=unreal.Vector(v[i + 4], v[i + 4], v[i + 5])))
    return out


def build_level(theme, world, space, lib, meshes, step):
    path = "/Game/Maps/" + theme
    les = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
    if EAL.does_asset_exist(path):
        les.load_level(path)
        # Тек өзіміз қойғанды жинаймыз: сен қосқан нәрсеге тимейміз
        old = [a for a in actors().get_all_level_actors() if TAG in [str(t) for t in a.get_editor_property("tags")]]
        actors().destroy_actors(old)
    elif not les.new_level(path):
        raise RuntimeError("Деңгей ашылмады: " + path)
    tylsym = theme == "Tylsym"

    step("%s: жер" % theme)
    for name in world["terrain"]:
        attempt("жер " + name, lambda n=name: spawn_mesh(meshes[n], [lib["ground"]], theme, n, "Zher"))
    for name, title in (("lake", "Kol"), ("river", "Ozen")):
        attempt(title, lambda n=name, t=title: spawn_mesh(meshes[n], [lib[n]], theme, t, "Zher"))

    step("%s: орман мен шөп" % theme)
    for name in world["scatter"]:
        if (name in ONLY_TYLSYM and not tylsym) or (name in ONLY_ANGAR and tylsym):
            continue
        kind = name.split("_")[0]
        if kind == "cloud":
            continue
        src = "bloom_0" if name == "bloom_isle" else name
        attempt("шашу " + name, lambda n=name, s=src, k=kind: spawn_many(meshes[s], meshes[s + ":mats"], theme, n, "Osimdik", read_scatter(n, space), CULL.get(k, 0), k not in ("grass", "flower", "dry"), k in ("rock", "isle")))

    step("%s: орындар" % theme)
    for i, p in enumerate(world["place"]):
        yurt = p["mesh"] == "auyl_01"      # қойшы баланың жалғыз киіз үйі
        if tylsym and p["zone"] not in KEEP and not yurt:
            continue
        size = [math.sqrt(sum(v * v for v in col)) for col in p["basis"]]
        cols = [[v / s for v in col] for col, s in zip(p["basis"], size)]
        k = sum(size) / 3.0 * p["scale"]
        attempt("нысан " + p["mesh"], lambda q=p, c=cols, kk=k, n=i: spawn_mesh(meshes[q["mesh"]], meshes[q["mesh"] + ":mats"], theme, "%s_%02d" % (q["mesh"], n), "Oryndar/" + q["zone"], space.vec(q["at"]), space.rotator(c), kk))

    step("%s: жарық пен аспан" % theme)
    attempt("жарық", lights, theme, space, world)
    attempt("бұлттар", sleeping_clouds, world, space, tylsym)
    if meshes.get(":mode"):
        attempt("ойын режимі", lambda: unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world().get_world_settings().set_editor_property("default_game_mode", meshes[":mode"]))
    st = world["start"]
    eye = space.vec([st[0], st[1] + 45.0, st[2] + 10.0])
    north = unreal.Rotator(roll=0.0, pitch=0.0, yaw=math.degrees(math.atan2(*reversed(space.turn([0, 0, -1])[:2]))))
    attempt("бастау нүктесі", lambda: mark(actors().spawn_actor_from_class(unreal.PlayerStart, eye, north), "Bastau", "Oryndar"))
    view = space.vec([st[0] + 8.0, st[1] + 16.0, st[2] - 8.0])
    attempt("камера", lambda: unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).set_level_viewport_camera_info(view, unreal.Rotator(roll=0.0, pitch=-6.0, yaw=north.yaw)))
    les.save_current_level()


def main(force=False):
    if EAL.does_asset_exist("/Game/Maps/Tylsym") and not force:
        log("Карта бар, қайта құрылмады.")
        return
    if os.path.exists(LOG):
        os.remove(LOG)
    log("Unreal " + unreal.SystemLibrary.get_engine_version())
    unreal.EditorDialog.show_message("Соңғы айдаһар", "Карта қазір құрылады. Бірнеше минут алады, Unreal қатып қалғандай көрінуі мүмкін: жаппай күте тұр.", unreal.AppMsgType.OK)
    with open(os.path.join(DATA, "world.json"), encoding="utf-8") as f:
        world = json.load(f)
    veg = sorted({"bloom_0" if n == "bloom_isle" else n for n in world["scatter"] if n != "sheep" and not n.startswith("cloud")})
    props = sorted({p["mesh"] for p in world["place"]} | {"sheep"})
    plan = [(n, "land") for n in world["terrain"] + ["lake", "river"]] + [(n, "veg") for n in veg] + [(n, "props") for n in props]
    with unreal.ScopedSlowTask(48, "Соңғы айдаһар: карта құрылуда") as task:
        task.make_dialog(False)

        def step(text):
            log(text)
            task.enter_progress_frame(1, text)

        step("Модельдер жүктелуде")
        files = [(os.path.join(DATA, "calibration.glb"), folder_of("calibration"))] + [(os.path.join(DATA, d, n + ".glb"), folder_of(n)) for n, d in plan]
        files = [f for f in files if force or find_in(f[1], unreal.StaticMesh) is None]
        for i in range(0, len(files), 24):
            step("Модельдер: %d / %d" % (i, len(files)))
            attempt("импорт", import_files, files[i:i + 24])
        if not EAL.does_asset_exist(GAME + "/Textures/T_Mask") or force:
            attempt("маска", import_files, [(os.path.join(DATA, "T_Mask.png"), GAME + "/Textures")])
        probe = find_in(folder_of("calibration"), unreal.StaticMesh)
        if probe is None:
            raise RuntimeError("glb файлдары импортталмады. Edit > Plugins ішінен «Interchange» қосулы екенін тексер.")
        space = Space(probe)
        mask = find_in(GAME + "/Textures", unreal.Texture2D)
        mask.set_editor_property("srgb", False)
        mask.set_editor_property("address_x", unreal.TextureAddress.TA_CLAMP)
        mask.set_editor_property("address_y", unreal.TextureAddress.TA_CLAMP)
        mask.set_editor_property("compression_settings", unreal.TextureCompressionSettings.TC_MASKS)

        step("Материалдар")
        lib = make_materials(world, space, mask)

        step("Модельдер бапталуда")
        with open(os.path.join(DATA, "slots.json"), encoding="utf-8") as f:
            slots = json.load(f)
        meshes = {}
        for n, d in plan:
            sm = find_in(folder_of(n), unreal.StaticMesh)
            if sm is None:
                errors.append("модель жоқ: " + n)
                log("ҚАТЕ: модель жоқ: " + n)
                continue
            mats = pick(lib, n, slot_ids(sm), slots[n])
            meshes[n], meshes[n + ":mats"] = sm, mats
            attempt("баптау " + n, setup_mesh, sm, mats, n.startswith(("pine", "rock", "bloom", "giant", "isle")), d != "veg" or n.startswith(("rock", "isle")))
        meshes[":mode"] = attempt("айдаһармен ұшу", dragon_pawn, space)
        EAL.save_directory(GAME, True, True)

        for theme in ("Angar", "Tylsym"):
            attempt("деңгей " + theme, build_level, theme, world, space, lib, meshes, step)
        EAL.save_directory(GAME, True, True)
    if errors:
        text = "Карта құрылды, бірақ %d қадамда қате болды.\nМына файлды Claude-қа жібер:\n%s" % (len(errors), LOG)
    else:
        text = "Карта дайын!\n\nContent Drawer > Maps ішінде екеуі тұр:\nTylsym: ғажайып заман\nAngar: мыңдаған жылдан кейін\n\nPlay батырмасын бас: айдаһармен ұшасың.\nWASD: ұшу, тышқан: бұрылу, Space: жоғары, C: төмен, Esc: тоқтату."
    log("Дайын. Қате саны: %d %s" % (len(errors), errors[:12]))
    unreal.EditorDialog.show_message("Соңғы айдаһар", text, unreal.AppMsgType.OK)
