class_name WMist extends RefCounted
## 1-тараудың үшінші бөлігі, Тұман мен Қайсар (docs/tuman.md): ұйқыдағы қайықтар, Жоқ қала, ояну. Мәтіні scripts/story3.gd ішінде.
## Жалпы құралдарды (кадр, диалог, өлшеуіш) world/tale.gd береді. Батпақ пен тақтай жолды tools/world/places.py ішіндегі uiqy() салады.
const THICK := .046                 # екі шамның арасындағы тұман: жиырма қадамнан әрі көрінбейді
const THIN := .013                  # жанған шамның қасында
const GLOW := 12.0                  # шамның жарығы жететін жер, метр
const DROWSY := 33.0                # қараңғыда ұйықтап кететін уақыт, секунд
const SIDE := .64                   # тақтайдың ортасынан осыдан алыс кетпейді, метр
const WARM := Color(1.0, .60, .28)
var t                               # WTale
var way := PackedVector3Array()     # тақтай жол, әр метрде бір нүкте
var L := 0.0                        # жолдың ұзындығы
var site := {}                      # places.json ішіндегі uiqy
var lamps := []                     # {n, f жалыны, l жарығы, m жолдың нешінші метрінде, on, k}
var crew: Array[WEren] = []         # осы бөліктің адамдары
var air := -1.0                     # тұман қандай қою: -1 болса шамға қарай өзі есептейді
var sleepy := 0.0                   # ұйқы: 0..1
var asleep := 0                     # неше серігі ұйықтап қалды
var song := 0.0                     # балапан ән айтуына қалған уақыт
var shade: WEren                    # Албасты
var shade_v := Vector3.ZERO
var _amb := 3.0
var _hum := 0.0
var _bat := 0.0

func _init(tale) -> void:
	t = tale

func clear() -> void:
	lamps.clear()
	crew.clear()
	air = -1.0
	sleepy = 0.0
	asleep = 0
	song = 0.0
	shade = null
	twins.clear()
	boats.clear()
	stops.clear()
	kids.clear()
	boy = null
	net = null
	spark = null
	pipe = null
	t.bot.erase("gaze")
	t.ui.lids = 0.0
	t.hero.rig.nap = 0.0
	t.w.sound.mood = .055
	t.g.deck = Vector4.ZERO
	t.w.indoors(false)
	t.g.visible = true
	mirror = null
	t.w.day.murk = 0.0
	t.w.day.dream = 0.0
	t.w.day.murk_col = Color(.42, .50, .50)
	t.w.day.murk_sun = 0.0
	t.w.cam.far = FAR

const FAR := 42000.0

func tick(dt: float) -> void:
	for m in crew:
		if m.has_meta("still"):          # жатқан адам: жүрмейді, тек демін алады
			m._t += dt
			if m.extra.is_valid():
				m.extra.call(dt)
			m.finish(dt, 8.0)
			continue
		var mv := Vector3.ZERO
		if m.has_meta("goal"):
			var d := WTale.flat(m.get_meta("goal") - m.global_position)
			mv = d.normalized() * minf(m.get_meta("pace", .9), d.length() * 1.8) if d.length() > .3 else Vector3.ZERO
		m.foot(dt, mv, m.has_meta("fast"), false)
	for q in lamps:
		q.k = move_toward(q.k, 1.0 if q.on else 0.0, dt * 1.6)
		q.f.visible = q.k > .01
		var fl: float = 1.0 + sin(t.time * 11.0 + q.m) * .05 + sin(t.time * 23.0 + q.m * 3.0) * .04
		q.l.light_energy = 3.4 * q.k * fl
		q.f.scale = Vector3.ONE * maxf(q.k, .02) * lerpf(1.0, fl, .7)
	if t.scene == "dream" and mirror:
		_mirror(dt)
	if t.scene in ["fog", "wake"]:
		var want := air if air >= 0.0 else lerpf(THICK, THIN, lit(t.hero.global_position))
		t.w.day.murk = lerpf(t.w.day.murk, want, 1.0 - exp(-dt * 1.4))

# ---------------------------------------------------------------- жол
func _load() -> void:
	if way.is_empty():
		site = t.w.places.idx.sites.uiqy
		for i in range(0, site.way.size(), 3):
			way.append(Vector3(site.way[i], site.way[i + 1], site.way[i + 2]))
		L = way.size() - 1

func along(m: float) -> Vector3:
	var i := clampi(int(m), 0, way.size() - 2)
	return WTale.flat(way[i + 1] - way[i]).normalized()

## Жолдың m-ші метріндегі нүкте. side: оң жаққа қарай ауытқу
func at(m: float, side := 0.0) -> Vector3:
	var i := clampi(int(m), 0, way.size() - 2)
	return way[i] + (way[i + 1] - way[i]) * (m - i) + along(m).cross(Vector3.UP) * side

func metre(p: Vector3) -> float:
	var j := 0
	var b := 1e12
	for i in way.size():
		var d := Vector2(way[i].x - p.x, way[i].z - p.z).length_squared()
		if d < b:
			b = d
			j = i
	return j + WTale.flat(p - way[j]).dot(along(minf(j, L - 1)))

## Ойыншы тақтайдан батпаққа түсіп кетпейді. Жолдың соңында кең алаң бар
func _rail(lo: float, hi: float) -> float:
	var h: WEren = t.hero
	var m := metre(h.global_position)
	var k := clampf(m, lo, minf(hi, L + 4.2))
	var q := at(k)
	var rt := along(k).cross(Vector3.UP)
	var wide := 1.95 if k > L + .3 else SIDE
	var s := clampf((h.global_position - at(m)).dot(rt), -wide, wide)
	q += rt * s
	h.global_position = Vector3(q.x, maxf(h.global_position.y, q.y), q.z)
	t.g.deck = Vector4(q.x, q.y, q.z, 6.0)          # тақтайлардың арасындағы саңылауға түспейді
	return k

## Осы жерге жанған шамның жарығы қаншалық түседі: 0..1
func lit(p: Vector3) -> float:
	var k := 0.0
	for q in lamps:
		k = maxf(k, q.k * smoothstep(GLOW + 3.0, GLOW - 5.0, WTale.flat(q.n.global_position - p).length()))
	return k

func _lamps(on_ := false) -> void:
	for i in range(0, site.sham.size(), 5):
		var n := Node3D.new()
		t.add_child(n)
		t.things.append(n)
		n.global_position = Vector3(site.sham[i], site.sham[i + 1], site.sham[i + 2])
		n.rotation.y = deg_to_rad(site.sham[i + 3])
		var f := Node3D.new()
		n.add_child(f)
		f.position.y = -.327
		t.thing(f, "jalyn", Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 1.35)
		t.halo(f, Vector3(0, .07, 0), .55)
		aura(f, Vector3(0, .07, 0), 3.2, Color(.42, .20, .07))
		lamps.append({n = n, f = f, l = t.light(n, WARM, 0.0, 16.0, Vector3(0, -.25, 0)), m = float(site.sham[i + 4]), on = on_, k = 1.0 if on_ else 0.0})

## Тұманға сіңген кең шұғыла
func aura(p: Node3D, pos: Vector3, r: float, c: Color) -> MeshInstance3D:
	var h: MeshInstance3D = t.halo(p, pos, r)
	var m: StandardMaterial3D = h.material_override.duplicate()
	m.albedo_color = c
	h.material_override = m
	return h

# ---------------------------------------------------------------- адамдар
func person(who: String, p: Vector3, face: Vector3, big := 1.0) -> WEren:
	var m := WEren.new()
	t.add_child(m)
	t.things.append(m)
	m.setup(t.g, who)
	m.rig.scale = Vector3.ONE * big
	t.deep.stand(m, p, face)
	if who == "albasty":
		m.extra = _clasp.bind(m)
	crew.append(m)
	return m

## Екі қолын алдына айқастырып, сабырлы тұр
func _clasp(_dt: float, m: WEren) -> void:
	m.rig.reach("L", Vector3(.05, 1.06, -.22), -.6)
	m.rig.reach("R", Vector3(-.05, 1.04, -.24), .6)

## Тақтайдың шетінде аяғын салбыратып отыру. k: 0 тұр, 1 отыр, nod: басы қаншалық салбырап кеткен
static func perch(m: WEren, k: float, time: float, nod := 0.0, lean := 0.0) -> void:
	var r := m.rig
	r.sk.position.y = lerpf(r.sk.position.y, .09 - r.rest.hips.y, k)
	var br := sin(time * (1.1 if nod > .5 else 1.6)) * .018
	r.turn("hips", -.05 * k, 0, lean * .3)
	r.turn("spine", (-.16 - .16 * nod) * k + br, 0, lean * .4)
	r.turn("chest", (-.10 - .12 * nod) * k + br, 0, lean * .3)
	r.turn("neck", (.05 - .30 * nod) * k, 0, lean * .3)
	r.turn("head", (-.02 - .42 * nod) * k - br * 2.0, 0, lean * .5)
	for s in ["L", "R"]:
		var e := 1.0 if s == "L" else -1.0
		r.turn("thigh" + s, 1.46 * k, 0, e * .09)
		r.turn("shin" + s, (-1.24 + sin(time * .9 + e) * .05 * (1.0 - nod)) * k)
		r.turn("foot" + s, -.25 * k)
		r.turn("arm" + s, (.42 - .06 * nod) * k, 0, e * -.12)
		r.turn("fore" + s, .82 * k, 0, e * -.42)

func _perch(_dt: float, m: WEren) -> void:
	var k: float = move_toward(m.get_meta("sit", 0.0), 1.0, _dt * 1.6)
	var n: float = move_toward(m.get_meta("nod", 0.0), m.get_meta("nap_to", 0.0), _dt * .55)
	m.set_meta("sit", k)
	m.set_meta("nod", n)
	if m.has_meta("y"):                  # тақтайдың шеті: сәуле едендi таппай қалуы мүмкін
		m.global_position.y = m.get_meta("y")
		m.grounded = true
	m.rig.nap = smoothstep(.15, .7, n)
	perch(m, smoothstep(0.0, 1.0, k), m._t, n, m.get_meta("lean", 0.0) * n)

