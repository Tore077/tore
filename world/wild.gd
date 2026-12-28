class_name WWild extends Node3D
## Жер аңдары мен құбыжықтар: әр құрлықта қай аң қайда жүретіні. Ойыншы жақындағанда пайда болады.
#               құрлық -> {аты: [неше үйір, ең азы, ең көбі]}
const LANDS := {
	tylsym = {sheep = [7, 7, 14], deer = [16, 3, 7], stag = [6, 1, 1], fox = [12, 1, 2], wolf = [5, 3, 5]},
	pyraq = {deer = [14, 3, 8], fox = [9, 1, 2]},
	griffin = {deer = [10, 2, 5], wolf = [4, 3, 5]},
	ajdar = {basilisk = [9, 1, 2], wolf = [6, 3, 6]},
	wyvern = {manticore = [8, 1, 2], basilisk = [5, 1, 1], fox = [6, 1, 2]},
	qus = {owlbear = [11, 1, 2], deer = [14, 3, 6], stag = [7, 1, 1], fox = [8, 1, 2]},
	taj = {sheep = [22, 7, 15], deer = [16, 3, 7], fox = [12, 1, 2], wolf = [6, 3, 5], stag = [5, 1, 1]},
	sybyr = {owlbear = [13, 1, 2], deer = [22, 3, 6], stag = [12, 1, 2], fox = [14, 1, 2], wolf = [6, 3, 5]},
	terentau = {wolf = [10, 3, 6], stag = [8, 1, 2], basilisk = [6, 1, 1], owlbear = [3, 1, 1]},
	alyp = {sheep = [16, 7, 14], deer = [12, 3, 6], fox = [8, 1, 2], owlbear = [4, 1, 1]},
	dala = {deer = [20, 4, 9], wolf = [9, 3, 6], manticore = [7, 1, 2], fox = [9, 1, 2]},
	shol = {basilisk = [9, 1, 2], manticore = [9, 1, 2], fox = [9, 1, 2]},
	muztan = {wolf = [16, 3, 7], fox = [9, 1, 2]},
	kuldi = {basilisk = [9, 1, 2], manticore = [6, 1, 2]},
	tuman = {wolf = [7, 3, 5], owlbear = [5, 1, 1], stag = [6, 1, 1]},
	shamshyraq = {sheep = [14, 6, 12], fox = [7, 1, 2]},
	aral = {sheep = [5, 5, 9], fox = [5, 1, 1]},
}
const HYDRA := {tylsym = 3, pyraq = 2, taj = 2, alyp = 2, tuman = 5, qus = 2}          # су жағасында ғана
const SIZE := {sheep = [.92, 1.08], deer = [.92, 1.05], stag = [1.08, 1.25], fox = [.95, 1.1], wolf = [.95, 1.2], owlbear = [1.0, 1.25], basilisk = [.9, 1.35], hydra = [.95, 1.3], manticore = [1.05, 1.3]}
const ROOM := {sheep = 16.0, deer = 26.0, stag = 34.0, fox = 26.0, wolf = 34.0, owlbear = 34.0, basilisk = 26.0, hydra = 28.0, manticore = 34.0}
# бірінші рет жақыннан көргенде шығатын сөз
const TELL := {
	owlbear = "Үкіаю. Басы үкі, денесі аю. Күшігін ешкімге көрсетпейді.",
	manticore = "Мантикора. Беті адамдікі, бірақ сөйлемейді. Құйрығынан сақтан.",
	hydra = "Гидра. Бес басы бар, бесеуі бір-бірімен дауласып жүреді.",
	basilisk = "Василиск. Сегіз аяғы бар. Көзіне ұзақ қарама.",
}
signal met(text: String)
var g: WGround
var herds := []                          # {k, at, n, seed, live: []}
var top := 26                            # бір мезгілде ең көбі
var tame := false                        # сюжет жүріп жатса, қорқыныштылары шықпайды
var lake := Callable()
var lord := Callable()                    # қасиетті айдаһар қасында ма
var _full := {}                          # үй мен тас тұрған жер, 4 метрлік торкөз
var _near := []
var _n := 0
var _told := {}

