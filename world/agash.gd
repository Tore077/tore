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
	if spear and is_instance_valid(spear) and guard:
		spear.global_transform = Transform3D(Basis(Vector3.UP, guard.global_rotation.y), _fist(guard, "L"))
	if rod and is_instance_valid(rod):
		_rod()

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
		m.rig.reach("R", Vector3(-.16, 1.16, -.44), .0)
		m.rig.curl("R", 1.0)

func _take(_dt: float, m: WEren) -> void:          # Қайсар қармақты алады
	if gift > 0.0 and gift < 1.6:
		m.rig.reach("L", Vector3(.12, 1.10, -.36) if gift < 1.0 else Vector3(.10, 1.06, -.30), .0)
		m.rig.curl("L", clampf(gift * 2.0, .2, 1.0))

func _rod() -> void:
	var a := Transform3D(Basis(Vector3.UP, guard.global_rotation.y) * Basis(Vector3.FORWARD, .10), _fist(guard, "R"))
	var b := Transform3D(Basis(Vector3.UP, boy.global_rotation.y) * Basis(Vector3.FORWARD, -.10), _fist(boy, "L"))
	rod.global_transform = a.interpolate_with(b, smoothstep(0.0, 1.0, clampf(gift, 0.0, 1.0)))

func gate() -> void:
	t.w.day.hour = 8.3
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
	t.deep.prop("oryn", gp(TABLE.x - .98, TABLE.y), 279.6, "zat")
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
	t.shot(gp(6.4, 3.0, 1.66), c + Vector3(0, 1.0, 0), 42)
	t.fade(0.0, .4)
	await t.say(Story4.T.days)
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
