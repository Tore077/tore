class_name WTale extends Node3D
## Сюжеттің бірінші бөлігі ашық әлемнің өзінде (сценарийі docs/birinshi-bolik.md, мәтіні scripts/story1.gd).
signal frame
const SAVE := "user://tale.cfg"
# көріністің ауа райы (world.gd: front): бұлты, жаңбыры. Өткен күн жылы, қазіргі дүние суық, таң атқанда қайта жылынады
const SKY := {past = Vector2(0, 0), home = Vector2(.18, 0), den = Vector2(.55, 0), hatch = Vector2(.5, 0), gorge = Vector2(.8, .10), pyraq = Vector2(.2, 0), storm = Vector2(.8, 0), shore = Vector2(1, .30), trail = Vector2(.9, .16), forge = Vector2(.4, 0), clock = Vector2(.4, 0), rise = Vector2(.45, 0), fog = Vector2(.6, 0), dream = Vector2(0, 0), wake = Vector2(.1, 0), gate = Vector2(.30, 0), saule = Vector2(.12, 0), root = Vector2(.25, 0), ride = Vector2(.34, 0), alan = Vector2(.22, 0)}
const ORDER := ["past", "home", "den", "hatch", "gorge", "pyraq", "storm", "shore", "trail", "forge", "clock", "rise", "fog", "dream", "wake", "gate", "saule", "root", "ride"]
const SOON := []              # жасалып жатқан көрініс: ойында әлі жоқ, тек --from=АТЫ арқылы ашылады
const BAG := {Шоқ = "Шоқты", Көмбе = "Көмбені", Аждар = "Аждарды"}
# Шатқал: tools/world/places.py ішіндегі shatqal() осымен бірдей
const GORGE := Vector2(12480, -20)
const GORGE_DIR := 75.0
const SCREE := [[-74, 1], [-30, -1], [14, 1], [58, -1], [98, 1]]
const POSTS := [[-52, -1], [-8, 1], [36, -1], [80, 1]]
const MEADOW := Vector2(8710, 743)
const SHORE := Vector2(4335, 205)
# Ұшу жолы: батыс жаға, дауылдың ішімен оңтүстікке, сосын ашық теңізбен далаға
const PATH := [[7760, 150, 930], [7330, 170, 985], [6985, 190, 860], [6935, 200, 620], [6922, 200, 380], [6950, 195, 130], [6700, 170, -90], [6050, 130, -20], [5300, 95, 90], [4700, 60, 180], [4420, 26, 203]]
var w                               # world.gd
var g: WGround
var hero: WEren
var ui: WTalk
var control := false
var used := false
var time := 0.0
var scene := ""
var name_ := "Балапан"
var name2 := "Кіші балапан"            # екінші балапан (4-бөліктің соңында шығады)
var calm := 0.0                     # дауылдың ортасындағы тыныштық
var cine = null                     # {pos, look, fov, rate, play}: play болса, ойыншы ұшып жүр, жазу мен мақсат көрінеді
var shot_t := 0.0                   # соңғы кадр қойылған сәт
var _eye_p := Vector3.ZERO
var _cin := {}                      # кино камерасының қазіргі орны
var hp := 5
var full := 5
var safe := 0.0
var baby: WBeast
var baby_at := ""                   # shoulder, ground
var baby_spot := Vector3.ZERO
var baby_look = null
var ulan: WBeast
var lift := 0.0
var pyraq: WBeast
var qyrau: WEren
var q_look = null
var q_swing := 0.0
var q_cut := 0
var foes: Array[WFoe] = []
var things: Array[Node3D] = []
var lamp: OmniLight3D
var fire: Node3D
var fire_l: OmniLight3D
var heat := 1.0
var egg: Node3D
var egg_l: OmniLight3D
var bow: Node3D
var armed := false
var pull := 0.0
var arrows := []
var pose := ""                      # touch, lie, sit, egg
var touch = null
var roll := 0.0
var roll_d := Vector3.ZERO
var loud := 0.0
var fuss := 0.0
var hush := 0.0
var turn_t := 0.0
var way = null                      # боттың баратын жері
var bot := {}                       # боттың қалауы: {pet, lie, fly: Vector2}
var bits := []                      # {p орны, t жазуы, say, snd, mem, n}
var mem := []                       # табылған естеліктер
var last := ""                      # сынаққа: соңғы болған оқиға
var _lmb := false
var _shot := false
var _space := false
var _e := false
var _rmb := false
var _stone := 0.0
var _step := 0.0
var _sounds := {}
var press := Vector4.ZERO           # осы жердегі шөп жатып қалады: жақын кадрды жаппайды
var extras: Array[WEren] = []       # жай тұрған адамдар
var soft: OmniLight3D               # кино кезінде камерадан түсетін жұмсақ жарық: бет қап-қара болып қалмайды
var lost := ""                      # Терең Тауда қалған естелік
var hammer_k := 1.0                 # балға сермеу: 1 көтерілген, 0 төске тиді
var deep: WDeep                     # 1-тараудың екінші бөлігі: world/deep.gd
var fight: WFight                    # қылыш, от, нысанаға алу: world/fight.gd
var mist: WMist                     # 1-тараудың үшінші бөлігі: world/mist.gd
var agash: WAgash                   # 1-тараудың төртінші бөлігі: world/agash.gd
var speech: WSpeech                 # сөйлеген адамның беті, тыңдағанның көзі: world/speech.gd
var lens: WLens                     # әңгіменің камерасы: world/lens.gd
var baby_run := 0.0                 # балапан жерде қанша жылдам жүреді (0: көрініске қарай)
var baby_doze := 0.0                # балапан ұйықтап жатыр ма: 0..1
var baby_hold := Callable()         # балапанды біреу ұстап тұр: орнын осы береді
var stuck := false                  # Ұланның басы құдықта
var _open := true

static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)

static func saved() -> bool:
	var c := ConfigFile.new()
	return c.load(SAVE) == OK and c.get_value("a", "at", "") in ORDER

func _init(world) -> void:
	w = world
	g = w.ground
	hero = w.me.eren
	ui = WTalk.new(w.ui)
	deep = WDeep.new(self)
	mist = WMist.new(self)
	agash = WAgash.new(self)
	fight = WFight.new(self)
	speech = WSpeech.new(self)
	lens = WLens.new(self)
	w.ui.hud.add_child(ui)

func start(from := "") -> void:
	var c := ConfigFile.new()
	c.load(SAVE)
	name_ = c.get_value("a", "name", "Балапан")
	name2 = c.get_value("a", "name2", "Кіші балапан")
	mem = c.get_value("a", "mem", []).duplicate()
	lost = c.get_value("a", "lost", "")
	if from == "":
		from = c.get_value("a", "at", "past")
	if not from in ORDER + SOON and from != "alan":
		from = "past"
	if from == "past":
		mem = []
	w.me.alone = true
	if w.me.steed:                       # сюжетте өз Пырағы бар
		w.me.steed.queue_free()
		w.me.steed = null
	w.me.on = "foot"
	w.me.dragon.visible = false
	w.me.dragon.put(Vector3(0, 1300, -7000), 0.0, 0.0)
	w.life.hide_looks = ["ulan"]
	w.day.speed = 0.0
	hero.extra = _pose
	_gear()
	ui.veil.color.a = 1.0
	if from == "alan":
		scene = from
		_clear()
		fight.arena()
	else:
		_run(from)

func close() -> void:
	_open = false
	_clear()
	_nest(true)
	hero.extra = Callable()
	hero.talk = Callable()
	hero.mind = {}
	hero.rig.jaw = 0.0
	hero.rig.purse = 0.0
	hero.rig.mood = Vector3.ZERO
	hero.rig.look = Vector2.ZERO
	hero.rig.rotation = Vector3.ZERO
	hero.rig.position = Vector3.ZERO
	hero.rig.sk.position = Vector3.ZERO
	hero.visible = true
	w.me.alone = false
	w.me.slow = 1.0
	w.me.jumps = true
	w.me.runs = true
	w.me.eye_h = 1.62
	w.me.reach = 4.0
	w.me.dragon.visible = true
	w.life.hide_looks = []
	w.day.eye = 1.0
	w.ui.prompt.text = ""
	var p := hero.global_position
	w.me.place(p.x, p.z, 120.0, w.me.look.x)
	w._settings()
	ui.queue_free()
	for n in [lamp, bow, egg, soft]:
		if is_instance_valid(n):
			n.queue_free()

func _run(from: String) -> void:
	var list: Array = ORDER if from in ORDER else SOON
	for i in range(list.find(from), list.size()):
		scene = list[i]
		_store(scene)
		_clear()
		_nest(ORDER.find(scene) < ORDER.find("hatch") and scene in ORDER)
		mark(scene)
		await call("_" + scene)
	_store("")
	mark("end")
	w.end_tale()
	w.ui.show_state("play")
	w.ui.say("Екі балапан да оянды. Естелік: %d / 5. Жалғасы: Ордатас" % mem.size(), 10.0)

func _store(at: String) -> void:
	var c := ConfigFile.new()
	c.set_value("a", "at", at)
	c.set_value("a", "name", name_)
	c.set_value("a", "name2", name2)
	c.set_value("a", "mem", mem)
	c.set_value("a", "lost", lost)
	c.save(SAVE)

func mark(t: String) -> void:
	last = t
	if bot:
		print("  белгі ", t, " %.0f с" % time)

# ---------------------------------------------------------------- кадр сайын
func tick(dt: float) -> void:
	time += dt
	safe = maxf(safe - dt, 0.0)
	loud = maxf(loud - dt * .9, 0.0)
	_stone = maxf(_stone - dt, 0.0)
	var e: bool = control and (Input.is_physical_key_pressed(KEY_E) or Input.is_joy_button_pressed(0, JOY_BUTTON_Y))
	used = e and not _e
	_e = e
	_near_bits()
	speech.tick(dt)
	lens.tick()
	var me: WPlayer = w.me
	if scene != "storm":
		var was := hero.global_position
		if pose != "sit":
			_dodge(dt)
			fight.before(dt)
			me.tick(dt)
		else:
			hero._t += dt
			_pose(dt)
			hero.finish(dt, 10.0)
		_noise_of_steps(was, dt)
	if armed:
		_bow(dt)
	_arrows(dt)
	for f in foes:
		f.step_foe(dt)
	_baby(dt)
	_kid(dt)
	fight.tick(dt)
	_ulan(dt)
	_people(dt)
	_idle_pyraq(dt)
	deep.tick(dt)
	mist.tick(dt)
	agash.tick(dt)
	_flames(dt)
	if cine:
		# Ойыншының камерасы әр кадрда орнын қайта қояды (me.tick), сондықтан кадрдың өз орны _cin ішінде жүреді
		var c: Camera3D = w.cam
		if _cin.is_empty():
			_cin = {p = c.global_position, d = -c.global_basis.z, f = c.fov}
		var k := 1.0 - exp(-dt * float(cine.get("rate", 99.0)))
		var p: Vector3 = cine.pos
		p.y = maxf(p.y, g.height(p.x, p.z) + .3)
		_cin.p = _cin.p.lerp(p, k)
		var to: Vector3 = (cine.look - _cin.p).normalized()
		_cin.d = _cin.d.slerp(to, k).normalized() if k < .9 and _cin.d.dot(to) > -.99 else to
		_cin.f = lerpf(_cin.f, cine.fov, k)
		var q: float = w.me.shake * .05
		c.global_position = _cin.p + Vector3(sin(time * 31.0), sin(time * 37.0 + 1.0), sin(time * 29.0 + 2.0)) * q
		c.look_at(c.global_position + _cin.d)
		c.fov = _cin.f
	else:
		_cin = {}
	if cine:          # фотоаппараттың жарқылындай қарсы алдынан емес, күн жақ қырынан: беттің пішіні көрінсін
		var far_: float = cine.pos.distance_to(cine.look)
		var x: Vector3 = w.cam.global_basis.x
		soft.global_position = w.cam.global_position + x * far_ * (.75 if x.dot(w.day.sun.global_basis.z) >= 0.0 else -.75) + Vector3(0, far_ * .32, 0)
	soft.light_color = Color(1, .96, .92).lerp(Color(1, .87, .74), 1.0 if w.inside else smoothstep(.1, .6, w.day.night()))          # күндіз жылы шам беттің түсін қызғылт сары қылып жібереді
	soft.light_energy = lerpf(2.1, .35, w.day.night()) * clampf(pow(cine.pos.distance_to(cine.look) / 2.8, 1.7), .14, 1.0) if cine else 0.0          # жақын кадрда бетті ағартып жібермесін
	_eye(dt)
	ui.want_bars = 1.0 if cine and not cine.has("play") else 0.0
	ui.tick(dt)
	frame.emit()

## Жақын кадрда камера көз сияқты үйренеді: шамның жанында бет ағарып кетпейді, қараңғыда мүлде жоғалмайды
func _eye(dt: float) -> void:
	var want := 1.0
	var d: float = cine.pos.distance_to(cine.look) if cine else 99.0
	if d < 4.5:
		var n: Vector3 = (cine.pos - cine.look) / d
		var e := 0.0                 # бетке түскен шам жарығы, күннің жарығымен бір өлшемде
		for l: OmniLight3D in get_tree().get_nodes_in_group("lit"):
			var v: Vector3 = l.global_position - cine.look
			var r := maxf(v.length(), .25)
			if l != soft and r < l.omni_range and l.light_energy > .01 and l.is_visible_in_tree():
				e += l.light_energy * l.light_color.get_luminance() * pow(1.0 - pow(r / l.omni_range, 4.0), 2.0) / pow(r, l.omni_attenuation) * clampf(v.dot(n) / r * .7 + .3, 0.0, 1.0)
		var open: float = lerpf(1.0, 2.5, w.day.night())          # түнде кадр онсыз да ашық түсіріледі
		want = clampf(1.35 / maxf(e * open, .01), .34, 1.0)
		soft.light_energy = maxf(soft.light_energy, (.42 / open - e) * d)
		if is_instance_valid(baby) and baby.is_visible_in_tree() and baby.rig.at("head").origin.distance_to(cine.look) < .9:
			soft.light_energy = maxf(soft.light_energy, .55 * d)          # балапанның терісі қою: от жақтан түссе, беті қап-қара болады
	var c: Vector3 = w.cam.global_position
	w.day.eye = want if c.distance_to(_eye_p) > .8 and d < 4.5 else lerpf(w.day.eye, want, 1.0 - exp(-dt * 3.0))          # кадр ауысса, бірден
	_eye_p = c

