class_name WAgash extends RefCounted
## 1-тараудың төртінші бөлігі, Мәңгі ағаш (docs/agash.md): кешіккендер қақпасы, Сәуле, ағаштың түбі, шабыс. Мәтіні scripts/story4.gd ішінде.
## Жалпы құралдарды (кадр, диалог, өлшеуіш) world/tale.gd береді, заттары tools/world/props_g.py ішінде.
var t                               # WTale
var narin: WEren
var guard: WEren
var boy: WEren                      # Қайсар

func _init(tale) -> void:
	t = tale

func clear() -> void:
	narin = null
	guard = null
	boy = null
	leaves.clear()
	lamps.clear()
	spear = null
	rod = null
	gift = 0.0
	memo = null
	memo_k = 0.0
	memo_to = 0.0
	flame = null
	stick = null
	named = null
	crowd.clear()
	veins.clear()
	spears.clear()
	elders.clear()
	eggn = null
	egg_k = .5
	if line:
		t.ui.meter = {}
	line = null
	chase.clear()
	bombs.clear()
	flames.clear()
	logs.clear()
	fires.clear()
	fire_ls.clear()
	t.w.me.bound = false
	air = {}
	t.w.folk.shut = Vector3.ZERO
	if t.w.flora.extra:
		t.w.flora.extra.clear()
		if _open.is_empty():
			_open.append([Vector2(OAK.x, OAK.z), 60.0])
	if _open:                                # ашылған орынға ағаш қайта өседі
		for c in _open:
			t.w.flora.open.erase(c)
		t.w.flora.reload(_open)
		_open = []

func tick(dt: float) -> void:
	for q in lamps:
		q.k = move_toward(q.k, q.to, dt * 1.5)
		var fl: float = 1.0 + sin(t.time * 7.0 + q.i * 2.0) * .04 + sin(t.time * 17.0 + q.i) * .02
		q.glow.visible = q.k > .01
		q.glow.transparency = 1.0 - smoothstep(0.0, .7, q.k)
		q.halo.visible = q.k > .01
		q.halo.scale = Vector3.ONE * maxf(q.k, .02) * fl
		q.l.light_energy = 3.2 * q.k * fl
	if t.scene == "gate" and boy:            # көрініс басталған сәтте айлақтың тақтайы әлі қатпаған болуы мүмкін: суға түсіп кетпесін
		for m in [t.hero, t.qyrau, t.deep.tuime, boy]:
			var s := _side(m.global_position)
			if s.x > 13.5 and absf(s.y) < 2.3 and m.global_position.y < PIER - .5:
				m.global_position.y = PIER
				m.vel.y = 0.0
				m.grounded = true
	if spear and is_instance_valid(spear) and guard:
		spear.global_transform = Transform3D(Basis(Vector3.UP, guard.global_rotation.y), _fist(guard, "L"))
	if rod and is_instance_valid(rod):
		_rod()
	_past(dt)
	_roots(dt)
	if t.scene == "ride":
		_chase(dt)
		_bombs(dt)
		_fly_on(dt)

## Сүйек аты бойынша қолдың алақаны: L оң қолы
func _fist(m: WEren, side: String) -> Vector3:
	var h: Vector3 = m.rig.at("hand" + side).origin
	return h + (h - (m.rig.at("fore" + side).origin as Vector3)).normalized() * .075

# ---------------------------------------------------------------- ағаш арасынан орын ашу
var _open := []
## Осы шеңберлердің ішінде ағаш пен бұта өспейді: [[нүкте, радиус], ...]
func open(list: Array) -> void:
	for q in list:
		var c := [Vector2(q[0].x, q[0].z), float(q[1])]
		_open.append(c)
		t.w.flora.open.append(c)
	t.w.flora.reload(_open)

# ================================================================ 1. Кешіккендер қақпасы
const G := Vector3(-12056.7, 0, 856.8)          # қақпаның ортасы
const OUT := Vector3(.986, 0, -.1668)           # теңізге қарай
const RT := Vector3(.1668, 0, .986)
const PIER := 2.47
const TREE := Vector3(-14200, 82, -400)         # Мәңгі ағаш
const HINGE := 12.35
var leaves := []                    # қақпаның екі жағы
var lamps := []                     # {k, to, glow, halo, l, i}
var spear: Node3D
var rod: Node3D
var gift := 0.0                     # қармақ күзетшіден (0) Қайсарға (1), сосын арқасына (2)

## Қақпаның өз осі: a теңізге қарай, b оңға
func gp(a: float, b := 0.0, y := 0.0) -> Vector3:
	var p := G + OUT * a + RT * b
	return Vector3(p.x, (PIER if a > 13.0 and absf(b) < 2.3 else maxf(t.g.height(p.x, p.z), .1)) + y, p.z)

func _side(p: Vector3) -> Vector2:
	var d := p - G
	return Vector2(d.dot(OUT), d.dot(RT))

const TABLE := Vector2(3.9, 4.9)
const SEAT := .45

func _gate() -> void:
	for s in 2:
		var e := 1.0 if s == 0 else -1.0          # 0: оң жақ топсасы
		var n := Node3D.new()
		t.add_child(n)
		t.things.append(n)
		n.global_position = Vector3(G.x, 2.95, G.z) + RT * HINGE * e
		n.rotation.y = deg_to_rad(99.6 if s == 0 else 279.6)
		n.set_meta("shut", n.rotation.y)
		n.set_meta("e", e)
		t.thing(n, "qaqpa")
		leaves.append(n)
	for i in 6:
		var s: int = [1, 1, 0, 0, 1, 0][i]
		var x: float = [3.2, 6.4, 3.2, 6.4, 9.7, 9.7][i]
		var y: float = [2.5, 3.3, 2.5, 3.3, 2.7, 2.7][i]
		var z := .34 if s == 0 else -.34
		var n := Node3D.new()
		leaves[s].add_child(n)
		n.position = Vector3(x, y, z)
		n.rotation.y = 0.0 if s == 0 else PI
		t.thing(n, "qozsha")
		var g: MeshInstance3D = t.thing(n, "qozjaryq")
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamps.append({i = i, k = 0.0, to = 0.0, glow = g, halo = t.halo(n, Vector3(0, 0, .25), 1.5), l = t.light(n, Color(1, .74, .36), 0.0, 9.0, Vector3(0, 0, .9)), n = n})

func _pour(_dt: float, m: WEren) -> void:          # үстел басында отыр, бір қолы шыныаяқта
	var k: float = m.get_meta("sit", 1.0)
	if k > .01:
		WTale._sit(m.rig, m._t)
		m.rig.sk.position.y = (SEAT + .10 - m.rig.rest.hips.y) * k
		m.rig.reach("L", Vector3(.10, .80 + sin(m._t * .7) * .006, -.50), .5)
		m.rig.curl("L", .6)
		if k < 1.0:
			for b in m.rig.pose:
				m.rig.pose[b] = Quaternion().slerp(WRig.quat(m.rig.pose[b]), k)

func _watch(_dt: float, m: WEren) -> void:         # найза ұстаған күзетші
	m.rig.reach("L", Vector3(.36, 1.10, -.20), .0)
	m.rig.curl("L", 1.0)
	if rod and gift < 1.0:
		m.rig.reach("R", Vector3(-.36, 1.08, -.36), .0)
		m.rig.curl("R", 1.0)

func _take(_dt: float, m: WEren) -> void:          # Қайсар қармақты алады
	if gift > 0.0 and gift < 1.6:
		m.rig.reach("L", Vector3(.34, 1.10, -.38) if gift < 1.0 else Vector3(.36, 1.04, -.28), .0)
		m.rig.curl("L", clampf(gift * 2.0, .2, 1.0))

func _rod() -> void:
	var a := Transform3D(Basis(Vector3.UP, guard.global_rotation.y) * Basis(Vector3.FORWARD, -.20), _fist(guard, "R"))
	var b := Transform3D(Basis(Vector3.UP, boy.global_rotation.y) * Basis(Vector3.FORWARD, .20), _fist(boy, "L"))
	rod.global_transform = a.interpolate_with(b, smoothstep(0.0, 1.0, clampf(gift, 0.0, 1.0)))

func gate() -> void:
	t.w.day.hour = 8.3
	var mid := gp(7.0, 0)
	t.w.folk.shut = Vector3(mid.x, mid.z, 27.0)          # қала халқы әңгіменің арасынан өтпейді
	t.w.me.jumps = false
	_gate()
	t.add_baby("shoulder")
	t.add_qyrau(gp(55, .9), gp(0))
	t.deep.add_tuime(gp(56.5, -1.0), gp(0))
	boy = t.mist.person("qaisar", gp(59, .7), gp(0))
	boy.extra = _take.bind(boy)
	t.put_on(gp(60.5, -.4), gp(0))
	# Үстел мен екі орындық
	var tb := gp(TABLE.x, TABLE.y)
	t.deep.prop("shaiustel", tb, 279.6, "zat")
	t.deep.prop("oryn", gp(TABLE.x - .98, TABLE.y), 99.6, "zat")
	t.deep.prop("agoryn", gp(TABLE.x + 1.15, TABLE.y - .35), 99.6 + 14.0, "zat")
	narin = t.mist.person("narin", gp(TABLE.x - .98, TABLE.y), tb)
	narin.extra = _pour.bind(narin)
	guard = t.mist.person("elf", gp(1.9, -4.6), gp(12, -2))
	guard.extra = _watch.bind(guard)
	guard.rig.grip.L = 1.0
	spear = Node3D.new()
	t.add_child(spear)
	t.things.append(spear)
	t.thing(spear, "naiza")
	t.deep.prop("shybyq", Vector3(-12032.7, .35, 848.7), 40, "zat")
	var b := Story4.BITS.boat as Array
	t.bit(gp(25, -1.5), b[0], b[1], b[2])
	t.press = Vector4(tb.x, tb.y, tb.z, 3.4)
	var st: String = t.w.args.get("stage", "")
	if st == "":
		await _landing()
	if st in ["", "tea"]:
		await _tea()
	if st in ["", "tea", "guard"]:
		await _guard()
	await _truths()
	await _swing()

func _landing() -> void:
	# Теңіз жақтан: қақпа, артында бұлтқа кірген ағаш
	var d := WTale.flat(G - TREE).normalized()
	t.shot(G + d * 210.0 + Vector3(0, 9.0, 0), G - d * 300.0 + Vector3(0, 78, 0), 52)
	t.fade(0.0, 1.8)
	t.sfx("lull", 1.0, -9)
	t.ui.big("Мәңгі ағаш", 3.6)
	await t.frame
	t.shot(G + d * 150.0 + Vector3(0, 6.5, 0), G - d * 300.0 + Vector3(0, 70, 0), 48, .22)
	await t.wait(5.0)
	await t.fade(1.0, .4)
	t.shot(gp(51.4, -.9, 1.55), gp(58, .1, 1.35), 46)
	t.fade(0.0, .5)
	await t.wait(.7)
	await t.say(Story4.T.land)
	t.mark("айлақ")
	t.free_hands()
	t.aim("gate")
	while true:                             # серіктері сәл алда жүреді, қақпаның алдында тұрып күтеді
		var h := _side(t.hero.global_position)
		_keep(1.2, 62.0)
		t.way = gp(maxf(h.x - 4.0, 8.0), 1.0 if h.x < 14.0 else 0.0)
		_go(t.qyrau, maxf(h.x - 3.4, 7.2), 1.1 if h.x > 16.0 else -.6)
		_go(t.deep.tuime, maxf(h.x - 2.2, 8.6), -1.2 if h.x > 16.0 else 2.3)
		_go(boy, maxf(h.x - 4.8, 6.8), -.2 if h.x > 16.0 else -2.4)
		if h.x < 9.6:
			break
		await t.frame

## Айлақтан суға, қақпадан әрі өтпейді
func _keep(lo: float, hi: float) -> void:
	var h: WEren = t.hero
	var s := _side(h.global_position)
	var k := Vector2(clampf(s.x, lo, hi), s.y)
	k.y = clampf(k.y, -1.85, 1.85) if k.x > 12.0 else clampf(k.y, -9.0, 9.0)
	if k.distance_to(s) > .001:
		var p := G + OUT * k.x + RT * k.y
		h.global_position = Vector3(p.x, h.global_position.y, p.z)

func _go(m: WEren, a: float, b: float, pace := 1.7) -> void:
	m.set_meta("goal", gp(a, b))
	m.set_meta("pace", pace)

func _stay(m: WEren, p: Vector3, look: Vector3) -> void:
	m.remove_meta("goal")
	t.deep.stand(m, p, look)

## Үстел басы: топ теңіз жақта тұрады, Нәрін қақпа жақта отыр
func _round_table() -> void:
	var c := gp(TABLE.x - .98, TABLE.y)
	t.put(gp(6.1, 3.3), c)
	_stay(t.qyrau, gp(6.7, 5.6), c)
	_stay(t.deep.tuime, gp(5.3, 2.2), c)
	_stay(boy, gp(7.3, 4.4), c)
	t.q_look = c

