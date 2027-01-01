extends Node3D
## Ұрыс қимылының суреті, әлемсіз: әр қатарда бір қимылдың алты сәті.
## godot --path . res://tests/fight.tscn -- --out=/tmp/fight [--only=cut0,cut1,cut2,bow,roll,ready,left] [--a=.6]  (a: камераның бұрышы, 0 алдынан)
class Flat extends WGround:
	func height(_x: float, _z: float) -> float: return 0.0
	func normal(_x: float, _z: float, _d := 4.0) -> Vector3: return Vector3.UP
func _ready() -> void:
	var out := "/tmp/fight"
	var only := "cut0,cut1,cut2,bow,roll,ready"
	var ang := .6
	var zoom := -1.0                    # --zoom=2: сол суреттегі (0..5) қолын жақыннан
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
		if a.begins_with("--only="): only = a.trim_prefix("--only=")
		if a.begins_with("--zoom="): zoom = float(a.trim_prefix("--zoom="))
		if a.begins_with("--a="): ang = float(a.trim_prefix("--a="))
	DirAccess.make_dir_recursive_absolute(out)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(.46, .54, .60)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(.7, .78, .9)
	e.environment.ambient_light_energy = .6
	add_child(e)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 205, 0)
	sun.light_energy = 1.8
	sun.shadow_enabled = true
	add_child(sun)
	var fl := Kit.part(self, PlaneMesh.new(), null)
	fl.mesh.size = Vector2(60, 60)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(.30, .34, .22)
	fl.material_override = fm
	var cam := Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.9 if zoom < 0.0 else .42
	var g := Flat.new()
	var zat := WPlaces.new().mat("zat")
	for row in only.split(","):
		var men := []
		var side := Vector3(cos(ang), 0, sin(ang))          # экранның көлденеңі
		for i in 6:
			var m := WEren.new()
			add_child(m)
			m.setup(g, "qyrau" if row.begins_with("left") else "eren")
			men.append(m)
			var at := side * (i - 2.5) * -1.72
			m.global_position = at
			m.foot(.0001, Vector3.ZERO, false, false)
			m.global_position = at
			var r := m.rig
			var u := i / 5.0
			var hand := "handL"
			if row.begins_with("cut"):
				var n := int(row.right(1))
				WFight.strike(r, n, lerpf(.04, float(WFight.CUTS[n].tm) * .8, u))
			elif row.begins_with("left"):
				var n := int(row.right(1))
				WFight.left(r, n, lerpf(.04, float(WFight.CUTS[n].tm) * .8, u))
				hand = "handR"
			elif row == "bow":
				WFight.bend(r, u, .25 * (i % 2))
			elif row == "roll":
				WFight.tumble(r, u * .9 + .05)
			elif row == "ready":
				WFight.ready(r, u * 4.0, u)
			r.flush(1.0)
			var s := MeshInstance3D.new()
			add_child(s)
			men.append(s)
			if row == "bow":
				s.mesh = CylinderMesh.new()
				s.mesh.top_radius = .012
				s.mesh.bottom_radius = .012
				s.mesh.height = 1.2
				s.global_position = r.at("handR") * Vector3(0, -.09, 0)
				continue
			s.mesh = WMesh.make("props", "qylysh" if row.begins_with("left") else "eskiqylysh", zat)
			s.global_transform = r.at(hand).orthonormalized() * Transform3D(WDeep.FIST, WFight.PALM * Vector3(1 if hand == "handL" else -1, 1, 1))
			if row == "roll":
				s.hide()
			if hand == "handL":
				var q := MeshInstance3D.new()
				add_child(q)
				men.append(q)
				q.mesh = WMesh.make("props", "qyn", zat)
				q.global_transform = r.at("hips").orthonormalized() * WFight.SIDE
		cam.position = Vector3(0, 1.12, 0) + Vector3(sin(ang), .12, -cos(ang)) * 12.0
		cam.look_at(Vector3(0, 1.12, 0))
		if zoom >= 0.0:
			var h: Vector3 = (men.filter(func(x): return x is WEren)[int(zoom)] as WEren).rig.at("handR" if row.begins_with("left") else "handL") * Vector3(0, -.08, 0)
			cam.position = h + Vector3(sin(ang), .12, -cos(ang)) * 5.0
			cam.look_at(h)
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, row])
		for m in men:
			m.queue_free()
	get_tree().quit()