# ================================================================ 1. Ұйқыдағы қайықтар
func fog() -> void:
	_load()
	t.w.day.hour = 17.75
	t.w.cam.far = 480.0
	var moon: OmniLight3D = t.light(t.hero, Color(.60, .78, .86), 0.0, 7.5, Vector3(0, 2.5, 1.3))      # тұманға сіңген ай жарығы: тақтай мен Ерен қараңғыда да көрінеді
	t.things.append(moon)
	var next := int(t.w.args.get("stage", "0"))          # сынақ: --stage=3, алғашқы үш шам жанып тұр
	air = .011
	t.w.day.murk = air
	_lamps()
	t.add_qyrau(at(4.9, .36), at(9))
	t.deep.add_tuime(at(3.6, -.42), at(9))
	t.add_baby("shoulder")
	t.put_on(at(2.6, .1), at(9))
	t.w.me.jumps = false
	if next == 0:
		await _arrive()
	else:
		_skip(next)
	air = -1.0
	t.free_hands()
	t.w.me.runs = false
	t.w.me.reach = 3.3
	t.aim("lamp" if next == 0 else "lamps" if next < 5 else "last")
	if next == 0:
		t.toast("Қараңғыда ұйқы келеді. Шамды жақсаң, ол басылады", 7.0)
	for q in Story3.BITS:
		var b := _boat_near(q[0])
		t.bit(at(b.m, signf(b.side) * .7), q[1], q[2], q[3])
	while true:
		var dt: float = t.get_process_delta_time()
		var m := _rail(.8, lamps[next].m + 3.2 if next < 5 else 1e9)
		_lead(m, next)
		t.w.day.hour = lerpf(17.75, 18.45, clampf(m / L, 0.0, 1.0))
		moon.light_energy = .85 * smoothstep(17.95, 18.35, t.w.day.hour) * (1.0 - lit(t.hero.global_position) * .8)
		if next < 5:
			t.way = at(minf(m + 4.0, lamps[next].m))
			var here: bool = absf(m - lamps[next].m) < 1.7
			t.hint("E   шамды жағу" if here else "")
			if here and t.used:
				t.used = false
				await _ignite(next)
				next += 1
				t.aim("last" if next == 5 else "lamps")
		else:
			t.way = at(minf(m + 4.0, L + 1.4))
			if m > L + .5:
				break
		_drowse(dt, m, next)
		if sleepy >= 1.0:
			await _doze(next)
		await t.frame
	await _bell()

## Сынақ: алғашқы n шам жанған, серіктері сол жерлерде ұйықтап жатыр
func _skip(n: int) -> void:
	for i in n:
		lamps[i].on = true
		lamps[i].k = 1.0
	if n > 1:
		_seat_by(t.deep.tuime, 1)
		t.deep.tuime.set_meta("nap_to", 1.0)
		asleep += 1
	if n > 3:
		_seat_by(t.qyrau, 3)
		t.qyrau.set_meta("nap_to", 1.0)
		asleep += 1
	if n > 4:
		t.baby_doze = 1.0
		asleep += 1
	var m0: float = lamps[n - 1].m
	t.put_on(at(m0 + 1.0), at(m0 + 8.0))
	if n < 2:
		t.deep.stand(t.deep.tuime, at(m0 + 4.4, -.38), at(m0 + 9.0))
	if n < 4:
		t.deep.stand(t.qyrau, at(m0 + 3.0, .40), at(m0 + 9.0))
	t.w.day.murk = THIN
	t.fade(0.0, .5)

## Кіріспе: қайықтардың үстінен ұшып өтеді, топ тақтай жолдың басында тұр
func _arrive() -> void:
	t.shot(at(66, 13.0) + Vector3(0, 15.0, 0), at(40, -3.0), 56)
	t.fade(0.0, 2.2)
	t.ui.big("Тұман ойпаты", 3.6)
	await t.frame
	t.shot(at(50, 7.0) + Vector3(0, 7.0, 0), at(22), 54, .30)
	await t.wait(5.2)
	air = .026
	await t.fade(1.0, .5)
	t.shot(at(8.4, -.75) + Vector3(0, 1.55, 0), at(3.4, .05) + Vector3(0, 1.30, 0), 44)
	t.w.day.murk = air
	t.fade(0.0, .5)
	await t.wait(.8)
	await t.say(Story3.T.start)
	_look_at_sleeper(0)
	t.sfx("chirp", 1.3, -8)
	await t.say(Story3.T.boats)
	var h: Vector3 = lamps[0].n.global_position
	t.shot(at(7.6, .1) + Vector3(0, 1.75, 0), h + Vector3(0, -.45, 0), 42)
	await t.say(Story3.T.rule)

## Жолдың бойындағы ең жақын қайық: {p, yaw, m, side}
func _boat_near(m: float) -> Dictionary:
	var o := {}
	var b := 1e9
	for i in range(0, site.near.size(), 5):
		var p := Vector3(site.near[i], .15, site.near[i + 1])
		var k := metre(p)
		if absf(k - m) < b:
			b = absf(k - m)
			o = {p = p, yaw = deg_to_rad(site.near[i + 2]), m = k, side = (p - at(k)).dot(along(k).cross(Vector3.UP))}
	return o

## Қайықта ұйықтап жатқан адамның беті: камера аяқ жағынан, сәл бүйірден қарайды
func _look_at_sleeper(i: int) -> void:
	var b := _boat_near(site.near[i * 5 + 4])
	var ba := Basis(Vector3.UP, b.yaw)
	var head: Vector3 = b.p + ba * Vector3(0, .12, -1.40)
	t.shot(head + ba * Vector3(.95, 1.25, 1.75), head + ba * Vector3(0, .05, .35), 40)

## Серіктері сәл алда жүреді: артта жүрсе, камераны жауып қалады. Сөнген шамнан әрі өтпейді
func _lead(m: float, next: int) -> void:
	var stop: float = lamps[next].m + 1.5 if next < 5 else L
	if t.qyrau and not t.qyrau.has_meta("nap_to"):
		_pace(t.qyrau, minf(m + 2.7, stop), .40)
		t.q_look = t.hero.global_position
	var d: WEren = t.deep.tuime
	if d and not d.has_meta("nap_to"):
		_pace(d, minf(m + 4.2, stop + 1.0), -.38)

## Тақтайдың бойымен жүреді: бұрылыста батпақты кесіп өтпейді
func _pace(p: WEren, m: float, side: float) -> void:
	var c := metre(p.global_position)
	p.set_meta("goal", at(clampf(m, c - 1.6, c + 1.6), side))
	p.set_meta("pace", 1.5)

func _ignite(i: int) -> void:
	var q: Dictionary = lamps[i]
	t.control = false
	t.hint("")
	t.touch = q.n.global_position + Vector3(0, -.35, 0)
	var d: Vector3 = q.n.global_position - t.hero.global_position
	for k in 14:
		t.hero.yaw = lerp_angle(t.hero.yaw, atan2(-d.x, -d.z), .25)
		await t.frame
	await t.wait(.25)
	t.sfx("fire", 1.35, -7)
	q.on = true
	t.mark("шам %d" % (i + 1))
	await t.wait(.9)
	t.touch = null
	if i == 1:
		await _nod(t.deep.tuime, i, Story3.T.sleep1, 2, "snore")
	elif i == 3:
		await _nod(t.qyrau, i, Story3.T.sleep2, 3, "lull")
	elif i == 4:
		await _tuck()
	t.control = true
	t.chat(Story3.WAY[i + 1])
	if i == 0:
		song = 9.0

## Шамның түбіне, тақтайдың шетіне отырғызады
func _seat_by(m: WEren, i: int) -> Vector3:
	var q: Dictionary = lamps[i]
	var rt := along(q.m).cross(Vector3.UP)
	var sd := signf((q.n.global_position - at(q.m)).dot(rt))
	var p := at(q.m - .40, sd * .74)
	t.deep.stand(m, p, p + rt * sd)
	m.remove_meta("goal")
	m.set_meta("nap_to", 0.0)
	m.set_meta("y", p.y)
	m.set_meta("lean", -sd * .5)
	m.extra = _perch.bind(m)
	return p

## Серігі шамның түбіне отырып, ұйықтап қалады. cut: сөздің нешеуінен кейін көзі жұмылады
func _nod(m: WEren, i: int, talk: Array, cut: int, snd: String) -> void:
	var q: Dictionary = lamps[i]
	var rt := along(q.m).cross(Vector3.UP)
	var sd := signf((q.n.global_position - at(q.m)).dot(rt))
	var out := rt * sd
	await t.fade(1.0, .35)
	var p := _seat_by(m, i)
	t.q_look = null
	var other: WEren = t.qyrau if m != t.qyrau else null
	var place := func(aside: bool) -> void:          # бетін жақыннан көрсеткенде қалғандары кадрдан шығып тұрады
		t.put_on(at(q.m + (-2.7 if aside else .8), -sd * .25), p)
		if other:
			t.deep.stand(other, at(q.m - (4.4 if aside else 1.7), -sd * .30), p)
			other.remove_meta("goal")
	place.call(true)
	var head: float = (m.rig.rest.head.y - m.rig.rest.hips.y) * m.rig.scale.y + .12
	t.shot(p + out * 2.0 - along(q.m) * 1.0 + Vector3(0, head + .42, 0), p + Vector3(0, head - .02, 0), 40)
	t.fade(0.0, .35)
	await t.wait(1.0)
	if snd == "lull":
		t.sfx("lull", 1.0, -10)
	await t.say(talk.slice(0, cut))
	m.set_meta("nap_to", 1.0)
	asleep += 1
	await t.wait(1.7)
	if snd == "snore":
		t.sfx("snore", .9, -4)
		await t.wait(1.0)
	t.mark("ұйқы %d" % asleep)
	place.call(false)
	t.shot(p + out * 3.3 + along(q.m) * .9 + Vector3(0, 1.35, 0), p - out * .3 + Vector3(0, .98, 0), 42)
	await t.say(talk.slice(cut))
	await t.fade(1.0, .3)
	t.free_hands()
	t.w.me.look.x = atan2(-along(q.m + 2.0).x, -along(q.m + 2.0).z)
	t.fade(0.0, .5)

## Балапан да ұйықтап қалады: енді Ерен жалғыз
func _tuck() -> void:
	var h: WEren = t.hero
	var f := -h.global_basis.z
	var rt := f.cross(Vector3.UP)
	t.shot(h.global_position + f * 1.25 + rt * .55 + Vector3(0, 1.80, 0), h.global_position + rt * .10 + Vector3(0, 1.66, 0), 40)
	await t.wait(.5)
	await t.say(Story3.T.sleep3.slice(0, 2))
	t.baby_doze = 1.0
	asleep += 1
	await t.wait(1.6)
	t.mark("ұйқы %d" % asleep)
	await t.say(Story3.T.sleep3.slice(2))
	t.free_hands()

## Ұйқы: қараңғыда өседі, шамның қасында басылады. Өскен сайын аяғы ауырлап, қабағы жұмылады
func _drowse(dt: float, m: float, next: int) -> void:
	var k := lit(t.hero.global_position)
	sleepy = clampf(sleepy + ((1.0 - k) * (1.0 + .14 * asleep) / DROWSY - k * .30) * dt, 0.0, 1.0)
	if song > 0.0 and not t.ui.talking:
		song -= dt
		if song <= 0.0:
			_sing()
	t.w.me.slow = lerpf(1.28, .80, smoothstep(.15, 1.0, sleepy))
	t.ui.meter = {t = "Ұйқы қысып барады" if sleepy > .7 else "Ұйқы", k = sleepy, bad = sleepy > .7} if sleepy > .02 else {}
	_eyelids(dt)
	# Батпақтың дыбысы: тамшы, алыстан қорыл. Ұйқы қысса, біреудің анасы ән айтып тұрғандай
	_amb -= dt
	if _amb < 0.0:
		_amb = randf_range(1.6, 4.5)
		if randf() < .22:
			t.sfx("snore", randf_range(.7, 1.2), -26)
		else:
			t.sfx("drip", randf_range(.7, 1.25), randf_range(-22, -13))
	_hum -= dt
	if sleepy > .5 and _hum < 0.0:
		_hum = 16.5
		t.sfx("lull", .94, lerpf(-24, -13, sleepy))
	if next == 5:
		_glimpse(dt, m)

