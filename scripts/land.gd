class_name Land extends Node3D
## Жазғы ашық жердің негізі: рельеф, шөп, шырша, жартас, су. Жайлау мен жаға осыдан шығады.

var S := 2.0             # тордың қадамы, метр
var kind := "land"
var g
var ox := -120.0
var oz := -120.0
var nx := 121
var nz := 121
var hs := PackedFloat32Array()
var solid := {}
var water := 0.0
var wet := true          # су бар ма
var big := FastNoiseLite.new()
var small := FastNoiseLite.new()
var ridge := FastNoiseLite.new()
var field: ImageTexture  # r биіктік, g шөптің қалыңдығы
static var thin := 1.0   # тексеру кезінде шөпті сирету
var grass := []          # шөп түптері: камерамен бірге жүреді
var sun := Vector3(0.6, 0.3, 0.5)
var sky: ShaderMaterial
var flash := 0.0         # найзағай жарқылы

static var stuff := {}

static func pic(n: String) -> Texture2D:
	return load("res://textures/" + n)

## Сурет түскен материал: rock, wood, soil, sand.
static func surf(n: String, tint := Color.WHITE, size := 0.3, own := false, moss := 0.0, depth := 1.0, rough := 0.9) -> ShaderMaterial:
	var key := [n, tint, size, own, moss, depth, rough]
	if not stuff.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/surf.gdshader")
		m.set_shader_parameter("pic", pic(n + "_c.jpg"))
		m.set_shader_parameter("relief", pic(n + "_n.png"))
		m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
		m.set_shader_parameter("size", size)
		m.set_shader_parameter("own", 1.0 if own else 0.0)
		m.set_shader_parameter("moss", moss)
		m.set_shader_parameter("depth", depth)
		m.set_shader_parameter("rough", rough)
		stuff[key] = m
	return stuff[key]

# ---------------------------------------------------------------- Мұрагерлер толтырады
func shape(_x: float, _z: float) -> float: return 0.0
## Color: r соқпақ, g жартас, b құм, a шөптің қалыңдығы
func paint(_x: float, _z: float, _h: float, steep: float) -> Color: return Color(0, steep, 0, 1.0 - steep)
func inside(_p: Vector3) -> bool: return true

# ---------------------------------------------------------------- Рельеф
func _noise(sd: int) -> void:
	big.seed = sd
	big.frequency = 0.011
	small.seed = sd + 1
	small.frequency = 0.05
	ridge.seed = sd + 2
	ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridge.fractal_octaves = 4
	ridge.frequency = 0.013

func build() -> void:
	hs.resize(nx * nz)
	for iz in nz:
		for ix in nx:
			hs[iz * nx + ix] = shape(ox + ix * S, oz + iz * S)
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	var idx := PackedInt32Array()
	var img := Image.create(nx, nz, false, Image.FORMAT_RGF)
	for iz in nz:
		for ix in nx:
			var i := iz * nx + ix
			var l := hs[i - 1] if ix > 0 else hs[i]
			var r := hs[i + 1] if ix < nx - 1 else hs[i]
			var u := hs[i - nx] if iz > 0 else hs[i]
			var d := hs[i + nx] if iz < nz - 1 else hs[i]
			var n := Vector3(l - r, 2.0 * S, u - d).normalized()
			var x := ox + ix * S
			var z := oz + iz * S
			var c := paint(x, z, hs[i], 1.0 - smoothstep(0.62, 0.82, n.y))
			vs.append(Vector3(x, hs[i], z))
			ns.append(n)
			cs.append(Color(c.r, c.g, c.b, 1))
			img.set_pixel(ix, iz, Color(hs[i], c.a * (smoothstep(0.1, 0.8, hs[i] - water) if wet else 1.0), 0))
			if ix < nx - 1 and iz < nz - 1:
				idx.append_array([i, i + 1, i + nx, i + nx, i + 1, i + nx + 1])
	field = ImageTexture.create_from_image(img)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_COLOR] = cs
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/land.gdshader")
	for n in ["turf", "soil", "rock", "sand"]:
		m.set_shader_parameter(n + "_c", pic(n + "_c.jpg"))
		m.set_shader_parameter(n + "_n", pic(n + "_n.png"))
	m.set_shader_parameter("clouds", pic("clouds.png"))
	m.set_shader_parameter("level", water if wet else -99.0)
	ground_mat = m
	Kit.part(self, mesh, m)

var ground_mat: ShaderMaterial

func extent() -> Vector2:
	return Vector2(nx, nz) * S
func corner() -> Vector2:
	return Vector2(ox - S / 2.0, oz - S / 2.0)

