class_name WDeep extends RefCounted
## 1-тараудың екінші бөлігі, Терең Тау: жағадағы іздер, Түйменің ұстаханасы, Жүрексағаттың түбі, баспалдақпен қашу.
## Мәтіні scripts/story2.gd ішінде. Жалпы құралдарды (кадр, диалог, өлшеуіш) world/tale.gd береді.
const DOOR := 340.6                 # баспалдақ сағат бетіне жақындайтын бұрыш, градус
const PIT := 150.0                  # шұңқырдың тереңдігі: tools/world/places.py ішіндегі saghat() осымен бірдей
const DECK := 3.81                  # сағат бетінің шұңқыр түбінен биіктігі
const STAIR := 70.5
const COVERS := [[50.0, -3.0], [38.0, 4.0], [26.0, -4.0], [15.5, 3.0]]      # тасалар: [кіреберістен ортаға дейінгі қашықтық, бүйірі]
const GUARDS := [[43.5, 7.0], [32.0, 8.0], [20.5, 6.0]]                      # күзетшілер: [қашықтық, қанша жүреді]
const LOUD := 4.4                   # сағат соғатын уақыт, секунд
const STILL := 6.5                  # екі соғудың арасы
const SIGHT := 13.5                 # гоблин осыдан алысты көрмейді, метр
var t                               # WTale
var gobs: Array[WEren] = []         # күзетшілер мен қуғыншылар
var idle: Array[WEren] = []         # от басындағылар
var tuime: WEren
var toq: WEren
var ring := 0.0                     # қоңырау естіліп тұр ма: 0..1
var car := {}                       # лебёдка: {n, y}

func _init(tale) -> void:
	t = tale

func clear() -> void:
	gobs.clear()
	idle.clear()
	tuime = null
	toq = null
	ring = 0.0
	car = {}
	t.g.deck = Vector4.ZERO
	t.w.indoors(false)

func tick(dt: float) -> void:
	for m in gobs:
		if m.has_meta("patrol"):
			_walk(m, dt)
		elif not m.has_meta("run"):
			m.foot(dt, Vector3.ZERO, false, false)
	for m in idle:
		m.foot(dt, Vector3.ZERO, false, false)
	for m in [tuime, toq]:
		if m:
			var mv := Vector3.ZERO
			if m.has_meta("goal"):
				var d := WTale.flat(m.get_meta("goal") - m.global_position)
				mv = d.normalized() * .9 if d.length() > .35 else Vector3.ZERO
			m.foot(dt, mv, m.has_meta("fast"), false)