func _tea() -> void:
	t.control = false
	t.aim("")
	await t.fade(1.0, .35)
	_round_table()
	var c := gp(TABLE.x - .98, TABLE.y)
	t.shot(gp(5.5, 4.0, 1.35), c + Vector3(0, 1.02, 0), 40)
	t.fade(0.0, .5)
	await t.wait(1.5)
	await t.say(Story4.T.tea.slice(0, 2))
	t.shot(gp(1.5, 7.6, 1.75), gp(5.4, 3.9, 1.15), 50)
	await t.say(Story4.T.tea.slice(2))
	t.mark("шай")
	# Үш зат: әрқайсысы өз жағынан қаралады
	t.free_hands()
	t.aim("tea")
	_stay(t.qyrau, gp(7.6, 7.4), c)
	_stay(t.deep.tuime, gp(7.4, 1.0), c)
	_stay(boy, gp(8.6, 3.6), c)
	var at_ := [gp(TABLE.x + .15, TABLE.y - 1.25), gp(TABLE.x + 1.75, TABLE.y + .1), gp(TABLE.x + .1, TABLE.y + 1.25)]
	var left := [0, 1, 2]
	while left:
		_keep(1.2, 11.5)
		var near_ := -1
		var b := 1.05
		for i in left:
			var d := WTale.flat(t.hero.global_position - at_[i]).length()
			if d < b:
				b = d
				near_ = i
		t.way = at_[left[0]]
		t.hint("E   " + Story4.TEA[near_][0] if near_ >= 0 else "")
		if near_ >= 0 and t.used:
			t.used = false
			left.erase(near_)
			t.sfx(Story4.TEA[near_][2], 1.0, -6)
			t.chat([Story4.TEA[near_][1]])
			t.mark("дәлел %d" % (3 - left.size()))
		await t.frame
	t.hint("")
	while t.ui.queue.size() > 0 or t.ui._chat_t > 0.0:
		_keep(1.2, 11.5)
		await t.frame
	t.control = false
	t.aim("")
	await t.fade(1.0, .3)
	_round_table()
	t.shot(gp(4.7, 4.5, 1.56), gp(6.1, 3.3, 1.58), 40)
	t.fade(0.0, .4)
	await t.say(Story4.T.days.slice(0, 1))
	t.shot(gp(5.1, 4.1, 1.38), c + Vector3(0, 1.04, 0), 38)
	await t.say(Story4.T.days.slice(1))
	t.ui.ask(Story4.DAYS.map(func(x): return x[0]))
	var i: int = await t.ui.done
	await t.say([["Ерен", Story4.DAYS[i][0] + "."]] + Story4.DAYS[i][1])
	# Ол шыныаяғына қарайды: шай баяғыда кеуіп қалған
	t.shot(gp(4.9, 5.9, 1.28), c + Vector3(0, 1.08, 0), 34, 99)
	await t.say(Story4.T.forty)
	t.mark("қырық жыл")
	await t.fade(1.0, .4)

func _guard() -> void:
	t.control = false
	_rise_narin()
	var p := gp(1.9, -4.6)
	boy.remove_meta("goal")
	t.deep.stand(boy, gp(3.4, -4.1), p)
	t.deep.stand(guard, p, gp(3.4, -4.1))
	t.put(gp(4.6, -2.4), p)
	_stay(t.qyrau, gp(5.4, -3.9), p)
	_stay(t.deep.tuime, gp(3.6, -2.0), p)
	t.q_look = p
	rod = Node3D.new()
	t.add_child(rod)
	t.things.append(rod)
	t.thing(rod, "qarmaq")
	gift = 0.0
	t.shot(gp(3.5, -7.4, 1.62), gp(2.6, -4.3, 1.32), 46)
	t.fade(0.0, .5)
	await t.wait(.5)
	await t.say(Story4.T.guard)
	t.mark("Арман")
	await t.say(Story4.T.rod.slice(0, 1))
	t.shot(gp(3.5, -7.0, 1.55), gp(2.65, -4.3, 1.28), 44)
	t.create_tween().tween_property(self, "gift", 1.0, 1.3).set_trans(Tween.TRANS_SINE)
	await t.wait(1.7)
	t.mark("қармақ")
	await t.say(Story4.T.rod.slice(1))
	await t.fade(1.0, .4)

## Қармақ енді арқасында
func _carry_rod(m: WEren) -> void:
	gift = 2.0
	if rod:
		rod.queue_free()
		rod = null
	if not m.has_meta("rod"):
		m.set_meta("rod", t.deep.hold(m, "chest", "qarmaq", Vector3(.02, -.16, .175), Vector3(0, 90, 24)))

func _rise_narin() -> void:
	narin.extra = Callable()
	narin.rig.sk.position.y = 0.0

func _lit(i: int) -> void:
	lamps[i].to = 1.0
	t.sfx("bell", 1.5 + i * .11, -12)
	t.mark("шам %d" % (i + 1))

## Қақпаның алдында әрқайсысы шындығын айтады
func _truths() -> void:
	t.control = false
	_rise_narin()
	_carry_rod(boy)
	t.deep.stand(guard, gp(1.9, -7.6), gp(9, -2))
	var w := gp(0)
	t.put(gp(6.6, .15), w)
	_stay(t.qyrau, gp(6.1, -1.5), w)
	_stay(t.deep.tuime, gp(5.5, 1.5), w)
	_stay(boy, gp(6.2, 2.9), w)
	t.deep.stand(narin, gp(3.1, -1.1), gp(6.6, .15))
	t.q_look = w + Vector3(0, 2, 0)
	t.shot(gp(13.5, 2.6, 1.9), gp(0, -.6, 3.0), 54)
	t.fade(0.0, .5)
	await t.wait(1.2)
	await t.say(Story4.T.law)
	t.mark("заң")
	for q in [["l_tuime", 0, Vector3(4.6, 3.0, 1.15), Vector3(5.5, 1.5, 1.02)], ["l_gul", 1, Vector3(4.2, -2.4, 1.6), Vector3(6.1, -1.5, 1.5)], ["l_boy", 2, Vector3(4.6, 4.0, 1.5), Vector3(6.2, 2.9, 1.36)], ["l_baby", 3, Vector3(4.9, -.5, 1.75), Vector3(6.6, .15, 1.6)]]:
		t.shot(gp(q[2].x, q[2].y, q[2].z), gp(q[3].x, q[3].y, q[3].z), 42)
		var say: Array = Story4.T[q[0]]
		await t.say(say.slice(0, 1))
		_show_lamp(q[1])
		await t.wait(.35)
		_lit(q[1])
		await t.wait(1.15)
		if say.size() > 1:
			await t.say(say.slice(1), true)
	t.shot(gp(5.2, .9, 1.62), gp(3.1, -1.1, 1.55), 42)
	await t.say(Story4.T.ask_eren)
	t.ui.ask(Story4.LATE.map(func(x): return x[0]))
	var i: int = await t.ui.done
	t.shot(gp(4.9, -.5, 1.72), gp(6.6, .15, 1.52), 40)
	await t.say([["Ерен", Story4.LATE[i][1], "мұң" if Story4.LATE[i][2] else "жай"]])
	if not Story4.LATE[i][2]:                # өтірік: жанып тұрған шамдар да бәсеңдейді
		t.shot(gp(10.5, .4, 2.0), gp(0, -.2, 3.0), 54)
		for k in 4:
			lamps[k].to = .18
		t.sfx("crack", .55, -4)
		t.w.me.shake = .7
		await t.wait(1.3)
		t.shot(gp(4.9, -.5, 1.72), gp(6.6, .15, 1.52), 40)
		await t.say(Story4.LIE)
		for k in 4:
			lamps[k].to = 1.0
		t.mark("өтірік")
	_show_lamp(4)
	await t.wait(.35)
	_lit(4)
	await t.wait(1.3)

func _show_lamp(i: int) -> void:
	var p: Vector3 = lamps[i].n.global_position
	t.shot(p + OUT * 3.4 + RT * (.9 if i % 2 else -.9) + Vector3(0, -.75, 0), p, 42)

func _swing() -> void:
	# Алтыншысы жанбайды. Қақпа бәрібір ашылады
	_show_lamp(5)
	t.sfx("tick", .5, -6)
	await t.wait(1.5)
	t.shot(gp(4.9, 1.0, 1.66), gp(3.3, -1.0, 1.5), 42)
	await t.say(Story4.T.dark)
	t.mark("алтыншы шам")
	t.deep.stand(narin, gp(4.6, -2.9), gp(0))
	t.shot(gp(15.5, 1.1, 1.75), gp(-6, 0, 4.4), 56)
	t.sfx("stone", .45, 0)
	await t.wait(.3)
	t.sfx("crack", .4, -7)
	for n: Node3D in leaves:
		t.create_tween().tween_property(n, "rotation:y", n.get_meta("shut") + deg_to_rad(84.0) * n.get_meta("e"), 6.0).set_trans(Tween.TRANS_SINE)
	t.shot(gp(13.0, .6, 1.9), gp(-6, 0, 5.2), 56, .25)
	await t.wait(3.2)
	t.mark("қақпа")
	for m in [[t.qyrau, -14.0, -2.4], [t.deep.tuime, -13.0, 1.8], [boy, -14.0, 3.0], [narin, -15.0, -.6]]:
		_go(m[0], m[1], m[2], 1.0)
	await t.wait(4.2)
	await t.fade(1.0, 1.0)

# ================================================================ 2. Сәуле
const OAK := Vector3(-13253.5, 0, -428)          # атсыз ағаш
const MID := Vector3(-13305, 0, -428)            # соқпақ: сопақ шеңбер, басы да, аяғы да сол ағаштың түбінде
const NAMES := ["Арман", "Дана", "Мира", "Олжас", "Зере", "Ілияс", "Назым", "Тимур", "Әсем", "Сәбит", "Ақжан", "Ержан", "Айша", "Марат"]
const TREES := [[13, -4.7, 0], [23, 4.8, 1], [34, 5.0, 0], [47, -4.9, 1], [61, -4.9, 0], [74, 5.0, 1], [89, 4.9, 0], [103, -5.0, 0], [117, 5.0, 1], [131, -5.0, 0], [146, 5.0, 0], [161, -5.0, 1], [175, 5.0, 0], [189, -5.0, 1]]          # [жолдың метрі, жағы, түрі]
const HIDE := [2, 4, 6]                          # Сәуле тығылатын ағаштар
var road := PackedVector3Array()
var cut := PackedFloat32Array()
var at_m := 0.0                                  # ойыншы жолдың нешінші метрінде
var memo: WEren                                  # елес: алтын Сәуле
var memo_k := 0.0
var memo_to := 0.0
var memo_m := 0.0
var flame: Node3D                                # Сәуленің шамы
var flame_k := 1.0
var flame_l: OmniLight3D
var flame_h: MeshInstance3D
var held := false
var stick: Node3D
var named: Label3D
var crowd := []                                  # топ: өткенде олар көрінбейді

func _flat(x: float, z: float, y := 0.0) -> Vector3:
	return Vector3(x, t.g.height(x, z) + y, z)

func _road() -> void:
	if road:
		return
	for i in 241:
		var a := TAU * i / 240.0
		road.append(_flat(MID.x + cos(a) * 42.0, MID.z - sin(a) * 17.0))
		cut.append(0.0 if i == 0 else cut[-1] + WTale.flat(road[i] - road[i - 1]).length())

func _way(m: float) -> Vector3:
	var i := clampi(cut.bsearch(m) - 1, 0, road.size() - 2)
	return WTale.flat(road[i + 1] - road[i]).normalized()

## Соқпақтың m-ші метрі. side: оң жаққа қарай
func lp(m: float, side := 0.0, y := 0.0) -> Vector3:
	var i := clampi(cut.bsearch(m) - 1, 0, road.size() - 2)
	var p := road[i].lerp(road[i + 1], clampf((m - cut[i]) / maxf(cut[i + 1] - cut[i], .01), 0.0, 1.0)) + _way(m).cross(Vector3.UP) * side
	return _flat(p.x, p.z, y)

func _metre(p: Vector3, was: float) -> float:          # was маңынан ғана іздейді: соқпақтың басы мен аяғы бір жерде
	var b := 1e9
	var o := was
	for i in road.size():
		if absf(cut[i] - was) < 22.0:
			var d := Vector2(road[i].x - p.x, road[i].z - p.z).length()
			if d < b:
				b = d
				o = cut[i]
	return o

## Ойыншы соқпақтан алысқа кетпейді
func _hold(lo: float, hi: float, wide := 4.2) -> void:
	var h: WEren = t.hero
	at_m = _metre(h.global_position, at_m)
	var m := clampf(at_m, lo, hi)
	var d := WTale.flat(h.global_position - lp(m))
	var out := d.length() > wide
	if at_m < lo or at_m > hi:
		var f := _way(m)
		d -= f * d.dot(f)
		out = true
	if out:
		var p := lp(m) + d.limit_length(wide)
		h.global_position = Vector3(p.x, h.global_position.y, p.z)
	at_m = m

func _trunk(i: int) -> Vector3:
	return lp(TREES[i][0], TREES[i][1])

