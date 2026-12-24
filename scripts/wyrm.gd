class_name Wyrm extends RigidBody3D
## Физикамен қозғалатын ересек айдаһар. Дайын анимация жоқ: қанат көтеру күшін береді,
## әр қаққанда денесі шынымен серпіледі, басы тұрақтанады, құйрығы мен аяғы артынан ереді.

const MASS := 1900.0
const AREA := 46.0            # қанат ауданы, м²
const STAND := 2.05           # тұрғандағы кеуде биіктігі
const NECK := 8
const TAIL := 13
const SEG_N := 0.44
const SEG_T := 0.50
const FINGER := [[Vector3(1.0, 0, -0.10), 4.1], [Vector3(0.80, 0, -0.60), 3.9], [Vector3(0.44, 0, -0.90), 3.4], [Vector3(0.06, 0, -1.0), 2.9]]
const ARM := 1.65
const FORE := 2.45
const SHOULDER := Vector3(0.58, 0.42, 1.25)
const HIP := Vector3(0.5, -0.2, -1.35)
const THIGH := 1.25
const SHIN := 1.2

var g
var skel := Skeleton3D.new()
var seat: Node3D
var bone := {}                # аты -> нөмірі
var rest := []
var membrane := ArrayMesh.new()
var sheet: MeshInstance3D
var hide_mat: ShaderMaterial
var web_mat: ShaderMaterial
var eye_mat: ShaderMaterial
var throat: OmniLight3D
var flame: CPUParticles3D
var smoke: CPUParticles3D
var blaze: CPUParticles3D

# Басқару: сырттан беріледі
var look := Vector3.FORWARD   # ойыншы қарап тұрған бағыт
var thrust := 0.0             # W: 0..1
var brake := 0.0              # S
var tuck := 0.0               # Shift: шүйілу
var climb := 0.0              # бос орын: күшті қағу
var fire := false
var power := 1.0              # қанат қағуының күші: ашық әлемде үлкенірек
var thick := 1.0              # ауаның қоюлығы: ашық әлемде жылдамдық шексіз өспеуі үшін
var bare := false             # жердің қатты денесі жоқ әлем: жермен соқтығысуды өзі есептейді
var guide = null              # қонатын жері: осында жұмсақ апарып қондырады

# Физика күйі
var phase := 0.0
var effort := 0.0             # қанат қағу күші
var spread := 1.0
var load_g := 1.0             # қанатқа түскен жүк
var grounded := false
var air_t := 9.0              # жерден көтерілгеннен бері
var land_t := 0.0
var crouch := 0.0
var leap := -1.0
var alt := 0.0
var slip := 0.0
var hard := 0.0               # соңғы соққының күші
var stats := {top = 0.0, high = 0.0, flaps = 0, lands = 0}

# Көрініс күйі
var before := Transform3D()
var now := Transform3D()
var vis := Transform3D()
var on_ground := 0.0
var head_p := Vector3.ZERO
var head_v := Vector3.ZERO
var tail_p := []
var tail_o := []
var feet := []                # {at, from, to, t, up, side, front}
var legs_v := [Vector3.ZERO, Vector3.ZERO]
var legs_p := [Vector3.ZERO, Vector3.ZERO]
var arm_a := [0.0, 0.0, 0.0]  # иық, білек, саусақ бұрышы (кешігіп қозғалады)
var arm_v := [0.0, 0.0, 0.0]
var roll_in := 0.0
var gape := 0.0
var flare := 0.0
var wind_t := 0.0
var last := {}

func _init(game) -> void:
	g = game
	mass = MASS
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3.ZERO
	inertia = Vector3(4300, 5200, 2300)
	can_sleep = false
	gravity_scale = 1.0
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp = 0.25
	collision_layer = 2
	collision_mask = 1 | 4
	continuous_cd = true
	var pm := PhysicsMaterial.new()
	pm.friction = 0.35
	pm.bounce = 0.0
	physics_material_override = pm
	var c := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.78
	cap.height = 4.4
	c.shape = cap
	c.rotation.x = PI / 2
	add_child(c)
	skel.top_level = true
	add_child(skel)
	_bones()
	_skin()
	sheet = MeshInstance3D.new()
	sheet.mesh = membrane
	sheet.extra_cull_margin = 12.0
	skel.add_child(sheet)
	seat = Kit.pivot(self)
	seat.top_level = true
	throat = Kit.lamp(skel, Color("ff8a3c"), 0.0, 16.0)
	flame = _jet(Color(1.0, 0.42, 0.07, 0.85), Color(0.75, 0.07, 0.01), 300, 0.80, 30.0, 1.7, false, 2.2)
	blaze = _jet(Color(1.0, 0.62, 0.20, 0.55), Color(1.0, 0.25, 0.03), 130, 0.45, 34.0, 0.8, true, 1.6)
	smoke = _jet(Color(0.13, 0.11, 0.10, 0.45), Color(0.1, 0.1, 0.1), 46, 1.7, 18.0, 2.2, false, 1.0)

func _jet(c: Color, to: Color, n: int, life: float, speed: float, big: float, add: bool, hot: float) -> CPUParticles3D:
	var p := Kit.sparks(skel, c, n, life, 0.1, {speed = speed, radius = 0.12, spread = 5.5, dir = Vector3(0, 0, 1), to = to, on = false, add = add, gravity = Vector3(0, 3.0, 0)})
	var q := QuadMesh.new()
	q.size = Vector2.ONE * big * 2.0
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_texture = Land.pic("puff.png")
	m.albedo_color = Color(hot, hot, hot)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	q.material = m
	p.mesh = q
	p.initial_velocity_min = speed * 0.55
	p.lifetime_randomness = 0.35
	p.damping_min = speed * 0.25
	p.damping_max = speed * 0.5
	p.angle_min = -180
	p.angle_max = 180
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0.20))
	cv.add_point(Vector2(0.4, 0.72))
	cv.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = cv
	p.scale_amount_min = 0.7
	return p

# ================================================================ Қаңқа
static func fr(o: Vector3, dir: Vector3, up: Vector3) -> Transform3D:
	var z := dir.normalized()
	var x := up.cross(z)
	x = x.normalized() if x.length() > 0.001 else Vector3.RIGHT
	return Transform3D(Basis(x, z.cross(x), z), o)

func _add(n: String, t: Transform3D) -> void:
	bone[n] = skel.add_bone(n)
	skel.set_bone_rest(bone[n], t)
	rest.append(t)

func _bones() -> void:
	# Омыртқа: түзу сызық, z бойымен алға қарайды
	for i in TAIL:
		_add("t%d" % i, Transform3D(Basis(), Vector3(0, 0, -1.7 - (i + 1) * SEG_T)))
	_add("hip", Transform3D(Basis(), Vector3(0, 0, -1.7)))
	_add("belly", Transform3D(Basis(), Vector3(0, 0, -0.5)))
	_add("chest", Transform3D(Basis(), Vector3(0, 0, 0.7)))
	for i in NECK:
		_add("n%d" % i, Transform3D(Basis(), Vector3(0, 0, 1.9 + i * SEG_N)))
	var top := Vector3(0, 0, 1.9 + NECK * SEG_N)
	_add("head", Transform3D(Basis(), top))
	_add("jaw", Transform3D(Basis(), top + Vector3(0, -0.12, 0.3)))
	for s in [-1, 1]:
		var k := "R" if s < 0 else "L"
		var sh := Vector3(SHOULDER.x * s, SHOULDER.y, SHOULDER.z)
		var a := Vector3(s, 0, -0.25).normalized()
		var f := Vector3(s, 0, 0.35).normalized()
		_add("arm" + k, fr(sh, a, Vector3.UP))
		_add("fore" + k, fr(sh + a * ARM, f, Vector3.UP))
		var w := sh + a * ARM + f * FORE
		_add("palm" + k, fr(w, f, Vector3.UP))
		for i in 4:
			var d: Vector3 = (FINGER[i][0] * Vector3(s, 1, 1)).normalized()
			_add("f%da%s" % [i, k], fr(w, d, Vector3.UP))
			_add("f%db%s" % [i, k], fr(w + d * FINGER[i][1] * 0.5, d, Vector3.UP))
		var hp := Vector3(HIP.x * s, HIP.y, HIP.z)
		_add("thigh" + k, fr(hp, Vector3.DOWN, Vector3.FORWARD))
		_add("shin" + k, fr(hp + Vector3.DOWN * THIGH, Vector3.DOWN, Vector3.FORWARD))
		_add("meta" + k, fr(hp + Vector3.DOWN * (THIGH + SHIN), Vector3.DOWN, Vector3.FORWARD))
		_add("foot" + k, Transform3D(Basis(), hp + Vector3.DOWN * (THIGH + SHIN + 0.62)))

