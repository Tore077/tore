class_name WFx extends Node3D
## Киноға ұқсататын әсерлер. Әрқайсысы бөлек: баптауда қосылады, өшеді. Суретке: --no=rays,dust,film
var on := {rays = true, dust = true, film = true}
var w                                # WWorld
var shade := 0.0                     # 0 ашық жер, 1 қалың ағаштың асты
var motes: MultiMeshInstance3D
var film: CanvasLayer
var focus: CameraAttributesPractical
var puffs := []                      # аяқ астынан көтерілген шаң
var _n := 0
var _last := {}                      # кім -> соңғы қадамының фазасы
var _air := 0.0
var _lens := 0.0

func setup(world) -> void:
	w = world
	for k in w.args.get("no", "").split(",", false):
		on[k] = false
	_motes()
	_film()
	for i in 14:
		puffs.append(_puff())
	focus = CameraAttributesPractical.new()
	focus.dof_blur_amount = .07
	w.cam.attributes = focus
	var e: Environment = w.day.env
	e.volumetric_fog_albedo = Color(.93, .95, 1.0)
	e.volumetric_fog_anisotropy = .72
	e.volumetric_fog_length = 120.0
	e.volumetric_fog_detail_spread = 2.0
	e.volumetric_fog_ambient_inject = .12
	e.volumetric_fog_sky_affect = 0.0

func quality(l: int) -> void:
	on.high = l > 0
	RenderingServer.environment_set_volumetric_fog_volume_size([48, 64, 80, 96][l], [32, 48, 64, 64][l])
	RenderingServer.sub_surface_scattering_set_quality([RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_DISABLED, RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_LOW, RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_MEDIUM, RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_HIGH][l])
	RenderingServer.sub_surface_scattering_set_scale(.035, .02)

func tick(dt: float) -> void:
	var p: Vector3 = w.cam.global_position
	var up: float = p.y - w.ground.height(p.x, p.z)
	var k := 1.0 - exp(-dt * 1.6)
	var want: float = 0.0 if w.inside or up > 40.0 else w.flora.thick * (1.0 - smoothstep(12.0, 40.0, up))
	shade = lerpf(shade, want, k)
	_dust()
	var e: Environment = w.day.env
	var day: float = 1.0 - w.day.night()
	# көз қараңғыға үйренеді: ағаштың астында сурет ашықтау
	e.tonemap_exposure *= 1.0 + shade * .70 * day
	e.ambient_light_energy *= 1.0 + shade * .75 * day
	# жапырақтан шағылған жарық аспандай көк емес, жасыл-сары
	e.ambient_light_sky_contribution = lerpf(lerpf(.62, .78, w.day.grim), .24, shade * day)
	e.ambient_light_color = e.ambient_light_color.lerp(Color(.62, .62, .43), shade * day * .8)
	var low: float = 1.0 - smoothstep(.10, .55, w.day.high)            # күн төмен тұрса, сәуле ұзын
	var clear: bool = w.day.murk < .002 and w.day.dream < .5                # қою тұман мен түсте сәуле де, шаң да жоқ
	var r: bool = on.rays and on.get("high", true) and not w.inside and up < 160.0 and clear
	e.volumetric_fog_enabled = r
	if r:
		e.volumetric_fog_density = lerpf(.0012 + low * .0022, .0095, shade) * (1.0 - smoothstep(60.0, 160.0, up))
		w.day.sun.light_volumetric_fog_energy = lerpf(1.0, 2.3, shade) * (1.0 + low * .6)
	motes.visible = on.dust and up < 40.0 and day > .2 and w.day.gloom < .6 and w.day.wet < .3 and not w.inside and clear
	if motes.visible:
		var m := motes.material_override as ShaderMaterial
		m.set_shader_parameter("amount", lerpf(.25 + low * .35, 1.0, shade))
		m.set_shader_parameter("leaf", shade)
		m.set_shader_parameter("lit", (w.day.sun.light_color as Color) * w.day.sun.light_energy)
	film.visible = on.film
	if on.film:
		var fm: ShaderMaterial = film.get_child(0).material
		fm.set_shader_parameter("grim", w.day.grim * day)
		fm.set_shader_parameter("warm", low * day * (1.0 - w.day.gloom) * (1.0 - w.day.grim))
		fm.set_shader_parameter("night", 1.0 - day)
	# диалог кадрында фон сәл бұлдырайды: көз сөйлеп тұрған адамда қалады
	var t = w.tale
	var near_: bool = on.film and t != null and t.cine != null and t.cine.fov < 47.0 and t.cine.pos.distance_to(t.cine.look) < 9.0
	_lens = move_toward(_lens, 1.0 if near_ else 0.0, dt * 3.0)
	focus.dof_blur_far_enabled = _lens > .01
	if _lens > .01:
		var d: float = t.cine.pos.distance_to(t.cine.look) if near_ else focus.dof_blur_far_distance
		focus.dof_blur_far_distance = maxf(d + 2.6, 4.0)
		focus.dof_blur_far_transition = 14.0
		focus.dof_blur_amount = .055 * _lens