## Ағаштың діңіндегі ат: халық атасын емес, өз досын жазған
func _name(p: Vector3, kind: int, wide: float, face: Vector3, text: String, size := .0011) -> Label3D:
	var z := WFlora.shape(p.x, p.z, kind)
	var d := WTale.flat(face - p).normalized()
	var l := Label3D.new()
	l.text = text
	l.font = t.w.ui.big
	l.font_size = 128
	l.pixel_size = size
	l.outline_size = 0
	l.shaded = false
	l.double_sided = false
	l.modulate = Color(1.0, .78, .40, .85)
	t.add_child(l)
	t.things.append(l)
	l.global_position = p + Vector3(z.z * 1.5, 1.5, z.w * 1.5) + d * ((.36 if kind == 0 else .52) * wide + .05)
	l.rotation.y = atan2(d.x, d.z)
	return l

func _grove() -> void:
	_road()
	var c := [[OAK, 7.0]]
	for i in range(0, int(cut[-1]), 5):
		c.append([lp(i), 5.6])
	for i in TREES.size():
		var q: Array = TREES[i]
		var w: float = 1.55 if q[2] == 0 else 1.10
		t.w.flora.extra.append(WFlora.row(_trunk(i) - Vector3(0, .08, 0), q[2], i % 2, w, i * 1.7))
		_name(_trunk(i), q[2], w, lp(q[0]), NAMES[i])
	t.w.flora.extra.append(_oak_row())
	open(c)

func _oak_row() -> PackedFloat32Array:
	return WFlora.row(_flat(OAK.x, OAK.z, -.1), 0, 1, 2.0, 2.2)

## Өткенде бұл жерде ағаш болмаған: оны Нәрін кейін еккен
func _oak(on: bool) -> void:
	var f: WFlora = t.w.flora
	if on:
		f.extra.append(_oak_row())
	else:
		f.extra.pop_back()
	f.reload([[Vector2(OAK.x, OAK.z), 1.0]])

## Елес: денесі мен қимылы кәдімгі адамдікі, терісінің орнына алтын жарық
func _ghost(who: String, p: Vector3, face: Vector3) -> void:
	if memo:
		t.mist.crew.erase(memo)
		t.things.erase(memo)
		memo.queue_free()
	memo = t.mist.person(who, p, face)
	var info: Dictionary = WMesh.info("people")[who]
	for i in info.s.size():
		var n: String = info.s[i].m
		var a: ShaderMaterial = memo.rig.mats[n]
		var b := ShaderMaterial.new()
		b.shader = load("res://world/esteli.gdshader")
		for k in ["pic", "kind", "tint"]:
			if a.get_shader_parameter(k) != null:
				b.set_shader_parameter(k, a.get_shader_parameter(k))
		b.set_shader_parameter("tall", info.h)
		memo.rig.mats[n] = b
		memo.rig.mesh.set_surface_override_material(i, b)
	memo.rig.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	memo.set_meta("halo", t.halo(memo, Vector3(0, info.h * .55, 0), info.h * 1.15))
	memo.set_meta("light", t.light(memo, Color(1, .74, .36), 0.0, 5.0, Vector3(0, info.h * .6, -.5)))
	memo.set_meta("dust", Kit.sparks(memo, Color(1, .80, .42), 26, 1.9, .011, {speed = .5, radius = .34, gravity = Vector3(0, .25, 0)}))
	memo_k = 0.0
	memo_to = 1.0
	if stick:
		stick.queue_free()
		stick = null
	if who == "saule2":
		stick = Node3D.new()
		t.add_child(stick)
		t.things.append(stick)
		t.thing(stick, "taiaq")
		memo.extra = _cane.bind(memo)

func _cane(_dt: float, m: WEren) -> void:
	if m.get_meta("sit", false):
		WTale._sit(m.rig, m._t)
		m.rig.sk.position.y = .46 + .09 - m.rig.rest.hips.y
		for s in ["L", "R"]:
			m.rig.reach(s, Vector3(.05 if s == "L" else -.05, .80, -.46), .6)
		return
	m.rig.turn("spine", -.16)
	m.rig.turn("chest", -.14)
	m.rig.turn("neck", .12)
	m.rig.reach("L", Vector3(.27, .90 + sin(m.ph) * .03, -.26 - cos(m.ph) * .07), .0)
	m.rig.curl("L", 1.0)

## Ерен шамды алдында көтеріп жүреді
func _carry(_dt: float) -> void:
	var r: WRig = t.hero.rig
	if t.hero.get_meta("sit", false):
		WTale._sit(r, t.hero._t)
		r.sk.position.y = .46 + .10 - r.rest.hips.y
		r.reach("L", Vector3(.16, .98, -.42), .0)
	else:
		r.reach("L", Vector3(.27, 1.22 + sin(t.time * 1.1) * .008, -.40), .0)
	r.curl("L", 1.0)

func _flame(p: Vector3) -> void:
	flame = Node3D.new()
	t.add_child(flame)
	t.things.append(flame)
	t.thing(flame, "saulesham")
	flame_h = t.halo(flame, Vector3(0, -.245, 0), .55)
	flame_l = t.light(flame, Color(1, .72, .34), 0.0, 9.0, Vector3(0, -.245, 0))
	flame.global_position = p
	held = false
	flame_k = .25

func _take_flame() -> void:
	held = true
	t.hero.extra = _carry

func _past(dt: float) -> void:
	if memo and is_instance_valid(memo):
		memo_k = move_toward(memo_k, memo_to, dt * 1.1)
		for n in memo.rig.mats:
			(memo.rig.mats[n] as ShaderMaterial).set_shader_parameter("fade", memo_k)
		memo.visible = memo_k > .01
		(memo.get_meta("halo") as Node3D).scale = Vector3.ONE * maxf(memo_k, .02) * (1.0 + sin(t.time * 2.0) * .05)
		(memo.get_meta("light") as OmniLight3D).light_energy = 1.3 * memo_k
		(memo.get_meta("dust") as CPUParticles3D).emitting = memo_k > .2
		if stick and is_instance_valid(stick):
			stick.visible = memo_k > .3
			stick.global_transform = Transform3D(Basis(Vector3.UP, memo.global_rotation.y), _fist(memo, "L"))
	if flame and is_instance_valid(flame):
		var fl := 1.0 + sin(t.time * 9.0) * .05 + sin(t.time * 21.0) * .03
		if held:
			flame.global_transform = Transform3D(Basis(Vector3.UP, t.hero.global_rotation.y), _fist(t.hero, "L"))
		flame_l.light_energy = 2.4 * flame_k * fl
		flame_h.scale = Vector3.ONE * maxf(flame_k, .05) * fl
	if named and is_instance_valid(named) and named.has_meta("to"):
		named.modulate.a = move_toward(named.modulate.a, named.get_meta("to"), dt * .5)

func _hide_crowd(on_: bool) -> void:
	for m in crowd:
		m.visible = not on_

func saule() -> void:
	t.w.day.hour = 16.2
	_grove()
	at_m = 2.0
	var k := _flat(OAK.x, OAK.z)
	t.add_baby("shoulder")
	narin = t.mist.person("narin", _flat(OAK.x - 2.3, OAK.z - 1.0), k)
	t.add_qyrau(_flat(OAK.x - 4.4, OAK.z + 2.6), k)
	t.deep.add_tuime(_flat(OAK.x - 3.6, OAK.z - 2.7), k)
	boy = t.mist.person("qaisar", _flat(OAK.x - 4.9, OAK.z - 1.4), k)
	_carry_rod(boy)
	crowd = [narin, t.qyrau, t.deep.tuime, boy]
	t.deep.prop("agashoryn", _flat(OAK.x - 1.35, OAK.z), 0.0, "zat")
	_flame(_flat(OAK.x - 1.30, OAK.z - .62, .46 + .325))
	named = _name(_flat(OAK.x, OAK.z, .22), 0, 2.0, _flat(OAK.x - 5.0, OAK.z), "Сәуле", .0021)
	named.modulate = Color(1.9, 1.35, .62, 0.0)
	var b := Story4.BITS.rune as Array
	t.bit(lp(TREES[0][0], TREES[0][1] * .72), b[0], b[1], b[2])
	t.press = Vector4(OAK.x - 2.0, k.y, OAK.z, 5.0)
	t.q_look = k + Vector3(0, 1.4, 0)
	t.put(_flat(OAK.x - 2.7, OAK.z + 1.0), k)
	var st: String = t.w.args.get("stage", "")
	if st == "":
		await _bare()
	_into()
	if st in ["", "girl"]:
		await _girl()
	if st in ["", "girl", "beside"]:
		await _beside()
	if st in ["", "girl", "beside", "slow"]:
		await _slow()
	if st in ["", "girl", "beside", "slow", "last"]:
		await _last()
	await _told()

func _bare() -> void:
	# Аттары жанып тұрған орман
	t.shot(lp(8, 1.2, 1.7), lp(27, 1.0, 2.0), 50)
	t.fade(0.0, 1.2)
	await t.frame
	t.shot(lp(13, .8, 1.7), lp(31, 1.0, 2.1), 50, .22)
	await t.wait(2.6)
	await t.say(Story4.T.grove.slice(0, 2))
	t.shot(_trunk(0) + (lp(13) - _trunk(0)) * .62 + Vector3(0, 1.62, 0), _trunk(0) + Vector3(0, 1.5, 0), 40)
	await t.say(Story4.T.grove.slice(2), true)
	t.mark("аттар")
	t.shot(_flat(OAK.x - 5.3, OAK.z + 2.0, 1.75), _flat(OAK.x - .6, OAK.z - .2, 1.35), 48)
	await t.say(Story4.T.bare.slice(0, 1))
	t.shot(_flat(OAK.x - 1.9, OAK.z + 1.3, 1.62), _flat(OAK.x - 2.3, OAK.z - 1.0, 1.58), 40)
	await t.say(Story4.T.bare.slice(1))
	t.mark("атсыз ағаш")
	t.shot(_flat(OAK.x - 2.5, OAK.z - .1, .95), flame.global_position - Vector3(0, .2, 0), 36)
	await t.wait(1.2)
	await t.say(Story4.T.lamp.slice(0, 1))
	t.shot(_flat(OAK.x - 1.5, OAK.z - .4, 1.62), _flat(OAK.x - 2.7, OAK.z + 1.0, 1.58), 40)
	await t.say(Story4.T.lamp.slice(1))
	_take_flame()
	flame_k = 1.0
	t.sfx("bell", 1.2, -9)
	t.shot(_flat(OAK.x - 1.4, OAK.z + .2, 1.5), _flat(OAK.x - 2.7, OAK.z + 1.0, 1.35), 42)
	await t.wait(1.4)
	t.mark("шам қолда")

## Өткенге кіру: топ жоқ, ағаш әлі егілмеген, күн батып барады
func _into() -> void:
	t.control = false
	if not held:
		_take_flame()
	flame_k = 1.0

func _past_sky() -> void:
	_hide_crowd(true)
	t.w.day.hour = 18.2
	t.press = Vector4.ZERO

func _meet(who: String, hero_m: float, her_m: float, side := 0.0) -> void:
	_ghost(who, lp(her_m, side), lp(hero_m))
	memo_m = her_m
	t.put(lp(hero_m), lp(her_m, side))
	at_m = hero_m

func _girl() -> void:
	await t.fade(1.0, .6)
	_oak(false)
	_past_sky()
	_meet("saule0", 3.0, 9.0)
	await t.wait(.8)
	t.sfx("whisper", 1.3, -6)
	t.shot(lp(1.2, 1.2, 1.5), lp(9, 0, .75), 44)
	t.fade(0.0, .9)
	await t.wait(1.5)
	t.shot(lp(7.2, .5, .98), lp(9, 0, .78), 42)
	await t.say(Story4.T.girl.slice(0, 1))
	await t.say(Story4.T.girl.slice(1))
	t.mark("алтын қыз")
	t.free_hands()
	t.aim("girl")
	for n in 3:
		var i: int = HIDE[n]
		var tree := _trunk(i)
		var back := tree + WTale.flat(tree - lp(TREES[i][0])).normalized() * 1.25
		var stage := 0
		t.sfx("laugh", 1.9, -12)
		while true:
			_hold(0.5, TREES[i][0] + 6.0)
			t.way = lp(TREES[i][0], TREES[i][1] * .6)
			var d := WTale.flat(t.hero.global_position - memo.global_position).length()
			memo.set_meta("fast", true)
			if stage == 0:                     # соқпақпен жүгіреді: ойыншы жақындаса, қаттырақ
				memo_m = _metre(memo.global_position, memo_m)
				memo.set_meta("goal", lp(minf(memo_m + 4.0, TREES[i][0]), 0.0))
				memo.set_meta("pace", 1.28 if d < 5.0 else 1.05 if d < 16.0 else .55)
				if memo_m > TREES[i][0] - 1.5:
					stage = 1
			elif stage == 1:                   # ағаштың артына тығылады
				memo.set_meta("goal", back)
				if WTale.flat(memo.global_position - back).length() < .5:
					stage = 2
					memo.remove_meta("goal")
					memo.remove_meta("fast")
			elif d < 3.9:
				break
			await t.frame
		t.sfx("chirp", 1.5, -10)
		t.mark("таптың %d" % (n + 1))
		memo.yaw = atan2(memo.global_position.x - t.hero.global_position.x, memo.global_position.z - t.hero.global_position.z)
		t.chat(Story4.FOUND[n])
		memo_m = TREES[i][0]
	# Жауабы «кейін»
	t.control = false
	t.aim("")
	await t.fade(1.0, .35)
	t.put(lp(92.0), lp(95.0))
	at_m = 92.0
	memo.remove_meta("goal")
	memo.remove_meta("fast")
	t.deep.stand(memo, lp(94.4, .3), lp(92))
	t.shot(lp(92.3, -.75, 1.22), lp(94.4, .3, .76), 40)
	t.fade(0.0, .4)
	await t.wait(.4)
	await t.say(Story4.T.asked)
	t.mark("кейін")
	memo.set_meta("fast", true)
	memo.set_meta("pace", 1.0)
	memo.set_meta("goal", lp(108))
	t.shot(lp(90.0, -.6, 1.65), lp(99, .3, .9), 46)
	await t.wait(.7)
	memo_to = 0.0
	await t.wait(1.5)