# ================================================================ Мүсін
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _b := PackedInt32Array()
var _w := PackedFloat32Array()
var _i := PackedInt32Array()

const BACK := Color(0.58, 0.245, 0.15)
const BELLY := Color(0.90, 0.66, 0.40)
const HORN := Color(0.80, 0.72, 0.58)

func _put(p: Vector3, c: Color, w: Array) -> int:
	_v.append(p)
	_n.append(Vector3.ZERO)
	_c.append(Color(clampf(c.r, 0, 1), clampf(c.g, 0, 1), clampf(c.b, 0, 1)).srgb_to_linear())
	for k in 4:
		_b.append(w[k][0] if k < w.size() else 0)
		_w.append(w[k][1] if k < w.size() else 0.0)
	return _v.size() - 1

func _tri(a: int, b: int, c: int) -> void:
	_i.append_array([a, b, c])
	var n := (_v[c] - _v[a]).cross(_v[b] - _v[a])
	_n[a] += n
	_n[b] += n
	_n[c] += n

## Сақиналардан тұратын дене: rings = [[нүктелер], ...]
func _loft(rings: Array, caps := true) -> void:
	var m: int = rings[0].size()
	for r in rings.size() - 1:
		for k in m:
			var j := (k + 1) % m
			_tri(rings[r][k], rings[r][j], rings[r + 1][k])
			_tri(rings[r][j], rings[r + 1][j], rings[r + 1][k])
	if caps:
		for e in [0, rings.size() - 1]:
			var mid := Vector3.ZERO
			for k in rings[e]:
				mid += _v[k]
			var src: int = rings[e][0]
			var w := []
			for q in 4:
				w.append([_b[src * 4 + q], _w[src * 4 + q]])
			var c := _put(mid / m, _c[src], w)
			for k in m:
				var j := (k + 1) % m
				if e == 0: _tri(c, rings[e][j], rings[e][k])
				else: _tri(c, rings[e][k], rings[e][j])

## Нүктелер бойымен жіңішкеретін түтік, бір сүйекке байланған.
func _tube(pts: Array, r0: float, r1: float, c: Color, w: Array, sides := 9, flat_k := 1.0) -> void:
	var rings := []
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var y := x.cross(d)
		var r := lerpf(r0, r1, float(i) / (pts.size() - 1))
		var ring := []
		for k in sides:
			var a := TAU * k / sides
			ring.append(_put(pts[i] + (x * cos(a) * flat_k + y * sin(a)) * r, c, w))
		rings.append(ring)
	_loft(rings)

func _key(t: Array, z: float) -> Array:
	for i in t.size() - 1:
		if z <= t[i + 1][0]:
			var u := smoothstep(0.0, 1.0, clampf((z - t[i][0]) / (t[i + 1][0] - t[i][0]), 0, 1))
			var o := []
			for k in range(1, t[i].size()):
				o.append(lerpf(t[i][k], t[i + 1][k], u))
			return o
	return t[-1].slice(1)

## Омыртқадағы орынға қарай екі сүйектің салмағы.
func _spine_w(z: float) -> Array:
	var ks := []
	for i in range(TAIL - 1, -1, -1): ks.append("t%d" % i)
	ks.append_array(["hip", "belly", "chest"])
	for i in NECK: ks.append("n%d" % i)
	ks.append("head")
	var i := 0
	while i < ks.size() - 1 and rest[bone[ks[i + 1]]].origin.z <= z:
		i += 1
	var z0: float = rest[bone[ks[i]]].origin.z
	var z1: float = rest[bone[ks[i + 1]]].origin.z if i < ks.size() - 1 else z0 + 0.5
	var t := clampf((z - z0) / (z1 - z0), 0, 1)
	if t < 0.5 and i > 0:
		return [[bone[ks[i]], 0.5 + t], [bone[ks[i - 1]], 0.5 - t]]
	if t >= 0.5 and i < ks.size() - 1:
		return [[bone[ks[i]], 1.5 - t], [bone[ks[i + 1]], t - 0.5]]
	return [[bone[ks[i]], 1.0]]

func _skin() -> void:
	seed(77)
	# --- Дене: құйрықтың ұшынан мойынның басына дейін [z, ені, үсті, асты]
	var body := [[-8.25, 0.02, 0.03, 0.02], [-7.4, 0.06, 0.08, 0.06], [-5.6, 0.15, 0.19, 0.15], [-3.6, 0.30, 0.36, 0.30], [-2.4, 0.50, 0.55, 0.50], [-1.5, 0.70, 0.66, 0.72], [-0.4, 0.68, 0.68, 0.74], [0.8, 0.84, 0.80, 0.98], [1.55, 0.72, 0.72, 0.84], [2.2, 0.47, 0.52, 0.55], [3.0, 0.33, 0.38, 0.38], [4.2, 0.27, 0.31, 0.30], [5.1, 0.25, 0.28, 0.27], [5.5, 0.27, 0.27, 0.27]]
	var rings := []
	var z := -8.25
	while z <= 5.5:
		var k := _key(body, z)
		var w := _spine_w(z)
		var ring := []
		for q in 22:
			var a := TAU * q / 22.0
			var y := sin(a)
			var p := Vector3(cos(a) * k[0], y * (k[1] if y > 0 else k[2]), z)
			# Арқасы қырлы, қарны көлденең қабыршақты
			if y > 0.9: p.y += k[1] * 0.10
			var under := smoothstep(-0.35, -0.75, y)
			var stripe := 0.86 + 0.14 * sin(z * 21.0)
			var c := BACK.lerp(BELLY * stripe, under) * (1.0 + 0.10 * sin(z * 3.1 + a * 2.0))
			c = c.lerp(BACK * 0.55, smoothstep(0.72, 1.0, y) * 0.8)
			ring.append(_put(p, c, w))
		rings.append(ring)
		z += 0.125 if z > -2.5 else 0.17
	_loft(rings)
	# --- Арқа тікендері
	z = -7.6
	while z < 5.2:
		var k := _key(body, z)
		var tall := 0.10 + 0.30 * sin(clampf((z + 8.2) / 13.4, 0, 1) * PI) ** 0.7
		if z > 0.9 and z < 2.1: tall *= 0.35      # Ерен отыратын жер
		var y0: float = k[1] * 1.02
		var w := _spine_w(z)
		for s in [-1.0, 1.0]:
			var a := _put(Vector3(0, y0 - 0.06, z + tall * 0.42), HORN * 0.55, w)
			var b := _put(Vector3(s * tall * 0.16, y0 - 0.06, z - tall * 0.1), HORN * 0.55, w)
			var c := _put(Vector3(0, y0 - 0.04, z - tall * 0.5), HORN * 0.55, w)
			var t := _put(Vector3(0, y0 + tall, z - tall * 0.75), HORN, w)
			if s > 0:
				_tri(a, b, t); _tri(b, c, t)
			else:
				_tri(a, t, b); _tri(b, t, c)
		z += 0.27 + tall * 0.35
	_head_mesh()
	for s in [-1, 1]:
		_limb_mesh(s)
	# --- Жинау
	var nn := PackedVector3Array()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	for i in _v.size():
		var n := _n[i].normalized()
		nn.append(n)
		c0.append_array([_v[i].x * 0.2, _v[i].y * 0.2, _v[i].z * 0.2, 0.0])
		c1.append_array([n.x, n.y, n.z, 0.0])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_COLOR] = _c
	arr[Mesh.ARRAY_BONES] = _b
	arr[Mesh.ARRAY_WEIGHTS] = _w
	arr[Mesh.ARRAY_CUSTOM0] = c0
	arr[Mesh.ARRAY_CUSTOM1] = c1
	arr[Mesh.ARRAY_INDEX] = _i
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	hide_mat = _mat(Color(1, 1, 1), "scale", 5.5, 0.75)
	mesh.surface_set_material(0, hide_mat)
	var skin := Skin.new()
	for i in rest.size():
		skin.add_bind(i, rest[i].affine_inverse())
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.skin = skin
	mi.extra_cull_margin = 14.0
	skel.add_child(mi)
	mi.skeleton = NodePath("..")
	web_mat = _mat(Color(1, 1, 1), "scale", 2.0, 0.22)
	web_mat.set_shader_parameter("rim", 0.0)
	web_mat.set_shader_parameter("through", Vector3(1.5, 0.55, 0.25))     # күн жарғақтан өтіп көрінеді
	for s in [-1, 1]:
		var at := BoneAttachment3D.new()
		skel.add_child(at)
		at.bone_name = "head"
		var e := Kit.part(at, _eye(s), null, Vector3(0.262 * s, 0.205, 0.66))
		eye_mat = _mat(Color("e8a030"), "weave", 1.0, 0.0)
		eye_mat.set_shader_parameter("glow", 0.25)
		eye_mat.set_shader_parameter("pupil", 0.5)
		eye_mat.set_shader_parameter("slit", 0.3)
		eye_mat.set_shader_parameter("gaze", Vector2(0.45, 0.1))
		e.material_override = eye_mat