func setup(ground: WGround, d: Dictionary, places: WPlaces, lake_: Callable) -> void:
	g = ground
	lake = lake_
	var info := WMesh.info("props")
	for s in places.sets:
		var b: PackedFloat32Array = s[1]
		for o in range(0, b.size(), 16):
			var r := minf(float(info[s[0]].r) * Vector3(b[o], b[o + 4], b[o + 8]).length(), 30.0)
			var a := int(ceilf(r / 4.0))
			var c := Vector2i(floori(b[o + 3] / 4.0), floori(b[o + 11] / 4.0))
			for x in range(-a, a + 1):
				for z in range(-a, a + 1):
					_full[c + Vector2i(x, z)] = true
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var need := {}                        # құрлық нөмірі -> [аты, ...]
	var shore := {}
	for i in d.rid.size():
		var L := []
		for k in LANDS.get(d.rid[i], {}):
			for j in LANDS[d.rid[i]][k][0]:
				L.append(k)
		for j in range(L.size() - 1, 0, -1):          # бәрін өз тұқымымен араластырамыз: әр іске қосқанда бірдей
			var q := r.randi_range(0, j)
			var t: String = L[j]
			L[j] = L[q]
			L[q] = t
		need[i + 1] = L
		shore[i + 1] = HYDRA.get(d.rid[i], 0)
	var spots := []
	for p in d.places:
		spots.append([Vector2(p.at[0] * 10.0 - 16500.0, p.at[1] * 10.0 - 8000.0), p])
		if p.t == "village" or p.id == "ordatas":          # ауылдың жанында қой жүреді
			for q in 40:
				var a := r.randf() * TAU
				var e := r.randf_range(55, 150)
				var v: Vector2 = spots[-1][0] + Vector2(cos(a), sin(a)) * e
				if _flat(v.x, v.y, 14.0):
					_herd("sheep", v, r.randi_range(8, 13), r)
					break
	for i in 60000:
		var x := r.randf_range(-16400, 16400)
		var z := r.randf_range(-7900, 7900)
		var l := g.land(x, z)
		if l == 0 or not need.has(l):
			continue
		var L: Array = need[l]
		var wet: bool = shore[l] > 0
		if L.is_empty() and not wet:
			continue
		var v := Vector2(x, z)
		var k: String = L[-1] if not L.is_empty() else "hydra"
		if wet and _shore(x, z):
			k = "hydra"
		elif L.is_empty() or not _flat(x, z, 10.0):
			continue
		var wild_: bool = WCritter.KIND[k].bold > 0.0
		var ok := true
		for s in spots:
			if v.distance_to(s[0]) < (420.0 if wild_ else 90.0):
				ok = false
				break
		if ok:
			for h in herds:
				if Vector2(h.at.x, h.at.z).distance_to(v) < (260.0 if wild_ and WCritter.KIND[h.k].bold > 0.0 else 130.0):
					ok = false
					break
		if not ok:
			continue
		if k == "hydra":
			shore[l] -= 1
			_herd(k, v, 1, r)
		else:
			L.pop_back()
			var c: Array = LANDS[d.rid[l - 1]][k]
			_herd(k, v, r.randi_range(c[1], c[2]), r)

func _herd(k: String, v: Vector2, n: int, r: RandomNumberGenerator) -> void:
	herds.append({k = k, at = Vector3(v.x, g.height(v.x, v.y), v.y), n = n, seed = r.randi(), live = []})

func _free(x: float, z: float) -> bool:
	return not _full.has(Vector2i(floori(x / 4.0), floori(z / 4.0)))

func _flat(x: float, z: float, d: float) -> bool:
	var h := g.height(x, z)
	if h < 1.4 or g.normal(x, z, 8.0).y < .90 or h < float(lake.call(Vector3(x, h, z))) + 1.0:
		return false
	for q in [Vector2(d, 0), Vector2(-d, 0), Vector2(0, d), Vector2(0, -d), Vector2.ZERO]:
		if not _free(x + q.x, z + q.y) or g.height(x + q.x, z + q.y) < 1.0:
			return false
	return true