func _beside() -> void:
	await t.fade(1.0, .4)
	if t.w.args.get("stage", "") == "beside":
		_oak(false)
		_past_sky()
	_meet("saule1", 97.0, 99.0, .55)
	t.shot(lp(97.1, -.9, 1.66), lp(99, .55, 1.42), 38)
	t.fade(0.0, .6)
	await t.wait(.9)
	await t.say(Story4.T.woman)
	t.mark("отыз жас")
	t.free_hands()
	t.aim("beside")
	var said := 0
	var idle := 0.0
	while at_m < 153.0:
		_hold(96.0, 156.0)
		t.way = lp(at_m + 5.0, -.5)
		memo_m = _metre(memo.global_position, memo_m)
		var gap := at_m + .8 - memo_m
		if gap > .35:
			memo.set_meta("goal", lp(memo_m + 2.5, 1.05))
			memo.set_meta("pace", clampf(.55 + gap * .55, .5, 2.9))
			idle = 0.0
		else:
			memo.remove_meta("goal")
			idle += t.w.get_process_delta_time()
		if idle > .5:                          # тоқтасаң, ол да тоқтап, саған қарайды
			var v: Vector3 = memo.global_position - t.hero.global_position
			memo.yaw = lerp_angle(memo.yaw, atan2(v.x, v.z), 1.0 - exp(-t.w.get_process_delta_time() * 4.0))
		if said < 3 and at_m > [104.0, 120.0, 137.0][said] and t.ui.queue.is_empty() and t.ui._chat_t <= 0.0:
			t.chat(Story4.BESIDE[said])
			said += 1
			t.mark("қатар %d" % said)
		await t.frame
	while t.ui.queue.size() > 0 or t.ui._chat_t > 0.0:
		_hold(96.0, 157.0)
		await t.frame
	memo_to = 0.0
	await t.wait(.9)

func _slow() -> void:
	t.control = false
	t.aim("")
	await t.fade(1.0, .4)
	if t.w.args.get("stage", "") == "slow":
		_oak(false)
		_past_sky()
	_meet("saule2", 157.0, 159.0, .5)
	t.shot(lp(157.2, -.8, 1.52), lp(159, .5, 1.28), 38)
	t.fade(0.0, .6)
	await t.wait(.9)
	await t.say(Story4.T.old)
	t.mark("сексен жас")
	t.free_hands()
	t.aim("slow")
	var end := cut[-1] - 2.0
	var said := 0
	var lone := 0.0
	var cry := 0
	while memo_m < end - .6:
		_hold(155.0, end)
		var dt: float = t.w.get_process_delta_time()
		memo_m = _metre(memo.global_position, memo_m)
		var d := WTale.flat(t.hero.global_position - memo.global_position).length()
		t.way = lp(memo_m + .6, -.8)
		if d < 4.6:
			memo.set_meta("goal", lp(memo_m + 2.0, .6))
			memo.set_meta("pace", .46)
			lone = 0.0
		else:
			memo.remove_meta("goal")
			lone += dt
		var k := 1.0 - smoothstep(4.0, 10.0, d)          # алыстасаң, шам да, өзі де өше бастайды
		flame_k = move_toward(flame_k, lerpf(.08, 1.0, k), dt * .9)
		memo_to = lerpf(.22, 1.0, k)
		if t.ui.queue.is_empty() and t.ui._chat_t <= 0.0:
			if lone > 1.2:
				t.chat([Story4.AHEAD[cry % 2]])
				cry += 1
				lone = -5.0
				t.mark("күт")
			elif lone <= 0.0 and said < 3 and memo_m > [164.0, 174.0, 184.0][said]:
				t.chat(Story4.SLOW[said])
				said += 1
				t.mark("баяу %d" % said)
		await t.frame
	while t.ui.queue.size() > 0 or t.ui._chat_t > 0.0:
		_hold(155.0, end)
		await t.frame

func _last() -> void:
	t.control = false
	t.aim("")
	await t.fade(1.0, .5)
	if t.w.args.get("stage", "") == "last":
		_oak(false)
		_past_sky()
	t.w.day.hour = 18.5
	var far_ := _flat(OAK.x - 40.0, OAK.z)
	_ghost("saule2", _flat(OAK.x - 1.30, OAK.z - .45), far_)
	memo.set_meta("sit", true)
	stick.queue_free()
	stick = null
	t.hero.set_meta("sit", true)
	t.put(_flat(OAK.x - 1.30, OAK.z + .45), far_)
	flame_k = 1.0
	t.press = Vector4(OAK.x - 2.6, OAK.y, OAK.z, 5.0)
	t.shot(_flat(OAK.x - 4.3, OAK.z + 1.3, 1.25), _flat(OAK.x - 1.3, OAK.z, .98), 38)
	t.fade(0.0, .8)
	await t.wait(1.6)
	t.shot(_flat(OAK.x - 2.7, OAK.z + .25, 1.16), _flat(OAK.x - 1.3, OAK.z - .45, 1.08), 36)
	await t.say(Story4.T.last.slice(0, 4))
	t.shot(_flat(OAK.x + 1.9, OAK.z - .25, 1.45), _flat(OAK.x - 30.0, OAK.z + 1.5, 3.4), 46)
	await t.wait(1.3)
	await t.say(Story4.T.last.slice(4), true)
	t.mark("аты")
	t.sfx("lull", 1.1, -6)
	memo_to = 0.0
	Kit.sparks(memo, Color(1, .82, .45), 70, 2.6, .016, {speed = 1.3, radius = .4, gravity = Vector3(0, .5, 0), once = true, burst = .8}).position = Vector3(0, .9, 0)
	await t.wait(3.2)
	await t.fade(1.0, 1.0)

func _told() -> void:
	t.control = false
	t.hero.set_meta("sit", false)
	t.hero.rig.sk.position.y = 0.0
	if t.w.args.get("stage", "") in ["", "girl", "beside", "slow", "last"]:
		_oak(true)
	if memo:
		t.mist.crew.erase(memo)
		t.things.erase(memo)
		memo.queue_free()
		memo = null
	_hide_crowd(false)
	t.w.day.hour = 16.9
	var k := _flat(OAK.x, OAK.z)
	t.press = Vector4(OAK.x - 2.0, k.y, OAK.z, 5.0)
	t.deep.stand(narin, _flat(OAK.x - 2.6, OAK.z - .75), _flat(OAK.x - 2.6, OAK.z + 1.0))
	t.put(_flat(OAK.x - 2.5, OAK.z + .85), _flat(OAK.x - 2.6, OAK.z - .75))
	await t.wait(.8)
	var on_n := _flat(OAK.x - 1.75, OAK.z + .55, 1.62)
	t.shot(on_n, _flat(OAK.x - 2.6, OAK.z - .75, 1.58), 38)
	t.fade(0.0, .8)
	await t.wait(.8)
	await t.say(Story4.T.back)
	t.ui.ask(Story4.TELL.map(func(x): return x[0]))
	var i: int = await t.ui.done
	await t.say([["Ерен", Story4.TELL[i][0] + ".", "жылы"]] + Story4.TELL[i][1])
	t.mark("айтты")
	# Нәрін атын өзі айтады: ағашта ат жанады
	await t.say(Story4.T.name.slice(0, 2))
	t.deep.stand(narin, _flat(OAK.x - 1.95, OAK.z - .30), k)
	named.set_meta("to", 1.0)
	t.light(named, Color(1, .72, .34), 1.1, 4.0, Vector3(0, 0, .4))
	t.sfx("bell", .9, -7)
	t.shot(_flat(OAK.x - 3.4, OAK.z + .75, 1.66), named.global_position + Vector3(0, .02, -.12), 38)
	await t.wait(2.4)
	await t.say(Story4.T.name.slice(2), true)
	t.mark("ағаштағы ат")
	t.deep.stand(narin, _flat(OAK.x - 2.3, OAK.z - .55), _flat(OAK.x - 2.4, OAK.z + .9))
	t.shot(on_n + Vector3(.1, -.02, -.1), _flat(OAK.x - 2.3, OAK.z - .55, 1.58), 34)
	await t.say(Story4.T.rain)
	await t.say(Story4.T.late)
	t.mark("кешіктім")
	await t.fade(1.0, 1.0)
	await _sixth()

## Қақпадағы сөніп тұрған шам жанады
func _sixth() -> void:
	t.control = false
	held = false
	t.hero.extra = Callable()
	flame.visible = false
	var mid := gp(4.0, 0)
	t.w.folk.shut = Vector3(mid.x, mid.z, 20.0)
	_gate()
	for q in lamps:
		if q.i < 5:
			q.to = 1.0
	guard = t.mist.person("elf", gp(2.2, 2.2), gp(0, .2, 3))
	guard.extra = _watch.bind(guard)
	guard.rig.grip.L = 1.0
	spear = Node3D.new()
	t.add_child(spear)
	t.things.append(spear)
	t.thing(spear, "naiza")
	t.put(gp(9.0, 6.0), gp(0))
	t.w.day.hour = 17.6
	_show_lamp(5)
	await t.wait(1.6)
	t.fade(0.0, .8)
	await t.wait(1.5)
	_lit(5)
	await t.wait(1.8)
	t.shot(gp(.9, 1.0, 1.66), gp(2.2, 2.2, 1.66), 40)
	await t.say(Story4.T.on)
	t.shot(gp(15.5, 1.1, 1.75), gp(-6, 0, 4.4), 56)
	await t.wait(2.0)
	await t.fade(1.0, 1.0)

# ================================================================ 3. Мәңгі ағаштың түбі
const NEST := Vector2(-14166.5, -423)            # діңнің екі қырының арасындағы қойнау
# Үш түйін: [орны, ұяға дейінгі тамырдың иілген жерлері]
const KNOT := [[Vector2(-14139, -419), [Vector2(-14149, -422.5), Vector2(-14158, -420.5)]], [Vector2(-14147, -399), [Vector2(-14150, -409), Vector2(-14157, -418.5)]], [Vector2(-14155, -442), [Vector2(-14153.6, -434.5), Vector2(-14159.5, -427)]]]
const ELDER := [Vector2(-14167.5, -434), Vector2(-14163, -436.5), Vector2(-14158, -436)]
var veins := []
var eggn: Node3D
var egg_l: OmniLight3D
var egg_k := .5                                  # жұмыртқаның жылуы
var egg_shake := 0.0
var spears := []                                 # [түйіні, ұстаған элф]
var elders := []

func _v2(p: Vector2, y := 0.0) -> Vector3:
	return _flat(p.x, p.y, y)

func _front(i: int, far := 1.7) -> Vector3:      # түйіннің алды: ұядан сыртқа қараған жағы
	var d: Vector2 = (KNOT[i][0] - NEST).normalized()
	return _v2(KNOT[i][0] + d * far)