func _mat(c: Color, tex: String, size: float, depth: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/skin.gdshader")
	m.set_shader_parameter("tint", c)
	m.set_shader_parameter("pic", Land.pic(tex + "_c.jpg"))
	m.set_shader_parameter("relief", Land.pic(tex + "_n.png"))
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("depth", depth)
	m.set_shader_parameter("rim", 0.12)
	return m

## Көз: CUSTOM1.y алға қарайды, шейдер қарашықты содан табады.
func _eye(_s: int) -> ArrayMesh:
	var arr := Kit.ball(0.085, 20, 12).get_mesh_arrays()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var c1 := PackedFloat32Array()
	for v in vs:
		var n := v.normalized()
		c1.append_array([n.x, n.z, n.y, 0.0])
	arr[Mesh.ARRAY_CUSTOM0] = c1
	arr[Mesh.ARRAY_CUSTOM1] = c1
	arr[Mesh.ARRAY_TANGENT] = null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	return m

func _head_mesh() -> void:
	var o: Vector3 = rest[bone.head].origin
	var w := [[bone.head, 1.0]]
	# Бас сүйек [z, ені, үсті, асты]
	var skull := [[-0.12, 0.24, 0.25, 0.25], [0.15, 0.34, 0.34, 0.27], [0.42, 0.37, 0.40, 0.17], [0.64, 0.30, 0.34, 0.11], [0.9, 0.225, 0.235, 0.10], [1.2, 0.20, 0.19, 0.095], [1.42, 0.205, 0.205, 0.09], [1.58, 0.15, 0.15, 0.075], [1.68, 0.05, 0.05, 0.04]]
	var rings := []
	for i in 30:
		var z := lerpf(-0.12, 1.68, i / 29.0)
		var k := _key(skull, z)
		var ring := []
		for q in 20:
			var a := TAU * q / 20.0
			var x := signf(cos(a)) * absf(cos(a)) ** 0.8
			var y := signf(sin(a)) * absf(sin(a)) ** 0.85
			var p := Vector3(x * k[0], y * (k[1] if y > 0 else k[2]), z)
			# Көз шұңқыры мен бет сүйегі
			var side := absf(cos(a))
			if side > 0.55 and y > 0.1 and y < 0.8:
				p.x *= 1.0 - 0.20 * exp(-((z - 0.70) / 0.14) ** 2)
				p.x *= 1.0 + 0.16 * exp(-((z - 0.42) / 0.12) ** 2)
			var c := (BACK * 0.95).lerp(BELLY * 0.8, smoothstep(0.1, -0.8, y) * 0.8)
			ring.append(_put(o + p, c, w))
		rings.append(ring)
	_loft(rings)
	# Төменгі жақ
	var j := [[bone.jaw, 1.0]]
	var jaw := [[0.12, 0.29, 0.03, 0.17], [0.45, 0.28, 0.03, 0.16], [0.9, 0.19, 0.02, 0.11], [1.3, 0.165, 0.02, 0.10], [1.5, 0.12, 0.02, 0.07], [1.58, 0.04, 0.01, 0.03]]
	rings = []
	for i in 18:
		var z := lerpf(0.12, 1.58, i / 17.0)
		var k := _key(jaw, z)
		var ring := []
		for q in 14:
			var a := TAU * q / 14.0
			var y := sin(a)
			ring.append(_put(o + Vector3(cos(a) * k[0], -0.125 + y * (k[1] if y > 0 else k[2]), z), (BACK).lerp(BELLY, smoothstep(0.2, -0.7, y)), j))
		rings.append(ring)
	_loft(rings)
	for s in [-1.0, 1.0]:
		# Қабақ, мүйіз, щека тікені
		_tube([o + Vector3(0.15 * s, 0.345, 0.24), o + Vector3(0.27 * s, 0.325, 0.44), o + Vector3(0.29 * s, 0.285, 0.64), o + Vector3(0.235 * s, 0.23, 0.82), o + Vector3(0.17 * s, 0.185, 1.0)], 0.06, 0.02, BACK * 0.62, w, 9, 1.35)
		_tube([o + Vector3(0.2 * s, 0.31, 0.2), o + Vector3(0.33 * s, 0.50, -0.12), o + Vector3(0.45 * s, 0.60, -0.50), o + Vector3(0.52 * s, 0.60, -0.92), o + Vector3(0.53 * s, 0.52, -1.30)], 0.115, 0.012, HORN, w, 10)
		_tube([o + Vector3(0.31 * s, 0.10, 0.16), o + Vector3(0.46 * s, 0.14, -0.10), o + Vector3(0.56 * s, 0.12, -0.42)], 0.07, 0.008, HORN * 0.9, w, 8)
		_tube([o + Vector3(0.29 * s, -0.10, 0.2), o + Vector3(0.40 * s, -0.16, -0.02), o + Vector3(0.46 * s, -0.18, -0.24)], 0.055, 0.006, HORN * 0.85, j, 7)
		_tube([o + Vector3(0.085 * s, 0.165, 1.36), o + Vector3(0.10 * s, 0.205, 1.44), o + Vector3(0.095 * s, 0.175, 1.53)], 0.03, 0.02, BACK * 0.55, w, 8, 1.3)
		for i in 8:
			var z := 0.72 + i * 0.112
			var k := _key(skull, z)
			var q := _key(jaw, z)
			var l := 0.10 if i in [2, 6] else 0.062
			_tube([o + Vector3((k[0] - 0.035) * s, -0.055, z), o + Vector3((k[0] - 0.02) * s, -0.10 - l, z + 0.01)], 0.02, 0.002, Color(0.92, 0.86, 0.74), w, 5)
			_tube([o + Vector3((q[0] - 0.02) * s, -0.13, z + 0.05), o + Vector3((q[0] - 0.012) * s, -0.09 + l * 0.6, z + 0.055)], 0.017, 0.002, Color(0.92, 0.86, 0.74), j, 5)

func _limb_mesh(s: int) -> void:
	var k := "R" if s < 0 else "L"
	var skin_c := BACK * 0.95
	var limb := func(n: String, l: float, r0: float, r1: float, bulge := 0.0) -> void:
		var t: Transform3D = rest[bone[n]]
		var rings := []
		for i in 9:
			var u := i / 8.0
			var r := lerpf(r0, r1, u) + bulge * sin(minf(u * 1.5, 1.0) * PI)
			var ring := []
			for q in 11:
				var a := TAU * q / 11.0
				ring.append(_put(t * Vector3(cos(a) * r, sin(a) * r, lerpf(-r0 * 0.5, l + r1 * 0.4, u)), skin_c.lerp(BELLY * 0.7, smoothstep(-0.2, -0.9, sin(a)) * 0.5), [[bone[n], 1.0]]))
			rings.append(ring)
		_loft(rings)
	limb.call("arm" + k, ARM, 0.27, 0.15, 0.07)
	limb.call("fore" + k, FORE, 0.16, 0.10, 0.04)
	for i in 4:
		var l: float = FINGER[i][1] * 0.5
		limb.call("f%da%s" % [i, k], l, 0.085, 0.05, 0.0)
		limb.call("f%db%s" % [i, k], l, 0.05, 0.012, 0.0)
	limb.call("thigh" + k, THIGH, 0.36, 0.20, 0.10)
	limb.call("shin" + k, SHIN, 0.20, 0.11, 0.05)
	limb.call("meta" + k, 0.62, 0.12, 0.10, 0.0)
	# Тырнақтар: артқы аяқ пен қанат буыны
	var f: Transform3D = rest[bone["foot" + k]]
	for it in [[-0.5, 0.52], [0.0, 0.62], [0.5, 0.52], [PI, 0.34]]:
		var d := Vector3(sin(it[0]), 0, cos(it[0]))
		_tube([f * (d * 0.02 + Vector3(0, 0.08, 0)), f * (d * it[1] * 0.55 + Vector3(0, 0.10, 0)), f * (d * it[1] + Vector3(0, 0.05, 0))], 0.10, 0.06, skin_c, [[bone["foot" + k], 1.0]], 7)
		_tube([f * (d * it[1] + Vector3(0, 0.06, 0)), f * (d * (it[1] + 0.14) + Vector3(0, 0.06, 0)), f * (d * (it[1] + 0.25) + Vector3(0, -0.03, 0))], 0.05, 0.004, HORN * 0.6, [[bone["foot" + k], 1.0]], 6)
	var p: Transform3D = rest[bone["palm" + k]]
	for a in [-0.45, 0.2, 0.85]:
		var d := Vector3(sin(a) * s, -0.15, cos(a))
		_tube([p.origin, p.origin + p.basis * (d * 0.24), p.origin + p.basis * (d * 0.42 + Vector3(0, -0.06, 0))], 0.075, 0.006, HORN * 0.6, [[bone["palm" + k], 1.0]], 7)

# ================================================================ Физика
func _ready() -> void:
	before = global_transform
	now = global_transform
	vis = now
	reset_pose()

func reset_pose() -> void:
	before = global_transform
	now = global_transform
	vis = now
	head_p = vis * Vector3(0, 1.4, 4.6)
	head_v = Vector3.ZERO
	tail_p.clear()
	tail_o.clear()
	for i in TAIL + 1:
		var p: Vector3 = vis * Vector3(0, 0, -1.7 - i * SEG_T)
		tail_p.append(p)
		tail_o.append(p)
	feet.clear()
	for it in [[1, false], [-1, false], [1, true], [-1, true]]:
		var f := {side = it[0], front = it[1], t = 1.0, up = 0.0}
		f.at = _home(f, vis, Vector3.ZERO)
		f.from = f.at
		f.to = f.at
		feet.append(f)
	for i in 2:
		legs_p[i] = Vector3((1 if i == 0 else -1) * 0.55, -1.9, -0.8)

func floor_at(p: Vector3) -> float:
	return g.world.height(p)

func _physics_process(dt: float) -> void:
	if freeze:
		before = global_transform
		now = global_transform
		return
	before = now
	var b := global_basis.orthonormalized()
	var f := b.z
	var u := b.y
	var r := b.x
	var v := linear_velocity
	var sp := v.length()
	alt = global_position.y - floor_at(global_position)
	air_t += dt
	# --- Жерде ме
	var near := alt < STAND + 0.35 and leap < 0 and air_t > 0.5 and v.y < 2.5
	if bare and sp > 24.0 and brake < 0.3 and not grounded:      # қатты ұшып келе жатса, жерге қонбай, сырғып өтеді
		near = false
	if near and not grounded:
		grounded = true
		land_t = 0.0
		stats.lands += 1
		hard = maxf(hard, -v.y)
		g.sfx("thud", 1.0)
		g.shake = maxf(g.shake, clampf(-v.y * 0.09, 0.1, 0.9))
	elif grounded and alt > STAND + 0.9:
		grounded = false
	land_t += dt
	if bare:
		_ground_stop()
		v = linear_velocity
	if grounded:
		_walk(dt, b, v)
	else:
		_soar(dt, f, u, r, v, sp)
	if leap >= 0.0:
		leap += dt
		crouch = sin(clampf(leap / 0.30, 0, 1) * PI)
		if leap > 0.24:
			# Аяғымен жерден серпіліп көтеріледі
			linear_velocity += Vector3(0, 7.2, 0) + Kit.flat(look).normalized() * 4.5
			leap = -1.0
			grounded = false
			air_t = 0.0
			phase = 0.0
			g.sfx("gust", 0.9)
	else:
		crouch = maxf(crouch - dt * 4.0, 0.0)
	stats.top = maxf(stats.top, sp)
	stats.high = maxf(stats.high, alt)
	now = global_transform

## Денесі жерге кіріп кетпейді: соғылса, беткей бойымен сырғиды
func _ground_stop() -> void:
	for z in [2.2, 0.0, -1.9]:
		var q := global_transform * Vector3(0, 0, z)
		var low := floor_at(q) + 0.85 - q.y
		if low <= 0.0:
			continue
		var n := Vector3(floor_at(q - Vector3(2, 0, 0)) - floor_at(q + Vector3(2, 0, 0)), 4.0, floor_at(q - Vector3(0, 0, 2)) - floor_at(q + Vector3(0, 0, 2))).normalized()
		global_position.y += minf(low, 3.0) * 0.7
		var into := linear_velocity.dot(n)
		if into < 0.0:
			linear_velocity = (linear_velocity - n * into) * 0.985
			hard = maxf(hard, -into)
			if into < -6.0:
				g.shake = maxf(g.shake, clampf(-into * 0.05, 0.2, 1.2))
				g.sfx("thud", 0.8)

## Белгіленген жерге қону: қанатымен тежеп, аяғын алға созады
func _settle(dt: float, v: Vector3) -> void:
	var d: Vector3 = guide - global_position
	var far := Kit.flat(d).length()
	var top := maxf(guide.y + STAND + clampf((far - 2.0) * 0.40, 0.0, 14.0), floor_at(global_position) + (3.4 if far > 4.0 else 0.0))
	var goal := Kit.flat(d).limit_length(1.0) * clampf(far * 0.9, 0.0, 17.0)
	goal.y = clampf((top - global_position.y) * 1.6, -5.5, 9.0)
	spread = move_toward(spread, 1.0, dt * 2.6)
	effort = move_toward(effort, 0.95, dt * 2.8)
	phase += dt * TAU * 1.35
	load_g = lerpf(load_g, 1.0 + maxf(sin(phase), 0.0), 1.0 - exp(-9.0 * dt))
	flare = lerpf(flare, 1.0, 1.0 - exp(-4.0 * dt))
	apply_central_force(((goal - v) * 2.6).limit_length(24.0) * MASS + Vector3.UP * MASS * (9.8 + 2.2 * sin(phase)))
	var way := Kit.flat(look).normalized()
	var aim := way * cos(0.42) + Vector3.UP * sin(0.42) * smoothstep(1.0, 9.0, far + alt - STAND)
	var err := (Basis.looking_at(-aim, Vector3.UP) * global_basis.orthonormalized().inverse()).get_rotation_quaternion()
	if err.w < 0: err = -err
	var rot := err.get_axis() * err.get_angle() if err.get_angle() > 0.0005 else Vector3.ZERO
	apply_torque(global_basis * (inertia * (global_basis.inverse() * (rot.limit_length(1.1) * 6.5 - angular_velocity * 4.2))))

func _soar(dt: float, f: Vector3, u: Vector3, r: Vector3, v: Vector3, sp: float) -> void:
	if guide != null:
		_settle(dt, v)
		return
	var vf := v.dot(f)
	var vu := v.dot(u)
	# Қанат ашылуы: шүйілгенде жиналады, тежегенде түгел ашылады
	spread = move_toward(spread, 1.0 - 0.72 * tuck * (1.0 - brake), dt * 2.6)
	# Ұшып тұруға күші жетпесе, өзі қағады
	var need := smoothstep(15.0, 9.0, sp) * 0.75
	var want := maxf(maxf(thrust * 0.8, climb * 1.35), need) * (1.0 - tuck)
	if brake > 0.1:
		want = maxf(want * 0.4, 0.85 * smoothstep(13.0, 5.0, sp))
	effort = move_toward(effort, want, dt * (2.8 if want > effort else 1.6))
	var hz := lerpf(0.95, 1.55, clampf(effort, 0, 1.3) / 1.3)
	var was := phase
	if effort > 0.03 or fposmod(phase, TAU) > 0.4:
		phase += dt * TAU * hz
	var stroke := sin(phase)            # > 0: төмен қарай соғу
	if floorf(was / TAU) != floorf(phase / TAU) and effort > 0.15:
		stats.flaps += 1
		g.sfx("gust", 0.75 + randf() * 0.12)
		g.shake = maxf(g.shake, 0.10 * effort)
	# Көтеру күші мен кедергі
	var up_fold := 1.0 - 0.45 * effort * maxf(-stroke, 0.0)
	var area := AREA * spread * up_fold
	var aoa := atan2(-vu, maxf(absf(vf), 0.5)) + 0.085
	var q := 0.6 * (vf * vf + vu * vu)
	var cl := 1.55 * sin(2.0 * clampf(aoa, -0.9, 0.9))
	var cd := 0.030 * thick + 1.25 * sin(aoa) ** 2 + brake * 0.55
	var dir := v / sp if sp > 0.5 else f
	var lift_dir := dir.cross(r)
	lift_dir = lift_dir.normalized() if lift_dir.length() > 0.05 else u
	if lift_dir.dot(u) < 0: lift_dir = -lift_dir
	var lift := q * area * cl
	lift = clampf(lift, -MASS * 14.0, MASS * 34.0)
	load_g = lerpf(load_g, lift / (MASS * 9.8) + effort * maxf(stroke, 0.0) * 1.2, 1.0 - exp(-9.0 * dt))
	apply_central_force(lift_dir * lift)
	apply_central_force(-dir * q * AREA * cd * (0.35 + 0.65 * spread))
	# Бүйірге сырғуға қарсы: денесі мен құйрығы
	apply_central_force(-r * v.dot(r) * MASS * 0.9)
	# Қанат қағу: тек төмен соққанда итереді, сондықтан денесі толқып ұшады
	var push := effort * power * MASS * 9.8 * 2.75 * maxf(stroke, 0.0) ** 1.2
	var fore_k := lerpf(0.95, 0.42, clampf(climb + brake, 0, 1))
	# Соққы жазықтығы денеге емес, ауаға қарай бұрылады: тұмсығы көтеріліп тұрса да алға итереді
	var lift_up := u.lerp(Vector3.UP, 0.75).normalized()
	var ahead := (Kit.flat(f).normalized() * 0.8 + f * 0.2).normalized()
	apply_central_force((lift_up * (1.0 - fore_k * 0.30) + ahead * fore_k) * push - ahead * brake * push * 0.45)
	apply_torque(r * -effort * stroke * 1500.0)
	# --- Бағыт: ойыншы қараған жаққа бұрылады, бірақ массасы кедергі жасайды
	var aim := look
	var trim := clampf((MASS * 9.8) / maxf(0.6 * sp * sp * AREA * maxf(spread, 0.3) * 3.1, 1.0) - 0.085, 0.0, 0.20) * (1.0 - tuck) * smoothstep(6.0, 12.0, sp)
	trim += brake * 0.55 + climb * 0.22
	var flat := Kit.flat(aim)
	var pitch := clampf(asin(clampf(aim.y, -1, 1)) + trim, -1.35, 1.1)
	# Жылдамдығы аз болса, тік көтеріле алмайды
	pitch = minf(pitch, lerpf(0.45, 1.1, smoothstep(9.0, 24.0, sp)) + brake * 0.35)
	aim = flat.normalized() * cos(pitch) + Vector3.UP * sin(pitch) if flat.length() > 0.01 else aim
	var side := f.cross(aim)
	var turn := atan2(Kit.flat(f).normalized().cross(flat.normalized()).y, Kit.flat(f).normalized().dot(flat.normalized())) if flat.length() > 0.01 and Kit.flat(f).length() > 0.05 else 0.0
	var bank := clampf(turn * 1.7, -1.2, 1.2) * smoothstep(6.0, 16.0, sp) * (1.0 - brake * 0.6)
	var goal := Basis.looking_at(-aim, Vector3.UP).rotated(aim, -bank)
	var err := (goal * global_basis.orthonormalized().inverse()).get_rotation_quaternion()
	if err.w < 0: err = -err
	var rot := err.get_axis() * err.get_angle() if err.get_angle() > 0.0005 else Vector3.ZERO
	var grip := clampf(0.30 + 0.70 * smoothstep(4.0, 20.0, sp) + effort * 0.25, 0.0, 1.1)
	var acc := rot.limit_length(1.1) * 5.2 * grip - angular_velocity * (2.9 + 1.2 * grip)
	apply_torque(global_basis * (inertia * (global_basis.inverse() * acc)))
	roll_in = lerpf(roll_in, clampf((global_basis.inverse() * acc).z * 0.16, -0.45, 0.45), 1.0 - exp(-7.0 * dt))
	slip = side.length()
	flare = lerpf(flare, brake, 1.0 - exp(-5.0 * dt))
	# Тік ұшақтай құламас үшін: жерге жақында жұмсақ ауа жастығы
	if alt < 6.0 and v.y < 0 and tuck < 0.5:
		apply_central_force(Vector3.UP * MASS * 9.8 * 0.5 * (1.0 - alt / 6.0) * spread)

func _walk(dt: float, b: Basis, v: Vector3) -> void:
	spread = move_toward(spread, 0.0, dt * 1.6)
	effort = move_toward(effort, 0.0, dt * 2.0)
	load_g = lerpf(load_g, 0.0, dt * 4.0)
	flare = move_toward(flare, 0.0, dt * 2.0)
	phase = lerpf(phase, roundf(phase / TAU) * TAU, dt * 4.0)
	# Аяқтары серіппе: қонғанда бүгіледі, сосын түзеледі
	var sag := (STAND - crouch * 0.75) - alt
	var a := sag * 62.0 - v.y * 10.5 + 9.8
	if sag > -0.35:
		apply_central_force(Vector3.UP * MASS * clampf(a, -9.0, 85.0))
	var way := Kit.flat(look).normalized()
	var fwd := Kit.flat(b.z).normalized()
	var ang := atan2(fwd.cross(way).y, fwd.dot(way))
	var gas := thrust - brake * 0.6
	var pace := gas * (10.5 if tuck > 0.5 else 4.6) * clampf(1.0 - absf(ang) * 0.45, 0.25, 1.0)
	var want := fwd * pace
	var diff := want - Kit.flat(v)
	apply_central_force(diff.limit_length(1.6) * MASS * (6.5 if land_t > 0.4 else 3.2))
	# Денесін жердің еңісіне қарай тіктейді
	var p := global_position
	var n := Vector3(floor_at(p - Vector3(1.4, 0, 0)) - floor_at(p + Vector3(1.4, 0, 0)), 2.8, floor_at(p - Vector3(0, 0, 1.4)) - floor_at(p + Vector3(0, 0, 1.4))).normalized()
	var turn := clampf(ang, -1.0, 1.0) * (1.5 if absf(gas) > 0.05 or absf(ang) > 0.9 else 0.0)
	var front := fwd.rotated(Vector3.UP, clampf(turn * 0.35, -0.5, 0.5))
	front = (front - n * front.dot(n)).normalized()
	var goal := Basis(n.cross(front), n, front)
	var err := (goal * b.inverse()).get_rotation_quaternion()
	if err.w < 0: err = -err
	var rot := err.get_axis() * err.get_angle() if err.get_angle() > 0.0005 else Vector3.ZERO
	var acc := rot * 26.0 - angular_velocity * 8.5
	apply_torque(global_basis * (inertia * (global_basis.inverse() * acc)))
	if climb > 0.5 and leap < 0 and land_t > 0.5:
		leap = 0.0

# ================================================================ Көрініс
func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	vis = before.interpolate_with(now, clampf(Engine.get_physics_interpolation_fraction(), 0, 1)) if not freeze else global_transform
	vis = vis.orthonormalized()
	skel.global_transform = vis
	wind_t += dt
	on_ground = move_toward(on_ground, 1.0 if grounded else 0.0, dt * (3.4 if grounded else 2.6))
	hard = maxf(hard - dt * 6.0, 0.0)
	_wing_springs(dt)
	var pose := {}
	_spine(dt, pose)
	_legs(dt, pose)
	_wings(pose)
	for n in pose:
		var t: Transform3D = pose[n]
		skel.set_bone_pose_position(bone[n], t.origin)
		skel.set_bone_pose_rotation(bone[n], t.basis.get_rotation_quaternion())
	last = pose
	_membranes(pose)
	var chest: Transform3D = pose.chest
	seat.global_transform = vis * Transform3D(chest.basis, chest * Vector3(0, 0.92, 1.18))
	_mouth(dt, pose)

## Қанат буындары бірінен соң бірі кешігіп қозғалады: ұшы ең соңынан.
func _wing_springs(dt: float) -> void:
	var e := clampf(effort, 0, 1.3)
	var beat := 0.10 + cos(phase) * (0.18 + 0.72 * e) * minf(e * 3.0, 1.0)
	var goal := [lerpf(0.10 + load_g * 0.07, beat, minf(e * 2.5, 1.0)), 0.0, 0.0]
	goal[0] += flare * 0.30
	goal[1] = arm_a[0] * 1.15 + load_g * 0.05
	goal[2] = arm_a[1] * 1.20 + load_g * 0.10
	for i in 3:
		var k: float = [160.0, 95.0, 62.0][i]
		var c: float = [22.0, 13.0, 9.5][i]
		arm_v[i] += ((goal[i] - arm_a[i]) * k - arm_v[i] * c) * dt
		arm_a[i] += arm_v[i] * dt

func _spine(dt: float, pose: Dictionary) -> void:
	# Кеуде мен жамбас: қанат соққысына сәл иіледі
	var flex: float = arm_v[0] * 0.012 + on_ground * 0.05
	pose.chest = Transform3D(Basis(Vector3.RIGHT, -flex), Vector3(0, 0, 0.7))
	pose.belly = Transform3D(Basis(), Vector3(0, 0, -0.5))
	pose.hip = Transform3D(Basis(Vector3.RIGHT, flex * 1.5), Vector3(0, 0, -1.7))
	# --- Мойын: басы кеңістікте тұрақтанады, денесі толқыса да
	var ld := (vis.basis.inverse() * look).normalized()
	var yaw := clampf(atan2(ld.x, ld.z), -1.25, 1.25)
	var pit := clampf(asin(clampf(ld.y, -1, 1)), -0.8, 0.9)
	ld = Vector3(sin(yaw) * cos(pit), sin(pit), cos(yaw) * cos(pit))
	var p0 := Vector3(0, 0, 1.9)
	var idle := Vector3(sin(wind_t * 0.7) * 0.10, sin(wind_t * 1.1) * 0.06, 0) * on_ground
	var goal := p0 + Vector3(0, 0.25, 1.75).lerp(Vector3(0, 1.55, 1.15), on_ground) + ld * lerpf(1.55, 1.15, on_ground) + idle
	goal.y -= crouch * 0.5 + minf(hard, 8.0) * 0.06
	var gw := vis * goal
	var bv := linear_velocity + angular_velocity.cross(gw - vis.origin) if not freeze else Vector3.ZERO
	var rel := bv * 0.93
	head_v += ((gw - head_p) * 70.0 - (head_v - rel) * 13.0) * dt
	head_p += head_v * dt
	if head_p.distance_to(gw) > 1.6:
		head_p = gw + (head_p - gw).limit_length(1.6)
	var hp := vis.affine_inverse() * head_p
	var d0 := Vector3(0, 0.30 + on_ground * 0.75, 1).normalized()
	var pts := [p0]
	var c1 := p0 + d0 * 1.35
	var c2 := hp - ld * 1.05 + Vector3(0, 0.25 * on_ground, 0)
	for i in range(1, NECK + 1):
		var t := float(i) / NECK
		var q := p0 * (1 - t) ** 3 + c1 * 3.0 * t * (1 - t) ** 2 + c2 * 3.0 * t * t * (1 - t) + hp * t ** 3
		pts.append(pts[-1] + (q - pts[-1]).normalized() * SEG_N)
	var up := Vector3.UP
	for i in NECK:
		var d: Vector3 = pts[i + 1] - pts[i]
		pose["n%d" % i] = fr(pts[i], d, up)
		up = pose["n%d" % i].basis.y
	var hd: Vector3 = (ld * 1.6 + (pts[-1] - pts[-2]).normalized() * 0.5 + Vector3(0, -0.10 - 0.12 * on_ground, 0)).normalized()
	pose.head = fr(pts[-1], hd, Vector3.UP.lerp(up, 0.4))
	gape = lerpf(gape, 0.62 if fire else 0.05 + 0.03 * sin(wind_t * 1.4), 1.0 - exp(-9.0 * dt))
	pose.jaw = pose.head * Transform3D(Basis(Vector3.RIGHT, gape), Vector3(0, -0.12, 0.3))
	# --- Құйрық: ілініп тұрған тізбек
	var root: Vector3 = vis * Vector3(0, 0, -1.7)
	var back := -vis.basis.z
	var n := 2
	var h := dt / n
	for st in n:
		tail_p[0] = root
		for i in range(1, TAIL + 1):
			var p: Vector3 = tail_p[i]
			var vel: Vector3 = (p - tail_o[i]) * 0.985
			tail_o[i] = p
			tail_p[i] = p + vel + Vector3(0, -3.2, 0) * h * h
		for i in range(1, TAIL + 1):
			var pd: Vector3 = (tail_p[i - 1] - tail_p[i - 2]).normalized() if i > 1 else back
			var sway := vis.basis.x * sin(wind_t * 1.5 - i * 0.45) * 0.10 * (0.4 + on_ground * 0.6)
			var curl := vis.basis.y * lerpf(0.02, -0.035 if i < 5 else 0.05, on_ground)
			var ideal: Vector3 = tail_p[i - 1] + (pd + sway + curl).normalized() * SEG_T
			var stiff := lerpf(0.30, 0.055, float(i) / TAIL)
			tail_p[i] = (tail_p[i] as Vector3).lerp(ideal, stiff)
			var away: Vector3 = tail_p[i] - tail_p[i - 1]
			# Омыртқа шексіз майыспайды: көрші буындардың арасындағы бұрыш шектелген
			var dn := away.normalized()
			var most := lerpf(0.10, 0.21, float(i) / TAIL)
			var ang := pd.angle_to(dn)
			if ang > most:
				dn = pd.slerp(dn, most / ang).normalized()
			tail_p[i] = tail_p[i - 1] + dn * SEG_T
			var fy := floor_at(tail_p[i]) + lerpf(0.42, 0.08, float(i) / TAIL)
			if tail_p[i].y < fy:
				tail_p[i].y = fy
	var inv := vis.affine_inverse()
	up = Vector3.UP
	for i in TAIL:
		# Сүйек i: i+1 түйінінен i түйініне қарай (алға)
		var a: Vector3 = inv * tail_p[i + 1]
		var c: Vector3 = inv * tail_p[i]
		pose["t%d" % i] = fr(a, c - a, up)
		up = pose["t%d" % i].basis.y

# --- Аяқ
func _home(f: Dictionary, t: Transform3D, v: Vector3) -> Vector3:
	var l := Vector3(0.95 * f.side, 0, 2.15) if f.front else Vector3(0.72 * f.side, 0, -1.25)
	var p := t.origin + Basis(Vector3.UP, atan2(t.basis.z.x, t.basis.z.z)) * l + Kit.flat(v) * 0.22
	return Vector3(p.x, floor_at(p), p.z)

static func ik(a: Vector3, goal: Vector3, l1: float, l2: float, pole: Vector3) -> Array:
	var d := goal - a
	var len := clampf(d.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.995)
	var dir := d.normalized()
	var p := (pole - dir * pole.dot(dir)).normalized()
	var x := (l1 * l1 - l2 * l2 + len * len) / (2.0 * len)
	return [a + dir * x + p * sqrt(maxf(l1 * l1 - x * x, 0.0)), a + dir * len]

func _legs(dt: float, pose: Dictionary) -> void:
	var inv := vis.affine_inverse()
	var v := Kit.flat(linear_velocity)
	var sp := v.length()
	# Қадам: табан жерде қалады, алыстап кеткенде ғана көтеріліп, жаңа орынға басады
	var lifting := feet.filter(func(f): return f.t < 1.0).size()
	var span := lerpf(0.42, 0.24, clampf(sp / 10.0, 0, 1))
	for i in 4:
		var f: Dictionary = feet[i]
		if on_ground < 0.05:
			f.at = _home(f, vis, v)
			f.t = 1.0
			continue
		var home := _home(f, vis, v)
		if f.t >= 1.0:
			var pair: Dictionary = feet[[3, 2, 1, 0][i]]       # диагональ жұбы бірге басады
			var off := Kit.flat(home - f.at).length()
			if off > 0.42 + sp * 0.05 and (lifting == 0 or (lifting == 1 and pair.t < 0.5) or off > 1.7):
				f.from = f.at
				f.t = 0.0
				lifting += 1
		else:
			f.t = minf(f.t + dt / span, 1.0)
			f.to = home
			f.at = (f.from as Vector3).lerp(f.to, smoothstep(0, 1, f.t))
			f.up = sin(f.t * PI) * (0.32 + sp * 0.03)
			if f.t >= 1.0:
				f.up = 0.0
				g.sfx("thud", (1.5 if f.front else 1.3) + randf() * 0.15)
	for i in 2:
		var s: int = feet[i].side
		var k := "L" if s > 0 else "R"
		var hip := Vector3(HIP.x * s, HIP.y, HIP.z)
		# Ауада: артқа созылып, инерциямен қалып отырады; қонарда алдына шығады
		var slow := maxf(flare, smoothstep(11.0, 5.0, linear_velocity.length()))
		var rest_p := Vector3(0.52 * s, -1.05, -3.0).lerp(Vector3(0.75 * s, -2.1, -0.75), slow)
		var lag: Vector3 = -(vis.basis.inverse() * angular_velocity.cross(vis.basis * Vector3(0, 0, -2.5))) * 0.05
		legs_v[i] += ((rest_p + lag - legs_p[i]) * 42.0 - legs_v[i] * 7.5) * dt
		legs_p[i] += legs_v[i] * dt
		var toe: Vector3 = (legs_p[i] as Vector3).lerp(inv * (feet[i].at + Vector3(0, feet[i].up, 0)), smoothstep(0, 1, on_ground))
		var down := (inv.basis * Vector3.UP).lerp(Vector3(0, 0.25, 1).normalized(), 1.0 - on_ground).normalized()
		var ankle := toe + down * 0.52 + Vector3(0, 0, -0.30) * on_ground
		var q := ik(hip, ankle, THIGH, SHIN, Vector3(0.22 * s, 0.15, 1))
		pose["thigh" + k] = fr(hip, q[0] - hip, Vector3.FORWARD)
		pose["shin" + k] = fr(q[0], q[1] - q[0], Vector3.FORWARD)
		pose["meta" + k] = fr(q[1], toe - q[1], Vector3.FORWARD)
		var ff := (inv.basis * Kit.flat(vis.basis.z).normalized()).lerp(Vector3(0, -0.8, -0.35), 1.0 - on_ground).normalized()
		pose["foot" + k] = fr(toe + down * -0.02, ff, down)

func _wings(pose: Dictionary) -> void:
	var inv := vis.affine_inverse()
	var gk := smoothstep(0, 1, on_ground)
	for s in [-1, 1]:
		var k := "R" if s < 0 else "L"
		var sh: Vector3 = pose.chest * Vector3(SHOULDER.x * s, SHOULDER.y, SHOULDER.z - 0.7)
		var up_fold := 0.34 * clampf(effort, 0, 1) * maxf(-sin(phase), 0.0)
		var fold := clampf(1.0 - spread * (1.0 - up_fold), 0, 1)
		var a0: float = arm_a[0]
		var a1: float = arm_a[1]
		var a2: float = arm_a[2]
		var twist: float = roll_in * s
		var ad := Vector3(s * cos(a0), sin(a0), -0.25 + flare * 0.25).normalized().lerp(Vector3(s * 0.42, 0.42, -0.80), fold).normalized()
		var el := sh + ad * ARM
		var fd := Vector3(s * cos(a1), sin(a1), 0.35 + flare * 0.3).normalized().lerp(Vector3(s * 0.55, -0.25, 0.70), fold).normalized()
		var wr := el + fd * FORE
		# Жерде қанат буынына тіреліп жүреді
		if gk > 0.001:
			var f: Dictionary = feet[2 if s > 0 else 3]
			var at: Vector3 = inv * (f.at + Vector3(0, f.up + 0.12, 0))
			var q := ik(sh, wr.lerp(at, gk), ARM, FORE, Vector3(0.85 * s, 0.75, -0.55))
			el = el.lerp(q[0], gk)
			el = sh + (el - sh).normalized() * ARM
			wr = el + ((q[1] as Vector3).lerp(wr, 1.0 - gk) - el).normalized() * FORE
		pose["arm" + k] = fr(sh, el - sh, Vector3.UP)
		pose["fore" + k] = fr(el, wr - el, Vector3.UP)
		var pd := (wr - el).normalized()
		pose["palm" + k] = fr(wr, pd.lerp(inv.basis * (Kit.flat(vis.basis.z).normalized() + Vector3(0, -0.3, 0)), gk).normalized(), Vector3.UP)
		for i in 4:
			var d0: Vector3 = FINGER[i][0].normalized()
			var l: float = FINGER[i][1]
			var out := Vector3(s * d0.x * cos(a2), d0.x * sin(a2) - d0.z * (twist + flare * 0.30) - 0.05 * i * (1.0 - fold), d0.z + flare * 0.18).normalized()
			# Жиналғанда саусақтар артқа жатады
			var shut := Vector3(s * (0.16 + 0.03 * i), 0.10 + 0.14 * i - 0.10, -1.0).normalized()
			var stow := (Vector3(s * (0.30 - 0.05 * i), 0.62 - 0.10 * i, -0.85)).normalized()
			shut = shut.lerp(stow, gk).normalized()
			var c := out.lerp(shut, smoothstep(0.0, 1.0, fold)).normalized()
			# Ұшы жүк түскенде жоғары иіледі
			var bend: float = (load_g * 0.085 + (arm_a[1] - arm_a[2]) * 0.5) * (1.0 - fold) - 0.10
			var c2 := (c + Vector3(0, bend, -0.10 * (1.0 - fold))).normalized()
			var m := wr + c * l * 0.5
			pose["f%da%s" % [i, k]] = fr(wr, c, Vector3.UP)
			pose["f%db%s" % [i, k]] = fr(m, c2, Vector3.UP)

# ================================================================ Жарғақ
const VN := 7        # сызық бойындағы нүкте саны
const UN := 4        # екі сызықтың арасы

func _line(pose: Dictionary, a: String, b: String, l: float, v: float) -> Vector3:
	return pose[a] * Vector3(0, 0, v * l) if v <= 0.5 else pose[b] * Vector3(0, 0, (v - 0.5) * l)

func _membranes(pose: Dictionary) -> void:
	var vs := PackedVector3Array()
	var cs := PackedColorArray()
	var c0 := PackedFloat32Array()
	var ix := PackedInt32Array()
	var belly := clampf(load_g, -0.6, 2.4) * 0.10 * spread + 0.02
	for s in [-1, 1]:
		var k := "R" if s < 0 else "L"
		var lines := []
		for i in 4:
			var ln := []
			for q in VN:
				ln.append(_line(pose, "f%da%s" % [i, k], "f%db%s" % [i, k], FINGER[i][1], q / float(VN - 1)))
			lines.append(ln)
		var tip: Vector3 = lines[3][-1]
		var arm: Transform3D = pose["arm" + k]
		var fore: Transform3D = pose["fore" + k]
		var hip: Vector3 = pose.hip * Vector3(0.52 * s, 0.10, 0.10)
		var pit: Vector3 = pose.chest * Vector3(0.62 * s, 0.22, 0.05)
		var mid := []
		var flank := []
		var elbow := fore.origin
		var trail := tip.lerp(hip, 0.5) + (elbow - tip.lerp(hip, 0.5)) * 0.14
		for q in VN:
			var v := q / float(VN - 1)
			mid.append(elbow.lerp(trail, v))
			flank.append(pit.lerp(hip, v))
		lines.append(mid)
		lines.append(flank)
		for p in lines.size() - 1:
			var base := vs.size()
			for u in UN + 1:
				var t := u / float(UN)
				var bow := sin(t * PI)
				for q in VN:
					var v := q / float(VN - 1)
					# Артқы жиегі ішке ойысады, ортасы ауамен керіледі
					var vv := v * (1.0 - 0.15 * bow)
					var fi := vv * (VN - 1)
					var i0 := mini(int(fi), VN - 2)
					var a: Vector3 = (lines[p][i0] as Vector3).lerp(lines[p][i0 + 1], fi - i0)
					var b: Vector3 = (lines[p + 1][i0] as Vector3).lerp(lines[p + 1][i0 + 1], fi - i0)
					var x := a.lerp(b, t)
					var flut := sin(wind_t * 17.0 + v * 5.0 + p * 1.7) * 0.022 * v * clampf(linear_velocity.length() * 0.05, 0, 1.4)
					x += Vector3(0, (belly * v + flut) * bow * a.distance_to(b), 0)
					vs.append(x)
					var vein := 0.70 + 0.30 * bow
					cs.append((Color(0.76, 0.30, 0.17) * vein * lerpf(1.0, 0.78, v)).srgb_to_linear())
					c0.append_array([(p + t) * 0.35, v * 0.8, s * 0.3, 0.0])
			for u in UN:
				for q in VN - 1:
					var i0 := base + u * VN + q
					ix.append_array([i0, i0 + 1, i0 + VN, i0 + VN, i0 + 1, i0 + VN + 1])
		# Иық пен буынның арасындағы алдыңғы жарғақ
		var base := vs.size()
		var wrist: Vector3 = pose["palm" + k].origin
		for q in 6:
			var v := q / 5.0
			var edge := arm.origin.lerp(wrist, v)
			var bone_p := arm.origin.lerp(elbow, v * 2.0) if v < 0.5 else elbow.lerp(wrist, v * 2.0 - 1.0)
			for x in [bone_p, bone_p.lerp(edge + (edge - bone_p) * -0.1, 0.85)]:
				vs.append(x)
				cs.append(Color(0.66, 0.26, 0.16).srgb_to_linear())
				c0.append_array([v, 0.4, s * 0.3, 0.0])
		for q in 5:
			var i0 := base + q * 2
			ix.append_array([i0, i0 + 1, i0 + 2, i0 + 2, i0 + 1, i0 + 3])
	var ns := PackedVector3Array()
	ns.resize(vs.size())
	for i in range(0, ix.size(), 3):
		var n := (vs[ix[i + 2]] - vs[ix[i]]).cross(vs[ix[i + 1]] - vs[ix[i]])
		for q in 3:
			ns[ix[i + q]] += n
	var c1 := PackedFloat32Array()
	for i in ns.size():
		ns[i] = ns[i].normalized()
		if ns[i].y < 0 and spread > 0.4:
			ns[i] = -ns[i]
		c1.append_array([0.0, 0.0, 1.0, 0.0])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_COLOR] = cs
	arr[Mesh.ARRAY_CUSTOM0] = c0
	arr[Mesh.ARRAY_CUSTOM1] = c1
	arr[Mesh.ARRAY_INDEX] = ix
	membrane.clear_surfaces()
	membrane.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	membrane.surface_set_material(0, web_mat)

func mouth() -> Transform3D:
	return vis * (last.head as Transform3D) * Transform3D(Basis(), Vector3(0, -0.06, 1.5)) if last.has("head") else vis

func _mouth(dt: float, pose: Dictionary) -> void:
	var m: Transform3D = pose.head * Transform3D(Basis(), Vector3(0, -0.08, 1.55))
	for p: CPUParticles3D in [flame, blaze, smoke]:
		p.transform = m
		p.emitting = fire and gape > 0.35
	throat.position = m * Vector3(0, 0, 2.5)
	throat.light_energy = lerpf(throat.light_energy, (7.0 + sin(wind_t * 31.0) * 1.5) if flame.emitting else 0.0, 1.0 - exp(-10.0 * dt))

func height() -> float:
	return 3.5
func face_at() -> Vector3:
	return vis * (last.head as Transform3D).origin if last.has("head") else global_position
