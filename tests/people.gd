extends Node3D
## Адамдардың суреті: әлемсіз, тез. godot --path . res://tests/people.tscn -- --out=/tmp/people [--only=eren,kid] [--nap] [--hold=L:.05,1.02,-.4:1.5] [--item=ysqyryq:x,y,z:rx,ry,rz:1.25]
## --studio: үш шамды сурет бөлмесі (бүкіл денесі, беті алдынан, қырынан, арқасы): түрін осында бағала, қарапайым сурет жарығы нашар
## Бетінің қалыптары: --face=ауыз,күлкі,мұң,қабақ,ерін;…  әрқайсысы бөлек сурет: аты_f0.png …
class Flat extends WGround:
	func height(_x: float, _z: float) -> float: return 5.0
	func normal(_x: float, _z: float, _d := 4.0) -> Vector3: return Vector3.UP
func _ready() -> void:
	var out := "/tmp/people"; var only := ""; var hold := ""; var face := ""; var item := PackedStringArray(); var nap := "--nap" in OS.get_cmdline_user_args()          # --nap: төртінші сурет көзі жұмулы беті
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
		if a.begins_with("--only="): only = a.trim_prefix("--only=")
		if a.begins_with("--item="): item = a.trim_prefix("--item=").split(":")          # қолындағы зат: аты:орны:бұрышы:көлемі
		if a.begins_with("--face="): face = a.trim_prefix("--face=")
		if a.begins_with("--hold="): hold = a.trim_prefix("--hold=")          # қолдың қалпын көру: жағы:нүкте:бұралуы;…
	DirAccess.make_dir_recursive_absolute(out)
	var e := WorldEnvironment.new(); var E := Environment.new(); e.environment = E; E.background_mode = Environment.BG_COLOR; E.background_color = Color(.42, .52, .60); E.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; E.ambient_light_color = Color(.62, .72, .85); E.ambient_light_energy = .5; E.tonemap_mode = Environment.TONE_MAPPER_AGX; E.adjustment_enabled = true; E.adjustment_contrast = 1.07; E.adjustment_saturation = 1.2; add_child(e)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-38, 205, 0); s.light_energy = 2.2; s.light_color = Color(1, .95, .87); s.shadow_enabled = true; s.directional_shadow_max_distance = 14; add_child(s)
	var f := MeshInstance3D.new(); f.mesh = PlaneMesh.new(); f.mesh.size = Vector2(60, 60); f.position.y = 5; var fm := StandardMaterial3D.new(); fm.albedo_color = Color(.25, .30, .17); f.material_override = fm; add_child(f)
	var studio := "--studio" in OS.get_cmdline_user_args()
	if studio: _studio(E, s, fm, self)
	var c := Camera3D.new(); add_child(c); var g := Flat.new()
	for n: String in (only.split(",") if only != "" else WMesh.info("people").keys().filter(func(k): return k[0] != "_")):
		var m := WEren.new(); add_child(m); m.setup(g, n); m.global_position = Vector3(0, 5, 0)
		if item.size() == 4:
			var x := item[1].split_floats(","); var y := item[2].split_floats(","); var i := MeshInstance3D.new(); m.add_child(i); i.mesh = WMesh.make("props", item[0], WPlaces.new().mat("zat"))
			i.transform = Transform3D(Basis.from_euler(Vector3(y[0], y[1], y[2])).scaled(Vector3.ONE * float(item[3])), Vector3(x[0], x[1], x[2]))
		var fi := 0
		for q in face.split(";", false):
			var x := q.split_floats(","); m.foot(.0001, Vector3.ZERO, false, false); m.rig.flush(1.0); m.global_position = Vector3(0, 5, 0); m.rig._face = Vector4(x[0], x[1], x[2], x[3]); m.rig._purse = x[4]; m.rig._lid = x[5] if x.size() > 5 else 0.0; m.rig.show_face()
			var h: Vector3 = m.rig.at("head").origin + Vector3(0, .062, -.05); c.fov = 15; var a := .42 if x.size() < 7 else x[6]; c.position = h + Vector3(sin(a) * 1.15, .05, -cos(a) * 1.15); c.look_at(h)
			for i in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_f%d.png" % [out, n, fi]); fi += 1
		if face != "": m.queue_free(); continue
		if studio:
			await _shoot(m, c, out, n); m.queue_free(); continue
		for v in 5:                              # тұр, беті, жүгіріп барады, мініп отыр, арқасы
			m.rotation = Vector3.ZERO; m.yaw = 0.0
			if v == 2: m.vel = Vector3(0, 0, -5.8); m.run_k = 1.0; m.ph = 1.1
			else: m.vel = Vector3.ZERO; m.run_k = 0.0; m.ph = 0.0
			if v == 3 and not nap: m.astride(3.0, Transform3D(Basis(), Vector3(0, 5.3, 0)), .2, 0, 0, 0, .1)
			else:
				m.rig.pose.clear()
				for i in m.rig.sk.get_bone_count(): m.rig.sk.set_bone_pose_rotation(i, Quaternion.IDENTITY)
				m.foot(0.0 if v == 2 else .0001, Vector3.ZERO, v == 2, false)
				for q in hold.split(";", false):
					var k := q.split(":"); var x := k[1].split_floats(",")
					m.rig.reach(k[0], Vector3(x[0], x[1], x[2]), float(k[2]))
				m.rig.flush(1.0); m.global_position = Vector3(0, 5, 0)
			m.rig.nap = 1.0 if v == 3 and nap else 0.0; m.rig._wink = 9.0; m.rig.blink(0.0)
			var h: Vector3 = m.rig.at("head").origin; var tall := h.y - 5.0
			var at := Vector3(0, 5.0 + tall * .58, 0); var a: float = [.45, .5, 1.0, .9, 2.7][v]; var r: float = (tall + .3) * 2.15; c.fov = 30
			if v == 1 or v == 3 and nap: a = .5; r = 1.15; at = h + Vector3(0, .07, -.03); r = 1.15; c.fov = 20
			if hold != "": a = [0.0, .8, -.8, 1.6, 0.0][v]; r = 1.2; c.fov = 26; at = Vector3(0, 6.24, -.15)
			c.position = at + Vector3(sin(a) * r, (.10 if hold == "" or v < 4 else .9) * r, -cos(a) * r); c.look_at(at)
			for i in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [out, n, v])
		m.queue_free()
	get_tree().quit()

