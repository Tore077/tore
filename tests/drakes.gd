extends Node3D
## Бес айдаһардың суреті: әлемсіз, тез. godot --path . res://tests/drakes.tscn -- --out=/tmp/drakes [--only=ice,fire]
class Flat extends WGround:
	func height(_x: float, _z: float) -> float: return 5.0
	func normal(_x: float, _z: float, _d := 4.0) -> Vector3: return Vector3.UP
func _ready() -> void:
	var out := "/tmp/drakes"; var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
		if a.begins_with("--only="): only = a.trim_prefix("--only=")
	DirAccess.make_dir_recursive_absolute(out)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(.55, .66, .78); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(.62, .70, .80); e.environment.ambient_light_energy = .7; e.environment.tonemap_mode = Environment.TONE_MAPPER_ACES; add_child(e)
	if "--studio" in OS.get_cmdline_user_args(): await _studio(out, only, e.environment); get_tree().quit(); return
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-42, 215, 0); s.light_energy = 1.7; s.shadow_enabled = true; add_child(s)
	var f := MeshInstance3D.new(); f.mesh = PlaneMesh.new(); f.mesh.size = Vector2(300, 300); f.position.y = 5; var fm := StandardMaterial3D.new(); fm.albedo_color = Color(.23, .29, .13); f.material_override = fm; add_child(f)
	var c := Camera3D.new(); c.fov = 32; add_child(c); var g := Flat.new()
	for n in ["ice", "stone", "fire", "wood", "steppe", "ulan"]:
		if only != "" and not n in only.split(","): continue
		var b := WBeast.new(); add_child(b); b.setup(g, "drake", n, 1.0); b.home = Vector3.ZERO
		for v in 4:                              # тұр, беті, ұшып барады, ұйықтап жатыр
			b.t = 2.0; b.ground = v != 2; b.doze = 1.0 if v == 3 else 0.0; b.rotation = Vector3.ZERO; b.position = Vector3(0, 5 + b.foot if v != 2 else 24.0, 0); b.bank = 0
			if v == 2: b.flap = 1.0; b.ph = 1.0; f.visible = false; b._pose_air()
			else: f.visible = true; b._pose_ground()
			b.rig.flush(1.0)
			var a: float = [.95, .5, .55, -.8][v]; var m := b.position + Vector3(0, .3 if v != 2 else 0.0, .6); var R := 13.5 if v != 2 else 21.0
			c.position = m + Vector3(sin(a) * R * 1.9, R * (.32 if v != 2 else -.35), -cos(a) * R * 1.9); c.look_at(m)
			if v == 1: var h: Vector3 = b.rig.at("head").origin; c.position = h + Vector3(4.2, .6, -6.4); c.look_at(h + Vector3(0, .15, -.2))
			for i in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [out, n, v])
		b.queue_free()
	get_tree().quit()