func wait(sec: float) -> void:
	var t := 0.0
	while t < sec:
		await frame
		t += get_process_delta_time()

func people() -> Array:
	return get_tree().get_nodes_in_group("adam").filter(func(m): return not m.is_queued_for_deletion())

func _named(s: String) -> String:
	return s.replace("{ат2}", name2).replace("{ат}", name_)

## wide: әдейі алыстан көрсетілетін кадр, камера сөйлегенге жақындамайды
func say(list: Array, wide := false) -> void:
	lens.begin(wide)
	for i in list.size():
		var q: Array = list[i]
		if not wide:
			lens.line(_named(q[0]), i, q[1])
		ui.say(_named(q[0]), _named(q[1]), q[2] if q.size() > 2 else "")
		sfx("tick", 1.0, -16)
		await ui.done
	ui.quiet()
	lens.done()

func fade(to: float, sec := .8) -> void:
	var a := ui.veil.color.a
	var t := 0.0
	while t < 1.0:
		await frame
		t += get_process_delta_time() / sec
		ui.veil.color.a = lerpf(a, to, minf(t, 1.0))

func sfx(n: String, pitch := 1.0, vol := -4.0) -> void:
	w.sound.hit("res://sounds/%s.wav" % n, vol, pitch)

func hint(t: String) -> void:
	ui.base = t

func aim(id: String) -> void:
	ui.goal.text = "Мақсат: " + Story3.GOAL.get(id, Story1.GOAL.get(id, Story2.GOAL.get(id, Story4.GOAL.get(id, "")))) if id != "" else ""

## Ойынды тоқтатпай айтылатын сөз: {ат} орнына балапанның аты
func chat(list: Array) -> void:
	ui.bark(list.map(func(q): return q.map(_named)))

func bark(id: String) -> void:
	chat(Story1.B[id])
	if Story1.B[id][0][0] == "{ат}":
		sfx("chirp", 1.4 + randf() * .3, -9)

# ---------------------------------------------------------------- ұсақ заттар мен естеліктер
func bit(p: Vector3, t: String, line: Array, snd: String, id := "") -> void:
	var n: Node3D = null
	if id != "":
		if id in mem:
			return
		n = Node3D.new()
		add_child(n)
		n.global_position = p + Vector3(0, .32, 0)
		_token(n, id)
		light(n, Color(1, .82, .45), .8, 2.6, Vector3(0, .3, 0))
		Kit.sparks(n, Color(1, .86, .5), 8, 1.6, .014, {speed = .45, radius = .25})
		things.append(n)
	bits.append({p = p, t = t, say = line, snd = snd, mem = id, n = n})

## Көріністің ұсақ заттары. at: [x, z] орнын әлемдегі нүктеге айналдырады
func keep_bit(list: Array, at: Callable) -> void:
	for q in list:
		bit(at.call(q[0]), q[1], q[2], q[3])

func keep(p: Vector3, id: String) -> void:
	var m: Array = Story1.MEM[id]
	bit(p, "алу: " + m[0], ["Ерен", m[1]], "chirp" if id == "scale" else "tick", id)

func _token(n: Node3D, id: String) -> void:
	thing(n, "est_" + id, Vector3.ZERO, Vector3(24 if id == "scale" else 0, 0, 0))

func _near_bits() -> void:
	ui.extra = ""
	for b in bits:
		if b.n:
			b.n.rotation.y = time * .9
			b.n.position.y = b.p.y + .34 + sin(time * 2.0) * .05
	if not control or pose != "" or scene == "storm":
		return
	for b in bits:
		if near(b.p, 1.9):
			ui.extra = "E   " + b.t
			if used:
				used = false
				bits.erase(b)
				ui.extra = ""
				ui.bark([b.say])
				sfx(b.snd, 1.6 if b.mem else .8, -2)
				if b.mem:
					mem.append(b.mem)
					_store(scene)
					mark("естелік " + b.mem)
					toast("Естелік табылды: %s  (%d / 5)" % [Story1.MEM[b.mem][0], mem.size()], 4.5)
					Kit.burst(self, b.n.global_position, Color("ffd98a"), 24, 2.4, .02)
					b.n.queue_free()
			return

func toast(t: String, sec := 5.0) -> void:
	ui.tip = t
	ui.tip_t = sec

func shot(pos: Vector3, look: Vector3, fov := 46.0, rate := 99.0) -> void:
	if cine == null or cine.pos.distance_to(pos) + cine.look.distance_to(look) > .6:          # сілкінген кадр жаңа кадр емес
		shot_t = time
	cine = {pos = pos, look = look, fov = fov, rate = rate}

func free_hands() -> void:
	cine = null
	control = true
	w.me._cam = Vector3.ZERO

func on(x: float, z: float) -> Vector3:
	return Vector3(x, g.height(x, z), z)

func put(p: Vector3, face: Vector3) -> void:
	hero.global_position = Vector3(p.x, maxf(g.height(p.x, p.z), p.y - 1.0), p.z)
	hero.vel = Vector3.ZERO
	hero.grounded = true
	hero.yaw = atan2(p.x - face.x, p.z - face.z)
	w.me.look = Vector2(hero.yaw, -.08)
	w.me._cam = Vector3.ZERO
	w.me.on = "foot"

## Баспалдақ не тақтай сияқты жерден биік нәрсенің үстіне қояды
func put_on(p: Vector3, face: Vector3) -> void:
	put(p, face)
	hero.global_position = p

func near(p: Vector3, r: float) -> bool:
	return flat(hero.global_position - p).length() < r

func edible() -> bool:
	return control and hp > 0

## Орынның өз остері: +Z қарайтын жағы
func spot(id: String, x := 0.0, z := 0.0, y := 0.0) -> Vector3:
	for p in w.places_list:
		if p.id == id:
			var a := deg_to_rad(float(p.dir))
			var q := on(p.wx + x * cos(a) + z * sin(a), p.wz - x * sin(a) + z * cos(a))
			return q + Vector3(0, y, 0)
	return Vector3.ZERO

func gorge(z: float, x := 0.0) -> Vector3:
	var a := deg_to_rad(GORGE_DIR)
	x += sin(z * .035) * 2.5
	return on(GORGE.x + x * cos(a) + z * sin(a), GORGE.y - x * sin(a) + z * cos(a))

func gorge_z(p: Vector3) -> float:
	var a := deg_to_rad(GORGE_DIR)
	return (p.x - GORGE.x) * sin(a) + (p.z - GORGE.y) * cos(a)

func _clear() -> void:
	agash.clear()
	deep.clear()
	mist.clear()
	fight.clear()
	baby_run = 0.0
	baby_doze = 0.0
	baby_hold = Callable()
	hammer_k = 1.0
	for f in foes:
		f.queue_free()
	foes.clear()
	for n in things:
		if is_instance_valid(n):
			n.queue_free()
	things.clear()
	for a in arrows:
		a.n.queue_free()
	arrows.clear()
	for n in [baby, kid, ulan, pyraq, qyrau]:
		if is_instance_valid(n):
			n.queue_free()
	baby = null
	kid = null
	kid_hold = Callable()
	kid_doze = 0.0
	kid_look = null
	ulan = null
	pyraq = null
	qyrau = null
	fire = null
	fire_l = null
	if lamp:
		lamp.visible = false
		egg.visible = false
		bow.visible = false
	armed = false
	pose = ""
	stuck = false
	press = Vector4.ZERO
	extras.clear()
	_child(false)
	ui.tip_t = 0.0
	touch = null
	way = null
	cine = null
	control = false
	calm = 0.0
	hp = 5
	hush = 0.0
	ui.hearts = -1
	ui.meter = {}
	ui.cross = -1.0
	hint("")
	aim("")
	bits.clear()
	ui.queue.clear()
	ui._chat_t = 0.0
	w.me.slow = 1.0
	w.me.jumps = true
	w.me.runs = true
	w.me.eye_h = 1.62
	w.me.reach = 4.0

# ---------------------------------------------------------------- заттар
func mat(c: Color, rough := .8, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m

var _things := {}
## Ұсақ заттың нағыз моделі: tools/world/props_e.py
func thing(p: Node3D, part: String, pos := Vector3.ZERO, deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	if not _things.has(part):
		_things[part] = WMesh.make("props", part, w.places.mat("zat"))
	return Kit.part(p, _things[part], null, pos, deg, scl)

var _halo: StandardMaterial3D
## Шамның айналасындағы жұмсақ шұғыла
func halo(p: Node3D, at: Vector3, r := .5) -> MeshInstance3D:
	if _halo == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, .10, .34, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1), Color(.52, .52, .52), Color(.13, .13, .13), Color(0, 0, 0)])
		var x := GradientTexture2D.new()
		x.gradient = g
		x.fill = GradientTexture2D.FILL_RADIAL
		x.fill_from = Vector2(.5, .5)
		x.fill_to = Vector2(1, .5)
		_halo = StandardMaterial3D.new()
		_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_halo.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_halo.disable_fog = true
		_halo.albedo_color = Color(1, .56, .22)
		_halo.albedo_texture = x
	var q := QuadMesh.new()
	q.size = Vector2(2, 2) * r
	var n := Kit.part(p, q, _halo, at)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func light(p: Node3D, c: Color, e: float, r: float, at := Vector3.ZERO) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = e
	l.omni_range = r
	l.position = at
	l.add_to_group("lit")
	p.add_child(l)
	return l

func _gear() -> void:
	lamp = light(self, Color(1, .66, .34), 2.6, 15.0)
	lamp.shadow_enabled = false
	lamp.visible = false
	soft = light(self, Color(1, .87, .74), 0.0, 7.0)
	soft.shadow_enabled = false
	soft.light_specular = 0.1
	bow = Node3D.new()
	add_child(bow)
	var pts := []
	for i in 13:
		var t := i / 6.0 - 1.0
		pts.append(Vector3(0, t * .62, .20 * t * t - .04))
	Kit.part(bow, Kit.tube(pts, .017, .017, 7), mat(Color(.20, .11, .06), .5))
	Kit.part(bow, Kit.tube([pts[0], Vector3(0, 0, .16), pts[12]], .003, .003, 4), mat(Color(.8, .76, .66)))
	bow.visible = false
	egg = Node3D.new()
	add_child(egg)
	_egg(egg, .30)
	egg_l = light(egg, Color(1, .5, .2), 0.0, 2.6, Vector3(0, .05, -.35))
	egg.visible = false

func _egg(p: Node3D, h: float) -> MeshInstance3D:
	return Kit.part(p, _shell(h * .36), WLook.skin({tone = Color(.34, .13, .07), under = Color(.62, .36, .16), accent = Color(.12, .05, .04), layer = 3.0, size_a = h * 1.1, size_b = h * .42, bump = .8, rough = .5}))

## Жұмыртқаның қабыршақты қабығы. Материалына бастапқы орны (CUSTOM0) мен нормалі (COLOR) керек
func _shell(r: float) -> ArrayMesh:
	var a := Kit.ball(r, 28, 18).get_mesh_arrays()
	var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c0 := PackedFloat32Array()
	var col := PackedColorArray()
	for i in p.size():
		var v := p[i] / r
		var q := Vector3(v.x, v.y * 1.36, v.z) * (1.0 - .13 * v.y)          # үстіңгі жағы сәл сүйір
		q.y = v.y * 1.36
		p[i] = q * r
		n[i] = Vector3(n[i].x, n[i].y / 1.36 + .08, n[i].z).normalized()
		c0.append_array([p[i].x, p[i].y, p[i].z])
		col.append(Color(n[i].x * .5 + .5, n[i].y * .5 + .5, n[i].z * .5 + .5, .35))
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = col
	a[Mesh.ARRAY_CUSTOM0] = c0
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m

## Ұядағы жұмыртқаның сақина-сақина қыры жоғалып, беті жұмыр болады
func _round(src: ArrayMesh) -> ArrayMesh:
	var a := src.surface_get_arrays(0)
	var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var sum := {}
	for i in p.size():
		if col[i].a <= .004:
			var k := Vector3i(p[i] * 500.0)
			sum[k] = sum.get(k, Vector3.ZERO) + n[i]
	for i in p.size():
		if col[i].a <= .004:
			n[i] = (sum[Vector3i(p[i] * 500.0)] as Vector3).normalized()
	a[Mesh.ARRAY_NORMAL] = n
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, src.surface_get_material(0))
	return m

## Балапан туған соң ұяда жұмыртқа қалмайды: екіншісі Ереннің қолында
var _nests := {}
func _nest(full_: bool) -> void:
	var pl: WPlaces = w.places
	for key in pl.meshes:
		if not key.begins_with("ungir/") :
			continue
		if _nests.is_empty():
			var src: ArrayMesh = pl.meshes[key]
			var a := src.surface_get_arrays(0)
			var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
			var ix := PackedInt32Array()
			for i in range(0, a[Mesh.ARRAY_INDEX].size(), 3):
				if col[a[Mesh.ARRAY_INDEX][i]].a > .004:           # 0: қабыршақ, ал ұяда тек жұмыртқа қабыршақты
					ix.append_array([a[Mesh.ARRAY_INDEX][i], a[Mesh.ARRAY_INDEX][i + 1], a[Mesh.ARRAY_INDEX][i + 2]])
			a[Mesh.ARRAY_INDEX] = ix
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			m.surface_set_material(0, src.surface_get_material(0))
			_nests = {full = _round(src), bare = m, src = src}
		for n in pl.get_children():
			if n is MultiMeshInstance3D and n.multimesh.mesh in [_nests.full, _nests.bare, _nests.src]:
				n.multimesh.mesh = _nests.full if full_ else _nests.bare

## Жалын: n тіл, big үлкендігі (метр)
func blaze(p: Node3D, n: int, big: float, up := 0.0) -> MultiMesh:
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = n
	for i in n:
		var a := i * 1.4
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(cos(a), 0, sin(a)) * (.24 if i else 0.0)))
		mm.set_instance_custom_data(i, Color(0, big, .5, .2))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = load("res://world/fire.gdshader")
	mi.material_override = m
	mi.position.y = up
	mi.custom_aabb = AABB(Vector3(-6, -2, -6), Vector3(12, 12, 12))
	p.add_child(mi)
	return mm

func campfire(at: Vector3) -> void:
	fire = Node3D.new()
	add_child(fire)
	things.append(fire)
	fire.global_position = at
	thing(fire, "oshaq")
	fire.set_meta("f", blaze(fire, 5, .6, .15))
	fire_l = light(fire, Color(1, .56, .24), 3.0, 17.0, Vector3(0, 1.1, 0))
	fire_l.shadow_enabled = false

