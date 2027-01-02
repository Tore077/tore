class_name Valley extends Node3D
## Ашық аңғар. Оқиға орындары осында, қай ретпен барарыңды ойыншы шешеді.

const START := Vector3(0, 0, 100)
const AMBUSH := Vector3(4, 0, 72)
const CROSS := Vector3(8, 0, 46)
const CAMP := Vector3(-62, 0, 36)
const LAKE := Vector3(66, 0, 18)
const WOLF := Vector3(50, 0, -54)
const HAND := Vector3(-58, 0, -36)
const GIANT := Vector3(-82, 0, -40)
const GATE := Vector3(0, 0, -91)
const ARENA := Vector3(0, 0, -116)
const AUYL := Vector3(56, 0, 74)
const GROVE := Vector3(-40, 0, -78)
const SMITH := Vector3(38, 0, -84)
const AR := 17.0
const NESTS := {"ice": Vector3(84, 0, -34), "stone": Vector3(-30, 0, -50), "wood": Vector3(-66, 0, 80), "sand": Vector3(10, 0, 0)}
const FIRES := [Vector3(8, 0, 46), Vector3(22, 0, -26), Vector3(-6, 0, -74), Vector3(52.8, 0, 74)]
const PATROLS := [Vector3(34, 0, 44), Vector3(-34, 0, -4), Vector3(28, 0, -6)]
const PLACES := {"camp": CAMP, "lake": LAKE, "wolf": WOLF, "giant": HAND, "gate": GATE, "auyl": AUYL, "grove": GROVE, "smith": SMITH, "ice": NESTS.ice, "stone": NESTS.stone, "wood": NESTS.wood}
# [орын, радиус, биіктік]
const FLAT := [[START, 9.0, 3.0], [AMBUSH, 13.0, 2.0], [CROSS, 7.0, 1.5], [CAMP, 14.0, 4.0], [LAKE, 21.0, 0.0], [WOLF, 11.0, 6.0], [AUYL, 17.0, 3.0], [GROVE, 11.0, 6.0], [SMITH, 8.0, 5.0], [NESTS.ice, 8.0, 10.0], [NESTS.stone, 7.0, 9.0], [NESTS.wood, 8.0, 5.0], [HAND, 10.0, 7.0], [GIANT, 13.0, 7.0], [GATE, 7.0, 4.0], [ARENA, 19.0, 4.0], [Vector3(22, 0, -26), 5.0, 3.0], [Vector3(-6, 0, -74), 5.0, 4.0]]
const TRAILS := [[START, AMBUSH], [AMBUSH, CROSS], [CROSS, Vector3(-28, 0, 44)], [Vector3(-28, 0, 44), CAMP], [CROSS, Vector3(34, 0, 32)], [Vector3(34, 0, 32), LAKE], [CROSS, Vector3(2, 0, 8)], [Vector3(2, 0, 8), Vector3(22, 0, -26)], [Vector3(22, 0, -26), WOLF], [Vector3(2, 0, 8), Vector3(-34, 0, -14)], [Vector3(-34, 0, -14), HAND], [Vector3(22, 0, -26), Vector3(-6, 0, -74)], [Vector3(-6, 0, -74), GATE], [GATE, ARENA], [AMBUSH, AUYL], [AUYL, Vector3(34, 0, 32)], [Vector3(-6, 0, -74), GROVE], [Vector3(-6, 0, -74), SMITH], [SMITH, WOLF]]

const GX := 124
const GZ := 146
const GS := 2.5
const GO := Vector2(-155.0, -192.0)
var kind := "valley"
var hs := PackedFloat32Array()
var g
var big := FastNoiseLite.new()
var small := FastNoiseLite.new()
var solid := {}
var crowns := {}     # ағаштардың басы: камера ішіне кірмеуі үшін
var giant: Folk.Giant
var gnome: Folk.Gnome
var cage: Node3D
var snow: CPUParticles3D
var gate_open := false
var seal: Node3D
var runes := []
var chart: ImageTexture
var arms := []       # кракеннің қармалауыштары
var zones := {}      # орын аты -> соған тиесілі түйіндер (Unreal-ға шығару үшін)

func _edge(x: float, z: float) -> float:
	return Vector2(x / 108.0, (z + 8.0) / 142.0).length()

