class_name WFolk extends Node3D
## Қала халқы: жақын маңдағы қаланың көшелерімен жүреді, тоқтап әңгімелеседі, айдаһар төмен ұшса тізе бүгеді.
## Денелері: tools/world/crowd.py. Қимылдары осы жерде бір рет есептеліп, суретке (bones) жазылады, оны folk.gdshader оқиды.
const RACE := {sybyr = 1, terentau = 2, kuldi = 3}
#            адам, элф, гном, гоблин: денесі, үлесі
const KIN := [{m0 = 24, m1 = 18, m2 = 9, f0 = 22, f1 = 15, k0 = 12}, {e0 = 45, e1 = 55}, {d0 = 60, d1 = 40}, {g0 = 36, g1 = 34, g2 = 30}]
const SIZE := {e0 = .92, e1 = .96, g0 = .84, g1 = .82, g2 = .88}
const GREY := {m1 = .3, m2 = .9, f1 = .3, d0 = .25, e0 = .2, g1 = .3}          # шашы ағарғандардың үлесі
#            бірінші қатары: айналым 24 не 16 кадр, соңында біріншісі қайталанады
const WALK := 0
const RUN := 25
const IDLE := 50
const TALK := 67
const FOLD := 84
const BOW := 101          # 101 тік тұрып иілу, 102 тізе бүгу
const LIE := 103          # ұйықтап жатыр: 103 қолы кеудесінде, 104 бір қолы ғана кеудесінде
const ROWS := 105
const SLEEPY := ["m0", "f0", "m1", "e0", "f1", "m2", "d0", "f0", "e1", "k0", "m0", "f1", "d1", "g1"]          # қайықта ұйықтап жатқандар: әр халықтан
const NEAR := 24.0
const FAR := 68.0
static var _kind := {}

## Бір дене: үш көшірмесі, материалы, бір адымының ұзындығы (жүру, жүгіру)
static func kind(who: String) -> Dictionary:
	if _kind.has(who):
		return _kind[who]
	var d: Dictionary = WMesh.info("crowd")[who + "_0"]
	var a := {}
	var b := {}
	for k in d.bones:
		a[k.n] = Vector3(k.a[0], k.a[1], k.a[2])
		b[k.n] = Vector3(k.b[0], k.b[1], k.b[2])
	var img := PackedFloat32Array()
	for i in 25:
		_row(img, d.bones, a, b, WRig.step(i / 24.0, 0.0))
	for i in 25:
		_row(img, d.bones, a, b, WRig.step(i / 24.0, 1.0), -.005 - cos(TAU * i / 12.0 - 1.5) * .045)
	for k in [IDLE, TALK, FOLD]:
		for i in 17:
			_row(img, d.bones, a, b, _still(k, i / 16.0))
	_row(img, d.bones, a, b, _still(BOW, 0.0))
	_row(img, d.bones, a, b, _still(BOW + 1, 0.0))
	for i in 2:                               # аяғы төменірек: кең көйлек көрпеден шығып тұрмасын
		_row(img, d.bones, a, b, _still(LIE + i, 0.0), -1e6, Transform3D(Basis(Vector3.RIGHT, PI / 2 - .165 / a.head.y), Vector3(0, -.056, 0)))
	var pic := Image.create_from_data(51, ROWS, false, Image.FORMAT_RGBAF, img.to_byte_array())
	pic.convert(Image.FORMAT_RGBAH)
	var r := 0
	for i in 4:
		if KIN[i].has(who):
			r = i
	var m := WLook.other("folk", {pic = load("res://world/data/crowd/%s.webp" % who), relief = load("res://world/data/crowd/%s_n.webp" % who), light_map = load("res://world/data/light.png"), bones = ImageTexture.create_from_image(pic), rows = float(ROWS), last = float(BOW), race = r, grey = GREY.get(who, 0.0), lid = _lid(who)})
	var l := Vector2(a.thighL.distance_to(a.shinL), a.shinL.distance_to(a.footL))
	_kind[who] = {race = r, mat = m, size = SIZE.get(who, 1.0), walk = WRig.stride(l.x, l.y, 0.0), run = WRig.stride(l.x, l.y, 1.0), tall = a.head.y + .075, mesh = range(3).map(func(i): return WMesh.make("crowd", "%s_%d" % [who, i], {folk = m}))}
	return _kind[who]

