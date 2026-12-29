extends Node3D
## Қала халқының суреті: әлемсіз. godot --path . res://tests/crowd.tscn -- --out=/tmp/crowd [--only=m0,f0] [--lod=0] [--act=0,50,67] [--n=6] [--face] [--a=.5] [--side: n адам бүйірінен, қимылдың n сәті]
func _ready() -> void:
	var o := {out = "/tmp/crowd", only = "", lod = "0", act = "0", n = "6", a = ".5", face = "", hue = "", zoom = ".4"}
	for x in OS.get_cmdline_user_args():
		var q := x.trim_prefix("--").split("=")
		o[q[0]] = q[1] if q.size() > 1 else "1"
	DirAccess.make_dir_recursive_absolute(o.out)
	var e := WorldEnvironment.new(); var E := Environment.new(); e.environment = E; E.background_mode = Environment.BG_COLOR; E.background_color = Color(.42, .52, .60); E.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; E.ambient_light_color = Color(.62, .72, .85); E.ambient_light_energy = .5; E.tonemap_mode = Environment.TONE_MAPPER_AGX; E.adjustment_enabled = true; E.adjustment_contrast = 1.07; E.adjustment_saturation = 1.2; add_child(e)
	RenderingServer.global_shader_parameter_set("sun_dir", Vector4(.3, .7, -.5, -1.0)); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-38, 205, 0); s.light_energy = 2.2; s.light_color = Color(1, .95, .87); s.shadow_enabled = true; s.directional_shadow_max_distance = 30; add_child(s)
	var f := MeshInstance3D.new(); f.mesh = PlaneMesh.new(); f.mesh.size = Vector2(90, 90); var fm := StandardMaterial3D.new(); fm.albedo_color = Color(.25, .30, .17); f.material_override = fm; add_child(f)
	var who: Array = o.only.split(",") if o.only != "" else WFolk.KIN.reduce(func(a, k): return a + k.keys(), [])
	var c := Camera3D.new(); add_child(c); c.fov = 22; var n := int(o.n); var w := 1.15
	for act in o.act.split(","):
		for x in get_children():
			if x is MultiMeshInstance3D: x.queue_free()
		for i in who.size():
			var k: Dictionary = WFolk.kind(who[i]); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = k.mesh[int(o.lod)]; mm.instance_count = n
			for j in n:
				mm.set_instance_transform(j, Transform3D(Basis().scaled(Vector3.ONE * k.size), Vector3(0, 0, (j - (n - 1) * .5) * w) if o.has("side") else Vector3((i - (who.size() - 1) * .5) * w if who.size() > 1 else (j - (n - 1) * .5) * w, 0, 0.0 if who.size() == 1 else j * 1.6)))
				mm.set_instance_custom_data(j, Color(fposmod(.137 + i * .31 + j * .173, 1.0) if o.hue == "" else float(o.hue), float(j) / n, maxf(float(act), 0), 0.0 if float(act) < 100 else -1.0))
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; add_child(mi)
		var W: float = (who.size() if who.size() > 1 else n) * w; var at := Vector3(0, .88, 0); var r: float = W * .5 / tan(deg_to_rad(11)) / (get_viewport().size.x / float(get_viewport().size.y)) * 1.04; var a := float(str(o.a))
		if o.face != "": at.y = float(o.face); r *= float(str(o.zoom))
		c.position = at + Vector3(sin(a) * r, .12 * r, -cos(a) * r); c.look_at(at)
		for i in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%s%s.png" % [o.out, "all" if o.only == "" else o.only.replace(",", "-"), act, o.get("tag", "")])
	get_tree().quit()