## Түйіннен ұяға дейін жатқан тамыр және соның үстімен жүгіретін жарық
func _vein(i: int) -> void:
	var c := Curve3D.new()
	var pts: Array = [KNOT[i][0]] + KNOT[i][1] + [NEST + ((KNOT[i][1][-1] - NEST) as Vector2).normalized() * .9]
	for j in pts.size():
		var a: Vector2 = pts[maxi(j - 1, 0)]
		var b: Vector2 = pts[mini(j + 1, pts.size() - 1)]
		var q := (b - a) * .17
		c.add_point(Vector3(pts[j].x, 0, pts[j].y), Vector3(-q.x, 0, -q.y), Vector3(q.x, 0, q.y))
	var len_ := c.get_baked_length()
	var n := int(len_ / .45)
	var path := PackedVector3Array()
	for j in n + 1:
		var s := len_ * j / n
		var p := c.sample_baked(s, true)
		var side := (c.sample_baked(minf(s + .2, len_)) - c.sample_baked(maxf(s - .2, 0.0))).normalized().cross(Vector3.UP)
		p += side * (sin(s * .9 + i) * .22 + sin(s * 2.3 + i * 2.0) * .07) * sin(PI * j / n)
		path.append(_flat(p.x, p.z, .03 + sin(s * 1.3 + i) * .04))
	var m := MeshInstance3D.new()
	m.mesh = _tube(path, func(u): return lerpf(.27, .17, u) + sin(u * len_ * 1.7) * .02, 10, 0.0)
	m.material_override = t.w.places.mat("zat").solid
	t.add_child(m)
	t.things.append(m)
	var g := MeshInstance3D.new()
	g.mesh = _tube(path, func(_u): return .075, 7, .23)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://world/tamyrnury.gdshader")
	mat.set_shader_parameter("len", len_)
	g.material_override = mat
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(g)
	t.things.append(g)
	var l: OmniLight3D = t.light(t, Color(1, .68, .30), 0.0, 7.0, path[0] + Vector3(0, .6, 0))
	t.things.append(l)
	var dir: Vector2 = (KNOT[i][0] - NEST).normalized()
	var deg := rad_to_deg(atan2(dir.x, dir.y))
	var kn: MeshInstance3D = t.deep.prop("tuiin", _v2(KNOT[i][0]), deg, "zat")
	var b := StaticBody3D.new()          # соғылатын пішіні дөңес: Ерен тамырлардың арасына қысылып қалмасын
	var bs := CollisionShape3D.new()
	bs.shape = kn.mesh.create_convex_shape(true, true)
	b.add_child(bs)
	kn.add_child(b)
	var j: MeshInstance3D = t.deep.prop("tuiinjaryq", _v2(KNOT[i][0]), deg, "zat")
	j.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var h: MeshInstance3D = t.halo(j, Vector3(0, .95, .30), 1.1)
	veins.append({path = path, mat = mat, k = 0.0, to = 0.0, len = len_, l = l, knot = j, halo = h, on = 0.0, call = false})

func _tube(path: PackedVector3Array, rad: Callable, n: int, up: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var ix := PackedInt32Array()
	var L := 0.0
	for i in path.size():
		var d := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var s := d.cross(Vector3.UP).normalized()
		var u := s.cross(d)
		var f := float(i) / (path.size() - 1)
		var r: float = rad.call(f)
		L += path[i].distance_to(path[i - 1]) if i else 0.0
		for j in n + 1:
			var a := TAU * j / n
			var o := s * cos(a) + u * sin(a)
			v.append(path[i] + Vector3(0, up, 0) + o * r)
			nn.append(o)
			uv.append(Vector2(a * .25, L) if up == 0.0 else Vector2(float(j) / n, f))
			col.append(Color(.48, .45, .41, 21.0 / 255.0))          # 21: қабық (build.gdshader)
	for i in path.size() - 1:
		for j in n:
			var a := i * (n + 1) + j
			ix.append_array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

func _roots(dt: float) -> void:
	for q in veins:
		if not is_instance_valid(q.l):
			continue
		q.k = move_toward(q.k, q.to, dt * 6.0 / q.len)
		q.mat.set_shader_parameter("k", q.k)
		var p: Vector3 = q.path[clampi(int(q.k * (q.path.size() - 1)), 0, q.path.size() - 1)]
		q.l.position = p + Vector3(0, .7, 0)
		q.l.light_energy = (2.4 if q.k < 1.0 else .9) * minf(q.k * 20.0, 1.0)
		q.on = move_toward(q.on, 1.0 if q.to > 0.0 else .45 + .35 * sin(t.time * 2.6) if q.call else 0.0, dt * 2.5)
		q.knot.visible = q.on > .03
		q.knot.transparency = 1.0 - clampf(q.on, 0.0, 1.0)
		q.halo.scale = Vector3.ONE * maxf(q.on, .02) * 1.1
	for q in spears:
		if is_instance_valid(q[0]) and is_instance_valid(q[1]):
			q[0].global_transform = Transform3D(Basis(Vector3.UP, q[1].global_rotation.y) * Basis(Vector3.FORWARD, q[2]), _fist(q[1], "L"))
	if eggn and is_instance_valid(eggn):
		egg_l.light_color = Color(.45, .70, 1.0).lerp(Color(1, .66, .36), smoothstep(.15, .5, egg_k))
		egg_l.light_energy = lerpf(.25, 1.7, egg_k) * (1.0 + sin(t.time * (1.5 + egg_k * 4.0)) * .25)
		egg_shake = move_toward(egg_shake, 0.0, dt * .5)
		eggn.rotation = Vector3(sin(t.time * 31.0) * .10 * egg_shake, 0, sin(t.time * 27.0 + 1.0) * .12 * egg_shake)

func _elder(_dt: float, m: WEren) -> void:       # қозғалмай отыр: тек көзі мен басы
	WTale._sit(m.rig, m._t * .35)
	m.rig.sk.position.y = .48 + .10 - m.rig.rest.hips.y
	m.rig.turn("neck", .16)
	for s in ["L", "R"]:
		m.rig.reach(s, Vector3(.17 if s == "L" else -.17, .66, -.42), .0)

func _spear_hold(_dt: float, m: WEren) -> void:
	m.rig.reach("L", Vector3(.34, 1.12, -.30), .0)
	m.rig.curl("L", 1.0)

func _armed(p: Vector3, look: Vector3, lean := 0.0) -> WEren:
	var m: WEren = t.mist.person("elf", p, look)
	m.extra = _spear_hold.bind(m)
	m.rig.grip.L = 1.0
	var n := Node3D.new()
	t.add_child(n)
	t.things.append(n)
	t.thing(n, "naiza")
	spears.append([n, m, lean])
	return m

func root() -> void:
	t.name2 = "Кіші балапан"          # қайта ойнағанда да аты қойылғанша аты жоқ
	t.w.day.hour = 17.3
	t.w.folk.shut = Vector3(-14152, -420, 40.0)
	var e := _v2(NEST)
	t.add_baby("shoulder")
	for i in 3:
		var m: WEren = t.mist.person(["qart1", "qart0", "qart1"][i], _v2(ELDER[i]), _v2(NEST + Vector2(5.5, 1)), [1.0, 1.0, .96][i])
		m.extra = _elder.bind(m)
		elders.append(m)
		t.deep.prop("qartoryn", _v2(ELDER[i]), rad_to_deg(m.yaw), "zat")
	var bird: MeshInstance3D = t.deep.hold(elders[1], "chest", "torgai", Vector3(.19, .245, -.01))
	bird.rotation.y = .5
	narin = t.mist.person("narin", _flat(-14157, -426), e)
	t.add_qyrau(_flat(-14155.5, -423.5), e)
	t.deep.add_tuime(_flat(-14156.5, -421), e)
	boy = t.mist.person("qaisar", _flat(-14154.5, -420.6), e)
	_carry_rod(boy)
	var nest: MeshInstance3D = t.deep.prop("tamyrua", e, -6.8, "zat")          # ашық жағы (+X) адамдарға қарайды
	var wall := StaticBody3D.new()
	var ring := CollisionShape3D.new()
	ring.shape = CylinderShape3D.new()
	ring.shape.radius = 1.05
	wall.add_child(ring)
	nest.add_child(wall)
	for i in 3:
		_vein(i)
	eggn = Node3D.new()
	t.add_child(eggn)
	t.things.append(eggn)
	eggn.global_position = e + Vector3(0, .60, 0)
	t._egg(eggn, .46)
	egg_l = t.light(eggn, Color(1, .56, .24), 1.0, 5.0, Vector3(.5, .5, 0))
	eggn.visible = false
	t.things.append(t.light(t, Color(1, .76, .46), 1.6, 15.0, e + Vector3(4, 4.5, -3)))          # қарттардың үстіндегі шам
	var b := Story4.BITS.toy as Array
	var doll := _flat(-14151.3, -407.5)
	t.deep.prop("elfqys", doll + Vector3(0, .05, 0), 110.0, "zat")
	t.bit(doll, b[0], b[1], b[2])
	t.press = Vector4(e.x + 2.0, e.y, e.z, 9.0)
	t.q_look = e + Vector3(0, .8, 0)
	t.put(_flat(-14157.5, -423.2), e)
	var st: String = t.w.args.get("stage", "")
	if st == "":
		await _under()
	eggn.visible = true
	if st in ["", "knots"]:
		for i in 2:
			await _tell(i)
	if st in ["", "knots", "halt"]:
		await _halt()
	await _born()

func _under() -> void:
	var c := _flat(-14128, -408)
	for q in [[t.qyrau, 1.6, 1.2], [t.deep.tuime, .2, 2.0], [boy, -1.5, 1.6], [narin, 2.9, .2]]:
		_stay(q[0], _flat(c.x + q[2], c.z + q[1]), _flat(-14200, -402))
	t.put(c, _flat(-14200, -402))
	t.q_look = Vector3(-14200, 120, -402)
	t.shot(_flat(-14052, -352, 9.0), Vector3(-14200, 172, -402), 62)
	t.fade(0.0, 1.5)
	await t.frame
	t.shot(_flat(-14066, -360, 7.0), Vector3(-14200, 168, -402), 62, .18)
	t.sfx("lull", .8, -7)
	await t.wait(4.0)
	t.shot(_flat(-14119.5, -404.5, 1.35), _flat(-14170, -409, 19.0), 56)
	await t.wait(1.4)
	await t.say(Story4.T.under)
	t.mark("ағаштың түбі")
	await t.fade(1.0, .5)
	var e := _v2(NEST)
	var k := _v2(ELDER[1])
	_stay(narin, _flat(-14161.6, -430.2), k)
	_stay(t.qyrau, _flat(-14157.2, -428.6), k)
	_stay(t.deep.tuime, _flat(-14159.0, -428.2), k)
	_stay(boy, _flat(-14155.8, -430.0), k)
	t.put(_flat(-14160.4, -430.8), k)
	t.q_look = k + Vector3(0, 1.2, 0)
	t.shot(_flat(-14157.0, -426.4, 2.0), _v2(ELDER[1], 1.0), 50)
	t.fade(0.0, .6)
	await t.wait(1.8)
	await t.say(Story4.T.elders)
	t.mark("қарттар")
	_stay(narin, _flat(-14161.6, -430.2), _flat(-14160.4, -430.8))          # Еренге бұрылып, сыбырлап айтады
	t.q_look = _flat(-14161.6, -430.2, 1.7)
	t.shot(_flat(-14159.7, -430.15, 1.66), _flat(-14161.6, -430.2, 1.66), 40)
	await t.say(Story4.T.wink)
	await t.fade(1.0, .4)
	_stay(narin, _flat(-14163.2, -425.0), e)
	_stay(t.qyrau, _flat(-14161.6, -423.0), e)
	_stay(t.deep.tuime, _flat(-14162.2, -421.4), e)
	_stay(boy, _flat(-14160.8, -420.4), e)
	t.put(_flat(-14163.6, -422.6), e)
	t.q_look = e + Vector3(0, .8, 0)
	eggn.visible = true
	t.shot(_flat(-14163.9, -420.6, 1.9), e + Vector3(.3, .7, 0), 46)
	t.sfx("step", .8, -8)
	t.fade(0.0, .5)
	await t.wait(1.7)
	await t.say(Story4.T.nest)
	t.mark("ұя")

func _near_nest() -> bool:
	return WTale.flat(t.hero.global_position - _v2(NEST)).length() < 6.5

## Бір тамырға бір әңгіме айтады, сосын жарықпен жарысып ұяға жүгіреді
func _tell(i: int) -> void:
	t.free_hands()
	t.aim("root")
	veins[i].call = true
	var at_ := _front(i)
	while true:
		t.way = at_
		var ok := WTale.flat(t.hero.global_position - at_).length() < 1.9
		t.hint("E   әңгіме айту" if ok else "")
		if ok and t.used:
			t.used = false
			break
		await t.frame
	t.hint("")
	t.control = false
	t.aim("")
	var k := _v2(KNOT[i][0])
	var f := (at_ - k).normalized()
	var r := f.cross(Vector3.UP)
	t.put(at_, k)
	t.shot(at_ + f * .55 + r * 1.75 + Vector3(0, 1.55, 0), k.lerp(at_, .62) + Vector3(0, 1.32, 0), 46)
	await t.wait(.6)
	t.ui.ask(Story4.TALE[i].map(func(x): return x[0]))
	var n: int = await t.ui.done
	await t.say(Story4.TALE[i][n][1])
	t.sfx("bell", 1.25 - i * .15, -8)
	veins[i].to = 1.0
	t.mark("әңгіме %d" % (i + 1))
	t.free_hands()
	t.aim("run")
	var late := 0.0
	while veins[i].k < 1.0 or not _near_nest() and late < 14.0:
		var by := WTale.flat(t.hero.global_position - k)
		t.way = k + r * 4.4 if by.dot(f) > -.6 and by.length() < 4.2 else _v2(NEST + Vector2(4.2, .6))          # түйінді айналып өтеді
		if veins[i].k >= 1.0:
			late += t.get_process_delta_time()
		await t.frame
	t.sfx("beat", 1.2 + i * .1, -4)
	egg_shake = 1.0
	egg_k = .65 + .15 * i
	if i == 0:
		t.chat(Story4.T.knock)
	else:
		t.sfx("ice", 1.6, -8)
	t.mark("жарық жетті %d" % (i + 1))
	await t.wait(1.6)

func _halt() -> void:
	t.w.day.hour = 17.6
	t.free_hands()
	t.aim("root")
	veins[2].call = true
	var at_ := _front(2)
	var k := _v2(KNOT[2][0])
	var f := (at_ - k).normalized()
	var r := f.cross(Vector3.UP)
	var bend := _flat(-14152.4, -434.0)          # қарттарды айналып, тамырдың бойымен барады
	while WTale.flat(t.hero.global_position - at_).length() > 4.6:
		t.way = bend if t.hero.global_position.z > -433.0 else at_
		await t.frame
	t.control = false
	t.aim("")
	t.sfx("metal", .8, -4)
	await t.fade(1.0, .25)
	# Екі күзетші найзасын айқастырады, қарт орнынан тұрған
	var g0 := _armed(k + f * 1.35 + r * .62, at_ + f * 3.0, .34)
	_armed(k + f * 1.35 - r * 1.05, at_ + f * 3.0, -.52)
	var old: WEren = elders[1]
	old.extra = Callable()
	old.rig.sk.position.y = 0.0
	t.deep.stand(old, k + f * 2.3 - r * 1.9, k + f * 4.4)
	t.put(k + f * 4.4 + r * .1, k)
	_stay(t.qyrau, k + f * 5.2 + r * 1.3, k)
	_stay(t.deep.tuime, k + f * 5.6 - r * .9, k)
	_stay(boy, k + f * 6.4 + r * .3, k)
	_stay(narin, k + f * 5.0 - r * 2.3, k)
	t.q_look = k + Vector3(0, 1.2, 0)
	t.shot(k + f * 6.9 + r * 2.1 + Vector3(0, 1.95, 0), k + f * 1.6 + Vector3(0, 1.25, 0), 50)
	t.fade(0.0, .25)
	await t.wait(1.1)
	await t.say(Story4.T.halt.slice(0, 1))
	t.mark("тоқта")
	egg_k = .0
	t.shot(_v2(NEST + Vector2(2.5, 1.0), 1.45), eggn.global_position, 36)
	t.sfx("ice", .7, -6)
	await t.wait(1.9)
	t.shot(k + f * 2.6 + r * .9 + Vector3(0, 1.62, 0), k + f * 4.6 + Vector3(0, 1.5, 0), 48)
	await t.say(Story4.T.halt.slice(1))
	# «Қазір»
	t.shot(k + f * 3.4 - r * 3.3 + Vector3(0, 1.62, 0), k + f * 5.0 - r * 2.3 + Vector3(0, 1.56, 0), 38)
	await t.wait(.5)
	await t.say(Story4.T.now.slice(0, 1))
	t.mark("қазір")
	_stay(narin, k + f * 3.5 - r * 1.1, old.global_position)
	t.shot(k + f * 4.3 - r * 2.9 + Vector3(0, 1.66, 0), k + f * 2.9 - r * 1.5 + Vector3(0, 1.55, 0), 44)
	await t.say(Story4.T.now.slice(1))
	await t.fade(1.0, .35)
	t.deep.stand(old, k + f * 3.0 - r * 2.4, k)
	t.deep.stand(g0, k + f * 2.4 + r * 2.2, k)
	var g1: WEren = spears[1][1]
	t.deep.stand(g1, k + f * 1.0 - r * 2.9, k)
	spears[0][2] = 0.0
	spears[1][2] = 0.0
	_stay(narin, at_, k)
	t.q_look = narin.global_position + Vector3(0, 1.4, 0)
	t.shot(at_ + f * .4 + r * 1.6 + Vector3(0, 1.58, 0), k.lerp(at_, .75) + Vector3(0, 1.40, 0), 42)
	t.fade(0.0, .4)
	await t.wait(.6)
	await t.say(Story4.T.told)
	t.mark("Сәуленің әңгімесі")
	veins[2].to = 1.0
	t.sfx("bell", .8, -4)
	t.sfx("lull", 1.0, -5)
	for q in range(0, 3):
		Kit.sparks(t, Color(1, .78, .40), 60, 5.0, .035, {speed = 1.2, area = Vector3(16, 1.5, 16), gravity = Vector3(0, .35, 0)}).position = _flat(-14160 + q * 12, -420, 1.0)
	t.shot(_flat(-14139, -424, 2.2), _flat(-14160, -427, 1.6), 54)
	await t.wait(2.3)
	t.shot(_flat(-14136, -420, 2.6), Vector3(-14186, 118, -415), 64, .5)
	await t.wait(2.4)

func _born() -> void:
	t.control = false
	await t.fade(1.0, .4)
	for q in veins:
		q.to = 1.0
		q.k = maxf(q.k, .999)
	egg_k = 1.0
	t.w.day.hour = 17.7
	var e := _v2(NEST)
	var d := Vector3(1, 0, .12).normalized()          # ұядан сыртқа
	var r := d.cross(Vector3.UP)
	t.put(e + d * 3.0, e)
	_stay(narin, e + d * 3.3 + r * 1.5, e)
	_stay(t.qyrau, e + d * 3.9 - r * 1.2, e)
	_stay(t.deep.tuime, e + d * 3.5 - r * 2.2, e)
	_stay(boy, e + d * 4.5 + r * .5, e)
	t.q_look = e + Vector3(0, .8, 0)
	var cam := e + d * 1.75 + r * 1.35 + Vector3(0, 1.30, 0)
	t.shot(cam, e + Vector3(0, .66, 0), 40)
	t.fade(0.0, .5)
	for i in 4:
		await t.wait(.8 - i * .1)
		t.sfx("ice", 1.5 + i * .12)
		egg_shake = 1.0
		Kit.burst(t, eggn.global_position, Color("c9d4de"), 8, 1.6, .02)
	await t.wait(.45)
	t.sfx("ice", 1.1)
	Kit.burst(t, eggn.global_position, Color("c9d4de"), 40, 3.2, .035)
	eggn.visible = false
	t.add_kid("ground")
	t.kid_spot = e + Vector3(0, .36, 0)
	t.kid.rotation.y = atan2(-d.x, -d.z)
	t.kid_look = t.hero
	t.things.append(t.light(t, Color(.92, .95, 1.0), 1.5, 2.4, e + d * 1.0 - r * .9 + Vector3(0, 1.5, 0)))          # балапанның беті мен көзі көрінсін
	t.mark("екінші балапан")
	t.sfx("chirp", 1.0, -6)
	t.shot(e + d * 1.10 - r * .44 + Vector3(0, 1.30, 0), e + d * .06 + Vector3(0, .66, 0), 40)          # тамырлардың ашық жағы
	t.cine.keep = t.kid
	await t.wait(2.6)
	await t.say(Story4.T.hatch)
	await t.say(Story4.T.kin)
	t.shot(e + d * 1.10 - r * .44 + Vector3(0, 1.30, 0), e + d * .06 + Vector3(0, .66, 0), 40)          # тамырлардың ашық жағы
	t.cine.keep = t.kid
	t.ui.ask(Story4.NAME2.duplicate())
	var i: int = await t.ui.done
	t.name2 = Story4.NAME2[i]
	t._store("root")
	await t.say(Story4.NAMED[t.name2])
	t.mark("аты қойылды")
	await t.fade(1.0, .6)
	# Өшірілген ат
	t.add_kid_to_shoulder()
	var from := _flat(-14160, -428.5, 1.72)
	var hit: Dictionary = t.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3(-26, 0, 0), 1))
	var n := WTale.flat(hit.normal).normalized() if hit else Vector3(1, 0, 0)
	if n.x < 0.0:
		n = -n
	var p: Vector3 = hit.position if hit else from + Vector3(-12, 0, 0)
	var mark_ := Node3D.new()
	t.add_child(mark_)
	t.things.append(mark_)
	mark_.global_transform = Transform3D(Basis(Vector3.UP, atan2(n.x, n.z)), p + n * .03)
	t.thing(mark_, "oshken")
	t.things.append(t.light(t, Color(1, .80, .52), 1.3, 5.0, p + n * 1.6 + Vector3(0, .8, 0)))
	var s := n.cross(Vector3.UP)
	t.put(_flat(p.x + n.x * 1.5 - s.x * .7, p.z + n.z * 1.5 - s.z * .7), p)
	_stay(narin, _flat(p.x + n.x * 1.15 + s.x * .8, p.z + n.z * 1.15 + s.z * .8), p)
	t.q_look = p
	t.shot(p + n * 3.1 + s * .5 + Vector3(0, .25, 0), p, 42)
	t.fade(0.0, .7)
	await t.wait(1.4)
	await t.say(Story4.T.erased.slice(0, 1), true)
	await t.say(Story4.T.erased.slice(1))
	t.mark("өшірілген ат")
	await t.fade(1.0, 1.0)