## Қабақтың түсі: ұйықтағанда көз алмасы осы түске боялады. Беттің көзге ең жақын терісінен алынады
static func _lid(who: String) -> Vector3:
	var m: Mesh = WMesh.make("crowd", who + "_0", {})
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var eye := Vector3.ZERO
	var n := 0
	for i in v.size():
		if int(c[i].r * 8.0 + .5) == 5 and v[i].x > 0.0:
			eye += v[i]
			n += 1
	if n == 0:
		return Vector3(.35, .22, .16)
	eye = eye / n + Vector3(0, .016, -.012)
	var best := -1
	var bd := 1e9
	for i in v.size():
		if int(c[i].r * 8.0 + .5) == 3 and v[i].distance_squared_to(eye) < bd:
			bd = v[i].distance_squared_to(eye)
			best = i
	var im: Image = (load("res://world/data/crowd/%s.webp" % who) as Texture2D).get_image()
	if im.is_compressed():
		im.decompress()
	var q := im.get_pixel(clampi(int(u[best].x * im.get_width()), 0, im.get_width() - 1), clampi(int(u[best].y * im.get_height()), 0, im.get_height() - 1)).srgb_to_linear()
	return Vector3(q.r, q.g, q.b)

## Бір қалыпты суреттің бір қатарына жазады. Бұрышы: Vector3 (сүйектің өз бұрылысы) не [бағыт, үсті] (кеудеге қарағандағы бағыт)
static func _row(out: PackedFloat32Array, bones: Array, a: Dictionary, b: Dictionary, o: Dictionary, arc := -1e6, root: Variant = null) -> void:
	var g := {}
	var base: Transform3D = root if root != null else Transform3D(Basis(), Vector3(0, maxf(WRig.pin(o, a, b), arc), 0))
	for k in bones:
		var up: Transform3D = g[k.p] if k.p != null else base
		var at: Vector3 = up * (a[k.n] - (a[k.p] if k.p != null else Vector3.ZERO))
		var q: Variant = o.get(k.n, Vector3.ZERO)
		var t := Transform3D(up.basis * Basis.from_euler(q), at) if q is Vector3 else Transform3D(g.chest.basis * WRig._frame(q[0], q[1]) * WRig._frame(b[k.n] - a[k.n], Vector3.UP).inverse(), at)
		g[k.n] = t
		var e: Vector3 = t * -a[k.n]
		for i in 3:
			out.append_array([t.basis.x[i], t.basis.y[i], t.basis.z[i], e[i]])

