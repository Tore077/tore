class_name WPlaces extends Node3D
## Қалалар мен ғажайыптар: tools/world/places.py орналастырған заттарды салады, шамдары мен оттарын жағады.
const SKIN := {     # өлке: тасының реңкі, үстіне жататын нәрсе (түсі, мөлшері), топырағы. zat: қолға алатын ұсақ зат, үстіне мүк те, қар да жатпайды
	zat = [Color(1, .98, .95), Color(0, 0, 0, 0), Color(.30, .28, .25)],
	taj = [Color(1.02, .99, .92), Color(.40, .44, .25, .12), Color(.36, .30, .21)], sybyr = [Color(.88, .92, .84), Color(.30, .38, .16, .60), Color(.24, .24, .14)],
	terentau = [Color(1, .98, .95), Color(.92, .94, .97, .28), Color(.30, .28, .25)], alyp = [Color(1.08, 1.04, .94), Color(.42, .46, .26, .16), Color(.38, .33, .24)],
	dala = [Color(1.12, 1.0, .84), Color(.70, .60, .38, .10), Color(.48, .40, .26)], shamshyraq = [Color(.86, .88, .92), Color(.34, .42, .22, .30), Color(.28, .27, .24)],
	tuman = [Color(.80, .84, .74), Color(.28, .34, .17, .70), Color(.20, .20, .14)], shol = [Color(1.32, 1.08, .80), Color(.84, .70, .49, .55), Color(.72, .58, .40)],
	kuldi = [Color(.62, .58, .56), Color(.34, .32, .31, .55), Color(.17, .15, .14)], muztan = [Color(.98, 1.03, 1.10), Color(.93, .95, .98, 1.0), Color(.60, .62, .64)],
	aral = [Color(1.05, 1.0, .90), Color(.42, .48, .24, .12), Color(.46, .40, .28)], tylsym = [Color(.95, .97, .94), Color(.33, .44, .25, .30), Color(.28, .28, .19)],
	griffin = [Color(1.30, 1.22, 1.06), Color(.44, .46, .28, .55), Color(.44, .39, .29)], pyraq = [Color(1.05, 1.0, .98), Color(.48, .40, .36, .15), Color(.40, .33, .28)],
	wyvern = [Color(1.45, .94, .66), Color(.62, .44, .29, .22), Color(.48, .32, .21)], ajdar = [Color(.74, .80, .92), Color(.33, .35, .30, .25), Color(.22, .22, .22)], qus = [Color(.92, .94, .86), Color(.27, .37, .16, .75), Color(.22, .23, .14)]}
const SOFT := ["streamer", "mastpole", "flag14", "hay", "dream0", "dream1", "dream2", "dream3", "dream4", "stepb_", "qamys0", "qamys1", "qamys2", "tungiyq0", "tungiyq1", "jalyn", "quagash0", "quagash1", "quagash2"]
const PLAIN := ["ungir", "jol0", "jol1", "jol2", "alan", "qaiyqs0", "qaiyqs1", "qaiyqs2", "qaiyqs3"]          # қатты денесі жеңіл моделінен: аяқ тақтайдың арасына түспейді, үңгірдің ұсақ қыры есептелмейді
var cave := Vector4(0, -9999, 0, 1)
var den: Node3D                      # үңгірдің ішіндегі жарық
var g: WGround
var idx: Dictionary
var raw: PackedByteArray
var mats := {}
var meshes := {}
var sets := []                      # қақтығысқа: [аты, буфері, ортасы, радиусы]
var lamps: PackedFloat32Array
var pool: Array[OmniLight3D] = []
var body := StaticBody3D.new()
var shapes := {}
var live := {}
var _at := Vector3(1e9, 0, 0)
var _lt := 0.0
var glows: Array[ShaderMaterial] = []      # от пен шам жарқылының материалы
var dim := 1.0                      # графика сапасы: алыс шекараны қысқартады

