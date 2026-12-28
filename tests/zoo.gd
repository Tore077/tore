extends Node3D
## Барлық аңның суреті: әлемсіз, тез. godot --path . res://tests/zoo.tscn -- --out=/tmp/zoo
class Flat extends WGround:
	func height(_x: float, _z: float) -> float: return 5.0
	func normal(_x: float, _z: float, _d := 4.0) -> Vector3: return Vector3.UP
func _ready() -> void:
	var out := "/tmp/zoo"; var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
		if a.begins_with("--only="): only = a.trim_prefix("--only=")
	DirAccess.make_dir_recursive_absolute(out)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(.55, .66, .78); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(.62, .70, .80); e.environment.ambient_light_energy = .7; e.environment.tonemap_mode = Environment.TONE_MAPPER_ACES; add_child(e)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-42, 215, 0); s.light_energy = 1.7; s.shadow_enabled = true; add_child(s)
	var f := MeshInstance3D.new(); f.mesh = PlaneMesh.new(); f.mesh.size = Vector2(200, 200); f.position.y = 5; var fm := StandardMaterial3D.new(); fm.albedo_color = Color(.23, .29, .13); f.material_override = fm; add_child(f)
	var c := Camera3D.new(); c.fov = 32; add_child(c); var g := Flat.new()
	for n in WCritter.KIND:
		if only != "" and not n in only.split(","): continue
		var b := WCritter.new(); add_child(b); b.setup(g, n); b.home = Vector3.ZERO; b.herd = Vector3.ZERO; b.position = Vector3(0, 5, 0); b.rad = 20
		var R: float = {sheep = 1.6, deer = 2.5, stag = 3.0, fox = 1.2, wolf = 2.2, owlbear = 3.3, basilisk = 5.2, hydra = 8.6, manticore = 3.6}[n]
		for v in 4:
			b.rotation = Vector3.ZERO; b.position = Vector3(0, 5, 0); b.sp = 0.0; b.fear = 0.0; b.gaze = 0; b.rear = 0; b.t = [3.0, 3.0, 5.0, 2.0][v]; b.step = 0; b.pause = 99.0; b.goal = Vector3.ZERO
			if v == 2:                              # жүгіріп барады
				for i in 40: b.foe = b.position + Vector3(0, 0, 3); b.fear = 1.0; b.high = true; b.tick(.03, true)
			elif v == 3:                            # қорқытып тұр не жайылып тұр
				b.high = false
				for i in 60: b.foe = Vector3(1.0, 5, -float(b.k.bold) - 3.0) if b.k.bold > 0.0 else Vector3(1e6, 0, 0); b.t = 1.2 + i * .02; b.tick(.03, true)
			else:
				b.foe = Vector3(1e6, 0, 0); b.t = 9.0
				for i in 30: b.t = 13.0 if n != "owlbear" else .1; b.home.z = 4.0; b.tick(.03, true)
			var a: float = [.95, .15, 1.35, .7][v]
			var m := b.position + Vector3(0, R * .34, 0)
			c.position = m + Vector3(sin(a) * R * 2.0, R * .35, -cos(a) * R * 2.0); c.look_at(m)
			if v == 1:                             # беті жақыннан
				var h: Vector3 = b.rig.at("head" if n != "hydra" else "h2").origin; var z: float = R * (.62 if n != "hydra" else .5); c.position = h + b.basis * Vector3(z * .75, z * .10, -z * 1.25); c.look_at(h + b.basis * Vector3(0, -.03 * R, -.06 * R))
			for i in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [out, n, v])
		b.queue_free()
	get_tree().quit()
