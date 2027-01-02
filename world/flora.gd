class_name WFlora extends Node3D
## Орман. Алыста суреттер (320 м шаршымен жүктеледі), жақында нағыз модельдер.
const CELL := 320.0
const CW := 104
const CH := 50
const KINDS := ["oak", "ash", "aspen", "pine", "giant", "dead"]
const REACH := {giant = 2.6, bush = .56}          # модель қанша алысқа дейін салынады (close пен mid-ке көбейтіледі)
const SHADE := .82                  # көлеңке mid-тің қанша бөлігіне дейін түседі
const BUSH := 10.5                  # бұтаның торы, м
var g: WGround
var head: PackedInt32Array
var blob: PackedByteArray
var base := 0
var open := []                      # [ортасы, радиусы]: ағаш өспейтін алаңдар (қасиетті орындар)
var extra := []                     # сюжет отырғызған ағаштар: файлдағыдай он алты саннан (row())
var live := {}                      # шаршы -> MultiMeshInstance3D
var data := {}                      # шаршы -> PackedFloat32Array
var far_mat: ShaderMaterial
var quad: ArrayMesh
var radius := 2700.0
var mid := 135.0
var close := 56.0
var near_sets := {}                 # "oak0_0" -> MultiMeshInstance3D
var shade_sets := {}                # "oak0" -> көлеңке ғана түсіретін жеңіл көшірме: көлеңке төрт рет салынады
var rep := 1.0                      # жапырақ суреті неше рет қайталанады: алып ағашта ұсағырақ
var crop := 1.0                     # жапырақ суретінің қанша бөлігі алынады: аз болса, жапырақ ірі
var thick := 0.0                    # камераның айналасы қаншалық қалың орман: 0..1
var _thick := 0.0
var around := 1.0                   # 34 м ішіндегі ағаш саны
var _around := 1.0
var _at := Vector3(1e9, 0, 0)
var _job := -1
var _out := {}

func setup(ground: WGround) -> void:
	g = ground
	blob = FileAccess.get_file_as_bytes("res://world/data/forest.dat")
	base = CW * CH * 12
	head = blob.slice(0, base).to_int32_array()
	var info := WMesh.info("trees")
	far_mat = ShaderMaterial.new()
	far_mat.shader = preload("res://world/far.gdshader")
	far_mat.set_shader_parameter("far_map", load("res://world/data/far.webp"))
	far_mat.set_shader_parameter("far_nrm", load("res://world/data/far_n.webp"))
	far_mat.set_shader_parameter("light_map", load("res://world/data/light.png"))
	var sz := []
	for k in KINDS:
		sz.append(Vector4(info[k + "0_0"].rad, info[k + "0_0"].cy, 0, 0))
	far_mat.set_shader_parameter("size", sz)
	far_mat.set_shader_parameter("near", mid)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-1, 1, 0), Vector3(1, 1, 0), Vector3(-1, -1, 0), Vector3(1, -1, 0)])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 1, 3, 2])
	quad = ArrayMesh.new()
	quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	for kind: String in KINDS + ["bush"]:
		for v in 2:
			for lod in 2:
				crop = 1.0 if lod or kind in ["giant", "pine"] else .40 if kind == "bush" else .58
				rep = (2.0 if kind == "giant" else 1.0) * (1.0 + lod)          # орта ағаштың картасы аз әрі үлкен: суреті төрт рет ұсақ қайталанса, шоқ болып жабысып қалмайды
				var n := "%s%d_%d" % [kind, v, lod]
				if not info.has(n):
					continue
				var big: float = REACH.get(kind, 1.0)
				var fade := Vector2(0.0, close * big) if lod == 0 else Vector2(close * big, mid * big)
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.use_custom_data = true
				mm.mesh = WMesh.make("trees", n, {bark = _mat("bark", info[n].bark, fade), leaf = _mat("leaf", info[n].leaf, fade)})
				var mi := MultiMeshInstance3D.new()
				mi.multimesh = mm
				mi.custom_aabb = AABB(Vector3(-20000, -100, -10000), Vector3(40000, 2000, 20000))
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(mi)
				near_sets[n] = mi
				if lod:                      # көлеңкені жеңіл көшірме түсіреді: жапырағының жартысы жоқ, жерге күннің дағы түседі
					var sm := MultiMesh.new()
					sm.transform_format = MultiMesh.TRANSFORM_3D
					sm.use_custom_data = true
					var sf := Vector2(0.0, mid * big * SHADE)
					sm.mesh = WMesh.make("trees", n, {bark = _mat("bark", info[n].bark, sf), leaf = _mat("leaf", info[n].leaf, sf)}, {leaf = .26, bark = .45})
					var si := MultiMeshInstance3D.new()
					si.multimesh = sm
					si.custom_aabb = mi.custom_aabb
					si.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
					add_child(si)
					shade_sets[n.left(-2)] = si