func _trail(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var d := 99.0
	for t in TRAILS:
		var a := Vector2(t[0].x, t[0].z)
		var b := Vector2(t[1].x, t[1].z)
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return d

func land(x: float, z: float) -> float:
	var e := _edge(x, z)
	var h := 4.0 + big.get_noise_2d(x, z) * 11.0 + small.get_noise_2d(x, z) * 1.6
	h += smoothstep(0.84, 1.2, e) * 34.0
	for f in FLAT:
		var d := Vector2(x - f[0].x, z - f[0].z).length()
		if d < f[1] + 16.0:
			h = lerpf(f[2] + small.get_noise_2d(x * 2.0, z * 2.0) * 0.25, h, smoothstep(f[1], f[1] + 16.0, d))
	var a := Vector2(x - ARENA.x, z - ARENA.z).length()
	if a < 40.0:
		var door := 1.0 - smoothstep(3.5, 9.0, absf(x)) if z > ARENA.z else 0.0
		h += smoothstep(17.5, 25.0, a) * (1.0 - smoothstep(27.0, 40.0, a)) * 11.0 * (1.0 - door)
	var l := Vector2(x - LAKE.x, z - LAKE.z).length()
	h -= (1.0 - smoothstep(13.0, 21.0, l)) * 1.5
	return h

## Дайын тордан биіктік: land() баяу, ал бұл әр кадрда жүздеген рет шақырылады.
func ground(x: float, z: float) -> float:
	var u := clampf((x - GO.x) / GS, 0.0, GX - 1.001)
	var v := clampf((z - GO.y) / GS, 0.0, GZ - 1.001)
	var i := int(v) * GX + int(u)
	var a := u - int(u)
	var b := v - int(v)
	if a + b < 1.0:
		return hs[i] + (hs[i + 1] - hs[i]) * a + (hs[i + GX] - hs[i]) * b
	return hs[i + GX + 1] + (hs[i + GX] - hs[i + GX + 1]) * (1.0 - a) + (hs[i + 1] - hs[i + GX + 1]) * (1.0 - b)

func height(p: Vector3) -> float:
	var h := ground(p.x, p.z)
	return maxf(h, 0.0) if Kit.flat(p - LAKE).length() < 22.0 else h

func clear_at(p: Vector3) -> bool:
	if _edge(p.x, p.z) > 0.93:
		return false
	var a := Kit.flat(p - ARENA).length()
	if a > AR + 0.5 and a < 30.0 and not (p.z > ARENA.z and absf(p.x) < 3.9):
		return false
	if not gate_open and absf(p.z - GATE.z) < 1.0 and absf(p.x) < 8.0:
		return false
	if cage and Kit.flat(p - cage.position).length() < 1.5:
		return false
	for s in solid.get(Vector2i(floori(p.x / 6.0), floori(p.z / 6.0)), []):
		if Vector2(p.x - s.x, p.z - s.y).length() < s.z:
			return false
	var dx := ground(p.x + 0.5, p.z) - ground(p.x - 0.5, p.z)
	var dz := ground(p.x, p.z + 0.5) - ground(p.x, p.z - 0.5)
	return dx * dx + dz * dz < 1.6

func in_arena(p: Vector3) -> bool:
	return Kit.flat(p - ARENA).length() < AR - 1.0

func camera(p: Vector3) -> Vector3:
	return Vector3(p.x, maxf(p.y, height(p) + 0.45), p.z)

## Камера сабының ұзындығы: бірінші ағашқа не тасқа дейін.
func boom(from: Vector3, to: Vector3) -> float:
	for i in range(3, 11):
		var u := i / 10.0
		var p := from.lerp(to, u)
		var k := Vector2i(floori(p.x / 6.0), floori(p.z / 6.0))
		for c in crowns.get(k, []) + solid.get(k, []):
			if Vector2(p.x - c.x, p.z - c.y).length() < c.z:
				return maxf(u - 0.12, 0.22)
	return 1.0

func on(p: Vector3) -> Vector3:
	return Vector3(p.x, height(p), p.z)

func block(p: Vector3, r: float) -> void:
	for ix in range(floori((p.x - r) / 6.0), floori((p.x + r) / 6.0) + 1):
		for iz in range(floori((p.z - r) / 6.0), floori((p.z + r) / 6.0) + 1):
			var k := Vector2i(ix, iz)
			if not solid.has(k):
				solid[k] = []
			solid[k].append(Vector3(p.x, p.z, r + 0.35))

func _init(game) -> void:
	g = game
	seed(11)
	big.seed = 21
	big.frequency = 0.011
	small.seed = 4
	small.frequency = 0.05
	_ground()
	_mountains()
	_forest()
	_zone("mouth", _mouth)
	_zone("lake", _lake)
	_zone("camp", _camp)
	_zone("stones", _stones)
	_zone("gate", _gate.bind(on(GATE)))
	giant = Folk.Giant.new(g)
	giant.position = Vector3(GIANT.x, 5, GIANT.z)
	giant.rotation_degrees.y = 82
	add_child(giant)
	block(GIANT, 14.0)
	add_child(Folk.Griffin.new(g, Vector3(0, 40, -10)))
	for f in FIRES:
		_fire(on(f + Vector3(3.2, 0, 0)))
	_zone("auyl", _auyl)
	_zone("grove", _grove)
	_zone("smith", _smithy)
	_nests()
	_zone("arena", _ring)
	_zone("ribbon", _ribbon.bind(on(CROSS + Vector3(-5, 0, -3))))
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0 + PI / 2
		if absf(wrapf(a - PI / 2, -PI, PI)) > 0.35:
			_zone("arena", _balbal.bind(ARENA + Vector3(cos(a) * (AR + 0.6), 0, sin(a) * (AR + 0.6)), a))
	snow = Kit.sparks(self, Color(0.85, 0.92, 1.0, 0.8), 900, 6.0, 0.022, {area = Vector3(18, 7, 18), dir = Vector3(1, -1, 0.2), speed = 2.4, spread = 20.0, add = false, gravity = Vector3(0.3, -0.35, 0)})
	snow.preprocess = 5.0

func _zone(id: String, make: Callable) -> void:
	var from := get_child_count()
	make.call()
	zones[id] = zones.get(id, []) + get_children().slice(from)

func _process(_dt: float) -> void:
	snow.global_position = g.cam.global_position + Vector3(-3, 4, 0)

func _ground() -> void:
	var s := GS
	var nx := GX
	var nz := GZ
	var ox := GO.x
	var oz := GO.y
	hs.resize(nx * nz)
	for iz in nz:
		for ix in nx:
			hs[iz * nx + ix] = land(ox + ix * s, oz + iz * s)
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	var idx := PackedInt32Array()
	var img := Image.create(nx, nz, false, Image.FORMAT_RGB8)
	for iz in nz:
		for ix in nx:
			var x := ox + ix * s
			var z := oz + iz * s
			var i := iz * nx + ix
			var l := hs[i - 1] if ix > 0 else hs[i]
			var r := hs[i + 1] if ix < nx - 1 else hs[i]
			var u := hs[i - nx] if iz > 0 else hs[i]
			var d := hs[i + nx] if iz < nz - 1 else hs[i]
			var n := Vector3(l - r, 2.0 * s, u - d).normalized()
			var t := _trail(x, z)
			vs.append(Vector3(x, hs[i], z))
			ns.append(n)
			cs.append(Color(1.0 - smoothstep(1.2, 4.6, t), 1.0 - smoothstep(0.66, 0.84, n.y), 0))
			var c := Color("d9c7a2").lerp(Color("8d7350"), clampf((hs[i] - 2.0) / 26.0, 0, 1)) * (0.72 + 0.4 * n.dot(Vector3(-0.6, 0.6, -0.5)))
			if t < 2.4: c = Color("6b4a2e")
			if Vector2(x - LAKE.x, z - LAKE.z).length() < 19.0: c = Color("7f9aa6")
			img.set_pixel(ix, iz, c)
			if ix < nx - 1 and iz < nz - 1:
				idx.append_array([i, i + 1, i + nx, i + nx, i + 1, i + nx + 1])
	chart = ImageTexture.create_from_image(img)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_COLOR] = cs
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ground.gdshader")
	m.set_shader_parameter("grain", Kit.grain())
	m.set_shader_parameter("relief", Kit.grain(true))
	Kit.part(self, mesh, m)

