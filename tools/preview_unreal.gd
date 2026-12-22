extends SceneTree
## Unreal картасының деректерін осында шамамен көрсетеді (пішіні мен орналасуын тексеруге).
## godot --path . -s tools/preview_unreal.gd -- --out=ҚАЛТА --theme=tylsym|angar
const D := "unreal/SongyAidahar/WorldData/"
var th := "angar"
var r: Node3D
func arg(n: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n): return a.get_slice("=", 1)
	return d
func mesh_of(p: String) -> Mesh:
	var doc := GLTFDocument.new(); var st := GLTFState.new()
	if doc.append_from_file(ProjectSettings.globalize_path("res://") + D + p, st) != OK: push_error(p); return null
	return st.get_meshes()[0].mesh.get_mesh()
const LAND := """shader_type spatial; uniform sampler2D mask; uniform sampler2D g : repeat_enable; uniform float winter; varying vec3 wp;
void vertex(){wp=VERTEX;} void fragment(){ vec4 m=texture(mask,(wp.xz+1400.)/2800.); if(abs(wp.x)>1400.||abs(wp.z)>1400.) m=vec4(0.,.5,0.,0.); vec3 n=(INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz; float b=texture(g,wp.xz*.013).r; float c=texture(g,wp.xz*.11).r;
float rk=smoothstep(.80,.64,n.y+(b-.5)*.2); vec3 a=mix(vec3(.24,.21,.05),vec3(.11,.155,.03),smoothstep(.35,.65,b)); a=mix(a,vec3(.055,.065,.03),m.g*.75)*(.75+.5*c); vec3 p=mix(vec3(.17,.125,.08),vec3(.10,.075,.05),c); vec3 r=mix(vec3(.10,.095,.09),vec3(.24,.23,.21),smoothstep(.3,.7,b*.5+c*.5));
float line=mix(330.,-50.,winter); float sn=smoothstep(line,line+190.,wp.y+(b-.5)*160.)*smoothstep(.42,.72,n.y); a=mix(mix(a,p,m.r*.9),r,rk); ALBEDO=mix(a,vec3(.74,.79,.86)*(.85+.2*b),sn*(1.-m.r*.6*winter)); ROUGHNESS=.95; }"""
func _put(m: Mesh, mat, t: Transform3D) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.transform = t
	if mat:
		n.material_override = mat
	r.add_child(n)
	return n
func _std(c: Color, e := 0.0, a := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c, a)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if e > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = e
	return m