## Тұрғандағы қалыптар. u: айналымның қай жері (0..1)
static func _still(k: int, u: float) -> Dictionary:
	var s := sin(TAU * u)
	var c := cos(TAU * u)
	var o := {hips = Vector3(-.01, .04, .035), spine = Vector3(-.03 + s * .008, 0, -.025), chest = Vector3(-.02 + s * .014, -.03, -.02), neck = Vector3(.04, 0, .01), head = Vector3(.02, s * .22, 0),
		thighL = Vector3(.02, 0, -.02), shinL = Vector3(-.03, 0, 0), footL = Vector3(.02, 0, 0), thighR = Vector3(.17, -.10, -.06), shinR = Vector3(-.30, 0, 0), footR = Vector3(.13, 0, 0),
		armL = Vector3(.04, 0, -.20 + s * .008), foreL = Vector3(.20, 0, 0), armR = Vector3(-.02, 0, .20 - s * .008), foreR = Vector3(.26, 0, 0)}
	if k == TALK:
		o.head = Vector3(.02 + sin(TAU * u * 3.0) * .05, s * .07, c * .03)
		o.armR = Vector3(.42 + s * .10, .0, .16 - c * .05)
		o.foreR = Vector3(1.15 + sin(TAU * u * 2.0 + 1.0) * .30, .0, -.25 + s * .12)
		o.handR = Vector3(.15 + sin(TAU * u * 2.0) * .25, 0, 0)
		o.foreL = Vector3(.55 + c * .12, 0, 0)
		o.chest.y += s * .05
	elif k == FOLD:
		o.armL = [Vector3(.24, -1, -.66 - s * .01), Vector3(0, 0, -1)]
		o.foreL = [Vector3(-.90, .16, -.46), Vector3(0, 1, 0)]
		o.armR = [Vector3(-.24, -1, -.56 - s * .01), Vector3(0, 0, -1)]
		o.foreR = [Vector3(.92, .06, -.40), Vector3(0, 1, 0)]
	elif k >= LIE:                             # арқасымен жатыр
		o = {spine = Vector3(.04, 0, 0), chest = Vector3(.05, 0, 0), neck = Vector3(-.10, .06, 0), head = Vector3(-.10, .34 if k == LIE else -.52, .06), thighL = Vector3(.05, 0, -.03), shinL = Vector3(-.06, 0, 0), footL = Vector3(-.35, .1, 0), thighR = Vector3(.03, 0, .04), shinR = Vector3(-.03, 0, 0), footR = Vector3(-.38, -.15, 0),
			armL = [Vector3(.26, -1, -.10), Vector3(0, 0, -1)], foreL = [Vector3(-.74, .46, -.52), Vector3(0, 1, 0)], armR = [Vector3(-.26, -1, -.10), Vector3(0, 0, -1)], foreR = [Vector3(.78, .30, -.56), Vector3(0, 1, 0)]}
		if k > LIE:
			o.armR = Vector3(.05, 0, .10)
			o.foreR = Vector3(.10, 0, 0)
	elif k == BOW:
		o.merge({hips = Vector3(-.22, 0, 0), spine = Vector3(-.34, 0, 0), chest = Vector3(-.26, 0, 0), neck = Vector3(-.16, 0, 0), head = Vector3(-.22, 0, 0), thighL = Vector3(.22, 0, 0), thighR = Vector3(.24, 0, 0), shinL = Vector3(-.06, 0, 0), shinR = Vector3(-.08, 0, 0), footL = Vector3(.06, 0, 0), footR = Vector3(.06, 0, 0),
			armL = Vector3(.72, 0, -.16), foreL = Vector3(.12, 0, 0), armR = Vector3(.62, 0, .10), foreR = Vector3(1.85, 0, .75)}, true)
	elif k == BOW + 1:
		o.merge({hips = Vector3(-.10, 0, 0), spine = Vector3(-.20, 0, 0), chest = Vector3(-.24, 0, 0), neck = Vector3(-.26, 0, 0), head = Vector3(-.34, 0, 0), thighL = Vector3(1.50, 0, .04), shinL = Vector3(-1.44, 0, 0), footL = Vector3(.04, 0, 0), thighR = Vector3(.02, 0, -.04), shinR = Vector3(-1.52, 0, 0), footR = Vector3(-.45, 0, 0),
			armL = Vector3(.86, 0, -.12), foreL = Vector3(.62, 0, -.30), armR = Vector3(.55, 0, .14), foreR = Vector3(.30, 0, 0)}, true)
	return o

var g: WGround
var sites := []
var beds := []                          # қайықтардағы ұйықтап жатқандар: {at, r, b: [x, y, z, қайықтың бұрышы]...}
var now := ""
var men := []
var sets := {}
var most := 130
var spots := []
var shut := Vector3.ZERO               # сюжет жүріп жатқан жер (x, z, радиусы): халық оны айналып өтеді
var lord := Vector3(1e6, 0, 0)          # төбеден өтіп бара жатқан айдаһар: халық тоқтап, бас иеді

func setup(ground: WGround, places: WPlaces) -> void:
	g = ground
	for id in places.idx.sites:
		var s: Dictionary = places.idx.sites[id]
		if s.has("beds"):
			beds.append({at = Vector2(s.c[0], s.c[1]), r = float(s.r) + 40.0, b = PackedFloat32Array(s.beds)})
		if s.has("walk") and s.walk.size():
			sites.append({id = id, land = s.land, at = Vector2(s.c[0], s.c[1]), r = float(s.r), walk = s.walk})

## Бір дененің үш тобы (жақын, орта, алыс): бірінші керек болғанда жасалады
func _trio(who: String) -> Array:
	if not sets.has(who):
		sets[who] = []
		for i in 3:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = kind(who).mesh[i]
			mm.instance_count = most
			mm.visible_instance_count = 0
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.custom_aabb = AABB(Vector3(-20000, -100, -10000), Vector3(40000, 2000, 20000))
			add_child(mi)
			sets[who].append(mm)
	return sets[who]

