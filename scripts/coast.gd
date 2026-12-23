class_name Coast extends Land
## Желтабан жағасы: сынған кеме, сары дала, дауылдың арғы беті.

const LAND_AT := Vector3(-24, 0, 3)
const FIGHT := Vector3(2, 0, -1)
const SHIP := Vector3(15, 0, 9)
const CAMP := Vector3(-13, 0, -27)
var fire: Node3D
var fire_lamp: OmniLight3D

func _init(game) -> void:
	kind = "coast"
	g = game
	ox = -120.0
	oz = -170.0
	nx = 121
	nz = 121
	_noise(77)
	build()
	ground_mat.set_shader_parameter("turf_tint", Vector3(1.75, 1.45, 0.85))
	ground_mat.set_shader_parameter("dry_tint", Vector3(2.3, 1.85, 1.1))
	seed(3)
	pool(Vector3(0, 0, 170), Vector2(900, 420), {swell = 0.16, chop = 0.5, foam = 1.0, shallow = Color("52675f"), deep = Color("0c2029")}, 150)
	_rocks()
	_wreck()
	_camp()
	sow(36000, 78.0, Land.tuft(8, 0.2, 0.55, 0.011, 0.22), {tall = 1.0, root = Color("4a4022"), tip = Color("b39f5c"), dry = Color("d9c488"), wind = 1.5})
	sow(6000, 78.0, Land.tuft(12, 0.6, 1.0, 0.007, 0.15), {tall = 1.0, root = Color("6b5a34"), tip = Color("d8c794"), dry = Color("efe4c2"), wind = 2.0})
	evening(0.0)

## 0: түстен кейін, 1: күн батқаннан кейінгі от.
func evening(k: float) -> void:
	if k < 0.5:
		light({sun = Vector3(-0.8, 0.3, 0.35), tint = Color("ffd9ab"), power = 1.9, ambient = 0.9, fog = Color("b7b0a2"), thick = 0.0024, mist = 0.05, exposure = 1.1, color = 1.02,
			sky = {zenith = Color("6d8ba2"), low = Color("d2c6b2"), warm = Color("ffc184"), cover = 0.46, storm = 1.0, storm_from = Vector3(0.1, 0, 1), ring = 0.0}})
	else:
		light({sun = Vector3(-0.9, 0.045, 0.25), tint = Color("ff8f5a"), power = 0.55, ambient = 0.5, fog = Color("5b5560"), thick = 0.003, mist = 0.08, exposure = 1.35, color = 1.0,
			sky = {zenith = Color("1d2a42"), low = Color("6d5f68"), warm = Color("ff8a55"), cover = 0.4, storm = 1.0, storm_from = Vector3(0.1, 0, 1), ring = 0.0, stars = 0.8}})

func shape(x: float, z: float) -> float:
	var line := big.get_noise_2d(x * 1.6, 40.0) * 9.0
	var d := z - 14.0 - line                      # жағадан қашықтық
	var h := lerpf(3.4, -5.0, smoothstep(-22.0, 26.0, d))
	h += smoothstep(-14.0, -60.0, d) * (4.0 + big.get_noise_2d(x, z) * 9.0 + small.get_noise_2d(x, z) * 0.8)
	h += small.get_noise_2d(x * 2.0, z * 2.0) * 0.22
	h += smoothstep(-90.0, -165.0, z) * (8.0 + ridge.get_noise_2d(x, z) * 6.0)
	var c := Vector2(x - CAMP.x, z - CAMP.z).length()
	return lerpf(4.6, h, smoothstep(6.0, 17.0, c))

func paint(x: float, z: float, h: float, steep: float) -> Color:
	var sand := 1.0 - smoothstep(1.7, 3.3, h + small.get_noise_2d(x * 2.0, z * 2.0) * 1.4)
	var c := 1.0 - smoothstep(1.6, 3.6, Vector2(x - CAMP.x, z - CAMP.z).length())
	return Color(c, steep * 0.8, sand, (1.0 - sand) * (1.0 - c) * (1.0 - steep))

func inside(p: Vector3) -> bool:
	return Vector2(p.x, p.z + 8.0).length() < 52.0

