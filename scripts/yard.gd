class_name Yard extends Land
## Сынақ алаңы: физикамен ұшатын айдаһар мен қирайтын қамал. Бояуы қанық, пішіндері қомақты.

const START := Vector3(6, 0, 78)
const KEEP := Vector3(-4, 0, -26)
var murk := 0.004
var fort: Fort
var trees := []          # {mm, i, at, k, down}
var wyrm: Wyrm
var fallen := 0
var tree_grid := {}
var spruces := []
var shove := 0.0         # қабырғаға тіреліп тұрған уақыт

func _init(game) -> void:
	kind = "yard"
	g = game
	ox = -200.0
	oz = -200.0
	nx = 201
	nz = 201
	_noise(58)
	build()
	ground_mat.set_shader_parameter("turf_tint", Vector3(0.85, 1.75, 0.70))
	ground_mat.set_shader_parameter("dry_tint", Vector3(1.55, 1.85, 0.60))
	_solid_ground()
	seed(12)
	pool(Vector3(-84, 0, 36), Vector2(120, 110), {chop = 0.25, foam = 0.4, shallow = Color("4f9c8c"), deep = Color("0d4a5c")}, 4)
	_forest()
	sow(38000, 84.0, Land.tuft(8, 0.18, 0.46, 0.018, 0.24), {tall = 1.05, root = Color("1d4a24"), tip = Color("86c04c"), dry = Color("c2d060"), wind = 1.2})
	sow(3600, 84.0, Land.tuft(10, 0.5, 0.85, 0.016, 0.16), {tall = 0.95, root = Color("1f4f2c"), tip = Color("9ccf5a"), dry = Color("d8d870"), wind = 1.5})
	light({sun = Vector3(0.62, 0.62, 0.42), tint = Color("fff0cf"), power = 2.3, ambient = 1.0, fog = Color("7fb4c4"), thick = 0.0034, mist = 0.02, mist_y = 2.0, exposure = 1.12, color = 1.28, scatter = 0.06,
		sky = {zenith = Color("2f78c8"), low = Color("b4d8e8"), warm = Color("fff2cc"), cover = 0.56, storm = 0.0, ring = 0.0}})

func _ready() -> void:
	fort = Fort.new(g)
	add_child(fort)
	seed(31)
	var k := on(KEEP)
	fort.tower(k, 3.5, 12)
	fort.tower(on(Vector3(30, 0, -30)), 2.5, 8)
	fort.wall(on(Vector3(2, 0, -27)), on(Vector3(26, 0, -30)), 5, true)
	fort.wall(on(Vector3(-10, 0, -27)), on(Vector3(-30, 0, -22)), 4)
	fort.lookout(on(Vector3(-36, 0, 4)))
	fort.lookout(on(Vector3(40, 0, 14)))
	fort.hut(on(Vector3(14, 0, 6)), 0.4)
	fort.hut(on(Vector3(-14, 0, 14)), -0.7)
	fort.hut(on(Vector3(28, 0, 30)), 1.9)
	for i in 16:
		var p := on(Vector3(-6 + (i % 4) * 2.2, 0, -8 + (i / 4) * 2.2))
		fort.dummy(p, PI + randf_range(-0.2, 0.2))
	for i in 9:
		fort.barrel(on(Vector3(18.5 + (i % 3) * 1.1, 0, 1.0 + (i / 3) * 1.1)))
		fort.crate(on(Vector3(-22 + (i % 3) * 1.7, 0, 8 + (i / 3) * 1.7)), randf_range(0.45, 0.7))
	randomize()

func shape(x: float, z: float) -> float:
	var d := Vector2(x, z).length()
	var h := 3.0 + big.get_noise_2d(x, z) * 3.0 + small.get_noise_2d(x, z) * 0.35
	h = lerpf(3.0, h, smoothstep(36.0, 80.0, Vector2(x - 2, z + 4).length()))
	h += smoothstep(80.0, 150.0, d) * (8.0 + big.get_noise_2d(x * 1.4, z * 1.4 + 90.0) * 14.0)
	h += smoothstep(145.0, 205.0, d) * (16.0 + (ridge.get_noise_2d(x, z) * 0.5 + 0.5) * 46.0)
	h = lerpf(h, -3.2, 1.0 - smoothstep(16.0, 44.0, Vector2(x + 84, z - 36).length() + small.get_noise_2d(x, z) * 6.0))
	return h