## Сұр фон, алдынан жұмсақ жылы шам, артынан суық жиек шамы. Аспаны болат пен көзге шағылысатын ақ тақталар
static func _studio(E: Environment, key: DirectionalLight3D, floor_: StandardMaterial3D, root: Node3D) -> void:
	var sh := Shader.new(); sh.code = """shader_type sky;
float box(vec3 d, vec3 c, vec2 r) { vec3 z = normalize(c), x = normalize(cross(vec3(0., 1., 0.), z)), y = cross(z, x); float k = dot(d, z); vec2 p = vec2(dot(d, x), dot(d, y)) / max(k, .001); vec2 q = smoothstep(r, r * .75, abs(p)); return k > 0. ? q.x * q.y : 0.; }
void sky() { vec3 d = EYEDIR; vec3 a = mix(vec3(.050, .052, .060), vec3(.17, .19, .23), smoothstep(-.3, .9, d.y)); if (!AT_CUBEMAP_PASS) { float v = length(SCREEN_UV - vec2(.5, .42)); a = mix(vec3(.115, .125, .150), vec3(.030, .033, .042), smoothstep(.05, .85, v)); } else { a += vec3(1., .95, .88) * 3.2 * box(d, vec3(-.8, .55, -1.), vec2(.42, .60)) + vec3(.75, .87, 1.) * 1.5 * box(d, vec3(1.2, .30, -.55), vec2(.30, .75)) + vec3(.80, .90, 1.) * 3.5 * box(d, vec3(.9, .5, 1.), vec2(.22, .8)); } COLOR = a; }"""
	var sm := ShaderMaterial.new(); sm.shader = sh; var sky := Sky.new(); sky.sky_material = sm; sky.radiance_size = Sky.RADIANCE_SIZE_512
	E.background_mode = Environment.BG_SKY; E.sky = sky; E.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; E.ambient_light_energy = 1.1; E.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; E.ssao_enabled = true; E.ssao_radius = .25; E.ssao_intensity = 2.2; E.adjustment_contrast = 1.05; E.adjustment_saturation = 1.12
	key.rotation_degrees = Vector3(-34, 218, 0); key.light_energy = 1.7; key.light_color = Color(1, .95, .89); key.light_angular_distance = 3.0; floor_.albedo_color = Color(.13, .135, .15); floor_.roughness = 1.0; floor_.metallic_specular = 0.0
	var rim := DirectionalLight3D.new(); rim.rotation_degrees = Vector3(-24, 40, 0); rim.light_energy = 1.5; rim.light_color = Color(.72, .86, 1); root.add_child(rim)

func _shoot(m: WEren, c: Camera3D, out: String, n: String) -> void:
	var sword: MeshInstance3D = null; var box: MeshInstance3D = null
	if n.begins_with("qyrau"):
		sword = MeshInstance3D.new(); m.add_child(sword); sword.mesh = WMesh.make("props", "qylysh", WPlaces.new().mat("zat"))
		box = MeshInstance3D.new(); m.add_child(box); box.mesh = WMesh.make("props", "muzquty", WPlaces.new().mat("zat"))
	var see := PackedStringArray(); var gust := -1.0          # --see=0,4: тек осы суреттер; --gust=.5: желде
	for q in OS.get_cmdline_user_args():
		if q.begins_with("--see="): see = q.trim_prefix("--see=").split(",")
		if q.begins_with("--gust="): gust = float(q.trim_prefix("--gust="))
	for v in 7:                              # денесі, беті үш жағынан, арқасы, кеудесі, белі мен қолы
		if not see.is_empty() and not str(v) in see: continue
		m.yaw = 0.0; m.vel = Vector3.ZERO; m.run_k = 0.0; m.ph = 0.0; m.rig.pose.clear()
		m.foot(.0001, Vector3.ZERO, false, false)
		if gust >= 0.0: m._blow(gust)
		if sword: m.rig.reach("L", Vector3(.216, 1.118, -.168), -1.2, Vector3(.55, -.35, 1.0))
		m.rig.flush(1.0); m.rig._wink = 9.0; m.rig.blink(0.0); m.global_position = Vector3(0, 5, 0)
		if sword: sword.global_transform = m.rig.at("hips").orthonormalized() * WTale.HILT; box.global_transform = m.rig.at("hips").orthonormalized() * WTale.QUTY
		var h: Vector3 = m.rig.at("head").origin; var tall := h.y - 5.0 + .22
		var a: float = [.50, .16, .78, -1.35, 2.62, -.22, .35][v]; var at := h + Vector3(0, .075, -.03); var r := 1.55; c.fov = 15
		if v == 0 or v == 4: at = Vector3(0, 5.0 + tall * .50, 0); r = tall * 3.55; c.fov = 18
		if v > 4: at = Vector3(0, 5.0 + tall * (.77 if v == 5 else .53), 0); r = 1.9; c.fov = 22
		c.position = at + Vector3(sin(a) * r, .02 * r, -cos(a) * r); c.look_at(at)
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [out, n, v])
