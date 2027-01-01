class_name WScan extends Node3D
## Нағыз жартас, қойтас, түбір, құлаған ағаш (фотоскан, tools/world/scan.py). Орны сақталмайды: жердің тіктігі мен картадағы маскадан есептеледі,
## сондықтан бір жерде әрқашан бір тас тұрады. 320 метрлік шаршымен бөлек ағында саналады.
const CELL := 320.0
const CLIFFS := ["mountainside", "namaqualand_cliff_01", "namaqualand_cliff_02", "rock_face_01", "rock_face_02"]
const BACK := [.22, .57, .71, .78, .58]                     # модельдің өз еңісі, радиан: беткейге сай шалқайту үшін
const BOULDERS := ["boulder_01", "namaqualand_boulder_02", "namaqualand_boulder_03", "namaqualand_boulder_04"]
const MOSSY := ["rock_moss_set_01_0", "rock_moss_set_01_1", "rock_moss_set_01_2", "rock_moss_set_01_3", "rock_moss_set_01_4", "rock_moss_set_01_5", "rock_moss_set_02_0", "rock_moss_set_02_1", "rock_moss_set_02_2", "rock_moss_set_02_3", "rock_moss_set_02_4", "rock_moss_set_02_5", "rock_moss_set_02_6"]
const WOOD := ["tree_stump_01", "tree_stump_02", "dead_tree_trunk", "dead_tree_trunk_02", "root_cluster_01"]
const ROW := 17                     # бір заттың жазбасы: 12 орны, 4 қосымша (қабаты, түрі, кездейсоқ, алыстығы), радиусы
var g: WGround
var names: Array[String] = []
var info: Dictionary
var nodes := {}                     # "аты_деңгейі" -> MultiMeshInstance3D
var cells := {}                     # шаршы -> [әр модельге бір тізім]
var shut := []                      # [ортасы, радиусы]: тас қойылмайтын жер
var fix := []                       # қолмен қойылғаны: [аты, орны, бұрышы, биіктігі, еңкеюі]
var roads := {}                     # 12 м тордағы жол
var mat: ShaderMaterial
var body := StaticBody3D.new()
var shapes := {}
var live := {}
var reach := 1.0                    # сапа: алыстығы
var _at := Vector3(1e9, 0, 0)
var _solid_at := Vector3(1e9, 0, 0)
var _job := -1
var _out := {}
var _full := false

func setup(ground: WGround, places: Array, lines: Array, clear: Array) -> void:
	g = ground
	info = WMesh.info("scan")
	shut = clear.duplicate()
	for p in places:
		shut.append([Vector2(p.wx, p.wz), float(p.get("r", 9)) * 10.0 + 26.0])
	for l in lines:
		for i in l.size() - 1:
			var a := Vector2(l[i][0], l[i][1]) * 10.0 - Vector2(16500, 8000)
			var b := Vector2(l[i + 1][0], l[i + 1][1]) * 10.0 - Vector2(16500, 8000)
			var n := ceili(a.distance_to(b) / 6.0)
			for k in n + 1:
				var q := a.lerp(b, float(k) / maxf(n, 1)) / 12.0
				for e in [Vector2(.45, 0), Vector2(-.45, 0), Vector2(0, .45), Vector2(0, -.45)]:
					roads[Vector2i((q + e).floor())] = true
	mat = ShaderMaterial.new()
	mat.shader = load("res://world/scan.gdshader")
	for n in ["scan", "scan_n", "photo", "photo_n"]:
		mat.set_shader_parameter(n, load("res://world/data/%s.webp" % n))
	mat.set_shader_parameter("height_map", g.tex)
	for n in ["color", "m1", "m2", "normal"]:
		mat.set_shader_parameter(n + "_map", WTex.take(n))
	mat.set_shader_parameter("light_map", load("res://world/data/light.png"))
	for n in CLIFFS + BOULDERS + MOSSY + WOOD:
		names.append(n)
		for l in 3:
			var k := "%s_%d" % [n, l]
			if not info.has(k):
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = WMesh.make("scan", k, {rock = mat})
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.custom_aabb = AABB(Vector3(-20000, -100, -10000), Vector3(40000, 2000, 20000))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			nodes[k] = mi
			if l == 1:                       # көлеңкесін жеңіл көшірмесі түсіреді, онда да тек жақыннан
				var so := mi.duplicate() as MultiMeshInstance3D
				so.multimesh = mm.duplicate()
				so.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				add_child(so)
				nodes[n + "_s"] = so
	add_child(body)

