class_name Den extends Node3D
## Ұлан жатқан үңгір. Төбесінен бір ғана жарық түседі, түнде ортада от жанады.

const R := 12.5
const BED := Vector3(0, 0, -6.5)
const ENTER := Vector3(0.5, 0, 12.0)
const FIRE := Vector3(-3.4, 0, 3.6)
var kind := "den"
var murk := 0.035
var g
var shaft: SpotLight3D
var pool: OmniLight3D
var heat := 0.0          # оттың күші
var flame: CPUParticles3D
var sparks: CPUParticles3D
var glow: OmniLight3D
var logs := []
var pit: Node3D
var beam: ShaderMaterial

func _init(game) -> void:
	g = game
	seed(5)
	var n := FastNoiseLite.new()
	n.seed = 3
	n.frequency = 0.09
	var rock := Land.surf("rock", Color("8d877d"), 0.17, false, 0.0, 1.2)
	var arr := Kit.ball(17, 90, 46).get_mesh_arrays()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in vs.size():
		var v := vs[i]
		v *= 1.0 + n.get_noise_3dv(v) * 0.4 + n.get_noise_3dv(v * 3.3) * 0.12
		v.y = maxf(v.y * 0.72, -0.5)
		if v.z > 9.0 and absf(v.x) < 3.0 and v.y < 4.0:
			v.z += 7.0
		vs[i] = v
	arr[Mesh.ARRAY_VERTEX] = vs
	Kit.part(self, Kit.smooth(arr), rock)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-20, 20):
		for z in range(-20, 28):
			var q := [Vector3(x, 0, z), Vector3(x + 1, 0, z), Vector3(x, 0, z + 1), Vector3(x + 1, 0, z + 1)]
			for i in 4:
				q[i].y = n.get_noise_2d(q[i].x * 5, q[i].z * 5) * 0.12 - 0.05
			for i in [0, 1, 2, 2, 1, 3]:
				st.add_vertex(q[i])
	st.generate_normals()
	Kit.part(self, st.commit(), Land.surf("soil", Color("9a9084"), 0.34, false, 0.0, 1.0))
	for i in 46:
		var a := randf() * TAU
		if absf(wrapf(a - PI / 2, -PI, PI)) < 0.36:
			continue
		var r := randf_range(12.2, 15.0)
		var k := randf_range(0.6, 2.4)
		Kit.part(self, Land.crag(600 + i % 9, 10, 20), rock, Vector3(cos(a) * r, k * 0.2, sin(a) * r), Vector3(randf() * 40, randf() * 360, randf() * 40), Vector3(k, k * randf_range(0.7, 1.6), k))
		var b := randf() * TAU
		var br := randf_range(4, 12)
		var h := randf_range(0.8, 3.4)
		if Vector2(cos(b) * br - 2.0, sin(b) * br + 4.0).length() > 3.0:
			Kit.part(self, Kit.tube([Vector3.ZERO, Vector3(0.05, -h * 0.4, 0), Vector3(0.02, -h, 0.03)], randf_range(0.2, 0.5), 0.015, 11), rock, Vector3(cos(b) * br, 11.4 - br * 0.3, sin(b) * br))
	# Үйінді: Ұланның айналасына жиналған тас
	for i in 26:
		var a := i * TAU / 26.0
		var p := BED + Vector3(cos(a) * randf_range(3.6, 4.6), 0.05, sin(a) * randf_range(2.6, 3.4) - 0.6)
		if p.z > BED.z + 1.0 and absf(p.x) < 3.2:
			continue
		Kit.part(self, Land.crag(620 + i % 7, 9, 14), rock, p, Vector3(randf() * 60, randf() * 360, 0), Vector3.ONE * randf_range(0.3, 0.8))
	# Төбедегі саңылау
	Kit.part(self, Land.crag(650, 9, 16), Kit.mat(Color("cfdbe6"), 0.7, 0.0), Vector3(2.5, 9.9, -3.5), Vector3.ZERO, Vector3(1.0, 0.25, 0.6)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam = ShaderMaterial.new()
	beam.shader = preload("res://shaders/beam.gdshader")
	beam.set_shader_parameter("clouds", Land.pic("clouds.png"))
	var tube := Kit.cone(0.55, 2.1, 10.0, 40)
	tube.cap_top = false
	tube.cap_bottom = false
	Kit.part(self, tube, beam, Vector3(2.45, 4.9, -3.1), Vector3(5, 0, 1)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shaft = SpotLight3D.new()
	shaft.position = Vector3(2.4, 8.6, -3.4)
	shaft.rotation_degrees = Vector3(-83, 20, 0)
	shaft.spot_range = 13
	shaft.spot_angle = 17
	shaft.spot_angle_attenuation = 0.6
	shaft.shadow_enabled = true
	shaft.light_volumetric_fog_energy = 1.0
	add_child(shaft)
	pool = Kit.lamp(self, Color("b8c8d8"), 0.5, 13, Vector3(2.4, 3.4, -2.6))
	Kit.sparks(self, Color(0.9, 0.93, 1.0, 0.35), 60, 7.0, 0.012, {speed = 0.12, area = Vector3(1.6, 4.5, 1.6), pos = Vector3(2.0, 5.0, -4.6), spread = 180.0}).preprocess = 7.0
	# Ошақ
	pit = Kit.pivot(self, FIRE)
	for i in 10:
		var a := TAU * i / 10.0
		Kit.part(pit, Land.crag(640 + i % 5, 8, 10), rock, Vector3(cos(a) * 0.72, 0.05, sin(a) * 0.72), Vector3(randf() * 60, randf() * 360, 0), Vector3.ONE * randf_range(0.14, 0.24))
	var wood := Land.surf("wood", Color("6b5949"), 1.4, true)
	for i in 5:
		Kit.part(pit, Kit.cone(0.045, 0.065, 0.85, 7), wood, Vector3(0, 0.14, 0), Vector3(74, i * 72, 0))
	flame = Land.flame(pit)
	sparks = Kit.sparks(pit, Color(1.0, 0.7, 0.3), 14, 2.6, 0.014, {speed = 1.9, radius = 0.3, spread = 28.0, pos = Vector3(0, 0.5, 0), to = Color(1, 0.2, 0.05), on = false})
	glow = Kit.lamp(pit, Color("ffae70"), 0.0, 15, Vector3(0, 1.1, 0))
	glow.shadow_enabled = true
	for q in [Vector3(6.8, 0, 6.2), Vector3(-9.2, 0, -1.8), Vector3(7.6, 0, 0.6), Vector3(-7.4, 0, 8.0)]:
		var l := Kit.pivot(self, q, Vector3(0, randf() * 360, 0))
		for i in 3:
			Kit.part(l, Kit.tube([Vector3(-0.5, 0, 0), Vector3(0, 0.04, 0.03), Vector3(0.5, 0.0, -0.02)], 0.06, 0.045, 7), wood, Vector3(0, 0.07 + 0.09 * (i / 2), (i % 2) * 0.14))
		logs.append(l)
	light(false)

func light(night: bool) -> void:
	var env: Environment = g.env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("020203")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("4a5668") if not night else Color("3a4158")
	env.ambient_light_energy = 1.3 if not night else 0.8
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color("0b0d11")
	env.fog_density = 0.012
	env.fog_height_density = 0.0
	env.fog_sun_scatter = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.85
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.0
	env.glow_intensity = 0.6
	env.glow_bloom = 0.04
	g.moon.visible = false
	shaft.light_color = Color("dfe6ea") if not night else Color("93a9d6")
	shaft.light_energy = 34.0 if not night else 9.0
	pool.light_energy = 2.6 if not night else 0.7
	beam.set_shader_parameter("strong", 0.17 if not night else 0.06)
	beam.set_shader_parameter("tint", Color("d9e2e8") if not night else Color("8da4d6"))

func stoke(v: float) -> void:
	heat = clampf(v, 0.0, 1.1)
	flame.emitting = heat > 0.05
	sparks.emitting = heat > 0.2
	flame.scale = Vector3.ONE * lerpf(0.45, 1.15, heat)
	flame.initial_velocity_max = lerpf(0.9, 2.5, heat)

func _process(_dt: float) -> void:
	glow.light_energy = heat * (5.6 + sin(g.time * 11.0) * 0.35 + sin(g.time * 17.3) * 0.25)
	glow.omni_range = lerpf(6.0, 16.0, heat)

func clear_at(p: Vector3) -> bool:
	if Vector2(p.x, p.z).length() > R and not (absf(p.x) < 1.8 and p.z > 0 and p.z < 16.0):
		return false
	if Vector2((p.x - BED.x) / 3.9, (p.z - BED.z) / 3.5).length() < 1.0:
		return false
	return Kit.flat(p - FIRE).length() > 0.85

func height(_p: Vector3) -> float:
	return 0.0
func on(p: Vector3) -> Vector3:
	return Vector3(p.x, 0, p.z)

func camera(p: Vector3) -> Vector3:
	var f := Vector2(p.x, p.z)
	if f.length() > 12.6 and not (absf(p.x) < 2.0 and p.z > 0):
		f = f.normalized() * 12.6
	return Vector3(f.x, clampf(p.y, 0.3, 7.5), f.y)

func boom(_from: Vector3, _to: Vector3) -> float:
	return 1.0