## Әлем нүктесі -> картадағы 0..1 орын.
static func on_chart(p: Vector3) -> Vector2:
	return Vector2((p.x + 155.0) / 310.0, (p.z + 192.0) / 365.0)

func _mountains() -> void:
	var n := FastNoiseLite.new()
	n.seed = 8
	n.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	n.fractal_octaves = 5
	n.frequency = 0.0085
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var vs := PackedVector3Array()
	var idx := PackedInt32Array()
	var na := 200
	var nr := 26
	for r in nr:
		var k := 1.02 + r * 0.055
		for a in na:
			var t := TAU * a / na
			var x := cos(t) * 108.0 * k
			var z := sin(t) * 142.0 * k - 8.0
			var rise := smoothstep(1.02, 1.75, k)
			var peak := (n.get_noise_2d(x, z) * 0.5 + 0.5) * 92.0 + 14.0
			vs.append(Vector3(x, lerpf(land(x, z) - 5.0, peak, rise) - smoothstep(1.9, 2.4, k) * 60.0, z))
			if r < nr - 1:
				var i := r * na + a
				var j := r * na + (a + 1) % na
				idx.append_array([i, i + na, j, j, i + na, j + na])
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_INDEX] = idx
	var st := SurfaceTool.new()
	st.create_from_arrays(arr)
	st.generate_normals()
	Kit.part(self, st.commit(), Kit.rock(Color("56607e"), Color("272d42"), 1.0, 0.03, 5.0))

func _pine(sd: int) -> ArrayMesh:
	seed(sd)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tall := randf_range(6.0, 8.0)
	var bark := Color("33241f")
	for i in 7:
		var a := TAU * i / 7.0
		var b := TAU * (i + 1) / 7.0
		var p := [Vector3(cos(a) * 0.24, -0.6, sin(a) * 0.24), Vector3(cos(b) * 0.24, -0.6, sin(b) * 0.24), Vector3(cos(a) * 0.05, tall * 0.9, sin(a) * 0.05), Vector3(cos(b) * 0.05, tall * 0.9, sin(b) * 0.05)]
		st.set_color(bark)
		for k in [0, 2, 1, 1, 2, 3]:
			st.add_vertex(p[k])
	var tiers := 9
	for t in tiers:
		var u := float(t) / (tiers - 1)
		var y := lerpf(1.1, tall * 0.93, u)
		var r := lerpf(2.15, 0.28, pow(u, 0.85)) * randf_range(0.88, 1.1)
		var n := 11 - int(u * 4.0)
		var turn := randf() * TAU
		var top := Vector3(0, y + 0.55 + r * 0.32, 0)
		for i in n:
			var a := turn + TAU * i / n
			var h := TAU / n * 0.5
			var rr := r * randf_range(0.8, 1.12)
			var tip := Vector3(cos(a) * rr, y - rr * 0.3, sin(a) * rr)
			var l := Vector3(cos(a - h) * r * 0.6, y + r * 0.02, sin(a - h) * r * 0.6)
			var q := Vector3(cos(a + h) * r * 0.6, y + r * 0.02, sin(a + h) * r * 0.6)
			var ridge := (top + tip) * 0.5 + Vector3(0, r * 0.1, 0)
			var green := Color("1d3f38").lerp(Color("37665a"), randf())
			var white := Color("a9bad6").lerp(Color("cfdcf0"), randf())
			var load := randf_range(0.35, 0.95)
			for f in [[top, ridge, l], [l, ridge, tip], [top, q, ridge], [q, tip, ridge]]:
				for v: Vector3 in f:
					var near_ridge := v == ridge or v == top
					st.set_color(green.lerp(white, load if near_ridge else (0.25 if v == tip else 0.0)))
					st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func _tuft() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 13:
		var a := randf() * TAU
		var o := Vector3(cos(a), 0, sin(a)) * randf_range(0.02, 0.22)
		var lean := Vector3(cos(a), 0, sin(a)) * randf_range(0.05, 0.3) + Vector3(0.12, 0, 0)
		var side := Vector3(-sin(a), 0, cos(a)) * 0.014
		var h := randf_range(0.3, 0.75)
		st.set_color(Color("5d4c33"))
		st.add_vertex(o - side)
		st.add_vertex(o + side)
		st.set_color(Color("c9b284").lerp(Color("e6eaf2"), randf() * 0.6))
		st.add_vertex(o + lean + Vector3(0, h, 0))
	st.generate_normals()
	return st.commit()