func _eyelids(dt: float) -> void:
	_bat -= dt
	if _bat < -1.0:
		_bat = lerpf(5.0, 2.2, sleepy)
	var blink := sin(PI * -_bat) if _bat < 0.0 else 0.0
	var k := smoothstep(.45, 1.0, sleepy)
	t.ui.lids = clampf(k * .55 + blink * lerpf(0.0, .75, smoothstep(.40, .95, sleepy)), 0.0, 1.0)

func _sing() -> void:
	for p in [1.0, 1.19, 1.33, 1.19, 1.0, 1.5, 1.33, 1.19]:
		t.sfx("chirp", p * .9, -9)
		sleepy = maxf(sleepy - .045, 0.0)
		await t.wait(.30)

## Ұйықтап қалды: соңғы жанған шамның қасында оянады
func _doze(next: int) -> void:
	t.control = false
	t.hint("")
	t.ui.meter = {}
	for k in 16:
		t.ui.lids = move_toward(t.ui.lids, 1.0, .07)
		await t.frame
	t.mark("lost")
	await t.say([Story3.DOZED[randi() % Story3.DOZED.size()]])
	await t.fade(1.0, .3)
	var b: float = lamps[next - 1].m + 1.0 if next > 0 else 2.6
	t.put_on(at(b), at(b + 6.0))
	sleepy = 0.0
	t.ui.lids = 0.0
	if t.qyrau and not t.qyrau.has_meta("nap_to"):
		t.deep.stand(t.qyrau, at(b + 2.6, .40), t.hero.global_position)
	var d: WEren = t.deep.tuime
	if d and not d.has_meta("nap_to"):
		t.deep.stand(d, at(b + 4.0, -.38), t.hero.global_position)
	t.w.day.murk = THIN
	t.free_hands()
	t.fade(0.0, .9)

## Соңғы жолда тұманның ішінен біреудің сұлбасы көрінеді де, артқа жылжып жоғалады
func _glimpse(dt: float, m: float) -> void:
	if shade == null and m > 187.0 and not t.bot.has("seen"):
		shade = person("albasty", at(m + 15.0, 3.4), at(m))
		shade.set_meta("still", true)
		shade.global_position.y = .25
		shade.set_meta("t", 0.0)
		t.sfx("albasty", 1.0, -7)
		t.mark("көлеңке")
	if shade and is_instance_valid(shade) and shade.has_meta("t"):
		var a: float = shade.get_meta("t") + dt
		shade.set_meta("t", a)
		var d := WTale.flat(shade.global_position - t.hero.global_position)
		shade.global_rotation.y = atan2(d.x, d.z)
		if a > 1.4:
			shade.global_position += d.normalized() * (a - 1.4) * 5.0 * dt
		if d.length() > 46.0:
			shade.visible = false
			shade.remove_meta("t")

## Жолдың соңындағы алаң: e ортасы, f алға (суға) қарай, rt оңға
func _end() -> Dictionary:
	var a := deg_to_rad(float(site.end[3]))
	var e := Vector3(site.end[0], site.end[1], site.end[2])
	var f := Vector3(sin(a), 0, cos(a))
	var rt := f.cross(Vector3.UP)
	return {e = e, f = f, rt = rt, bell = e + f * 1.35 + rt * 1.45, boat = Vector3(site.bed[0], site.bed[1], site.bed[2]), bb = Basis(Vector3.UP, deg_to_rad(float(site.bed[3])))}

## Аңшының заттары қайықта: аяқ жағында тор, бүйірінде садақ, садағының сабында қызыл таспа
func _gear_of(boat: Vector3, bb: Basis, net := true) -> void:
	var bow := Node3D.new()
	t.add_child(bow)
	t.things.append(bow)
	bow.global_transform = Transform3D(bb * Basis(Vector3.RIGHT, PI / 2 - .10) * Basis(Vector3.UP, 1.2), boat + bb * Vector3(.40, .40, -.30))
	t.thing(bow, "sadaq")
	t.thing(bow, "lenta", Vector3(0, .13, -.02), Vector3(0, 90, 0), Vector3.ONE * 1.35)
	if net:
		var n := Node3D.new()
		t.add_child(n)
		t.things.append(n)
		n.global_transform = Transform3D(bb * Basis(Vector3.UP, .5) * Basis(Vector3.RIGHT, 1.42), boat + bb * Vector3(-.10, .34, 1.35))
		t.thing(n, "torqap")

func _bell() -> void:
	var q := _end()
	var e: Vector3 = q.e
	var f: Vector3 = q.f
	var rt: Vector3 = q.rt
	var bell: Vector3 = q.bell
	var boat: Vector3 = q.boat
	var bb: Basis = q.bb
	var boy := person("qaisar", boat, boat + Vector3.FORWARD)
	lie(boy, boat, bb)
	_gear_of(boat, bb)
	t.aim("bell")
	t.way = bell - rt * .9
	while not t.near(bell, 2.3):
		_drowse(t.get_process_delta_time(), _rail(L - 1.0, 1e9), 0)
		await t.frame
	t.way = null
	t.control = false
	t.ui.meter = {}
	sleepy = minf(sleepy, .35)
	t.ui.lids = 0.0
	air = .020
	t.put_on(bell - rt * 1.25 - f * .55, bell)
	t.shot(bell - rt * 2.2 - f * 1.9 + Vector3(0, 1.25, 0), bell + Vector3(0, 1.62, 0), 44)
	await t.wait(.7)
	await t.say(Story3.T.bell)
	t.mark("қоңырау")
	t.free_hands()
	t.aim("boy")
	t.way = e + f * 1.9 - rt * .5
	while true:
		_rail(L - 1.0, 1e9)
		var here: bool = t.near(boat, 2.5)
		t.hint("E   балаға қарау" if here else "")
		if here and t.used:
			t.used = false
			break
		await t.frame
	t.hint("")
	t.way = null
	t.control = false
	t.aim("")
	t.put_on(e + f * 1.95 + rt * .55, boat)
	t.pose = "perch"
	var glim: OmniLight3D = t.light(t, WARM, 1.5, 5.0, boat + bb * Vector3(-.7, 1.5, -.5))          # қайықтың шамынан түскен жарық
	t.things.append(glim)
	var low := boat + bb * Vector3(0, .16, .10)
	t.shot(low + bb * Vector3(-1.55, 1.75, 1.75), low + bb * Vector3(.05, .05, .0), 46)                    # баланың өзі, торы, садағы
	await t.wait(.8)
	t.mark("бала")
	await t.say(Story3.T.boy.slice(0, 1), true)          # торы көрініп тұрсын
	await t.say(Story3.T.boy.slice(1, 2))
	var head := boat + bb * Vector3(0, .16, -1.40)
	t.shot(head + bb * Vector3(-.80, .95, .95), head + bb * Vector3(.06, .02, .22), 38)                      # беті
	await t.say(Story3.T.boy.slice(2))
	t.shot(e + f * 5.4 + rt * 2.4 + Vector3(0, 1.15, 0), e + f * 2.2 + rt * .3 + Vector3(0, .85, 0), 44)
	await t.say(Story3.T.eyes)
	# Бүкіл жол бойы ұйықтамауға тырысқан ойыншы енді көзін өзі жұмады
	t.aim("eyes")
	t.control = true
	t.w.me.slow = 0.0
	t.hint("E   көзіңді жұму")
	while not t.used:
		await t.frame
	t.used = false
	t.control = false
	t.hint("")
	t.aim("")
	t.mark("eyes")
	t.sfx("lull", .94, -9)
	var k := 0.0
	while k < 1.0:
		k += t.get_process_delta_time() * .38
		t.ui.lids = smoothstep(0.0, 1.0, k)
		t.hero.rig.nap = t.ui.lids
		await t.frame
	await t.fade(1.0, .8)
	t.hero.rig.nap = 0.0

## Қайықтағы төсекте шалқасынан жатады: басы жастықта (қайықтың өз осі бойынша z = -1.40)
func lie(m: WEren, boat: Vector3, bb: Basis) -> void:
	m.set_meta("still", true)
	m.rig.nap = 1.0
	var tall: float = m.rig.rest.head.y + .09
	m.global_transform = Transform3D(bb * Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, PI / 2 - .05), boat + bb * Vector3(0, .02, -1.40 + tall))
	if m.rig.mats.has("cape"):
		m.rig.mats.cape.set_shader_parameter("hide", 1.0)
	m.extra = _lying.bind(m)

func _lying(_dt: float, m: WEren) -> void:
	var r := m.rig
	var br := sin(m._t * 1.15) * .02
	r.turn("hips", .02)
	r.turn("spine", .04 + br)
	r.turn("chest", .05 + br)
	r.turn("neck", -.16)
	r.turn("head", -.14, .30, .05)
	r.reach("L", Vector3(.02, 1.17, -.17 - br))          # бір қолы кеудесінде, екіншісі төсекте
	r.reach("R", Vector3(-.22, .79, .02), .5)
	r.turn("thighL", .10, 0, .10)
	r.turn("shinL", -.14)
	r.turn("thighR", .24, 0, -.12)
	r.turn("shinR", -.42)
	for s in ["L", "R"]:
		r.turn("foot" + s, -.80, 0, .30 if s == "L" else -.30)          # ұйқыдағы табан босап, сыртқа құлайды

# ================================================================ 2. Жоқ қала: бәрі бір түсті көріп жатыр
const SEA := Vector3(-9400, 3.0, 1800)              # терең теңіздің үсті: айналасында да, астында да жер көрінбейді
const A_ := Vector2(-9, -17)                        # Түйменің ұстаханасы
const B_ := Vector2(9, -37)                         # Гүлімайдың есігі
const C_ := Vector2(-6, -57)                        # Қайсар мен Ботаның дастарқаны
const D_ := Vector2(2, -80)                         # Ереннің есігі
const E_ := Vector2(0, -124)                        # қоңырау
const STARE := 1.5                                  # Албастыға осынша қараса, ол ериді де, артынан шығады, секунд
var mirror: ShaderMaterial
var ripples := PackedVector4Array()
var twins := []                     # [көшірме, өзі]
var boats := []                     # төбеде жүзген қайықтар
var stops := {}                     # қай адамның ізі қашан түсті
var kids := {}
var _ri := 0
var _eye := 0.0

func o(p: Vector2, x := 0.0, z := 0.0, y := 0.0) -> Vector3:
	return SEA + Vector3(p.x + x, y, p.y + z)

func _now() -> float:
	return t.w.day._t

func ripple(p: Vector3, k := .5) -> void:
	ripples[_ri] = Vector4(p.x, p.z, _now(), k)
	_ri = (_ri + 1) % ripples.size()
	mirror.set_shader_parameter("rings", ripples)

