class_name Valley extends Node3D
## Қарлы аңғар: жіңішке жол, гоблин лагері, қатқан көл, элф қақпасы, алаң.

const ARENA := Vector3(0, 0, -156)
const AR := 17.0
const POND := Vector2(17, -108)
const CAMP := -46.0
const GIANT := Vector3(-46, 9, -96)
var kind := "valley"
var g
var noise := FastNoiseLite.new()
var giant: Folk.Giant
var gnome: Folk.Gnome
var cage: Node3D
var snow: CPUParticles3D

static func mid(z: float) -> float:
	return sin(z * 0.055) * 8.0 * clampf((z + 136.0) / 26.0, 0.0, 1.0)

func off(x: float, z: float) -> float:
	var w := 4.8 + 1.2 * sin(z * 0.17) + 5.0 * exp(-pow((z - CAMP) / 9.0, 2.0))
	var path := absf(x - mid(z)) - w
	if z > 5.0:
		path = maxf(path, z - 5.0)
	if z < -142.0:
		path = 99.0
	return minf(path, Vector2(x - ARENA.x, z - ARENA.z).length() - AR)

func land(x: float, z: float) -> float:
	var d := off(x, z)
	var y := smoothstep(0.0, 17.0, d) * 10.0 + maxf(d - 12.0, 0.0) * 0.2
	y += noise.get_noise_2d(x, z) * smoothstep(0.0, 9.0, d) * 4.5 + noise.get_noise_2d(x * 5.0, z * 5.0) * 0.14
	var p := Vector2(x, z).distance_to(POND)
	return lerpf(-0.25, y, smoothstep(7.0, 13.0, p))

func height(p: Vector3) -> float:
	return land(p.x, p.z)

func clear_at(p: Vector3) -> bool:
	if cage and Kit.flat(p - cage.position).length() < 1.5:
		return false
	return off(p.x, p.z) < -0.4

func in_arena(p: Vector3) -> bool:
	return Kit.flat(p - ARENA).length() < AR - 1.0

func camera(p: Vector3) -> Vector3:
	return Vector3(p.x, maxf(p.y, land(p.x, p.z) + 0.45), p.z)

func at(z: float, side := 0.0) -> Vector3:
	var x := mid(z) + side
	return Vector3(x, land(x, z), z)

func _init(game) -> void:
	g = game
	seed(11)
	noise.seed = 9
	noise.frequency = 0.035
	_ground()
	_forest()
	var rock := Kit.mat(Color("4b5470"), 0.0, 1.0, 0.95)
	for i in 30:
		var a := TAU * i / 30.0 + randf() * 0.1
		var r := randf_range(150, 230)
		var h := randf_range(50, 115)
		Kit.part(self, Kit.cone(randf_range(0, 5), h * randf_range(0.55, 0.8), h, 7), rock, Vector3(cos(a) * r, h * 0.36, -75 + sin(a) * r), Vector3(0, randf() * 90, 0))
	giant = Folk.Giant.new(g)
	giant.position = GIANT
	giant.scale = Vector3.ONE * 1.3
	giant.rotation_degrees.y = 58
	add_child(giant)
	add_child(Folk.Griffin.new(g, Vector3(0, 27, -84)))
	var icem := StandardMaterial3D.new()
	icem.albedo_color = Color(0.35, 0.58, 0.8)
	icem.metallic = 0.4
	icem.roughness = 0.08
	Kit.part(self, Kit.cone(9.5, 9.5, 0.1, 28), icem, Vector3(POND.x, 0.02, POND.y))
	Folk.tentacle(self, Vector3(POND.x - 1, 0, POND.y), 9.0, 0.2)
	Folk.tentacle(self, Vector3(POND.x + 4, 0, POND.y - 4), 5.5, 2.4)
	Folk.tentacle(self, Vector3(POND.x + 3, 0, POND.y + 4), 4.2, 4.0)
	_camp()
	_gate(at(-137))
	for i in 11:
		var a := TAU * (i + 0.5) / 11.0 + PI / 2
		if absf(wrapf(a - PI / 2, -PI, PI)) < 0.35:
			continue
		_balbal(ARENA + Vector3(cos(a) * (AR + 1.2), 0, sin(a) * (AR + 1.2)), a)
	snow = Kit.sparks(self, Color(0.85, 0.92, 1.0, 0.85), 700, 6.0, 0.035, {area = Vector3(20, 7, 20), dir = Vector3(1, -1, 0.2), speed = 2.4, spread = 20.0, add = false, gravity = Vector3(0.3, -0.35, 0)})
	snow.preprocess = 5.0

func _process(_dt: float) -> void:
	snow.global_position = g.cam.global_position + Vector3(-3, 4, 0)

