class_name Kit
## Модельдерді кодпен құрастыратын құралдар: бөлшек, түтік, қанат, жарық, ұшқын.

static var cache := {}
static var shader: Shader = preload("res://shaders/solid.gdshader")

static func mat(c: Color, glow := 0.0, facet := 1.0, snow := 0.0) -> ShaderMaterial:
	var key := [c, glow, facet, snow]
	if not cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("tint", c)
		m.set_shader_parameter("glow", glow)
		m.set_shader_parameter("facet", facet)
		m.set_shader_parameter("snow", snow)
		cache[key] = m
	return cache[key]

static func part(parent: Node3D, mesh: Mesh, m: Material, pos := Vector3.ZERO, deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.position = pos
	n.rotation_degrees = deg
	n.scale = scl
	parent.add_child(n)
	return n

static func pivot(parent: Node3D, pos := Vector3.ZERO, deg := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees = deg
	parent.add_child(n)
	return n

static func ball(r := 1.0, seg := 14, rings := 8) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = seg
	m.rings = rings
	return m

static func cone(top: float, bottom: float, h: float, seg := 10) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	return m

static func box(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m

## Нүктелер бойымен иілген түтік: мүйіз, қабырға, тырнақ, шаш.
static func tube(pts: Array, r0: float, r1: float, sides := 7) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	for i in pts.size():
		var a: Vector3 = pts[max(i - 1, 0)]
		var b: Vector3 = pts[min(i + 1, pts.size() - 1)]
		var t := (b - a).normalized()
		var u := t.cross(Vector3.RIGHT if absf(t.x) < 0.8 else Vector3.UP).normalized()
		var v := t.cross(u)
		var r := lerpf(r0, r1, float(i) / (pts.size() - 1))
		var ring := []
		for s in sides:
			var an := TAU * s / sides
			ring.append(pts[i] + (u * cos(an) + v * sin(an)) * r)
		rings.append(ring)
	for i in pts.size() - 1:
		for s in sides:
			var n := (s + 1) % sides
			for p in [rings[i][s], rings[i + 1][s], rings[i][n], rings[i][n], rings[i + 1][s], rings[i + 1][n]]:
				st.add_vertex(p)
	st.generate_normals()
	return st.commit()

static func tris(pts: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in pts:
		st.add_vertex(p)
	st.generate_normals()
	return st.commit()

static func lamp(parent: Node3D, c: Color, energy: float, reach: float, pos := Vector3.ZERO) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = energy
	l.omni_range = reach
	l.position = pos
	parent.add_child(l)
	return l

## Ұшқын, от, қар үшін жарық бөлшектер.
static func sparks(parent: Node3D, c: Color, count: int, life: float, size: float, opts := {}) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := SphereMesh.new()
	q.radius = size
	q.height = size * 2.0
	q.radial_segments = 6
	q.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if opts.get("add", true):
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = m
	p.mesh = q
	p.amount = count
	p.lifetime = life
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.local_coords = false
	p.one_shot = opts.get("once", false)
	p.explosiveness = opts.get("burst", 0.0)
	p.direction = opts.get("dir", Vector3.UP)
	p.spread = opts.get("spread", 25.0)
	p.initial_velocity_min = opts.get("speed", 1.0) * 0.5
	p.initial_velocity_max = opts.get("speed", 1.0)
	p.gravity = opts.get("gravity", Vector3.ZERO)
	p.scale_amount_min = 0.4
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX if opts.has("area") else CPUParticles3D.EMISSION_SHAPE_SPHERE
	if opts.has("area"):
		p.emission_box_extents = opts.area
	else:
		p.emission_sphere_radius = opts.get("radius", 0.1)
	var g := Gradient.new()
	g.set_color(0, c)
	g.set_color(1, Color(opts.get("to", c), 0.0))
	p.color_ramp = g
	p.position = opts.get("pos", Vector3.ZERO)
	p.emitting = opts.get("on", true)
	parent.add_child(p)
	return p

static func burst(parent: Node3D, at: Vector3, c: Color, count := 24, speed := 5.0, size := 0.07) -> void:
	var p := sparks(parent, c, count, 0.6, size, {once = true, burst = 0.95, spread = 180.0, speed = speed, gravity = Vector3(0, -7, 0)})
	p.global_position = at
	p.finished.connect(p.queue_free)

## Материалдарды осы модельге ғана тиесілі етеді (жарқылдату үшін).
static func own(root: Node) -> Array:
	var made := {}
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var m = n.material_override
		if m is ShaderMaterial:
			if not made.has(m):
				made[m] = m.duplicate()
			n.material_override = made[m]
	return made.values()

static func face(n: Node3D, dir: Vector3, dt: float, speed := 10.0) -> void:
	if Vector2(dir.x, dir.z).length() > 0.01:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-speed * dt))

static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)