## Судағы төңкерілген көшірме. Адам мен балапанның көшірмесі сол сүйекпен қозғалады
func twin(n: Node3D) -> void:
	if n is WEren or n is WBeast:
		for c in n.rig.sk.get_children():
			if c is MeshInstance3D:
				var q := MeshInstance3D.new()
				q.mesh = c.mesh
				q.skin = c.skin
				q.extra_cull_margin = 8.0
				q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				q.visibility_range_begin = c.visibility_range_begin
				q.visibility_range_end = c.visibility_range_end
				for i in q.mesh.get_surface_count():
					q.set_surface_override_material(i, c.get_surface_override_material(i))
				t.add_child(q)
				t.things.append(q)
				q.skeleton = q.get_path_to(n.rig.sk)
				q.layers = 2
				twins.append([q, n.rig.sk])
		return
	var q: Node3D = n.duplicate()
	t.add_child(q)
	t.things.append(q)
	for c in q.find_children("*", "", true, false):
		if c is Light3D or c is CPUParticles3D:
			c.free()
		elif c is GeometryInstance3D:
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			c.layers = 2
	if q is GeometryInstance3D:
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.layers = 2
	twins.append([q, n])

static func flip(x: Transform3D) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, Vector3.DOWN, Vector3.BACK), Vector3(0, SEA.y * 2.0, 0)) * x

func _mirror(dt: float) -> void:
	for q in twins:
		if is_instance_valid(q[0]) and is_instance_valid(q[1]):
			q[0].visible = q[1].is_visible_in_tree()
			if q[0].visible:
				q[0].global_transform = flip(q[1].global_transform)
	for b in boats:
		b.a += dt * b.v
		var p := SEA + Vector3(cos(b.a) * b.r, b.h + sin(_now() * .4 + b.r) * .5, -60.0 + sin(b.a) * b.r * .9)
		b.n.global_position = p
		b.n.rotation = Vector3(sin(_now() * .5 + b.h) * .04, -b.a + (PI if b.v > 0.0 else 0.0), sin(_now() * .7 + b.r) * .06)
	# Әр қадамнан айнадай суға шеңбер толқын жайылады
	var feet := [t.hero]
	feet.append_array(crew)
	if t.baby and t.baby_at == "ground":
		feet.append(t.baby)
	for m in feet:
		if not is_instance_valid(m) or not m.is_visible_in_tree():
			continue
		var p: Vector3 = m.global_position
		var was: Vector3 = stops.get(m, Vector3.INF)
		var far := (1.7 if m is WBeast else .62)
		if was == Vector3.INF or WTale.flat(p - was).length() > far:
			stops[m] = p
			if was != Vector3.INF:
				ripple(p, .95 if m is WBeast else .5)

func lit_by(p: Vector3, c: Color, e: float, r: float) -> OmniLight3D:
	var l: OmniLight3D = t.light(t, c, e, r, p)
	l.light_cull_mask = 1
	t.things.append(l)
	var q: OmniLight3D = t.light(t, c, e, r, Vector3(p.x, SEA.y * 2.0 - p.y, p.z))      # судағы көшірмелерге арналған жарық
	q.light_cull_mask = 2
	t.things.append(q)
	return l

## Түстегі зат: өзі де, судағы көшірмесі де
func put(part: String, p: Vector3, deg := 0.0, scl := 1.0) -> Node3D:
	var n := Node3D.new()
	t.add_child(n)
	t.things.append(n)
	n.global_position = p
	n.rotation.y = deg_to_rad(deg)
	t.thing(n, part, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * scl)
	twin(n)
	return n

func _tower(k: int, p: Vector3, deg: float, s: float) -> void:
	for down in [false, true]:
		var m := ShaderMaterial.new()
		m.shader = load("res://world/mirage.gdshader")
		m.set_shader_parameter("base", SEA.y)
		m.set_shader_parameter("power", .55 if down else 1.0)
		m.render_priority = 1
		var n := MeshInstance3D.new()
		n.mesh = WMesh.make("props", "dream%d" % k, {clear = m, solid = m})
		t.add_child(n)
		t.things.append(n)
		var x := Transform3D(Basis(Vector3.UP, deg_to_rad(deg)).scaled(Vector3.ONE * s), p)
		n.global_transform = flip(x) if down else x

func _stage() -> void:
	t.w.indoors(true, SEA)
	t.g.visible = false                  # түсте жер жоқ
	t.g.deck = Vector4(SEA.x, SEA.y, SEA.z - 60.0, 330.0)
	t.w.day.dream = 1.0
	t.w.day.hour = 21.6
	t.w.cam.far = 1200.0
	ripples.resize(12)
	for i in 12:
		ripples[i] = Vector4(0, 0, -99, 0)
	mirror = ShaderMaterial.new()
	mirror.shader = load("res://world/mirror.gdshader")
	mirror.render_priority = -10
	mirror.set_shader_parameter("rings", ripples)
	var f := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(1500, 1500)
	f.mesh = pl
	f.material_override = mirror
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(f)
	t.things.append(f)
	f.global_position = SEA + Vector3(0, 0, -60)
	var r := RandomNumberGenerator.new()
	r.seed = 11
	for i in 15:
		var a := i / 15.0 * TAU + r.randf_range(-.14, .14)
		var d := r.randf_range(66.0, 90.0) if i % 2 else r.randf_range(100.0, 165.0)
		var p := Vector2(cos(a) * d, sin(a) * d * 1.12 - 60.0)
		_tower([1, 0, 2, 1, 3, 0, 2, 4, 1, 2, 0, 3, 1, 0, 2][i], o(p), r.randf_range(0, 360), r.randf_range(.75, 1.35))
	var glass := ShaderMaterial.new()              # ұйықтап жатқандардың қайықтары: түсте олар шыны
	glass.shader = load("res://world/mirage.gdshader")
	glass.set_shader_parameter("base", SEA.y)
	glass.set_shader_parameter("solid", 1.0)
	for i in 13:
		var n := Node3D.new()
		t.add_child(n)
		t.things.append(n)
		t.thing(n, "qaiyqs3").material_override = glass
		t.halo(n, Vector3(.0, 1.16, 2.16), .8)
		aura(n, Vector3(.0, 1.16, 2.16), 4.2, Color(.42, .22, .08))
		boats.append({n = n, a = i * 2.39, r = r.randf_range(16.0, 62.0), h = r.randf_range(9.0, 27.0), v = r.randf_range(.006, .016) * (1.0 if i % 2 else -1.0)})
	# Жолды көрсететін су бетіндегі шамдар
	var way_ := [Vector2(0, 2), A_ + Vector2(5, 5), B_ + Vector2(-5, 6), C_ + Vector2(5, 6), D_ + Vector2(0, 6), E_ + Vector2(0, 4)]
	for i in way_.size() - 1:
		var a: Vector2 = way_[i]
		var b: Vector2 = way_[i + 1]
		var rt := (b - a).normalized().orthogonal()
		var k := int(a.distance_to(b) / 6.5)
		for j in k:
			var q := a.lerp(b, (j + .5) / k) + rt * (2.5 if j % 2 else -2.5)
			var n := Node3D.new()
			t.add_child(n)
			t.things.append(n)
			n.global_position = o(q, 0, 0, .05)
			t.thing(n, "jalyn", Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 1.2)
			t.halo(n, Vector3(0, .08, 0), .30)
			twin(n)

func dream() -> void:
	_stage()
	t._child(true)
	t.w.me.eye_h = 1.10
	t.w.me.reach = 3.7
	t.w.me.jumps = false
	t.w.me.slow = 1.28
	t.w.sound.mood = .15
	t.add_baby("ground", .55)
	t.light(t.baby, Color(1, .90, .78), 3.2, 8.0, Vector3(1.3, 2.4, -2.6))          # түсте айдаһар қара сұлба болып қалмасын
	t.light(t.baby, Color(.62, .82, 1.0), 2.6, 8.0, Vector3(-1.8, 2.2, 2.4))
	t.baby_run = 3.4
	t.put(o(Vector2(0, 3)), o(Vector2(0, -10)))
	t.baby.position = o(Vector2(3.4, .2))
	t.baby_spot = t.baby.position
	t.baby_look = t.hero
	twin(t.hero)
	twin(t.baby)
	lit_by(o(Vector2(-1.6, .6), 0, 0, 1.9), Color(1, .80, .56), 1.7, 6.5)          # бала Ереннің беті қараңғы болмасын
	_forge()
	_door()
	_table()
	_house()
	_toll_place()
	var from := int(t.w.args.get("stage", "0"))          # сынақ: 1 Түйме, 2 Гүлімай, 3 Қайсар, 4 есік, 5 қашу, 6 қоңырау
	if from > 0:
		await _jump(from)
		return
	t.hero.rig.nap = 1.0
	t.ui.lids = 1.0
	var h: Vector3 = t.hero.global_position
	t.shot(h + Vector3(-1.0, 1.05, -2.1), h + Vector3(0, .92, 0), 40)
	await t.fade(0.0, .4)
	t.sfx("wake", .8, -6)
	for k in 40:
		t.ui.lids = 1.0 - smoothstep(0.0, 40.0, k)
		t.hero.rig.nap = 1.0 - smoothstep(12.0, 40.0, k)
		await t.frame
	t.ui.lids = 0.0
	t.shot(h + Vector3(-.6, 1.5, 5.4), h + Vector3(.4, 2.6, -10), 60)
	t.ui.big("Жоқ қала", 3.6)
	await t.frame
	t.shot(h + Vector3(-.6, 3.4, 9.0), h + Vector3(.4, 4.4, -10), 62, .35)
	await t.wait(4.4)
	t.shot(h + Vector3(-1.9, 1.35, -3.3), h + Vector3(1.2, 1.35, 0), 52)
	await t.say(Story3.T.small)
	Kit.sparks(t.baby, Color(1, .62, .24), 10, .5, .03, {once = true, burst = .8, speed = 2.0, pos = Vector3(0, .9, -3.0)})
	t.sfx("fire", 2.0, -14)
	await t.say(Story3.T.law)
	t.free_hands()
	t.aim("follow")
	await _tuime()
	await _gul()
	await _boy()
	await _parents()

## Сынақ: түстің n-ші жерінен бастайды
func _jump(n: int) -> void:
	for m in [[kids.tuime, 2], [kids.toq, 2], [kids.gul, 3], [kids.boy, 4], [kids.bota, 4]]:
		m[0].visible = n < m[1]
	var p: Vector3 = [o(Vector2(-1, -6)), o(A_, 4, 0), o(B_, -4, 2), o(C_, 4, 0), o(D_, 0, 6), o(E_, 0, 6)][n - 1]
	t.put(p, [o(A_), o(B_), o(C_), o(D_), o(E_), o(E_)][n - 1])
	t.baby.position = p + Vector3(1.8, 0, -1.6)
	t.fade(0.0, .4)
	t.free_hands()
	t.aim("follow")
	if n < 2:
		await _tuime()
	if n < 3:
		await _gul()
	if n < 4:
		await _boy()
	if n < 5:
		await _parents()
		return
	shade = person("albasty", o(D_, -3.4, 1.2), t.hero.global_position)
	shade.set_meta("still", true)
	twin(shade)
	if n < 6:
		await _chase()
	await _ring_it()