func _ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := 2.0
	var ys := {}
	for ix in range(-42, 43):
		for iz in range(-112, 24):
			ys[Vector2i(ix, iz)] = Vector3(ix * s, land(ix * s, iz * s), iz * s)
	for ix in range(-42, 42):
		for iz in range(-112, 23):
			var q := [ys[Vector2i(ix, iz)], ys[Vector2i(ix + 1, iz)], ys[Vector2i(ix, iz + 1)], ys[Vector2i(ix + 1, iz + 1)]]
			for tri in [[0, 1, 2], [2, 1, 3]]:
				var c: Vector3 = (q[tri[0]] + q[tri[1]] + q[tri[2]]) / 3.0
				var n: Vector3 = (q[tri[1]] - q[tri[0]]).cross(q[tri[2]] - q[tri[0]]).normalized()
				var d := off(c.x, c.z)
				var col := Color("c3d2ee").lerp(Color("93a6cc"), smoothstep(1.0, -2.5, d))
				if absf(n.y) < 0.72:
					col = Color("5a6484")
				st.set_color(col.darkened(randf() * 0.07))
				for k in tri:
					st.add_vertex(q[k])
	st.generate_normals()
	var m := Kit.mat(Color.WHITE, 0.0, 1.0).duplicate()
	m.set_shader_parameter("rim", 0.0)
	Kit.part(self, st.commit(), m)

func _merge(list: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for it in list:
		st.append_from(it[0], 0, Transform3D(Basis(), it[1]))
	return st.commit()

func _many(mesh: Mesh, m: Material, xs: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = m
	add_child(n)

func _forest() -> void:
	var pines := []
	var rocks := []
	for i in 2600:
		var x := randf_range(-74, 74)
		var z := randf_range(-205, 34)
		var d := off(x, z)
		if d < 1.6 or Vector2(x, z).distance_to(POND) < 12 or Vector2(x - GIANT.x, z - GIANT.z).length() < 26 or _view(x, z):
			continue
		if pines.size() < 620 and randf() < 0.75 - d * 0.006:
			var k := randf_range(0.7, 1.55)
			pines.append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(k, k * randf_range(0.9, 1.35), k)), Vector3(x, land(x, z) - 0.2, z)))
		elif rocks.size() < 90:
			var k := randf_range(0.4, 1.7)
			rocks.append(Transform3D(Basis.from_euler(Vector3(randf(), randf() * 6, randf())).scaled(Vector3(k, k * 0.75, k)), Vector3(x, land(x, z), z)))
	_many(_merge([[Kit.cone(0.16, 0.26, 1.6, 6), Vector3(0, 0.6, 0)]]), Kit.mat(Color("3b2c30")), pines)
	_many(_merge([[Kit.cone(0.25, 1.75, 2.1, 8), Vector3(0, 2.0, 0)], [Kit.cone(0.15, 1.35, 1.9, 8), Vector3(0, 3.35, 0)], [Kit.cone(0, 0.95, 1.9, 8), Vector3(0, 4.7, 0)]]), Kit.mat(Color("23474f"), 0.0, 1.0, 0.75), pines)
	_many(Kit.ball(1, 7, 4), Kit.mat(Color("4f5873"), 0.0, 1.0, 0.95), rocks)

## Алыпқа қарайтын жақта ағаш өспейді.
func _view(x: float, z: float) -> bool:
	var a := Vector2(mid(-60) + 3, -60)
	var p := Vector2(x, z)
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, Vector2(GIANT.x, GIANT.z))) < 11.0

