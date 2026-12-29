extends Node3D
## Адамдардың суреті: әлемсіз, тез. godot --path . res://tests/people.tscn -- --out=/tmp/people [--only=eren,kid] [--nap] [--hold=L:.05,1.02,-.4:1.5] [--item=ysqyryq:x,y,z:rx,ry,rz:1.25]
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
