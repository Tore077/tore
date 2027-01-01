class_name WCover extends Node3D
## Аяқ астындағы шөп, гүл, тас.
var mats: Array[ShaderMaterial] = []
var stones: Array[ShaderMaterial] = []
var under: Array[MultiMeshInstance3D] = []          # орман ішінің өсімдігі: ашық жерде салынбайды
var g: WGround
#                 бойы, гүл жиілігі, гүл 1, гүл 2, түнгі жарық
const LOOK := {tylsym = [.62, .10, Color(.55, .95, .85), Color(.9, .95, 1.0), .5], pyraq = [.50, .42, Color(.80, .42, .72), Color(.93, .72, .88), .0], taj = [.42, .07, Color(.95, .82, .30), Color(.85, .25, .2), .0], dala = [.85, .012, Color(.9, .8, .5), Color(.8, .6, .4), .0], alyp = [.45, .06, Color(.85, .75, .95), Color(.95, .9, .8), .0], sybyr = [.40, .04, Color(.85, .9, 1.0), Color(.7, .75, 1.0), .0], shamshyraq = [.48, .05, Color(.95, .95, .85), Color(.75, .55, .85), .0], tuman = [.80, .01, Color(.6, .6, .4), Color(.8, .8, .7), .0], aral = [.5, .06, Color(1., .45, .35), Color(1., .85, .4), .0], qus = [.6, .05, Color(.7, .9, .6), Color(.95, .8, .5), .06], muztan = [.25, .0, Color.WHITE, Color.WHITE, .0], terentau = [.38, .05, Color(.95, .95, .95), Color(.55, .6, .95), .0], griffin = [.40, .03, Color(.95, .85, .5), Color(.9, .9, .9), .0]}
var now := [.45, .04, Color(.9, .85, .6), Color(.75, .5, .8), .0]

func setup(ground: WGround) -> void:
	g = ground
	# Нағыз өсімдіктің фотосканы. Жақында жеңіл моделі, 7 метрден әрі айқасқан суреті: видеокартаға жеңіл
	for i in 4:
		_turf(_near("turf%d" % i), 520, 17.0, Vector2(0, 8), 0, .30)
	_turf(_cards(["sod", "sod2", "sod"], .16), 17000, 62.0, Vector2(0, 34), 0, .36)
	_turf(_cards(["sod2", "sod"], .0), 26000, 190.0, Vector2(31, 112), 0, .34, 1.0, 1.35)
	_turf(_cards(["tall", "tall", "tall"], .14), 5200, 86.0, Vector2(0, 50), 3, .50)
	_turf(_near("celandine"), 420, 34.0, Vector2(0, 16), 2, .19, 1.6)
	_turf(_near("dandelion"), 260, 30.0, Vector2(0, 14), 2, .08, 1.9)
	_turf(_cards(["bloom", "bloom"], .1), 7600, 76.0, Vector2(0, 44), 2, .34, 2.0)
	_turf(_near("weed"), 420, 26.0, Vector2(0, 12), 4, .07, 2.4)
	_turf(_near("herb"), 300, 32.0, Vector2(0, 15), 4, .40, 1.3)
	_turf(_cards(["weeds", "weeds", "weeds"], .12), 2600, 76.0, Vector2(3, 46), 4, .42, 1.3)
	_turf(_near("fern"), 1100, 44.0, Vector2(0, 20), 1, .29, 1.9)          # орманда қырыққұлақ
	_turf(_cards(["ferns", "ferns"], .15), 2200, 96.0, Vector2(18, 52), 1, .56, 1.35)
	_grass(_cross(2, 3, .30, .95), 2200, 64.0, Vector2(0, 32), 1.0, 1.0)          # орманда жас бұтақша
	for i in 3:
		_stone(_rock(i), [900, 700, 420][i], [70.0, 150.0, 340.0][i], [Vector2(.08, .5), Vector2(.3, 1.8), Vector2(1.0, 6.5)][i])

## Үйдің ішінде шөп пен тас шықпасын
func room(at: Vector2, yaw: float, half: Vector2) -> void:
	for m in mats + stones:
		m.set_shader_parameter("room", Vector4(at.x, at.y, cos(yaw), sin(yaw)))
		m.set_shader_parameter("room_h", half)