func _rocks() -> void:
	var xs := [[], [], []]
	for i in 420:
		var x := randf_range(-110, 110)
		var z := randf_range(-150, 26)
		var h := shape(x, z)
		if h < -0.8 or Vector2(x - FIGHT.x, z - FIGHT.z).length() < 14.0 or Vector2(x - CAMP.x, z - CAMP.z).length() < 6.0 or Vector2(x - LAND_AT.x, z - LAND_AT.z).length() < 7.0:
			continue
		var k := randf_range(0.15, 1.3) * (1.5 if h < 1.2 else 1.0)
		if randf() < 0.5:
			continue
		xs[i % 3].append(Transform3D(Basis.from_euler(Vector3(0, randf() * 6, 0)).scaled(Vector3(k * 1.4, k * 0.75, k)), Vector3(x, h + k * 0.08, z)))
		if k > 0.45:
			block(Vector3(x, 0, z), k)
	for i in 3:
		many(Land.crag(700 + i), Land.surf("rock", Color("b3a896"), 0.24, false, 0.12), xs[i])

## Кеменің қаңқасы: қабырғалары мен тақтайлары. Батқандары да осы.
static func hull(parent: Node3D, wood: Material, sd := 1) -> Node3D:
	var n := Kit.pivot(parent)
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var rib := func(u: float, a: float) -> Vector3:
		var w := sin(clampf(u * 0.86 + 0.13, 0, 1) * PI) ** 0.62 * 2.3
		var low := 0.25 + pow(absf(u * 2.0 - 1.0), 3.0) * 1.5
		return Vector3(sin(a) * w, low + (1.0 - cos(a)) * 1.55, (u - 0.5) * 15.0)
	for i in 15:
		var u := i / 14.0
		for s in [-1, 1]:
			var full := 1.62 if rng.randf() > 0.3 else rng.randf_range(0.9, 1.4)
			var pts := []
			for k in 9:
				pts.append(rib.call(u, s * full * k / 8.0))
			Kit.part(n, Kit.tube(pts, 0.11, 0.075, 6), wood)
	var keel := []
	for i in 12:
		keel.append(rib.call(i / 11.0, 0.0) - Vector3(0, 0.12, 0))
	Kit.part(n, Kit.tube(keel, 0.16, 0.14, 7), wood)
	for s in [-1, 1]:
		for r in 11:
			var a: float = s * (0.12 + r * 0.142)
			var i := 0
			while i < 13:
				var run := rng.randi_range(2, 5)
				if rng.randf() < 0.24 + (0.25 if r > 7 else 0.0):
					i += 1
					continue
				for k in run:
					if i + k > 13:
						break
					var p: Vector3 = rib.call((i + k) / 14.0, a)
					var q: Vector3 = rib.call((i + k + 1) / 14.0, a)
					var up: Vector3 = rib.call((i + k) / 14.0, a + s * 0.135)
					var up2: Vector3 = rib.call((i + k + 1) / 14.0, a + s * 0.135)
					Kit.part(n, Kit.tris([p, q, up, q, up2, up]), wood)
				i += run
	Land.fuse(n, wood)
	return n