func _mat(kind: String, layer: float, fade: Vector2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://world/%s.gdshader" % kind)
	m.set_shader_parameter("layer", layer)
	m.set_shader_parameter("fade", fade)
	m.set_shader_parameter("light_map", load("res://world/data/light.png"))
	if kind == "leaf":
		m.set_shader_parameter("leaves", load("res://world/data/leaves.webp"))
		m.set_shader_parameter("leaves_n", load("res://world/data/leaves_n.webp"))
		m.set_shader_parameter("rep", rep)
		m.set_shader_parameter("crop", crop)
	else:
		m.set_shader_parameter("bark", load("res://world/data/bark.webp"))
		m.set_shader_parameter("bark_n", load("res://world/data/bark_n.webp"))
	return m

func range_set(r: float, m: float, c: float) -> void:
	radius = r
	mid = m
	close = c
	far_mat.set_shader_parameter("near", m)
	far_mat.set_shader_parameter("far", r)
	for n in near_sets:
		var big: float = REACH.get(n.left(-3), 1.0)
		var f := Vector2(0.0, c * big) if n.ends_with("_0") else Vector2(c * big, m * big)
		var me: Mesh = near_sets[n].multimesh.mesh
		for i in me.get_surface_count():
			(me.surface_get_material(i) as ShaderMaterial).set_shader_parameter("fade", f)
	for n in shade_sets:
		var me: Mesh = shade_sets[n].multimesh.mesh
		for i in me.get_surface_count():
			(me.surface_get_material(i) as ShaderMaterial).set_shader_parameter("fade", Vector2(0.0, m * SHADE * float(REACH.get(n.left(-1), 1.0))))
	_at = Vector3(1e9, 0, 0)

func _load(c: int) -> PackedFloat32Array:
	if not data.has(c):
		var o := head[c * 3]
		var n := head[c * 3 + 2]
		data[c] = blob.slice(base + o, base + o + head[c * 3 + 1]).decompress(n * 64, FileAccess.COMPRESSION_DEFLATE).to_float32_array() if n else PackedFloat32Array()
		var mid_ := Vector2((c % CW + .5) * CELL - 16500.0, (c / CW + .5) * CELL - 8000.0)
		for q in open:
			if mid_.distance_to(q[0]) > float(q[1]) + CELL * .75:
				continue
			var a: PackedFloat32Array = data[c]
			var b := PackedFloat32Array()
			for i in range(0, a.size(), 16):
				if Vector2(a[i + 3], a[i + 11]).distance_to(q[0]) > float(q[1]):
					b.append_array(a.slice(i, i + 16))
			data[c] = b
		for q: PackedFloat32Array in extra:
			if int((q[11] + 8000.0) / CELL) * CW + int((q[3] + 16500.0) / CELL) == c:
				var d: PackedFloat32Array = data[c].duplicate()
				d.append_array(q)
				data[c] = d
	return data[c]

## Сюжеттің бір ағашы. wide: дәл осы еселікпен салынады (shape() өзгертпейді)
static func row(p: Vector3, kind: int, v: int, wide: float, yaw: float) -> PackedFloat32Array:
	var s := wide / shape(p.x, p.z, kind).x
	return PackedFloat32Array([s, 0, 0, p.x, 0, s, 0, p.y, 0, 0, s, p.z, kind, yaw, 0.0, v])

## open өзгерсе: осы шеңберлерге тиетін шаршылар қайта оқылады
func reload(list: Array) -> void:
	for c: int in data.keys() + live.keys():
		var m := Vector2((c % CW + .5) * CELL - 16500.0, (c / CW + .5) * CELL - 8000.0)
		if list.any(func(q): return m.distance_to(q[0]) < float(q[1]) + CELL * .75):
			data.erase(c)
			if live.has(c):
				live[c].queue_free()
				live.erase(c)
	_at = Vector3(1e9, 0, 0)

## Ойын жабылғанда ағаш санап отырған ағынды күтеміз: күтпесе, код өшіп қалған соң да жүріп, қате береді
func _exit_tree() -> void:
	if _job >= 0:
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1

## budget: бір кадрда неше шаршы жүктеуге болады
func follow(p: Vector3, budget := 5) -> void:
	var cx := int((p.x + 16500.0) / CELL)
	var cz := int((p.z + 8000.0) / CELL)
	var r := ceili(radius * 1.7 / CELL)
	var todo := []
	for j in range(maxi(0, cz - r), mini(CH, cz + r + 1)):
		for i in range(maxi(0, cx - r), mini(CW, cx + r + 1)):
			var c := j * CW + i
			if head[c * 3 + 2] == 0 or live.has(c):
				continue
			var d := Vector2((i + 0.5) * CELL - 16500.0 - p.x, (j + 0.5) * CELL - 8000.0 - p.z).length()
			if d < radius + CELL * 0.75:
				todo.append([d, c])
	if todo.size() > budget:
		todo.sort_custom(func(a, b): return a[0] < b[0])
	for k in mini(budget, todo.size()):
		_spawn(todo[k][1])
	for c in live.keys():
		var q := Vector2((c % CW + 0.5) * CELL - 16500.0 - p.x, (c / CW + 0.5) * CELL - 8000.0 - p.z).length()
		if q > radius + CELL * 2.0:
			live[c].queue_free()
			live.erase(c)
			data.erase(c)
	if _job >= 0 and WorkerThreadPool.is_task_completed(_job):
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1
		for set_ in [near_sets, shade_sets]:
			for n in set_:
				var b: PackedFloat32Array = _out.get(n, PackedFloat32Array())
				var mm: MultiMesh = set_[n].multimesh
				var cnt := b.size() / 16
				if mm.instance_count < cnt:
					mm.instance_count = cnt + 64
				mm.visible_instance_count = cnt
				if cnt:
					b.resize(mm.instance_count * 16)
					mm.buffer = b
		thick = _thick
		around = _around
	if _job < 0 and p.distance_to(_at) > 9.0:
		_at = p
		var src := []
		var rr := ceili(mid * 2.6 / CELL)
		for j in range(maxi(0, cz - rr), mini(CH, cz + rr + 1)):
			for i in range(maxi(0, cx - rr), mini(CW, cx + rr + 1)):
				if head[(j * CW + i) * 3 + 2]:
					src.append(_load(j * CW + i))
		_job = WorkerThreadPool.add_task(_near.bind(src, p))

## Әр ағаштың бітімі бөлек: ені, биіктігі, қисайғаны. far.gdshader ішіндегі shape() дәл осындай: алыстан жақындағанда ағаш өзгеріп кетпейді
static func shape(x: float, z: float, k: int) -> Vector4:
	var a := fposmod(x * .137 + z * .291, 1.0)
	var b := fposmod(x * .411 + z * .173, 1.0)
	var c := fposmod(x * .059 + z * .523, 1.0)
	var big := lerpf(.60, 1.22, pow(a, .75)) if k != 4 else 1.0          # жас ағаш та, кәрі ағаш та бар
	return Vector4(big * lerpf(.80, 1.22, b), big * lerpf(1.20, .84, b) * lerpf(.9, 1.14, c), (c - .5) * .16, (b - .5) * .16)

func _near(src: Array, p: Vector3) -> void:
	var o := {}
	for n in near_sets.keys() + shade_sets.keys():
		o[n] = PackedFloat32Array()
	var c0 := close + 10.0
	var cnt := 0.0
	var m0 := mid + 12.0
	for a: PackedFloat32Array in src:
		for i in range(0, a.size(), 16):
			var dx := a[i + 3] - p.x
			var dz := a[i + 11] - p.z
			var k := int(a[i + 12])
			var big := 2.6 if k == 4 else 1.0
			var lim := m0 * big
			if dx > lim or dx < -lim or dz > lim or dz < -lim:
				continue
			var dy := a[i + 7] - p.y
			var d := sqrt(dx * dx + dy * dy + dz * dz)
			if d > lim:
				continue
			if d < 34.0 * big and k != 5:
				cnt += big
			var v := int(a[i + 15]) if k != 4 else 0
			var z := shape(a[i + 3], a[i + 11], k)
			var s := a[i] * z.x
			var hi := a[i] * z.y
			var co := cos(a[i + 13]) * s
			var si := sin(a[i + 13]) * s
			var row := PackedFloat32Array([co, z.z * hi, si, a[i + 3], 0.0, hi, 0.0, a[i + 7], -si, z.w * hi, co, a[i + 11], a[i + 12], a[i + 13], a[i + 14], a[i + 15]])
			if d < c0 * big:
				o["%s%d_0" % [KINDS[k], v]].append_array(row)
			if d > (close - 24.0) * big:
				o["%s%d_1" % [KINDS[k], v]].append_array(row)
			if d < m0 * SHADE * big:
				o["%s%d" % [KINDS[k], v]].append_array(row)
	_bushes(o, p)
	_out = o
	_thick = smoothstep(6.0, 30.0, cnt)
	_around = cnt

## Бұталар: орны тұрақты тор бойынша есептеледі, файлда сақталмайды. Орман шетінде қалың, ашық шалғында сирек.
func _bushes(o: Dictionary, p: Vector3) -> void:
	if WTex.lawn == null or WTex.wood == null:
		return
	var far := mid * float(REACH.bush) + 6.0
	var c0 := close * float(REACH.bush)
	var r := ceili(far / BUSH)
	var ci := floori(p.x / BUSH)
	var cj := floori(p.z / BUSH)
	for j in range(cj - r, cj + r + 1):
		for i in range(ci - r, ci + r + 1):
			var h := hash(Vector2i(i, j))
			var x := (i + (h & 255) / 255.0) * BUSH
			var z := (j + (h >> 8 & 255) / 255.0) * BUSH
			var d := Vector2(x - p.x, z - p.z).length()
			if d > far:
				continue
			var a := clampi(int((x + 16500.0) / 10.0), 0, 3299)
			var b := clampi(int((z + 8000.0) / 10.0), 0, 1599)
			var w := WTex.wood.get_pixel(a, b).r
			var edge := smoothstep(.10, .42, w) * (1.0 - .45 * smoothstep(.7, 1.0, w))
			var pack := (hash(Vector2i(floori(x / 47.0), floori(z / 47.0))) & 255) / 255.0          # шалғында топ-топ болып өседі
			if (h >> 16 & 255) / 255.0 > WTex.lawn.get_pixel(a, b).g * (.02 + .30 * pack * pack * pack + .62 * edge) + edge * .10:
				continue
			if open.any(func(q): return Vector2(x, z).distance_to(q[0]) < float(q[1])):
				continue
			var y := g.height(x, z)
			if y < 1.5 or absf(g.height(x + 1.5, z) - y) + absf(g.height(x, z + 1.5) - y) > 1.7:
				continue
			var k := (h >> 24 & 255) / 255.0
			var s := lerpf(.34, 1.0, k * k)
			var t := k * 40.0
			var v := h & 1
			var row := PackedFloat32Array([cos(t) * s, 0.0, sin(t) * s, x, 0.0, s * lerpf(.75, 1.1, fposmod(k * 7.0, 1.0)), 0.0, y - .08, -sin(t) * s, 0.0, cos(t) * s, z, 1.0, t, [1.0, 1.0, 0.0, 9.0][h >> 3 & 3], v])
			if d < c0 + 3.0:
				o["bush%d_0" % v].append_array(row)
			if d > c0 - 12.0:
				o["bush%d_1" % v].append_array(row)
			if d < far * SHADE:
				o["bush%d" % v].append_array(row)

## Тексеруге: қай модельден қанша үшбұрыш шығып тұр
func load_of() -> String:
	var o := []
	for set_ in [near_sets, shade_sets]:
		for n in set_:
			var mm: MultiMesh = set_[n].multimesh
			var t := 0
			for i in mm.mesh.get_surface_count():
				t += mm.mesh.surface_get_array_index_len(i) / 3
			if mm.visible_instance_count > 0:
				o.append("%s%s %d×%d=%.2f" % ["көл " if set_ == shade_sets else "", n, mm.visible_instance_count, t, mm.visible_instance_count * t / 1e6])
	return ", ".join(o)

func _spawn(c: int) -> void:
	var b := _load(c)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = b.size() / 16
	mm.buffer = b
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = far_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var x := (c % CW) * CELL - 16500.0
	var z := (c / CW) * CELL - 8000.0
	var bb := g.bounds(x, z, CELL)
	mi.custom_aabb = AABB(Vector3(x - 40, bb.x - 10, z - 40), Vector3(CELL + 80, bb.y - bb.x + 130, CELL + 80))
	add_child(mi)
	live[c] = mi
