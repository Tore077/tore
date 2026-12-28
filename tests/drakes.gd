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