func _wreck() -> void:
	var wood := Land.surf("wood", Color("8d7a66"), 0.55, true)
	var h := Coast.hull(self, wood, 4)
	h.position = on(SHIP) + Vector3(0, -0.5, 0)
	h.rotation_degrees = Vector3(-4, 62, 24)
	for i in range(-5, 6, 2):
		block(SHIP + Vector3(sin(deg_to_rad(62.0)), 0, cos(deg_to_rad(62.0))) * i, 1.7)
	var mast := Kit.pivot(self, on(SHIP + Vector3(-4, 0, -4)) + Vector3(0, 0.25, 0), Vector3(0, 34, 0))
	Kit.part(mast, Kit.tube([Vector3(-4.5, 0, 0), Vector3(0, 0.12, 0), Vector3(4.6, 0.55, 0.1)], 0.16, 0.09, 9), wood)
	Kit.part(mast, Kit.tube([Vector3(2.0, 0.4, -2.2), Vector3(2.1, 0.45, 0), Vector3(2.2, 0.1, 2.0)], 0.07, 0.06, 7), wood)
	# Жыртылған желкен
	var sail := StandardMaterial3D.new()
	sail.albedo_color = Color("a89a82")
	sail.albedo_texture = pic("wood_c.jpg")
	sail.uv1_triplanar = true
	sail.uv1_scale = Vector3.ONE * 0.3
	sail.albedo_color = Color("ffeccd")
	sail.roughness = 1.0
	sail.cull_mode = BaseMaterial3D.CULL_DISABLED
	sail.backlight_enabled = true
	sail.backlight = Color("4d4436")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wn := FastNoiseLite.new()
	wn.frequency = 0.35
	var v := func(i: int, j: int) -> Vector3:
		var p := Vector3(1.0 + i * 0.28, 0, -1.9 + j * 0.28)
		return p + Vector3(0, 0.12 + maxf(0.0, 0.42 - p.x * 0.05) * (0.5 + wn.get_noise_2d(i * 1.0, j * 1.0)) + (0.3 if j < 3 else 0.0), 0)
	for i in 13:
		for j in 13:
			if wn.get_noise_2d(i * 2.0 + 30.0, j * 2.0) > 0.28 or (j > 10 and i % 3 == 0):
				continue
			for q in [v.call(i, j), v.call(i + 1, j), v.call(i, j + 1), v.call(i + 1, j), v.call(i + 1, j + 1), v.call(i, j + 1)]:
				st.add_vertex(q)
	st.generate_normals()
	Kit.part(mast, st.commit(), sail)
	# Шашылған тақтай, бөшке
	for i in 34:
		var p := SHIP + Vector3(randf_range(-19, 5), 0, randf_range(-9, 4))
		if Vector2(p.x - FIGHT.x, p.z - FIGHT.z).length() < 4.0:
			continue
		Kit.part(self, Kit.box(randf_range(0.7, 2.3), 0.05, randf_range(0.14, 0.26)), wood, on(p) + Vector3(0, 0.05, 0), Vector3(randf_range(-7, 7), randf() * 360, randf_range(-7, 7)))
	for q in [Vector3(4, 0, 6), Vector3(-9, 0, 6.5), Vector3(8, 0, -7)]:
		var b := Kit.pivot(self, on(q) + Vector3(0, 0.36, 0), Vector3(90, randf() * 360, 0))
		Kit.part(b, Kit.tube([Vector3(0, -0.5, 0), Vector3(0, -0.2, 0), Vector3(0, 0.2, 0), Vector3(0, 0.5, 0)], 0.34, 0.34, 14), wood)
		for y in [-0.3, 0.3]:
			Kit.part(b, Kit.cone(0.355, 0.355, 0.06, 14), Kit.mat(Color("3a3632"), 0.0, 0.0), Vector3(0, y, 0))
		block(q, 0.4)

func _camp() -> void:
	fire = Kit.pivot(self, on(CAMP))
	var wood := Land.surf("wood", Color("7a6857"), 1.2, true)
	seed(2)
	for i in 6:
		Kit.part(fire, Kit.cone(0.045, 0.07, 0.95, 7), wood, Vector3(0, 0.16, 0), Vector3(72, i * 60, 0))
	for i in 10:
		var a := TAU * i / 10.0
		Kit.part(fire, Land.crag(720 + i % 5, 8, 10), Land.surf("rock", Color("a39a8c"), 0.8), Vector3(cos(a) * 0.75, 0.04, sin(a) * 0.75), Vector3(randf() * 60, randf() * 360, 0), Vector3.ONE * randf_range(0.14, 0.24))
	Kit.sparks(fire, Color(1.0, 0.62, 0.22, 0.85), 80, 0.85, 0.12, {speed = 2.3, radius = 0.2, spread = 12.0, pos = Vector3(0, 0.2, 0), to = Color(0.75, 0.1, 0.02)})
	Kit.sparks(fire, Color(1.0, 0.7, 0.3), 16, 2.8, 0.014, {speed = 2.0, radius = 0.3, spread = 28.0, pos = Vector3(0, 0.5, 0), to = Color(1, 0.2, 0.05)})
	fire_lamp = Kit.lamp(fire, Color("ff9444"), 4.2, 14, Vector3(0, 1.2, 0))
	fire_lamp.shadow_enabled = true
	fire.hide()
	for s in [-1, 1]:
		var l := Kit.pivot(self, on(CAMP + Vector3(s * 1.9, 0, 0.3)) + Vector3(0, 0.17, 0), Vector3(0, s * 16, 0))
		Kit.part(l, Kit.tube([Vector3(0, 0, -0.9), Vector3(0.03, 0.02, 0), Vector3(0, 0, 0.9)], 0.2, 0.17, 10), wood)

func _process(dt: float) -> void:
	super(dt)
	if fire.visible:
		fire_lamp.light_energy = 4.2 + sin(g.time * 11.0) * 0.4 + sin(g.time * 17.0) * 0.3
