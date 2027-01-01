class_name WDay extends Node3D
## Күн мен түн, аспан, тұман. hour: 0..24
var hour := 9.0
var speed := 0.0
var sun: DirectionalLight3D
var env: Environment
var sky: ShaderMaterial
var gloom := 0.0
var haze := 1.0
var haze_col := Color(.62, .70, .80)
var storm := 0.2
var eye := 1.0                       # жақын кадрда беттің жарығына қарай ашықтық (WTale._eye)
var murk := 0.0                      # қою тұман: 0 жоқ, .05 жиырма қадамнан әрі көрінбейді
var murk_col := Color(.42, .50, .50)
var murk_sun := 0.0                  # тұманнан күн қаншалық өтеді: 0 мүлде өтпейді, 1 ашық күндей (таңғы сирек тұман)
var grim := 0.0                      # салқын бұлтты ауа райы (иесі жіберген видеоның көңіл күйі): 0 ашық күн, 1 тұтас бұлт, суық сұр жарық
var wet := 0.0
var dream := 0.0                     # Жоқ қаланың аспаны
var high := 1.0                      # күннің биіктігі: 1 төбеде, 0 көкжиекте
var _t := 0.0
var _last := -9.0

func setup() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 420.0
	sun.directional_shadow_split_1 = 0.06
	sun.directional_shadow_split_2 = 0.18
	sun.directional_shadow_split_3 = 0.45
	sun.directional_shadow_blend_splits = true
	sun.shadow_blur = 1.3
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.4
	sun.light_angular_distance = 0.0
	add_child(sun)
	sky = ShaderMaterial.new()
	sky.shader = preload("res://world/sky.gdshader")
	var b := FileAccess.get_file_as_bytes("res://world/data/cloud.dat")
	sky.set_shader_parameter("shape_map", _vol(b, 0, 128, 128, 64))
	sky.set_shader_parameter("fine_map", _vol(b, 128 * 128 * 64, 48, 48, 48))
	var s := Sky.new()
	s.sky_material = sky
	s.radiance_size = Sky.RADIANCE_SIZE_256
	s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.62         # көлеңке тым көкшіл болмасын
	env.ambient_light_color = Color(.60, .57, .52)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_sun_scatter = 0.12
	env.fog_aerial_perspective = 0.55
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.3
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.6
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.07
	env.adjustment_saturation = 1.22                    # қанық стиль
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	apply(0.0)

func _vol(b: PackedByteArray, o: int, w: int, h: int, d: int) -> ImageTexture3D:
	var im: Array[Image] = []
	for i in d:
		im.append(Image.create_from_data(w, h, false, Image.FORMAT_R8, b.slice(o + i * w * h, o + (i + 1) * w * h)))
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_R8, w, h, d, false, im)
	return t

func dir(th: float) -> Vector3:
	return Vector3(cos(th), sin(th) * cos(deg_to_rad(33)), sin(th) * sin(deg_to_rad(33)))

func night() -> float:
	return 1.0 - clampf(dir((hour - 6.0) / 12.0 * PI).y * 6.0 + 0.5, 0.0, 1.0)

func apply(dt: float) -> void:
	_t += dt
	hour = fposmod(hour + dt * speed, 24.0)
	var th := (hour - 6.0) / 12.0 * PI
	var s := dir(th)
	var m := dir(th + PI)
	var up := s.y
	high = up
	var day := clampf(up * 6.0 + 0.5, 0.0, 1.0)
	var is_sun := up > -0.03
	var l := s if is_sun else m
	sun.look_at_from_position(l * 100.0, Vector3.ZERO, Vector3.UP if absf(l.y) < 0.99 else Vector3.RIGHT)
	var air := exp(-0.10 / maxf(up + 0.045, 0.02))
	var warm := Color(1.0, 0.94, 0.86).lerp(Color(1.0, 0.52, 0.22), clampf(1.0 - up * 3.2, 0.0, 1.0))
	if is_sun:
		sun.light_color = warm
		sun.light_color = warm.lerp(Color(.86, .93, 1.0), grim * .85)
		sun.light_energy = 2.65 * air * (1.0 - gloom * 0.85) * (1.0 - grim * .74)
	else:
		sun.light_color = Color(.55, .68, 1.0)
		sun.light_energy = 0.30 * clampf(m.y * 4.0, 0.0, 1.0) * (1.0 - gloom * 0.7)
	RenderingServer.global_shader_parameter_set("sun_dir", Vector4(s.x, s.y, s.z, fposmod(th, TAU) if up > 0.0 else -1.0))
	sun.shadow_blur = lerpf(1.3, 3.2, grim)          # бұлттың астында көлеңке жұмсақ
	RenderingServer.global_shader_parameter_set("damp", wet)
	RenderingServer.global_shader_parameter_set("wind", Vector4(.86, .5, storm, _t))
	sky.set_shader_parameter("sun", s)
	sky.set_shader_parameter("moon", m)
	sky.set_shader_parameter("gloom", gloom)
	sky.set_shader_parameter("gloom_col", haze_col)
	sky.set_shader_parameter("cover", lerpf(.5, 1.06, pow(grim, .6)))
	sky.set_shader_parameter("grim", grim)
	env.fog_density = 0.000052 * (haze + 6.0 * grim)
	var fc := Color(.42, .64, .84).lerp(Color(.98, .58, .36), clampf(1.0 - absf(up) * 4.5, 0.0, 1.0) * .65).lerp(haze_col, gloom).lerp(Color(.58, .645, .72), grim * .88)          # алыс тау мен орман ақшыл көк қабат болып көрінеді
	env.fog_light_color = fc.lerp(Color(.06, .09, .16), 1.0 - day)
	env.fog_light_energy = lerpf(0.10, lerpf(.85, .60, grim), day)
	var mk := clampf(murk * 110.0, 0.0, 1.0)
	env.fog_sky_affect = mk
	env.fog_aerial_perspective = lerpf(lerpf(.55, .12, grim), 0.0, mk)
	env.adjustment_saturation = lerpf(1.22, .86, grim)
	env.adjustment_contrast = lerpf(1.07, 1.12, grim)
	env.fog_density = maxf(env.fog_density, murk)
	env.fog_sun_scatter = lerpf(lerpf(.12, .01, minf(grim * 1.5, 1.0)), 0.0, mk)          # бұлтты күні алыс ағаш аспаннан ашық болып кетпесін
	if mk > 0.0:
		env.fog_light_color = env.fog_light_color.lerp(murk_col * lerpf(.55, 1.0, day), mk)
		env.fog_light_energy = lerpf(env.fog_light_energy, lerpf(.11, .72, day), mk)
		sun.light_energy *= 1.0 - .96 * mk * (1.0 - murk_sun)               # тұманда күн де, көлеңке де жоқ
	sky.set_shader_parameter("murk", mk)
	var mc := env.fog_light_color.srgb_to_linear() * env.fog_light_energy
	sky.set_shader_parameter("murk_col", Vector3(mc.r, mc.g, mc.b))
	sky.set_shader_parameter("dream", dream)
	env.tonemap_exposure = lerpf(2.5, 1.0 + .16 * grim, day) * eye
	env.ambient_light_energy = lerpf(2.7, 1.10 + .34 * grim, day) * (1.0 + .35 * mk)
	env.ambient_light_color = Color(.013, .019, .034).lerp(Color(.60, .57, .52).lerp(Color(.50, .57, .66), grim), day)