func _tuime() -> void:
	await _go(o(A_, 1.6, 2.6), 5.0, o(A_, -7.0, -3.4))
	t.control = false
	t.shot(o(A_, 3.4, 4.0, 1.55), o(A_, -.1, -.5, .95), 46)
	await t.say(Story3.T.tuime)
	t.free_hands()
	await _seek("tuime", [o(A_, 0, .1), o(A_, 2.3, -.9), o(A_, -1.9, -.7)], o(A_, -1.45, .62), o(A_, -2.95, -2.45, 1.05), o(A_, -1.60, .25, .72))
	t.shot(o(A_, 1.0, 2.3, 1.3), o(A_, .3, -.4, .98), 44)
	await t.say(Story3.T.tuime_ok.slice(0, 1))
	t.shot(o(A_, .80, -1.75, 1.22), o(A_, 1.34, .35, 1.04), 34)          # Түйменің беті
	await t.say(Story3.T.tuime_ok.slice(1, 2))
	t.shot(o(A_, 1.0, 2.3, 1.3), o(A_, .3, -.4, .98), 44)
	await t.say(Story3.T.tuime_ok.slice(2, 3))
	t.shot(o(A_, .80, -1.75, 1.22), o(A_, 1.34, .35, 1.04), 31)
	await t.say(Story3.T.tuime_ok.slice(3, 4))
	t.shot(o(A_, 1.85, 1.15, 1.32), o(A_, .05, -1.0, 1.16), 38)          # Тоқпақтың беті
	await t.say(Story3.T.tuime_ok.slice(4))
	t.shot(o(A_, 1.0, 3.1, 1.35), o(A_, .4, -.4, .98), 46)
	await _wake_up([kids.tuime, kids.toq])

func _gul() -> void:
	t.free_hands()
	t.aim("follow")
	t.chat(Story3.WALK[0])
	await _go(o(B_, -1.6, 3.6), 4.2, o(B_, 7.4, -3.2))
	t.control = false
	t.sfx("lull", 1.0, -13)
	t.shot(o(B_, -3.3, 3.7, 1.5), o(B_, .3, -1.0, 1.0), 50)
	await t.say(Story3.T.gul)
	t.free_hands()
	await _seek("gul", [o(B_, 2.2, .4), o(B_, -2.3, -.7), o(B_, -.3, 1.9)], o(B_, -1.15, 2.55), o(B_, 1.05, .75, .78), o(B_, -.75, 2.20, .95))
	t.shot(o(B_, -1.0, 1.9, 1.05), o(B_, .25, -.3, .78), 42)
	await t.say(Story3.T.gul_ok)
	await _wake_up([kids.gul])

func _boy() -> void:
	t.free_hands()
	t.aim("follow")
	t.chat(Story3.WALK[1])
	await _go(o(C_, 1.4, 3.2), 4.0, o(C_, 5.2, -6.4))
	t.control = false
	t.shot(o(C_, .7, 3.3, 1.45), o(C_, 0, 0, .85), 46)
	await t.say(Story3.T.boy2)
	t.free_hands()
	await _seek("boy", [o(C_, 0, 1.0), o(C_, -2.4, -1.0), o(C_, 1.75, .2)], o(C_, 1.95, -1.05), o(C_, 1.85, .80, 1.36), o(C_, .45, -.12, 1.05), 36.0)
	t.shot(o(C_, .35, 1.75, 1.35), o(C_, -.75, 0, 1.0), 40)
	await t.say(Story3.T.boy_ok)
	t.ui.ask(Story3.STAY.map(func(q): return q[0]))
	var i: int = await t.ui.done
	t.mark("таңдау")
	await t.say([["Ерен", Story3.STAY[i][0] + "."]])
	await t.say(Story3.STAY[i][1])
	t.shot(o(C_, -.45, 1.75, 1.25), o(C_, .75, 0, .92), 38)
	await t.say(Story3.T.bota.slice(0, 1))
	t.shot(o(C_, .35, 1.75, 1.35), o(C_, -.75, 0, 1.0), 36)
	await t.say(Story3.T.bota.slice(1, 2))
	t.shot(o(C_, -.45, 1.75, 1.25), o(C_, .75, 0, .92), 34)
	await t.say(Story3.T.bota.slice(2, 3))
	t.shot(o(C_, 0, 2.5, 1.35), o(C_, 0, 0, .9), 42)
	await t.say(Story3.T.bota.slice(3))
	await _wake_up([kids.boy, kids.bota])
	await _sign()

## Ереннің өз есігі
func _parents() -> void:
	t.free_hands()
	t.aim("door")
	t.chat(Story3.WALK[2])
	await _go(o(D_, 0, 4.2), 2.4, o(D_, 6.4, -4.0))
	await _faces()
	await _chase()
	await _ring_it()

## Балапан алда жүреді. rest: жеткенде тұратын жері
func _go(to: Vector3, r: float, rest = null) -> void:
	t.way = to
	while not t.near(to, r):
		var h: Vector3 = t.hero.global_position
		var d := WTale.flat(to - h)
		var f := d.normalized()
		_lead_by(h, f, minf(6.5, d.length() + 1.0))
		if rest != null and d.length() < r + 5.0:          # жеткен соң шетке шығып тұрады: үлкен денесі камераны жаппасын
			t.baby_spot = rest
		await t.frame
	t.way = null
	if rest != null:
		_baby_to(rest, to)

## Балапан Ереннің алдына шығады: артта қалса, алдымен бүйірінен алысырақ айналып озады, камераның алдын кеспейді
func _lead_by(h: Vector3, f: Vector3, ahead: float) -> void:
	var rel := WTale.flat(t.baby.position - h)
	var rt := f.cross(Vector3.UP)
	var fwd := rel.dot(f)
	var side := -1.0 if rel.dot(rt) < 0.0 else 1.0
	t.baby_spot = h + f * ahead + rt * side * lerpf(7.0, 2.6, smoothstep(1.0, 5.0, fwd))
	t.baby_run = lerpf(3.2, 9.0, smoothstep(2.0, 10.0, ahead - fwd))

## Кадр ауысқанда балапанды орнына қояды
## Кадр бірден ауысады, сосын камера ақырын жақындайды
func _drift(a: Vector3, look: Vector3, fov: float, b: Vector3, rate := .5) -> void:
	t.shot(a, look, fov)
	await t.frame
	await t.frame
	t.shot(b, look, fov, rate)

func _baby_to(p: Vector3, look: Vector3) -> void:
	t.baby.position = Vector3(p.x, t.baby.position.y, p.z)
	t.baby.rotation.y = atan2(p.x - look.x, p.z - look.z)
	t.baby_spot = p
	stops.erase(t.baby)

## Түстегі бір жер: заттарға қарайды. Соңғысы қате зат, соны тапқанша кете алмайды
func _seek(key: String, at_: Array, you: Vector3, cam: Vector3, look: Vector3, fov := 40.0) -> void:
	var seen := [false, false, false]
	t.aim("find")
	while true:
		var i := -1
		var b := 1.55
		for k in 3:
			var d := WTale.flat(t.hero.global_position - at_[k]).length()
			if not seen[k] and d < b:
				b = d
				i = k
		t.way = at_[seen.find(false)]
		_leash(at_[0], 9.0)
		t.hint("E   " + Story3.LOOK[key][i][0] if i >= 0 else "")
		if i >= 0 and t.used:
			t.used = false
			seen[i] = true
			t.hint("")
			t.sfx(Story3.LOOK[key][i][2], 1.0, -4)
			if i == 2:
				break
			t.chat([["Ерен", Story3.LOOK[key][i][1]]])
		await t.frame
	t.way = null
	t.control = false
	t.aim("")
	t.mark("қате " + key)
	t.put(you, at_[2])
	t.touch = at_[2] + Vector3(0, .55, 0) if key != "boy" else null
	t.shot(cam, look, fov)
	await t.wait(.5)
	await t.say([["Ерен", Story3.LOOK[key][2][1]]])
	t.touch = null

## Одан алыс кетсе, су жұмсақ қана қайтарады
func _leash(c: Vector3, r: float) -> void:
	var h: WEren = t.hero
	var d := WTale.flat(h.global_position - c)
	if d.length() > r:
		var p := c + d.normalized() * r
		h.global_position = Vector3(p.x, h.global_position.y, p.z)

## Оянған адам ұшқынға айналып, түстен шығып кетеді
func _wake_up(list: Array) -> void:
	t.sfx("wake", 1.0, -5)
	for k in 2:
		for m in list:
			Kit.sparks(t, Color(1, .86, .56), 60, 2.2, .018, {once = true, burst = .5, speed = 1.7, spread = 60.0, area = Vector3(.26, .55, .22), pos = m.global_position + Vector3(0, .75, 0), gravity = Vector3(0, .9, 0)})
		await t.wait(.45)
	for m in list:
		m.visible = false
		ripple(m.global_position, 1.0)
	await t.wait(1.2)

## Тауға берген естелігі түсте бір сәтке көрінеді
const LAMB := [[-3.0, 1.2], [-2.2, 2.0], [-1.2, 1.7], [-.3, 2.2], [.7, 1.8], [1.6, 2.1], [2.3, 1.4], [2.0, .5], [1.0, .3], [0.0, .5], [-1.0, .2], [-2.1, .4], [3.2, 2.3], [3.9, 2.0], [3.6, 2.9], [-1.9, -.7], [-1.9, -1.6], [1.6, -.7], [1.6, -1.6], [-3.7, 1.6]]
func _sign() -> void:
	var id: String = t.lost if t.lost in Story3.LOST else "song"
	t.control = false
	var h: Vector3 = t.hero.global_position
	var c := h + Vector3(4, 23, -46)
	if id == "lamb":
		for q in LAMB:
			aura(t, c + Vector3(q[0] * 2.6, q[1] * 2.6, 0), 1.9, Color(.62, .74, .90))
			t.things.append(t.get_child(t.get_child_count() - 1))
		t.sfx("chirp", .8, -6)
	else:
		t.sfx("lull" if id == "song" else "laugh", 1.0, -5)
	t.shot(h + Vector3(-.7, .75, 2.5), h + Vector3(1.0, 6.2, -14), 58)
	await t.wait(1.0)
	t.mark("белгі")
	await t.say(Story3.LOST[id])

# ---------------------------------------------------------------- түстегі орындар
func _forge() -> void:
	put("tos", o(A_), 90)
	put("oshaq", o(A_, -1.9, -.7), 0)
	put("barrels", o(A_, 2.5, -1.2), 30)
	var b := put("balga", o(A_, 2.2, -.55, .42), 40)
	b.rotation = Vector3(deg_to_rad(12), deg_to_rad(40), deg_to_rad(72))
	# От көк әрі суық
	for y in [.16, .30, .46]:
		var fl: MeshInstance3D = aura(t, o(A_, -1.9, -.7, y), .62 - y * .5, Color(.16, .42, 1.0))
		t.things.append(fl)
	var sp := Kit.sparks(t, Color(.35, .70, 1.0), 26, 1.1, .030, {speed = 1.1, radius = .24, spread = 14.0, pos = o(A_, -1.9, -.7, .15)})
	t.things.append(sp)
	lit_by(o(A_, -1.7, -.2, .9), Color(.35, .62, 1.0), 2.6, 7.0)
	lit_by(o(A_, 2.2, 2.4, 2.3), Color(1, .74, .46), 2.2, 9.0)
	t.deep.add_tuime(o(A_, 1.35, .35), o(A_, 0, -.9))
	kids.tuime = t.deep.tuime
	kids.toq = person("toqpaq", o(A_, .05, -1.0), o(A_, .8, 1.0))
	t.deep.hammer(kids.toq)
	twin(kids.tuime)
	twin(kids.toq)