func paint(x: float, z: float, h: float, steep: float) -> Color:
	var path := 1.0 - smoothstep(1.2, 3.4, absf(x - 6.0 - sin(z * 0.06) * 4.0)) if z > -24.0 and z < 96.0 else 0.0
	path = maxf(path, 1.0 - smoothstep(6.0, 11.0, Vector2(x - KEEP.x, z - KEEP.z).length()))
	path = maxf(path, (1.0 - smoothstep(4.0, 9.0, Vector2(x + 2.5, z + 4.5).length())) * 0.8)
	var sand := 1.0 - smoothstep(0.3, 1.2, h)
	return Color(path, steep, sand, (1.0 - path) * (1.0 - steep) * (1.0 - sand))

func inside(p: Vector3) -> bool:
	return Vector2(p.x, p.z).length() < 185.0

func _solid_ground() -> void:
	var fs := PackedVector3Array()
	for iz in nz - 1:
		for ix in nx - 1:
			var i := iz * nx + ix
			var a := Vector3(ox + ix * S, hs[i], oz + iz * S)
			var b := Vector3(a.x + S, hs[i + 1], a.z)
			var c := Vector3(a.x, hs[i + nx], a.z + S)
			var d := Vector3(a.x + S, hs[i + nx + 1], a.z + S)
			fs.append_array([a, b, c, c, b, d])
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(fs)
	sh.backface_collision = true
	var c := CollisionShape3D.new()
	c.shape = sh
	var st := StaticBody3D.new()
	st.collision_layer = 1
	st.collision_mask = 0
	st.add_child(c)
	add_child(st)

## Жапырақ шоғырларынан тұратын бұта: жарық шарға түскендей жұмсақ.
static func bush(sd: int, n := 70) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var d := Vector3(rng.randfn(), absf(rng.randfn()) * 0.9 + 0.05, rng.randfn()).normalized()
		var o := Vector3(d.x, d.y * 0.85, d.z) * rng.randf_range(0.62, 1.0)
		var f := (d + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.35).normalized()
		var x := f.cross(Vector3.UP).normalized().rotated(f, rng.randf() * TAU)
		var y := f.cross(x)
		var r := rng.randf_range(0.30, 0.46)
		var c := Color(1, 1, 1, lerpf(0.35, 1.0, clampf(o.length() * 0.6 + d.y * 0.5, 0, 1))) * 1.0
		for q in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]:
			st.set_color(c)
			st.set_uv(Vector2(q[0] * 0.5 + 0.5, q[1] * 0.5 + 0.5))
			st.set_normal((d + Vector3(0, 0.25, 0)).normalized())
			st.add_vertex(o + (x * q[0] + y * q[1]) * r)
	st.index()
	return st.commit()

