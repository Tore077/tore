extends Node3D
## Адамдардың суреті: әлемсіз, тез. godot --path . res://tests/people.tscn -- --out=/tmp/people [--only=eren,kid] [--nap]
class Flat extends WGround:
	func height(_x: float, _z: float) -> float: return 5.0
	func normal(_x: float, _z: float, _d := 4.0) -> Vector3: return Vector3.UP
func _ready() -> void:
	var out := "/tmp/people"; var only := ""; var nap := "--nap" in OS.get_cmdline_user_args()          # --nap: төртінші сурет көзі жұмулы беті
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
		if a.begins_with("--only="): only = a.trim_prefix("--only=")
	DirAccess.make_dir_recursive_absolute(out)
	var e := WorldEnvironment.new(); var E := Environment.new(); e.environment = E; E.background_mode = Environment.BG_COLOR; E.background_color = Color(.42, .52, .60); E.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; E.ambient_light_color = Color(.62, .72, .85); E.ambient_light_energy = .5; E.tonemap_mode = Environment.TONE_MAPPER_AGX; E.adjustment_enabled = true; E.adjustment_contrast = 1.07; E.adjustment_saturation = 1.2; add_child(e)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-38, 205, 0); s.light_energy = 2.2; s.light_color = Color(1, .95, .87); s.shadow_enabled = true; s.directional_shadow_max_distance = 14; add_child(s)
	var f := MeshInstance3D.new(); f.mesh = PlaneMesh.new(); f.mesh.size = Vector2(60, 60); f.position.y = 5; var fm := StandardMaterial3D.new(); fm.albedo_color = Color(.25, .30, .17); f.material_override = fm; add_child(f)
	var c := Camera3D.new(); add_child(c); var g := Flat.new()
	for n: String in (only.split(",") if only != "" else WMesh.info("people").keys().filter(func(k): return k[0] != "_")):
		var m := WEren.new(); add_child(m); m.setup(g, n); m.global_position = Vector3(0, 5, 0)
		for v in 5:                              # тұр, беті, жүгіріп барады, мініп отыр, арқасы
			m.rotation = Vector3.ZERO; m.yaw = 0.0
			if v == 2: m.vel = Vector3(0, 0, -5.8); m.run_k = 1.0; m.ph = 1.1
			else: m.vel = Vector3.ZERO; m.run_k = 0.0; m.ph = 0.0
			if v == 3 and not nap: m.astride(3.0, Transform3D(Basis(), Vector3(0, 5.3, 0)), .2, 0, 0, 0, .1)
			else:
				m.rig.pose.clear()
				for i in m.rig.sk.get_bone_count(): m.rig.sk.set_bone_pose_rotation(i, Quaternion.IDENTITY)
				m.foot(0.0 if v == 2 else .0001, Vector3.ZERO, v == 2, false); m.rig.flush(1.0); m.global_position = Vector3(0, 5, 0)
			m.rig.nap = 1.0 if v == 3 and nap else 0.0; m.rig._wink = 9.0; m.rig.blink(0.0)
			var h: Vector3 = m.rig.at("head").origin; var tall := h.y - 5.0
			var at := Vector3(0, 5.0 + tall * .58, 0); var a: float = [.45, .5, 1.0, .9, 2.7][v]; var r: float = (tall + .3) * 2.15; c.fov = 30
			if v == 1 or v == 3 and nap: a = .5; r = 1.15; at = h + Vector3(0, .07, -.03); r = 1.15; c.fov = 20
			c.position = at + Vector3(sin(a) * r, .10 * r, -cos(a) * r); c.look_at(at)
			for i in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [out, n, v])
		m.queue_free()
	get_tree().quit()