## Көп дананы 48 метрлік бөліктерге бөліп қоямыз: камера көрмегені салынбайды.
func _many(mesh: Mesh, m: Material, xs: Array, shade := true, far := 0.0) -> void:
	var cells := {}
	for x: Transform3D in xs:
		var k := Vector2i(floori(x.origin.x / 48.0), floori(x.origin.z / 48.0))
		if not cells.has(k):
			cells[k] = []
		cells[k].append(x)
	for k in cells:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = cells[k].size()
		for i in cells[k].size():
			mm.set_instance_transform(i, cells[k][i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if far > 0.0:
			n.visibility_range_end = far
		add_child(n)

func _spare(x: float, z: float) -> float:
	var d := _trail(x, z) - 4.2
	for f in FLAT:
		d = minf(d, Vector2(x - f[0].x, z - f[0].z).length() - f[1] - 1.0)
	return d

func _forest() -> void:
	var tm := ShaderMaterial.new()
	tm.shader = preload("res://shaders/tree.gdshader")
	var pines := [[], [], []]
	var rocks := [[], []]
	var tufts := []
	var grove := FastNoiseLite.new()
	grove.seed = 77
	grove.frequency = 0.02
	seed(5)
	for i in 5200:
		var x := randf_range(-128, 128)
		var z := randf_range(-165, 150)
		var e := _edge(x, z)
		if e > 1.12:
			continue
		var free := _spare(x, z)
		if free < 1.5:
			continue
		var wood := grove.get_noise_2d(x, z) + smoothstep(0.75, 0.95, e) * 0.5
		var y := land(x, z)
		if wood > 0.02 and randf() < 0.42:
			var k := randf_range(0.65, 1.35)
			pines[i % 3].append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(k, k * randf_range(0.9, 1.2), k)), Vector3(x, y, z)))
			block(Vector3(x, 0, z), 0.3 * k)
			for ix in range(floori((x - 2) / 6.0), floori((x + 2) / 6.0) + 1):
				for iz in range(floori((z - 2) / 6.0), floori((z + 2) / 6.0) + 1):
					crowns.get_or_add(Vector2i(ix, iz), []).append(Vector3(x, z, 1.75 * k))
		elif randf() < 0.05:
			var k := randf_range(0.5, 2.1)
			rocks[i % 2].append(Transform3D(Basis.from_euler(Vector3(0, randf() * 6, 0)).scaled(Vector3(k * 1.2, k * 0.85, k)), Vector3(x, y + k * 0.1, z)))
			block(Vector3(x, 0, z), k * 0.95)
	for i in 3400:
		var x := randf_range(-105, 105)
		var z := randf_range(-100, 130)
		if grove.get_noise_2d(x, z) < 0.15 and Vector2(x - LAKE.x, z - LAKE.z).length() > 20.0 and _trail(x, z) > 1.3:
			var k := randf_range(0.6, 1.3)
			tufts.append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * k), Vector3(x, land(x, z) - 0.03, z)))
	for i in 3:
		_many(_pine(30 + i), tm, pines[i])
	seed(9)
	for i in 2:
		_many(Kit.lump(1.0, 0.75, 40 + i, 20), Kit.rock(Color("5a6380"), Color("262b3c"), 1.0, 0.3, 0.7), rocks[i])
	_many(_tuft(), tm, tufts, false, 55.0)

func _mouth() -> void:
	var m := Kit.rock(Color("565d78"), Color("23273a"), 1.0, 0.2, 0.9)
	var c := START + Vector3(0, 0, 9)
	for i in 9:
		var a := PI * i / 8.0
		Kit.part(self, Kit.lump(2.6 + (i % 3) * 0.5, 0.6, i + 60, 18), m, Vector3(c.x + cos(a) * 5.2, 2.4 + sin(a) * 5.4, c.z + (i % 2) * 0.8))
		block(Vector3(c.x + cos(a) * 5.2, 0, c.z), 2.6)
	Kit.part(self, Kit.lump(5, 0.3, 71), m, Vector3(c.x, 8.5, c.z + 5), Vector3.ZERO, Vector3(1.9, 1.2, 1.1))
	Kit.part(self, Kit.ball(4.4), Kit.mat(Color("05060c"), 0.0, 0.0), Vector3(c.x, 3, c.z + 3.2), Vector3.ZERO, Vector3(1, 1, 0.5))
	Kit.lamp(self, Color("ff8a3c"), 1.8, 9, Vector3(c.x, 4.4, c.z))
	block(Vector3(c.x, 0, c.z + 2), 4.0)

func _fire(p: Vector3) -> void:
	var wood := Kit.rock(Color("5a4030"), Color("1c1412"), 0.0, 1.4, 0.2)
	for i in 6:
		Kit.part(self, Kit.cone(0.05, 0.075, 0.95, 7), wood, p + Vector3(0, 0.16, 0), Vector3(74, i * 60, 0))
	for i in 9:
		var a := TAU * i / 9.0
		Kit.part(self, Kit.lump(0.17, 0.5, i, 10), Kit.rock(Color("6a7088"), Color("2b2f40"), 0.6, 1.0, 0.2), p + Vector3(cos(a) * 0.75, 0.05, sin(a) * 0.75))
	Kit.sparks(self, Color(1.0, 0.66, 0.24, 0.9), 70, 0.85, 0.12, {speed = 2.3, radius = 0.2, spread = 13.0, pos = p + Vector3(0, 0.2, 0), to = Color(0.8, 0.1, 0.02)})
	Kit.sparks(self, Color(1.0, 0.7, 0.3), 14, 2.6, 0.018, {speed = 2.0, radius = 0.3, spread = 28.0, pos = p + Vector3(0, 0.5, 0), to = Color(1, 0.2, 0.05)})
	var l := Kit.lamp(self, Color("ff9444"), 4.5, 13, p + Vector3(0, 1.3, 0))
	l.shadow_enabled = true
	l.distance_fade_enabled = true
	l.distance_fade_begin = 50
	block(p, 0.5)

## Жол айрығындағы ақтық байланған қасиетті ағаш.
func _ribbon(p: Vector3) -> void:
	var bark := Kit.rock(Color("6b5a50"), Color("231b1a"), 0.7, 0.9, 0.4)
	seed(3)
	var tips := []
	_branch(p + Vector3(0, -0.4, 0), Vector3(0.1, 1, 0.05).normalized(), 2.6, 0.34, 4, bark, tips)
	var cols := [Color("e9eefc"), Color("4f8ad8"), Color("d8453a"), Color("e6b24a")]
	for i in mini(tips.size(), 26):
		var w := Folk.Rag.new(g, cols[i % 4], 0.5 + 0.35 * (i % 3))
		w.position = tips[i]
		add_child(w)
	block(p, 0.5)

func _branch(a: Vector3, d: Vector3, l: float, r: float, depth: int, m: Material, tips: Array) -> void:
	var b := a + d * l + Vector3(randf_range(-0.15, 0.15), 0, randf_range(-0.15, 0.15))
	Kit.part(self, Kit.tube([a, (a + b) / 2 + Vector3(randf_range(-0.1, 0.1), 0, randf_range(-0.1, 0.1)), b], r, r * 0.62, 7), m)
	if depth <= 2:
		tips.append(b)
	if depth == 0:
		return
	for i in 3 if depth > 2 else 2:
		var turn := Vector3(randf_range(-1, 1), randf_range(0.1, 0.9), randf_range(-1, 1)).normalized()
		_branch(b, d.lerp(turn, 0.62).normalized(), l * randf_range(0.6, 0.8), r * 0.6, depth - 1, m, tips)

