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