## Жарығы дұрыс қойылған түсірілім: --studio. 0 бүтін денесі, 1 басы бүйірінен, 2 басы алдынан, 3 мойны мен иығы, 4 қанаты күнге қарсы, 5 ұшып барады
func _studio(out: String, only: String, e: Environment) -> void:
	e.background_color = Color(.16, .18, .21); e.ambient_light_color = Color(.62, .70, .82); e.ambient_light_energy = .55; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.25
	for q in [[Vector3(-38, 200, 0), 2.6, Color(1, .95, .86)], [Vector3(-12, 110, 0), .55, Color(.70, .82, 1)], [Vector3(-30, 25, 0), 1.3, Color(.85, .92, 1)]]:
		var l := DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_energy = q[1]; l.light_color = q[2]; l.shadow_enabled = q[1] > 2.0; l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; l.directional_shadow_max_distance = 60.0; add_child(l)
	var f := MeshInstance3D.new(); f.mesh = PlaneMesh.new(); f.mesh.size = Vector2(400, 400); f.position.y = 5; var fm := StandardMaterial3D.new(); fm.albedo_color = Color(.15, .155, .16); fm.roughness = 1.0; f.material_override = fm; add_child(f)
	var c := Camera3D.new(); c.fov = 30; add_child(c); var g := Flat.new(); var see := "012345"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--see="): see = a.trim_prefix("--see=")
	for n in only.split(","):
		if n == "mine": await _mine(out, see, c, f, g); continue
		var b := WBeast.new(); add_child(b)
		if n.begins_with("bala"):                 # балапан сюжеттегідей: басы 1.7 есе үлкен
			b.setup(g, "bala", "ulan" if n == "balaulan" else "hero", 1.0)
			b.rig.sk.set_bone_pose_scale(b.rig.id.head, Vector3.ONE * WBeast.CUTE)
		elif n in ["wyvern", "boss"]: b.setup(g, "wyrm", n, 1.0)
		else: b.setup(g, "drake", n, 1.0)
		if "--rough" in OS.get_cmdline_user_args():          # жеңіл денесін ғана: пішінін тез көруге
			b.rig.mesh.visible = false
			for q in b.rig.sk.get_children(): if q is MeshInstance3D: q.visibility_range_begin = 0
		for v in 10:
			if not str(v) in see: continue
			c.projection = Camera3D.PROJECTION_ORTHOGONAL if v > 7 else Camera3D.PROJECTION_PERSPECTIVE; c.size = 14.0
			b.t = 2.0; b.ground = v != 4 and v != 5; b.rotation = Vector3.ZERO; b.position = Vector3(0, 5 + b.foot if b.ground else 30.0, 0); b.bank = 0; f.visible = b.ground
			if not b.ground: b.flap = 1.0; b.ph = 1.0; b._pose_air()
			else:
				for w in OS.get_cmdline_user_args(): if w.begins_with("--walk="): b.bank = 1.4; b.step = float(w.substr(7))          # жүріс қалпы: 0..6.28
				if "--lie" in OS.get_cmdline_user_args(): b.lie = 1.0; b.neck_up = .42          # жатыр, басы көтерілген
				if "--doze" in OS.get_cmdline_user_args(): b.doze = 1.0
				b._pose_ground()
			b.rig.flush(1.0); var h: Vector3 = b.rig.at("head").origin; var k: Vector3 = b.rig.at("neck1").origin
			match v:
				0: c.position = b.position + Vector3(15, 4.5, -19); c.look_at(b.position + Vector3(0, .5, -.6))
				1: c.position = h + Vector3(6.6, .9, -1.6); c.look_at(h + Vector3(0, .05, -.35))
				2: c.position = h + Vector3(3.4, .8, -6.6); c.look_at(h + Vector3(0, .10, -.3))
				3: c.position = k + Vector3(8.5, 2.0, -3.6); c.look_at(k + Vector3(0, -.1, .8))
				4: c.position = b.position + Vector3(16, -9, 10); c.look_at(b.position + Vector3(3.5, 1.0, .5))
				6: c.position = h + Vector3(2.5, .5, -1.7); c.look_at(h + Vector3(0, .12, -.45))          # көзі
				5: c.position = b.position + Vector3(22, -5, -30); c.look_at(b.position + Vector3(0, .8, 0))
				8: c.position = b.position + Vector3(40, .9, 0); c.look_at(b.position + Vector3(0, .9, 0))          # дәл бүйірінен, пішінін өлшеуге
				9: c.position = b.position + Vector3(0, .9, -40); c.look_at(b.position + Vector3(0, .9, 0))
			for i in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [out, n, v])
		b.queue_free()

## Ереннің айдаһары (физикамен ұшатын Wyrm): --only=mine
func _mine(out: String, see: String, c: Camera3D, f: Node3D, g: WGround) -> void:
	var m := WMount.new(); add_child(m); m.setup(g)
	for v in 10:
		if not str(v) in see: continue
		c.projection = Camera3D.PROJECTION_ORTHOGONAL if v > 7 else Camera3D.PROJECTION_PERSPECTIVE; c.size = 14.0
		var fly := v in [4, 5]; f.visible = not fly; m.hold(false); m.put(Vector3(0, 30.0 if fly else 5.0, 0), 0.0, 0.0, not fly); m.hold(true)
		var w := m.w; w.look = Vector3(.15, -.05, -1).normalized(); w.phase = 1.2; w.effort = .8 if fly else 0.0; w.load_g = 1.1 if fly else 0.0
		if v == 7: w.fire = true
		for i in 70: w._process(1.0 / 30.0)
		var p: Vector3 = w.vis.origin; var h: Vector3 = w.vis * (w.last.head as Transform3D).origin; var k: Vector3 = w.vis * (w.last.n2 as Transform3D).origin
		match v:
			0: c.position = p + Vector3(15, 4.5, -19) * .92; c.look_at(p + Vector3(0, .4, -.4))
			1, 7: c.position = h + Vector3(6.6, .9, -1.6); c.look_at(h + Vector3(0, .05, -.35))
			2: c.position = h + Vector3(3.9, .7, -7.0); c.look_at(h + Vector3(0, .0, -.5))
			3: c.position = k + Vector3(8.5, 2.0, -3.6); c.look_at(k + Vector3(0, -.4, 1.2))
			4: c.position = p + Vector3(16, -9, 10); c.look_at(p + Vector3(3.5, 1.0, .5))
			5: c.position = p + Vector3(20, 9, 22); c.look_at(p + Vector3(0, .3, 0))
			6: c.position = h + Vector3(2.7, .5, -1.9); c.look_at(h + Vector3(0, .10, -.5))
			8: c.position = p + Vector3(40, .9, 0); c.look_at(p + Vector3(0, .9, 0))
			9: c.position = p + Vector3(0, .9, -40); c.look_at(p + Vector3(0, .9, 0))
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/mine_%d.png" % [out, v])
		w.fire = false
	m.queue_free()