# ================================================================ 4. Шабыс
# Ағаштан теңіз жарына дейінгі соқпақ: жердің ең жатық жерімен
const TRAIL := [[-14136, -520], [-14154, -536], [-14174, -558], [-14184, -594], [-14152, -632], [-14102, -645], [-14050, -655], [-14008, -656], [-13960, -665], [-13900, -684], [-13846, -698], [-13796, -692], [-13742, -676], [-13696, -675], [-13648, -686],
	[-13592, -714], [-13546, -752], [-13510, -786], [-13476, -812], [-13441, -828]]
const SAFE := [0.0, 300.0, 610.0]                  # жеңілсе, осы метрден қайта бастайды
const LOGS := [132.0, 318.0, 480.0, 655.0, 800.0]  # ағаш құлайтын жерлер
const LAND := Vector2(1, -.14)                     # жардан теңізге қарай
var line: Curve3D
var line_l := 0.0
var line_k: ShaderMaterial
var chase := []                                    # {f: виверн, p: сапта тұрған орны, s: күйі, t}
var bombs := []                                    # {p, t, ring, ball, by}
var flames := []                                   # [жанып жатқан жер, өшетін уақыты, жарығы]
var logs := []                                     # {m, n, k, done}
var fires := []                                    # жолдың шетіндегі өрт
var fire_ls := []
var embers: CPUParticles3D
var lead: Node3D
var power := 1.0
var ride_m := 0.0
var air := {}                                      # теңіз үстімен ұшқан кезі: {p, d, v}

func _line() -> void:
	line = Curve3D.new()
	for i in TRAIL.size():
		var a := Vector2(TRAIL[maxi(i - 1, 0)][0], TRAIL[maxi(i - 1, 0)][1])
		var b := Vector2(TRAIL[mini(i + 1, TRAIL.size() - 1)][0], TRAIL[mini(i + 1, TRAIL.size() - 1)][1])
		var q := (b - a) / 6.0
		line.add_point(Vector3(TRAIL[i][0], 0, TRAIL[i][1]), Vector3(-q.x, 0, -q.y), Vector3(q.x, 0, q.y))
	line_l = line.get_baked_length()

## Соқпақтың m-ші метрі, side оң жаққа қарай
func rp(m: float, side := 0.0, y := 0.0) -> Vector3:
	var p := line.sample_baked(clampf(m, 0.0, line_l))
	p += _rd(m).cross(Vector3.UP) * side
	return _flat(p.x, p.z, y)

func _rd(m: float) -> Vector3:
	return (line.sample_baked(clampf(m + 2.0, 0.0, line_l)) - line.sample_baked(clampf(m - 2.0, 0.0, line_l))).normalized()

func _side_of(p: Vector3, m: float) -> float:
	return WTale.flat(p - rp(m)).dot(_rd(m).cross(Vector3.UP))

func ride() -> void:
	t.w.day.hour = 17.72
	t.w.folk.shut = Vector3(-14136, -520, 40.0)
	_line()
	var clear_ := []
	for i in int(line_l / 9.0) + 1:
		var p := rp(i * 9.0)
		clear_.append([p, 7.5 if i * 9.0 < line_l - 40.0 else 11.0])
	open(clear_)
	_glow_road()
	t.add_baby("shoulder")
	t.add_kid("shoulder")
	t.w.me.jumps = false
	if t.w.args.get("stage", "") in ["", "horn"]:
		await _horn()
	t.w.me.bound = true
	if t.w.args.get("stage", "") == "sea":          # суретке: бірден теңіз үсті
		_wyverns()
		var d := _rd(line_l)
		t.w.me.ride_at(rp(line_l - 4.0), atan2(-d.x, -d.z))
		t.w.day.hour = 17.94
		t.fade(0.0, .3)
	else:
		await _gallop()
	await _over_sea()
	t.w.me.bound = false