func _flames(dt: float) -> void:
	if fire:
		var k := clampf(heat, .1, 1.2)
		for i in 5:
			(fire.get_meta("f") as MultiMesh).set_instance_custom_data(i, Color(0, (.20 + .42 * k) * (1.0 if i == 0 else .72), .5, .2))
		fire_l.light_energy = 3.4 * k * (1.0 + sin(time * 13.0) * .06 + sin(time * 23.7) * .05)
	if lamp.visible:
		lamp.global_position = hero.global_position + Vector3(0, 1.5, 0) - hero.global_basis.z * .45 + hero.global_basis.x * .45
		lamp.light_energy = 2.6 * (1.0 + sin(time * 11.0) * .05)
	if egg.visible:
		egg.global_transform = Transform3D(hero.global_basis.orthonormalized(), hero.global_position + Vector3(0, 1.18, 0) - hero.global_basis.z * .27)
	w.sound._to("flame", heat * clampf(1.0 - hero.global_position.distance_to(fire.global_position) / 14.0, 0, 1) * .5 if fire else 0.0, dt)

# ---------------------------------------------------------------- Ереннің қосымша қалыптары
func _pose(dt: float) -> void:
	var r := hero.rig
	if roll <= 0.0 and r.rotation.x < -1.5 and pose != "lie":          # домалап болды: толық айналым нөлмен бірдей
		r.rotation.x = 0.0
		r.position = Vector3.ZERO
	r.rotation.x = lerpf(r.rotation.x, -1.42 if pose == "lie" else 0.0, 1.0 - exp(-dt * 5.0))
	r.position.y = lerpf(r.position.y, .05 if pose == "lie" else 0.0, 1.0 - exp(-dt * 5.0))
	r.position.z = lerpf(r.position.z, .8 if pose == "lie" else 0.0, 1.0 - exp(-dt * 5.0))
	match pose:
		"lie":
			r.turn("head", .75)
			r.turn("neck", .45)
			for s in ["L", "R"]:
				r.turn("arm" + s, 2.3, 0, .35 if s == "L" else -.35)
				r.turn("fore" + s, .9)
		"sit":
			_sit(r, hero._t)
		"perch":
			WMist.perch(hero, 1.0, hero._t)
		"strike":
			deep.smite(hero, hammer_k, deep.hot)
		"egg":
			for s in ["L", "R"]:
				var e := 1.0 if s == "L" else -1.0
				r.turn("arm" + s, .55, 0, e * -.30)
				r.turn("fore" + s, 1.35, 0, e * -.85)
			r.turn("head", -.18)
	if touch != null:
		r.reach("R", r.sk.global_transform.affine_inverse() * (touch as Vector3))
	if hush > .05:
		r.turn("armL", .9 * hush, 0, -.2)
		r.turn("foreL", 2.2 * hush, 0, -.55 * hush)
	if armed and pull > .02:
		WFight.bend(r, pull, w.me.look.y)
	fight.pose(dt)
	if roll > 0.0:                          # алға домалау: бүк түсіп, бір айналады
		hero.quick = true
		WFight.tumble(r, 1.0 - roll / ROLL)

static func _sit(r: WRig, t: float) -> void:
	r.sk.position.y = -.52
	r.turn("hips", -.08)
	r.turn("spine", -.18 + sin(t * 1.4) * .012)
	r.turn("chest", -.12)
	r.turn("neck", .1)
	r.turn("head", -.05 + sin(t * .5) * .05, sin(t * .37) * .12)
	for s in ["L", "R"]:
		var e := 1.0 if s == "L" else -1.0
		r.turn("thigh" + s, 1.42, 0, e * .10)
		r.turn("shin" + s, -1.35)
		r.turn("foot" + s, 0)
		r.turn("arm" + s, .75, 0, e * -.16)
		r.turn("fore" + s, .7, 0, e * -.25)

const ROLL := .52
func _dodge(dt: float) -> void:
	var sp: bool = control and armed and (Input.is_physical_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(0, JOY_BUTTON_B) or bot.get("dodge", false))
	if sp and not _space and roll <= -.35:
		roll = ROLL
		safe = maxf(safe, ROLL + .06)
		roll_d = flat(hero.vel).normalized() if flat(hero.vel).length() > .8 else -hero.global_basis.z
		hero.yaw = atan2(-roll_d.x, -roll_d.z)
		hero.face = null
		sfx("dodge")
	_space = sp
	roll = maxf(roll - dt, -1.0)
	if roll > 0.0:
		var v := roll_d * 9.0 * (1.15 - .5 * (1.0 - roll / ROLL))
		hero.vel = Vector3(v.x, hero.vel.y, v.z)

func _noise_of_steps(was: Vector3, dt: float) -> void:
	var v := flat(hero.global_position - was).length() / dt
	_step += v * dt
	if _step < (1.7 if v > 3.6 else .85) or v < .3:
		return
	_step = 0.0
	if scene != "gorge" or not control:
		return
	var run := v > 3.6
	var scree := on_scree(hero.global_position)
	if scree:
		sfx("pebble", .9 + randf() * .2)
	noise(hero.global_position, (28.0 if run else 13.0) if scree else (23.0 if run else 4.0))

func on_scree(p: Vector3) -> bool:
	for s in SCREE:
		if flat(p - gorge(s[0], s[1] * 2.2)).length() < 3.7:
			return true
	return false

func noise(p: Vector3, r: float) -> void:
	loud = maxf(loud, r / 28.0)
	for f in foes:
		f.hear(p, r)
	if r < 6.0:
		return
	var m := mat(Color(1, .95, .8, .30))
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var ring := TorusMesh.new()
	ring.inner_radius = .965
	ring.outer_radius = 1.0
	ring.rings = 48
	ring.ring_segments = 3
	var n := Kit.part(self, ring, m, on(p.x, p.z) + Vector3(0, .3, 0), Vector3.ZERO, Vector3(.4, .1, .4))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "scale", Vector3(r * .5, .1, r * .5), .75).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, .75)
	tw.chain().tween_callback(n.queue_free)

# ---------------------------------------------------------------- садақ, тас
func aim_ray() -> Array:
	var c: Camera3D = w.cam
	return [c.global_position, -c.global_basis.z]

func _bow(dt: float) -> void:
	var down := fight.aiming()
	var shoot: bool = down and fight.trigger() or _lmb and not down and bot.has("draw")          # бот жіберіп атады
	if down and not _lmb:
		sfx("draw")
	if shoot and pull > .25 and not _shot:
		_loose(pull)
		pull = 0.0
		if down:
			sfx("draw", 1.1, -9)
	elif down:
		pull = minf(pull + dt / .85, 1.0)
	else:
		pull = maxf(pull - dt * 4.0, 0.0)
	_shot = shoot and down
	_lmb = down
	w.me.slow = .55 if down else .0 if fight.cut >= 0 else .35 if fight.heat > 0.0 else 1.0
	ui.cross = maxf(pull, .001) if down else -1.0
	ui.lock = down and _sight() != null
	var h := hero.rig.at("handR")
	bow.visible = true
	bow.global_transform = Transform3D(Basis.from_euler(Vector3(w.me.look.y if pull > .05 else -.9, hero.yaw, 0)), h.origin - h.basis.y * .09) if pull > .05 else hero.rig.at("chest") * Transform3D(Basis.from_euler(Vector3(0, PI, .55)), Vector3(0, .02, .20))

## Көздегіштің астында тұрған жау
func _sight() -> WFoe:
	var r := aim_ray()
	var best: WFoe = null
	var near_ := 1e9
	for f in foes:
		if f.alive():
			var v: Vector3 = f.center() - r[0]
			var along: float = v.dot(r[1])
			var off: float = (v - r[1] * along).length()
			if along > 0.0 and along < 70.0 and off < 1.1 * f.big + along * .02 and off < near_:
				near_ = off
				best = f
	return best

func _loose(k: float) -> void:
	var r := aim_ray()
	var to: Vector3 = r[0] + r[1] * 60.0
	var f := _sight()                        # нысанаға сәл тартады: ұшып бара жатқан жаудың алдын ала дәлдейді
	if f:
		to = f.center() + f.going * (f.center().distance_to(r[0]) / lerpf(34.0, 58.0, k))
	if bot.has("aim"):
		to = bot.aim
	var from := hero.global_position + Vector3(0, 1.45, 0) - hero.global_basis.z * .5
	var n := Node3D.new()
	add_child(n)
	thing(n, "jebe")
	n.global_position = from
	n.add_child(_streak())
	arrows.append({n = n, v = (to - from).normalized() * lerpf(34.0, 58.0, k), t = 0.0, d = 6.0 + 11.0 * k})
	sfx("shoot")

func _arrows(dt: float) -> void:
	for a in arrows.duplicate():
		a.t += dt
		if a.v == Vector3.ZERO:
			if a.t > 6.0:
				a.n.queue_free()
				arrows.erase(a)
			continue
		a.v.y -= 5.0 * dt
		var p: Vector3 = a.n.global_position
		var q: Vector3 = p + a.v * dt
		a.n.global_position = q
		a.n.look_at(q + a.v)
		for f in foes:
			if f.alive() and Geometry3D.get_closest_point_to_segment(f.center(), p, q).distance_to(f.center()) < 1.25 * f.big:
				var at: Vector3 = Geometry3D.get_closest_point_to_segment(f.center(), p, q)
				f.damage(a.d, a.v.normalized(), "arrow")
				ui.hit = 1.0
				sfx("hit", 1.5, -7)
				Kit.burst(self, at, Color("ffe2a8"), 10, 3.5, .014)
				a.n.get_child(a.n.get_child_count() - 1).queue_free()
				a.n.global_position = f.center().lerp(at, .45)          # оқ денесінде қадалып қалады
				a.n.reparent(f.rig)
				arrows.erase(a)
				break
		if arrows.has(a) and (q.y < g.height(q.x, q.z) or a.t > 4.0):
			a.v = Vector3.ZERO
			a.t = 0.0

func _throw() -> void:
	if _stone > 0.0 or hush > .3:
		return
	_stone = 1.2
	var d: Vector3 = -Basis.from_euler(Vector3(clampf(w.me.look.y + .42, -.2, 1.0), w.me.look.x, 0)).z
	var n := thing(self, "tas", hero.global_position + Vector3(0, 1.6, 0))
	sfx("dodge", 1.4)
	_fly_stone(n, d * 17.0)

func _fly_stone(n: Node3D, v: Vector3) -> void:
	var t := 0.0
	while is_instance_valid(n) and t < 4.0:
		await frame
		if not is_instance_valid(n):
			return
		var dt := get_process_delta_time()
		t += dt
		v.y -= 12.0 * dt
		var p := n.global_position
		var q := p + v * dt
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, q, 1))
		if hit and hit.normal.y < .6:
			v = v.bounce(hit.normal) * .3
			sfx("stone", 1.3)
		elif hit or q.y < g.height(q.x, q.z) + .05:
			sfx("stone", 1.0)
			noise(q, 21.0)
			break
		else:
			n.global_position = q
	if is_instance_valid(n):
		n.queue_free()

func hurt(prey) -> void:
	if prey == qyrau:
		sfx("metal", .9)
		q_swing = 1.0
		return
	if prey == hero and hp > 0 and roll > 0.0:
		fight.clean()
	if prey != hero or safe > 0.0 or hp <= 0:
		return
	hp -= 1
	pull = 0.0
	fight.cut = -1
	safe = 1.1
	ui.hearts = hp
	ui.hurt = 1.0
	w.me.shake = 1.4
	sfx("hurt")
	mark("тиді")

## Виверн жерге соғылды: шаң, дүрсіл
func slam(p: Vector3, big: float, near_: bool) -> void:
	sfx("thud", .8 / maxf(big, .6), 0.0)
	var d := hero.global_position.distance_to(p)
	w.me.shake = maxf(w.me.shake, clampf(1.3 * big - d * .09, 0.0, 1.6) + (.4 if near_ else 0.0))
	w.fx.puff(on(p.x, p.z), 1.6 * big)

func fell(f: WFoe) -> void:
	fight.stop(.12)
	fight.slow(.5)
	Kit.burst(self, f.center(), Color("ffd08a"), 40, 7.0, .03)

func _streak() -> MeshInstance3D:                # оқтың артынан қалатын жіңішке ақ із
	var c := CylinderMesh.new()
	c.top_radius = .012
	c.bottom_radius = .002
	c.height = 2.2
	c.radial_segments = 5
	c.rings = 0
	var m := mat(Color(1, .97, .9, .28))
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var n := MeshInstance3D.new()
	n.mesh = c
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.rotation.x = -PI / 2
	n.position.z = 1.3
	return n

func my_turn(gap: float) -> bool:
	if not control or time < turn_t:
		return false
	turn_t = time + gap
	return true

## Еренге бір мезгілде бір ғана виверн тиіседі, қалғанын Гүлімай өзіне тартады
func choose(f: WFoe) -> Node3D:
	var taken := foes.any(func(o): return o != f and o.alive() and o.prey == hero)
	return qyrau if qyrau and (taken or randf() < .55) else hero

# ---------------------------------------------------------------- балапан, Ұлан, Гүлімай
func add_baby(where: String, big := .085, look := "hero") -> void:
	baby = WBeast.new()
	add_child(baby)
	baby.setup(g, "bala", look, .066 if where == "shoulder" else big)
	baby.ground = true
	baby.goal = Vector3.ZERO
	for b in ["head", "jaw"]:
		baby.rig.sk.set_bone_pose_scale(baby.rig.id[b], Vector3.ONE * (WBeast.CUTE if b == "head" else 1.0))
	baby_at = where

