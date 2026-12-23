class_name Storm extends Node3D
## Тылсымды қоршаған дауыл: бұлт дәлізі, жел ағыны, найзағай, ортасындағы тыныштық.

const EYE := Vector2(1240, 1560)     # тыныш ортасы (жолдың метрі)
const LENGTH := 2260.0
const SEA := -62.0
var kind := "storm"
var murk := 0.0
var g
var curve := Curve3D.new()
var clouds: ShaderMaterial
var gusts: ShaderMaterial
var stream: ShaderMaterial
var puffs: MultiMeshInstance3D
var rain: CPUParticles3D
var sea: MeshInstance3D
var lamp: OmniLight3D
var sky: ShaderMaterial
var flash := 0.0
var calm := 0.0
var bolts := []
var at := 0.0

static func drift(s: float) -> Vector2:
	var still := smoothstep(EYE.x - 60.0, EYE.x + 20.0, s) * (1.0 - smoothstep(EYE.y - 20.0, EYE.y + 60.0, s))
	return Vector2(sin(s * 0.0112) * 8.5 + sin(s * 0.027 + 1.0) * 3.0, cos(s * 0.0087) * 5.0 + sin(s * 0.019) * 2.0 - 1.0) * (1.0 - still) * smoothstep(0.0, 120.0, s)

func _init(game) -> void:
	g = game
	seed(8)
	for i in 25:
		var z := -i * 95.0
		curve.add_point(Vector3(sin(i * 0.8) * 46.0, sin(i * 0.63) * 12.0, z), Vector3(-cos(i * 0.8) * 12.0, 0, 32), Vector3(cos(i * 0.8) * 12.0, 0, -32))
	curve.bake_interval = 2.0
	clouds = ShaderMaterial.new()
	clouds.shader = preload("res://shaders/puff.gdshader")
	clouds.set_shader_parameter("pic", Land.pic("puff.png"))
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var xs := []
	for i in 1900:
		var s := randf_range(-120.0, LENGTH + 160.0)
		var eye := s > EYE.x and s < EYE.y
		var f := frame(clampf(s, 0, curve.get_baked_length()))
		var a := randf() * TAU
		var r := randf_range(34.0, 92.0)
		if eye:
			r = randf_range(150.0, 210.0)
			a = randf_range(-0.5, PI + 0.5)
		elif sin(a) < -0.45 and randf() < 0.6:
			continue
		if s > LENGTH - 160.0:
			r += (s - LENGTH + 160.0) * 0.35
		var k := randf_range(22.0, 46.0) * (1.7 if eye else 1.0)
		var p: Vector3 = f.origin + f.basis.x * cos(a) * r + f.basis.y * sin(a) * r * 0.8
		p.y = maxf(p.y, SEA + 14.0)
		xs.append(Transform3D(Basis.from_scale(Vector3.ONE * k), p))
	xs.shuffle()
	puffs = _many(q, clouds, xs)
	# Жел ағыны
	gusts = ShaderMaterial.new()
	gusts.shader = preload("res://shaders/gust.gdshader")
	var ribbon := QuadMesh.new()
	ribbon.size = Vector2(0.24, 26.0)
	ribbon.orientation = PlaneMesh.FACE_Y
	var gs := []
	for i in 2600:
		var s := randf_range(10.0, LENGTH - 40.0)
		if s > EYE.x - 10.0 and s < EYE.y + 10.0:
			continue
		var a := randf() * TAU
		var r := randf_range(1.6, 4.6)
		var c := center(s)
		var ahead := center(s + 6.0) - c
		gs.append(Transform3D(Basis.looking_at(ahead.normalized()).rotated(ahead.normalized(), randf() * PI), c + Vector3(cos(a) * r, sin(a) * r, 0)))
	_many(ribbon, gusts, gs)
	_tunnel()
	# Теңіз және батқан кемелер
	var img := Image.create(1, 1, false, Image.FORMAT_RGF)
	img.set_pixel(0, 0, Color(SEA - 40.0, 0, 0))
	var plane := PlaneMesh.new()
	plane.size = Vector2(1500, 1500)
	plane.subdivide_width = 180
	plane.subdivide_depth = 180
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/water.gdshader")
	for it in [["ground", ImageTexture.create_from_image(img)], ["clouds", Land.pic("clouds.png")], ["waves", Kit.grain(true, 0.02, 4)], ["origin", Vector2(-99999, -99999)], ["extent", Vector2(2, 2)], ["level", SEA], ["swell", 4.2], ["chop", 0.7], ["foam", 0.0], ["deep", Color("0a1418")], ["shallow", Color("16262b")]]:
		m.set_shader_parameter(it[0], it[1])
	sea = Kit.part(self, plane, m, Vector3(0, SEA, 0))
	for it in [[260.0, -34.0, 30.0], [560.0, 26.0, -160.0], [820.0, -20.0, 75.0], [1090.0, 38.0, 200.0], [1400.0, -30.0, 15.0], [1760.0, 28.0, -60.0]]:
		var f := frame(it[0])
		var h := Coast.hull(self, Land.surf("wood", Color("5b5047"), 0.5, true), int(it[0]))
		h.position = Vector3(f.origin.x + it[1], SEA - 1.2, f.origin.z)
		h.rotation_degrees = Vector3(randf_range(-24, 24), it[2], randf_range(18, 38))
		h.scale = Vector3.ONE * 2.2
	rain = CPUParticles3D.new()
	var drop := QuadMesh.new()
	drop.size = Vector2(0.012, 1.1)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.albedo_color = Color(0.7, 0.78, 0.86, 0.28)
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	drop.material = dm
	rain.mesh = drop
	rain.amount = 900
	rain.lifetime = 0.7
	rain.preprocess = 0.7
	rain.local_coords = false
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(16, 9, 18)
	rain.direction = Vector3(0.15, -1, 0)
	rain.spread = 3.0
	rain.initial_velocity_min = 26.0
	rain.initial_velocity_max = 34.0
	rain.gravity = Vector3.ZERO
	add_child(rain)
	lamp = Kit.lamp(self, Color("cfdcff"), 0.0, 260)
	_light()