func setup(ground: WGround) -> void:
	g = ground
	idx = JSON.parse_string(FileAccess.get_file_as_string("res://world/data/places.json"))
	raw = FileAccess.get_file_as_bytes("res://world/data/places.dat").decompress(int(idx.size), FileAccess.COMPRESSION_DEFLATE)
	add_child(body)
	var fires := PackedFloat32Array()
	var smokes := PackedFloat32Array()
	var info := WMesh.info("props")
	for id in idx.sites:
		var s: Dictionary = idx.sites[id]
		for q in s.g:
			var part: String = q[0]
			var n := int(q[2])
			var b := raw.slice(int(q[1]), int(q[1]) + n * 64).to_float32_array()
			var box := AABB(Vector3(q[3], q[4], q[5]), Vector3(q[6] - q[3], q[7] - q[4], q[8] - q[5]))
			var sc := Vector3(b[0], b[4], b[8]).length()
			var r: float = info[part].r * maxf(sc, 0.4)
			var d1 := clampf(r * 34.0, 70.0, 1100.0)
			var d2 := clampf(r * 330.0, 260.0, 17000.0)
			var coarse: bool = info.has(part + "~")
			_group(part, s.land, b, n, box, 0.0, d1 if coarse else d2, true)
			if coarse:
				_group(part + "~", s.land, b, n, box, d1, d2, false)
			if not part in SOFT:
				sets.append([part, b, box.get_center(), box.size.length() * 0.5])
		for f in _take(s.fires, 4):
			fires.append_array([1, 0, 0, f[0], 0, 1, 0, f[1], 0, 0, 1, f[2], 0.0, f[3], 0.5, 0.2])
		for f in _take(s.lamps, 7):
			var m := maxf(f[3], maxf(f[4], f[5]))
			fires.append_array([1, 0, 0, f[0], 0, 1, 0, f[1], 0, 0, 1, f[2], 1.0, 1.3 * sqrt(f[6]), f[4] / m, f[5] / m])
		lamps.append_array(raw.slice(int(s.lamps[0]), int(s.lamps[0]) + int(s.lamps[1]) * 28).to_float32_array())
		for f in _take(s.smokes, 4):
			smokes.append_array([1, 0, 0, f[0], 0, 1, 0, f[1], 0, 0, 1, f[2], f[3], 1 if s.land == "kuldi" else 0, 0, 0])
		if int(s.leaf[1]):
			_canopy(_take(s.leaf, 4))
	_sprites(fires, "fire")
	_sprites(smokes, "smoke")
	for i in 9:
		var l := OmniLight3D.new()
		l.visible = false
		l.omni_attenuation = 1.4
		l.distance_fade_enabled = true
		l.distance_fade_begin = 90.0
		l.distance_fade_length = 40.0
		l.add_to_group("lit")
		add_child(l)
		pool.append(l)

func _take(q: Array, w: int) -> Array:
	var f := raw.slice(int(q[0]), int(q[0]) + int(q[1]) * w * 4).to_float32_array()
	var o := []
	for i in int(q[1]):
		o.append(f.slice(i * w, i * w + w))
	return o

func mat(land: String) -> Dictionary:
	if not mats.has(land):
		var m := ShaderMaterial.new()
		m.shader = load("res://world/build.gdshader")
		for k in ["skins", "tiles", "bark", "bark_n", "walls", "walls_n", "photo", "photo_n"]:
			m.set_shader_parameter(k, load("res://world/data/%s.webp" % k))
		m.set_shader_parameter("light_map", load("res://world/data/light.png"))
		var s: Array = SKIN.get(land, SKIN.taj)
		m.set_shader_parameter("cave", cave)
		m.set_shader_parameter("stone", Vector3(s[0].r, s[0].g, s[0].b))
		m.set_shader_parameter("top", Vector4(s[1].r, s[1].g, s[1].b, s[1].a))
		m.set_shader_parameter("soil", Vector3(s[2].r, s[2].g, s[2].b))
		var gh := ShaderMaterial.new()
		gh.shader = load("res://world/ghost.gdshader")
		mats[land] = {solid = m, clear = gh}
	return mats[land]

func _group(part: String, land: String, b: PackedFloat32Array, n: int, box: AABB, a: float, z: float, shade: bool) -> void:
	var key := part + "/" + land
	if not meshes.has(key):
		meshes[key] = WMesh.make("props", part, mat(land))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = meshes[key]
	mm.instance_count = n
	mm.buffer = b
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.custom_aabb = box
	mi.visibility_range_begin = a
	mi.visibility_range_end = z
	mi.visibility_range_begin_margin = a * 0.04
	mi.visibility_range_end_margin = z * 0.04
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _sprites(b: PackedFloat32Array, shader: String) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = b.size() / 16
	mm.buffer = b
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = load("res://world/%s.gdshader" % shader)
	if shader == "fire":
		glows.append(m)
	mi.material_override = m
	mi.custom_aabb = AABB(Vector3(-20000, -100, -10000), Vector3(40000, 2000, 20000))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