func _baby(dt: float) -> void:
	if baby == null:
		return
	baby.t += dt
	baby.bank = 0.0
	baby.doze = move_toward(maxf(baby.doze, 0.0), baby_doze, dt * .5)
	if baby_hold.is_valid():
		baby.global_transform = baby_hold.call()
	elif baby_at == "shoulder":
		var c := hero.rig.at("chest")
		var b := Basis(Vector3.UP, hero.global_rotation.y) if pose != "lie" else hero.global_basis.orthonormalized()
		baby.global_transform = Transform3D(b, c * Vector3(.20, .235, -.02) + Vector3(0, baby.foot * baby.size, 0))
	else:
		var d := flat(baby_spot - baby.position)
		if d.length() > .12:
			var v := minf(baby_run if baby_run > 0.0 else 4.6 if scene in ["hatch", "past"] and control else 1.1, d.length() * 3.0)
			baby.position += d.normalized() * v * dt
			baby.step += v * dt * 2.1 / baby.size * .35
			baby.bank = 1.4
			baby.rotation.y = lerp_angle(baby.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-dt * 6.0))
		elif baby_look != null:
			var l: Vector3 = baby_look.global_position - baby.position if baby_look is Node3D else baby_look - baby.position
			baby.rotation.y = lerp_angle(baby.rotation.y, atan2(-l.x, -l.z), 1.0 - exp(-dt * 4.0))
		baby.position.y = g.height(baby.position.x, baby.position.z) + baby.foot * baby.size
	baby.perch = baby_hold.is_valid() or baby_at == "shoulder"
	baby._pose_ground()
	if stuck:
		for i in 5:
			baby.nod("neck%d" % i, -.30 + sin(time * 14.0) * .02, sin(time * 9.0 + i) * .06)
		for i in 7:
			baby.rig.turn("tail%d" % i, .12, sin(time * 10.0 - i * .5) * .16)
	else:
		speech.beast(baby, dt)
	baby.rig.flush(1.0 - exp(-dt * 9.0))

# ---------------------------------------------------------------- екінші балапан: сабырлы, аз сөйлейді (world/agash.gd)
var kid: WBeast
var kid_at := ""                      # shoulder: Ереннің сол иығында, ground: kid_spot-та
var kid_hold := Callable()
var kid_spot := Vector3.ZERO
var kid_look = null
var kid_doze := 0.0
func add_kid(where: String, big := .078) -> void:
	kid = WBeast.new()
	add_child(kid)
	kid.setup(g, "bala", "ai", .060 if where == "shoulder" else big)
	kid.ground = true
	kid.goal = Vector3.ZERO
	for b in ["head", "jaw"]:
		kid.rig.sk.set_bone_pose_scale(kid.rig.id[b], Vector3.ONE * (WBeast.CUTE * 1.06 if b == "head" else 1.0))
	kid_at = where

func add_kid_to_shoulder() -> void:
	if is_instance_valid(kid):
		kid.queue_free()
	kid_look = null
	add_kid("shoulder")

func _kid(dt: float) -> void:
	if kid == null:
		return
	kid.t += dt * .8
	kid.bank = 0.0
	kid.doze = move_toward(maxf(kid.doze, 0.0), kid_doze, dt * .5)
	if kid_hold.is_valid():
		kid.global_transform = kid_hold.call()
	elif kid_at == "shoulder":
		var b := Basis(Vector3.UP, hero.global_rotation.y)
		kid.global_transform = Transform3D(b, hero.rig.at("chest") * Vector3(-.20, .235, -.02) + Vector3(0, kid.foot * kid.size, 0))
	else:
		kid.position = Vector3(kid_spot.x, kid_spot.y + kid.foot * kid.size, kid_spot.z)
		if kid_look != null:
			var l: Vector3 = kid_look.global_position - kid.position if kid_look is Node3D else kid_look - kid.position
			kid.rotation.y = lerp_angle(kid.rotation.y, atan2(-l.x, -l.z), 1.0 - exp(-dt * 2.4))
	kid.perch = kid_hold.is_valid() or kid_at == "shoulder"
	kid._pose_ground()
	speech.beast(kid, dt)
	kid.rig.flush(1.0 - exp(-dt * 7.0))

const ULAN := 1.8                          # қарт Ұланның үлкендігі
func add_ulan(z: float) -> void:
	ulan = WBeast.new()
	add_child(ulan)
	ulan.setup(g, "drake", "ulan", ULAN)
	ulan.position = spot("ungir", -8.0, -37.0)
	ulan.position.y += ulan.foot * ULAN
	var to := spot("ungir", 1.5, -14.0) - ulan.position
	ulan.rotation.y = atan2(-to.x, -to.z)
	ulan.doze = z
	ulan.lie = 1.0                              # қарт әрі әлсіз: тұрмайды, тек мойнын көтереді
	ulan.set_meta("want", z)
	things.append(light(self, Color(.62, .78, 1.0), 7.0, 26.0, spot("ungir", -3.0, -27.0, 7.5)))    # төбедегі саңылаудан түскен ай жарығы
	things.append(light(self, Color(1, .72, .42), 4.5, 15.0, spot("ungir", -3.0, -26.0, 1.8)))

func _ulan(dt: float) -> void:
	if ulan == null:
		return
	ulan.t += dt * .7
	ulan.doze = move_toward(ulan.doze, ulan.get_meta("want"), dt * .45)
	ulan.bank = 0.0
	ulan.neck_up = (1.0 - smoothstep(0.0, 1.0, ulan.doze)) * .42
	ulan._pose_ground()
	var up: float = ulan.get_meta("lift", 0.0)
	lift = move_toward(lift, up, dt * .5)
	if lift > 0.0:
		for b in ["armL", "armR"]:
			var e := 1.0 if b == "armL" else -1.0
			ulan.rig.pose[b] = Quaternion(Vector3.BACK, e * .75 * lift * (1.0 if e > 0 else .35)) * Quaternion(ulan.rig.pose[b])
	speech.beast(ulan, dt)
	ulan.rig.flush(1.0 - exp(-dt * 5.0))
	if cine != null and ulan.has_meta("eye_on") and is_same(ulan.get_meta("eye_on"), cine):
		cine.look = cine.look.lerp(ulan.rig.at("head").origin * .72 + ulan.rig.at("chest").origin * .28, 1.0 - exp(-dt * 3.0))

func add_pyraq(p: Vector3, face: Vector3) -> void:
	pyraq = WBeast.new()
	add_child(pyraq)
	pyraq.setup(g, "pyraq", "", 1.02)
	pyraq.position = p
	pyraq.rotation.y = atan2(p.x - face.x, p.z - face.z)

## Қылыштың қынаптағы орны: қынабы денесіне қосылып жасалған (tools/world/sauyt.py ішіндегі SWORD дәл осындай болсын)
static var QUTY := Transform3D(Basis.from_euler(Vector3(-.10, -.45, 0)).scaled(Vector3.ONE * .55), Vector3(-.085, -.035, .205))          # мұз қораптың белбеудегі орны
static var HILT := Transform3D(Basis.from_euler(Vector3(PI - .58, 0, -.05)) * Basis(Vector3.UP, PI / 2), Vector3(.216, .020, -.070))
func add_qyrau(p: Vector3, face: Vector3) -> void:
	qyrau = WEren.new()
	add_child(qyrau)
	qyrau.setup(g, "qyrau")
	qyrau.global_position = p
	qyrau.yaw = atan2(p.x - face.x, p.z - face.z)
	var s := Node3D.new()
	qyrau.add_child(s)
	thing(s, "qylysh")
	qyrau.set_meta("sword", s)
	var box := Node3D.new()                        # белбеуінде артына ілінген кішкене мұз қорап: ішінде қатқан бір сөз бар (2-тарауда ашылады)
	qyrau.add_child(box)
	thing(box, "muzquty")
	qyrau.set_meta("box", box)
	qyrau.set_meta("mode", "stand")
	qyrau.extra = _q_pose

func _q_pose(_dt: float) -> void:
	var r := qyrau.rig
	match qyrau.get_meta("mode"):
		"stand":
			_rest_hand(r, (1.0 - qyrau.run_k) * (0.0 if qyrau.swim or not qyrau.grounded else 1.0))
		"sit":
			_sit(r, time + 2.0)
		"fall":                                   # жерге отырып қалған: бір қолымен тіреніп, екіншісімен бетін қалқалайды
			var q := sin(time * 2.3) * .02
			r.sk.position.y = -(r.rest.hips.y - .15)
			r.turn("hips", .34)
			r.turn("spine", .06 + q)
			r.turn("chest", .04 + q)
			r.turn("neck", .03)
			r.turn("head", .07)
			r.turn("thighL", 1.93, 0, .10)
			r.turn("shinL", -1.80)
			r.turn("footL", .25)
			r.turn("thighR", 1.52, 0, -.14)
			r.turn("shinR", -.78)
			r.turn("footR", -.1)
			r.turn("armL", -.82, 0, .22)
			r.turn("foreL", .10)
			r.turn("handL", -.9)
			r.turn("armR", 1.10 + q, -.1, -.42)
			r.turn("foreR", 1.05 - q)
		"guard", "fight":
			if q_swing > 0.0:
				WFight.left(r, q_cut, (1.0 - q_swing) * WFight.CUTS[q_cut].tm)
				qyrau.quick = q_swing > .3
			else:
				r.turn("armL", .55, 0, -.35)
				r.turn("foreL", .9)
				r.turn("spine", -.10, -.25)
				WFight.grip(r, "R", Vector3(-.28, 1.06 + sin(time * 1.9) * .008, -.34), Vector3(.22, .66, -.72), 1.2)

## Сол қолын белдегі қылыштың сабына қойып тұрады: қылыш жамбаспен, қол кеудемен бұрылады, сондықтан орнын қаңқадан есептейді
func _rest_hand(r: WRig, k: float) -> void:
	if k <= .01:
		return
	var hip := Transform3D(Basis(WRig.quat(r.pose.hips)), r.rest.hips)
	var ch := hip * Transform3D(Basis(WRig.quat(r.pose.spine)), r.rest.spine - r.rest.hips) * Transform3D(Basis(WRig.quat(r.pose.chest)), r.rest.chest - r.rest.spine)
	var to: Vector3 = ch.affine_inverse() * (hip * (HILT * Vector3(0, -.150, 0))) + r.rest.chest
	var was := {}
	for b in ["armL", "foreL", "handL"]:
		was[b] = WRig.quat(r.pose.get(b, Vector3.ZERO))
	r.reach("L", to, -1.2, Vector3(.55, -.35, 1.0))
	for b in was:
		r.pose[b] = was[b].slerp(WRig.quat(r.pose[b]), k)

func _people(dt: float) -> void:
	for m in extras:
		m.foot(dt, Vector3.ZERO, false, false)
	if qyrau == null:
		return
	q_swing = maxf(q_swing - dt / WFight.CUTS[q_cut].tm, 0.0)
	var mode: String = qyrau.get_meta("mode")
	var mv := Vector3.ZERO
	var run := false
	if mode == "fight":
		var best: WFoe = null
		for f in foes:
			if f.alive() and (best == null or f.position.distance_to(qyrau.global_position) < best.position.distance_to(qyrau.global_position)):
				best = f
		if best:
			var d := flat(best.position - qyrau.global_position)
			q_look = best.position
			if best.high < 1.6 and d.length() > 1.9:
				mv = d.normalized() * .9
				run = d.length() > 4.0
			elif best.high < 2.2 and d.length() < 2.3 and q_swing <= 0.0:
				q_swing = 1.0
				q_cut = (q_cut + 1) % 3
				sfx("slash", 1.25, -8)
				best.damage(minf(2.5, best.hp - 4.0) if best.hp > 4.0 else 0.0, d.normalized(), "ally")
				Kit.burst(self, best.center() - d.normalized() * .6, Color("bfe2ff"), 10, 3.5, .014)   # соңғы соққыны ойыншыға қалдырады
	if qyrau.has_meta("goal"):
		var d := flat(qyrau.get_meta("goal") - qyrau.global_position)
		mv = d.normalized() * minf(qyrau.get_meta("pace", .8), d.length() * 1.6) if d.length() > .3 else Vector3.ZERO
	qyrau.foot(dt, mv, run, false)
	if mv == Vector3.ZERO and q_look != null:
		var d: Vector3 = q_look - qyrau.global_position
		qyrau.yaw = lerp_angle(qyrau.yaw, atan2(-d.x, -d.z), 1.0 - exp(-dt * 6.0))
	(qyrau.get_meta("box") as Node3D).global_transform = qyrau.rig.at("hips").orthonormalized() * QUTY
	var s: Node3D = qyrau.get_meta("sword")
	if qyrau.has_meta("drop"):
		s.global_transform = qyrau.get_meta("drop")
	elif mode in ["guard", "fight"]:
		var h := qyrau.rig.at("handR")
		s.global_transform = h.orthonormalized() * Transform3D(WDeep.FIST * Basis(Vector3.UP, PI / 2), WFight.PALM * Vector3(-1, 1, 1))
	else:
		s.global_transform = qyrau.rig.at("hips").orthonormalized() * HILT

# ================================================================ 0. Мың жыл бұрын
func _tug() -> void:                        # Ұланды құдықтан тарту: E-ні қайта-қайта басады
	var k := 0.0
	var n := 0
	while k < 1.0:
		k = maxf(k - get_process_delta_time() * .10, 0.0)
		hint("E   тарту: қайта-қайта бас")
		ui.meter = {t = "Ұланның басы", k = k, bad = false}
		if used:
			k += .21
			n += 1
			sfx("purr", 2.0, -4)
			w.me.shake = .25
			if n in [2, 4]:
				bark("pull%d" % (n / 2))
		await frame
	ui.meter = {}
	hint("")

## Бала Ерен: денесі бөлек (people.json: kid)
func _child(on_: bool) -> void:
	hero.wear("kid" if on_ else "eren")