func _forest() -> void:
	for i in 3:
		var m := Land.spruce(50 + i)
		var lm: ShaderMaterial = m.surface_get_material(1).duplicate()
		lm.set_shader_parameter("tint", Vector3(0.95, 2.0, 1.55))
		m.surface_set_material(1, lm)
		spruces.append(m)
	var where := FastNoiseLite.new()
	where.seed = 5
	where.frequency = 0.02
	var xs := [[], [], []]
	var bs := [[], []]
	var rs := [[], []]
	for i in 9000:
		var x := randf_range(-190, 190)
		var z := randf_range(-190, 190)
		var d := Vector2(x, z).length()
		var h := shape(x, z)
		if h < 1.0 or d > 188 or absf(x - 6.0 - sin(z * 0.06) * 4.0) < 7.0 and z > -30:
			continue
		var wood := where.get_noise_2d(x, z) + smoothstep(60.0, 110.0, d) * 0.55 - (1.0 - smoothstep(50.0, 66.0, d)) * 2.0
		var n := Vector2(shape(x + 1, z) - shape(x - 1, z), shape(x, z + 1) - shape(x, z - 1)).length() * 0.5
		if wood > 0.25 and n < 1.0 and randf() < 0.20:
			var k := randf_range(0.8, 1.7)
			xs[i % 3].append([Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(k * 1.15, k, k * 1.15)), Vector3(x, h, z)), k])
		elif randf() < 0.05 + maxf(wood, 0.0) * 0.12 and d > 46:
			var k := randf_range(0.7, 1.9)
			bs[i % 2].append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(k * 1.2, k, k * 1.2)), Vector3(x, h - 0.12, z)))
		elif randf() < 0.012 + n * 0.03 and d > 50:
			var k := randf_range(0.5, 2.6)
			rs[i % 2].append(Transform3D(Basis.from_euler(Vector3(0, randf() * 6, 0)).scaled(Vector3(k * 1.2, k * 0.85, k)), Vector3(x, h + k * 0.1, z)))
	for i in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = spruces[i]
		mm.instance_count = xs[i].size()
		for j in xs[i].size():
			var t: Transform3D = xs[i][j][0]
			mm.set_instance_transform(j, t)
			var e := {mm = mm, i = j, at = t.origin, t = t, k = xs[i][j][1], kind = i, down = false, heat = 0.0}
			trees.append(e)
			tree_grid.get_or_add(Vector2i(floori(t.origin.x / 12.0), floori(t.origin.z / 12.0)), []).append(e)
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		add_child(n)
	var bm := ShaderMaterial.new()
	bm.shader = preload("res://shaders/leaf.gdshader")
	bm.set_shader_parameter("pic", pic("leaves.png"))
	bm.set_shader_parameter("tint", Vector3(1.05, 1.75, 0.85))
	for i in 2:
		many(Yard.bush(80 + i), bm, bs[i])
		many(Land.crag(40 + i), Land.surf("rock", Color("c4c9c4"), 0.22, false, 0.75), rs[i])

# ---------------------------------------------------------------- Айдаһардың әлемге тигізген әсері
func near_trees(p: Vector3, r: float) -> Array:
	var out := []
	var c := Vector2i(floori(p.x / 12.0), floori(p.z / 12.0))
	for x in range(-1, 2):
		for z in range(-1, 2):
			for e in tree_grid.get(c + Vector2i(x, z), []):
				if not e.down and Vector2(e.at.x - p.x, e.at.z - p.z).length() < r and p.y < e.at.y + 10.0 * e.k:
					out.append(e)
	return out

## Шырша түбінен сынып, салмағымен құлайды.
func fell(e: Dictionary, v: Vector3) -> void:
	e.down = true
	fallen += 1
	e.mm.set_instance_transform(e.i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -300, 0)))
	var b := RigidBody3D.new()
	b.mass = 320.0 * e.k
	b.collision_layer = 8
	b.collision_mask = 1
	b.angular_damp = 0.6
	var c := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32 * e.k
	cap.height = 9.0 * e.k
	c.shape = cap
	c.position.y = 4.8 * e.k
	b.add_child(c)
	b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	b.center_of_mass = Vector3(0, 4.0 * e.k, 0)
	var m := MeshInstance3D.new()
	m.mesh = spruces[e.kind]
	m.basis = e.t.basis
	b.add_child(m)
	b.position = e.at + Vector3(0, 0.35, 0)
	add_child(b)
	var f := Kit.flat(v)
	b.linear_velocity = f * 0.30 + Vector3(0, 1.2, 0)
	b.angular_velocity = Vector3.UP.cross(f.normalized()) * clampf(v.length() * 0.10, 0.4, 2.4)
	g.sfx("crack", 0.7 + randf() * 0.2)
	fort.dust(e.at + Vector3(0, 1.0, 0), 1.6, Color(0.36, 0.42, 0.22, 0.4))