func _horn() -> void:
	var c := rp(4.0)
	var d := _rd(4.0)
	var r := d.cross(Vector3.UP)
	t.put(c, c + r * 4.0)
	guard = _armed(c + r * 2.5 - d * .4, c)
	var old: WEren = t.mist.person("qart0", c + r * 2.3 + d * 1.5, c)
	narin = t.mist.person("narin", c + r * 1.2 + d * 2.9, c + r * .8)
	t.add_qyrau(c - d * 1.9 + r * .9, c + r * 1.2)
	t.deep.add_tuime(c + d * 2.3 - r * .5, c + r * 1.2)
	boy = t.mist.person("qaisar", c - d * 1.2 - r * .9, c + r * 1.2)
	_carry_rod(boy)
	t.add_pyraq(rp(13.0, -3.4), rp(40.0))
	t.q_look = c + r * 2.0 + Vector3(0, 1.4, 0)
	t.sfx("horn", .8, -2)
	t.shot(c - r * 3.6 - d * 2.6 + Vector3(0, 1.9, 0), c + r * 1.0 + d * .4 + Vector3(0, 1.25, 0), 52)
	t.fade(0.0, .6)
	await t.wait(1.9)
	await t.say(Story4.T.horn)
	t.mark("мүйіз")
	await t.say(Story4.T.join)
	t.mark("Нәрін қосылды")
	t.q_look = c + Vector3(0, 1.5, 0)
	await t.say(Story4.T.split)
	t.mark("бөлінді")
	await t.fade(1.0, .5)
	for m in t.mist.crew + [t.qyrau, t.deep.tuime, t.pyraq]:
		if is_instance_valid(m):
			m.visible = false
	for q in spears:
		q[0].visible = false
	if rod and is_instance_valid(rod):
		rod.visible = false

## Ағаш жол көрсетеді: жерде алтын тамыр жүгіріп отырады
func _glow_road() -> void:
	var path := PackedVector3Array()
	var n := int(line_l / 1.1)
	for i in n + 1:
		var m := line_l * i / n
		path.append(rp(m, sin(m * .21) * .5 + sin(m * .057 + 1.0) * .8))
	var g := MeshInstance3D.new()
	g.mesh = _tube(path, func(_u): return .085, 6, .15)
	line_k = ShaderMaterial.new()
	line_k.shader = load("res://world/tamyrnury.gdshader")
	line_k.set_shader_parameter("len", line_l)
	line_k.set_shader_parameter("k", 0.0)
	line_k.set_shader_parameter("tint", Vector3(.95, .36, .045))
	g.material_override = line_k
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(g)
	t.things.append(g)
	lead = Node3D.new()                                  # алда ұшып отыратын алтын от
	t.add_child(lead)
	t.things.append(lead)
	t.halo(lead, Vector3.ZERO, 1.6)
	t.light(lead, Color(1, .74, .36), 2.6, 13.0)
	Kit.sparks(lead, Color(1, .80, .42), 40, 1.6, .035, {speed = .8, radius = .3, gravity = Vector3(0, .2, 0)})
	# Виверндер өртеп кеткен жерлер: жолдың екі жағында
	for i in 13:
		var m := 120.0 + i * 61.0
		if m > line_l - 70.0:
			break
		for e in 2:
			var h := Node3D.new()
			t.add_child(h)
			t.things.append(h)
			var sd := (1.0 if (i + e) % 2 else -1.0) * (9.0 + fmod(i * 3.7 + e * 2.1, 5.0))
			h.global_position = rp(m + e * 7.0, sd)
			var big := 1.5 + fmod(i * 1.3 + e, 1.1)
			var mm: MultiMesh = t.blaze(h, 14, big, big * .12)
			_cool(h, 1.0)
			for j in 14:          # бұтаның басы биік, айналасында аласа тілдер шашылып жатады
				var a := j * 2.4 + i
				var o := Vector3(cos(a), 0, sin(a) * .7) * sqrt(j / 14.0) * 2.9
				var s_ := big * (1.0 - .62 * sqrt(j / 14.0)) * (.62 + .5 * fmod(j * .618 + i * .37, 1.0))
				o.y = t.g.height(h.position.x + o.x, h.position.z + o.z) - h.position.y + s_ * .12 - big * .12
				mm.set_instance_transform(j, Transform3D(Basis(), o))
				mm.set_instance_custom_data(j, Color(0, s_, .5, .2))
			fires.append(h)
	for i in 3:
		fire_ls.append(t.light(t, Color(1, .46, .16), 0.0, 19.0))
		t.things.append(fire_ls[-1])
	embers = Kit.sparks(t, Color(1, .52, .16), 70, 2.6, .030, {speed = 1.4, area = Vector3(16, 4, 16), gravity = Vector3(.6, .7, 0)})
	t.things.append(embers)

func _cool(n: Node3D, k: float) -> void:          # күндізгі жарықта қабаттасқан жалын аппақ болып кетеді: өрттің өз шейдері бар
	for c in n.get_children():
		if c is MultiMeshInstance3D:
			c.material_override.shader = load("res://world/ort.gdshader")
			c.material_override.set_shader_parameter("gain", k)

## Алтын от жолды бастап отырады, өрттің шамдары ең жақын үш отта тұрады
func _lit_road(dt: float, p: Vector3) -> void:
	var m := minf(ride_m + 26.0 + sin(t.time * 1.3) * 3.0, line_l - 1.0)
	lead.global_position = lead.global_position.lerp(rp(m, sin(t.time * 2.1) * .8, 1.3 + sin(t.time * 3.0) * .25), 1.0 - exp(-dt * 5.0))
	lead.visible = ride_m < line_l - 20.0
	var q := rp(minf(ride_m + 7.0, line_l))
	t.press = Vector4(q.x, q.y, q.z, 12.0)
	var near := fires.filter(func(n): return n.global_position.distance_to(p) < 75.0)
	near.sort_custom(func(a, b): return a.global_position.distance_to(p) < b.global_position.distance_to(p))
	for i in 3:
		var l: OmniLight3D = fire_ls[i]
		if i < near.size():
			l.global_position = near[i].global_position + Vector3(0, 1.9, 0)
			l.light_energy = 4.2 * (1.0 + sin(t.time * 14.0 + i * 2.0) * .10) * smoothstep(75.0, 45.0, near[i].global_position.distance_to(p))
		else:
			l.light_energy = 0.0
	embers.global_position = p + Vector3(0, 3.0, 0)
	embers.emitting = near.size() > 0

func _wyverns() -> void:
	for i in 6:
		var f := WFoe.new()
		t.add_child(f)
		t.things.append(f)
		f.begin(t, rp(0.0), 20.0, false, 1.0 if i else 1.25)
		chase.append({f = f, s = "fly", t = 0.0, side = [-10.0, 9.0, -4.0, 15.0, -17.0, 3.0][i], back = [26.0, 31.0, 40.0, 42.0, 45.0, 54.0][i], up = [13.0, 15.0, 19.0, 12.0, 16.0, 22.0][i]})

func _gallop() -> void:
	_wyverns()
	for m in LOGS:
		_log(m, LOGS.find(m))
	var s: WSteed = null
	var stage: String = t.w.args.get("stage", "")
	var from: float = 800.0 if stage == "cliff" else 0.0
	var next := 0.0
	var turn := 0
	var said := {}
	power = 1.0
	t.ui.meter = {t = "Пырақтың күші", k = 1.0, bad = false}
	while true:                                          # жеңілсе, жақын белгіден қайта
		var d0 := _rd(from + 2.0)
		t.w.me.ride_at(rp(from + 2.0), atan2(-d0.x, -d0.z))
		s = t.w.me.steed
		s.sp = 5.0
		ride_m = from + 2.0
		for q in chase:
			q.s = "fly"
			q.f.position = rp(maxf(ride_m - q.back - 40.0, 0.0), q.side, q.up + 14.0)
		for q in logs:
			q.k = 0.0 if q.m > from + 20.0 else 1.0
			q.done = q.m <= from + 20.0
		_douse()
		next = t.time + 4.5
		t.free_hands()
		t.w.me.look = Vector2(atan2(-d0.x, -d0.z), -.12)
		t.aim("ride")
		t.fade(0.0, .6)
		t.sfx("neigh", 1.0, -4)
		if not said.has("start"):
			said.start = true
			t.chat(Story4.RIDE.start)
			t.toast("W мен Shift: шабу.  Тышқан: бұрылу.  Бос орын: секіру", 7.0)
		var fell := false
		while true:
			await t.frame
			var dt: float = minf(t.get_process_delta_time(), .05)
			var p := s.position
			ride_m = _nearest(p, ride_m)
			var side := _side_of(p, ride_m)
			if t.bot:
				_bot_ride(s, side)
			line_k.set_shader_parameter("k", move_toward(float(line_k.get_shader_parameter("k")), minf(ride_m + 70.0, line_l) / line_l, dt * 60.0 / line_l))
			_lit_road(dt, p)
			power = clampf(power + dt * .035, 0.0, 1.0)
			t.ui.meter = {t = "Пырақтың күші", k = power, bad = power < .36}
			t.w.day.hour = lerpf(17.72, 17.94, ride_m / line_l)
			# Шабуыл: кезегі келген виверн алға шығып, от тастайды
			if t.time > next and ride_m < line_l - 95.0 and ride_m > 24.0:
				next = t.time + lerpf(3.3, 2.1, ride_m / line_l)
				_attack(s, turn, side)
				turn += 1
			for q in logs:
				var gap: float = q.m - ride_m
				if q.k <= 0.0 and gap < 15.0 + s.sp * 2.3:
					q.k = .001
					t.sfx("stone", .7, -3)
					if not t.ui.chat.visible or not said.has("log"):
						said.log = true
						t.chat(Story4.RIDE.log)
				if not q.done and gap < .6:
					q.done = true
					if s.position.y - t.g.height(p.x, p.z) < .55 and absf(side) < 4.9 and q.k > .6:
						_struck(s, .22, .42)
						t.sfx("stone", 1.3)
						t.mark("ағашқа соғылды")
					elif not s.on_ground:
						t.mark("секірді")
			if line_l - ride_m < 62.0 and not said.has("cliff"):
				said.cliff = true
				t.aim("jump")
				t.chat(Story4.RIDE.cliff)
				t.mark("жар")
			if absf(side) > 42.0:
				fell = true
			if power <= 0.0 or fell:
				break
			if s.position.y < 1.0 and ride_m > line_l - 60.0 and t.g.height(p.x, p.z) < 1.5:          # қалықтамай, суға түсіп кетті
				fell = true
				break
			if not s.on_ground and ride_m > line_l - 14.0 and t.g.height(p.x, p.z) < 2.0:
				var far := WTale.flat(p - rp(line_l)).length()
				if far > 46.0:
					t.mark("қалықтады")
					t.aim("")
					t.ui.meter = {}
					return
		t.mark("lost")
		t.control = false
		await t.fade(1.0, .6)
		for q in SAFE:
			if q <= ride_m + 1.0:
				from = q
		if fell and ride_m > line_l - 90.0:
			from = line_l - 125.0
			said.erase("cliff")
			t.toast("Жардан секіргенде бос орынды ұстап тұр: Пырақ қалықтайды", 5.0)
		else:
			t.toast("Қызыл шеңберден алыс бұрыл. Алтын тамыр жол көрсетеді", 5.0)
		power = 1.0

func _nearest(p: Vector3, was: float) -> float:
	var b := 1e9
	var o := was
	var m := maxf(was - 14.0, 0.0)
	while m < minf(was + 18.0, line_l):
		var q := line.sample_baked(m)
		var d := Vector2(q.x - p.x, q.z - p.z).length()
		if d < b:
			b = d
			o = m
		m += .5
	return o

func _struck(s: WSteed, hurt: float, slow_: float) -> void:
	power = maxf(power - hurt, 0.0)
	s.sp *= slow_
	s.hoof.dip = .22
	t.w.me.shake = 1.0
	t.ui.hurt = .8
	t.sfx("neigh", 1.15, -5)

func _attack(s: WSteed, n: int, side: float) -> void:
	var fly := 1.55                                      # от жерге түскенше
	var v := s.sp
	var m := minf(ride_m + v * fly + 2.0, line_l - 30.0)
	var aim_ := side + (randf_range(-1.5, 1.5) if randf() < .7 else randf_range(-4.5, 4.5))
	var at_ := rp(m, clampf(aim_, -6.0, 6.0))
	if v < 4.0:                                          # тоқтап тұрса, дәл өзіне
		at_ = _flat(s.position.x, s.position.z)
	var q: Dictionary = chase[n % chase.size()]
	q.s = "dive"
	q.t = 0.0
	q.m = m
	q.to = clampf(aim_, -6.0, 6.0)
	var ring := MeshInstance3D.new()
	ring.mesh = _ring_mesh(at_, 2.6)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(1, .22, .06, .0)
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(ring)
	t.things.append(ring)
	bombs.append({p = at_, t = 0.0, full = fly, ring = ring, mat = mat, by = q, ball = null})
	if n % 2 == 0 and not t.ui.chat.visible:
		var l: float = WTale.flat(at_ - s.position).dot(s.fwd().cross(Vector3.UP))
		if absf(l) > .5:
			t.chat(Story4.RIDE.right if l > 0.0 else Story4.RIDE.left)