func _past() -> void:
	w.day.hour = 8.6
	_child(true)
	w.me.eye_h = 1.06
	w.me.reach = 3.4
	w.me.jumps = true
	var door := spot("qoishy", 0, 3.4)
	put(spot("qoishy", 2.4, 9.6), spot("qoishy", .9, 9.0))
	add_baby("ground", .27, "ulan")
	baby.position = spot("qoishy", -.1, 9.0)
	baby_spot = baby.position
	baby_look = hero
	var mid := (hero.global_position + baby.position) * .5
	var side := (spot("qoishy", 1.5, 14.0) - spot("qoishy", 1.5, 9.0)).normalized()
	press = Vector4(mid.x, mid.y, mid.z, 7.0)
	shot(mid + side * 5.0 + Vector3(0, 1.25, 0), mid + Vector3(0, .85, 0), 44)
	fade(0.0, 2.0)
	ui.big("Мың жыл бұрын", 4.2)
	await wait(4.4)
	await say(Story1.T.past)
	await fade(1.0, .5)
	press = Vector4.ZERO
	# Бірінші рет: шөмеленің артында, құйрығы шығып тұр
	var hay := spot("qoishy", 13.0, -9.0)
	baby.position = spot("qoishy", 14.0, -10.9)
	baby_spot = baby.position
	baby_look = spot("qoishy", 22.0, -14.0)
	put(spot("qoishy", 1.5, 8.0), door)
	free_hands()
	fade(0.0, .6)
	aim("seek")
	toast("Тышқанмен қара, WASD пернелерімен жүр, Shift: жүгіру", 7.0)
	bark("seek1")
	mark("seek")
	var chirp := 0.0
	while true:
		way = baby.position
		chirp -= get_process_delta_time()
		if chirp < 0.0:
			chirp = 4.0
			sfx("chirp", .9, -8.0 - clampf(hero.global_position.distance_to(hay) * .5, 0, 14))
		var here := near(baby.position, 3.0)
		hint("E   ұстадым!" if here else "")
		if here and used:
			break
		await frame
	hint("")
	way = null
	control = false
	baby_look = hero
	sfx("chirp", 1.1)
	put(spot("qoishy", 11.7, -12.6), spot("qoishy", 14.0, -11.9))
	baby.position = spot("qoishy", 14.2, -11.8)
	baby_spot = baby.position
	press = Vector4(baby.position.x, baby.position.y, baby.position.z, 7.0)
	var m2 := (hero.global_position + baby.position) * .5
	shot(m2 + (m2 - hay).normalized() * Vector3(1, 0, 1) * 3.6 + Vector3(0, 1.5, 0), m2 + Vector3(0, .8, 0), 46)
	await wait(.6)
	await say(Story1.T.found)
	await fade(1.0, .5)
	press = Vector4.ZERO
	# Екінші рет: басын құдыққа тыққан
	var well := spot("qoishy", -9.0, 6.0)
	baby.position = spot("qoishy", -7.35, 6.5)
	baby_spot = baby.position
	baby_look = well
	stuck = true
	put(spot("qoishy", 6.0, 6.0), door)
	free_hands()
	fade(0.0, .6)
	aim("stuck")
	bark("seek2")
	way = baby.position
	while not near(baby.position, 2.6):
		await frame
	way = null
	w.me.slow = 0.0
	await _tug()
	w.me.slow = 1.0
	control = false
	stuck = false
	mark("freed")
	sfx("chirp", 1.0)
	Kit.burst(self, well + Vector3(0, 1.1, 0), Color(.75, .88, 1.0), 40, 3.4, .035)
	bark("pull3")
	baby_spot = spot("qoishy", -5.2, 8.0)
	baby_look = hero
	await wait(2.6)
	await fade(1.0, .6)
	# Есік алдында
	put(spot("qoishy", 1.5, 6.4), spot("qoishy", -.9, 6.6))
	baby.position = spot("qoishy", -.9, 6.4)
	baby_spot = baby.position
	w.day.hour = 18.4
	mid = (hero.global_position + baby.position) * .5
	press = Vector4(mid.x, mid.y, mid.z, 7.0)
	shot(mid + side * 3.9 + Vector3(0, 1.1, 0), mid + Vector3(0, .95, 0), 42)
	fade(0.0, .8)
	await wait(1.0)
	await say(Story1.T.grow)
	await fade(1.0, .9)
	# Сол түні
	w.day.hour = 22.6
	var kid := spot("qoishy", 3.2, 13.6)
	put(kid, spot("qoishy", 4.0, 40.0))
	baby.position = spot("qoishy", 1.9, 13.4)
	baby_spot = baby.position
	baby_look = spot("qoishy", 2.0, 60.0)
	mid = (kid + baby.position) * .5
	press = Vector4(mid.x, mid.y, mid.z, 9.0)
	var glim := light(self, Color(.62, .74, 1.0), 1.5, 9.0, mid + side * 2.2 + Vector3(0, 2.6, 0))
	things.append(glim)
	var torches := []
	for i in 9:
		var n := Node3D.new()
		add_child(n)
		things.append(n)
		blaze(n, 1, .34)
		light(n, Color(1, .5, .2), 3.0, 11.0)
		n.global_position = spot("qoishy", -26.0 + i * 6.4 + sin(i * 2.3) * 2.0, 50.0 + cos(i * 1.7) * 7.0, 1.9)
		torches.append(n)
	shot(mid - side * 3.3 + Vector3(0, 1.75, 0), mid + side * 20.0 + Vector3(0, 1.0, 0), 50)
	sfx("howl", .7, -6.0)
	mark("hunters")
	fade(0.0, 1.2)
	var walk := create_tween().set_parallel()
	for n in torches:
		walk.tween_property(n, "global_position", n.global_position - side * 16.0, 26.0)
	await wait(2.4)
	await say(Story1.T.hunters)
	put(spot("qoishy", 3.6, 13.6), baby.position)
	baby.position = spot("qoishy", 1.35, 13.4)
	baby_spot = baby.position
	baby_look = hero
	touch = hero.global_position + flat(baby.position - hero.global_position) * .45 + Vector3(0, .95, 0)
	shot(mid + side * 3.3 + Vector3(0, 1.05, 0), mid + Vector3(0, .92, 0), 38)
	await wait(.9)
	await say(Story1.T.vow)
	# Жер дір етеді: уәде енді жай сөз емес
	mark("vow")
	sfx("crumble", .5, 2.0)
	sfx("thunder", .5, -6.0)
	var glow := light(self, Color(1, .80, .42), 0.0, 9.0, mid + Vector3(0, 1.0, 0))
	things.append(glow)
	Kit.burst(self, mid + Vector3(0, .3, 0), Color("ffd98a"), 60, 2.6, .025)
	var t := 0.0
	while t < 2.6:
		await frame
		t += get_process_delta_time()
		var k := sin(minf(t / 2.6, 1.0) * PI)
		glow.light_energy = 5.0 * k
		shot(mid + side * 3.3 + Vector3(sin(t * 41.0) * .03 * k, 1.05 + sin(t * 53.0) * .03 * k, 0), mid + Vector3(0, .92, 0), 38)
	await say(Story1.T.quake)
	await fade(1.0, 1.6)
	touch = null
	ui.big("Мың жыл өтті", 3.6)
	await wait(3.7)

# ================================================================ 1. Қайту
func _home() -> void:
	w.day.hour = 7.1
	var door := spot("qoishy", .0, 3.4)
	var from := spot("qoishy", 34.0, 62.0)
	put(from, door)
	var side := flat(door - from).normalized()
	shot(from - side * 3.4 + Vector3(0, 1.75, 0) + side.cross(Vector3.UP) * 1.1, door + Vector3(0, 5.5, 0), 44)
	await fade(0.0, 2.4)
	await say(Story1.T.start)
	free_hands()
	aim("home")
	for q in Story1.BITS.home:
		bit(spot("qoishy", q[0][0], q[0][1]), q[1], q[2], q[3])
	keep(spot("qoishy", 4.6, 8.4), "bell")
	var jamb := spot("qoishy", .68, 2.72, .12)
	while true:
		way = spot("qoishy", .3, 3.9)
		var here := near(jamb, 2.0)
		hint("E   жақтауға қол тигізу" if here else "")
		if here and used:
			break
		await frame
	hint("")
	control = false
	put(spot("qoishy", .20, 3.20), jamb)
	hero.yaw = atan2(hero.global_position.x - jamb.x, hero.global_position.z - jamb.z)
	mark("notches")
	touch = jamb + Vector3(0, .82, 0)
	var eye := spot("qoishy", 1.75, 4.9)
	shot(eye + Vector3(0, .95, 0), jamb + Vector3(0, .95, 0), 36, 6.0)
	await wait(2.2)
	# Ең төменгі сызықтан ең жоғарғысына дейін: баланың бойы, айдаһардың бойы
	var t := 0.0
	while t < 1.0:
		await frame
		t += get_process_delta_time() / 3.4
		var y := lerpf(.82, 1.62, smoothstep(0.0, 1.0, t))
		touch = jamb + Vector3(0, y, 0)
		shot(eye + Vector3(0, .5 + y * .6, 0), jamb + Vector3(0, y * .6 + .4, 0), 36, 6.0)
	await say(Story1.T.marks)
	touch = null
	sfx("roar", .34, 0.0)
	w.me.shake = .8
	var cave := spot("ungir", 0, 6)
	w.day.hour = 9.6                  # таңғы күн бұл беткейге түспейді, тау қап-қара болып көрінеді
	# Дауыс шыққан тау: алыстан бүкіл биігі көрінеді, камера үңгірге қарай ұшып барады
	shot(spot("ungir", 20, 300, 95.0), cave + Vector3(0, 62, 0), 50, .22)
	_cin = {p = spot("ungir", 60, 620, 60.0), d = (cave + Vector3(0, 150, 0) - spot("ungir", 60, 620, 60.0)).normalized(), f = 54.0}
	await wait(2.0)
	await say(Story1.T.call)
	await fade(1.0, 1.2)

# ================================================================ 2. Үңгір
func _floor() -> void:                      # үңгірдің ішінде шөп өспейді
	var c := spot("ungir", 0, -14)
	press = Vector4(c.x, c.y, c.z, 80.0)

func _den() -> void:
	w.day.hour = 18.9
	w.me.slow = .85
	w.me.reach = 3.2
	lamp.visible = true
	add_ulan(1.0)
	_floor()
	put(spot("ungir", 1.0, 24.0), spot("ungir", 0, -30))
	free_hands()
	aim("den")
	keep(spot("ungir", -2.6, 2.0), "toy")
	toast("Ерен күні бойы тауға өрмеледі", 5.0)
	fade(0.0, 1.8)
	var bed := spot("ungir", 0, -28)
	way = spot("ungir", 2.0, -14.0)
	while not near(bed, 15.0):
		await frame
	way = null
	control = false
	sfx("pebble", .6)
	w.me.shake = 1.0
	put(spot("ungir", 3.0, -13.0), bed)
	shot(spot("ungir", 5.0, -20.0, 1.7), ulan.rig.at("head").origin, 42)
	ulan.set_meta("eye_on", cine)          # басын көтергенде осы кадр соңынан ереді
	await wait(1.2)
	ulan.set_meta("want", .35)
	sfx("purr", .5, 0.0)
	mark("wake")
	await wait(2.8)
	await say(Story1.T.den)
	ulan.set_meta("lift", 1.0)
	sfx("beat", .45)
	var nest := spot("ungir", 0, -33, 1.0)
	shot(spot("ungir", 5.2, -25.0, 2.9), nest + (spot("ungir", -8.5, -36.0) - spot("ungir", 0, -33)) * .45 + Vector3(0, 1.5, 0), 55)
	await wait(3.2)
	mark("eggs")
	await say(Story1.T.eggs)
	await fade(1.0, 1.2)

# ================================================================ 3. Жарылу
func _hatch() -> void:
	name_ = "Балапан"                     # қайта ойнағанда да аты қойылғанша аты жоқ
	w.day.hour = 23.0
	w.me.slow = .85
	w.me.reach = 3.2
	add_ulan(.45)
	_floor()
	campfire(spot("ungir", 4.0, -13.0))
	var pit := fire.global_position
	var logs := []
	for q in [[-8.0, -13.0], [9.5, -21.0], [-6.5, -21.0], [2.0, 3.0], [-5.0, 2.0]]:
		var n := Node3D.new()
		add_child(n)
		things.append(n)
		n.global_position = spot("ungir", q[0], q[1], .09)
		thing(n, "otyn")
		logs.append(n)
	pose = "egg"
	egg.visible = true
	put(pit + (spot("ungir", 0, 0) - spot("ungir", 0, -13)).normalized() * 2.4, pit)
	free_hands()
	fade(0.0, 1.4)
	aim("hatch")
	toast("Отқа тым жақын барма: күйіп қалады. Алыс кетпе: тоңып қалады", 6.5)
	heat = 1.0
	var ready := 0.0
	var warm := .5
	var carry := false
	var told := false
	var band := Vector2(.44, .80)
	while ready < 1.0:
		var dt := get_process_delta_time()
		heat = maxf(heat - dt * .028, .12)
		var d := flat(hero.global_position - pit).length()
		warm = lerpf(warm, clampf(heat * exp(-(d - 1.0) * .34), 0.0, 1.0), 1.0 - exp(-1.6 * dt))
		var good := warm > band.x and warm < band.y
		if good:
			ready += dt / 38.0
		ui.meter = {t = "Жұмыртқа тоңып тұр" if warm < band.x else "Жұмыртқа қызып кетті" if warm > band.y else "Жұмыртқаның ішінде бірдеңе қозғалды" if ready > .55 else "Жұмыртқа жылынып жатыр", k = warm, band = band, bad = not good}
		egg_l.light_energy = ready * (1.2 + .8 * maxf(sin(time * (2.0 + ready * 5.0)), 0.0))
		var log_: Node3D = null
		for l: Node3D in logs:
			if l.visible and near(l.global_position, 1.9):
				log_ = l
		_off_fire()
		way = pit + flat(hero.global_position - pit).normalized() * (1.0 + maxf(-log(.62 / heat) / .34, 0.0))
		if carry:
			way = pit
		elif heat < .62:
			if not told:
				told = true
				toast("От сөніп барады! Жерде жатқан отынды әкел", 4.5)
			var best := 1e9
			for l: Node3D in logs:
				var q := hero.global_position.distance_to(l.global_position)
				if l.visible and q < best:
					best = q
					way = l.global_position
		hint("E   отын алу" if log_ and not carry else "E   отқа тастау" if carry and d < 2.4 else "")
		if used and log_ and not carry:
			carry = true
			log_.visible = false
			sfx("stone", 1.5)
		elif used and carry and d < 2.4:
			carry = false
			heat = minf(heat + .66, 1.05)
			sfx("fire", .8)
			Kit.burst(self, pit + Vector3(0, .6, 0), Color("ffb060"), 26, 3.0, .03)
			for l: Node3D in logs:                    # отын таусылып қалмайды
				if not l.visible and not logs.any(func(x): return x.visible):
					l.visible = true
		await frame
	ui.meter = {}
	hint("")
	way = null
	control = false
	await fade(1.0, .6)
	# Жарылу
	heat = 1.0
	pose = ""
	egg.visible = false
	var out := (spot("ungir", 0, 0) - spot("ungir", 0, -13)).normalized()
	var rt := out.cross(Vector3.UP)
	var nest := on(pit.x + rt.x * 1.9, pit.z + rt.z * 1.9)
	put(nest + out * 1.9, nest)
	var e := Node3D.new()
	add_child(e)
	e.global_position = nest + Vector3(0, .24, 0)
	_egg(e, .5)
	var inside := light(e, Color(1, .52, .22), 1.6, 3.0, Vector3(0, .1, 0))
	shot(nest + out * 1.0 + rt * 1.25 + Vector3(0, .62, 0), nest + Vector3(0, .26, 0), 40)
	fade(0.0, .7)
	for i in 4:
		await wait(.75 - i * .1)
		sfx("ice", 1.5 + i * .12)
		e.rotation = Vector3(randf_range(-.14, .14), 0, randf_range(-.18, .18))
		inside.light_energy += .9
		Kit.burst(self, e.global_position, Color("d9b48a"), 8, 1.6, .02)
	await wait(.5)
	sfx("ice", 1.15)
	Kit.burst(self, e.global_position, Color("d9b48a"), 40, 3.2, .035)
	e.queue_free()
	add_baby("ground")
	baby.position = nest
	baby_spot = nest
	baby_look = pit                                 # алдымен Еренге емес, отқа қарайды
	baby.rotation.y = atan2(nest.x - pit.x, nest.z - pit.z)
	mark("born")
	shot(nest - rt * .5 + out * 1.35 + Vector3(0, .62, 0), nest + Vector3(0, .22, 0), 42)
	sfx("chirp", 1.35)
	await wait(3.0)
	baby_look = hero
	await wait(1.2)
	await say(Story1.T.hatch)
	ui.ask(Story1.NAMES.map(func(n): return n[0]))
	var i: int = await ui.done
	name_ = Story1.NAMES[i][0]
	_store("hatch")
	await say([["{ат}", Story1.NAMES[i][1], Story1.NAMES[i][2]]])
	await _frolic()
	put(spot("ungir", -1.0, -16.0), ulan.position)          # ойын қай жерде бітсе де, Ерен Ұланға қарап тұрады
	ulan.set_meta("want", .35)              # басын бұдан биік көтерсе, кадрда тек иегі қалады
	ulan.set_meta("lift", 1.0)
	shot(spot("ungir", -4.6, -20.5, 2.4), ulan.rig.at("head").origin, 57)      # ұя кадрға кірмейді: екі жұмыртқа енді Еренде
	ulan.set_meta("eye_on", cine)          # басын көтергенде кадр соңынан ереді
	sfx("purr", .6, 0.0)
	await wait(1.4)
	await say(Story1.T.bye)
	sfx("crumble", .5, 2.0)
	var t := 0.0
	while t < 1.8:
		await frame
		t += get_process_delta_time()
		var k := sin(minf(t / 1.8, 1.0) * PI) * .05
		shot(spot("ungir", -4.6, -20.5, 2.4) + Vector3(sin(t * 41.0) * k, sin(t * 53.0) * k, 0), ulan.rig.at("head").origin * .72 + ulan.rig.at("chest").origin * .28, 57)
	mark("quake")
	await say(Story1.T.again)
	await fade(1.0, 1.0)