func _multi(mesh: Mesh, n: int, tile: float, mat: Material, seed_: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = n
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var b := PackedFloat32Array()
	b.resize(n * 12)
	var k := ceili(sqrt(float(n)))
	for i in n:
		b[i * 12] = 1.0
		b[i * 12 + 5] = 1.0
		b[i * 12 + 10] = 1.0
		var o := i * 7919 % n                # ретін араластырамыз: бір бөлігін өшірсе де біркелкі қалады
		b[i * 12 + 3] = (o % k + r.randf()) / k * tile
		b[i * 12 + 11] = (o / k + r.randf()) / k * tile
	mm.buffer = b
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.custom_aabb = AABB(Vector3(-20000, -100, -10000), Vector3(40000, 2000, 20000))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _base(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	m.set_shader_parameter("height_map", g.tex)
	m.set_shader_parameter("color_map", WTex.take("color"))
	m.set_shader_parameter("m1_map", WTex.take("m1"))
	m.set_shader_parameter("light_map", load("res://world/data/light.png"))
	m.set_shader_parameter("normal_map", WTex.take("normal"))
	return m

func _grass(mesh: Mesh, n: int, tile: float, rg: Vector2, thin: float, woods := 0.0) -> void:
	var m := _base("res://world/grass.gdshader")
	m.set_shader_parameter("tile_m", tile)
	m.set_shader_parameter("range_m", rg)
	m.set_shader_parameter("thin", thin)
	m.set_shader_parameter("woods", woods)
	m.set_shader_parameter("m2_map", WTex.take("m2"))
	if woods > .5:
		m.set_shader_parameter("plant", load("res://world/data/plants.webp"))
	mats.append(m)
	var mi := _multi(mesh, n, tile, m, n)
	if woods == 1.0:
		under.append(mi)

const OWN := [.20, .55, .80, .22, .45, .72]          # өсімдіктің өз түсі қаншалық сақталады: шөп жердің түсіне бейімделеді, гүл өз түсінде
func _turf(mesh: Mesh, n: int, tile: float, rg: Vector2, kind: int, high: float, size := 1.0, many := 1.15) -> void:
	var m := _base("res://world/turf.gdshader")
	m.set_shader_parameter("m2_map", WTex.take("m2"))
	m.set_shader_parameter("turf", load("res://world/data/turf.webp"))
	m.set_shader_parameter("turf_n", load("res://world/data/turf_n.webp"))
	var mean := PackedVector3Array()
	for q in WMesh.info("turf").mean:
		mean.append(Vector3(q[0], q[1], q[2]))
	for k: Array in [["mean_", mean], ["tile_m", tile], ["range_m", rg], ["kind", kind], ["natural", high], ["size", size], ["many", many], ["own", OWN[kind]]]:
		m.set_shader_parameter(k[0], k[1])
	mats.append(m)
	var mi := _multi(mesh, n, tile, m, n + kind * 13 + int(tile))
	if kind == 1:
		under.append(mi)

func _near(name_: String) -> ArrayMesh:
	return WMesh.make("turf", name_, {})

## Бір шоқ шөптің бүйірінен түсірілген суреті, бірнеше жағынан айқасады. lean: сәл шалқайған, үстінен қарағанда да көрінеді
func _cards(list: Array, lean: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 11 + list.size()
	for i in list.size():
		var q: Dictionary = WMesh.info("turf")["#" + list[i]]
		var a := PI * (i + r.randf_range(-.18, .18)) / list.size()
		var s := Vector3(cos(a), 0, sin(a)) * float(q.w) * .5
		var d := Vector3(-sin(a), 0, cos(a)) * (1.0 if i % 2 else -1.0)
		var o := d * r.randf_range(-.10, .16)
		var up := Vector3(0, float(q.h), 0) + d * lean
		var n := (d + Vector3.UP * .35).normalized()
		var c := [[o - s, 0.0, 0.0], [o + s, 1.0, 0.0], [o + s + up, 1.0, 1.0], [o - s + up, 0.0, 1.0]]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.set_color(Color(float(c[k][2]), r.randf(), float(q.layer) / 16.0 + .03125))
			st.set_uv(Vector2(float(c[k][1]), 1.0 - float(c[k][2])))
			st.add_vertex(c[k][0])
	return st.commit()

func _stone(mesh: Mesh, n: int, tile: float, sc: Vector2) -> void:
	var m := _base("res://world/stone.gdshader")
	m.set_shader_parameter("photo", load("res://world/data/photo.webp"))
	m.set_shader_parameter("photo_n", load("res://world/data/photo_n.webp"))
	m.set_shader_parameter("misc_map", load("res://world/data/misc.png"))
	m.set_shader_parameter("tile_m", tile)
	m.set_shader_parameter("range_m", tile * 0.48)
	m.set_shader_parameter("scale_m", sc)
	stones.append(m)
	_multi(mesh, n, tile, m, n + 7)

func _clump(blades: int, seg: int, w_: float, wide: float) -> ArrayMesh:
	var w := w_
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = blades * 31
	var base := 0
	for b in blades:
		var a := r.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-d.z, 0, d.x)
		var o := Vector3(r.randf_range(-wide, wide), 0, r.randf_range(-wide, wide))
		var h := r.randf_range(.45, 1.0)
		var lean := r.randf_range(.10, .62)
		var tone := r.randf()                       # әр сабақтың реңкі бөлек
		w = w_ * r.randf_range(.7, 1.35)
		for i in seg + 1:
			var t := i / float(seg)
			var p := o + d * lean * t * t + Vector3(0, h * t * (1.0 - lean * .22 * t), 0)
			var ww := w * (1.0 - t * t) * .5
			var n := (Vector3.UP * lean * t + d * -1.0).normalized()
			for e in ([-1, 1] if i < seg else [0]):
				st.set_normal((n + s * e * .5).normalized())
				st.set_color(Color(t, tone, 0))
				st.add_vertex(p + s * ww * e)
		for i in seg - 1:
			var q := base + i * 2
			for k in [q, q + 1, q + 2, q + 1, q + 3, q + 2]:
				st.add_index(k)
		var q2 := base + (seg - 1) * 2
		for k in [q2, q2 + 1, q2 + 2]:
			st.add_index(k)
		base += seg * 2 + 1
	return st.commit()

## Бір түптен шыққан жапырақтар: суреті plants.webp ішінде (col бағаны). Ортасынан екі жағы сәл көтеріңкі.
func _frond(col: int, n: int, seg: int, len_: float, up_: float, half: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = n * 77 + seg
	for f in n:
		var a := TAU * (f + r.randf_range(-.3, .3)) / n
		var d := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-d.z, 0, d.x)
		var k := r.randf_range(.72, 1.18)
		var up := up_ * r.randf_range(.75, 1.2)
		var tone := r.randf()
		var at := func(t: float) -> Vector3:      # доғадай иіледі
			return d * len_ * k * t + Vector3(0, up * sin(minf(t * 2.1, 2.55)), 0)
		for i in seg:
			var t0 := i / float(seg)
			var t1 := (i + 1) / float(seg)
			var p0: Vector3 = at.call(t0)
			var p1: Vector3 = at.call(t1)
			var nn := (p1 - p0).cross(s).normalized()
			if nn.y < 0:
				nn = -nn
			var w := half * k
			for e: float in [-1.0, 1.0]:
				var side := s * e * w + nn * w * .30
				var q := [[p0, 0.0, t0], [p1, 0.0, t1], [p1 + side, e, t1], [p0, 0.0, t0], [p1 + side, e, t1], [p0 + side, e, t0]]
				for v in q:
					st.set_normal((nn - s * e * .30).normalized())
					st.set_color(Color(clampf(float(v[2]) * .75 + .25, .1, 1), tone, 0))
					st.set_uv(Vector2((col + .5 + float(v[1]) * .5) / 4.0, 1.0 - float(v[2])))
					st.add_vertex(v[0])
	return st.commit()

## Айқасқан тік суреттер: бұтақша, масақты шөп
func _cross(col: int, n: int, wide: float, high: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 5 + col
	for i in n:
		var a := PI * (i + r.randf_range(-.2, .2)) / n
		var s := Vector3(cos(a), 0, sin(a)) * wide * .5
		var o := Vector3(r.randf_range(-.12, .12), 0, r.randf_range(-.12, .12))
		var up := Vector3(r.randf_range(-.22, .22), high * r.randf_range(.8, 1.1), r.randf_range(-.22, .22))
		var tone := r.randf()
		var c := [[o - s, 0.0, 0.0], [o + s, 1.0, 0.0], [o + s + up, 1.0, 1.0], [o - s + up, 0.0, 1.0]]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_color(Color(float(c[k][2]) * .85 + .15, tone, 0))
			st.set_uv(Vector2((col + float(c[k][1])) / 4.0, 1.0 - float(c[k][2])))
			st.add_vertex(c[k][0])
	return st.commit()

func _flower() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(v: Vector3, n: Vector3, c: Color) -> void:
		st.set_normal(n)
		st.set_color(c)
		st.add_vertex(v)
	for v in [Vector3(-.006, 0, 0), Vector3(.006, 0, 0), Vector3(0, .97, 0), Vector3(0, 0, -.006), Vector3(0, 0, .006), Vector3(0, .97, 0)]:          # сабағы жасыл
		put.call(v, Vector3.UP, Color(v.y * .8, .5, 1))
	for e: float in [-1.0, 1.0]:      # сабақтағы екі жапырақ
		for v in [Vector3(0, .22, 0), Vector3(e * .09, .40, .03), Vector3(0, .34, .02)]:
			put.call(v, Vector3.UP, Color(v.y, .5, 1))
	var c := Vector3(0, .97, 0)
	for k in 6:                       # күлтесі: алты жапырақша, сәл еңкіш
		var a := TAU * k / 6.0
		var d := Vector3(cos(a), .12, sin(a))
		var s := Vector3(-sin(a), 0, cos(a))
		for v: Vector3 in [c, c + d * .032 + s * .014, c + d * .032 - s * .014, c + d * .032 + s * .014, c + d * .058, c + d * .032 - s * .014]:
			put.call(v, (Vector3.UP + d * .5).normalized(), Color(1, .5, 1))
	for k in 3:                       # сары ортасы
		var a0 := TAU * k / 3.0
		var a1 := TAU * (k + 1) / 3.0
		for v: Vector3 in [c + Vector3(0, .014, 0), c + Vector3(cos(a0), .004, sin(a0)) * .015, c + Vector3(cos(a1), .004, sin(a1)) * .015]:
			put.call(v, Vector3.UP, Color(1, 1, 1))
	return st.commit()

## Ұсақ тас та нағыз тастың сканерленген түрі (жеңіл көшірмесі), радиусы 1 метрге келтірілген
func _rock(i: int) -> ArrayMesh:
	var m := WMesh.make("scan", ["rock_moss_set_02_1_2", "rock_moss_set_02_4_1", "rock_moss_set_01_3_0"][i], {})
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var b := m.get_aabb()
	var k := 2.0 / maxf(b.size.x, b.size.z)
	for q in v.size():
		v[q] = (v[q] - Vector3(b.get_center().x, b.position.y + b.size.y * .22, b.get_center().z)) * k
	a[Mesh.ARRAY_VERTEX] = v
	var o := ArrayMesh.new()
	o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return o

## Шөптің қанша бөлігі салынады (графика сапасына қарай)
func share(k: float) -> void:
	for c in get_children():
		var mm: MultiMesh = c.multimesh
		mm.visible_instance_count = int(mm.instance_count * k)

func follow(cam: Camera3D, land: String, dt: float, night: float, press := Vector4(0, -999, 0, 1), thick := 1.0) -> void:
	var p := cam.global_position
	var up := p.y - maxf(g.height(p.x, p.z), 0.0)
	visible = up < 190.0
	for u in under:
		u.visible = thick > .0
	var want: Array = LOOK.get(land, [.40, .02, Color(.9, .85, .6), Color(.8, .7, .6), .0])
	var k := clampf(dt * 1.5, 0, 1)
	for i in 5:
		now[i] = lerp(now[i], want[i], k)
	var fw := -cam.global_basis.z
	var ah := Vector2(fw.x, fw.z)
	for m in mats:
		m.set_shader_parameter("ahead", ah)
		m.set_shader_parameter("tall", now[0])
		m.set_shader_parameter("bloom", now[1])
		m.set_shader_parameter("bloom_a", now[2])
		m.set_shader_parameter("bloom_b", now[3])
		m.set_shader_parameter("glow", now[4] * night)
		m.set_shader_parameter("press", press)
