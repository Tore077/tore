class_name Jaylau extends Land
## Тылсым жайлауы: көл, қойшының үйі, үңгірдің аузы, виверн шатқалы, пырақ алаңы.

const LAKE := Vector3(0, 0, 30)
const START := Vector3(-58, 0, 66)
const HOUSE := Vector3(50, 0, 8)
const DOOR := Vector3(46.2, 0, 8.6)
const MOUTH := Vector3(26, 0, -50)
const GORGE := [Vector3(24, 0, -92), Vector3(8, 0, -116), Vector3(27, 0, -142), Vector3(3, 0, -168), Vector3(14, 0, -198), Vector3(10, 0, -234)]
const MEADOW := Vector3(8, 0, -262)
const TRAILS := [[Vector3(-58, 0, 66), Vector3(-30, 0, 78)], [Vector3(-30, 0, 78), Vector3(14, 0, 76)], [Vector3(14, 0, 76), Vector3(46, 0, 48)], [Vector3(46, 0, 48), Vector3(44, 0, 10)], [Vector3(44, 0, 10), Vector3(38, 0, -20)], [Vector3(38, 0, -20), Vector3(26, 0, -46)],
	[Vector3(12, 0, -216), Vector3(8, 0, -240)]]
# Аяқ тисе сырғитын қиыршық тас үйінділері
const SCREE := [Vector3(14.6, 0, -110), Vector3(17.0, 0, -131.6), Vector3(16.8, 0, -156), Vector3(3.4, 0, -175.5), Vector3(13.2, 0, -190)]
const FLAT := [[START, 7.0, 3.2], [HOUSE, 11.0, 3.4], [MOUTH, 7.0, 9.5], [MEADOW, 34.0, 13.0], [Vector3(24, 0, -92), 9.0, 10.0]]
var notches: Node3D
var cave_glow: OmniLight3D
var posts := []          # виверндер отыратын кемерлер

func _init(game) -> void:
	kind = "jaylau"
	g = game
	ox = -130.0
	oz = -330.0
	S = 1.25
	nx = 209
	nz = 361
	_noise(31)
	build()
	ground_mat.set_shader_parameter("turf_tint", Vector3(0.82, 1.45, 0.62))      # қанық стиль
	ground_mat.set_shader_parameter("dry_tint", Vector3(1.45, 1.55, 0.58))
	for it in [[-120.0, 1.0], [-141.0, -1.0], [-162.0, 1.0], [-186.0, -1.0]]:
		posts.append(_ledge(it[0], it[1]))
	seed(4)
	pool(Vector3(LAKE.x, 0, LAKE.z), Vector2(130, 100), {chop = 0.22, foam = 0.18, shallow = Color("45806e"), deep = Color("0b3442")}, 4)
	_woods()
	_house()
	_mouth()
	_gorge()
	sow(36000, 78.0, Land.tuft(8, 0.16, 0.42, 0.013, 0.22), {tall = 1.0, root = Color("23461f"), tip = Color("7fae48"), dry = Color("bcbf58")})
	sow(5200, 78.0, Land.tuft(12, 0.55, 1.0, 0.009, 0.16), {tall = 0.9, root = Color("2f4a22"), tip = Color("9fb552"), dry = Color("d3c766"), wind = 1.4})
	_flowers()
	_backdrop()
	light({sun = Vector3(0.78, 0.30, 0.20), tint = Color("ffd6a6"), power = 2.25, ambient = 1.1, fog = Color("93b2bc"), thick = 0.0024, mist = 0.06, mist_y = 1.2, exposure = 1.16, color = 1.24,
		sky = {zenith = Color("3f79b4"), low = Color("c6d0d2"), warm = Color("ffb277"), cover = 0.42, storm = 1.15, storm_from = Vector3(-0.75, 0, 0.55), ring = 0.3}})

static func gorge_at(x: float, z: float) -> float:
	var d := 999.0
	var p := Vector2(x, z)
	for i in GORGE.size() - 1:
		var a := Vector2(GORGE[i].x, GORGE[i].z)
		var b := Vector2(GORGE[i + 1].x, GORGE[i + 1].z)
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return d