func _exit_tree() -> void:
	if _job >= 0:
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1

func range_set(k: float) -> void:
	reach = k
	_at = Vector3(1e9, 0, 0)

## all: сурет түсіргенде бәрін бірден санаймыз
func follow(p: Vector3, all := false) -> void:
	if all:
		if _job >= 0:
			WorkerThreadPool.wait_for_task_completion(_job)
			_job = -1
		_gather(p, 100000)
		_apply()
		return
	if _job >= 0 and WorkerThreadPool.is_task_completed(_job):
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1
		_apply()
	if _job < 0 and (p.distance_to(_at) > 10.0 or not _full):
		_at = p
		_job = WorkerThreadPool.add_task(_gather.bind(p, 8))

func _apply() -> void:
	for n in nodes:
		var b: PackedFloat32Array = _out.get(n, PackedFloat32Array())
		var mm: MultiMesh = nodes[n].multimesh
		var cnt := b.size() / 16
		if mm.instance_count < cnt:
			mm.instance_count = cnt + 24
		mm.visible_instance_count = cnt
		if cnt:
			b.resize(mm.instance_count * 16)
			mm.buffer = b

func _gather(p: Vector3, budget: int) -> void:
	var far := 2600.0 * reach
	var r := ceili(far / CELL)
	var cx := floori(p.x / CELL)
	var cz := floori(p.z / CELL)
	var near_ := []
	for j in range(cz - r, cz + r + 1):
		for i in range(cx - r, cx + r + 1):
			var d := Vector2((i + .5) * CELL - p.x, (j + .5) * CELL - p.z).length()
			if d < far + CELL * .7 and absf((i + .5) * CELL) < 16500.0 and absf((j + .5) * CELL) < 8000.0:
				near_.append([d, Vector2i(i, j)])
	near_.sort_custom(func(a, b): return a[0] < b[0])
	var o := {}
	for n in nodes:
		o[n] = PackedFloat32Array()
	var full := true
	for q in near_:
		# алыс шаршыдан тек үлкен құздар керек: ұсағы жақындағанда саналады
		var key: Vector2i = q[1]
		var fine: bool = q[0] < 620.0
		for part in ([0, 1, 2] if fine else [0, 2]):
			var id := Vector3i(key.x, key.y, part)
			if not cells.has(id):
				if budget <= 0:
					full = false
					continue
				budget -= 1
				cells[id] = _cliffs(key) if part == 0 else _small(key) if part == 1 else _fixed(key)
			for k in cells[id]:
				var a: PackedFloat32Array = cells[id][k]
				for i in range(0, a.size(), ROW):
					var d := Vector3(a[i + 3] - p.x, a[i + 7] - p.y, a[i + 11] - p.z).length()
					var rad := a[i + 16]
					if d > a[i + 15] * reach:
						continue
					if d < rad + (190.0 if k < CLIFFS.size() else 45.0) * minf(reach, 1.0):
						o[names[k] + "_s"].append_array(a.slice(i, i + 16))
					var l := 0 if d < rad * 5.5 else 1 if d < rad * 20.0 else 2
					var n := "%s_%d" % [names[k], l]
					if not o.has(n):
						n = "%s_%d" % [names[k], l - 1]
					o[n].append_array(a.slice(i, i + 16))
	_out = o
	_full = full
	if cells.size() > 900:               # ұзақ ұшқанда жад толмасын
		for id in cells.keys():
			if Vector2((id.x + .5) * CELL - p.x, (id.y + .5) * CELL - p.z).length() > far + CELL * 3.0:
				cells.erase(id)

func _shut(x: float, z: float, pad := 0.0) -> bool:
	for q in shut:
		if Vector2(x, z).distance_to(q[0]) < float(q[1]) + pad:
			return true
	return false

func _put(o: Dictionary, k: int, b: Basis, at: Vector3, kind: float, far: float) -> void:
	var inf: Dictionary = info[names[k] + "_0"]
	var s: Array = inf.size
	var sc := b.x.length()
	var rad := Vector3(s[0], s[1], s[2]).length() * .5 * sc
	if not o.has(k):
		o[k] = PackedFloat32Array()
	o[k].append_array([b.x.x, b.y.x, b.z.x, at.x, b.x.y, b.y.y, b.z.y, at.y, b.x.z, b.y.z, b.z.z, at.z, float(inf.layer), kind, fposmod(at.x * .37 + at.z * .73, 1.0), minf(rad * far, 2600.0), rad])