func _lake() -> void:
	var im := StandardMaterial3D.new()
	im.albedo_color = Color(0.17, 0.33, 0.47)
	im.metallic = 0.25
	im.roughness = 0.07
	im.normal_enabled = true
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 3.0
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_CELLULAR
	fn.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	fn.frequency = 0.02
	nt.noise = fn
	im.normal_texture = nt
	im.normal_scale = 0.5
	im.uv1_triplanar = true
	im.uv1_scale = Vector3.ONE * 0.16
	Kit.part(self, Kit.cone(20.5, 20.5, 0.06, 48), im, LAKE + Vector3(0, -0.02, 0))
	for it in [[Vector3(-7, 0, -8), 8.0, 0.3], [Vector3(9, 0, -5), 6.5, 2.2], [Vector3(6, 0, 9), 5.4, 4.0], [Vector3(-9, 0, 6), 4.4, 5.3]]:
		arms.append(Folk.tentacle(self, LAKE + it[0], it[1], it[2]))
		block(LAKE + it[0], it[1] * 0.17)
	_rune("lake", LAKE)

func _rune(id: String, p: Vector3) -> void:
	var n := Kit.pivot(self, on(p))
	Kit.part(n, Kit.lump(0.75, 0.5, 17, 16), Kit.rock(Color("5d6784"), Color("272c3e"), 0.9, 0.6, 0.4), Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(1, 0.7, 1))
	var s := Folk.Rune.new(g)
	s.position = Vector3(0, 1.35, 0)
	n.add_child(s)
	runes.append({id = id, node = s, at = n.position})
	block(p, 0.7)

func rune(id: String) -> Dictionary:
	for r in runes:
		if r.id == id:
			return r
	return {}

func _camp() -> void:
	var c := on(CAMP)
	_fire(c)
	var hide := Kit.rock(Color("7a5238"), Color("2e1d16"), 0.55, 0.7, 0.15)
	var wood := Kit.rock(Color("5a4030"), Color("1c1412"), 0.25, 1.4, 0.2)
	for i in 3:
		var a: float = [2.5, 3.9, 5.4][i]
		var p := on(CAMP + Vector3(cos(a) * 8.5, 0, sin(a) * 8.5))
		var t := Kit.pivot(self, p, Vector3(0, 90 - rad_to_deg(a) + 180, 0))
		# Терімен жабылған шошақ үй
		for k in 9:
			var q := 0.45 + (TAU - 0.9) * k / 9.0
			var q2 := 0.45 + (TAU - 0.9) * (k + 1) / 9.0
			Kit.part(t, Kit.tris([Vector3(sin(q) * 1.9, -0.1, cos(q) * 1.9), Vector3(sin(q2) * 1.9, -0.1, cos(q2) * 1.9), Vector3(sin(q) * 0.2, 3.1, cos(q) * 0.2), Vector3(sin(q2) * 1.9, -0.1, cos(q2) * 1.9), Vector3(sin(q2) * 0.2, 3.1, cos(q2) * 0.2), Vector3(sin(q) * 0.2, 3.1, cos(q) * 0.2)]), hide)
			Kit.part(t, Kit.tube([Vector3(sin(q) * 1.95, 0, cos(q) * 1.95), Vector3(-sin(q) * 0.3, 3.9, -cos(q) * 0.3)], 0.045, 0.03, 6), wood)
		Kit.lamp(t, Color("ff9444"), 1.4, 4, Vector3(0, 1.0, 0.4))
		block(p, 2.0)
	for i in 26:
		var a := TAU * i / 26.0
		if absf(wrapf(a - 0.35, -PI, PI)) < 0.4:
			continue
		var p := on(CAMP + Vector3(cos(a) * 13.5, 0, sin(a) * 13.5))
		Kit.part(self, Kit.tube([p + Vector3(0, -0.4, 0), p + Vector3(cos(a) * 0.5, 1.5 + (i % 3) * 0.25, sin(a) * 0.5)], 0.13, 0.01, 6), wood)
		block(p, 0.3)
	cage = Kit.pivot(self, on(CAMP + Vector3(1.5, 0, 8.0)))
	for y in [0.08, 2.15]:
		Kit.part(cage, Kit.box(1.9, 0.12, 1.9), wood, Vector3(0, y, 0))
	for i in 6:
		var u := -0.85 + i * 0.34
		for q in [Vector3(u, 1.1, 0.85), Vector3(u, 1.1, -0.85), Vector3(0.85, 1.1, u), Vector3(-0.85, 1.1, u)]:
			Kit.part(cage, Kit.cone(0.035, 0.042, 2.05, 6), wood, q)
	gnome = Folk.Gnome.new(g)
	gnome.position = cage.position + Vector3(0, 0.15, 0)
	add_child(gnome)

func uncage(quiet := false) -> void:
	if not cage:
		return
	if not quiet:
		g.sfx("ice", 0.6)
		Kit.burst(self, cage.position + Vector3(0, 1, 0), Color("b98a5a"), 40, 6, 0.06)
	cage.queue_free()
	cage = null