func _camp() -> void:
	var c := at(CAMP)
	var hide := Kit.mat(Color("6e4a34"), 0.03, 1.0, 0.25)
	var wood := Kit.mat(Color("4d3527"))
	for i in 6:
		Kit.part(self, Kit.cone(0.09, 0.11, 0.9, 6), wood, c + Vector3(0, 0.14, 0), Vector3(82, i * 60, 0))
	Kit.sparks(self, Color(1.0, 0.7, 0.28), 70, 0.9, 0.15, {speed = 2.8, radius = 0.3, spread = 14.0, pos = c + Vector3(0, 0.3, 0), to = Color(0.85, 0.1, 0.02)})
	var l := Kit.lamp(self, Color("ff9444"), 5.5, 14, c + Vector3(0, 1.8, 0))
	l.shadow_enabled = true
	for s in [-1, 1]:
		var p := at(CAMP - 3.0 * s, 7.4 * s)
		var tent := Kit.pivot(self, p, Vector3(0, -70 * s, 0))
		Kit.part(tent, Kit.tris([Vector3(-1.5, 0, 1.6), Vector3(0, 2.5, 1.4), Vector3(-1.5, 0, -1.6), Vector3(-1.5, 0, -1.6), Vector3(0, 2.5, 1.4), Vector3(0, 2.3, -1.4), Vector3(1.5, 0, 1.6), Vector3(1.5, 0, -1.6), Vector3(0, 2.5, 1.4), Vector3(1.5, 0, -1.6), Vector3(0, 2.3, -1.4), Vector3(0, 2.5, 1.4), Vector3(-1.5, 0, -1.6), Vector3(0, 2.3, -1.4), Vector3(1.5, 0, -1.6)]), hide)
		Kit.part(tent, Kit.cone(0.05, 0.05, 3.2, 5), wood, Vector3(0, 1.5, 1.45))
		Kit.part(tent, Kit.ball(0.2, 8, 6), Kit.mat(Color("d9c9ab"), 0.08), Vector3(0, 3.1, 1.45))
	cage = Kit.pivot(self, at(CAMP - 7.5, 4.2))
	Kit.part(cage, Kit.box(1.9, 0.14, 1.9), wood, Vector3(0, 0.08, 0))
	Kit.part(cage, Kit.box(1.9, 0.12, 1.9), wood, Vector3(0, 2.1, 0))
	for i in 5:
		for q in [Vector3(-0.85 + i * 0.425, 1.1, 0.85), Vector3(-0.85 + i * 0.425, 1.1, -0.85), Vector3(0.85, 1.1, -0.85 + i * 0.425), Vector3(-0.85, 1.1, -0.85 + i * 0.425)]:
			Kit.part(cage, Kit.cone(0.04, 0.045, 2.0, 5), wood, q)
	gnome = Folk.Gnome.new(g)
	gnome.position = cage.position + Vector3(0, 0.15, 0)
	add_child(gnome)

func uncage() -> void:
	g.sfx("ice", 0.6)
	Kit.burst(self, cage.position + Vector3(0, 1, 0), Color("b98a5a"), 40, 6, 0.1)
	cage.queue_free()
	cage = null

func _gate(c: Vector3) -> void:
	var white := Kit.mat(Color("cfd8e6"), 0.06, 0.5, 0.3)
	var rune := Kit.mat(Color("6ff0d8"), 2.4, 0.3)
	for s in [-1, 1]:
		for k in 2:
			var w := 4.6 - k * 0.55
			var z := -0.5 * k
			Kit.part(self, Kit.tube([Vector3(w * s, -0.5, z), Vector3((w + 0.7) * s, 2.6, z), Vector3((w - 0.4) * s, 5.2, z), Vector3(w * 0.42 * s, 7.2, z), Vector3(0, 8.6 - k * 0.6, z)].map(func(v): return v + c), 0.42 - k * 0.14, 0.14, 8), white)
		for i in 4:
			Kit.part(self, Kit.ball(0.13, 6, 4), rune, c + Vector3((4.75 + [0.4, 0.5, 0.2, -0.45][i]) * s, 1.0 + i * 1.2, 0.42), Vector3.ZERO, Vector3(0.7, 1.7, 0.6))
		Kit.part(self, Kit.tube([Vector3((5.2) * s, 0, 0.3) + c, Vector3(6.6 * s, 1.8, 0.4) + c, Vector3(5.7 * s, 4.0, 0.2) + c, Vector3(6.5 * s, 5.6, 0) + c], 0.16, 0.02, 6), white)
	Kit.part(self, Kit.ball(0.34, 8, 6), rune, c + Vector3(0, 7.7, 0.1), Vector3.ZERO, Vector3(0.7, 1.5, 0.7))
	Kit.lamp(self, Color("6ff0d8"), 3.0, 12, c + Vector3(0, 4.4, 1.5))

func _balbal(p: Vector3, a: float) -> void:
	p.y = land(p.x, p.z) - 0.2
	var n := Kit.pivot(self, p, Vector3(randf_range(-5, 5), 90 - rad_to_deg(a) + 180, randf_range(-6, 6)))
	var stone := Kit.mat(Color("5c6580"), 0.0, 1.0, 0.9)
	Kit.part(n, Kit.box(1.05, 2.5, 0.6), stone, Vector3(0, 1.2, 0))
	Kit.part(n, Kit.ball(0.5, 8, 6), stone, Vector3(0, 2.75, 0), Vector3.ZERO, Vector3(1, 1.15, 0.8))
	Kit.part(n, Kit.box(0.7, 0.13, 0.16), stone, Vector3(0, 2.9, 0.38))
	Kit.part(n, Kit.box(0.13, 0.4, 0.2), stone, Vector3(0, 2.7, 0.4))
	Kit.part(n, Kit.cone(0.16, 0.1, 0.35, 6), stone, Vector3(0, 1.5, 0.42))
	Kit.part(n, Kit.box(0.8, 0.14, 0.16), stone, Vector3(0, 1.35, 0.34))