func _many(mesh: Mesh, m: Material, xs: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-600, -300, -2900), Vector3(1200, 600, 3400))
	add_child(n)
	return n

## Ағынның өзі: ойыншы соның ішінде ұшуы керек.
func _tunnel() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := 7.0
	var n := int((LENGTH - 30.0) / step)
	var sides := 18
	var rings := []
	for i in n:
		var s := 14.0 + i * step
		var f := frame(s)
		var c := center(s)
		var fade := smoothstep(14.0, 70.0, s) * (1.0 - smoothstep(EYE.x - 60.0, EYE.x, s) * (1.0 - smoothstep(EYE.y, EYE.y + 60.0, s)))
		var ring := []
		for k in sides + 1:
			var a := TAU * k / sides
			ring.append([c + (f.basis.x * cos(a) + f.basis.y * sin(a)) * 4.7, Vector2(float(k) / sides, s), fade])
		rings.append(ring)
	for i in n - 1:
		for k in sides:
			for q in [rings[i][k], rings[i + 1][k], rings[i][k + 1], rings[i][k + 1], rings[i + 1][k], rings[i + 1][k + 1]]:
				st.set_color(Color(1, 1, 1, q[2]))
				st.set_uv(q[1])
				st.add_vertex(q[0])
	st.index()
	stream = ShaderMaterial.new()
	stream.shader = preload("res://shaders/stream.gdshader")
	stream.set_shader_parameter("clouds", Land.pic("clouds.png"))
	Kit.part(self, st.commit(), stream).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func quality(high: bool) -> void:
	puffs.multimesh.visible_instance_count = -1 if high else int(puffs.multimesh.instance_count * 0.55)

func _light() -> void:
	var env: Environment = g.env
	var dome := Sky.new()
	sky = ShaderMaterial.new()
	sky.shader = preload("res://shaders/heaven.gdshader")
	for it in [["clouds", Land.pic("clouds.png")], ["sun_dir", Vector3(0.3, 0.5, -0.6)], ["zenith", Color("2b343d")], ["low", Color("3a444c")], ["warm", Color("8b8f8c")], ["cover", 0.95], ["storm", 2.2], ["ring", 1.0]]:
		sky.set_shader_parameter(it[0], it[1])
	dome.sky_material = sky
	dome.radiance_size = Sky.RADIANCE_SIZE_64
	dome.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.sky = dome
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8695a3")
	env.ambient_light_energy = 0.75
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color("2b333a")
	env.fog_density = 0.0045
	env.fog_height_density = 0.0
	env.fog_sun_scatter = 0.0
	env.fog_sky_affect = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 0.95
	var l: DirectionalLight3D = g.moon
	l.visible = true
	l.look_at_from_position(Vector3(3, 8, -4), Vector3.ZERO)
	l.light_color = Color("c4d2de")
	l.light_energy = 0.65
	l.directional_shadow_max_distance = 40