## Ауыл: үш киіз үй, қазан, қора.
func _auyl() -> void:
	var felt := Kit.rock(Color("cfc3ac"), Color("b5a88f"), 0.45, 0.9, 0.05)
	var band := Kit.mat(Color("a3372a"), 0.03, 0.4)
	var wood := Kit.rock(Color("6b4a32"), Color("241813"), 0.2, 1.4, 0.2)
	for i in 4:
		var a: float = [0.7, 2.2, 3.7, 5.3][i]
		var p := on(AUYL + Vector3(cos(a) * 11.0, 0, sin(a) * 11.0))
		var y := Kit.pivot(self, p, Vector3(0, 270 - rad_to_deg(a), 0))
		Kit.part(y, Kit.cone(2.75, 2.85, 1.7, 24), felt, Vector3(0, 0.8, 0))
		Kit.part(y, Kit.cone(0.55, 2.95, 1.35, 24), felt, Vector3(0, 2.3, 0))
		Kit.part(y, Kit.cone(0.42, 0.6, 0.25, 16), wood, Vector3(0, 3.05, 0))
		for h in [0.55, 1.62]:
			Kit.part(y, Kit.cone(2.83, 2.86, 0.13, 24), band, Vector3(0, h, 0))
		for k in 14:
			var q := TAU * k / 14.0
			for s in [-1, 1]:
				Kit.part(y, Kit.tube(range(8).map(func(j: int):
					var u: float = q + s * (0.03 + 0.045 * sin(j * 0.75))
					var r := 2.87
					return Vector3(sin(u) * r, 0.85 + 0.075 * j - 0.02 * j * (1 if j > 5 else 0), cos(u) * r)), 0.025, 0.02, 4), band)
		Kit.part(y, Kit.box(1.15, 1.65, 0.14), Kit.mat(Color("8c3a22"), 0.05, 0.4), Vector3(0, 0.8, 2.8))
		Kit.part(y, Kit.box(0.85, 1.35, 0.16), Kit.mat(Color("d79a4a"), 0.35, 0.4), Vector3(0, 0.75, 2.81))
		Kit.lamp(y, Color("ffa050"), 1.6, 5, Vector3(0, 1.3, 3.7))
		Kit.sparks(y, Color(0.75, 0.78, 0.86, 0.22), 14, 4.5, 0.32, {speed = 0.9, radius = 0.15, spread = 10.0, pos = Vector3(0, 3.3, 0), add = false, to = Color(0.8, 0.85, 0.95)})
		block(p, 3.0)
	var pot := on(AUYL + Vector3(5, 0, -2))
	for i in 3:
		var a := TAU * i / 3.0
		Kit.part(self, Kit.tube([pot + Vector3(cos(a) * 0.8, 0, sin(a) * 0.8), pot + Vector3(0, 2.0, 0)], 0.04, 0.03, 6), wood)
	Kit.part(self, Kit.ball(0.5, 18, 10), Kit.rock(Color("3a3a44"), Color("121218"), 0.0, 1.0, 0.1, 0.0, 0.4), pot + Vector3(0, 0.75, 0), Vector3.ZERO, Vector3(1, 0.75, 1))
	Kit.sparks(self, Color(0.9, 0.93, 1.0, 0.25), 16, 2.2, 0.16, {speed = 0.9, radius = 0.25, pos = pot + Vector3(0, 1.1, 0), add = false})
	block(pot, 0.7)
	for i in 18:
		var a := TAU * i / 18.0
		if i in [4, 5]:
			continue
		var c := AUYL + Vector3(-9, 0, 15) + Vector3(cos(a) * 5.2, 0, sin(a) * 5.2)
		var n := AUYL + Vector3(-9, 0, 15) + Vector3(cos(a + TAU / 18) * 5.2, 0, sin(a + TAU / 18) * 5.2)
		Kit.part(self, Kit.cone(0.07, 0.09, 1.5, 7), wood, on(c) + Vector3(0, 0.5, 0))
		for h in [0.45, 0.95]:
			Kit.part(self, Kit.tube([on(c) + Vector3(0, h, 0), on(n) + Vector3(0, h, 0)], 0.045, 0.045, 5), wood)
		block(c, 0.7)

## Элфтердің тоғайы: ақ жарық ағаштар.
func _nests() -> void:
	for k in ["ice", "stone", "wood"]:
		_zone("nest_" + k, _nest.bind(k))

func _nest(k: String) -> void:
	var twig := Kit.rock(Color("6a4d38"), Color("33241b"), 0.3, 1.4, 0.3)
	if true:
		var c := on(NESTS[k])
		for i in 26:
			var a := i * 2.4
			var r := 2.1 + (i % 4) * 0.22
			var p := c + Vector3(cos(a) * r, 0.12 + (i % 3) * 0.14, sin(a) * r)
			Kit.part(self, Kit.tube([p - Vector3(-sin(a), 0.05, cos(a)) * 0.9, p + Vector3(0, 0.1, 0), p + Vector3(-sin(a), 0.16, cos(a)) * 0.9], 0.075, 0.03, 6), twig)
		for i in 3:
			Kit.part(self, Kit.ball(0.27, 16, 10), Kit.rock(Color(Drake.KINDS[k].belly), Color(Drake.KINDS[k].main), 0.0, 1.6, 0.1), c + Vector3(cos(i * 2.1) * 0.45, 0.28, sin(i * 2.1) * 0.45 - 1.2), Vector3(12, i * 50, 10), Vector3(1, 1.3, 1))
		for i in 7:
			var a := TAU * i / 7.0 + 0.4
			var p: Vector3 = NESTS[k] + Vector3(cos(a) * 6.0, 0, sin(a) * 6.0)
			if i % 3 == 0:
				continue
			var m: Material = Kit.rock(Color("c4e8fb"), Color("6fb0d8"), 0.2, 0.4, 0.3, 0.1, 0.15) if k == "ice" else Kit.rock(Color("5f6885"), Color("282d3f"), 0.95, 0.3, 0.7)
			Kit.part(self, Kit.cone(0.05, 0.8, 3.4, 6) if k == "ice" else Kit.lump(1.1, 0.7, i + 40, 16), m, on(p) + Vector3(0, 0.8, 0), Vector3(sin(a) * 16, i * 40, -cos(a) * 16), Vector3.ONE * (0.8 + 0.25 * (i % 3)))
			block(p, 0.9)

## Соңғы алаңның қоршауы: үшкір жартастар мен ошақтар.
func _ring() -> void:
	seed(23)
	var dark := Kit.rock(Color("4d5674"), Color("1c2032"), 0.85, 0.16, 0.9)
	for i in 38:
		var a := TAU * i / 38.0
		var p := ARENA + Vector3(cos(a), 0, sin(a)) * (AR + 2.6 + randf() * 3.4)
		if p.z > ARENA.z and absf(p.x) < 7.0:
			continue
		var h := randf_range(2.2, 5.2)
		Kit.part(self, Kit.lump(1.0, 0.75, i + 100, 18), dark, Vector3(p.x, land(p.x, p.z) + h * 0.08, p.z), Vector3(randf_range(-14, 14), randf() * 360, randf_range(-14, 14)), Vector3(randf_range(1.3, 2.3), h, randf_range(1.3, 2.3)))
	for i in 5:
		var a := PI * 0.5 + TAU * (i + 0.5) / 5.0
		var p := on(ARENA + Vector3(cos(a), 0, sin(a)) * (AR - 1.6))
		Kit.part(self, Kit.lump(0.55, 0.3, i + 7, 14), dark, p + Vector3(0, 0.45, 0), Vector3.ZERO, Vector3(0.8, 1.3, 0.8))
		Kit.part(self, Kit.cone(0.62, 0.36, 0.34, 18), Kit.rock(Color("a8703f"), Color("5a3822"), 0.0, 1.2, 0.1, 0.03, 0.45), p + Vector3(0, 1.28, 0))
		Kit.sparks(self, Color(1.0, 0.62, 0.22, 0.9), 50, 0.9, 0.12, {speed = 2.4, radius = 0.26, spread = 12.0, pos = p + Vector3(0, 1.45, 0), to = Color(0.8, 0.08, 0.02)})
		Kit.lamp(self, Color("ff8f42"), 3.4, 11, p + Vector3(0, 2.4, 0))
		block(p, 0.75)