## Тік беткейдегі үлкен құздар
func _cliffs(c: Vector2i) -> Dictionary:
	var o := {}
	var G := 32.0
	var n := int(CELL / G)
	for j in n:
		for i in n:
			var h := hash(Vector2i(c.x * n + i, c.y * n + j))
			var x := c.x * CELL + (i + (h & 255) / 255.0) * G
			var z := c.y * CELL + (j + (h >> 8 & 255) / 255.0) * G
			var y := g.height(x, z)
			if y < -6.0:
				continue
			var nr := g.normal(x, z, 9.0)
			if nr.y > .80 or (h >> 16 & 255) / 255.0 > smoothstep(.80, .62, nr.y) * .92:
				continue
			var d := Vector2(nr.x, nr.z).normalized()
			var r := (h >> 24 & 255) / 255.0
			var e := Vector2(-d.y, d.x)
			var up := 1e6                       # жоғарыда қанша тау бар: құздың төбесі де, екі шеті де ауада қалмасын
			for q in 3:
				var w := e * (q - 1) * 12.0
				up = minf(up, maxf(g.height(x - d.x * 12.0 + w.x, z - d.y * 12.0 + w.y), g.height(x - d.x * 24.0 + w.x, z - d.y * 24.0 + w.y)) - y)
			var tall := clampf(up * lerpf(.70, 1.12, r), 0.0, 44.0)
			if tall < 5.0 or _shut(x, z, 14.0):
				continue
			var k: int = [0, 1, 2, 0, 1, 2, 3, 4][h >> 4 & 7]
			if tall < 11.0:
				k = [1, 3, 4, 2][h >> 4 & 3]
			var s: Array = info[CLIFFS[k] + "_0"].size
			var sc: float = tall / float(s[1])
			var lean := clampf((atan2(nr.y, Vector2(nr.x, nr.z).length()) - float(BACK[k])) * .65, -.35, .75)
			var f := Vector3(d.x, 0, d.y)
			var side := Vector3.UP.cross(f)
			var a := (((h >> 12 & 255) / 255.0) - .5) * .9
			f = f.rotated(Vector3.UP, a)
			side = side.rotated(Vector3.UP, a)
			var u := Vector3.UP * cos(lean) - f * sin(lean)
			f = side.cross(u)
			var wide := lerpf(.95, 1.45, (h >> 20 & 255) / 255.0)
			var b := Basis(side * sc * wide , u * sc, f * sc * lerpf(.9, 1.2, r))
			var at := Vector3(x, y, z) - u * tall * .20 - f * float(s[2]) * sc * .26
			_put(o, k, b, at, 0.0, 120.0)
	return o

func _fixed(c: Vector2i) -> Dictionary:
	var o := {}
	for q in fix:
		var at: Vector3 = q[1]
		if Vector2i(floori(at.x / CELL), floori(at.z / CELL)) != c:
			continue
		var s: Array = info[q[0] + "_0"].size
		var sc: float = q[3] / float(s[1])
		var b := Basis(Vector3.UP, q[2]) * Basis(Vector3.RIGHT, q[4])
		_put(o, names.find(q[0]), b.scaled(Vector3.ONE * sc), at, 0.0, 130.0)
	return o