# ---------------------------------------------------------------- шаң
var _flying := false
var _jump := false

func _dust() -> void:
	var me = w.me
	var r: WEren = me.eren
	if me.on == "foot" and not r.swim:
		if r.grounded:
			step(r, r.ph, r.global_position, Vector2(r.vel.x, r.vel.z).length())
			if _jump:
				puff(r.global_position, .8)
		_jump = not r.grounded
	var d: WDragon = me.dragon
	var air: bool = d.mode == WDragon.FLY
	if _flying and not air and d.is_visible_in_tree():
		var p := d.global_position
		var y: float = w.ground.height(p.x, p.z)
		if p.y - y < 9.0:                 # төбеге не қабырғаға қонса, шаң жоқ
			for i in 5:                   # айдаһар қонғанда айналасына шаң бұрқ етеді
				puff(Vector3(p.x + cos(i * 1.257) * 3.4, y, p.z + sin(i * 1.257) * 3.4), 4.2)
	_flying = air

## Адам не аң жүгіргенде, айдаһар қонғанда аяғының астынан шаң көтеріледі
func step(who: Object, phase: float, at: Vector3, v: float, size := 1.0) -> void:
	if not on.dust or w.inside:
		return
	var n := int(floor(phase / PI))
	if _last.get(who, n) != n and v > 3.6:
		puff(at, size * clampf(v / 9.0, .3, 1.2))
	_last[who] = n

func puff(at: Vector3, size := 1.0) -> void:
	if not on.dust or w.inside or at.distance_to(w.cam.global_position) > 90.0 * maxf(size, 1.0):
		return
	var q: GPUParticles3D = puffs[_n % puffs.size()]
	_n += 1
	q.global_position = at + Vector3(0, .06 * size, 0)
	q.scale = Vector3.ONE * size
	var c: Color = w.ground.tint(at.x, at.z)
	var dry := clampf((c.r - c.g) * 7.0 + .30, .12 if size < 2.0 else .5, 1.0)          # көк шөптен шаң көтерілмейді
	(q.draw_pass_1.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(c.r * .75 + .20, c.g * .70 + .17, c.b * .65 + .13, .30 * dry)
	q.restart()
	q.emitting = true

func _puff() -> GPUParticles3D:
	var q := GPUParticles3D.new()
	q.amount = 10
	q.lifetime = 1.15
	q.one_shot = true
	q.explosiveness = .92
	q.emitting = false
	q.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 5, 6))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = .22
	m.direction = Vector3(0, 1, 0)
	m.spread = 74.0
	m.initial_velocity_min = .25
	m.initial_velocity_max = 1.15
	m.gravity = Vector3(.3, -.35, .2)
	m.damping_min = 1.0
	m.damping_max = 1.8
	m.scale_min = .5
	m.scale_max = 1.2
	m.angle_max = 360.0
	var c := Curve.new()
	c.add_point(Vector2(0, .35))
	c.add_point(Vector2(1, 1.0))
	var ct := CurveTexture.new()
	ct.curve = c
	m.scale_curve = ct
	var a := Gradient.new()
	a.set_color(0, Color(1, 1, 1, 0))
	a.set_color(1, Color(1, 1, 1, 0))
	a.add_point(.16, Color(1, 1, 1, .9))
	var at := GradientTexture1D.new()
	at.gradient = a
	m.color_ramp = at
	q.process_material = m
	var d := QuadMesh.new()
	d.size = Vector2(.62, .62)
	var s := StandardMaterial3D.new()
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.vertex_color_use_as_albedo = true
	s.albedo_texture = _smoke()
	s.roughness = 1.0
	s.metallic_specular = 0.0
	s.proximity_fade_enabled = true
	s.proximity_fade_distance = .35
	d.material = s
	q.draw_pass_1 = d
	add_child(q)
	return q

static var _tex: ImageTexture
static func _smoke() -> ImageTexture:
	if _tex == null:
		var n := FastNoiseLite.new()
		n.frequency = .055
		var im := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var r := Vector2(x - 31.5, y - 31.5).length() / 31.5
				im.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - r) * 1.5, 0, 1) * clampf(.62 + n.get_noise_2d(x, y) * .9, 0, 1)))
		im.generate_mipmaps()
		_tex = ImageTexture.create_from_image(im)
	return _tex

## Күн сәулесінде қалқып жүрген тозаң, орманда түсіп жатқан жапырақ
func _motes() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = 1100
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 1100:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(r.randf(), r.randf(), r.randf()) * 24.0))
	motes = MultiMeshInstance3D.new()
	motes.multimesh = mm
	motes.custom_aabb = AABB(Vector3(-20000, -200, -10000), Vector3(40000, 3000, 20000))
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = load("res://world/motes.gdshader")
	motes.material_override = m
	add_child(motes)

# ---------------------------------------------------------------- кино түсі
func _film() -> void:
	film = CanvasLayer.new()
	film.layer = -1                      # жазулардың астында: әріп күңгірттенбейді
	var c := ColorRect.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://world/film.gdshader")
	c.material = m
	film.add_child(c)
	add_child(film)