func _door() -> void:
	put("tabal", o(B_, .4, -2.6))
	put("aqqala", o(B_, -2.4, -1.3), 24)
	put("shana", o(B_, 2.2, .1), -28)
	var snow := MeshInstance3D.new()               # су бетіндегі қарлы арал
	var m := Kit.ball(1.0, 40, 14)
	snow.mesh = m
	snow.material_override = t.mat(Color(.80, .86, .94), .95)
	t.add_child(snow)
	t.things.append(snow)
	snow.global_position = o(B_, 0, -1.0, -.02)
	snow.scale = Vector3(5.2, .10, 4.2)
	# Қар жерден көкке қарай жауады
	for q in [[Vector3(4.6, .1, 3.6), 260, .022, 1.1], [Vector3(.35, .05, .35), 70, .03, 1.5]]:
		var s := Kit.sparks(t, Color(.92, .96, 1.0, .9), q[1], 4.2, q[2], {speed = q[3], spread = 7.0, area = q[0], add = false, to = Color(.92, .96, 1.0), pos = o(B_, 0, -1.0, .1) if q[0].x > 1.0 else o(B_, -.3, 1.9, .1)})
		t.things.append(s)
	lit_by(o(B_, .4, -1.7, 1.5), Color(1, .72, .40), 3.0, 8.0)
	lit_by(o(B_, -2.6, 3.0, 2.6), Color(.62, .78, 1.0), 1.6, 9.0)
	kids.gul = person("gulbala", o(B_, .25, -.35), o(B_, -1.0, 4.0), 1.1)
	twin(kids.gul)

func _table() -> void:
	put("dastarqan", o(C_), 90)
	put("oryndyq", o(C_, -.82, 0))
	put("oryndyq", o(C_, .84, 0)).scale.y = 1.34          # Ботаның орындығы биік: үстелге бойы жетпейді
	put("shamtag", o(C_, -2.6, -1.2), 150)
	lit_by(o(C_, -2.3, -1.0, 1.75), WARM, 2.0, 8.0)
	lit_by(o(C_, .3, .4, 1.6), Color(1, .70, .38), 1.7, 5.0)
	lit_by(o(C_, 1.6, 3.4, 2.4), Color(.70, .80, 1.0), 1.0, 8.0)
	kids.boy = person("qaisar", o(C_, -.80, 0), o(C_, 2, 0))
	kids.bota = person("bota", o(C_, .80, 0), o(C_, -2, 0), 1.06)
	for m in [kids.boy, kids.bota]:
		m.set_meta("still", true)
		m.extra = _seated.bind(m)
		twin(m)
	t.deep.hold(kids.bota, "head", "lenta", Vector3(0, .085, .098), Vector3(-12, 0, 0))

func _seated(_dt: float, m: WEren) -> void:
	WTale._sit(m.rig, m._t + m.global_position.x)
	m.rig.sk.position.y = (.47 if m == kids.boy else .575) - m.rig.rest.hips.y
	for s in ["L", "R"]:
		m.rig.turn("arm" + s, .62, 0, .10 if s == "L" else -.10)
		m.rig.turn("fore" + s, 1.05, 0, -.30 if s == "L" else .30)

## Ереннің есігі: ата-анасының беті есінде жоқ, сондықтан бетінің орнында тек жарық бар
func _house() -> void:
	put("tabal", o(D_), 0, 1.12)
	lit_by(o(D_, 0, .9, 1.6), Color(1, .76, .44), 3.4, 9.0)
	kids.ana = person("ana", o(D_, -.36, .78), o(D_, 0, 6))
	kids.ake = person("ake", o(D_, .42, .50), o(D_, 0, 6))
	var blank := ShaderMaterial.new()
	blank.shader = load("res://world/blank.gdshader")
	var none := StandardMaterial3D.new()
	none.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	none.albedo_color = Color(0, 0, 0, 0)
	for m in [kids.ana, kids.ake]:
		var S: Array = WMesh.info("people")["ana" if m == kids.ana else "ake"].s
		for i in S.size():
			if S[i].m == "skin":
				m.rig.mesh.set_surface_override_material(i, blank)
			elif S[i].m in ["eye", "brow", "lash", "teeth", "tongue"]:
				m.rig.mesh.set_surface_override_material(i, none)
		twin(m)

func _toll_place() -> void:
	put("qonbag", o(E_))
	kids.bell = put("qonyrau", o(E_, 0, 0, 2.165))
	kids.tongue = put("qontil", o(E_, 0, 0, 2.165))
	lit_by(o(E_, 0, 1.6, 2.4), Color(1, .84, .56), 2.4, 10.0)
	var a := aura(t, o(E_, 0, 0, 1.8), 3.4, Color(.34, .26, .14))
	t.things.append(a)

# ---------------------------------------------------------------- ата-анасы мен Албасты
func _faces() -> void:
	t.control = false
	t.aim("")
	t.put(o(D_, 0, 3.3), o(D_))
	t.shot(o(D_, 1.1, 5.6, 1.45), o(D_, -.1, 0, 1.30), 46)
	await t.wait(.6)
	t.mark("есік")
	await t.say(Story3.T.home)
	t.shot(o(D_, .15, 3.1, 1.25), o(D_, .02, .5, 1.52), 38)
	await t.say(Story3.T.faces.slice(0, 2))
	shade = person("albasty", o(D_, -3.4, 1.2), t.hero.global_position)
	shade.set_meta("still", true)
	twin(shade)
	t.sfx("albasty", 1.0, -4)
	lit_by(o(D_, -3.6, 3.4, 2.4), Color(.66, .80, 1.0), 1.0, 7.0)
	t.shot(o(D_, -.9, 3.9, 1.35), o(D_, -3.4, 1.2, 1.66), 44)
	await t.wait(.8)
	await t.say(Story3.T.faces.slice(2, 3))
	t.shot(o(D_, -.75, 1.75, 1.10), o(D_, 0, 3.3, .98), 36)                      # Ереннің беті
	await t.say(Story3.T.faces.slice(3, 4))
	t.shot(o(D_, -1.5, 2.7, 1.55), o(D_, -3.4, 1.2, 1.78), 38)
	await t.say(Story3.T.faces.slice(4))
	t.shot(o(D_, -.75, 1.75, 1.10), o(D_, 0, 3.3, .98), 36)
	await t.say(Story3.T.truth.slice(0, 1))
	t.shot(o(D_, -1.5, 2.7, 1.55), o(D_, -3.4, 1.2, 1.78), 38)
	await t.say(Story3.T.truth.slice(1, 3))
	t.shot(o(D_, -.75, 1.75, 1.10), o(D_, 0, 3.3, .98), 34)
	await t.say(Story3.T.truth.slice(3, 4))
	await _drift(o(D_, .15, 3.1, 1.25), o(D_, .02, .5, 1.50), 38, o(D_, .12, 2.6, 1.28))
	t.mark("шындық")
	await t.say(Story3.T.truth.slice(4, 5), true)          # кадрда ата-анасы
	_baby_to(o(D_, 2.3, 6.6), o(D_, 0, 2.6))                                             # балапан Ереннің үстінен еңкейеді
	t.shot(o(D_, -1.60, 1.50, 1.00), o(D_, .45, 3.7, 1.42), 48)
	await t.say(Story3.T.truth.slice(5, 6), true)
	await _drift(o(D_, .12, 2.7, 1.30), o(D_, .02, .5, 1.52), 34, o(D_, .08, 2.1, 1.34))
	await t.say(Story3.T.truth.slice(6), true)
	_baby_to(o(D_, 6.4, -4.0), o(D_, 0, 2.0))
	t.shot(o(D_, 1.7, 5.0, 1.6), o(D_, -1.4, 1.6, 1.45), 50)
	await t.say(Story3.T.offer)

## Қашу: көзің түсіп тұрса, Албасты тас болып қатады. Қарамасаң, сырғып келеді
func _chase() -> void:
	await t.fade(1.0, .4)
	var from := o(D_, 0, -4.5)
	var half := false
	var lines := Story3.CHASE.duplicate()
	t.w.me.runs = false
	t.w.me.slow = 1.22
	_begin(from)
	t.fade(0.0, .5)
	t.aim("bell")
	t.chat(lines.pop_front())
	t.toast("Артыңа қара: көзің түсіп тұрса, ол қозғала алмайды", 7.0)
	var bell := o(E_, 0, 0)
	var talk := 0.0
	while true:
		var dt: float = t.get_process_delta_time()
		var h: Vector3 = t.hero.global_position
		var left := WTale.flat(bell - h).length()
		t.way = bell
		_lead_by(h, WTale.flat(bell - h).normalized(), minf(5.0, left))
		if left < 11.0:
			t.baby_spot = o(E_, 7.5, -3.0)
		if left < 24.0 and not half:
			half = true
			from = h
			t.mark("жарты жол")
			t.chat(lines.pop_front())
		if left < 9.0 and lines.size() == 1:
			t.chat(lines.pop_front())
		_leash(o(Vector2(1, -102)), 27.0)
		var here: bool = left < 1.9
		t.hint("E   қоңырауды соғу" if here else "")
		t.aim("rope" if here else "bell")
		if here and t.used:
			t.used = false
			break
		var gap := _stalk(dt)
		t.ui.meter = {t = "Албасты жақын!" if gap < 5.0 else "Албасты", k = clampf(1.0 - gap / 14.0, 0.0, 1.0), bad = gap < 5.0}
		if gap < 1.2:
			t.control = false
			t.ui.meter = {}
			t.hint("")
			t.bot.erase("gaze")
			t.sfx("albasty", 1.15, 0)
			t.mark("lost")
			t.shot(t.hero.global_position + (h - shade.global_position).normalized() * 1.2 + Vector3(0, 1.0, 0), shade.global_position + Vector3(0, 1.75, 0), 42)
			await t.say([Story3.CAUGHT[talk]])
			talk = fmod(talk + 1, Story3.CAUGHT.size())
			await t.fade(1.0, .5)
			_begin(from)
			t.fade(0.0, .6)
		await t.frame
	t.bot.erase("gaze")
	t.way = null
	t.hint("")
	t.ui.meter = {}

func _begin(from: Vector3) -> void:
	t.put(from, o(E_))
	t.deep.stand(shade, from + Vector3(1.0, 0, 11.5), from)
	_eye = 0.0
	t.baby.position = from + Vector3(2.4, 0, -4.0)
	t.free_hands()