## Оттың түсетін жерін көрсететін шеңбер: жердің бетімен жатады
func _ring_mesh(c: Vector3, r: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := [[0.0, .05], [r * .72, .12], [r * .90, 1.0], [r, .9], [r * 1.10, 0.0]]
	for q in rows:
		for i in 33:
			var a := TAU * i / 32.0
			st.set_color(Color(1, 1, 1, q[1]))
			st.add_vertex(_flat(c.x + cos(a) * q[0], c.z + sin(a) * q[0], .12))
	for j in rows.size() - 1:
		for i in 32:
			var a := j * 33 + i
			for e in [a, a + 33, a + 1, a + 1, a + 33, a + 34]:
				st.add_index(e)
	return st.commit()

func _chase(dt: float) -> void:
	if chase.is_empty() or line == null:
		return
	var s: WSteed = t.w.me.steed
	for i in chase.size():
		var q: Dictionary = chase[i]
		var f: WFoe = q.f
		if not is_instance_valid(f) or not is_instance_valid(s):
			continue
		q.t += dt
		f.t += dt
		f.c = q.t
		var base := rp(ride_m) if air.is_empty() else s.position
		var d := _rd(ride_m) if air.is_empty() else (air.d as Vector3)
		var r := d.cross(Vector3.UP)
		var p: Vector3 = base - d * (q.back + sin(t.time * .6 + i * 2.0) * 3.0) + r * (q.side + sin(t.time * .8 + i) * 2.5)
		p.y = maxf(t.g.height(p.x, p.z), base.y - 6.0) + q.up + sin(t.time * 1.1 + i * 1.7) * 1.6
		if q.s == "dive":                                # алға шығып, төмендеп өтеді
			var u: float = q.t / 1.1
			var b := rp(q.m, q.to) + Vector3(0, 8.5, 0)
			p = p.lerp(b, smoothstep(0.0, 1.0, u)) if u < 1.0 else b + d * (q.t - 1.1) * 16.0 + Vector3(0, (q.t - 1.1) * 7.0, 0)
			if q.t > 2.6:
				q.s = "fly"
				q.t = 0.0
		if q.s == "gone":
			p = f.position + (d * 7.0 + r * (9.0 if q.side > 0.0 else -9.0) + Vector3(0, 3.0, 0)) * dt
		var was := f.position
		f.position = f.position.lerp(p, 1.0 - exp(-dt * (6.5 if q.s == "dive" else 2.6))) if q.s != "gone" else p
		var v := (f.position - was) / maxf(dt, .001)
		if v.length() > 2.0:
			var to := atan2(-v.x, -v.z)
			f.rotation.z = lerpf(f.rotation.z, clampf(wrapf(to - f.rotation.y, -PI, PI) * 1.2, -.7, .7), 1.0 - exp(-dt * 4.0))
			f.rotation.y = lerp_angle(f.rotation.y, to, 1.0 - exp(-dt * 5.0))
			f.rotation.x = lerpf(f.rotation.x, clampf(v.y * .035, -.6, .35), 1.0 - exp(-dt * 4.0))
		f.ph += dt * TAU * (1.35 if q.s != "dive" else .7)
		f.flap = lerpf(f.flap, 1.0 if q.s != "dive" else .35, 1.0 - exp(-dt * 4.0))
		f._pose_air()
		f.rig.turn("jaw", .75 * smoothstep(.55, .85, q.t) * (1.0 - smoothstep(1.2, 1.5, q.t)) if q.s == "dive" else .0)
		f.rig.flush(1.0 - exp(-dt * 10.0))

func _bombs(dt: float) -> void:
	var s: WSteed = t.w.me.steed
	for b in bombs.duplicate():
		b.t += dt
		var k: float = b.t / b.full
		if is_instance_valid(b.ring):
			b.mat.albedo_color.a = (.35 + .65 * k) * (.75 + .25 * sin(t.time * 26.0))
		if b.ball == null and k > .48:                   # виверн от шашты
			var n := Node3D.new()
			t.add_child(n)
			t.things.append(n)
			n.global_position = b.by.f.rig.at("head").origin if is_instance_valid(b.by.f) else b.p + Vector3(0, 9, 0)
			b.ball = n
			b.a = n.global_position
			t.blaze(n, 3, .95)
			_cool(n, 1.25)
			t.light(n, Color(1, .50, .18), 3.4, 13.0)
			t.halo(n, Vector3.ZERO, 2.0)
			t.sfx("flame", 1.1, -3)
		if b.ball:
			var u := clampf((k - .48) / .52, 0.0, 1.0)
			b.ball.global_position = (b.a as Vector3).lerp(b.p, u) + Vector3(0, sin(u * PI) * .8, 0)
		if k >= 1.0:
			bombs.erase(b)
			if is_instance_valid(b.ring):
				b.ring.queue_free()
			if b.ball:
				b.ball.queue_free()
			_burst(b.p)
			if is_instance_valid(s) and air.is_empty():
				var d := WTale.flat(s.position - b.p).length()
				if d < 3.0 and s.position.y - b.p.y < 2.4:
					_struck(s, .34, .5)
					t.mark("от тиді")
					t.chat(Story4.RIDE.hit)
				else:
					t.w.me.shake = maxf(t.w.me.shake, .7 * clampf(1.0 - d / 16.0, 0.0, 1.0))
					if randf() < .25 and not t.ui.chat.visible:
						t.chat(Story4.RIDE.past)
	for q in flames.duplicate():
		q[3] -= dt
		var k2 := clampf(q[3] / 1.2, 0.0, 1.0)
		for i in 5:
			(q[1] as MultiMesh).set_instance_custom_data(i, Color(0, (1.15 if i == 0 else .8) * k2, .5, .2))
		q[2].light_energy = 3.0 * k2 * (1.0 + sin(t.time * 19.0 + q[3]) * .12)
		if q[3] <= 0.0:
			flames.erase(q)
			q[0].queue_free()
	for q in logs:
		if q.k > 0.0 and q.k < 1.0:
			q.k = minf(q.k + dt * (.35 + q.k * 2.4), 1.0)
			if q.k >= 1.0:
				t.sfx("slam", .8, -2)
				t.w.me.shake = maxf(t.w.me.shake, .6)
				for i in 4:
					Kit.burst(t, q.n.global_position + (q.n.global_basis.x as Vector3).normalized() * (2.0 + i * 2.0) + Vector3(0, .3, 0), Color("6b5a44"), 12, 3.0, .07)
		q.n.rotation.z = lerpf(1.38, 0.0, q.k * q.k) * 1.0

func _burst(p: Vector3) -> void:
	t.sfx("blast", 1.0, -3)
	Kit.burst(t, p + Vector3(0, .3, 0), Color(1, .55, .18), 34, 8.0, .10)
	Kit.burst(t, p + Vector3(0, .2, 0), Color("5a4a3a"), 18, 5.0, .09)
	var n := Node3D.new()
	t.add_child(n)
	t.things.append(n)
	n.global_position = p
	var mm: MultiMesh = t.blaze(n, 5, 1.15, .35)
	_cool(n, 1.1)
	for i in 5:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(cos(i * 1.4), 0, sin(i * 1.4)) * (.95 if i else 0.0)))
	flames.append([n, mm, t.light(n, Color(1, .52, .20), 3.0, 12.0, Vector3(0, 1.0, 0)), 4.5])

func _douse() -> void:
	for b in bombs:
		for n in [b.ring, b.ball]:
			if n and is_instance_valid(n):
				n.queue_free()
	bombs.clear()
	for q in flames:
		q[0].queue_free()
	flames.clear()

## Жолдың шетінде қисайып тұрған ағаш: ойыншы жақындағанда жолды көлденең жабады
func _log(m: float, i: int) -> void:
	var s := 1.0 if i % 2 else -1.0
	var d := _rd(m)
	var r := d.cross(Vector3.UP) * s
	var n := Node3D.new()
	t.add_child(n)
	t.things.append(n)
	var a := rp(m, 4.9 * s)
	var b := rp(m, -4.9 * s)
	var x := (b - a).normalized()                        # құлағанда жердің еңісімен жатады
	n.global_transform = Transform3D(Basis(Vector3.UP, atan2(r.z, -r.x)), a)
	n.set_meta("lay", asin(x.y))
	var c := Node3D.new()
	n.add_child(c)
	c.position = Vector3(4.9, 0, 0)
	c.rotation.z = asin(x.y)
	t.thing(c, "dalbar%d" % (i % 2))
	n.rotation.z = 1.38
	logs.append({m = m, n = n, k = 0.0, done = false})

func _bot_ride(s: WSteed, side: float) -> void:
	var me: WPlayer = t.w.me
	var want := 0.0
	for b in bombs:
		var bm := _nearest(b.p, ride_m + 12.0)
		var bs := _side_of(b.p, bm)
		if bm > ride_m - 2.0 and absf(bs - want) < 4.2 and not t.bot.get("rough", false):
			want = bs - 5.0 if bs > side else bs + 5.0
			want = clampf(want, -6.5, 6.5)
	var ahead := rp(minf(ride_m + 9.0 + s.sp * .55, line_l), want)
	if ride_m > line_l - 14.0:
		ahead = s.position + Vector3(LAND.x, 0, LAND.y) * 20.0
	var d := WTale.flat(ahead - s.position)
	me.look.x = atan2(-d.x, -d.z)
	var up := 0.0
	for q in logs:
		if not q.done and q.m - ride_m < s.sp * .42 and q.m - ride_m > 0.0 and not t.bot.get("rough", false):
			up = 1.0
	if ride_m > line_l - 7.0 or not s.on_ground and ride_m > line_l - 20.0:
		up = 1.0
	t.bot.drive = Vector4(0, 1, up, 1)

# ---------------------------------------------------------------- теңіз үстінде
func _fly_on(dt: float) -> void:
	if air.is_empty():
		return
	var s: WSteed = t.w.me.steed
	air.t += dt
	air.p += (air.d as Vector3) * air.v * dt
	air.p.y = lerpf(air.p.y, air.h + sin(air.t * .9) * .7, 1.0 - exp(-dt * .8))
	s.position = air.p
	s.on_ground = false
	s.vy = 0.0
	s.sp = air.v
	s.flaps = 0
	s.rotation.y = lerp_angle(s.rotation.y, atan2(-air.d.x, -air.d.z), 1.0 - exp(-dt * 2.0))
	var was: float = air.t - dt
	if int(was / 2.6) != int(air.t / 2.6):
		s.flap = 1.0
		t.sfx("beat", .62, -11)
	if air.cam.is_valid():
		var c: Array = air.cam.call()
		if t.cine == null:
			t.cine = {pos = c[0], look = c[1], fov = c[2], rate = 99.0}
		t.cine.pos = c[0]
		t.cine.look = c[1]
		t.cine.fov = c[2]

func _over_sea() -> void:
	var s: WSteed = t.w.me.steed
	t.control = false
	t.ui.meter = {}
	_douse()
	if t.w.args.get("stage", "") == "sea":
		s.position = rp(line_l) + Vector3(50, 0, -7)
		s.position.y = 16.0
	var d := Vector3(LAND.x, 0, LAND.y).normalized()
	var r := d.cross(Vector3.UP)
	air = {p = s.position, d = d, v = maxf(s.sp, 11.0), h = maxf(s.position.y, 13.0), t = 0.0, cam = Callable()}
	# Бірінші кадр: жардан шыққаны, артында виверндер мен ағаш
	air.cam = func(): return [air.p + d * (15.0 + air.t * 1.2) + r * 7.0 + Vector3(0, -2.2, 0), air.p + Vector3(0, 1.2, 0), 46.0]
	t.sfx("lull", 1.0, -4)
	t.sfx("roar", 1.0, -10)
	await t.wait(1.6)
	for q in chase:
		q.s = "gone"
	await t.wait(2.6)
	await t.fade(1.0, .45)
	# Ашық теңіз: артында батқан күн, алдында ай
	for q in chase:
		q.f.visible = false
	d = Vector3(1, 0, .03).normalized()
	r = d.cross(Vector3.UP)
	air.p = Vector3(-11320, 13.5, -1335)
	air.h = 13.5
	air.d = d
	air.v = 9.0
	s.rotation.y = atan2(-d.x, -d.z)
	t.w.day.hour = 17.97
	air.cam = func(): return [s.position + d * (9.5 - air.t * .25) + r * 4.2 + Vector3(0, .5 + air.t * .12, 0), s.position + Vector3(0, 1.5, 0), 46.0]
	await t.wait(.25)
	t.fade(0.0, .8)
	await t.wait(3.2)
	t.mark("теңіз")
	# Екі балапан мен Ерен бір кадрда
	air.cam = func(): return [s.position + d * 2.4 + r * (1.25 + sin(air.t * .3) * .2) + Vector3(0, 2.62, 0), s.position - d * .1 + Vector3(0, 2.24, 0), 34.0]
	await t.say(Story4.T.sea, true)
	t.mark("екеуі сөйлесті")
	air.cam = func(): return [s.position + d * 1.75 - r * 1.75 + Vector3(0, 2.72, 0), s.position + Vector3(0, 2.24, 0), 34.0]
	t.q_look = s.position + d * 30.0 + Vector3(0, 40, 0)
	await t.wait(.9)
	await t.say(Story4.T.end, true)
	# Соңғы кадр: айға қарай ұшып барады
	t.w.day.hour = 18.14
	var eye: Vector3 = air.p - d * 9.0 + Vector3(0, .9, 0) + r * 2.2
	air.cam = func(): return [eye + d * air.t * 9.4, air.p + d * 16.0 + Vector3(0, 1.6, 0), 50.0]
	air.v = 12.0
	air.t = 0.0
	t.mark("ай")
	await t.wait(5.5)
	await t.fade(1.0, 2.2)
	air = {}