func _trail(x: float, z: float) -> float:
	var d := 99.0
	var p := Vector2(x, z)
	for t in TRAILS:
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(t[0].x, t[0].z), Vector2(t[1].x, t[1].z))))
	return d

func shape(x: float, z: float) -> float:
	var h := 5.0 + big.get_noise_2d(x, z) * 9.0 + small.get_noise_2d(x, z) * 1.3
	h += smoothstep(10.0, -80.0, z) * 5.0
	# Айналаны қоршаған таулар
	var e := maxf(absf(x) / 104.0, maxf((z - 30.0) / 72.0, (-z - 262.0) / 60.0 if z < -262.0 else 0.0))
	var peak := (ridge.get_noise_2d(x, z) * 0.5 + 0.5)
	# Оңтүстік-батыста таулар ашылады: дауыл қабырғасы сол жақтан көрінеді
	var gap := smoothstep(0.55, 0.88, Vector2(x, z - 30.0).normalized().dot(Vector2(-0.75, 0.66)))
	h += smoothstep(0.86, 1.3, e) * (10.0 + peak * 34.0) * (1.0 - gap * 0.93)
	# Көл мен шатқалдың арасындағы жота
	var spine := smoothstep(-40.0, -66.0, z) * smoothstep(-226.0, -206.0, z)
	h += spine * (9.0 + peak * 22.0 + small.get_noise_2d(x * 1.7, z * 1.7) * 3.0)
	for f in FLAT:
		var d := Vector2(x - f[0].x, z - f[0].z).length()
		var soft: float = 16.0 if f[1] > 8.0 else 11.0
		if d < f[1] + soft:
			h = lerpf(f[2] + small.get_noise_2d(x * 1.6, z * 1.6) * 0.45, h, smoothstep(f[1], f[1] + soft, d))
	var gd := gorge_at(x, z)
	if gd < 30.0 and z < -84.0 and z > -240.0:
		var floor_h := lerpf(10.0, 13.0, clampf((-z - 92.0) / 120.0, 0.0, 1.0)) + small.get_noise_2d(x * 3.0, z * 3.0) * 0.35
		var jut := small.get_noise_2d(x * 2.2 + 50.0, z * 2.2) * 2.0
		var wall := smoothstep(3.6 + jut * 0.7, 9.2 + jut, gd)
		# Қабырғасы сатылы: виверндер осы кемерлерге қонады
		var ledge := wall * 3.0
		wall = lerpf(wall, (floorf(ledge) + smoothstep(0.25, 0.75, ledge - floorf(ledge))) / 3.0, 0.75)
		var ends := smoothstep(-86.0, -98.0, z) * smoothstep(-228.0, -208.0, z)
		var top := floor_h + 17.0 + peak * 13.0
		h = lerpf(h, lerpf(floor_h, lerpf(top, maxf(h, top), smoothstep(12.0, 30.0, gd)), wall), ends if gd > 4.0 else 1.0)
	var lx := (x - LAKE.x) / 1.35
	var ld := Vector2(lx, z - LAKE.z).length() + small.get_noise_2d(x, z) * 5.0
	if ld < 58.0:
		h = lerpf(h, 1.1 + small.get_noise_2d(x * 2.0, z * 2.0) * 0.3, (1.0 - smoothstep(34.0, 56.0, ld)) * (1.0 if Vector2(x - HOUSE.x, z - HOUSE.z).length() > 16.0 else 0.0))
		h -= (1.0 - smoothstep(20.0, 37.0, ld)) * 5.5
	var t := _trail(x, z)
	if t < 4.0 and h > 0.6:
		h -= 0.16 * (1.0 - smoothstep(0.6, 2.6, t))
	return h