func _initialize() -> void:
	th = arg("theme", "angar"); var winter := 1.0 if th == "angar" else 0.0
	var w: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://") + D + "world.json"))
	r = Node3D.new(); root.add_child(r)
	var lm := ShaderMaterial.new(); var sh := Shader.new(); sh.code = LAND; lm.shader = sh; lm.set_shader_parameter("winter", winter)
	var nt := NoiseTexture2D.new(); var fn := FastNoiseLite.new(); fn.frequency = .012; fn.fractal_octaves = 5; nt.noise = fn; nt.seamless = true; nt.generate_mipmaps = true; lm.set_shader_parameter("g", nt)
	lm.set_shader_parameter("mask", ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://") + D + "T_Mask.png")))
	for t in w.terrain: _put(mesh_of("land/%s.glb" % t), lm, Transform3D())
	var wat = _std(Color("8297a6") if winter else Color("2d4a4c"), 0.0); wat.roughness = .1
	_put(mesh_of("land/lake.glb"), wat, Transform3D()); _put(mesh_of("land/river.glb"), wat, Transform3D())
	var skip := ["dry_0", "cloud_0", "cloud_1"] if not winter else ["cloud_0", "cloud_1", "grass_0", "grass_1", "flower_0", "crystal_0", "bloom_0", "bloom_1", "isle_0", "isle_1", "bloom_isle", "sheep"]
	var leaf := {"pine": Color("66757c") if winter else Color("2b3a20"), "rock": Color("7b7d80") if winter else Color("5b5850"), "dry": Color("a8966c"), "grass": Color("6d6a28"), "flower": Color("d9d2b0"), "crystal": Color("8fd0d6"), "bloom": Color("d9b8bd"), "cloud": Color("e8ecff"), "isle": Color("565a3c"), "sheep": Color("efe8da")}
	var P: Dictionary = w.points
	var v := func(k: String) -> Vector3: return Vector3(P[k][0], P[k][1], P[k][2])
	var shots := {"start": [v.call("start") + Vector3(8, 16, -8), v.call("cross") + Vector3(-60, 30, -400)], "lake": [v.call("lake") + Vector3(-80, 24, 62), v.call("lake") + Vector3(40, 10, -90)], "cross": [v.call("cross") + Vector3(-16, 5, 18), v.call("cross") + Vector3(3, 3, 0)], "above": [Vector3(-260, 210, 520), Vector3(60, 60, -500)], "gate": [v.call("gate") + Vector3(4, 4, 26), v.call("gate") + Vector3(0, 6, 0)], "auyl": [v.call("auyl") + Vector3(-22, 10, 26), v.call("auyl")], "giant": [v.call("hand") + Vector3(26, 6, 14), v.call("giant") + Vector3(6, 24, 0)]}
	var eye: Vector3 = shots[arg("only").split(",")[0]][0]
	for k in w.scatter:
		if k in skip: continue
		var kind: String = k.get_slice("_", 0); var raw := FileAccess.get_file_as_bytes(ProjectSettings.globalize_path("res://") + D + "scatter/%s.bin" % k).to_float32_array()
		var mm := MultiMesh.new(); mm.transform_format = 1; mm.mesh = mesh_of(("props/sheep.glb" if k == "sheep" else "veg/%s.glb" % ("bloom_0" if k == "bloom_isle" else k))); var keep := PackedInt32Array()
		for i in raw.size() / 6:
			var far := Vector2(raw[i * 6] - eye.x, raw[i * 6 + 2] - eye.z).length()
			if far < {"pine": 220.0, "grass": 110.0, "dry": 130.0, "flower": 80.0}.get(kind, 9e9) or (kind == "pine" and i % 5 == 0): keep.append(i)
		mm.instance_count = keep.size()
		for i in mm.instance_count: var o := keep[i] * 6; mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, deg_to_rad(raw[o + 3])).scaled(Vector3(raw[o + 4], raw[o + 5], raw[o + 4])), Vector3(raw[o], raw[o + 1], raw[o + 2])))
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = _std(leaf[kind], {"crystal": .5}.get(kind, 0.0)); r.add_child(n)
	var hide := ["camp", "smith", "arena", "nest_ice", "nest_stone", "nest_wood", "auyl"] if not winter else []
	for p in w.place:
		if p.zone in hide and not (p.mesh == "auyl_01"): continue
		var b: Array = p.basis; var t := Transform3D(Basis(Vector3(b[0][0], b[0][1], b[0][2]), Vector3(b[1][0], b[1][1], b[1][2]), Vector3(b[2][0], b[2][1], b[2][2])).scaled(Vector3.ONE * p.scale), Vector3(p.at[0], p.at[1], p.at[2]))
		var m := mesh_of("props/%s.glb" % p.mesh); var n = _put(m, null, t)
		for i in m.get_surface_count():
			var d: Dictionary = w.materials[m.surface_get_material(i).resource_name]; n.set_surface_override_material(i, _std(Color(d.tint), d.get("glow", 0.0), d.get("alpha", 1.0) if d.kind == "clear" else 1.0))
	for l in w.lamps:
		var o := OmniLight3D.new(); o.position = Vector3(l.at[0], l.at[1], l.at[2]); o.light_color = Color(l.color); o.light_energy = l.energy; o.omni_range = l.reach; r.add_child(o)
	var e := Environment.new(); var we := WorldEnvironment.new(); we.environment = e; r.add_child(we); var sky := Sky.new(); var sm := ProceduralSkyMaterial.new(); sky.sky_material = sm; e.sky = sky; e.background_mode = 2
	sm.sky_top_color = Color("5d7ea6"); sm.sky_horizon_color = Color("e6e0d2") if not winter else Color("d6dde6"); sm.ground_horizon_color = sm.sky_horizon_color; sm.sky_curve = .22
	e.tonemap_mode = 3; e.tonemap_exposure = .82; e.glow_enabled = true; e.glow_bloom = .04; e.glow_intensity = .9; e.fog_enabled = true; e.fog_density = .00017; e.fog_light_color = Color("cdc9bd") if not winter else Color("b9c6d6"); e.fog_sun_scatter = .2; e.fog_height = 30; e.fog_height_density = .0035; e.fog_aerial_perspective = .5; e.fog_sky_affect = .15; e.ambient_light_energy = .45
	e.adjustment_enabled = true; e.adjustment_contrast = 1.12; e.adjustment_saturation = .92
	var s := DirectionalLight3D.new(); s.look_at_from_position(Vector3(-.55, .42, -.72), Vector3.ZERO); s.light_color = Color("fff0d4") if not winter else Color("ffeedd"); s.light_energy = 1.35; s.shadow_enabled = true; s.directional_shadow_max_distance = 350; r.add_child(s)
	var c := Camera3D.new(); c.far = 9000; c.fov = 62; r.add_child(c); c.make_current(); 
	await process_frame
	for k in shots:
		if arg("only") != "" and not k in arg("only").split(","): continue
		c.position = shots[k][0]; c.look_at(shots[k][1])
		for i in 3: await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%s.png" % [arg("out"), th, k]); print("VIEW ", k)
	quit()