func _grove() -> void:
	var bark := Kit.rock(Color("dfe7f4"), Color("bcc8dc"), 0.0, 0.5, 0.2, 0.08)
	var leaf := Kit.mat(Color("7ff2dc"), 1.5, 0.3)
	seed(14)
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		var p := on(GROVE + Vector3(cos(a) * 9.0, 0, sin(a) * 9.0))
		var tips := []
		_branch(p - Vector3(0, 0.4, 0), Vector3(-cos(a) * 0.15, 1, -sin(a) * 0.15).normalized(), 3.0, 0.3, 3, bark, tips)
		for t in tips:
			Kit.part(self, Kit.ball(0.07, 6, 4), leaf, t + Vector3(0, -0.25, 0), Vector3.ZERO, Vector3(0.7, 1.8, 0.7))
		Kit.lamp(self, Color("7ff2dc"), 1.3, 6, p + Vector3(0, 3.5, 0))
		block(p, 0.5)
	Kit.part(self, Kit.cone(1.3, 1.5, 0.5, 24), Kit.rock(Color("cfd8ea"), Color("7c869e"), 0.4, 0.6, 0.2), on(GROVE) + Vector3(0, 0.2, 0))
	Kit.part(self, Kit.cone(1.1, 1.1, 0.05, 24), Kit.mat(Color("7ff2dc"), 1.2, 0.0), on(GROVE) + Vector3(0, 0.46, 0))
	Kit.sparks(self, Color(0.5, 1.0, 0.88, 0.9), 50, 4.0, 0.03, {speed = 0.6, area = Vector3(7, 0.6, 7), pos = on(GROVE) + Vector3(0, 0.6, 0)})
	block(GROVE, 1.6)

## Гномдардың ұстаханасы: төбешік үй, көрік, төс.
func _smithy() -> void:
	var stone := Kit.rock(Color("6a7390"), Color("2a2f42"), 0.9, 0.4, 0.6)
	var wood := Kit.rock(Color("6b4a32"), Color("241813"), 0.2, 1.4, 0.2)
	var c := on(SMITH + Vector3(0, 0, -5))
	Kit.part(self, Kit.lump(4.2, 0.18, 90, 28), stone, c + Vector3(0, 0.2, -1.2), Vector3.ZERO, Vector3(1.15, 0.8, 0.9))
	# Дөңгелек есік: тас арка, ағаш жақтау, жылы терезе
	for i in 11:
		var a := PI * i / 10.0
		Kit.part(self, Kit.lump(0.34, 0.35, i + 60, 12), stone, c + Vector3(cos(a) * 1.35, 0.85 + sin(a) * 1.3, 2.75))
	Kit.part(self, Kit.cone(1.2, 1.2, 0.7, 28), wood, c + Vector3(0, 0.9, 2.5), Vector3(90, 0, 0))
	Kit.part(self, Kit.cone(1.02, 1.02, 0.1, 28), Kit.mat(Color("7a3d22"), 0.03, 0.3), c + Vector3(0, 0.9, 2.88), Vector3(90, 0, 0))
	Kit.part(self, Kit.cone(0.3, 0.3, 0.12, 18), Kit.mat(Color("ffb050"), 1.6, 0.0), c + Vector3(0, 1.25, 2.9), Vector3(90, 0, 0))
	Kit.lamp(self, Color("ffa050"), 1.4, 4, c + Vector3(0, 1.6, 3.6))
	for i in 9:
		Kit.part(self, Kit.cone(0.13, 0.13, 1.3, 10), wood, on(SMITH + Vector3(-4.6 + (i % 3) * 0.28 - (i / 6) * 0.1, 0, -2.0)) + Vector3(0, 0.14 + (i / 3) * 0.25, 0), Vector3(90, 0, 0))
	block(SMITH + Vector3(-4.3, 0, -2.0), 0.9)
	Kit.part(self, Kit.cone(0.35, 0.45, 2.2, 10), stone, c + Vector3(1.8, 3.4, -1.2))
	Kit.sparks(self, Color(0.6, 0.62, 0.7, 0.3), 18, 5.0, 0.34, {speed = 1.0, radius = 0.2, spread = 10.0, pos = c + Vector3(1.8, 4.6, -1.2), add = false})
	block(c + Vector3(0, 0, -1.2), 4.4)
	var f := on(SMITH + Vector3(3.6, 0, 0))
	Kit.part(self, Kit.lump(0.95, 0.25, 91, 18), stone, f + Vector3(0, 0.45, 0), Vector3.ZERO, Vector3(1.1, 0.95, 1.1))
	Kit.part(self, Kit.lump(0.55, 0.3, 92, 14), Kit.mat(Color("ff7a2a"), 3.0, 0.5), f + Vector3(0, 1.05, 0), Vector3.ZERO, Vector3(1.1, 0.35, 1.1))
	Kit.sparks(self, Color(1.0, 0.66, 0.24, 0.9), 40, 0.8, 0.08, {speed = 2.0, radius = 0.25, pos = f + Vector3(0, 1.1, 0), to = Color(0.8, 0.1, 0.02)})
	Kit.lamp(self, Color("ff8a3c"), 4.5, 11, f + Vector3(0, 2.0, 0.6))
	block(f, 1.1)
	var an := on(SMITH)
	var iron := Kit.rock(Color("70788c"), Color("2b2f3a"), 0.0, 1.0, 0.1, 0.0, 0.35)
	Kit.part(self, Kit.cone(0.36, 0.44, 0.5, 14), wood, an + Vector3(0, 0.22, 0))
	Kit.part(self, Kit.box(0.95, 0.2, 0.4), iron, an + Vector3(0, 0.62, 0))
	Kit.part(self, Kit.box(0.42, 0.22, 0.26), iron, an + Vector3(0, 0.46, 0))
	Kit.part(self, Kit.cone(0.02, 0.17, 0.5, 12), iron, an + Vector3(0.7, 0.64, 0), Vector3(0, 0, -90))
	block(an, 0.5)