func _physics_process(dt: float) -> void:
	if not wyrm or not fort or wyrm.freeze:
		return
	var w := wyrm
	var v := w.linear_velocity
	var sp := v.length()
	var t := w.global_transform
	if sp > 4.5:
		var lost := 0.0
		for it in [[Vector3(0, 0, 1.4), 1.95, 1.0], [Vector3(0, 0, -1.0), 1.6, 1.0]]:
			lost += fort.smash(t * it[0] + v * dt * 2.0, it[1], v, sp * 0.14 * it[2])
		if w.last.has("head"):
			lost += fort.smash(w.vis * (w.last.head as Transform3D).origin + v * dt * 2.0, 0.85, v, sp * 0.09)
			for k in ["palmL", "palmR", "f0bL", "f0bR"]:
				if w.spread > 0.3:
					var hit := fort.smash(w.vis * (w.last[k] as Transform3D).origin, 0.9, v * 0.7, sp * 0.055)
					if hit > 0:
						lost += hit * 0.4
						w.apply_torque_impulse(Vector3.UP * (-1.0 if k.ends_with("L") else 1.0) * minf(hit * 6.0, 2600.0))
		if lost > 0:
			# Қозғалыс мөлшері сақталады: неғұрлым көп тас жұлса, соғұрлым баяулайды
			w.apply_central_impulse(-v.normalized() * minf(lost * sp * 0.22, Wyrm.MASS * sp * 0.085))
			g.shake = maxf(g.shake, clampf(lost * 0.0007, 0.2, 1.1))
			w.hard = maxf(w.hard, clampf(lost * 0.004, 0, 6))
		for e in near_trees(t.origin + v * dt * 2.0, 1.7):
			if sp > 6.0:
				fell(e, v)
				w.apply_central_impulse(-v * Wyrm.MASS * 0.05)
				g.shake = maxf(g.shake, 0.35)
	elif w.grounded and w.thrust > 0.1:
		# Тіреліп тұрса, салмағымен итеріп қиратады
		if sp < 1.5 and w.land_t > 0.6:
			shove += dt
			if shove > 0.35 and (fort.smash(t * Vector3(0, -0.3, 2.4), 1.7, t.basis.z * 5.0, 0.5 + shove) > 0.0 or fort.plough(t * Vector3(0, -0.6, 2.2), 2.8, t.basis.z) > 0):
				shove = 0.0
				g.shake = maxf(g.shake, 0.3)
		else:
			shove = maxf(shove - dt, 0.0)
		for e in near_trees(t * Vector3(0, 0, 2.0), 1.2):
			fell(e, t.basis.z * 5.0)
	# Құйрық сілтегенде жеңіл заттар ұшады
	if w.tail_p.size() > 9:
		var tv: Vector3 = (w.tail_p[10] - w.tail_o[10]) / maxf(dt * 0.5, 0.001)
		if tv.length() > 9.0 and tv.length() < 90.0:
			fort.smash(w.tail_p[10], 0.8, tv * 0.4, tv.length() * 0.035)
	if w.fire and w.gape > 0.35:
		var m := w.mouth()
		fort.scorch(m.origin, m.basis.z, 21.0, dt)
		for i in 5:
			for e in near_trees(m.origin + m.basis.z * (4.0 + i * 3.6), 1.6):
				e.heat += dt
				if e.heat > 0.9 and not e.has("fire"):
					_burn(e)
	# Жерде қалған жеңіл бөліктерді аяғымен сыпырады (қақтығысуды Jolt есептейді)

func _burn(e: Dictionary) -> void:
	e.fire = true
	var n := Kit.pivot(self, e.at)
	for i in 3:
		var f := Land.flame(n, 1.7 - i * 0.35)
		f.position = Vector3(0, (1.6 + i * 2.6) * e.k, 0)
		f.amount = 26
	g.sfx("fire", 0.8)
	await get_tree().create_timer(5.0, false).timeout
	if is_instance_valid(self) and not e.down:
		fell(e, Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 4.0)
	await get_tree().create_timer(2.0, false).timeout
	if is_instance_valid(n):
		n.queue_free()