func paint(x: float, z: float, h: float, steep: float) -> Color:
	var path := 1.0 - smoothstep(0.7, 2.4, _trail(x, z))
	var gd := gorge_at(x, z)
	var deep := 0.0
	if z < -90.0 and z > -220.0:
		deep = 1.0 - smoothstep(3.6, 6.5, gd)
	path = maxf(path, deep * 0.85)
	var sand := 1.0 - smoothstep(0.4, 1.3, h) if z > -40.0 else 0.0
	var rock := maxf(steep, smoothstep(30.0, 44.0, h) * 0.6)
	var thick := (1.0 - path) * (1.0 - rock) * (1.0 - sand * 0.8)
	return Color(path, rock, sand, thick)

func inside(p: Vector3) -> bool:
	return absf(p.x) < 100.0 and p.z < 98.0 and p.z > -300.0

func _woods() -> void:
	var where := FastNoiseLite.new()
	where.seed = 12
	where.frequency = 0.018
	var trees := [[], [], []]
	var rocks := [[], [], []]
	for i in 7000:
		var x := randf_range(-126, 126)
		var z := randf_range(-318, 112)
		var h := shape(x, z)
		if h < 1.4 or _trail(x, z) < 4.5 or gorge_at(x, z) < 11.0:
			continue
		var free := 99.0
		for f in FLAT:
			free = minf(free, Vector2(x - f[0].x, z - f[0].z).length() - f[1])
		if free < 2.0:
			continue
		var n := Vector2(shape(x + 1, z) - shape(x - 1, z), shape(x, z + 1) - shape(x, z - 1)).length() * 0.5
		if where.get_noise_2d(x, z) > 0.12 and n < 1.1 and h < 40.0 and randf() < 0.45:
			var k := randf_range(0.55, 1.35)
			trees[i % 3].append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(k, k * randf_range(0.9, 1.2), k)), Vector3(x, h, z)))
			block(Vector3(x, 0, z), 0.3 * k)
		elif randf() < 0.035 + n * 0.05:
			var k := randf_range(0.3, 1.9) * (1.0 + n * 0.5)
			rocks[i % 3].append(Transform3D(Basis.from_euler(Vector3(randf_range(-0.3, 0.3), randf() * 6, randf_range(-0.3, 0.3))).scaled(Vector3(k * randf_range(0.9, 1.5), k * randf_range(0.6, 1.0), k)), Vector3(x, h + k * 0.12, z)))
			if k > 0.5:
				block(Vector3(x, 0, z), k * 0.9)
	# Көл жағасындағы жылтыр тастар
	for i in 260:
		var a := randf() * TAU
		var r := randf_range(26.0, 42.0)
		var p := Vector3(LAKE.x + cos(a) * r * 1.35, 0, LAKE.z + sin(a) * r)
		var h := shape(p.x, p.z)
		if h > -0.5 and h < 0.7 and _trail(p.x, p.z) > 6.0:
			var k := randf_range(0.12, 0.75)
			rocks[i % 3].append(Transform3D(Basis.from_euler(Vector3(0, randf() * 6, 0)).scaled(Vector3(k * 1.3, k * 0.7, k)), Vector3(p.x, h, p.z)))
			if k > 0.45:
				block(p, k)
	for i in 3:
		many(Land.spruce(50 + i), null, trees[i])
	seed(8)
	for i in 3:
		many(Land.crag(70 + i), Land.surf("rock", Color("b9b4aa"), 0.24, false, 0.5), rocks[i])

func _flowers() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var o := Vector3(randf_range(-0.15, 0.15), 0, randf_range(-0.15, 0.15))
		var h := randf_range(0.3, 0.5)
		for q in 5:
			var a := TAU * q / 5.0
			var b := a + 0.9
			for v in [Vector3(0, h, 0), Vector3(cos(a) * 0.028, h + 0.012, sin(a) * 0.028), Vector3(cos(b) * 0.028, h + 0.012, sin(b) * 0.028)]:
				st.set_color(Color(1, 0, 0))
				st.set_normal(Vector3.UP)
				st.add_vertex(o + v)
	st.index()
	var m := st.commit()
	sow(1500, 78.0, m, {tall = 1.0, root = Color("e8e2d2"), tip = Color("ece6d8"), dry = Color("d8c24e")})
	sow(900, 78.0, m, {tall = 0.9, root = Color("8d86b8"), tip = Color("9a90c4"), dry = Color("b06a86")})