## Жолдың s метріндегі орны мен бағыты.
func frame(s: float) -> Transform3D:
	var p := curve.sample_baked(clampf(s, 0.0, curve.get_baked_length()))
	var q := curve.sample_baked(clampf(s + 4.0, 0.0, curve.get_baked_length()))
	var d := (q - p).normalized() if q.distance_to(p) > 0.1 else Vector3.FORWARD
	return Transform3D(Basis.looking_at(d), p)

func center(s: float) -> Vector3:
	var f := frame(s)
	var o := drift(s)
	return f.origin + f.basis.x * o.x + f.basis.y * o.y

func strike(p: Vector3) -> void:
	flash = 1.0
	lamp.global_position = p
	clouds.set_shader_parameter("bolt", p)
	var pts := []
	var top := p + Vector3(randf_range(-25, 25), 95, randf_range(-15, 15))
	var low := Vector3(p.x + randf_range(-9, 9), SEA, p.z + randf_range(-9, 9))
	for i in 25:
		var u := i / 24.0
		var c := top.lerp(p, u * 2.0) if u < 0.5 else p.lerp(low, u * 2.0 - 1.0)
		pts.append(c + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * (2.6 if i != 12 else 0.0))
	var m := Kit.mat(Color("dbe6ff"), 9.0, 0.0).duplicate()
	var n := Kit.pivot(self)
	Kit.part(n, Kit.tube(pts, 0.34, 0.2, 5), m)
	for k in 3:
		var a: Vector3 = pts[4 + k * 5]
		var side := [a]
		for i in 6:
			side.append(side[-1] + Vector3(randf_range(-5, 5), -4.5, randf_range(-5, 5)))
		Kit.part(n, Kit.tube(side, 0.16, 0.02, 4), m)
	var tw := n.create_tween()
	tw.tween_interval(0.16)
	tw.tween_callback(n.queue_free)

func _process(dt: float) -> void:
	flash = maxf(flash - dt * 3.2, 0.0)
	var f := flash * (0.75 + 0.25 * sin(g.time * 70.0))
	clouds.set_shader_parameter("flash", f)
	sky.set_shader_parameter("flash", f * 0.35)
	lamp.light_energy = f * 14.0
	var c: Vector3 = g.cam.global_position
	sea.global_position = Vector3(snappedf(c.x, 8.0), SEA, snappedf(c.z, 8.0))
	rain.global_position = c + Vector3(0, 7, -9)
	rain.emitting = calm < 0.3
	gusts.set_shader_parameter("strong", 1.0 - calm)
	stream.set_shader_parameter("strong", 1.0 - calm)
	# Дауылдың ортасы: бұлт ашылып, күн түседі
	var env: Environment = g.env
	env.ambient_light_energy = lerpf(1.1, 1.3, calm)
	env.fog_density = lerpf(0.0045, 0.0007, calm)
	env.fog_light_color = Color("2b333a").lerp(Color("9aa7ad"), calm)
	g.moon.light_energy = lerpf(0.65, 2.1, calm)
	g.moon.light_color = Color("c4d2de").lerp(Color("ffe6c4"), calm)
	for it in [["zenith", Color("2b343d"), Color("3f78ad")], ["low", Color("3a444c"), Color("c3c4bd")], ["warm", Color("8b8f8c"), Color("ffd9a0")]]:
		sky.set_shader_parameter(it[0], it[1].lerp(it[2], calm))
	sky.set_shader_parameter("cover", lerpf(0.95, 0.10, calm))
	sky.set_shader_parameter("storm", lerpf(2.2, 1.15, calm))
	clouds.set_shader_parameter("thick", lerpf(1.0, 0.10, calm))
	sea.material_override.set_shader_parameter("deep", Color("0a1418").lerp(Color("0c3140"), calm))
	sea.material_override.set_shader_parameter("swell", lerpf(4.2, 0.9, calm))
	clouds.set_shader_parameter("dark", Color("161b21").lerp(Color("5f6b77"), calm))
	clouds.set_shader_parameter("lit", Color("76828e").lerp(Color("e2dccf"), calm))
	clouds.set_shader_parameter("haze", Color("2a323a").lerp(Color("a9b6bd"), calm))

func clear_at(_p: Vector3) -> bool: return true
func height(_p: Vector3) -> float: return SEA
func on(p: Vector3) -> Vector3: return p
func camera(p: Vector3) -> Vector3: return Vector3(p.x, maxf(p.y, SEA + 9.0), p.z)
func boom(_a: Vector3, _b: Vector3) -> float: return 1.0