func _stalk(dt: float) -> float:
	var h: Vector3 = t.hero.global_position
	var p := shade.global_position
	var d := WTale.flat(h - p)
	var c: Camera3D = t.w.cam
	var seen := c.is_position_in_frustum(p + Vector3(0, 1.9, 0)) or c.is_position_in_frustum(p + Vector3(0, 1.1, 0)) or c.is_position_in_frustum(p + Vector3(0, .3, 0))
	if seen:
		_eye += dt
	else:
		_eye = maxf(_eye - dt * .5, 0.0)
		p += d.normalized() * 3.75 * dt
		shade.yaw = atan2(-d.x, -d.z)
		shade.global_rotation.y = shade.yaw
		shade.global_position = p
	if _eye > STARE:                                # ұзақ қараса, ериді де, камераның артынан шығады
		Kit.sparks(t, Color(.72, .84, 1.0), 40, 1.6, .02, {once = true, burst = .8, speed = 1.4, spread = 70.0, area = Vector3(.25, .9, .25), pos = p + Vector3(0, 1.1, 0)})
		var a: float = t.w.me.look.x
		p = h + Vector3(sin(a), 0, cos(a)) * 12.0 + Vector3(randf_range(-2, 2), 0, 0)
		shade.global_position = Vector3(p.x, SEA.y, p.z)
		_eye = 0.0
		t.sfx("albasty", .9, -12)
	_amb -= dt
	if _amb < 0.0 and d.length() < 7.0 and not seen:
		_amb = 2.6
		t.sfx("albasty", 1.1, lerpf(-4, -16, d.length() / 7.0))
	# Бот: жақындап қалса, соған қарап тұрып жүреді
	if t.bot and not t.bot.get("rough", false):
		if d.length() < 6.0 or t.bot.has("gaze") and d.length() < 9.5:
			t.bot.gaze = shade.global_position
		else:
			t.bot.erase("gaze")
	return d.length()

func _ring_it() -> void:
	t.control = false
	t.aim("")
	_baby_to(o(E_, 7.5, -3.0), o(E_))
	t.put(o(E_, .10, .46), o(E_))
	t.touch = o(E_, .01, .03, 1.24)          # арқанның ұшы
	t.shot(o(E_, 2.6, 4.0, 1.4), o(E_, 0, .2, 1.35), 46)
	await t.wait(.7)
	t.sfx("bell", 1.0, 2.0)
	t.mark("қоңырау соғылды")
	mirror.set_shader_parameter("toll", Vector4(SEA.x + E_.x, SEA.z + E_.y, _now(), 1.0))
	t.w.me.shake = .8
	for m in [kids.bell, kids.tongue]:              # қоңырау теңселеді
		var tw: Tween = m.create_tween()
		for k in 7:
			tw.tween_property(m, "rotation:z", (.20 if m == kids.bell else -.30) * pow(.72, k) * (1 if k % 2 else -1), .42).set_trans(Tween.TRANS_SINE)
	var g := create_glow()
	await t.wait(1.3)
	t.touch = null
	t.deep.stand(shade, o(E_, -3.0, 3.4), o(E_, .35, 1.0))
	t.put(o(E_, .35, 1.0), shade.global_position)
	t.shot(o(E_, 1.3, 1.6, 1.35), o(E_, -3.0, 3.4, 1.55), 44)
	await t.wait(.6)
	await t.say(Story3.T.ring.slice(0, 2))
	t.shot(o(E_, -1.55, 1.75, 1.12), o(E_, .35, 1.0, .98), 38)
	await t.say(Story3.T.ring.slice(2, 3))
	t.shot(o(E_, 0.2, 1.9, 1.35), o(E_, -3.0, 3.4, 1.72), 36)
	await t.say(Story3.T.ring.slice(3, 4))
	t.shot(o(E_, 3.8, 6.5, 2.2), o(E_, -1.2, 1.6, 1.3), 48, .8)
	await t.say(Story3.T.ring.slice(4))
	t.sfx("bell", 1.0, -3)
	t.ui.veil.color = Color(1.0, .96, .88, 0.0)       # түстен оянғанда бәрі аппақ
	g.k = 1.0
	await t.fade(1.0, 1.8)
	g.k = -1.0

## Қоңырау соғылғанда көк аспан алтынға айналады
func create_glow() -> Dictionary:
	var g := {k = 0.0}
	var l: OmniLight3D = t.light(t, Color(1, .82, .50), 0.0, 60.0, o(E_, 0, 0, 7.0))
	t.things.append(l)
	(func():
		var x := 0.0
		while g.k >= 0.0 and is_instance_valid(l):
			x = move_toward(x, 1.0, t.get_process_delta_time() * .5)
			l.light_energy = 3.2 * x
			await t.frame).call()
	return g

# ================================================================ 3. Ояну: Қайсардың таңдауы
var boy: WEren
var net: Node3D
var spark: Node3D                   # балапанның кішкентай оты
var arm := {}                       # Қайсардың қолдары баратын жер (денесінің өз осі бойынша, w алақанының бұралуы): L +X жағы, R -X жағы, null: бос
var gift := 0.0                     # от балапанның аузынан (0) алақанға (1) дейін қалқып барады
var pipe: Node3D                    # сүйек ысқырық
var blow := 0.0                     # 0 алақанында, 1 аузында
const NET := Vector4(-.27, 1.07, -.36, 0)            # тор ұстаған қолы
const WARMTH := Vector4(.05, 1.02, -.40, 1.6)        # алақанын жоғары қаратып, от тосты
const PALM := Vector4(.045, 1.19, -.31, 1.4)         # ысқырыққа қарап тұр
const LIPS := Vector4(.070, 1.352, -.235, -.35)      # ысқырықты аузына апарды
const MOUTH := Vector3(.0, 1.378, -.198)

func wake() -> void:
	_load()
	var q := _end()
	var e: Vector3 = q.e
	var f: Vector3 = q.f
	var rt: Vector3 = q.rt
	var boat: Vector3 = q.boat
	var bb: Basis = q.bb
	t.w.day.hour = 6.85
	t.w.day.murk_col = Color(1.34, 1.06, .76)        # таң: тұман алтын түсті әрі сирек, күн өтіп тұр
	t.w.day.murk_sun = .75
	air = .0072
	t.w.day.murk = air
	t.w.cam.far = 1500.0
	_lamps(true)
	_gear_of(boat, bb, false)
	t.put_on(e + f * 1.95 + rt * .55, boat)
	t.pose = "perch"
	t.w.me.jumps = false
	t.add_baby("shoulder")
	# Қайсар тақтай жолдың аузында: енді бір адым жасаса, кетеді
	boy = person("qaisar", e - f * 1.55 + rt * .10, t.hero.global_position)
	boy.extra = _arms.bind(boy)
	arm = {R = NET, L = null}
	net = Node3D.new()
	t.add_child(net)
	t.things.append(net)
	t.thing(net, "torqap", Vector3.ZERO, Vector3.ZERO, Vector3(1.12, 1.0, 1.12))
	t.baby_hold = _in_net
	if t.w.args.get("stage", "0") == "1":          # сынақ: бірден топтың жиналуы
		arm = {R = null, L = null}
		net.visible = false
		t.baby_hold = Callable()
		t.pose = ""
		await _gather(e, f, rt)
		return
	t.ui.lids = 1.0
	t.hero.rig.nap = 1.0
	var hd: Vector3 = t.hero.global_position + Vector3(0, .86, 0)
	var hf := Vector3(-sin(t.hero.yaw), 0, -cos(t.hero.yaw))          # денесі әлі бұрылып үлгерген жоқ, сондықтан бағытын yaw-дан алады
	var hr: Vector3 = hf.cross(Vector3.UP)
	t.shot(hd + hf * 1.15 + hr * .50 + Vector3(0, .02, 0), hd + Vector3(0, -.06, 0), 40)
	t.ui.veil.color = Color(1.0, .96, .88, 1.0)
	await t.wait(.4)
	t.sfx("bell", 1.0, -16)
	t.fade(0.0, 1.8)
	await t.wait(.7)
	for k in 45:
		t.ui.lids = 1.0 - smoothstep(0.0, 45.0, k)
		t.hero.rig.nap = 1.0 - smoothstep(8.0, 45.0, k)
		await t.frame
	t.ui.lids = 0.0
	t.ui.veil.color = Color(.015, .018, .024, t.ui.veil.color.a)
	t.mark("оянды")
	await t.wait(.7)
	var low := boat + bb * Vector3(0, .16, -.40)                      # төсек бос
	t.shot(low + bb * Vector3(-1.35, 1.55, 1.55), low + bb * Vector3(.05, .05, .0), 46)
	await t.wait(1.5)
	# Тор
	var bp: Vector3 = boy.global_position
	var at_net := bp + f * .36 - rt * .27                      # тор салбырап тұрған жер
	t.shot(at_net + f * 1.35 - rt * .55 + Vector3(0, .86, 0), at_net + Vector3(0, .58, 0), 46)
	t.sfx("chirp", 1.2, -5)
	await t.wait(.5)
	await t.say(Story3.T.net.slice(0, 1))
	t.shot(e + f * .95 - rt * .55 + Vector3(0, 1.22, 0), bp + Vector3(0, .98, 0), 44)
	await t.say(Story3.T.net.slice(1, 2))
	t.pose = ""
	t.hero.rig.sk.position.y = 0.0
	t.put_on(e + f * 1.15 + rt * .25, bp)
	var h: Vector3 = t.hero.global_position
	t.shot(h - f * 1.65 - rt * .75 + Vector3(0, 1.42, 0), h + Vector3(0, 1.36, 0), 40)
	await t.say(Story3.T.net.slice(2, 3))
	t.shot(bp + f * 1.45 + rt * .35 + Vector3(0, 1.34, 0), bp + Vector3(0, 1.28, 0), 36)
	await t.say(Story3.T.net.slice(3))
	t.mark("тор")
	t.shot(h + f * .95 + rt * .75 + Vector3(0, 1.75, 0), bp + Vector3(0, 1.0, 0), 42)              # Ереннің иығының үстінен
	t.ui.ask(Story3.PLEAD.map(func(x): return x[0]))
	var i: int = await t.ui.done
	await t.say([["Ерен", Story3.PLEAD[i][0] + ("" if Story3.PLEAD[i][0].ends_with("?") else ".")]])
	t.shot(bp + f * 1.45 + rt * .35 + Vector3(0, 1.34, 0), bp + Vector3(0, 1.28, 0), 36)
	await t.say(Story3.PLEAD[i][1])
	# Кішкентай от: ұрланған балапан ұрлаған баланың қолын жылытады
	t.shot(at_net + f * 1.80 + rt * .42 + Vector3(0, 1.30, 0), at_net + rt * .16 + Vector3(0, .98, 0), 46)
	await t.say(Story3.T.hands.slice(0, 1))
	spark = Node3D.new()
	t.add_child(spark)
	t.things.append(spark)
	t.blaze(spark, 1, .058)
	t.halo(spark, Vector3(0, .07, 0), .30)
	t.light(spark, WARM, 1.1, 3.0, Vector3(0, .12, .0))
	gift = 0.0
	_glow_at()
	arm.L = WARMTH
	t.sfx("fire", 1.9, -9)
	await t.wait(.7)
	t.create_tween().tween_property(self, "gift", 1.0, 1.3).set_trans(Tween.TRANS_SINE)
	await t.say(Story3.T.hands.slice(1, 2))
	t.mark("жылу")
	await t.wait(.9)
	t.shot(bp + f * 1.40 + rt * .30 + Vector3(0, 1.26, 0), bp + Vector3(0, 1.20, 0), 40)
	await t.say(Story3.T.hands.slice(2))
	await t.wait(.6)
	await t.say(Story3.T.free.slice(0, 1))
	# Торды ашады: балапан Ереннің иығына қайтады
	t.sfx("dodge", 1.3, -10)
	arm = {R = null, L = null}
	spark.visible = false
	net.visible = false
	t.baby_hold = Callable()
	t.shot(h - f * 1.45 - rt * .60 + Vector3(0, 1.62, 0), h + Vector3(0, 1.56, 0), 40)
	Kit.sparks(t, Color(1, .74, .36), 24, .8, .016, {once = true, burst = .9, speed = 1.2, spread = 80.0, pos = h + Vector3(0, 1.75, 0)})
	t.sfx("chirp", 1.0, -3)
	t.mark("еркін")
	await t.say(Story3.T.free.slice(1))
	# Ысқырық
	pipe = Node3D.new()
	boy.add_child(pipe)
	t.thing(pipe, "ysqyryq", Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 1.25)
	arm.L = PALM
	blow = 0.0
	t.shot(bp + f * 1.25 + rt * .42 + Vector3(0, 1.34, 0), bp + Vector3(0, 1.26, 0), 36)
	await t.say(Story3.T.pipe)
	t.shot(bp + f * .92 + rt * .90 + Vector3(0, 1.44, 0), bp + f * .10 + Vector3(0, 1.32, 0), 34)
	arm.L = LIPS
	blow = 1.0
	await t.wait(1.7)                    # бір сәт бәрі соның аузына қарап тұрады
	blow = 0.0
	arm = {L = Vector4(.045, 1.17, -.33, 1.6), R = Vector4(-.03, 1.25, -.33, 1.5)}          # екі алақанының арасына қысты
	await t.wait(.8)
	pipe.visible = false
	t.sfx("stone", 2.3, -1)
	Kit.sparks(t, Color(.95, .90, .78), 9, .7, .008, {once = true, burst = 1.0, speed = 1.0, add = false, to = Color(.8, .75, .62), pos = bp + f * .33 + Vector3(0, 1.17, 0), gravity = Vector3(0, -6, 0)})
	t.mark("ысқырық")
	await t.wait(.8)
	arm = {L = null, R = null}
	t.sfx("drip", .7, -4)
	await t.say(Story3.T.pipe2)
	await _gather(e, f, rt)