func _stones() -> void:
	for i in 8:
		var a := TAU * i / 8.0
		if i == 3:
			continue
		var p := on(WOLF + Vector3(cos(a) * 7.5, 0, sin(a) * 7.5))
		Kit.part(self, Kit.lump(1.0, 0.45, 80 + i, 18), Kit.rock(Color("646e8e"), Color("282d40"), 1.0, 0.35, 0.7), p + Vector3(0, 1.3, 0), Vector3(randf_range(-6, 6), rad_to_deg(-a), randf_range(-6, 6)), Vector3(0.65, 2.3 + (i % 3) * 0.4, 1.0))
		Kit.part(self, Kit.tube([p - Vector3(cos(a), 0, sin(a)) * 0.72 + Vector3(0, 1.2, 0), p - Vector3(cos(a), 0, sin(a)) * 0.74 + Vector3(0, 1.8, 0.1), p - Vector3(cos(a), 0, sin(a)) * 0.68 + Vector3(0, 2.2, -0.1)], 0.03, 0.03, 5), Kit.mat(Color("8fc4ff"), 2.4, 0.0))
		block(p, 0.9)
	_rune("wolf", WOLF)

func _gate(c: Vector3) -> void:
	var white := Kit.rock(Color("c2cbdc"), Color("7c869e"), 0.6, 0.5, 0.25)
	for s in [-1, 1]:
		for k in 3:
			var w := 5.0 - k * 0.5
			var z := (k - 1) * 0.55
			Kit.part(self, Kit.tube(range(15).map(func(i: int):
				var u := i / 14.0
				return c + Vector3(s * w * cos(u * PI * 0.5) * (1.0 + 0.16 * sin(u * PI)), -0.6 + 9.2 * sin(u * PI * 0.5) + u * u * 1.6, z)), 0.46 - k * 0.1, 0.12, 12), white)
		Kit.part(self, Kit.tube(range(12).map(func(i: int):
			var u := i / 11.0
			return c + Vector3(s * (5.8 + sin(u * 5.0) * 0.5 + u * 0.9), u * 7.4 - 0.4, 0.3 + sin(u * 4.0) * 0.4)), 0.2, 0.015, 8), white)
		block(c + Vector3(5.2 * s, 0, 0), 1.0)
		block(c + Vector3(7.6 * s, 0, 0), 1.8)
	seal = Kit.pivot(self, c)
	var vm := StandardMaterial3D.new()
	vm.albedo_color = Color(0.3, 0.95, 0.85, 0.09)
	vm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var pts := []
	for i in 16:
		var a := PI * i / 16.0
		var b := PI * (i + 1) / 16.0
		pts += [Vector3(0, 0, 0), Vector3(cos(a) * 4.6, sin(a) * 9.0, 0), Vector3(cos(b) * 4.6, sin(b) * 9.0, 0)]
	Kit.part(seal, Kit.tris(pts), vm).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 3:
		var a := PI * (0.25 + 0.25 * i)
		var r := Folk.Rune.new(g)
		r.position = Vector3(cos(a) * -2.5, 1.3 + sin(a) * 3.0, 0.1)
		r.lit = false
		seal.add_child(r)
	Kit.lamp(self, Color("6ff0d8"), 2.6, 13, c + Vector3(0, 4.4, 1.5))

func show_runes(n: int) -> void:
	var i := 0
	for r in seal.get_children():
		if r is Folk.Rune:
			r.lit = i < n
			i += 1

func open_gate(quiet := false) -> void:
	gate_open = true
	if quiet:
		seal.hide()
		return
	g.sfx("metal", 0.4)
	g.sfx("ice", 0.7)
	for i in 5:
		Kit.burst(self, on(GATE) + Vector3(randf_range(-3, 3), 1.5 + i, 0), Color("8ff5e2"), 40, 6.0, 0.05)
	var tw := create_tween()
	tw.tween_property(seal, "scale", Vector3(1.0, 0.01, 1.0), 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(seal.hide)

func _balbal(p: Vector3, a: float) -> void:
	p.y = land(p.x, p.z) - 0.3
	var n := Kit.pivot(self, p, Vector3(randf_range(-5, 5), 270 - rad_to_deg(a), randf_range(-6, 6)))
	n.scale = Vector3.ONE * 1.45
	var stone := Kit.rock(Color("66708f"), Color("2a2f42"), 0.9, 0.5, 0.6)
	Kit.part(n, Kit.lump(1.0, 0.18, int(a * 10), 20), stone, Vector3(0, 1.2, 0), Vector3.ZERO, Vector3(0.62, 1.5, 0.42))
	Kit.part(n, Kit.lump(0.46, 0.12, int(a * 20), 18), stone, Vector3(0, 2.75, 0.02), Vector3.ZERO, Vector3(0.95, 1.2, 0.85))
	for s in [-1, 1]:
		Kit.part(n, Kit.tube([Vector3(0.05 * s, 2.86, 0.38), Vector3(0.16 * s, 2.93, 0.38), Vector3(0.28 * s, 2.86, 0.32)], 0.045, 0.02, 6), stone)
		Kit.part(n, Kit.tube([Vector3(0.52 * s, 1.9, 0.05), Vector3(0.45 * s, 1.35, 0.3), Vector3(0.08 * s, 1.25, 0.44)], 0.12, 0.07, 7), stone)
	Kit.part(n, Kit.tube([Vector3(0, 2.92, 0.38), Vector3(0, 2.65, 0.45)], 0.04, 0.07, 6), stone)
	Kit.part(n, Kit.tube([Vector3(-0.12, 2.52, 0.36), Vector3(0, 2.55, 0.42), Vector3(0.12, 2.52, 0.36)], 0.025, 0.025, 5), stone)
	Kit.part(n, Kit.cone(0.13, 0.07, 0.24, 9), stone, Vector3(0, 1.38, 0.47))
	block(p, 0.7)