func follow(p: Vector3, dt: float, night: float) -> void:
	var best := {}
	var bd := 330.0
	for s in sites:
		var d: float = Vector2(p.x, p.z).distance_to(s.at) - s.r
		if d < bd:
			bd = d
			best = s
	var id: String = best.id if best else ""
	if id != now:
		now = id
		men.clear()
		if best:
			_fill(best)
	var b := {}
	if men.size():
		dt = minf(dt, .1)
		var show := int(men.size() * lerpf(1.0, .25, night))         # түнде көше босайды
		for i in show:
			var q: Dictionary = men[i]
			var w: PackedVector2Array = q.path
			var v: float = q.v
			var bow: float = q.get("bow", 0.0)
			var awe: bool = q.has("x") and Vector2(lord.x - float(q.x), lord.z - float(q.z)).length() < 105.0 + 40.0 * float(q.hue)
			bow = move_toward(bow, 1.0 if awe else 0.0, dt * (1.1 + q.hue) * (1.0 if awe else .35))
			q.bow = bow
			if bow > 0.0:
				v = 0.0
			if q.has("mate"):                    # әңгімелесіп тұрған екеу бірге жүреді
				q.path = q.mate.path
				q.cut = q.mate.cut
				q.len = q.mate.len
				q.t = q.mate.t + (1.25 if q.mate.t < q.mate.len - 1.3 else -1.25)
				q.side = q.mate.side
			if v > 0.0:
				q.t += q.dir * v * dt
				if q.t < 0.0 or q.t > q.len:
					q.dir = -q.dir
					q.t = clampf(q.t, 0.0, q.len)
			var s: float = q.t
			var k := 0
			while k < w.size() - 2 and s > q.cut[k + 1]:
				k += 1
			var a := w[k]
			var c := w[k + 1]
			var d := (c - a).normalized()
			var at: Vector2 = a + d * (s - float(q.cut[k])) + Vector2(-d.y, d.x) * float(q.side)
			var y := g.height(at.x, at.y)
			if y < .2:
				continue
			d *= q.dir
			if shut.z > 0.0:
				var e := Vector2(shut.x, shut.y) - at
				if e.length() < shut.z - 3.0:
					continue
				if e.length() < shut.z and v > 0.0 and d.dot(e) > 0.0:
					q.dir = -q.dir
			var to := atan2(-d.x, -d.y) if v > 0.0 else float(q.face)
			q.x = at.x
			q.z = at.y
			if q.has("pal") and q.pal.has("x"):
				to = atan2(at.x - float(q.pal.x), at.y - float(q.pal.z))
			if bow > 0.0:
				to = atan2(-(lord.x - at.x), -(lord.z - at.y)) if awe else float(q.yaw)
			q.yaw = lerp_angle(q.yaw, to, 1.0 - exp(-dt * 5.0))
			var f: Dictionary = kind(q.kind)
			var size: float = f.size * q.k
			if bow <= 0.0:
				q.ph = fposmod(q.ph + dt * (v / (float(f.run if q.act == RUN else f.walk) * size) if v > 0.0 else .17 + .06 * float(q.hue)), 1.0)
			var l := Vector3(at.x, y, at.y).distance_to(p)
			if q.near:
				_near(q, Vector2(p.x, p.z), Vector2(at.x - p.x, at.y - p.z).length())
			if l > 420.0:
				continue
			var j := 0 if l < NEAR else 1 if l < FAR else 2
			if j == 0:                           # көпір, айлақ, баспалдақ: жақындағы адам тақтайдың үстімен жүреді
				var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, y + 1.0, at.y), Vector3(at.x, y, at.y), 1))
				q.up = lerpf(q.up, hit.position.y - y if hit else 0.0, 1.0 - exp(-dt * 9.0))
				y += q.up
			if not b.has(q.kind):
				b[q.kind] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
			var co := cos(q.yaw) * size
			var si := sin(q.yaw) * size
			b[q.kind][j].append_array([co, 0, si, at.x, 0, size, 0, y, -si, 0, co, at.y, q.hue, q.ph, float(q.act), -smoothstep(0.0, 1.0, bow)])
	for s in beds:
		if Vector2(p.x, p.z).distance_to(s.at) < s.r + 110.0:
			_asleep(s.b, p, b)
	for who in b:
		_trio(who)
	for who in sets:
		for j in 3:
			var mm: MultiMesh = sets[who][j]
			var x: PackedFloat32Array = b[who][j] if b.has(who) else PackedFloat32Array()
			mm.visible_instance_count = x.size() / 16
			if x.size():
				x.resize(most * 16)
				mm.buffer = x