# ---------------------------------------------------------------- адамдар
func _wear(m: WEren, bone: String, mesh: Mesh, c: Material, at: Vector3, deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var key := "wear_" + bone
	var b: BoneAttachment3D = m.rig.sk.get_node_or_null(key)
	if b == null:
		b = BoneAttachment3D.new()
		b.name = key
		m.rig.sk.add_child(b)
		b.bone_name = bone
	return Kit.part(b, mesh, c, at - m.rig.rest[bone], deg, scl)

func _dye(m: WEren, part: String, c: Color, dark := .7) -> void:
	var q: ShaderMaterial = m.rig.mats[part]
	q.set_shader_parameter("tone", c)
	if part != "cape":
		q.set_shader_parameter("under", c)
		q.set_shader_parameter("accent", c * dark)

func goblin(p: Vector3, face: Vector3, kind := 0) -> WEren:
	var m := WEren.new()
	t.add_child(m)
	t.things.append(m)
	m.setup(t.g)
	var skin := [Color(.27, .42, .13), Color(.36, .43, .12), Color(.20, .38, .20)][kind % 3] as Color
	_dye(m, "face", skin)
	_dye(m, "hair", Color(.10, .07, .05))
	m.rig.mats.hair.set_shader_parameter("shave", 1.0)
	_dye(m, "cloth", [Color(.30, .20, .10), Color(.22, .12, .10), Color(.16, .19, .14)][kind % 3])
	_dye(m, "cape", [Color(.24, .15, .08), Color(.17, .08, .07), Color(.11, .13, .10)][kind % 3])
	m.rig.mats.cape.set_shader_parameter("hood", 0.0)
	var sm: Material = t.mat(skin, .7)
	for s in [-1, 1]:                                  # ұзын құлақ
		_wear(m, "head", Kit.cone(.0, .058, .30, 10), sm, Vector3(.20 * s, 1.735, .02), Vector3(0, 0, -68.0 * s), Vector3(1, 1, .38))
	_wear(m, "head", Kit.cone(.006, .026, .11, 9), sm, Vector3(0, 1.655, -.155), Vector3(-112, 0, 0))
	m.rig.scale = Vector3(1.02, .70 + .04 * (kind % 3), 1.02)
	stand(m, p, face)
	return m

func stand(m: WEren, p: Vector3, face: Vector3) -> void:
	m.global_position = p
	m.vel = Vector3.ZERO
	m.grounded = true
	m.yaw = atan2(p.x - face.x, p.z - face.z)
	m.global_rotation.y = m.yaw

func add_tuime(p: Vector3, face: Vector3) -> void:
	tuime = WEren.new()
	t.add_child(tuime)
	t.things.append(tuime)
	tuime.setup(t.g, "qyrau")
	_dye(tuime, "hair", Color(.62, .21, .06), .75)
	_dye(tuime, "face", Color(.60, .40, .29), .85)
	_dye(tuime, "cloth", Color(.09, .17, .17))
	_dye(tuime, "leather", Color(.24, .13, .06))
	_dye(tuime, "cape", Color(.40, .25, .11))
	tuime.rig.scale = Vector3(1.12, .74, 1.12)
	var brass: Material = t.mat(Color(.80, .55, .18), .3)
	for s in [-1, 1]:                                  # маңдайындағы көзілдірік
		var o := TorusMesh.new()
		o.inner_radius = .024
		o.outer_radius = .040
		_wear(tuime, "head", o, brass, Vector3(.043 * s, 1.782, -.100), Vector3(66, 0, 0))
		_wear(tuime, "head", Kit.ball(.025, 10, 6), t.mat(Color(.10, .32, .38), .08), Vector3(.043 * s, 1.782, -.100), Vector3(66, 0, 0), Vector3(1, .35, 1))
	hammer(tuime)
	stand(tuime, p, face)

func hammer(m: WEren) -> void:
	_wear(m, "chest", Kit.cone(.017, .020, .66, 8), t.mat(Color(.34, .21, .11), .8), Vector3(0, 1.30, .235), Vector3(0, 0, 38))
	_wear(m, "chest", Kit.box(.11, .12, .24), t.mat(Color(.17, .17, .19), .45), Vector3(-.20, 1.56, .235), Vector3(0, 90, 38))

func add_toq(p: Vector3, face: Vector3) -> void:
	toq = goblin(p, face, 1)
	toq.rig.scale = Vector3(1.22, .80, 1.22)
	_dye(toq, "leather", Color(.24, .13, .06))
	hammer(toq)
	toq.set_meta("ear", false)

## Сағат соққанда гоблин құлағын басып, бүгіліп қалады
func _ears(_dt: float, m: WEren) -> void:
	if ring < -.15:
		return
	var r := m.rig
	for s in ["L", "R"]:
		var e := 1.0 if s == "L" else -1.0
		r.turn("arm" + s, 1.55 * ring, 0, e * -.85 * ring)
		r.turn("fore" + s, 2.25 * ring, 0, e * .25 * ring)
	r.turn("spine", -.35 * ring)
	r.turn("neck", -.30 * ring)
	r.turn("head", -.30 * ring + sin(t.time * 22.0) * .03)

func _lantern(p: Vector3, e := 1.5, r := 9.0) -> OmniLight3D:
	var n := Node3D.new()
	t.add_child(n)
	t.things.append(n)
	n.global_position = p
	Kit.part(n, Kit.cone(.03, .04, 1.5, 7), t.mat(Color(.16, .10, .06), .9), Vector3(0, .75, 0))
	Kit.part(n, Kit.box(.15, .20, .15), t.mat(Color(1, .62, .24), .5, 2.6), Vector3(0, 1.6, 0))
	Kit.part(n, Kit.cone(.02, .13, .10, 6), t.mat(Color(.10, .08, .07), .6), Vector3(0, 1.75, 0))
	return t.light(n, Color(1, .60, .28), e, r, Vector3(0, 1.75, 0))

func prop(part: String, p: Vector3, deg: float, land := "terentau", solid := false) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = WMesh.make("props", part, t.w.places.mat(land))
	t.add_child(n)
	t.things.append(n)
	n.global_position = p
	n.rotation.y = deg_to_rad(deg)
	if solid:
		var b := StaticBody3D.new()
		var c := CollisionShape3D.new()
		c.shape = n.mesh.create_trimesh_shape()
		b.add_child(c)
		n.add_child(b)
	return n

# ================================================================ 1. Жағадағы іздер
func trail() -> void:
	t.w.day.hour = 6.7
	var c: Vector3 = t.on(WTale.SHORE.x, WTale.SHORE.y)
	var pit: Vector3 = t.on(c.x - 9, c.z + 4)
	t.campfire(pit)
	t.heat = .12
	t.add_pyraq(t.on(pit.x + 5.5, pit.z - 5), pit)
	t._stand(t.pyraq)
	t.add_qyrau(t.on(pit.x + 1.7, pit.z + .4), pit)
	t.put(t.on(pit.x - 2.0, pit.z + .4), pit)
	t.press = Vector4(pit.x, pit.y, pit.z, 14.0)
	var nap := Node3D.new()
	t.add_child(nap)
	t.things.append(nap)
	nap.global_position = t.on(pit.x - .9, pit.z + 1.5) + Vector3(0, .22, 0)
	t._egg(nap, .42)
	t.shot(pit + Vector3(.2, 1.6, 5.4), pit + Vector3(0, 1.1, 0), 46)
	t.w.sound.loops.calm.stream_paused = false
	t.fade(0.0, 1.4)
	await t.wait(1.6)
	t.q_look = t.hero.global_position
	t.shot(t.qyrau.global_position + Vector3(-1.7, 1.6, 1.0), t.qyrau.global_position + Vector3(0, 1.45, 0), 40)
	await t.say(Story2.T.gone)
	t.shot(t.hero.global_position + Vector3(1.5, 1.7, 1.0), t.hero.global_position + Vector3(0, 1.6, 0), 38)
	await t.say(Story2.T.guilt)
	t.free_hands()
	t.aim("trail")
	t.press = Vector4.ZERO
	# Үш із: нан үгіндісі, кішкентай табан, қайық сүйрелген жер
	var at := [t.on(c.x + 12, c.z + 17), t.on(c.x + 25, c.z + 24), t.on(c.x + 41, c.z + 21)]
	_marks(pit, at)
	for i in 3:
		var p: Vector3 = at[i]
		var glow: OmniLight3D = t.light(t, Color(1, .84, .5), 1.2, 3.0, p + Vector3(0, .5, 0))
		t.things.append(glow)
		var dust := Kit.sparks(glow, Color(1, .86, .5), 14, 1.8, .022, {speed = .5, radius = .4})
		t.way = p
		while true:
			var here: bool = t.near(p, 2.2)
			t.hint("E   ізге қарау" if here else "")
			glow.light_energy = 1.1 + sin(t.time * 4.0) * .5
			if here and t.used:
				t.used = false
				break
			await t.frame
		t.hint("")
		glow.light_energy = 0.0
		dust.emitting = false
		t.sfx("tick", .8, -4)
		t.chat(Story2.CLUE[i])
		t.mark("із %d" % (i + 1))
		await t.wait(.4)
	t.way = t.pyraq.global_position
	t.aim("saddle")
	while not t.near(t.pyraq.global_position, 3.4):
		t.hint("")
		await t.frame
	t.way = null
	t.control = false
	await t.fade(1.0, .7)
	var a: Vector3 = t.pyraq.global_position
	t.put(t.on(a.x - 2.0, a.z + 1.6), a)
	t.qyrau.global_position = t.on(a.x + .4, a.z + 2.9)
	t.q_look = t.hero.global_position
	var mid: Vector3 = (t.hero.global_position + t.qyrau.global_position) * .5
	t.press = Vector4(mid.x, mid.y, mid.z, 9.0)
	t.shot(mid + Vector3(.6, 1.6, 4.4), mid + Vector3(0, 1.2, 0), 46)
	t.fade(0.0, .6)
	await t.wait(.8)
	await t.say(Story2.T.leave)
	t.sfx("neigh")
	await t.fade(1.0, 1.0)

## Құмдағы іздер: кішкентай табан мен нан үгіндісі
func _marks(from: Vector3, at: Array) -> void:
	var dark: Material = t.mat(Color(.20, .15, .10), 1.0)
	var bread: Material = t.mat(Color(.80, .55, .26), .9)
	var p := from
	var k := 0
	for q: Vector3 in at:
		var d := WTale.flat(q - p)
		var u := d.normalized()
		var r := u.cross(Vector3.UP)
		for i in int(d.length() / .62):
			k += 1
			var s: Vector3 = p + u * i * .62 + r * (.13 if k % 2 else -.13)
			s = t.on(s.x, s.z) + Vector3(0, .012, 0)
			var n := Kit.part(t, Kit.ball(.075, 8, 4), dark, s, Vector3(0, rad_to_deg(atan2(u.x, u.z)), 0), Vector3(.75, .16, 1.5))
			t.things.append(n)
			if k % 5 == 0:
				t.things.append(Kit.part(t, Kit.ball(.045, 6, 4), bread, s + r * .3 + Vector3(0, .03, 0), Vector3(k * 40, 0, 0), Vector3(1.2, .7, 1)))
		p = q
	var e: Vector3 = at[2]
	for s in [-.5, .5]:
		t.things.append(Kit.part(t, Kit.box(.16, .03, 5.0), dark, t.on(e.x + 1.5, e.z + s) + Vector3(0, .01, 0), Vector3(0, 90, 0)))

# ================================================================ 2. Түйменің ұстаханасы
func forge() -> void:
	t.w.day.hour = 16.3
	var f := func(x: float, z: float) -> Vector3: return t.spot("tuime", x, z)
	var anvil: Vector3 = f.call(1.6, 8.6)
	_anvil(anvil)
	add_tuime(f.call(1.6, 7.6), anvil)
	tuime.extra = _smith
	t.add_pyraq(f.call(-11.0, 15.0), f.call(0, 9))
	t._stand(t.pyraq)
	t.add_qyrau(f.call(.6, 15.6), anvil)
	t.put(f.call(2.2, 16.2), anvil)
	t.press = Vector4(anvil.x, anvil.y, anvil.z, 9.0)
	t.things.append(t.light(t, Color(1, .55, .24), 2.4, 9.0, anvil + Vector3(0, 1.6, 0)))
	t.shot(f.call(9.0, 19.0) + Vector3(0, 3.2, 0), f.call(-.5, 4.0) + Vector3(0, 2.4, 0), 50)
	t.fade(0.0, 1.4)
	t.ui.big("Терең Тау", 3.2)
	await t.wait(3.4)
	t.free_hands()
	t.aim("forge")
	t.keep_bit(Story2.BITS.forge, func(q): return f.call(q[0], q[1]))
	t.way = f.call(2.0, 10.6)
	while not t.near(anvil, 3.0):
		t.qyrau.set_meta("goal", t.hero.global_position + (f.call(0, 20) - f.call(0, 10)).normalized() * 1.8)
		await t.frame
	t.way = null
	t.control = false
	t.qyrau.remove_meta("goal")
	await t.fade(1.0, .4)
	t.put(f.call(.9, 10.5), tuime.global_position)
	t.qyrau.global_position = f.call(2.5, 11.0)
	t.q_look = tuime.global_position
	tuime.extra = Callable()
	stand(tuime, f.call(1.6, 7.6), f.call(1.2, 11.0))
	var out: Vector3 = (f.call(1.6, 12.0) - f.call(1.6, 7.6)).normalized()
	t.shot(tuime.global_position + out * 1.9 + Vector3(0, 1.45, 0), tuime.global_position + Vector3(0, 1.12, 0), 44)
	t.fade(0.0, .4)
	t.mark("tuime")
	await t.wait(.6)
	await t.say(Story2.T.meet)
	t.shot(f.call(4.8, 9.6) + Vector3(0, 1.8, 0), f.call(1.2, 9.4) + Vector3(0, 1.15, 0), 50)
	await t.say(Story2.T.brother)
	t.shot(tuime.global_position + out * 1.6 + Vector3(.2, 1.3, 0), tuime.global_position + Vector3(0, 1.15, 0), 38)
	await t.say(Story2.T.key)
	# Кілт соғу: көрсеткіш алтын жолаққа келгенде E
	await t.fade(1.0, .5)
	stand(tuime, f.call(2.9, 8.6), anvil)
	t.put(f.call(.5, 8.6), anvil)
	t.qyrau.global_position = f.call(1.6, 11.6)
	t.free_hands()
	t.pose = "strike"
	t.shot(anvil + out * 3.1 + Vector3(0, 1.75, 0), anvil + Vector3(0, .95, 0), 46)
	t.fade(0.0, .5)
	await _strike(anvil)
	t.pose = ""
	t.control = false
	t.q_look = t.hero.global_position
	t.shot(f.call(4.8, 10.6) + Vector3(0, 1.8, 0), f.call(1.3, 9.0) + Vector3(0, 1.15, 0), 48)
	t.mark("key")
	await t.say(Story2.T.ready)
	await t.fade(1.0, 1.0)

func _anvil(p: Vector3) -> void:
	var n := Node3D.new()
	t.add_child(n)
	t.things.append(n)
	n.global_position = p
	n.rotation.y = deg_to_rad(41.3)
	var iron: Material = t.mat(Color(.17, .17, .19), .4)
	Kit.part(n, Kit.cone(.27, .31, .46, 12), t.mat(Color(.28, .18, .10), .95), Vector3(0, .23, 0))
	Kit.part(n, Kit.box(.34, .10, .22), iron, Vector3(0, .50, 0))
	Kit.part(n, Kit.box(.18, .12, .15), iron, Vector3(0, .60, 0))
	Kit.part(n, Kit.box(.52, .12, .22), iron, Vector3(0, .71, 0))
	Kit.part(n, Kit.cone(.01, .09, .26, 10), iron, Vector3(.38, .71, 0), Vector3(0, 0, -90), Vector3(.7, 1, 1))
	Kit.part(n, Kit.box(.30, .025, .04), t.mat(Color(1, .42, .12), .5, 3.0), Vector3(-.02, .785, 0))

## Түйме балға соғып тұр
func _smith(dt: float) -> void:
	var k := fposmod(t.time * .85, 1.0)
	var up := smoothstep(0.0, .62, k) * (1.0 - smoothstep(.74, .84, k))
	var r := tuime.rig
	r.turn("armR", .75 + 1.7 * up, 0, .1)
	r.turn("foreR", .55 + .7 * up)
	r.turn("armL", .7)
	r.turn("foreL", .7)
	r.turn("spine", -.30 + .16 * up)
	if k >= .82 and k - dt * .85 < .82 and t.control:
		t.sfx("metal", 1.5, -10)

func _strike(p: Vector3) -> void:
	var n := 0
	var c := 0.0
	var swing := 0.0
	var band := Vector2(.40, .60)
	t.aim("key")
	t.toast("Көрсеткіш алтын жолаққа келгенде E бас", 6.0)
	while n < 3:
		var dt: float = t.get_process_delta_time()
		c += dt * (1.05 + n * .22)
		swing = maxf(swing - dt * 3.2, 0.0)
		t.hammer_k = swing
		var k := .5 - .5 * cos(c * 2.6)
		t.hint("E   соғу")
		t.ui.meter = {t = "Кілт: %d / 3" % n, k = k, band = band, bad = k < band.x or k > band.y}
		if t.used and swing <= 0.0:
			t.used = false
			swing = 1.0
			if k > band.x - .03 and k < band.y + .03:
				n += 1
				t.sfx("metal", .9 + n * .12)
				t.w.me.shake = .3
				Kit.burst(t, p + Vector3(0, .85, 0), Color("ffb050"), 30, 3.4, .02)
				t.mark("соққы %d" % n)
				if n < 3:
					t.chat(Story2.HIT[n - 1])
			else:
				t.sfx("stone", 1.6)
				t.chat([Story2.MISS[randi() % Story2.MISS.size()]])
		await t.frame
	t.ui.meter = {}
	t.hint("")
	t.aim("")
	await t.wait(.5)
	t.hammer_k = 0.0

# ================================================================ 3. Жүрексағаттың түбі
## along: ортадан кіреберіске қарай, side: бүйірге
func dial(along: float, side := 0.0) -> Vector3:
	var a := deg_to_rad(DOOR)
	return t.spot("saghat", sin(a) * along + cos(a) * side, cos(a) * along - sin(a) * side)

func along(p: Vector3) -> float:
	var o := dial(0)
	return WTale.flat(p - o).dot(WTale.flat(dial(10) - o).normalized())

func _enter() -> void:
	var o: Vector3 = t.spot("saghat")
	var f: float = o.y                              # шұңқырдың түбі
	t.g.deck = Vector4(o.x, f + DECK, o.z, 62.0)
	t.w.indoors(true, o)
	t.w.day.hour = 22.5
	t.w.sound.loops.calm.stream_paused = true
	# Жоғарыдан түскен ай жарығы
	var s := SpotLight3D.new()
	s.light_color = Color(.55, .72, 1.0)
	s.light_energy = 14.0
	s.spot_range = 190.0
	s.spot_angle = 25.0
	s.spot_attenuation = .35
	s.shadow_enabled = false
	t.add_child(s)
	t.things.append(s)
	s.global_position = o + Vector3(6, PIT, 4)
	s.look_at(o + Vector3(0, 0, .1), Vector3.FORWARD)

func _guards() -> void:
	for m in gobs:
		m.queue_free()
	gobs.clear()
	for i in GUARDS.size():
		var q: Array = GUARDS[i]
		var m := goblin(dial(q[0], 0), dial(70), i)
		m.set_meta("patrol", {a = q[0], w = q[1], ph = i * 2.1, side = 0.0, dir = 1.0, rest = [3.5, 1.5, 5.0][i]})
		m.extra = _ears.bind(m)
		var l: OmniLight3D = t.light(m, Color(1, .62, .30), 1.7, 8.0, Vector3(.35, 1.0, -.5))
		l.shadow_enabled = false
		_wear(m, "handR", Kit.box(.10, .15, .10), t.mat(Color(1, .62, .24), .5, 2.4), m.rig.rest.handR + Vector3(0, -.16, 0))
		gobs.append(m)

## Күзетші ары-бері жүреді де, тоқтап, есікке қарайды
func _walk(m: WEren, dt: float) -> void:
	var q: Dictionary = m.get_meta("patrol")
	var mv := Vector3.ZERO
	if ring < .3:
		if q.rest > 0.0:
			q.rest -= dt
			var d := dial(80) - m.global_position
			m.yaw = lerp_angle(m.yaw, atan2(-d.x, -d.z) + sin(t.time * 1.4 + q.ph) * .55, 1.0 - exp(-dt * 4.0))
		else:
			var to := WTale.flat(dial(q.a, q.w * q.dir) - m.global_position)
			mv = to.normalized() * .55
			if to.length() < .5:
				q.dir = -q.dir
				q.rest = 3.4
	m.foot(dt, mv, false, false)

## Гоблин Еренді көріп тұр ма: 0..1
func _sees(m: WEren) -> float:
	var a := m.global_position
	var b: Vector3 = t.hero.global_position
	var d := WTale.flat(b - a)
	var l := d.length()
	if l > SIGHT:
		return 0.0
	if l < 1.6:
		return 3.0
	if along(b) < along(a) + .5:                    # артынан өтіп кеткенді көрмейді
		return 0.0
	var face := Vector3(-sin(m.yaw), 0, -cos(m.yaw))
	if face.dot(d / l) < .05:
		return 0.0
	for q in COVERS:
		var c := WTale.flat(dial(q[0], q[1]) - a)
		var k := c.dot(d / l)
		if k > 0.0 and k < l and (c - d / l * k).length() < 1.75:
			return 0.0
	return lerpf(1.5, .55, clampf(l / SIGHT, 0.0, 1.0))

func clock() -> void:
	_enter()
	var cage_at := dial(3.0)
	t.campfire(dial(7.5, -4.2))
	t.heat = .8
	for q in COVERS:
		var base := dial(q[0], q[1])
		var yaw := rad_to_deg(atan2(dial(9).x - dial(0).x, dial(9).z - dial(0).z))
		prop("crates", base, yaw, "terentau", true)
		prop("barrels", dial(q[0] - 1.1, q[1] + 1.9), yaw + 25, "terentau", true)
	for q in [[56.0, 5.0], [60.5, -3.4], [44.0, -9.0], [33.0, 10.0], [22.0, -10.0], [11.0, 6.5]]:
		_lantern(dial(q[0], q[1]), 1.7, 11.0)
	_plank()
	var cage := _cage(cage_at)
	t.add_baby("ground")
	t.baby.position = cage_at
	t.baby_spot = cage_at
	t.baby_look = dial(20)
	for i in 3:                                     # от басында ұйықтай алмай отырғандар
		var a := i * 2.0 + .5
		var c := dial(7.5, -4.2)
		var m := goblin(t.on(c.x + cos(a) * 1.9, c.z + sin(a) * 1.9), c, i + 1)
		m.extra = _tired.bind(m)
		idle.append(m)
	add_toq(dial(5.4, 1.6), cage_at)
	toq.extra = _tired.bind(toq)
	_guards()
	# Шұңқырдың үстінен төмен қарай
	var o := dial(0)
	t.put(dial(60.0), o)
	t.shot(o + Vector3(30, 118, 22), o, 62)
	await t.fade(0.0, 1.6)
	t.shot(o + Vector3(30, 60, 22), o + Vector3(0, 2, 0), 58, .8)
	await t.wait(2.8)
	t.shot(cage_at + (dial(12, 3) - dial(0)).normalized() * 3.4 + Vector3(0, 1.3, 0), cage_at + Vector3(0, .55, 0), 42)
	t.sfx("chirp", 1.2)
	await t.wait(.8)
	await t.say(Story2.T.song)
	await t.fade(1.0, .4)
	add_tuime(dial(60.5, 1.6), dial(58.5))
	t.put(dial(59.4, 0), tuime.global_position)
	t.shot(dial(56.6, -1.6) + Vector3(0, 1.6, 0), dial(60, .8) + Vector3(0, 1.2, 0), 50)
	t.fade(0.0, .5)
	await t.say(Story2.T.plan)
	tuime.set_meta("goal", dial(61.0, 6.0))
	t.free_hands()
	t.w.me.look = Vector2(atan2(dial(60).x - o.x, dial(60).z - o.z), -.10)
	t.w.me.jumps = false
	t.aim("clock")
	t.toast("Сағат соққанда жүгір. Тынышталса, жәшіктің артына тығыл", 8.0)
	await _sneak(cage_at)
	t.w.me.jumps = true
	t.ui.meter = {}
	t.way = null
	t.control = false
	t.aim("")
	t.mark("cage")
	await t.fade(1.0, .5)
	for m in gobs:
		m.queue_free()
	gobs.clear()
	ring = 0.0
	# Тоқпақ қарындасын танымайды, бірақ қолы ұмытпаған
	var front := (dial(12) - dial(0)).normalized()
	var rt := front.cross(Vector3.UP)
	t.put(cage_at + front * 2.1 - rt * .7, cage_at)
	stand(tuime, cage_at + front * 2.3 + rt * .8, cage_at)
	tuime.remove_meta("goal")
	stand(toq, cage_at - front * .3 + rt * 2.2, tuime.global_position)
	t.baby_look = t.hero
	t.shot(cage_at + front * 3.4 - rt * 4.6 + Vector3(0, 1.7, 0), cage_at + front * .9 + rt * .4 + Vector3(0, .95, 0), 46)
	t.fade(0.0, .5)
	await t.wait(.8)
	await t.say(Story2.T.caught)
	toq.extra = Callable()
	t.shot(toq.global_position + front * 1.5 - rt * .9 + Vector3(0, 1.45, 0), toq.global_position + Vector3(0, 1.24, 0), 40)
	await t.say(Story2.T.stranger)
	t.shot(tuime.global_position - front * 1.7 + rt * .5 + Vector3(0, 1.35, 0), tuime.global_position + Vector3(0, 1.15, 0), 38)
	await t.say(Story2.T.lock)
	stand(toq, cage_at + front * .2 + rt * 1.45, cage_at)
	t.shot(cage_at + front * 3.3 + rt * 3.3 + Vector3(0, 1.5, 0), cage_at + front * .4 + rt * .4 + Vector3(0, .9, 0), 44)
	for i in 3:
		await t.wait(.5)
		t.sfx("tick", .7 + i * .15, 0)
	t.sfx("metal", 1.3)
	var door: Node3D = cage.get_meta("door")
	var tw: Tween = door.create_tween()
	tw.tween_property(door, "rotation:y", 1.9, .8).set_ease(Tween.EASE_OUT)
	await t.wait(1.1)
	t.mark("open")
	await t.say(Story2.T.hands)
	for m in idle:                                  # от басындағылар хабар беруге жүгіріп кеткен
		m.visible = false
	t.shot(cage_at + front * 4.6 + rt * 4.4 + Vector3(0, 1.7, 0), cage_at + front * 1.1 + rt * .3 + Vector3(0, .95, 0), 48)
	await t.say(Story2.T.why)
	t.sfx("howl", 1.4)
	t.w.me.shake = .8
	await t.say(Story2.T.horn)
	await t.fade(1.0, .7)

func _tired(_dt: float, m: WEren) -> void:
	var r := m.rig
	var k := sin(t.time * .9 + m.global_position.x) * .5 + .5
	r.turn("spine", -.28 - .10 * k)
	r.turn("head", -.32 - .22 * k, 0, .12)
	for s in ["L", "R"]:
		r.turn("arm" + s, .25)
	_ears(0.0, m)

func _sneak(goal: Vector3) -> void:
	var c := STILL - 4.0
	var beat := 0.0
	var seen := 0.0
	var safe_i := -1                                # соңғы жеткен тасасы
	var told := {}
	while not t.near(goal, 3.0):
		var dt: float = t.get_process_delta_time()
		c += dt
		var loud := c > STILL
		if c > STILL + LOUD:
			c = 0.0
		ring = move_toward(ring, 1.0 if loud else 0.0, dt * 4.0)
		beat -= dt
		if loud and beat < 0.0:
			beat = 1.25
			t.sfx("metal", .28, 3.0)
			t.sfx("thud", .7, -2.0)
			t.w.me.shake = .35
		var h := along(t.hero.global_position)
		for i in COVERS.size():
			if i > safe_i and t.near(dial(COVERS[i][0] + 1.9, COVERS[i][1]), 1.8):
				safe_i = i
				t.mark("таса %d" % (i + 1))
				if Story2.HIDE.size() > i:
					t.chat(Story2.HIDE[i])
		var e := 0.0
		if not loud or ring < .5:
			for m in gobs:
				e = maxf(e, _sees(m))
		seen = clampf(seen + dt * (e * 1.6 if e > 0.0 else -.6), 0.0, 1.0)
		if seen > .15 and not told.has("seen"):
			told.seen = true
			t.toast("Гоблин көріп қалды! Тасаға тығыл", 4.0)
		if seen > .05:
			t.ui.meter = {t = "Гоблин байқап қалды!", k = seen, bad = true}
		elif loud:
			t.ui.meter = {t = "Сағат соғып тұр: ЖҮГІР!", k = 1.0 - (c - STILL) / LOUD, bad = false}
		else:
			t.ui.meter = {t = "Тыныш: тасада күт", k = c / STILL, bad = false}
		# Бот: сағат соққанда келесі тасаға өтеді
		var nx := safe_i + 1
		var from: Vector3 = dial(COVERS[safe_i][0] + 1.9, COVERS[safe_i][1]) if safe_i >= 0 else dial(59.4)
		var to: Vector3 = dial(COVERS[nx][0] + 1.9, COVERS[nx][1]) if nx < COVERS.size() else goal
		if t.bot.get("rough", false):
			t.way = goal
		else:
			var moving: bool = loud and c < STILL + LOUD - 3.0 or not t.near(from, 1.2) and h < along(from) - .5
			t.way = _round(to, nx) if moving else from
		if seen >= 1.0:
			t.control = false
			t.mark("lost")
			t.sfx("howl", 1.7)
			await t.say([Story2.CAUGHT[randi() % Story2.CAUGHT.size()]])
			await t.fade(1.0, .6)
			_guards()
			seen = 0.0
			c = STILL - 3.0
			ring = 0.0
			t.put(from, dial(0))
			t.free_hands()
			t.fade(0.0, .6)
		await t.frame

## Жәшікті айналып өтеді
func _round(to: Vector3, nx: int) -> Vector3:
	if nx == 0:
		return to
	var q: Array = COVERS[nx - 1]
	if along(t.hero.global_position) > q[0] - 1.6:
		return dial(q[0] - 2.2, q[1] - 3.2 * signf(q[1]))
	return to

func _plank() -> void:                          # баспалдақтан сағат бетіне салынған көпір
	var n := Node3D.new()
	t.add_child(n)
	t.things.append(n)
	n.global_position = dial(65.2)
	n.global_position.y = t.g.deck.y + .72
	var u := dial(10) - dial(0)
	n.rotation.y = atan2(u.x, u.z)
	Kit.part(n, Kit.box(2.6, .14, 7.6), t.mat(Color(.36, .23, .13), .9))

func _cage(p: Vector3) -> Node3D:
	var n := Node3D.new()
	t.add_child(n)
	t.things.append(n)
	n.global_position = p
	var d := dial(12) - dial(0)
	n.rotation.y = atan2(d.x, d.z)
	var iron: Material = t.mat(Color(.20, .19, .20), .45)
	Kit.part(n, Kit.cone(1.05, 1.1, .10, 20), t.mat(Color(.30, .20, .12), .9), Vector3(0, .05, 0))
	for y in [.95, 1.55]:
		var o := TorusMesh.new()
		o.inner_radius = 1.0 if y < 1.2 else .84
		o.outer_radius = 1.06 if y < 1.2 else .90
		if y > 1.2:
			Kit.part(n, o, iron, Vector3(0, y, 0))
	var door := Node3D.new()
	n.add_child(door)
	door.position = Vector3(-.62, 0, .82)
	for i in 18:
		var a := TAU * i / 18.0
		var q := Vector3(sin(a), 0, cos(a))
		var pts := [q * 1.03 + Vector3(0, .05, 0), q * 1.05 + Vector3(0, .9, 0), q * .87 + Vector3(0, 1.55, 0), q * .45 + Vector3(0, 1.88, 0), Vector3(0, 1.98, 0)]
		var gate := absf(wrapf(a, -PI, PI)) < .65
		if gate:                                    # есік: алдыңғы шыбықтар
			for k in 3:
				pts[k] -= door.position
			Kit.part(door, Kit.tube(pts.slice(0, 3), .022, .022, 6), iron)
		else:
			Kit.part(n, Kit.tube(pts, .022, .022, 6), iron)
	Kit.part(door, Kit.box(.17, .22, .07), t.mat(Color(.80, .55, .18), .3), Vector3(1.18, .72, .24))
	n.set_meta("door", door)
	t.things.append(t.light(t, Color(1, .74, .45), 1.6, 6.0, p + d.normalized() * 1.6 + Vector3(0, 2.2, 0)))
	return n

# ================================================================ 4. Қашу мен көтерілу
## m: баспалдақпен жоғары қарай жүрген жол, метр
func stair(m: float, off := 0.0) -> Vector3:
	var u := (720.0 + DOOR) / 1080.0 - m / LONG
	var a := deg_to_rad(1080.0 * u)
	var p: Vector3 = t.spot("saghat", sin(a) * (STAIR + off), cos(a) * (STAIR + off))
	p.y = _bed + PIT - 2.0 - 146.0 * u
	return p

var _bed := 0.0                     # шұңқыр түбінің биіктігі
const RUN := 150.0                  # көтергішке дейінгі жол
const LONG := 1329.0                # бүкіл баспалдақтың ұзындығы: үш айналым

func climb_m(p: Vector3) -> float:              # Ерен баспалдақтың нешінші метрінде: ортадан қарағандағы бұрышы бойынша
	var o: Vector3 = t.spot("saghat")
	var n := WTale.flat(t.spot("saghat", 0, 10) - o)
	var d := WTale.flat(p - o)
	var a := rad_to_deg(atan2(d.x, d.z) - atan2(n.x, n.z))
	return (fposmod(DOOR - a + 40.0, 360.0) - 40.0) / 1080.0 * LONG

func rise() -> void:
	_bed = t.spot("saghat").y
	_enter()
	t.g.deck = Vector4.ZERO
	t.add_baby("shoulder")
	add_tuime(stair(RUN + 1.0, -2.6), stair(RUN - 10))
	for i in 9:
		var p := stair(8.0 + i * 17.0, -.95)
		_lantern(p, 1.9, 11.0)
	_lift(stair(RUN, -6.7))                         # балконның ішкі шетінен (r = 66 м) бері: көтерілгенде тасқа тимейді
	t.g.deck = Vector4(car.p.x, car.p.y, car.p.z, 1.9)
	stand(tuime, car.p + Vector3(.5, 0, .5), stair(RUN - 8))
	var chase := -9.0
	_chasers()
	t.put_on(stair(1.0), stair(9.0))
	t.shot(stair(9.0, -1.0) + Vector3(0, 2.0, 0), stair(0) + Vector3(0, 1.2, 0), 52)
	t.fade(0.0, .6)
	t.sfx("howl", 1.3)
	await t.wait(1.8)
	t.free_hands()
	t.aim("rise")
	t.toast("Shift: жүгір! Гоблиндер артыңда", 5.0)
	t.chat(Story2.B.run)
	var half := false
	while true:
		var dt: float = t.get_process_delta_time()
		var m := climb_m(t.hero.global_position)
		_rail(m)
		t.way = stair(m + 5.0)
		if m > RUN * .5 and not half:
			half = true
			t.mark("жарты жол")
			t.chat(Story2.B.half)
		# Алыс қалса, гоблин де тездейді: қуғын басыла қоймайды
		chase += dt * (5.35 if m - chase < 16.0 else 6.6)
		for i in gobs.size():
			_chase_step(gobs[i], maxf(chase - i * 1.5, -20.0), dt)
		t.ui.meter = {t = "Гоблиндер жақындады!" if m - chase < 6.0 else "Гоблиндер артта", k = clampf(1.0 - (m - chase) / 18.0, 0.0, 1.0), bad = m - chase < 6.0}
		if m >= RUN - 1.5:
			break
		if m - chase < 1.0:
			t.control = false
			t.mark("lost")
			await t.say([Story2.CAUGHT[randi() % Story2.CAUGHT.size()]])
			await t.fade(1.0, .6)
			var back := RUN * .5 if half else 1.0
			chase = back - 11.0
			t.put_on(stair(back), stair(back + 8.0))
			t.free_hands()
			t.fade(0.0, .6)
		await t.frame
	t.way = null
	t.ui.meter = {}
	t.aim("")
	t.control = false
	t.mark("lift")
	await t.fade(1.0, .35)
	# Тоқпақ жолды бөгейді
	for i in gobs.size():
		stand(gobs[i], stair(RUN - 9.0 - i * 1.5, (i - 1) * .7), stair(RUN))
		gobs[i].remove_meta("run")
	add_toq(stair(RUN - 4.0), stair(RUN - 9))
	stand(tuime, car.p + Vector3(.55, 0, .45), stair(RUN - 4))
	t.put_on(car.p + Vector3(-.45, 0, -.35), stair(RUN - 4))
	t.shot(stair(RUN - 3.0, -3.4) + Vector3(0, 1.9, 0), stair(RUN - 6.0) + Vector3(0, 1.0, 0), 52)
	t.fade(0.0, .35)
	await t.wait(.4)
	await t.say(Story2.T.block)
	car.up = 2.6
	_ride()
	t.sfx("metal", .5)
	var c0: Vector3 = car.p
	var inn: Vector3 = (t.spot("saghat") - c0) * Vector3(1, 0, 1)
	inn = inn.normalized()
	t.shot(c0 + inn * 5.0 + Vector3(0, 6.0, 0), c0 + Vector3(0, 3.0, 0), 52)
	await t.wait(1.5)
	car.cam = inn * 3.1 + inn.cross(Vector3.UP) * .8 + Vector3(0, 1.8, 0)
	await t.say(Story2.T.price)
	# Тау бір естелікті алады: қайсысын екенін ойыншы таңдайды
	t.ui.ask(Story2.PRICE.map(func(q): return q[0]))
	var i: int = await t.ui.done
	t.lost = Story2.PRICE[i][1]
	t._store("rise")
	t.mark("price")
	t.sfx("whisper", .8, 0.0)
	await t.wait(1.0)
	await t.say([["Ерен", Story2.PRICE[i][2]]])
	await t.fade(1.0, 1.4)
	car = {}
	t.g.deck = Vector4.ZERO
	t.w.indoors(false)
	await _dawn(i)

func _chasers() -> void:
	for i in 4:
		var m := goblin(stair(-9.0 - i * 1.5), stair(0), i)
		m.set_meta("run", true)
		t.light(m, Color(1, .60, .28), 1.2, 6.0, Vector3(.3, 1.1, -.4)).shadow_enabled = false
		gobs.append(m)

func _chase_step(m: WEren, at: float, dt: float) -> void:
	var p := stair(at, sin(at * .7 + m.get_index()) * .5)
	var d := WTale.flat(stair(at + 1.0) - stair(at)).normalized()
	m.foot(dt, d, true, false)                      # қалпы үшін ғана: орнын төменде өзіміз қоямыз
	m.global_position = p
	m.vel = d * 5.6
	m.grounded = true
	m.yaw = atan2(-d.x, -d.z)

## Баспалдақтың шетінен құлатпайды
func _rail(m: float) -> void:
	var o: Vector3 = t.spot("saghat")
	var p: Vector3 = t.hero.global_position
	var d := WTale.flat(p - o)
	var r := clampf(d.length(), STAIR - .85, STAIR + .95)
	if m > RUN - 3.0:
		r = d.length()
	var y: float = maxf(p.y, stair(m).y - .1)
	t.hero.global_position = Vector3(o.x, y, o.z) + d.normalized() * r

func _lift(p: Vector3) -> void:
	var n := Node3D.new()
	t.add_child(n)
	t.things.append(n)
	n.global_position = p
	var wood: Material = t.mat(Color(.36, .23, .13), .9)
	var rope: Material = t.mat(Color(.55, .43, .26), .95)
	var o: Vector3 = t.spot("saghat")
	n.rotation.y = atan2(p.x - o.x, p.z - o.z)
	var q := Node3D.new()                           # баспалдақтан салынған көпір: орнында қалады
	t.add_child(q)
	t.things.append(q)
	q.global_transform = n.global_transform
	Kit.part(q, Kit.box(1.3, .10, 4.4), wood, Vector3(0, -.06, 3.6))
	for i in 7:
		Kit.part(n, Kit.box(.40, .09, 2.9), wood, Vector3((i - 3) * .42, -.05, 0))
	for x in [-1.38, 1.38]:
		Kit.part(n, Kit.box(.07, .07, 2.8), wood, Vector3(x, .9, 0))
		for z in [-1.35, 1.35]:
			Kit.part(n, Kit.cone(.04, .05, 1.0, 7), wood, Vector3(x, .45, z))
			Kit.part(n, Kit.tube([Vector3(x, .9, z), Vector3(0, 3.6, 0)], .018, .018, 5), rope)
	Kit.part(n, Kit.tube([Vector3(0, 3.6, 0), Vector3(0, 120.0, 0)], .035, .035, 5), rope)
	Kit.part(n, Kit.box(.15, .20, .15), t.mat(Color(1, .62, .24), .5, 2.6), Vector3(0, 2.7, 0))
	t.light(n, Color(1, .64, .32), 2.2, 9.0, Vector3(0, 2.4, 0))
	car = {n = n, p = p, up = 0.0, cam = null}

func _ride() -> void:                           # көтеріліп бара жатқан тақтай: адамдар үстінде тұрады
	while car and is_instance_valid(car.n):
		var dy: float = car.up * t.get_process_delta_time()
		car.p.y += dy
		car.n.global_position = car.p
		t.g.deck.y = car.p.y
		for m in [t.hero, tuime]:
			m.global_position.y = car.p.y
			m.grounded = true
		if car.cam != null:
			t.shot(car.p + car.cam, car.p + Vector3(0, 1.15, 0), 48)
		await t.frame

# ---------------------------------------------------------------- таң: тау сыртында
func _dawn(pick: int) -> void:
	for m in gobs:
		m.queue_free()
	gobs.clear()
	toq.queue_free()
	toq = null
	t.w.day.hour = 6.9
	t.w.sound.loops.calm.stream_paused = false
	var f := func(x: float, z: float) -> Vector3: return t.spot("tuime", x, z)
	var mid: Vector3 = f.call(0, 14.0)
	t.put(f.call(-1.1, 14.0), f.call(1.0, 14.0))
	stand(tuime, f.call(1.0, 13.4), t.hero.global_position)
	t.add_qyrau(f.call(1.3, 14.9), t.hero.global_position)
	t.q_look = t.hero.global_position
	t.add_pyraq(f.call(-7.0, 9.0), mid)
	t._stand(t.pyraq)
	t.press = Vector4(mid.x, mid.y, mid.z, 13.0)
	var out: Vector3 = (f.call(0, 20) - f.call(0, 10)).normalized()
	t.shot(mid + out * 5.0 + Vector3(0, 1.7, 0), mid + Vector3(0, 1.1, 0), 46)
	t.fade(0.0, 1.4)
	await t.wait(1.8)
	t.mark("dawn")
	await t.say(Story2.PRICE[pick][3])
	t.shot(t.hero.global_position + out * 2.7 + Vector3(0, 1.8, 0), t.hero.global_position + Vector3(0, 1.58, 0), 40)
	await t.say(Story2.T.forgot)
	t.shot(tuime.global_position + out * 1.7 + Vector3(0, 1.3, 0), tuime.global_position + Vector3(0, 1.12, 0), 42)
	await t.say(Story2.T.join)
	t.shot(mid + out * 6.4 + Vector3(0, 2.0, 0), mid + Vector3(0, 1.2, 0), 46)
	await t.say(Story2.T.next)
	await t.fade(1.0, 1.0)
	# Оларды тағы біреу көріп тұр
	var at: Vector3 = f.call(9.0, 47.0)
	var to: Vector3 = WTale.flat(mid - at).normalized()
	var boy := WEren.new()
	t.add_child(boy)
	t.things.append(boy)
	boy.setup(t.g)
	boy.rig.scale = Vector3(.86, .90, .86)
	boy.rig.mats.hair.set_shader_parameter("shave", 1.0)
	_dye(boy, "cape", Color(.20, .27, .12))
	_dye(boy, "cloth", Color(.26, .22, .12))
	stand(boy, at, mid)
	t.extras.append(boy)
	var rt := to.cross(Vector3.UP)
	t.press = Vector4(at.x, at.y, at.z, 9.0)
	t.shot(at - to * 3.2 + rt * .9 + Vector3(0, 1.85, 0), at + to * 14.0 + Vector3(0, .8, 0), 44)
	t.fade(0.0, 1.0)
	await t.wait(1.6)
	t.mark("boy")
	await t.say(Story2.T.boy)
	await t.fade(1.0, 1.4)
	t.ui.big("Жалғасы бар", 3.4)
	await t.wait(3.5)