## Мәңгі ағаштың жапырағы: әр бұтақтың ұшында бір шоғыр
func _canopy(L: Array) -> void:
	var b := PackedFloat32Array()
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var box := AABB(Vector3(L[0][0], L[0][1], L[0][2]), Vector3.ZERO)
	for f in L:
		var k: float = f[3] / 10.0 * r.randf_range(.9, 1.2)
		var a := r.randf() * TAU
		b.append_array([cos(a) * k, 0, sin(a) * k, f[0], 0, k * .86, 0, f[1], -sin(a) * k, 0, cos(a) * k, f[2], 0, a, 1 if r.randf() < .6 else 9, 0])
		box = box.expand(Vector3(f[0], f[1], f[2]))
	for lod in 2:
		var m := ShaderMaterial.new()
		m.shader = load("res://world/leaf.gdshader")
		m.set_shader_parameter("layer", 0.0)
		m.set_shader_parameter("fade", Vector2(0, 1e6))
		m.set_shader_parameter("leaves", load("res://world/data/leaves.webp"))
		m.set_shader_parameter("leaves_n", load("res://world/data/leaves_n.webp"))
		m.set_shader_parameter("rep", 2.0)
		m.set_shader_parameter("light_map", load("res://world/data/light.png"))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = WMesh.make("trees", "clump_%d" % lod, {leaf = m})
		mm.instance_count = L.size()
		mm.buffer = b
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.custom_aabb = box.grow(25)
		mi.visibility_range_begin = 0.0 if lod == 0 else 520.0
		mi.visibility_range_end = 520.0 if lod == 0 else 16000.0
		add_child(mi)

## Үңгірге жарық екі жерден түседі: аузынан шашырап, төбесіндегі тесіктен баған болып. at: есігінің орны, yaw: аузының бағыты
func cave_light(at: Vector3, yaw: float) -> void:
	den = Node3D.new()
	add_child(den)
	den.global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	# орны, жетер жері, күндізгі мен түнгі күші: ауыздан шашыраған жарық, төбедегі тесіктен шашырағаны, ұядағы жұмыртқаның жылуы
	for q in [[Vector3(0, 4.5, 9), 32.0, 6.5, 1.2], [Vector3(4, 11, -20), 34.0, 3.6, 4.4], [Vector3(0, 2.3, -18), 15.0, 1.6, 2.2]]:
		var l := OmniLight3D.new()
		l.position = q[0]
		l.omni_range = q[1]
		l.omni_attenuation = .8
		l.light_specular = .25
		l.set_meta("e", Vector2(q[2], q[3]))
		l.set_meta("warm", q[1] < 20.0)
		l.add_to_group("lit")
		den.add_child(l)
	var top := Vector3(6.2, 17.0, -23.8)
	var low := Vector3(3.2, 0.0, -19.4)
	var s := SpotLight3D.new()
	den.add_child(s)
	s.position = top
	s.look_at(den.global_transform * low, Vector3.RIGHT)
	s.spot_range = 34.0
	s.spot_angle = 15.0
	s.spot_angle_attenuation = 1.8
	s.spot_attenuation = .35
	s.shadow_enabled = true
	s.shadow_blur = 1.6
	s.set_meta("e", Vector2(16.0, 4.0))
	var m := ShaderMaterial.new()
	m.shader = load("res://world/beam.gdshader")
	var c := CylinderMesh.new()
	c.top_radius = 2.5
	c.bottom_radius = 4.1
	c.height = top.distance_to(low)
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 40
	c.rings = 1
	c.material = m
	var b := MeshInstance3D.new()
	b.mesh = c
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	den.add_child(b)
	var y := (top - low).normalized()
	var x := y.cross(Vector3.BACK).normalized()
	b.transform = Transform3D(Basis(x, y, x.cross(y)), (top + low) * .5)
	b.set_meta("beam", m)

