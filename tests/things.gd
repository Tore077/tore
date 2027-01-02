extends Node3D
## Ұсақ заттардың суреті: әлемсіз, тез. godot --path . res://tests/things.tscn -- --out=/tmp/things --only=balga,tor [--land=zat] [--night]
func _ready() -> void:
	var out := "/tmp/things"; var only := ""; var land := "zat"; var night := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
		if a.begins_with("--only="): only = a.trim_prefix("--only=")
		if a.begins_with("--land="): land = a.trim_prefix("--land=")
		if a == "--night": night = true
	DirAccess.make_dir_recursive_absolute(out)
	var e := WorldEnvironment.new(); var v := Environment.new(); e.environment = v; add_child(e)
	v.background_mode = Environment.BG_COLOR; v.background_color = Color(.02, .025, .035) if night else Color(.42, .50, .58)
	if night: v.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; v.ambient_light_color = Color(.35, .42, .6); v.ambient_light_energy = .30
	else: var k := Sky.new(); k.sky_material = ProceduralSkyMaterial.new(); v.sky = k; v.background_mode = Environment.BG_SKY; v.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	v.tonemap_mode = Environment.TONE_MAPPER_AGX; v.glow_enabled = true; v.ssao_enabled = true
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-40, -18, 0); s.light_energy = .12 if night else 2.4; s.light_color = Color(1, .95, .87); s.shadow_enabled = true; s.directional_shadow_max_distance = 30; add_child(s)
	var l := OmniLight3D.new(); l.light_color = Color(1, .62, .30); l.light_energy = 2.6 if night else 0.0; add_child(l)
	var f := MeshInstance3D.new(); f.mesh = PlaneMesh.new(); f.mesh.size = Vector2(300, 300); var fm := StandardMaterial3D.new(); fm.albedo_color = Color(.20, .19, .17); fm.roughness = .95; f.material_override = fm; add_child(f)
	var c := Camera3D.new(); add_child(c); c.fov = 30
	var pl := WPlaces.new(); var info := WMesh.info("props")
	for n: String in only.split(","):
		var m := MeshInstance3D.new(); m.mesh = WMesh.make("props", n, pl.mat(land)); add_child(m)
		var lo := Vector3(info[n].lo[0], info[n].lo[1], info[n].lo[2]); var hi := Vector3(info[n].hi[0], minf(info[n].hi[1], 60.0 if info[n].hi[1] < 100.0 else 4.2), info[n].hi[2])
		var mid := (lo + hi) / 2; var r := (hi - lo).length() * 1.02 / tan(deg_to_rad(30.0)); f.position.y = lo.y - .02 * r
		for i in 3:
			var a: float = [.55, 2.5, .15][i]; var d := r * (1.0 if i < 2 else .42)
			c.position = mid + Vector3(sin(a) * d, d * (.32 if i < 2 else .22), cos(a) * d); c.look_at(mid if i < 2 else mid + Vector3(0, (hi.y - lo.y) * .22, 0)); c.near = r * .01; c.far = r * 60; l.position = mid + Vector3(sin(a + .9) * r * .55, r * .30, cos(a + .9) * r * .55); l.omni_range = r * 2.2
			for j in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [out, n, i])
		m.queue_free()
	get_tree().quit()