func ground(x: float, z: float) -> float:
	var u := clampf((x - ox) / S, 0.0, nx - 1.001)
	var v := clampf((z - oz) / S, 0.0, nz - 1.001)
	var i := int(v) * nx + int(u)
	var a := u - int(u)
	var b := v - int(v)
	if a + b < 1.0:
		return hs[i] + (hs[i + 1] - hs[i]) * a + (hs[i + nx] - hs[i]) * b
	return hs[i + nx + 1] + (hs[i + nx] - hs[i + nx + 1]) * (1.0 - a) + (hs[i + 1] - hs[i + nx + 1]) * (1.0 - b)

func height(p: Vector3) -> float:
	return ground(p.x, p.z)

func on(p: Vector3) -> Vector3:
	return Vector3(p.x, height(p), p.z)

func clear_at(p: Vector3) -> bool:
	if not inside(p):
		return false
	if wet and ground(p.x, p.z) < water - 0.55:
		return false
	for s in solid.get(Vector2i(floori(p.x / 6.0), floori(p.z / 6.0)), []):
		if Vector2(p.x - s.x, p.z - s.y).length() < s.z:
			return false
	var dx := ground(p.x + 0.5, p.z) - ground(p.x - 0.5, p.z)
	var dz := ground(p.x, p.z + 0.5) - ground(p.x, p.z - 0.5)
	return dx * dx + dz * dz < 1.3

## Тас пен ағашты есепке алмағанда жүруге бола ма.
func open_at(p: Vector3) -> bool:
	if not inside(p) or (wet and ground(p.x, p.z) < water - 0.55):
		return false
	var dx := ground(p.x + 0.5, p.z) - ground(p.x - 0.5, p.z)
	var dz := ground(p.x, p.z + 0.5) - ground(p.x, p.z - 0.5)
	return dx * dx + dz * dz < 1.3

func block(p: Vector3, r: float) -> void:
	for ix in range(floori((p.x - r) / 6.0), floori((p.x + r) / 6.0) + 1):
		for iz in range(floori((p.z - r) / 6.0), floori((p.z + r) / 6.0) + 1):
			solid.get_or_add(Vector2i(ix, iz), []).append(Vector3(p.x, p.z, r + 0.35))

func camera(p: Vector3) -> Vector3:
	return Vector3(p.x, maxf(p.y, maxf(height(p), water if wet else -99.0) + 0.4), p.z)

func boom(from: Vector3, to: Vector3) -> float:
	for i in range(2, 11):
		var u := i / 10.0
		var p := from.lerp(to, u)
		if p.y < height(p) + 0.25 and u > 0.35:
			return maxf(u - 0.12, 0.25)
		for c in solid.get(Vector2i(floori(p.x / 6.0), floori(p.z / 6.0)), []):
			if c.z > 0.75 and Vector2(p.x - c.x, p.z - c.y).length() < c.z - 0.2:
				return maxf(u - 0.12, 0.22)
	return 1.0

func many(mesh: Mesh, m: Material, xs: Array, shade := true, far := 0.0) -> void:
	var cells := {}
	for x: Transform3D in xs:
		cells.get_or_add(Vector2i(floori(x.origin.x / 48.0), floori(x.origin.z / 48.0)), []).append(x)
	for k in cells:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = cells[k].size()
		for i in cells[k].size():
			mm.set_instance_transform(i, cells[k][i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		if m:
			n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if far > 0.0:
			n.visibility_range_end = far
		add_child(n)

# ---------------------------------------------------------------- Шөп
static func tuft(blades: int, h0: float, h1: float, wide: float, spread: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in blades:
		var a := randf() * TAU
		var o := Vector3(cos(a), 0, sin(a)) * sqrt(randf()) * spread
		var f := randf() * TAU
		var side := Vector3(cos(f), 0, sin(f)) * wide * randf_range(0.7, 1.2)
		var h := randf_range(h0, h1)
		var lean := Vector3(-sin(f), 0, cos(f)) * h * randf_range(-0.45, 0.45)
		var pts := [[0.0, 1.0, 0.0], [0.45, 0.85, 0.22], [0.78, 0.55, 0.6], [1.0, 0.0, 1.0]]
		for k in 3:
			var p: Array = pts[k]
			var q: Array = pts[k + 1]
			var c0: Vector3 = o + Vector3(0, h * p[0], 0) + lean * p[2]
			var c1: Vector3 = o + Vector3(0, h * q[0], 0) + lean * q[2]
			for v in [[c0 - side * p[1], p[0]], [c0 + side * p[1], p[0]], [c1 - side * q[1], q[0]], [c0 + side * p[1], p[0]], [c1 + side * q[1], q[0]], [c1 - side * q[1], q[0]]] if k < 2 else [[c0 - side * p[1], p[0]], [c0 + side * p[1], p[0]], [c1, 1.0]]:
				st.set_color(Color(v[1], 0, 0))
				st.set_normal(Vector3.UP)
				st.add_vertex(v[0])
	st.index()
	return st.commit()

func sow(count: int, tile: float, mesh: Mesh, look := {}) -> ShaderMaterial:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(0.75, 1.25)), Vector3(randf() * tile, 0, randf() * tile)))
	mm.custom_aabb = AABB(Vector3(-2000, -500, -2000), Vector3(4000, 1000, 4000))
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/grass.gdshader")
	m.set_shader_parameter("ground", field)
	m.set_shader_parameter("clouds", pic("clouds.png"))
	m.set_shader_parameter("origin", corner())
	m.set_shader_parameter("extent", extent())
	m.set_shader_parameter("tile", tile)
	for k in look:
		m.set_shader_parameter(k, look[k])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = mm.custom_aabb
	n.set_meta("full", count)
	add_child(n)
	grass.append(n)
	return m