## Балапанмен ойын: үш жарқырауықты ұстау. Балапан Ереннің артынан жүгіреді
func _off_fire() -> void:                    # оттың үстіне шығып кетпейді
	var v := flat(hero.global_position - fire.global_position)
	if v.length() < .95:
		hero.global_position += v.normalized() * (.95 - v.length())

func _frolic() -> void:
	aim("play")
	var from := baby.position
	baby.queue_free()
	add_baby("ground", .13)
	baby.position = from
	put(hero.global_position, from)
	free_hands()
	bark("play")
	var flies := []
	for q in [[-5.0, -10.0], [8.0, -19.0], [-1.5, -3.0]]:
		var n := Node3D.new()
		add_child(n)
		things.append(n)
		Kit.part(n, Kit.ball(.045, 10, 6), mat(Color(.75, 1.0, .45), .5, 5.0))
		light(n, Color(.7, 1.0, .4), .7, 3.6)
		flies.append({n = n, p = spot("ungir", q[0], q[1], .75)})
	var got := 0
	while flies:
		_off_fire()
		var best: Dictionary = flies[0]
		for f in flies:
			f.n.global_position = f.p + Vector3(sin(time * 1.3 + f.p.x) * .5, sin(time * 2.1) * .2, cos(time * 1.7) * .5)
			if flat(hero.global_position - f.p).length() < flat(hero.global_position - best.p).length():
				best = f
		way = best.p
		var d := flat(best.p - hero.global_position).length()
		baby_spot = best.p if d < 3.0 else hero.global_position - hero.global_basis.z * .9 + hero.global_basis.x * 1.3
		baby_look = best.n
		if d < 3.0 and flat(baby.position - best.p).length() < .7:
			got += 1
			sfx("chirp", 1.5 + got * .12)
			Kit.burst(self, best.n.global_position, Color("c8ff7a"), 26, 2.2, .02)
			best.n.queue_free()
			flies.erase(best)
			bark("catch%d" % got)
			mark("ұстады")
		await frame
	aim("lift")
	baby_look = hero
	while true:
		way = baby.position
		baby_spot = baby.position if near(baby.position, 2.2) else hero.global_position + hero.global_basis.z * 1.0
		var here: bool = near(baby.position, 2.0) and ui.chat.text == ""          # сөзі айтылып бітсін
		hint("E   иыққа отырғызу" if here else "")
		if here and used:
			break
		await frame
	hint("")
	aim("")
	way = null
	control = false
	baby.queue_free()
	add_baby("shoulder")
	sfx("chirp", 1.7)
	await wait(1.2)

# ================================================================ 4. Виверн шатқалы
func _lives(n: int) -> void:
	full = n
	hp = n
	ui.full = n
	ui.hearts = n

func _roosts() -> void:
	for f in foes:
		f.queue_free()
	foes.clear()
	for q in POSTS:
		var f := WFoe.new()
		add_child(f)
		f.begin(self, gorge(q[0], q[1] * 6.6), 6.8, true)
		f.bite.connect(hurt)
		var to := gorge(q[0] - 30.0) - f.position
		f.rotation.y = atan2(-to.x, -to.z)
		foes.append(f)

func _gorge() -> void:
	w.day.hour = 10.5
	add_baby("shoulder")
	_lives(3)
	armed = true
	fight.flame = false
	w.me.jumps = false
	_roosts()
	var from := gorge(-118)
	put(from, gorge(-90))
	shot(gorge(-84, 1.0) + Vector3(0, 1.6, 0), foes[0].global_position, 40)
	fade(0.0, 1.2)
	await wait(3.2)
	free_hands()
	aim("gorge")
	bark("gorge1")
	keep(gorge(-20, 2.6), "scale")
	toast("Жүгірме! Ұсақ тасты баспа! Виверндер дыбыстан оянады", 7.0)
	fuss = .25
	var half := false
	var told := {}
	while gorge_z(hero.global_position) < 117.0:
		var dt := get_process_delta_time()
		var z := gorge_z(hero.global_position)
		half = half or z > 0.0
		for q in [[-10.0, "gorge2"], [66.0, "gorge3"]]:
			if z > q[0] and not told.has(q[1]):
				told[q[1]] = true
				bark(q[1])
		way = gorge(z + 6.0)
		for s in SCREE:
			if absf(z + 6.0 - s[0]) < 6.5:
				way = gorge(z + 6.0, -s[1] * 2.9)
		var pet: bool = control and (Input.is_physical_key_pressed(KEY_F) or bot.get("pet", false))
		hush = lerpf(hush, 1.0 if pet else 0.0, 1.0 - exp(-8.0 * dt))
		if pet:
			w.me.slow = .6
		fuss = clampf(fuss + dt * (-.55 if pet else 1.0 / 19.0), 0.0, 1.0)
		if pet and fmod(time, 1.6) < dt:
			sfx("purr", 1.5, -8)
		if fuss > .7 and not told.has("pet"):
			told.pet = true
			toast("%s түшкіргелі тұр! F пернесін ұстап, сипай бер" % name_, 6.0)
		if fuss >= 1.0:
			fuss = .35
			bark("sneeze")
			noise(hero.global_position, 22.0)
		if foes.any(func(f): return f.state == "fly") and not told.has("stone"):
			told.stone = true
			toast("Виверн оянды! R: тас лақтыр, ол тасқа қарай ұшады", 6.0)
		var rm: bool = control and (Input.is_physical_key_pressed(KEY_R) or Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER)) or bot.get("stone", false)
		if rm and not _rmb:
			_throw()
		_rmb = rm
		ui.meter = {t = "F   %s сипау" % BAG.get(name_, "балапанды"), k = fuss, bad = true} if fuss > .7 else {t = "Дыбыс", k = loud, bad = loud > .4}
		if hp <= 0:
			control = false
			mark("lost")
			await fade(1.0, .8)
			_lives(3)
			_roosts()
			fuss = .2
			put(gorge(3.0 if half else -118.0), gorge(30.0 if half else -90.0))
			free_hands()
			fade(0.0, .8)
		await frame
	ui.meter = {}
	control = false
	await fade(1.0, .8)

# ================================================================ 5. Пырақ
func _pyraq() -> void:
	w.day.hour = 14.6
	add_baby("shoulder")
	w.me.jumps = false
	var m := on(MEADOW.x, MEADOW.y)
	add_pyraq(m, m + Vector3(20, 0, -8))
	put(on(m.x + 14, m.z - 46), m)
	shot(m + Vector3(6.5, 1.6, 6.0), m + Vector3(0, 1.4, 0), 44)
	fade(0.0, 1.4)
	await wait(3.6)
	free_hands()
	aim("pyraq")
	bark("pyraq")
	keep(on(m.x + 13, m.z - 36), "plume")
	var trust := 0.0
	var fled := 0
	var quiet := false
	while true:
		var dt := get_process_delta_time()
		var to := flat(hero.global_position - pyraq.position)
		var d := to.length()
		var sp := flat(hero.vel).length()
		var go := 0.0
		var turn := 0.0
		pyraq.hoof.gaze = pyraq.hoof.gaze.lerp(Vector2(clampf(wrapf(atan2(-to.x, -to.z) - pyraq.rotation.y, -PI, PI), -.9, .9) * smoothstep(40.0, 22.0, d), 0), 1.0 - exp(-dt * 2.0))          # сен жаққа басын бұрып, құлағын тігеді
		pyraq.hoof.graze = lerpf(pyraq.hoof.graze, float(d > 30.0 and pose != "lie"), 1.0 - exp(-dt * 1.5))
		way = pyraq.position + to.normalized() * 24.0
		pyraq.t += dt
		if pose == "lie":
			trust += dt
			if fmod(trust, 5.2) < 3.4 and d > 2.6:
				go = 1.5
			turn = clampf(wrapf(atan2(-to.x, -to.z) - pyraq.rotation.y, -PI, PI) * 2.0, -1.1, 1.1)
			if d < 10.0 and not quiet:
				quiet = true
				control = false
				mark("tongue")
				var f := baby.global_position
				var s := flat(pyraq.position - f).normalized()
				shot(f + s.rotated(Vector3.UP, .7) * 1.5 + Vector3(0, .35, 0), f, 36, 5.0)
				await wait(1.8)
				sfx("purr", 1.9)          # дыбыс шығарғысы келеді де, өзі тоқтайды
				await wait(2.0)
				cine = null
				control = true
			if d < 2.9:
				break
		else:
			trust = 0.0
			if d < 26.0 and sp > 3.4 or d < 15.0 and sp > .4 or d < 8.0:
				fled += 1
				await _flee(m, fled)
				if fled == 1:
					bark("flee")
					toast("Ақырын жақында да, E басып шөпке жат", 5.0)
				continue
		_trot(pyraq, dt, go, turn)
		var can := d < 36.0
		if used and can:
			pose = "" if pose == "lie" else "lie"
			mark("lie")
			if pose == "lie" and not quiet and ui.queue.is_empty():
				bark("lie")
		w.me.slow = 0.0 if pose == "lie" else 1.0
		w.me.eye_h = .55 if pose == "lie" else 1.62
		hint(("E   тұру" if pose == "lie" else "E   шөпке жату") if can else "")
		await frame
	hint("")
	control = false
	pose = ""
	mark("trust")
	var a := hero.global_position
	var b := pyraq.position
	var side := flat(b - a).normalized().rotated(Vector3.UP, PI / 2)
	shot((a + b) / 2 + side * 4.2 + Vector3(0, 1.4, 0), (a + b) / 2 + Vector3(0, 1.2, 0), 46)
	await wait(1.6)
	touch = b + flat(a - b).normalized() * 1.4 + Vector3(0, 1.75, 0)
	sfx("neigh", .62)
	await wait(1.4)
	await say(Story1.T.mount)
	touch = null
	await fade(1.0, .9)

## Ешкім қозғамай тұрса да тірі: тыныс алады, құлағын қозғайды, саған бұрылып қарайды
func _idle_pyraq(dt: float) -> void:
	if pyraq == null or scene == "storm" or pyraq.hoof.frame >= Engine.get_process_frames() - 1:
		return
	var to := flat(hero.global_position - pyraq.global_position)
	var a := wrapf(atan2(-to.x, -to.z) - pyraq.rotation.y, -PI, PI)
	pyraq.t += dt
	pyraq.bank = lerpf(pyraq.bank, 0.0, 1.0 - exp(-dt * 5.0))
	pyraq.hoof.open = move_toward(pyraq.hoof.open, 0.0, dt * 3.0)
	pyraq.hoof.gaze = pyraq.hoof.gaze.lerp(Vector2(clampf(a, -.8, .8) * float(absf(a) < 2.2), 0), 1.0 - exp(-dt * 1.4))
	pyraq.gait(dt, pyraq.bank)

## Пырақ жаяу жүреді: go м/с, turn рад/с
func _trot(b: WBeast, dt: float, go: float, turn := 0.0) -> void:
	b.bank = lerpf(b.bank, go, 1.0 - exp(-dt * 4.0))
	b.rotation.y = wrapf(b.rotation.y + turn * dt, -PI, PI)
	b.position += Vector3(-sin(b.rotation.y), 0, -cos(b.rotation.y)) * b.bank * dt
	b.position.y = g.height(b.position.x, b.position.z)
	b.hoof.open = move_toward(b.hoof.open, 0.0, dt * 3.0)
	b.gait(dt, b.bank, turn)