## Алыстағы таулар: аспанға ұласады.
func _backdrop() -> void:
	var n := FastNoiseLite.new()
	n.seed = 5
	n.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	n.fractal_octaves = 5
	n.frequency = 0.0042
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var vs := PackedVector3Array()
	var idx := PackedInt32Array()
	var na := 260
	var nr := 14
	for r in nr:
		var k := 1.0 + r * 0.16
		for a in na:
			var t := TAU * a / na
			var x := cos(t) * 150.0 * k
			var z := sin(t) * 235.0 * k - 105.0
			var up := smoothstep(1.0, 1.7, k) * (1.0 - smoothstep(2.3, 3.0, k) * 0.7)
			# Батыста, дауыл жақта, таулар аласа
			var low := lerpf(0.05, 1.0, smoothstep(-0.95, 0.5, cos(t) - sin(t) * 0.55))
			vs.append(Vector3(x, 2.0 + up * low * (20.0 + (n.get_noise_2d(x, z) * 0.5 + 0.5) * 125.0), z))
			if r < nr - 1:
				var i := r * na + a
				var j := r * na + (a + 1) % na
				idx.append_array([i, i + na, j, j, i + na, j + na])
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_INDEX] = idx
	var st := SurfaceTool.new()
	st.create_from_arrays(arr)
	st.generate_normals()
	var far := Kit.part(self, st.commit(), Land.surf("rock", Color("a4a49a"), 0.018, false, 0.75, 1.0))
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ---------------------------------------------------------------- Қойшының үйі
func _house() -> void:
	var h := Kit.pivot(self, on(HOUSE), Vector3(0, 0, 0))
	var stone := Land.surf("rock", Color("aaa294"), 0.7, false, 0.15)
	var wood := Land.surf("wood", Color("aaa498"), 0.8, true)
	var dark := Land.surf("wood", Color("6d5a48"), 0.8, true)
	seed(21)
	# Қалқаланған тас қабырға: батысқа қараған есігі бар
	var w := 3.6
	var d := 2.7
	for row in 7:
		for side in 4:
			var long := (w if side < 2 else d) * 2.0
			var x := -long / 2.0
			while x < long / 2.0:
				var l := randf_range(0.45, 0.85)
				var c := x + l / 2.0
				var p: Vector3
				match side:
					0: p = Vector3(c, 0, -d)
					1: p = Vector3(c, 0, d)
					2: p = Vector3(w, 0, c)
					3: p = Vector3(-w, 0, c)
				x += l * 0.93
				if side == 3 and absf(c - 0.6) < 0.78:
					continue
				var fallen := row > 4 and side == 0 and c > 0.8
				if fallen:
					continue
				p.y = 0.12 + row * 0.33
				Kit.part(h, Land.crag(200 + (row * 7 + side * 3 + int(x * 5.0)) % 12, 12, 10), stone, p, Vector3(randf_range(-4, 4), (90.0 if side > 1 else 0.0) + randf_range(-6, 6), randf_range(-4, 4)), Vector3(l * 0.66, 0.235, 0.36))
	# Төбесі: бөренелер мен шым
	for i in 9:
		var z := -d - 0.3 + i * (d * 2.0 + 0.6) / 8.0
		for s in [-1, 1]:
			if s == 1 and i < 3:
				continue
			Kit.part(h, Kit.tube([Vector3(0, 3.75, z), Vector3(s * 2.0, 3.1, z), Vector3(s * 4.3, 2.25, z)], 0.085, 0.07, 7), dark)
	Kit.part(h, Kit.tube([Vector3(0, 3.7, -d - 0.6), Vector3(0, 3.62, 0), Vector3(0, 3.72, d + 0.6)], 0.12, 0.12, 8), dark)
	var sod := Land.surf("turf", Color("c9c09a"), 0.5, false, 0.0)
	for s in [-1, 1]:
		var cut := 0.0 if s < 0 else 1.5
		for i in 6:
			var z0 := -d - 0.4 + cut + i * (d * 2.0 + 0.8 - cut) / 6.0
			var dz := (d * 2.0 + 0.8 - cut) / 6.0
			Kit.part(h, Land.crag(300 + i, 14, 16), sod, Vector3(s * 2.2, 3.12 + randf() * 0.05, z0 + dz / 2.0), Vector3(0, 0, -s * 19.0), Vector3(2.45, 0.2, dz * 0.68))
	# Есіктің жақтауы: бой өлшеген сызықтар осында
	var door := Kit.pivot(h, Vector3(-w - 0.12, 0, 0.6))
	for s in [-1, 1]:
		Kit.part(door, Kit.box(0.24, 2.5, 0.2), wood, Vector3(0, 1.2, s * 0.72))
	Kit.part(door, Kit.box(0.28, 0.22, 1.9), wood, Vector3(0, 2.5, 0))
	Kit.part(door, Kit.box(0.05, 2.15, 1.15), dark, Vector3(0.62, 1.08, 0.42), Vector3(0, 62, 0))
	Kit.part(h, Kit.box(6.6, 2.4, 4.8), Kit.mat(Color("0b0908"), 0.0, 0.0), Vector3(0.35, 1.25, 0))
	notches = Kit.pivot(door, Vector3(-0.122, 0, -0.72))
	Kit.lamp(door, Color("d5dbe2"), 0.55, 3.2, Vector3(-1.3, 1.9, -0.6))
	var cut_m := Kit.mat(Color("d9c29a"), 0.05, 0.0)
	# Баланікі: ұсақ, түзу сызықтар
	for i in 6:
		Kit.part(notches, Kit.box(0.012, 0.012, 0.11 - i * 0.006), cut_m, Vector3(0, 0.82 + i * 0.085 + (0.02 if i == 3 else 0.0), 0.02), Vector3(randf_range(-6, 6), 0, 0))
	# Айдаһардікі: үш тырнақтың ізі, бара-бара жоғарылайды
	for i in 5:
		for c in 3:
			Kit.part(notches, Kit.box(0.014, 0.018, 0.17), cut_m, Vector3(0, 0.55 + i * i * 0.1 + c * 0.034, -0.01), Vector3(-14, 0, 0))
	Kit.part(h, Kit.box(0.9, 0.12, 1.5), stone, Vector3(-w - 0.55, 0.02, 0.6))
	for q in [[Vector3(-1.6, 0, 0), 3.0], [Vector3(1.6, 0, 0), 3.0], [Vector3(0, 0, 0), 3.0]]:
		block(HOUSE + q[0], q[1])
	# Қора: құлаған шарбақ
	for i in 13:
		var a := -0.5 + i * 0.2
		var p := on(HOUSE + Vector3(1.0 + sin(a) * 11.0, 0, 3.0 + cos(a) * 10.0))
		var lean := randf_range(-14, 14)
		Kit.part(self, Kit.cone(0.06, 0.08, 1.5, 7), dark, p + Vector3(0, 0.55, 0), Vector3(lean, randf() * 90, randf_range(-12, 12)))
		if i % 3 != 1:
			Kit.part(self, Kit.tube([p + Vector3(0, 0.85, 0), p + Vector3(randf_range(1.0, 1.9), randf_range(0.05, 0.8), randf_range(-1.2, 0.2))], 0.045, 0.04, 6), dark)
	# Астау мен сынған арба дөңгелегі
	Kit.part(self, Kit.box(2.2, 0.4, 0.6), dark, on(HOUSE + Vector3(-5.6, 0, 5.4)) + Vector3(0, 0.2, 0), Vector3(3, 32, 2))
	block(HOUSE + Vector3(-5.6, 0, 5.4), 0.8)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.5
	ring.outer_radius = 0.6
	Kit.part(self, ring, dark, on(HOUSE + Vector3(-3.9, 0, -2.2)) + Vector3(0.05, 0.5, 0), Vector3(0, 0, 74))