## Қайықта ұйықтап жатқандар: көзі жұмулы, көрпенің астында
func _asleep(L: PackedFloat32Array, p: Vector3, b: Dictionary) -> void:
	for i in range(0, L.size(), 4):
		var at := Vector3(L[i], L[i + 1], L[i + 2])
		var l := at.distance_to(p)
		if l > 110.0:
			continue
		var h := fposmod(sin(at.x * 12.9898 + at.z * 78.233) * 43758.5453, 1.0)
		var who: String = SLEEPY[int(h * 997.0) % SLEEPY.size()]
		var f: Dictionary = kind(who)
		var size: float = f.size
		var a := deg_to_rad(L[i + 3]) + PI
		var co := cos(a) * size
		var si := sin(a) * size
		if not b.has(who):
			b[who] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
		b[who][0 if l < 14.0 else 1 if l < 40.0 else 2].append_array([co, 0, si, at.x - si * f.tall, 0, size, 0, at.y, -si, 0, co, at.z - co * f.tall, h, 0.0, float(LIE + int(h * 61.0) % 2), 0.0])

func _fill(s: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(s.id)
	spots.clear()
	for w in s.walk:
		var p := PackedVector2Array()
		var cut := PackedFloat32Array([0.0])
		for i in range(0, w.size(), 2):
			p.append(Vector2(w[i], w[i + 1]))
			if p.size() > 1:
				cut.append(cut[-1] + p[-1].distance_to(p[-2]))
		if cut[-1] < 12.0:
			continue
		var k := 0
		for t in range(0, int(cut[-1]), 5):
			while k < p.size() - 2 and t > cut[k + 1]:
				k += 1
			spots.append([p[k].lerp(p[k + 1], (t - cut[k]) / maxf(cut[k + 1] - cut[k], .01)), p, cut, float(t)])
	if spots.is_empty():
		return
	var race: int = RACE.get(s.land, 0)
	var bag := []
	for k in KIN[race]:
		for i in KIN[race][k]:
			bag.append(k)
	var many := mini(most, int(spots.size() / 2.2) + 5)
	while men.size() < many:
		var m := {kind = bag[r.randi() % bag.size()], v = 0.0 if r.randf() < .20 else r.randf_range(.8, 1.35), act = WALK, yaw = 0.0, face = r.randf() * TAU, ph = r.randf(), hue = r.randf(), k = r.randf_range(.95, 1.05), side = r.randf_range(-2.3, 2.3), dir = 1.0 if r.randf() < .5 else -1.0, near = men.size() < 70, up = 0.0}
		_put(m, spots[r.randi() % spots.size()])
		men.append(m)
		if m.v > 0.0:
			if m.kind == "k0" and r.randf() < .6:          # балалар жүгіріп ойнайды
				m.v = r.randf_range(2.8, 3.6)
				m.act = RUN
			continue
		m.act = [IDLE, FOLD][r.randi() % 2]
		if r.randf() < .75 and men.size() < many:              # екеуі әңгімелесіп тұр
			var n := m.duplicate()
			n.merge({kind = bag[r.randi() % bag.size()], hue = r.randf(), ph = r.randf(), k = r.randf_range(.95, 1.05), near = false, mate = m, pal = m, act = TALK if m.act != TALK else IDLE}, true)
			m.pal = n
			men.append(n)

func _put(m: Dictionary, s: Array) -> void:
	m.path = s[1]
	m.cut = s[2]
	m.len = s[2][-1]
	m.t = s[3]

## Үлкен қалада халықтың бір бөлігі ойыншының маңында жүреді: алыс қалғанын жақын көшеге ауыстырамыз
func _near(m: Dictionary, p: Vector2, far: float) -> void:
	if far < 130.0 or spots.size() < 60:
		return
	for i in 10:
		var s: Array = spots[randi() % spots.size()]
		var d: float = p.distance_to(s[0])
		if d < 125.0 and d > 62.0:
			_put(m, s)
			return