func quality(high: bool) -> void:
	for n: MultiMeshInstance3D in grass:
		n.multimesh.visible_instance_count = int(n.get_meta("full") * (thin if thin < 1.0 else (1.0 if high else 0.45)))

# ---------------------------------------------------------------- Ағаш пен тас
static func spruce(sd: int) -> ArrayMesh:
	seed(sd)
	var tall := randf_range(9.0, 13.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var a := TAU * i / 8.0
		var b := TAU * (i + 1) / 8.0
		var p := [Vector3(cos(a) * 0.26, -0.8, sin(a) * 0.26), Vector3(cos(b) * 0.26, -0.8, sin(b) * 0.26), Vector3(cos(a) * 0.03, tall * 0.98, sin(a) * 0.03), Vector3(cos(b) * 0.03, tall * 0.98, sin(b) * 0.03)]
		for k in [0, 2, 1, 1, 2, 3]:
			var v: Vector3 = p[k]
			st.set_color(Color.WHITE)
			st.set_normal(Vector3(v.x, 0, v.z).normalized())
			st.add_vertex(v)
	st.index()
	st.set_material(surf("wood", Color("8c7765"), 0.5))
	var mesh := st.commit()
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tiers := 27
	for t in tiers:
		var u := float(t) / (tiers - 1)
		var y := lerpf(1.0, tall * 0.95, pow(u, 0.92))
		var r := lerpf(2.5, 0.42, pow(u, 0.8)) * randf_range(0.85, 1.12)
		var n := 8 - int(u * 4.0)
		var turn := randf() * TAU
		for i in n:
			var a := turn + TAU * i / n + randf_range(-0.2, 0.2)
			var rr := r * randf_range(0.8, 1.15)
			var out := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-sin(a), randf_range(-0.25, 0.25), cos(a)) * rr * 0.40
			var yy := y + randf_range(-0.22, 0.22)
			var hang := randf_range(0.8, 1.25)
			var root := Vector3(0, yy, 0)
			var mid := out * rr * 0.55 + Vector3(0, yy - rr * 0.16 * hang, 0)
			var end := out * rr + Vector3(0, yy - rr * (0.46 - u * 0.3) * hang, 0)
			var nm := (out + Vector3(0, 0.7, 0)).normalized()
			for q in [[root - side, 0.0, 1.0, 0.45], [root + side, 1.0, 1.0, 0.45], [mid - side, 0.0, 0.45, 0.8], [root + side, 1.0, 1.0, 0.45], [mid + side, 1.0, 0.45, 0.8], [mid - side, 0.0, 0.45, 0.8],
				[mid - side, 0.0, 0.45, 0.8], [mid + side, 1.0, 0.45, 0.8], [end - side, 0.0, 0.0, 1.0], [mid + side, 1.0, 0.45, 0.8], [end + side, 1.0, 0.0, 1.0], [end - side, 0.0, 0.0, 1.0]]:
				st.set_color(Color(1, 1, 1, q[3]))
				st.set_uv(Vector2(q[1], q[2]))
				st.set_normal(nm)
				st.add_vertex(q[0])
	var lm := ShaderMaterial.new()
	lm.shader = preload("res://shaders/leaf.gdshader")
	lm.set_shader_parameter("pic", pic("branch.png"))
	lm.set_shader_parameter("tint", Vector3(1.5, 1.55, 1.25))
	st.index()
	st.set_material(lm)
	return st.commit(mesh)