# ---------------------------------------------------------------- Үңгірдің аузы
func _mouth() -> void:
	var c := on(MOUTH) + Vector3(0, 0, -4)
	var m := Land.surf("rock", Color("a9a49a"), 0.16, false, 0.55)
	seed(14)
	for i in 11:
		var a := PI * i / 10.0
		Kit.part(self, Land.crag(400 + i, 10, 22), m, c + Vector3(cos(a) * 4.6, sin(a) * 4.9 - 0.4, -0.5 + (i % 2) * 0.9), Vector3(randf() * 40, randf() * 360, randf() * 40), Vector3.ONE * randf_range(1.8, 2.7))
	for i in 7:
		Kit.part(self, Land.crag(430 + i, 9, 22), m, c + Vector3(randf_range(-7, 7), 5.5 + randf() * 3.5, -4.0 - randf() * 3.0), Vector3(randf() * 40, randf() * 360, 0), Vector3(4.2, 3.2, 3.6))
	Kit.part(self, Kit.ball(3.9), Kit.mat(Color("040405"), 0.0, 0.0), c + Vector3(0, 1.4, -2.4), Vector3.ZERO, Vector3(1, 1, 0.5))
	cave_glow = Kit.lamp(self, Color("ff8a3c"), 0.0, 9, c + Vector3(0, 1.8, 1.2))
	for s in [-1, 1]:
		block(MOUTH + Vector3(s * 4.8, 0, -4), 2.4)
	block(MOUTH + Vector3(0, 0, -7.6), 3.4)