## Қойтас, мүкті тас, түбір, құлаған ағаш
func _small(c: Vector2i) -> Dictionary:
	var o := {}
	if WTex.lawn == null or WTex.wood == null:
		return o
	var G := 11.0
	var n := int(CELL / G)
	for j in n:
		for i in n:
			var h := hash(Vector2i(c.x * n + i + 90001, c.y * n + j))
			var x := c.x * CELL + (i + (h & 255) / 255.0) * G
			var z := c.y * CELL + (j + (h >> 8 & 255) / 255.0) * G
			var u := clampi(int((x + 16500.0) / 10.0), 0, 3299)
			var v := clampi(int((z + 8000.0) / 10.0), 0, 1599)
			var wood := WTex.wood.get_pixel(u, v).r
			var lawn: Color = WTex.lawn.get_pixel(u, v)
			var w := (h >> 16 & 255) / 255.0
			var pack := (hash(Vector2i(floori(x / 41.0), floori(z / 41.0))) & 255) / 255.0          # тас та топ-топ жатады
			var bare := lawn.r                                          # жартасты жер
			var p := .012 + .11 * pack * pack * pack + bare * .30 + smoothstep(.3, .8, wood) * (.07 + .12 * pack)
			if w > p:
				continue
			var y := g.height(x, z)
			if y < .6 or roads.has(Vector2i(floori(x / 12.0), floori(z / 12.0))) or _shut(x, z):
				continue
			var nr := g.normal(x, z, 3.0)
			var r := (h >> 24 & 255) / 255.0
			var yaw := (h >> 5 & 255) / 255.0 * TAU
			if nr.y < .55:
				continue
			var log := wood > .45 and (h >> 3 & 7) < 3
			var k: int
			var sc: float
			var sink := .22
			if log:
				if nr.y < .9:
					continue
				k = CLIFFS.size() + BOULDERS.size() + MOSSY.size() + (h >> 9) % WOOD.size()
				sc = lerpf(.9, 1.7, r)
				sink = .10
			elif wood > .3:
				k = CLIFFS.size() + BOULDERS.size() + (h >> 9) % MOSSY.size()
				sc = lerpf(.30, 1.25, r * r)
			else:
				k = CLIFFS.size() + (h >> 9) % BOULDERS.size()
				sc = lerpf(.22, 1.0, r * r * r) * (1.0 + bare * 1.3 * r)
			var t := (Vector3.UP * .5 + nr).normalized()                # жерге сай сәл қисайған
			var f := Vector3(sin(yaw), 0, cos(yaw))
			var side := t.cross(f).normalized()
			f = side.cross(t)
			var s: Array = info[names[k] + "_0"].size
			_put(o, k, Basis(side * sc, t * sc, f * sc), Vector3(x, y, z) - t * float(s[1]) * sc * sink, 2.0 if log else 1.0 if wood > .3 else 0.0, 130.0)
	return o

## Жақын маңдағы тастың қатты денесі бар: адам да, айдаһар да арасынан өтіп кетпейді
func solid(p: Vector3) -> void:
	if p.distance_to(_solid_at) < 7.0:
		return
	_solid_at = p
	var want := {}
	var cx := floori(p.x / CELL)
	var cz := floori(p.z / CELL)
	if _job >= 0:                        # ағын шаршыларды толтырып жатыр: келесі қадамда қараймыз
		_solid_at = Vector3(1e9, 0, 0)
		return
	for j in range(cz - 1, cz + 2):
		for i in range(cx - 1, cx + 2):
			for part in 3:
				var all: Dictionary = cells.get(Vector3i(i, j, part), {})
				for k in all:
					var a: PackedFloat32Array = all[k]
					for q in range(0, a.size(), ROW):
						var rad := a[q + 16]
						if rad < .45:
							continue
						var at := Vector3(a[q + 3], a[q + 7], a[q + 11])
						if at.distance_to(p) < rad + 34.0:
							want["%d|%d|%d" % [k, int(at.x * 8.0), int(at.z * 8.0)]] = [k, a, q]
	for k in live.keys():
		if not want.has(k):
			live[k].queue_free()
			live.erase(k)
	for k in want:
		if live.has(k):
			continue
		var w: Array = want[k]
		if not shapes.has(w[0]):
			var m: Mesh = (nodes["%s_%d" % [names[w[0]], 1]] as MultiMeshInstance3D).multimesh.mesh
			var f := ConcavePolygonShape3D.new()
			f.set_faces(m.get_faces())
			f.backface_collision = true
			shapes[w[0]] = f
		var s := CollisionShape3D.new()
		s.shape = shapes[w[0]]
		var a: PackedFloat32Array = w[1]
		var q: int = w[2]
		s.transform = Transform3D(Vector3(a[q], a[q + 4], a[q + 8]), Vector3(a[q + 1], a[q + 5], a[q + 9]), Vector3(a[q + 2], a[q + 6], a[q + 10]), Vector3(a[q + 3], a[q + 7], a[q + 11]))
		body.add_child(s)
		live[k] = s

func count() -> String:
	var t := 0
	var c := 0
	for n in nodes:
		var mm: MultiMesh = nodes[n].multimesh
		c += maxi(mm.visible_instance_count, 0)
		t += maxi(mm.visible_instance_count, 0) * int(info[n if info.has(n) else n.trim_suffix("s") + "1"].tri)
	return "%d тас, %.2f млн үшбұрыш, %d шаршы" % [c, t / 1e6, cells.size()]