func _den_light(p: Vector3, night: float) -> void:
	den.visible = p.distance_to(den.global_position) < 260.0
	if not den.visible:
		return
	var c := Color(.70, .80, .96).lerp(Color(.48, .60, 1.0), night)
	for l in den.get_children():
		if l is Light3D:
			var e: Vector2 = l.get_meta("e")
			l.light_energy = lerpf(e.x, e.y, night)
			l.light_color = Color(1, .72, .42) if l.get_meta("warm", false) else c if l is OmniLight3D else Color(.92, .95, 1.0).lerp(c, night)
			l.shadow_enabled = l is SpotLight3D and p.distance_to(den.global_position) < 70.0
		elif l.has_meta("beam"):
			l.get_meta("beam").set_shader_parameter("power", lerpf(.22, .10, night))
			l.get_meta("beam").set_shader_parameter("tint", c)

func follow(p: Vector3, dt: float, night: float) -> void:
	_lt -= dt
	if _lt < 0.0:
		_lt = 0.25
		_lights(p, night)
		if den:
			_den_light(p, night)
	if p.distance_to(_at) > 7.0:
		_at = p
		_solid(p)

func _lights(p: Vector3, night: float) -> void:
	var L := []
	for i in range(0, lamps.size(), 7):
		var dx := lamps[i] - p.x
		var dz := lamps[i + 2] - p.z
		var e := lamps[i + 6]
		var lim := 60.0 + e * 22.0
		if dx < lim and dx > -lim and dz < lim and dz > -lim:
			var d := Vector3(dx, lamps[i + 1] - p.y, dz).length()
			if d < lim:
				L.append([d - e * 14.0, i])
	L.sort_custom(func(a, b): return a[0] < b[0])
	for k in pool.size():
		var l := pool[k]
		l.visible = k < L.size()
		if l.visible:
			var i: int = L[k][1]
			var e := lamps[i + 6]
			l.position = Vector3(lamps[i], lamps[i + 1], lamps[i + 2])
			l.light_color = Color(lamps[i + 3], lamps[i + 4], lamps[i + 5])
			l.omni_range = 9.0 + e * 7.0
			l.light_energy = (0.9 + e * 0.9) * lerpf(0.18, 1.0, night)

## Жақын маңдағы заттарға ғана қатты дене береді: үйге кіріп, көпірмен жүруге болады
func _solid(p: Vector3) -> void:
	var want := {}
	for s in sets:
		if p.distance_to(s[2]) > s[3] + 75.0:
			continue
		var b: PackedFloat32Array = s[1]
		var r: float = WMesh.info("props")[s[0]].r
		for o in range(0, b.size(), 16):
			var k := Vector3(b[o], b[o + 4], b[o + 8]).length()
			if Vector3(b[o + 3] - p.x, b[o + 7] - p.y, b[o + 11] - p.z).length() < r * maxf(k, Vector3(b[o + 1], b[o + 5], b[o + 9]).length()) + 60.0:
				want["%s|%d|%d" % [s[0], int(b[o + 3] * 4), int(b[o + 11] * 4)] + str(int(b[o + 7]))] = [s[0], b, o]
	for k in live.keys():
		if not want.has(k):
			live[k].queue_free()
			live.erase(k)
	for k in want:
		if live.has(k):
			continue
		var q: Array = want[k]
		if not shapes.has(q[0]):
			shapes[q[0]] = meshes.values()[0].create_trimesh_shape() if false else _shape(q[0])
		var c := CollisionShape3D.new()
		c.shape = shapes[q[0]]
		var b: PackedFloat32Array = q[1]
		var o: int = q[2]
		c.transform = Transform3D(Vector3(b[o], b[o + 4], b[o + 8]), Vector3(b[o + 1], b[o + 5], b[o + 9]), Vector3(b[o + 2], b[o + 6], b[o + 10]), Vector3(b[o + 3], b[o + 7], b[o + 11]))
		body.add_child(c)
		live[k] = c

func _shape(part: String) -> Shape3D:
	for k in meshes:
		if k.begins_with(part + ("~/" if part in PLAIN else "/")):
			var s: ConcavePolygonShape3D = meshes[k].create_trimesh_shape()
			s.backface_collision = true
			return s
	return null