func _glow_at() -> void:
	if spark and is_instance_valid(spark) and boy:
		var a: Vector3 = t.baby.rig.at("head").origin + t.baby.global_basis * Vector3(0, 0, -.12)
		spark.global_position = a.lerp(_palm().origin, gift) + Vector3(0, sin(gift * PI) * .10, 0)

## Жоғары қараған алақанының үсті: от та, ысқырық та сонда жатады (x көлденең, y жоғары)
func _palm() -> Transform3D:
	var h: Vector3 = boy.rig.at("handL").origin
	var d: Vector3 = (h - (boy.rig.at("foreL").origin as Vector3)).normalized()
	var n := (Vector3.UP - d * d.y).normalized()
	return Transform3D(Basis(d.cross(n), n, -d), h + d * .085 + n * .022)

## Тор Қайсардың қолында салбырап тұр, балапан ішінде отыр
func _in_net() -> Transform3D:
	var p: Vector3 = boy.rig.at("handR").origin + boy.global_basis * Vector3(0, -.05, -.05)
	var sw: float = sin(t.time * 1.6) * .05
	net.global_transform = Transform3D(Basis(Vector3.UP, boy.global_rotation.y) * Basis(Vector3.FORWARD, sw), p)
	_glow_at()
	var y: float = boy.global_rotation.y + (-.5 if arm.L != null else -.25 + sin(t.time * .7) * .35)
	return Transform3D(Basis(Vector3.UP, y) * Basis(Vector3.FORWARD, sw), p + Vector3(sw * .5, -.77 + t.baby.foot * t.baby.size, 0))

func _arms(dt: float, m: WEren) -> void:
	var cold: float = 0.0 if arm.L != null else 1.0          # тоңып, қолы дірілдейді
	var sh := Vector3(sin(m._t * 29.0), sin(m._t * 37.0), sin(m._t * 33.0)) * .007 * cold
	if arm.R != null:
		var q: Vector4 = arm.R
		m.rig.reach("R", Vector3(q.x, q.y, q.z) + sh, q.w)
	if arm.L != null:
		var q: Vector4 = arm.L
		m.rig.reach("L", Vector3(q.x, q.y, q.z), q.w)
		m.rig.turn("head", -.10, -.10)
	if pipe and is_instance_valid(pipe):
		var to := Transform3D(Basis(Vector3.UP, PI / 2), MOUTH) if blow > .5 else boy.global_transform.affine_inverse() * _palm()
		pipe.transform = pipe.transform.interpolate_with(to, 1.0 - exp(-dt * (7.0 if blow > .5 else 14.0))) if pipe.transform != Transform3D() else to

## Түйме мен Гүлімай оянып келеді. Топ енді төртеу
func _gather(e: Vector3, f: Vector3, rt: Vector3) -> void:
	await t.fade(1.0, .5)
	t.deep.add_tuime(at(L - 6.2, .38), e)
	t.add_qyrau(at(L - 8.0, -.36), e)
	t.deep.tuime.set_meta("goal", e - f * .55 + rt * .95)
	t.deep.tuime.set_meta("pace", 1.5)
	t.qyrau.set_meta("goal", e - f * .75 - rt * .55)
	t.qyrau.set_meta("pace", 1.6)
	t.put_on(e + f * 1.05 + rt * .75, e - f * 3.0)
	var h: Vector3 = t.hero.global_position
	t.deep.stand(boy, e + f * .75 - rt * 1.55, e - f * 3.0)
	t.q_look = h
	t.shot(e + f * 3.9 - rt * 1.5 + Vector3(0, 1.75, 0), e - f * .6 + rt * .1 + Vector3(0, 1.02, 0), 48)
	await t.fade(0.0, .5)
	t.sfx("chirp", 1.1, -7)
	await t.wait(1.6)
	t.mark("топ")
	await t.say(Story3.T.up.slice(0, 2))
	await t.wait(.6)
	var tp: Vector3 = e - f * .55 + rt * .95
	var qp: Vector3 = e - f * .75 - rt * .55
	t.shot(e + f * .75 + rt * .35 + Vector3(0, 1.70, 0), qp + rt * .25 + Vector3(0, 1.40, 0), 44)
	await t.say(Story3.T.up.slice(2, 3))
	var bp: Vector3 = boy.global_position
	t.shot(e + f * .10 + rt * 1.62 + Vector3(0, 1.62, 0), h + Vector3(0, 1.48, 0), 40)          # балапан отырған иығының екінші жағынан
	await t.say(Story3.T.up.slice(3, 4))
	t.shot(tp + f * 1.35 - rt * .45 + Vector3(0, 1.12, 0), tp + Vector3(0, 1.02, 0), 40)
	await t.say(Story3.T.up.slice(4, 5))
	t.shot(bp - f * 1.25 + rt * .40 + Vector3(0, 1.32, 0), bp + Vector3(0, 1.26, 0), 38)
	await t.say(Story3.T.up.slice(5, 6))
	t.shot(tp + f * 1.35 - rt * .45 + Vector3(0, 1.12, 0), tp + Vector3(0, 1.02, 0), 36)
	await t.say(Story3.T.up.slice(6))
	# Ата-анасы туралы шындық
	await t.fade(1.0, .4)
	t.put_on(e + f * 1.80 + rt * .30, e + f * 9.0)
	h = t.hero.global_position
	t.deep.stand(t.qyrau, e + f * 1.70 - rt * .62, h)
	t.qyrau.remove_meta("goal")
	t.q_look = h
	t.deep.stand(t.deep.tuime, e - f * 1.0 + rt * .9, e - f * .4 - rt * .8)
	t.deep.tuime.remove_meta("goal")
	t.deep.stand(boy, e - f * .5 - rt * .9, t.deep.tuime.global_position)
	t.shot(h + f * 1.75 - rt * .95 + Vector3(0, 1.62, 0), h - rt * .42 + Vector3(0, 1.50, 0), 42)
	t.fade(0.0, .4)
	await t.wait(.5)
	t.mark("ата-ана")
	await t.say(Story3.T.parents)
	# Соңы: күн көтеріледі, қайықтардың бірі бос
	t.deep.stand(t.qyrau, e + f * 1.70 - rt * .62, e + f * 9.0)
	t.q_look = e + f * 20.0
	t.deep.stand(t.deep.tuime, e + f * 1.35 + rt * 1.25, e + f * 9.0)
	t.deep.stand(boy, e + f * 1.30 - rt * 1.45, e + f * 9.0)
	t.shot(e - f * 3.4 + rt * .5 + Vector3(0, 2.3, 0), e + f * 6.0 + Vector3(0, .9, 0), 52)
	await t.say(Story3.T.last, true)
	t.mark("соңы")
	await _far(e, f, rt)

## Соңғы кадр: камера тұманнан жоғары көтеріледі, сосын келесі жер көрінеді: таңғы Мәңгі ағаш
const TREE := Vector3(-14200, 82, -400)
func _far(e: Vector3, f: Vector3, rt: Vector3) -> void:
	t.sfx("lull", 1.0, -10)
	t.shot(e - f * 9.0 + rt * 3.0 + Vector3(0, 9.0, 0), e + f * 14.0 + Vector3(0, 1.0, 0), 54, .28)
	await t.wait(3.6)
	t.ui.veil.color = Color(.93, .78, .56, 0.0)          # тұман бүкіл кадрды жабады да, басқа жерде ашылады
	await t.fade(1.0, 1.0)
	t.w.day.hour = 6.95
	air = .00025                                         # air өзгермесе, tick() тұманды қайтадан қоюлатып жібереді
	t.w.day.murk = air
	t.w.day.murk_sun = .85
	t.w.cam.far = 9000.0
	var c := Vector3(TREE.x - 1094, 0, TREE.z - 3007)          # ашық теңізден, үш шақырымнан: жақында орман жоқ, сондықтан жеңіл салынады
	await _drift(c + Vector3(0, 14, 0), TREE + Vector3(0, 84, 0), 11, c + Vector3(0, 44, 0), .2)
	await t.wait(.3)
	t.fade(0.0, 1.6)
	await t.wait(3.0)
	t.ui.big("Жалғасы: Мәңгі ағаш", 3.8, .8)
	await t.wait(3.8)
	t.ui.veil.color = Color(.015, .018, .024, 0.0)
	await t.fade(1.0, 1.2)