func _flee(m: Vector3, n: int) -> void:
	sfx("neigh")
	mark("үркті")
	var from := pyraq.position
	var a := n * 2.2 + .7
	var to := on(m.x + cos(a) * 38.0, m.z + sin(a) * 30.0)
	if flat(to - hero.global_position).length() < 34.0:
		var q := m - flat(hero.global_position - m).normalized() * 42.0
		to = on(q.x, q.z)
	pyraq.hoof.graze = 0.0
	pyraq.hoof.gaze = Vector2.ZERO
	# шошып бұрылады, екпін алады, секіріп қалықтайды, жерге түсіп, шауып барып тоқтайды
	var d := flat(to - from)
	var L := d.length()
	var dir := d / maxf(L, .01)
	var v := 0.0
	var gone := 0.0
	var high := 0.0
	var t := 0.0
	while gone < L - .3 and t < 14.0:
		await frame
		var dt := minf(get_process_delta_time(), .05)
		t += dt
		var was := pyraq.rotation.y
		var face := wrapf(atan2(-dir.x, -dir.z) - was, -PI, PI)
		pyraq.rotation.y = wrapf(was + clampf(face * 4.0, -3.0, 3.0) * dt, -PI, PI)
		v = move_toward(v, 11.0 * clampf(1.2 - absf(face), .1, 1.0) if gone < L - 11.0 else 1.2, dt * (7.0 if gone < L - 11.0 else 6.0))
		gone += v * dt
		var q := from + dir * minf(gone, L)
		var k := clampf((gone - L * .28) / (L * .42), 0.0, 1.0)
		high = sin(PI * k) * 4.2
		q.y = g.height(q.x, q.z) + high
		pyraq.position = q
		pyraq.ph += dt * TAU * 1.5
		pyraq.flap = 1.0
		pyraq.hoof.air = move_toward(pyraq.hoof.air, float(high > .25), dt * 6.0)
		pyraq.hoof.open = move_toward(pyraq.hoof.open, float(k > 0.0 and k < .96), dt * 4.0)
		pyraq.lean_x = lerpf(pyraq.lean_x, cos(PI * k) * .22 * float(high > .05), 1.0 - exp(-dt * 6.0))
		pyraq.hoof.go(dt, v, wrapf(pyraq.rotation.y - was, -PI, PI) / dt)
		pyraq._wings(dt)
		pyraq.rig.flush(1.0)
	pyraq.bank = v
	pyraq.lean_x = 0.0
	to = on(pyraq.position.x, pyraq.position.z)
	pyraq.position = to

# ================================================================ 6. Дауыл
func drift(s: float) -> Vector2:              # жарық ағынның жолдан ауытқуы
	return Vector2(sin(s * .0062) * 8.0 + sin(s * .0147 + 1.0) * 4.0, sin(s * .0083 + 2.0) * 5.0 + sin(s * .019) * 2.0) * smoothstep(60.0, 260.0, s)

