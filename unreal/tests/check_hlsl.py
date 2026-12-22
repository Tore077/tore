"""Материалдардағы HLSL кодын Microsoft DXC (Unreal қолданатын компилятор) арқылы тексереді.
    python3 unreal/tests/check_hlsl.py UNREAL_STUB/unreal.py DXC_ЖОЛЫ"""
import sys, re, subprocess, tempfile, pathlib
DXC = sys.argv[2]; sys.argv = [sys.argv[0], sys.argv[1], "0"]; H = pathlib.Path(__file__).parent; src = (H / "run_fake.py").read_text().split("import build_map; build_map.main()")[0]
seen = []; exec(compile(src.replace("H = pathlib.Path(__file__).parent", f"H = pathlib.Path({str(H)!r})"), "fake", "exec"))
old = F.HOOK["create_material_expression"]
def grab(self, mat, cls, x=0, y=0): e = old(self, mat, cls, x, y); object.__setattr__(e, "_mat", mat); seen.append(e); return e
F.HOOK["create_material_expression"] = grab; link = {}
def conn(self, a, ao, b, bi): link[(id(b), bi)] = a; return True
F.HOOK["connect_material_expressions"] = conn
import build_map; build_map.main(); assert not build_map.errors, build_map.errors
TYPE = {"MaterialExpressionScalarParameter": "float", "MaterialExpressionVectorParameter": "float3", "MaterialExpressionTextureCoordinate": "float2", "MaterialExpressionPerInstanceRandom": "float", "MaterialExpressionTime": "float"}
bad = 0; n = 0
for e in seen:
    if e._c != "MaterialExpressionCustom": continue
    n += 1; args = []
    for i in e._v["inputs"]:
        name = i._v["input_name"]; a = link[(id(e), name)]
        args.append(f"Texture2D {name}, SamplerState {name}Sampler" if "TextureObject" in a._c else f"{TYPE.get(a._c, 'float3')} {name}")
    ret = "float3" if "FLOAT3" in e._v["output_type"] else "float"; call = []
    decl = "".join(re.sub(r"\b(Texture2D|SamplerState) (\w+)", r"\1 g_\2", x) + ";\n" for a in args if "Texture2D" in a for x in a.split(", ")); k = 0
    for a in args:
        if "Texture2D" in a: call += ["g_" + x.split()[1] for x in a.split(", ")]
        else: t = a.split()[0]; call.append({"float": "v.x", "float2": "v.xy", "float3": "v"}[t])
    code = f"#define Texture2DSample(T,S,U) T.Sample(S,U)\n{decl}{ret} f({', '.join(args)}) {{\n{e._v['code']}\n}}\nfloat4 main(float3 v : TEXCOORD0) : SV_Target {{ {ret} r = f({', '.join(call)}); return float4(r{'' if ret == 'float3' else ', r, r'}, 1); }}\n"
    p = pathlib.Path(tempfile.mkdtemp()) / "a.hlsl"; p.write_text(code); r = subprocess.run([DXC, "-T", "ps_6_6", "-E", "main", "-HV", "2021", str(p), "-Fo", str(p) + ".o"], capture_output=True, text=True, env={"LD_LIBRARY_PATH": str(pathlib.Path(DXC).parent.parent / "lib")})
    if r.returncode: bad += 1; print("ҚАТЕ:", e._v["code"][-160:], "\n", (r.stderr or r.stdout)[-900:])
print("HLSL коды:", n, "қате:", bad); sys.exit(bool(bad))
