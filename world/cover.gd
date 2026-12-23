class_name WCover extends Node3D
## Аяқ астындағы шөп, гүл, тас.
var mats: Array[ShaderMaterial] = []
var stones: Array[ShaderMaterial] = []
var g: WGround
#                 бойы, гүл жиілігі, гүл 1, гүл 2, түнгі жарық
const LOOK := {tylsym = [.62, .10, Color(.55, .95, .85), Color(.9, .95, 1.0), .5], pyraq = [.50, .42, Color(.80, .42, .72), Color(.93, .72, .88), .0], taj = [.42, .07, Color(.95, .82, .30), Color(.85, .25, .2), .0], dala = [.85, .012, Color(.9, .8, .5), Color(.8, .6, .4), .0], alyp = [.45, .06, Color(.85, .75, .95), Color(.95, .9, .8), .0], sybyr = [.40, .04, Color(.85, .9, 1.0), Color(.7, .75, 1.0), .0], shamshyraq = [.48, .05, Color(.95, .95, .85), Color(.75, .55, .85), .0], tuman = [.80, .01, Color(.6, .6, .4), Color(.8, .8, .7), .0], aral = [.5, .06, Color(1., .45, .35), Color(1., .85, .4), .0], qus = [.6, .05, Color(.7, .9, .6), Color(.95, .8, .5), .06], muztan = [.25, .0, Color.WHITE, Color.WHITE, .0], terentau = [.38, .05, Color(.95, .95, .95), Color(.55, .6, .95), .0], griffin = [.40, .03, Color(.95, .85, .5), Color(.9, .9, .9), .0]}
var now := [.45, .04, Color(.9, .85, .6), Color(.75, .5, .8), .0]

func setup(ground: WGround) -> void:
	g = ground
	_grass(_clump(6, 3, 0.055), 15000, 46.0, Vector2(0, 26), 1.0)
	_grass(_flower(), 9000, 74.0, Vector2(0, 48), 1.0)
	_grass(_clump(3, 2, 0.12), 13000, 165.0, Vector2(24, 96), 1.9)
	for i in 3:
		_stone(_rock(i), [900, 700, 420][i], [70.0, 150.0, 340.0][i], [Vector2(.08, .5), Vector2(.3, 1.8), Vector2(1.0, 6.5)][i])

func _multi(mesh: Mesh, n: int, tile: float, mat: Material, seed_: int) -> void:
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

func _base(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	m.set_shader_parameter("height_map", g.tex)
	m.set_shader_parameter("color_map", WTex.take("color"))
	m.set_shader_parameter("m1_map", WTex.take("m1"))
	m.set_shader_parameter("light_map", load("res://world/data/light.png"))
	m.set_shader_parameter("normal_map", WTex.take("normal"))
	return m

func _grass(mesh: Mesh, n: int, tile: float, rg: Vector2, thin: float) -> void:
	var m := _base("res://world/grass.gdshader")
	m.set_shader_parameter("tile_m", tile)
	m.set_shader_parameter("range_m", rg)
	m.set_shader_parameter("thin", thin)
	mats.append(m)
	_multi(mesh, n, tile, m, n)

func _stone(mesh: Mesh, n: int, tile: float, sc: Vector2) -> void:
	var m := _base("res://world/stone.gdshader")
	m.set_shader_parameter("tiles", load("res://world/data/tiles.webp"))
	m.set_shader_parameter("misc_map", load("res://world/data/misc.png"))
	m.set_shader_parameter("tile_m", tile)
	m.set_shader_parameter("range_m", tile * 0.48)
	m.set_shader_parameter("scale_m", sc)
	stones.append(m)
	_multi(mesh, n, tile, m, n + 7)

func _clump(blades: int, seg: int, w: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = blades * 31
	var base := 0
	for b in blades:
		var a := r.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-d.z, 0, d.x)
		var o := Vector3(r.randf_range(-.16, .16), 0, r.randf_range(-.16, .16))
		var h := r.randf_range(.6, 1.0)
		var lean := r.randf_range(.12, .5)
		for i in seg + 1:
			var t := i / float(seg)
			var p := o + d * lean * t * t + Vector3(0, h * t * (1.0 - lean * .22 * t), 0)
			var ww := w * (1.0 - t * t) * .5
			var n := (Vector3.UP * lean * t + d * -1.0).normalized()
			for e in ([-1, 1] if i < seg else [0]):
				st.set_normal((n + s * e * .5).normalized())
				st.set_color(Color(t, r.randf(), 0))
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

func _flower() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	for v in [Vector3(-.008, 0, 0), Vector3(.008, 0, 0), Vector3(0, .98, 0)]:
		st.set_normal(Vector3.UP)
		st.set_color(Color(v.y, .5, 1))
		st.add_vertex(v)
		st.add_index(base)
		base += 1
	for k in 5:                       # гүл басы
		var a := TAU * k / 5.0
		var c := Vector3(0, .98, 0)
		var p1 := c + Vector3(cos(a - .5), .35, sin(a - .5)) * .032
		var p2 := c + Vector3(cos(a + .5), .35, sin(a + .5)) * .032
		var p3 := c + Vector3(cos(a), .25, sin(a)) * .060
		for v in [c, p1, p2, p1, p3, p2]:
			st.set_normal(Vector3.UP)
			st.set_color(Color(1, .5, 1))
			st.add_vertex(v)
			st.add_index(base)
			base += 1
	return st.commit()

func _rock(seed_: int) -> ArrayMesh:
	var sp := SphereMesh.new()
	sp.radius = 1.0
	sp.height = 2.0
	sp.radial_segments = 14
	sp.rings = 8
	var a := sp.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var r := RandomNumberGenerator.new()
	r.seed = seed_ * 91 + 5
	var cuts := []
	for i in 11:
		cuts.append([Vector3(r.randfn(), r.randfn(), r.randfn()).normalized(), r.randf_range(.5, .86)])
	for i in v.size():
		var p := v[i].normalized()
		for c in cuts:
			var d: float = p.dot(c[0]) - c[1]
			if d > 0:
				p -= c[0] * d
		v[i] = p
	a[Mesh.ARRAY_VERTEX] = v
	var st := SurfaceTool.new()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	st.create_from(m, 0)
	st.generate_normals()
	return st.commit()

## Шөптің қанша бөлігі салынады (графика сапасына қарай)
func share(k: float) -> void:
	for c in get_children():
		var mm: MultiMesh = c.multimesh
		mm.visible_instance_count = int(mm.instance_count * k)

func follow(cam: Camera3D, land: String, dt: float, night: float, press := Vector4(0, -999, 0, 1)) -> void:
	var p := cam.global_position
	var up := p.y - maxf(g.height(p.x, p.z), 0.0)
	visible = up < 190.0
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