func _bolt_mat(kind: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://world/bolt.gdshader")
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("k", 0.0)                # берілмеген параметрді tween таппайды
	return m

## Екі нүктенің арасын қайта-қайта бөліп сындырады: ірі де, ұсақ та ирегі бар
static func _zigzag(a: Vector3, b: Vector3, deep: int) -> Array:
	var pts := [a, b]
	var k := a.distance_to(b) * .13
	for d in deep:
		var out := []
		for i in pts.size() - 1:
			out.append(pts[i])
			out.append((pts[i] + pts[i + 1]) * .5 + Vector3(randf() - .5, (randf() - .5) * .4, randf() - .5) * k)
		out.append(pts[-1])
		pts = out
		k *= .56
	return pts

## Найзағай түсті: ирек діңі мен бұтақтары бірнеше рет жарқ етіп өшеді
func _bolt(n: Node3D, warned: ShaderMaterial) -> void:
	var core := _bolt_mat(1)
	var halo := _bolt_mat(2)
	var pts := _zigzag(Vector3((randf() - .5) * 40.0, 92, (randf() - .5) * 40.0), Vector3.ZERO, 6)
	pts.pop_back()
	pts.append_array(_zigzag(Vector3.ZERO, Vector3((randf() - .5) * 30.0, -84, (randf() - .5) * 30.0), 6))
	var parts := [Kit.part(n, Kit.tube(pts, .13, .09, 5), core), Kit.part(n, Kit.tube(pts, 1.5, 1.0, 8), halo)]
	for i in 9:
		var p: Vector3 = pts[8 + i * 11]
		var a := randf() * TAU
		var arm := _zigzag(p, p + Vector3(cos(a), -.75 - randf() * .6, sin(a)) * (12.0 + randf() * 20.0), 4)
		parts.append(Kit.part(n, Kit.tube(arm, .075, .012, 4), core))
		parts.append(Kit.part(n, Kit.tube(arm, .7, .2, 6), halo))
	for q in parts:
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := light(n, Color(.7, .82, 1.0), 3.2, 130.0)
	l.omni_attenuation = .6
	var tw := n.create_tween()
	for e in [[1.0, .02], [.25, .07], [.95, .03], [.35, .08], [.75, .03], [0.0, .30]]:
		tw.tween_method(func(v: float):
			core.set_shader_parameter("k", v)
			halo.set_shader_parameter("k", v)
			warned.set_shader_parameter("k", v * .4)
			l.light_energy = 3.2 * v, float(l.get_meta("v", 0.0)), e[0], e[1])
		l.set_meta("v", e[0])
	tw.tween_callback(n.queue_free)

func _storm() -> void:
	w.day.hour = 16.0
	add_baby("shoulder")
	add_pyraq(Vector3(PATH[0][0], PATH[0][1], PATH[0][2]), Vector3(PATH[1][0], 0, PATH[1][2]))
	var curve := Curve3D.new()
	for i in PATH.size():
		var a := Vector3(PATH[maxi(i - 1, 0)][0], PATH[maxi(i - 1, 0)][1], PATH[maxi(i - 1, 0)][2])
		var b := Vector3(PATH[mini(i + 1, PATH.size() - 1)][0], PATH[mini(i + 1, PATH.size() - 1)][1], PATH[mini(i + 1, PATH.size() - 1)][2])
		var t := (b - a) / 6.0
		curve.add_point(Vector3(PATH[i][0], PATH[i][1], PATH[i][2]), -t, t)
	var L := curve.get_baked_length()
	var frame_at := func(s: float) -> Transform3D:
		var p := curve.sample_baked(clampf(s, 0.0, L - .5))
		var f := (curve.sample_baked(clampf(s + 6.0, 6.0, L)) - curve.sample_baked(clampf(s - 6.0, 0.0, L - 6.0))).normalized()
		return Transform3D(Basis.looking_at(f), p)
	var eye := Vector2(860.0, 1240.0)         # дауылдың тып-тыныш ортасы
	var last_s := 1650.0                      # осыдан кейін ашық теңіз
	_stream(frame_at, last_s)
	var s := 0.0
	var off := Vector2.ZERO
	var v := Vector2.ZERO
	var power := 1.0
	var next := 0.0
	var warn := []
	var voices := false
	var fwd_s := 28.0
	hero.rig.rotation = Vector3.ZERO
	hero.rig.position = Vector3.ZERO
	control = true
	fade(0.0, 1.2)
	aim("storm")
	bark("storm")
	var seen := {}
	toast("W, S: жоғары, төмен.  A, D: солға, оңға.  Жарық ізбен ұш", 7.0)
	var gates := [0.0, 560.0, 1240.0]
	while s < L - 70.0:
		await frame
		var dt := minf(get_process_delta_time(), .05)
		var still := smoothstep(eye.x - 40, eye.x + 40, s) * (1.0 - smoothstep(eye.y - 50, eye.y + 30, s))
		var sea := smoothstep(last_s - 60, last_s + 80, s)
		calm = still * .93
		var c := drift(s)
		var gap := off.distance_to(c)
		var flow := gap < 5.2 and sea < .5
		if still < .3 and sea < .5:
			power = clampf(power + dt * (.13 if flow else -.10), 0.0, 1.0)
		fwd_s = lerpf(fwd_s, lerpf(lerpf(36.0 if flow else 28.0, 17.0, still), 62.0, sea), 1.0 - exp(-dt * 1.5))
		s += fwd_s * dt
		var k := Vector2(float(w.me.key(KEY_D)) - float(w.me.key(KEY_A)) + w.me.pad(JOY_AXIS_LEFT_X), float(w.me.key(KEY_W)) - float(w.me.key(KEY_S)) - w.me.pad(JOY_AXIS_LEFT_Y))
		if bot.has("fly"):
			k = ((c if sea < .5 else Vector2.ZERO) - off).limit_length(1.0)
			for b in warn:
				if b.s - s < 50.0 and off.distance_to(b.o) < 6.0:
					k = (off - b.o + Vector2(.1, 0)).normalized()
		v = v.lerp(k.limit_length(1.0) * 12.5, 1.0 - exp(-3.2 * dt))
		off = (off + v * dt + Vector2(sin(time * 1.9) + sin(time * 3.7), sin(time * 2.3)) * dt * .8 * (1.0 - still)).limit_length(18.0)
		var f: Transform3D = frame_at.call(s)
		var pos := f.origin + f.basis.x * off.x + f.basis.y * off.y
		pos.y = maxf(pos.y, maxf(g.height(pos.x, pos.z), 0.0) + 6.0)
		var fwd := -f.basis.z
		var dir := (fwd * 28.0 + f.basis.x * v.x + f.basis.y * v.y).normalized()
		pyraq.global_transform = Transform3D(pyraq.global_basis.orthonormalized().slerp(Basis.looking_at(dir, (Vector3.UP + f.basis.x * v.x * .045).normalized()), 1.0 - exp(-6.0 * dt)), pos)
		pyraq.t += dt
		pyraq.flap = lerpf(pyraq.flap, .35 if still > .5 else .6 if flow else 1.0, 1.0 - exp(-dt * 3.0))
		var was := pyraq.ph
		pyraq.ph += dt * TAU * lerpf(.8, 1.4, pyraq.flap)
		if int(was / TAU) != int(pyraq.ph / TAU):
			sfx("beat", .62 + randf() * .1, -9)
		pyraq._pose_air()
		pyraq.rig.flush(1.0 - exp(-dt * 12.0))
		hero.horse(dt, pyraq, 11.0)
		cine = {pos = pos - fwd * 9.0 + f.basis.y * 2.7 - f.basis.x * v.x * .09, look = pos + fwd * 14.0 + f.basis.y * .6, fov = lerpf(74.0 if flow else 66.0, 60.0, still), rate = 99.0, play = true}
		w.me.shake = 0.0
		ui.meter = {t = "Пырақтың күші", k = power, bad = power < .35} if still < .3 and sea < .5 else {}
		# Найзағай: жарқыраған бағаннан тайқу керек
		if (s > 330.0 and s < 790.0 or s > 1290.0 and s < 1560.0) and time > next:
			next = time + 2.0
			if not seen.has("bolt"):
				seen.bolt = true
				bark("bolt")
			var at_s := s + 34.0 * 1.45
			var o := drift(at_s) if randf() < .65 else off + v * .5
			var q: Transform3D = frame_at.call(at_s)
			var gm := _bolt_mat(0)
			var n := Kit.part(self, Kit.cone(1.7, 1.7, 170, 20), gm, q.origin + q.basis.x * o.x + q.basis.y * o.y)
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.create_tween().tween_property(gm, "shader_parameter/k", 1.0, 1.0)
			things.append(n)
			warn.append({s = at_s, o = o, n = n, m = gm, t = time + 1.3})
		for b in warn.duplicate():
			if time > b.t:
				warn.erase(b)
				_bolt(b.n, b.m)
				sfx("thunder", 1.0 + randf() * .25)
				if absf(b.s - s) < 18.0 and off.distance_to(b.o) < 4.0:
					power = maxf(power - .32, 0.0)
					v += (off - b.o).normalized() * 14.0
					ui.hurt = 1.0
					mark("найзағай тиді")
		if still > .9 and not voices:
			voices = true
			mark("eye")
			sfx("whisper", 1.0, 0.0)
			bark("eye")
		if sea > .9 and not seen.has("sea"):
			seen.sea = true
			bark("sea")
		if power <= 0.0:
			mark("lost")
			control = false
			await fade(1.0, .7)
			for b in warn:
				b.n.queue_free()
			warn.clear()
			for q in gates:
				if q <= s:
					next = q
			s = next
			next = time + 3.0
			off = drift(s)
			v = Vector2.ZERO
			power = 1.0
			control = true
			fade(0.0, .8)
			toast("Жарық ізден шықсаң, пырақ шаршайды", 4.0)
	ui.meter = {}
	control = false
	await fade(1.0, 1.0)

func _stream(at: Callable, L: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(L / 5.0)
	for k in 3:
		var base := k * (n + 1) * 2
		for i in n + 1:
			var s := i * 5.0
			var f: Transform3D = at.call(s)
			var o := drift(s) + Vector2(cos(s * .05 + k * 2.1), sin(s * .05 + k * 2.1)) * 2.1
			var a := s * .05 + k * 2.1
			for e in [-1.0, 1.0]:
				var q: Vector2 = o + Vector2(cos(a + 1.57), sin(a + 1.57)) * float(e) * .75
				st.set_uv(Vector2(s / 40.0, float(e) * .5 + .5))
				st.set_normal(Vector3.UP)
				st.add_vertex(f.origin + f.basis.x * q.x + f.basis.y * q.y)
		for i in n:
			var a := base + i * 2
			for q in [a, a + 2, a + 1, a + 1, a + 2, a + 3]:
				st.add_index(q)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://world/stream.gdshader")
	m.render_priority = 4
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	things.append(mi)

# ================================================================ 7. Жаға
const BOSS_HP := 170.0
func _attackers(c: Vector3, boss := false, sparked := false) -> void:
	for f in foes:
		f.queue_free()
	foes.clear()
	if boss:
		var b := WFoe.new()
		add_child(b)
		b.begin(self, on(c.x - 26.0, c.z - 14.0), 13.0, false, 2.1)
		b.bite.connect(hurt)
		b.life(BOSS_HP)
		if sparked:
			b.hp = BOSS_HP * .5
		b.floor_hp = 0.0 if sparked else BOSS_HP * .5
		foes.append(b)
	for i in 1 if boss else 3:
		var a := i * 2.1 + .4
		var f := WFoe.new()
		add_child(f)
		f.begin(self, on(c.x + cos(a) * 9.0, c.z + sin(a) * 9.0), 4.0, false)
		f.bite.connect(hurt)
		f.turn = a
		foes.append(f)

## Басшысы келеді: камера оны ұшып келгенше бақылайды
func _arrive(b: WFoe) -> void:
	control = false
	bot.erase("foe")
	b.prey = hero
	if w.args.has("stage"):
		b.hp = b.floor_hp + 1.0
	sfx("roar", .6, 4.0)
	aim("boss")
	var eye := hero.global_position + Vector3(0, 1.9, 0) + flat(hero.global_position - b.position).normalized() * 3.2
	var t := 0.0
	while t < 2.4:
		await frame
		t += get_process_delta_time()
		shot(eye, b.center(), 30, 7.0)
	w.me.look = Vector2(atan2(hero.global_position.x - b.position.x, hero.global_position.z - b.position.z), .1)
	safe = 1.5
	free_hands()
	bark("boss")

## Гүлімай құлап қалады, балапан бірінші рет от шашады
func _spark(b: WFoe) -> void:
	control = false
	armed = false
	pull = 0.0
	bow.visible = false
	ui.cross = -1.0
	bot.erase("foe")
	bot.erase("draw")
	safe = 999.0
	mark("pinned")
	var q := qyrau.global_position
	var to := flat(hero.global_position - q).normalized() if flat(hero.global_position - q).length() > 1.0 else Vector3.RIGHT
	var rt := to.cross(Vector3.UP)
	b.prey = qyrau
	b.position = q - to * 3.9 + Vector3(0, 2.0, 0)
	b.go("held")
	qyrau.set_meta("mode", "fall")
	var fell := (rt * .85 - to * .5).normalized()          # қылышы қолынан ұшып, қасында шөпте жатыр
	qyrau.set_meta("drop", Transform3D(Basis(fell.cross(Vector3.UP), fell, Vector3.UP), on(q.x + rt.x * .85 + to.x * .5, q.z + rt.z * .85 + to.z * .5) + Vector3(0, .035, 0)))
	q_look = b.position
	for o in foes:                          # қалғаны бұл сәтте кадрға кірмейді
		if o != b:
			o.position += (rt * -45.0) + Vector3(0, 6, 0)
			o.go("circle")
	put(on(q.x + to.x * 6.2, q.z + to.z * 6.2), q)
	press = Vector4(q.x, q.y, q.z, 16.0)
	sfx("roar", .7, 3.0)
	w.me.shake = 1.0
	shot(q + rt * 7.4 + to * 4.0 + Vector3(0, 1.1, 0), q - to * 1.7 + Vector3(0, 2.75, 0), 58)
	await wait(1.6)
	await say(Story1.T.pinned)
	var face := hero.global_position + to * -2.0 + rt * .9 + Vector3(0, 1.75, 0)
	shot(face, hero.global_position + Vector3(0, 1.62, 0), 36)
	w.me.slow = 0.0
	control = true
	hint("E   балапанға сен")
	while not used:
		await frame
	hint("")
	control = false
	var fl := WFight.jet()
	add_child(fl)
	things.append(fl)
	var mouth := baby.rig.at("head").origin - hero.global_basis.z * .15
	fl.global_position = mouth
	fl.look_at(b.center() + Vector3(0, .4, 0))
	var glow := light(self, Color(1, .55, .2), 0.0, 14.0, mouth - to * 2.0)
	things.append(glow)
	shot(hero.global_position + to * 2.6 + rt * 2.0 + Vector3(0, 2.1, 0), b.center() + Vector3(0, .3, 0), 50)
	sfx("chirp", .8, 2.0)
	await wait(.35)
	fl.emitting = true
	sfx("fire", .9, 4.0)
	mark("spark")
	var t := 0.0
	while t < 1.7:
		await frame
		t += get_process_delta_time()
		glow.light_energy = 6.0 * (1.0 + sin(time * 31.0) * .15)
		if t > .5 and b.state == "held":
			b.floor_hp = 0.0
			b.go("burn")
			b.flash = 1.0
			sfx("roar", 1.0, 3.0)
			w.me.shake = 1.2
		if t > .5 and fmod(t, .2) < get_process_delta_time():
			Kit.burst(self, b.center(), Color("ffb060"), 14, 4.0, .05)
			b.flash = 1.0
	fl.emitting = false
	glow.create_tween().tween_property(glow, "light_energy", 0.0, .6)
	shot(hero.global_position - to * 3.0 + rt * 1.5 + Vector3(0, 1.6, 0), hero.global_position + Vector3(0, 1.5, 0), 40)
	b.c = 0.0
	b.state = "held"
	await say(Story1.T.spark)
	b.go("burn")
	qyrau.remove_meta("drop")
	qyrau.set_meta("mode", "fight")
	press = Vector4.ZERO
	w.me.slow = 1.0
	put(hero.global_position, b.position)
	armed = true
	fight.flame = true
	fight.cool = 2.5
	free_hands()
	safe = 2.0
	toast("Ол есеңгіреп қалды! Қылышпен шап!   F: балапан от шашады", 6.0)

## Соңында: оттан алыста, қараңғыда екі гоблин тұр
func _spy(pit: Vector3) -> void:
	await fade(1.0, 1.0)
	var at := on(pit.x + 34.0, pit.z + 9.0)
	var to := flat(pit - at).normalized()
	var rt := to.cross(Vector3.UP)
	for i in 2:
		var m := WEren.new()
		add_child(m)
		things.append(m)
		m.setup(g, "gob%d" % i)
		m.rig.scale = Vector3.ONE * (.88 - i * .05)
		m.global_position = on(at.x + rt.x * (i * 1.3 - .3), at.z + rt.z * (i * 1.3 - .3))
		m.yaw = atan2(-to.x, -to.z) + (.5 if i == 0 else -.5)
		extras.append(m)
	things.append(light(self, Color(1, .56, .25), 1.6, 6.0, at + to * 1.4 + Vector3(0, .5, 0)))
	things.append(light(self, Color(.55, .68, 1.0), 1.2, 7.0, at - to * 2.6 + Vector3(0, 2.6, 0)))
	press = Vector4(at.x, at.y, at.z, 12.0)
	shot(at - to * 3.6 + rt * .4 + Vector3(0, 1.75, 0), at + to * 14.0 + rt * .4 + Vector3(0, .6, 0), 42)
	sfx("whisper", .7, -2.0)
	mark("spy")
	await fade(0.0, 1.4)
	await wait(1.4)
	await say(Story1.T.spy)
	await fade(1.0, 1.4)

func _shore() -> void:
	w.day.hour = 16.7
	var c := on(SHORE.x, SHORE.y)
	var land := on(c.x + 17, c.z + 3)
	for q in [["wreck0", 32, -26, 40, -.3], ["crates", 12, -9, 20, 0.0], ["barrels", 15, -13, 70, 0.0]]:
		var n := MeshInstance3D.new()
		n.mesh = WMesh.make("props", q[0], w.places.mat("dala"))
		add_child(n)
		things.append(n)
		n.global_position = on(c.x + q[1], c.z + q[2])
		n.global_position.y = maxf(n.global_position.y, -1.6) + q[4]
		n.rotation = Vector3(0, deg_to_rad(q[3]), .12 if q[0] == "wreck0" else 0.0)
	add_baby("shoulder")
	add_pyraq(on(land.x + 7, land.z + 6), c)
	_stand(pyraq)
	add_qyrau(c, land)
	qyrau.set_meta("mode", "guard")
	put(land, c)
	_attackers(c)
	_lives(5)
	fight.flame = false
	w.me.jumps = false
	shot(c + Vector3(-7.0, 1.9, -4.2), c + Vector3(1.0, 1.8, .6), 52)
	fade(0.0, 1.2)
	w.sound.loops.calm.stream_paused = true
	await wait(3.4)
	q_look = hero.global_position
	mark("qyrau")
	await say(Story1.T.shore)
	armed = true
	free_hands()
	aim("shore")
	toast("Сол жақ батырма: қылыш.   Оң жағын ұстап тұр: садақ, сол жағымен ат.   Бос орын: жалтару", 10.0)
	qyrau.set_meta("mode", "fight")
	for f in foes:
		f.prey = qyrau
	foes[0].prey = hero
	var boss := false
	var sparked := false
	var stage: String = w.args.get("stage", "")      # сынақ: --stage=boss не meet, шайқастың басын аттап өтеді; ot: бірден кешкі от басы
	if stage != "":
		for f in foes:
			f.state = "dead"
		boss = stage in ["meet", "ot"]
	while true:
		if not foes.any(func(f): return f.alive()):
			if boss:
				break
			boss = true
			mark("boss")
			_attackers(c, true)
			_lives(mini(hp + 2, 5))
			await _arrive(foes[0])
		if boss and not sparked and hp > 0 and foes[0].hp <= foes[0].floor_hp:
			sparked = true
			await _spark(foes[0])
		var tgt: WFoe = null
		for f in foes:
			if f.alive() and (tgt == null or f.position.distance_to(hero.global_position) < tgt.position.distance_to(hero.global_position)):
				tgt = f
		if bot and tgt:
			bot.foe = tgt
		if hp <= 0:
			control = false
			mark("lost")
			await fade(1.0, .8)
			_lives(5)
			_attackers(c, boss, sparked)
			fight.clear()
			put(land, c)
			qyrau.global_position = c
			free_hands()
			fade(0.0, .8)
		await frame
	mark("won")
	bot.erase("foe")
	qyrau.set_meta("mode", "stand")
	w.sound.loops.calm.stream_paused = false
	q_look = hero.global_position
	aim("meet")
	bark("won")
	armed = false
	bow.visible = false
	ui.cross = -1.0
	w.me.slow = 1.0
	pull = 0.0
	var bx: Array = Story1.BITS.shore[0]
	bit(on(c.x + bx[0][0], c.z + bx[0][1]), bx[1], bx[2], bx[3])
	keep(on(c.x + 9, c.z + 6), "bottle")
	ui.hearts = -1
	await wait(1.8)
	while not near(qyrau.global_position, 2.4):
		way = qyrau.global_position
		q_look = hero.global_position
		await frame
	way = null
	aim("")
	control = false
	await fade(1.0, .6)
	# Танысу: Гүлімайды бірінші болып балапан ұнатады
	for f in foes:
		f.queue_free()
	foes.clear()
	armed = false
	bow.visible = false
	ui.hearts = -1
	ui.cross = -1.0
	var a := on(c.x - 1.3, c.z)
	var b := on(c.x + 1.3, c.z)
	put(a, b)
	qyrau.global_position = b
	qyrau.yaw = atan2(b.x - a.x, b.z - a.z)
	q_look = a
	baby.queue_free()
	add_baby("ground")
	baby.position = a + Vector3(.3, 0, .7)
	baby_spot = b + Vector3(-.5, 0, .7)
	baby_look = qyrau
	shot(c + Vector3(-.2, 1.5, 4.4), c + Vector3(0, 1.15, 0), 46)
	mark("meet")
	press = Vector4(c.x, c.y, c.z, 14.0)
	if stage != "ot":
		fade(0.0, .6)
		await wait(2.4)
		shot(baby_spot + Vector3(.25, .75, -1.75), baby_spot + Vector3(0, .42, 0), 40)
		sfx("chirp", 1.3)
		await wait(2.4)
		baby_look = hero
		shot(c + Vector3(-2.3, 1.7, 1.9), b + Vector3(0, 1.45, 0), 40)
		await say(Story1.T.after)
		# Бұл сөзді ол кеше ғана естіген: бірінші рет бұрылып қарайды
		shot(a + Vector3(1.5, 1.75, 1.0), a + Vector3(0, 1.62, 0), 38)
		hero.yaw += 2.0
		await wait(1.0)
		var y0 := hero.yaw
		var t := 0.0
		while t < 1.0:
			await frame
			t += get_process_delta_time() / 1.3
			hero.yaw = y0 - 2.0 * smoothstep(0.0, 1.0, t)
		await wait(.6)
		await say(Story1.T.same)
	await fade(1.0, 1.0)
	# Кешкі от
	w.day.hour = 20.2
	var pit := on(c.x - 9, c.z + 4)
	campfire(pit)
	heat = .9
	for sd in [-1, 1]:
		var n := thing(self, "boren", on(pit.x + sd * 2.0, pit.z) + Vector3(0, .235, 0), Vector3(0, 90 - sd * 90, 0))
		things.append(n)
	put(on(pit.x - 1.95, pit.z), pit)
	pose = "sit"
	hero.global_rotation.y = hero.yaw
	qyrau.global_position = on(pit.x + 1.95, pit.z)
	q_look = pit
	qyrau.yaw = PI / 2
	qyrau.set_meta("mode", "sit")
	baby.position = on(pit.x + .5, pit.z + 1.5)
	baby_spot = baby.position
	baby_look = pit
	pyraq.position = on(pit.x + 5.5, pit.z - 5)
	var nap := Node3D.new()
	add_child(nap)
	things.append(nap)
	nap.global_position = on(pit.x - .9, pit.z + 1.5) + Vector3(0, .22, 0)
	_egg(nap, .42)
	var glow := light(nap, Color(.5, .75, 1.0), .3, 2.4, Vector3(0, .3, .5))
	_stand(pyraq)
	shot(pit + Vector3(.3, 1.5, 5.8), pit + Vector3(0, .95, 0), 46)
	mark("camp")
	press = Vector4(pit.x, pit.y, pit.z, 14.0)
	fade(0.0, 1.6)
	await wait(3.4)
	await say(Story1.T.fire)
	ui.ask(Story1.CAKE.map(func(q): return q[0]))
	var pick: int = await ui.done
	await say([["Ерен", Story1.CAKE[pick][0] + "."], ["Гүлімай", Story1.CAKE[pick][1]]])
	# Екінші жұмыртқа: келесі тарауға көпір
	sfx("ice", 1.6)
	shot(nap.global_position + Vector3(-.5, 1.7, 1.5), nap.global_position, 34)
	for i in 3:
		await wait(.45)
		nap.rotation = Vector3(randf_range(-.16, .16), 0, randf_range(-.2, .2))
		glow.light_energy = 1.0 - i * .2
	await say(Story1.T.egg)
	mark("egg")
	shot(pit + Vector3(1.6, 2.8, 10.5), pit + Vector3(0, 2.4, 0), 50, 1.2)
	await wait(4.5)
	await _spy(pit)

func _stand(b: WBeast) -> void:
	b.bank = 0.0
	b.position.y = g.height(b.position.x, b.position.z)
	b._pose_ground()
	b.rig.flush(1.0)

# ================================================================ 8-11. Терең Тау: world/deep.gd
func _trail() -> void:
	await deep.trail()

func _forge() -> void:
	await deep.forge()

func _clock() -> void:
	await deep.clock()

func _rise() -> void:
	await deep.rise()

# ================================================================ 1-тараудың үшінші бөлігі: Тұман мен Қайсар (world/mist.gd)
func _fog() -> void:
	await mist.fog()

func _dream() -> void:
	await mist.dream()

func _wake() -> void:
	await mist.wake()

func _gate() -> void:
	await agash.gate()

func _saule() -> void:
	await agash.saule()

func _ride() -> void:
	await agash.ride()

func _root() -> void:
	await agash.root()
