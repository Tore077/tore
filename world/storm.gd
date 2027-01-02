class_name WStorm extends MeshInstance3D
## Дауыл қабырғасы Тылсымды айнала қоршап тұр. Тек айдаһармен өтуге болады.
var line := PackedVector2Array()
var deep := 0.0                     # 0 сыртта не ішкі жақта, 1 дауылдың дәл ортасында

func setup(d: Dictionary, cloud: ImageTexture3D) -> void:
	for p in d.storm:
		line.append(Vector2(p[0] * 10.0 - 16500.0, p[1] * 10.0 - 8000.0))
	line = _round(line, 5)
	var fine := _fine(line, 4)            # перденің қыры сынық емес, жатық болуы үшін жиірек
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := fine.size()
	var base := 0
	var rounds := Vector4.ZERO          # әр қабаттың ұзындығы, км
	for l in [3, 2, 1, 0]:
		var run := 0.0
		for i in n + 1:
			var a := fine[i % n]
			var tg := (fine[(i + 1) % n] - fine[(i - 1 + n) % n]).normalized()
			var nr := Vector2(tg.y, -tg.x)
			var p: Vector2 = a + nr * (l - 1.5) * 95.0
			if i:
				run += a.distance_to(fine[(i - 1) % n]) / 1000.0
			for j in 7:
				var y := j / 6.0
				st.set_normal(Vector3(nr.x, 0, nr.y))
				st.set_uv(Vector2(run, y))
				st.set_uv2(Vector2(l, 0))
				st.add_vertex(Vector3(p.x, -8.0 + y * (1250.0 + 120.0 * l), p.y))
		rounds[l] = run
		for i in n:
			for j in 6:
				var a := base + i * 7 + j
				for q in [a, a + 7, a + 1, a + 1, a + 7, a + 8]:
					st.add_index(q)
		base += (n + 1) * 7
	mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://world/storm.gdshader")
	m.set_shader_parameter("shape_map", cloud)
	m.set_shader_parameter("rounds", rounds)
	m.render_priority = 2
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Өткір бұрыштарды дөңгелектейді: әйтпесе перденің қыры аспанда тік кесілгендей көрінеді
static func _round(src: PackedVector2Array, r: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := src.size()
	for i in n:
		var p := Vector2.ZERO
		var s := 0.0
		for k in range(-3 * r, 3 * r + 1):
			var w := exp(-pow(float(k) / r, 2.0) * .5)
			p += src[posmod(i + k, n)] * w
			s += w
		out.append(p / s)
	return out

## Әр кесіндіні k бөлікке бөліп, қисықпен жүргізеді (Катмулл мен Ром)
static func _fine(src: PackedVector2Array, k: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := src.size()
	for i in n:
		for j in k:
			out.append(src[i].cubic_interpolate(src[(i + 1) % n], src[(i - 1 + n) % n], src[(i + 2) % n], float(j) / k))
	return out

## Камера дауылға қаншалық жақын
func near(p: Vector3) -> float:
	var v := Vector2(p.x, p.z)
	var best := 1e12
	var n := line.size()
	for i in n:
		best = minf(best, v.distance_squared_to(Geometry2D.get_closest_point_to_segment(v, line[i], line[(i + 1) % n])))
	deep = smoothstep(420.0, 60.0, sqrt(best)) * smoothstep(1500.0, 1000.0, p.y)
	return deep

## Қабырғаның екі шеті камерадан қай бағытта көрінеді: шейдер сол жерін біртіндеп сиретеді
func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or line.is_empty():
		return
	var c := Vector2(cam.global_position.x, cam.global_position.z)
	var m := material_override as ShaderMaterial
	if Geometry2D.is_point_in_polygon(c, line):          # ішінде тұрса, шеті жоқ
		m.set_shader_parameter("ends", Vector2(-9, 9))
		return
	var s := Vector2.ZERO
	for p in line:
		s += p
	var mid := (s / line.size() - c).normalized()
	var a := 0.0
	var b := 0.0
	for p in line:
		var k := mid.angle_to(p - c)
		a = minf(a, k)
		b = maxf(b, k)
	m.set_shader_parameter("mid", mid)
	m.set_shader_parameter("ends", Vector2(a, b))