# ---------------------------------------------------------------- Шатқал
## Қабырғадағы тегіс кемер: жолдан көрінетін биіктікте.
func _ledge(z: float, side: float) -> Vector3:
	var mid := trail_at(z)
	var floor_y: float = ground(mid.x, z)
	var best := mid + Vector3(side * 9.0, 0, 0)
	var score := 99.0
	for dz in range(-6, 7, 2):
		var m := trail_at(z + dz)
		for i in 44:
			var p := m + Vector3(side * (4.5 + i * 0.25), 0, 0)
			var up: float = ground(p.x, p.z) - floor_y
			if up < 4.0 or up > 12.0:
				continue
			var slope := absf(ground(p.x + 0.9, p.z) - ground(p.x - 0.9, p.z)) + absf(up - 7.0) * 0.12
			if slope < score:
				score = slope
				best = p
	return best

static func trail_at(z: float) -> Vector3:
	for i in range(1, GORGE.size()):
		var a: Vector3 = GORGE[i - 1]
		var b: Vector3 = GORGE[i]
		if z <= a.z and z >= b.z:
			return a.lerp(b, (a.z - z) / (a.z - b.z))
	return GORGE[0]

## Кемердің алды ашық тұруы керек: виверн жолдан көрінсін.
func _hides_post(p: Vector3, k: float) -> bool:
	for q: Vector3 in posts:
		var m := trail_at(q.z)
		if p.distance_to(Vector3(q.x, p.y, q.z)) < k + 2.6 or Geometry3D.get_closest_point_to_segment(Vector3(p.x, 0, p.z), Kit.flat(m) + Vector3(0, 0, 9), Kit.flat(q)).distance_to(Vector3(p.x, 0, p.z)) < k + 1.2:
			return true
	return false

