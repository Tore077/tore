class_name WWater extends Node3D
## Мұхит (камераға ілеседі), көлдер мен өзендер.
var sea: MeshInstance3D
var mats: Array[ShaderMaterial] = []

var bog: ImageTexture                # батпақ қай жерде: Тұман ойпаты
var bog_box := Vector4.ZERO

func setup(g: WGround, d: Dictionary) -> void:
	_bog(g, d.rid.find("tuman") + 1)
	sea = MeshInstance3D.new()
	sea.mesh = _disc()
	sea.material_override = _mat(g, 0)
	sea.custom_aabb = AABB(Vector3(-40000, -20, -40000), Vector3(80000, 40, 80000))
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	var lm := _mat(g, 1)
	lm.set_shader_parameter("deep", Color(.02, .075, .085))
	lm.set_shader_parameter("murk", 5.0)
	for l in d.lakes:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var c: Array = l.cells
		var y: float = l.level
		for i in range(0, c.size(), 2):
			var x: float = (float(l.at[0]) + c[i]) * 10.0 - 16500.0
			var z: float = (float(l.at[1]) + c[i + 1]) * 10.0 - 8000.0
			for q in [[0, 0], [10, 0], [0, 10], [10, 0], [10, 10], [0, 10]]:
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(x + q[0], y, z + q[1]))
		_put(st.commit(), lm)
	for r in d.rivers:
		var rm := _mat(g, 2)
		rm.set_shader_parameter("deep", Color(.028, .075, .075))
		rm.set_shader_parameter("murk", 2.6)
		_put(_ribbon(r), rm)

func _bog(g: WGround, id: int) -> void:
	var a := Vector2i(1650, 800)
	var b := Vector2i.ZERO
	for j in 800:
		for i in 1650:
			if g.region[j * 1650 + i] == id:
				a = Vector2i(mini(a.x, i), mini(a.y, j))
				b = Vector2i(maxi(b.x, i), maxi(b.y, j))
	a -= Vector2i(6, 6)
	b += Vector2i(7, 7)
	var s := b - a
	var px := PackedByteArray()
	px.resize(s.x * s.y)
	for j in s.y:
		for i in s.x:
			px[j * s.x + i] = 255 if g.region[(j + a.y) * 1650 + i + a.x] == id else 0
	var im := Image.create_from_data(s.x, s.y, false, Image.FORMAT_L8, px)
	im.resize(s.x / 2, s.y / 2, Image.INTERPOLATE_CUBIC)
	im.resize(s.x / 4, s.y / 4, Image.INTERPOLATE_BILINEAR)          # шеті жайылсын: жағадағы су да батпақ
	bog = ImageTexture.create_from_image(im)
	bog_box = Vector4(a.x * 20.0 - 16500.0, a.y * 20.0 - 8000.0, 1.0 / (s.x * 20.0), 1.0 / (s.y * 20.0))

func _put(m: Mesh, mat: Material) -> void:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func _mat(g: WGround, kind: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://world/water.gdshader")
	m.set_shader_parameter("height_map", g.tex)
	m.set_shader_parameter("light_map", load("res://world/data/light.png"))
	m.set_shader_parameter("misc_map", load("res://world/data/misc.png"))
	m.set_shader_parameter("waves", load("res://world/data/waves.png"))
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("bog_map", bog)
	m.set_shader_parameter("bog_box", bog_box)
	m.render_priority = [-2, -1, -1][kind]
	mats.append(m)
	return m

func _disc() -> ArrayMesh:
	var v := PackedVector3Array([Vector3.ZERO])
	var ix := PackedInt32Array()
	var n := 160
	var rings := 150
	for i in rings:
		var t := (i + 1.0) / rings
		var r := 260.0 * t + 38000.0 * pow(t, 6.5)
		for j in n:
			var a := TAU * j / n
			v.append(Vector3(cos(a) * r, 0, sin(a) * r))
	for j in n:
		ix.append_array([0, 1 + j, 1 + (j + 1) % n])
	for i in rings - 1:
		for j in n:
			var a := 1 + i * n + j
			var b := 1 + i * n + (j + 1) % n
			ix.append_array([a, a + n, b, b, a + n, b + n])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = ix
	var nn := PackedVector3Array()
	nn.resize(v.size())
	nn.fill(Vector3.UP)
	arr[Mesh.ARRAY_NORMAL] = nn
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

func _ribbon(r: Dictionary) -> ArrayMesh:
	var p: Array = r.p
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.0
	var k := 6
	for i in p.size():
		var a := Vector2(p[maxi(i - 1, 0)][0], p[maxi(i - 1, 0)][1])
		var b := Vector2(p[mini(i + 1, p.size() - 1)][0], p[mini(i + 1, p.size() - 1)][1])
		var t := (b - a).normalized()
		var c := Vector2(p[i][0], p[i][1]) * 10.0 - Vector2(16500, 8000)
		if i:
			along += c.distance_to(Vector2(p[i - 1][0], p[i - 1][1]) * 10.0 - Vector2(16500, 8000))
		var w: float = (r.w[i] + 1.1) * 10.0
		var f := t if not r.up else -t                        # «Кері өзен» жоғары қарай ағады
		for j in k + 1:
			var s := j / float(k) * 2.0 - 1.0
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(s * .5 + .5, along if not r.up else -along))
			st.set_color(Color(f.x * .5 + .5, f.y * .5 + .5, 0))
			st.add_vertex(Vector3(c.x - t.y * w * s, r.level[i] + 0.02, c.y + t.x * w * s))
	for i in p.size() - 1:
		for j in k:
			var a := i * (k + 1) + j
			for q in [a, a + 1, a + k + 1, a + 1, a + k + 2, a + k + 1]:
				st.add_index(q)
	return st.commit()

func follow(cam: Camera3D) -> void:
	var p := cam.global_position
	sea.global_position = Vector3(snappedf(p.x, 4.0), 0, snappedf(p.z, 4.0))