## Қырлы жартас: шумен майысқан шар, жазықтықтармен кесілген.
static func crag(sd: int, cuts := 9, seg := 26) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var arr := Kit.ball(1.0, seg, seg / 2).get_mesh_arrays()
	var n := FastNoiseLite.new()
	n.seed = sd
	n.frequency = 1.1
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var planes := []
	for i in cuts:
		planes.append([Vector3(rng.randfn(), rng.randfn() * 0.8, rng.randfn()).normalized(), rng.randf_range(0.55, 0.86)])
	for i in vs.size():
		var v := vs[i]
		for p in planes:
			var o: float = v.dot(p[0]) - p[1]
			if o > 0:
				v -= p[0] * o * 0.94
		vs[i] = v * (1.0 + n.get_noise_3dv(vs[i] * 1.6) * 0.22)
	arr[Mesh.ARRAY_VERTEX] = vs
	return Kit.smooth(arr)

## Жұмсақ жалын: бұлт суретінен жасалған жарық түйіндер.
static func flame(parent: Node3D, big := 1.0) -> CPUParticles3D:
	var p := Kit.sparks(parent, Color(1.0, 0.55, 0.18, 0.75), 46, 0.85, 0.1, {speed = 2.0 * big, radius = 0.17 * big, spread = 9.0, pos = Vector3(0, 0.22, 0), to = Color(0.7, 0.08, 0.01)})
	var q := QuadMesh.new()
	q.size = Vector2(0.62, 0.86) * big
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = pic("puff.png")
	m.albedo_color = Color(1.5, 1.35, 1.2)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	q.material = m
	p.mesh = q
	p.angle_min = -180
	p.angle_max = 180
	p.angular_velocity_min = -60
	p.angular_velocity_max = 60
	var c := Curve.new()
	c.add_point(Vector2(0, 0.55))
	c.add_point(Vector2(0.25, 1.0))
	c.add_point(Vector2(1, 0.15))
	p.scale_amount_curve = c
	return p

## Көп бөлшекті бір торға біріктіреді: сызуға жеңіл.
static func fuse(n: Node3D, m: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in n.get_children():
		if c is MeshInstance3D and c.material_override == m:
			st.append_from(c.mesh, 0, c.transform)
			n.remove_child(c)
			c.free()
	Kit.part(n, st.commit(), m)

func pool(at: Vector3, size: Vector2, look := {}, cut := 60) -> ShaderMaterial:
	var q := PlaneMesh.new()
	q.size = size
	q.subdivide_width = cut
	q.subdivide_depth = cut
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/water.gdshader")
	m.set_shader_parameter("ground", field)
	m.set_shader_parameter("clouds", pic("clouds.png"))
	m.set_shader_parameter("waves", Kit.grain(true, 0.02, 4))
	m.set_shader_parameter("origin", corner())
	m.set_shader_parameter("extent", extent())
	m.set_shader_parameter("level", at.y)
	for k in look:
		m.set_shader_parameter(k, look[k])
	var n := Kit.part(self, q, m, at)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

# ---------------------------------------------------------------- Жарық
func light(look: Dictionary) -> void:
	var env: Environment = g.env
	var dome := Sky.new()
	sky = ShaderMaterial.new()
	sky.shader = preload("res://shaders/heaven.gdshader")
	sky.set_shader_parameter("clouds", pic("clouds.png"))
	sky.set_shader_parameter("sun_dir", look.sun)
	for k in look.get("sky", {}):
		sky.set_shader_parameter(k, look.sky[k])
	dome.sky_material = sky
	dome.radiance_size = Sky.RADIANCE_SIZE_128
	dome.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.sky = dome
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = look.get("ambient", 1.0)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = look.get("fog", Color("9aa3a8"))
	env.fog_light_energy = 1.0
	env.fog_density = look.get("thick", 0.0022)
	env.fog_aerial_perspective = 0.55
	env.fog_sun_scatter = look.get("scatter", 0.03)
	env.fog_height = look.get("mist_y", 1.0)
	env.fog_height_density = look.get("mist", 0.05)
	env.fog_sky_affect = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = look.get("exposure", 1.15)
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = look.get("color", 1.05)
	env.glow_intensity = 0.55
	env.glow_bloom = 0.03
	var l: DirectionalLight3D = g.moon
	l.visible = true
	l.look_at_from_position(look.sun.normalized() * 10.0, Vector3.ZERO)
	l.light_color = look.get("tint", Color("ffd9b0"))
	l.light_energy = look.get("power", 1.4)
	l.light_angular_distance = 0.8
	l.directional_shadow_max_distance = 140
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun = look.sun

func _process(dt: float) -> void:
	var f: Vector3 = g.hero.global_position if g.hero else Vector3.ZERO
	for n in grass:
		n.material_override.set_shader_parameter("eye", g.cam.global_position)
		n.material_override.set_shader_parameter("feet", f)
	flash = maxf(flash - dt * 2.5, 0.0)
	if sky:
		sky.set_shader_parameter("flash", flash * flash)