func _gorge() -> void:
	seed(17)
	var big_r := [[], [], []]
	for i in 260:
		var u := randf() * (GORGE.size() - 1.0)
		var a: Vector3 = GORGE[int(u)].lerp(GORGE[int(u) + 1], fmod(u, 1.0))
		var side := randf() * TAU
		var p := a + Vector3(cos(side), 0, sin(side)) * randf_range(5.2, 11.0)
		var gd := gorge_at(p.x, p.z)
		if gd < 4.9 or gd > 7.6 or p.z > -90.0 or p.z < -214.0:
			continue
		var k := randf_range(0.6, 2.4) * (0.7 if gd < 6.0 else 1.25)
		if _hides_post(p, k):
			continue
		big_r[i % 3].append(Transform3D(Basis.from_euler(Vector3(randf_range(-0.5, 0.5), randf() * 6, randf_range(-0.5, 0.5))).scaled(Vector3(k, k * randf_range(0.8, 1.7), k)), Vector3(p.x, minf(ground(p.x, p.z), ground(a.x, a.z) + 2.5) + k * 0.05, p.z)))
		if gd < 8.0:
			block(p, k * 0.85)
	# Қабырғадан шығып тұрған жартастар
	for i in 420:
		var u := randf() * (GORGE.size() - 1.0)
		var a: Vector3 = GORGE[int(u)].lerp(GORGE[int(u) + 1], fmod(u, 1.0))
		var dir := (GORGE[int(u) + 1] - GORGE[int(u)] as Vector3).normalized().cross(Vector3.UP) * (1.0 if i % 2 else -1.0)
		var p := a + dir * randf_range(7.4, 10.5)
		if p.z > -96.0 or p.z < -212.0 or gorge_at(p.x, p.z) < 6.8:
			continue
		var k := randf_range(1.5, 3.4)
		if _hides_post(p, k):
			continue
		var y := lerpf(ground(a.x, a.z), ground(p.x, p.z), randf_range(0.15, 1.0))
		big_r[i % 3].append(Transform3D(Basis.from_euler(Vector3(randf_range(-0.4, 0.4), randf() * 6, randf_range(-0.4, 0.4))).scaled(Vector3(k, k * randf_range(1.0, 1.9), k)), Vector3(p.x, y - k * 0.4, p.z)))
	for i in 3:
		many(Land.crag(90 + i, 8, 24), Land.surf("rock", Color("a8a197"), 0.2, false, 0.35), big_r[i])
	# Сырғымалы қиыршық тас
	var bits := []
	for s: Vector3 in SCREE:
		for i in 90:
			var a := randf() * TAU
			var r := sqrt(randf()) * 2.1
			var p := s + Vector3(cos(a) * r, 0, sin(a) * r)
			var k := randf_range(0.05, 0.17)
			bits.append(Transform3D(Basis.from_euler(Vector3(randf() * 6, randf() * 6, 0)).scaled(Vector3(k * 1.4, k * 0.8, k)), Vector3(p.x, shape(p.x, p.z) + k * 0.3, p.z)))
	many(Land.crag(97, 9, 9), Land.surf("rock", Color("d6cfc2"), 0.9, false, 0.0), bits)
	# Виверндер ұстаған аңның сүйектері
	var bone := Land.surf("sand", Color("e9e2d2"), 1.4, true, 0.0, 0.5)
	for q in [Vector3(10, 0, -119), Vector3(21, 0, -147), Vector3(9, 0, -181)]:
		var n := Kit.pivot(self, on(q), Vector3(0, randf() * 360, 0))
		for i in 6:
			Kit.part(n, Kit.tube([Vector3(0, 0.02, i * 0.2), Vector3(0.26, 0.24, i * 0.2 + 0.03), Vector3(0.36, 0.5 - i * 0.05, i * 0.2 + 0.08)], 0.026, 0.012, 6), bone)
			if i % 2:
				Kit.part(n, Kit.tube([Vector3(0, 0.02, i * 0.2), Vector3(-0.3, 0.12, i * 0.2 + 0.05), Vector3(-0.52, 0.04, i * 0.2 + 0.08)], 0.026, 0.012, 6), bone)
		Kit.part(n, Land.crag(99, 7, 12), bone, Vector3(0.1, 0.12, 1.55), Vector3(0, 30, 0), Vector3(0.15, 0.14, 0.27))

func on_scree(p: Vector3) -> bool:
	for s: Vector3 in SCREE:
		if Kit.flat(p - s).length() < 1.9:
			return true
	return false