func _shore(x: float, z: float) -> bool:
	var h := g.height(x, z)
	if h < .4 or g.normal(x, z, 8.0).y < .93 or not _free(x, z):
		return false
	for i in 8:
		var a := i * TAU / 8.0
		var p := Vector3(x + cos(a) * 30.0, h, z + sin(a) * 30.0)
		var q := g.height(p.x, p.z)
		if q < -.8 and h < 4.0 or float(lake.call(p)) > q + .8:
			return h > float(lake.call(Vector3(x, h, z)))
	return false

## me: ойыншы қайда; high: айдаһармен ұшып жүр ме
func follow(p: Vector3, dt: float, foe: Vector3, high: bool) -> void:
	if _n % 12 == 0:
		_near.clear()
		for h in herds:
			var k: Dictionary = WCritter.KIND[h.k]
			var l := Vector2(h.at.x - p.x, h.at.z - p.z).length()
			if l < float(k.far) + 60.0 and not (tame and k.bold > 0.0):
				_near.append([l, h])
			elif not h.live.is_empty():
				_drop(h)
		_near.sort_custom(func(a, b): return a[0] < b[0])
	_n += 1
	var left := top
	var made := false
	for i in _near.size():
		var h: Dictionary = _near[i][1]
		if left <= 0:
			_drop(h)
			continue
		var n := mini(h.n, left)
		if h.live.size() < n and not made:            # бір кадрда бір ғана жаңасы жасалады
			made = true
			h.live.append(_make(h))
		left -= h.live.size()
		for j in h.live.size():
			var c: WCritter = h.live[j]
			if (_n + j) % 20 == 0 and lord.is_valid():
				var a: Variant = lord.call(c.position)
				c.awe = a if a != null else Vector3(1e6, 0, 0)
			c.see(foe, high)
			var l := c.position.distance_to(p)
			var skip := 1 if l < 70.0 else 2 if l < 160.0 else 4
			c.set_meta("dt", float(c.get_meta("dt", 0.0)) + dt)
			if (_n + j) % skip == 0:
				c.tick(minf(c.get_meta("dt"), .12), l < float(c.k.far))
				c.set_meta("dt", 0.0)
			if TELL.has(h.k) and not _told.has(h.k) and l < 45.0 and c.gaze > .5:
				_told[h.k] = true
				met.emit(TELL[h.k])

func _drop(h: Dictionary) -> void:
	for c in h.live:
		c.queue_free()
	h.live.clear()

func _make(h: Dictionary) -> WCritter:
	var r := RandomNumberGenerator.new()
	r.seed = h.seed + h.live.size() * 7919
	var c := WCritter.new()
	c.herd = h.at
	c.water_of = _stop
	var rad: float = ROOM[h.k]
	c.rad = rad
	add_child(c)
	var kind: String = h.k
	if kind == "deer" and h.live.is_empty() and h.n > 3:           # үлкен үйірді марал бастайды
		kind = "stag"
	c.setup(g, kind, "", r.randf_range(SIZE[kind][0], SIZE[kind][1]) * (.62 if kind == "sheep" and r.randf() < .2 else 1.0))
	c.home = h.at
	for i in 12:
		var a := r.randf() * TAU
		var q: Vector3 = h.at + Vector3(cos(a), 0, sin(a)) * rad * sqrt(r.randf()) * (.7 if h.n > 1 else .3)
		if c._dry(q):
			c.home = q if h.n > 1 else h.at
			c.position = q
			break
	if c.position == Vector3.ZERO:
		c.position = h.at
	c.position.y = g.height(c.position.x, c.position.z)
	c.rotation.y = r.randf() * TAU
	return c

## Аңға жабық жер: көлдің түбі не үйдің іші. Жабық болса, өте биік деңгей қайтарады
func _stop(p: Vector3) -> float:
	return float(lake.call(Vector3(p.x, g.height(p.x, p.z), p.z))) if _free(p.x, p.z) else 1e5
