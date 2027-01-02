class_name Part1 extends Node
## Бірінші ойнауға болатын бөлік: үңгірден алғашқы досқа дейін. Жеті көрініс.

const WORLDS := ["jaylau", "den", "storm", "coast", "yard"]
const ORDER := ["home", "den", "hatch", "gorge", "pyraq", "storm", "shore"]

var g
var active := false
var scene := ""
var cast := {}           # аты -> түйін
var hearts := false      # жан көрсетіле ме
var auto := Vector3.ZERO # кинода Ерен өзі жүретін бағыт
var way = null           # боттың баратын жері
var viverns := []
var loud := 0.0          # соңғы дыбыстың күші, 0..1
var fuss := 0.0          # балапанның шыдамы
var stone_t := 0.0
var told := {}
var shoulder: Node3D
var bag: Node3D
var ripples := []
# Бот пен экранға керек сандар
var warmth := 0.0
var flight := {}

func _init(game) -> void:
	g = game

func make(kind: String) -> Node3D:
	match kind:
		"jaylau": return Jaylau.new(g)
		"den": return Den.new(g)
		"storm": return Storm.new(g)
		"yard": return Yard.new(g)
	return Coast.new(g)

# ---------------------------------------------------------------- Негізгі ойын сұрайтын нәрселер
func busy_hands() -> bool:
	if not active:
		return false
	return not scene in ["gorge", "shore"] or g.hero.hush > 0.05 or (g.hero.egg and g.hero.egg.visible)

func can_be_eaten() -> bool:
	return g.control and g.hero.hp > 0

func step(p: Vector3, sp: float) -> void:
	if scene != "gorge":
		return
	var scree: bool = g.world.on_scree(p)
	var run := sp > 3.6
	if scree:
		g.sfx("pebble", 0.9 + randf() * 0.2)
	noise(p, (28.0 if run else 13.0) if scree else (23.0 if run else 4.0))

## Дыбыс шықты: виверндер естиді, жерде толқын көрінеді.
func noise(p: Vector3, r: float) -> void:
	loud = maxf(loud, r / 28.0)
	if g.bot and r > 6.0:
		print("BOT noise %.0f at %s scree=%s" % [r, p.round(), g.world.on_scree(p)])
	for v in viverns:
		if is_instance_valid(v):
			v.hear(p, r)
	if r < 6.0:
		return
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.95, 0.9, 0.78, 0.22)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.965
	ring.outer_radius = 1.0
	ring.rings = 48
	ring.ring_segments = 3
	var n := Kit.part(g.world, ring, m, g.world.on(p) + Vector3(0, 0.25, 0))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.scale = Vector3(0.4, 0.1, 0.4)
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "scale", Vector3(r * 0.5, 0.1, r * 0.5), 0.75).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.75)
	tw.chain().tween_callback(n.queue_free)

## Тас лақтыру: дыбыс басқа жақтан шығады.
func throw() -> bool:
	if not active:
		return false
	if scene != "gorge" or stone_t > 0 or g.hero.hush > 0.3:
		return true
	stone_t = 1.2
	var from: Vector3 = g.hero.global_position + Vector3(0, 1.6, 0)
	var d := -Basis.from_euler(Vector3(clampf(g.pitch + 0.42, -0.2, 1.0), g.yaw, 0)).z
	g.hero.rotation.y = atan2(d.x, d.z)
	g.sfx("dodge", 1.4)
	var n := Kit.part(g.world, Land.crag(97, 9, 9), Land.surf("rock", Color("d6cfc2"), 0.9), from, Vector3.ZERO, Vector3.ONE * 0.09)
	_flying(n, d * 17.0)
	return true

func _flying(n: Node3D, v: Vector3) -> void:
	var age := 0.0
	while is_instance_valid(n) and age < 4.0:
		var dt: float = g.get_process_delta_time()
		age += dt
		v.y -= 12.0 * dt
		var p := n.global_position + v * dt
		var floor_y: float = g.world.height(p)
		if p.y < floor_y + 0.05:
			# Тік қабырғаға тисе, шатқалға қайта құлайды
			if floor_y - n.global_position.y > 0.6:
				v = Vector3(-v.x * 0.25, v.y, -v.z * 0.25)
				g.sfx("stone", 1.3)
			else:
				g.sfx("stone", 0.95 + randf() * 0.15)
				noise(p, 21.0)
				await g.wait(3.0)
				break
		else:
			n.global_position = p
			n.rotation.x += dt * 9.0
		await g.frame
	if is_instance_valid(n):
		n.queue_free()

func _process(dt: float) -> void:
	if not active:
		return
	loud = maxf(loud - dt * 0.9, 0.0)
	stone_t = maxf(stone_t - dt, 0.0)

# ---------------------------------------------------------------- Құралдар
func clear() -> void:
	for n in cast.values() + viverns:
		if is_instance_valid(n):
			n.queue_free()
	cast.clear()
	viverns.clear()
	g.calm()
	g.dragon.reset()
	g.dragon.follow = false
	g.dragon.perch = null
	g.dragon.spot = null
	g.dragon.look = g.hero
	g.dragon.hide()
	g.hero.dismount()
	g.hero.down = false
	g.hero.slow = false
	g.hero.hush = 0.0
	g.hero.hp = g.hero.max_hp
	for n in [g.hero.lamp, g.hero.egg]:
		if n:
			n.hide()
	hearts = false
	auto = Vector3.ZERO
	way = null
	g.ui.meter("")
	g.ui.goal("")
	g.ui.hint("")

func add(n: Node3D, called: String, at: Vector3, face = null) -> Node3D:
	randomize()          # модельдер өз пішіні үшін тұрақты сан қолданады, содан кейін қайта араластырамыз
	g.add_child(n)
	cast[called] = n
	g.put(n, at, face)
	return n

func props() -> void:
	var h: Hero = g.hero
	if shoulder:
		return
	shoulder = Kit.pivot(h.rig.hold("Chest"), Vector3(0.19 * h.side, 0.17, -0.02))
	h.lamp = Kit.pivot(h)
	var iron := Kit.mat(Color("2a2622"), 0.0, 0.2)
	for y in [-0.05, -0.24]:
		Kit.part(h.lamp, Kit.cone(0.05, 0.06, 0.02, 10), iron, Vector3(0, y, 0))
	for i in 4:
		Kit.part(h.lamp, Kit.box(0.008, 0.19, 0.008), iron, Vector3(cos(i * PI / 2) * 0.05, -0.145, sin(i * PI / 2) * 0.05))
	Kit.part(h.lamp, Kit.ball(0.026, 8, 6), Kit.mat(Color("ffb45c"), 6.0, 0.0), Vector3(0, -0.15, 0), Vector3.ZERO, Vector3(1, 1.5, 1)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := Kit.lamp(h.lamp, Color("ffa558"), 2.1, 9.5, Vector3(0, -0.1, 0))
	l.shadow_enabled = true
	h.lamp.hide()
	h.egg = Kit.pivot(h.rig.hold("Chest"), Vector3(0, -0.28, 0.27))
	Ulan.egg_mesh(h.egg, Vector3.ZERO, 0, 0.7)
	Kit.lamp(h.egg, Color("ff8a3c"), 0.0, 2.2, Vector3(0, 0, 0.2))
	h.egg.hide()
	# Екінші жұмыртқа салынған дорба
	bag = Kit.pivot(h.rig.hold("Hips"), Vector3(-0.22 * h.side, 0.02, -0.1))
	Kit.part(bag, Kit.lump(0.15, 0.12, 6, 16), Land.surf("soil", Color("a08a6c"), 2.2, true, 0.0, 0.4), Vector3.ZERO, Vector3.ZERO, Vector3(0.75, 1.15, 0.95))
	Ulan.egg_mesh(bag, Vector3(0, 0.09, 0), 1, 0.5)
	bag.hide()

func baby(where: String) -> void:
	var d: Dragon = g.dragon
	d.show()
	d.perch = shoulder if where == "shoulder" else null
	d.size = 0.125 if where == "shoulder" else 0.2
	d.belly.light_energy = 0.12
	d.belly.omni_range = 1.5

func named() -> String:
	return g.save.get("name", "Балапан")

## Күту: шарт орындалғанша кадр сайын.
func until(cond: Callable) -> void:
	while not cond.call():
		await g.frame

func near(p: Vector3, r: float) -> bool:
	return Kit.flat(g.hero.global_position - p).length() < r

# ---------------------------------------------------------------- Бас мәзір
func play() -> void:
	active = true
	props()
	g.wolf.hide()
	g.boss.hide()
	while true:
		scene = "menu"
		g.in_menu = true
		g.control = false
		g.cut = true
		clear()
		# Суретке түсіргенде бірден керек әлем ашылады, мәзірдің көлі құрылмайды
		g.place("jaylau" if not g.bot or g.bot.shots == "" else {"den": "den", "hatch": "den", "storm": "storm", "shore": "coast", "yard": "yard"}.get(g.save.get("at", "") if g.bot.kind != "yard" else "yard", "jaylau"))
		g.put(g.hero, Jaylau.START, Jaylau.LAKE)
		g.shot(Jaylau.START + Vector3(-7, 7.6, 9), Vector3(20, 4.5, 8), 50)
		g.tune("dawn")
		g.ui.fade(0.0, 1.6)
		g.mark("menu")
		var r: int = await g.ui.menu(g.save.get("at", "") in ORDER)
		if g.bot and g.bot.kind == "yard":
			r = 3
		if r == 3:
			await g.ui.fade(1.0, 0.6)
			g.in_menu = false
			clear()
			scene = "yard"
			await do_yard()
			return
		if r == 4:
			to_world()
			return
		if r == 2:
			g.get_tree().quit()
			return
		if r == 1:
			g.save = {}
		await g.ui.fade(1.0, 0.6)
		g.in_menu = false
		var from: String = g.save.get("at", "home")
		for i in range(ORDER.find(from), ORDER.size()):
			scene = ORDER[i]
			clear()
			bag.visible = i >= 3
			g.checkpoint(scene)
			g.mark(scene)
			await call("do_" + scene)
			g.control = false
			g.cut = true
		g.in_menu = true
		g.ui.meter("")
		g.save.at = ""
		g.store()
		g.mark("end")
		var e: int = await g.ui.finish("Алғашқы от", "Мың жылдан бері Ереннің отының басында\nбірінші рет біреу отыр.", "Бірінші бөлік аяқталды.", ["Басынан ойнау", "Ашық әлемге шығу", "Шығу"])
		await g.ui.fade(1.0, 0.6)
		if e == 1:
			to_world()
			return
		if e == 2:
			g.get_tree().quit()
			return
		g.save = {}

## world/world.tscn: картадағы 12 құрлық
func to_world() -> void:
	g.get_tree().change_scene_to_file.call_deferred("res://world/world.tscn")

# ---------------------------------------------------------------- 1. Қайту
func do_home() -> void:
	await g.enter("jaylau")
	var w: Jaylau = g.world
	w.cave_glow.light_energy = 0.0
	g.tune("dawn")
	var h: Hero = g.hero
	g.put(h, Jaylau.START + Vector3(-7, 0, 3), Jaylau.START)
	auto = Kit.flat(Jaylau.START - h.global_position).normalized() * 0.62
	# Артында дауыл қабырғасы, алдында көл
	var o: Vector3 = g.world.on(Jaylau.START)
	g.shot(o + Vector3(4.2, 1.25, -3.4), o + Vector3(-7, 3.0, 3.6), 50)
	g.ui.fade(0.0, 2.2)
	await g.wait(4.2)
	auto = Vector3.ZERO
	g.release()
	g.ui.toast("Тышқанмен қара, WASD пернелерімен жүр, Shift: жүгіру", 5.0)
	var touched := false
	var mouth := Jaylau.MOUTH + Vector3(0, 0, -2.5)
	while not near(mouth, 3.4):
		way = Jaylau.DOOR + Vector3(-1.2, 0, 0) if not touched else mouth
		var here := not touched and near(Jaylau.DOOR + Vector3(-0.9, 0, 0), 2.0)
		g.ui.hint("E  Жақтауға қол тигізу" if here else "")
		if here and g.used:
			g.ui.hint("")
			touched = true
			await _notches(w)
		await g.frame
	g.control = false
	await g.ui.fade(1.0, 1.0)

func _notches(w: Jaylau) -> void:
	var h: Hero = g.hero
	g.control = false
	g.cut = true
	var n: Vector3 = w.notches.global_position
	g.put(h, n + Vector3(-0.72, 0, -0.42), n)
	g.mark("notches")
	g.cine = {pos = n + Vector3(-1.5, 0.95, 0.75), look = n + Vector3(0, 0.78, 0), fov = 38.0, rate = 6.0}
	h.touch = n + Vector3(-0.05, 0.86, 0.02)
	await g.wait(2.2)
	# Ең төменгісінен ең жоғарғысына дейін
	var tw := create_tween()
	tw.tween_method(func(y: float):
		h.touch = n + Vector3(-0.05, minf(y, 1.75), 0.02)
		g.cine = {pos = n + Vector3(-1.5, 0.35 + y * 0.72, 0.75), look = n + Vector3(0, y, 0), fov = 38.0, rate = 6.0}, 0.86, 2.15, 3.4)
	await g.wait(4.6)
	h.touch = null
	g.sfx("roar", 0.34)
	g.shake = 0.25
	await g.wait(0.8)
	var m := w.on(Jaylau.MOUTH)
	create_tween().tween_property(w.cave_glow, "light_energy", 2.6, 1.5)
	g.shot(m + Vector3(9, 4.2, 17), m + Vector3(0, 2.6, -4), 46)
	await g.wait(2.6)
	g.release()
	g.yaw = atan2(h.global_position.x - Jaylau.MOUTH.x, h.global_position.z - Jaylau.MOUTH.z)

# ---------------------------------------------------------------- 2. Үңгір
func do_den() -> void:
	await g.enter("den")
	var w: Den = g.world
	w.light(false)
	w.stoke(0.0)
	g.music.stop()
	var h: Hero = g.hero
	h.lamp.show()
	h.slow = true
	var u: Ulan = add(Ulan.new(g), "Ұлан", Den.BED, Den.BED + Vector3(0, 0, 5))
	g.put(h, Den.ENTER, Den.BED)
	g.release()
	g.cam.global_position = h.global_position + Vector3(0, 2, 5)
	g.ui.fade(0.0, 1.8)
	way = Den.BED + Vector3(0.6, 0, 5.4)
	await until(func(): return near(Den.BED, 7.6))
	way = null
	g.control = false
	g.cut = true
	g.sfx("pebble", 0.6)
	g.shake = 0.4
	g.shot(Den.BED + Vector3(4.6, 1.5, 9.4), Den.BED + Vector3(-0.2, 1.7, 1.2), 46)
	await g.wait(1.1)
	g.put(h, Den.BED + Vector3(1.6, 0, 7.6), Den.BED + Vector3(0, 0, 2))
	u.wake()
	g.mark("wake")
	await g.wait(2.8)
	await g.say(Story1.T.den)
	g.cut = true
	g.control = false
	# Қанатын көтереді: астында екі жұмыртқа
	u.want_lift = 1.0
	g.sfx("beat", 0.45)
	var e := u.eggs.global_position
	g.shot(e + Vector3(1.5, 1.3, 3.6), e + Vector3(0, 0.35, 0), 42)
	await g.wait(3.2)
	g.mark("eggs")
	await g.say(Story1.T.eggs)
	g.control = false
	await g.ui.fade(1.0, 1.2)

# ---------------------------------------------------------------- 3. Жарылу
func do_hatch() -> void:
	await g.enter("den")
	var w: Den = g.world
	w.light(true)
	w.stoke(1.0)
	g.tune("dawn")
	var h: Hero = g.hero
	h.egg.show()
	h.slow = true
	for l in w.logs:
		l.show()
	var u: Ulan = add(Ulan.new(g), "Ұлан", Den.BED, Den.BED + Vector3(0, 0, 5))
	u.awake = 0.45
	u.want_awake = 0.45
	g.put(h, Den.FIRE + Vector3(1.2, 0, 2.6), Den.FIRE)
	g.release()
	g.ui.fade(0.0, 1.4)
	g.ui.toast("Жұмыртқаны жылыт: отқа тым жақындама, алыстама да", 6.0)
	var ember: OmniLight3D = h.egg.get_children().filter(func(c): return c is OmniLight3D)[0]
	var ready := 0.0
	var heat := 1.0
	var carry := false
	var band := Vector2(0.46, 0.80)
	var said := false
	while ready < 1.0:
		var dt: float = g.get_process_delta_time()
		heat = maxf(heat - dt * 0.028, 0.12)
		w.stoke(heat)
		var d := Kit.flat(h.global_position - Den.FIRE).length()
		warmth = lerpf(warmth, clampf(heat * exp(-(d - 0.95) * 0.40), 0.0, 1.0), 1.0 - exp(-1.6 * dt))
		var good := warmth > band.x and warmth < band.y
		if good:
			ready += dt / 38.0
		g.ui.meter("Жұмыртқа тоңып тұр" if warmth < band.x else ("Жұмыртқа қызып кетті" if warmth > band.y else "Жұмыртқаның ішінде бірдеңе қозғалды" if ready > 0.55 else "Жұмыртқа жылынып жатыр"), warmth, band, not good)
		ember.light_energy = ready * (0.7 + 0.5 * maxf(sin(g.time * (2.0 + ready * 5.0)), 0.0))
		h.egg.rotation.z = sin(g.time * 23.0) * 0.07 * ready * step_at(sin(g.time * 1.7), 0.6)
		var log_near: Node3D = null
		for l: Node3D in w.logs:
			if l.visible and near(l.global_position, 1.7):
				log_near = l
		var by_fire := d < 2.1
		way = null
		if not carry and heat < 0.55:
			for l: Node3D in w.logs:
				if l.visible and (way == null or h.global_position.distance_to(l.global_position) < h.global_position.distance_to(way)):
					way = l.global_position
			if not said:
				said = true
				g.ui.toast("От басылып барады. Үңгірде отын бар", 4.0)
		elif carry:
			way = Den.FIRE
		g.ui.hint("E  Отын алу" if log_near and not carry else ("E  Отқа тастау" if carry and by_fire else ""))
		if g.used and log_near and not carry:
			carry = true
			log_near.hide()
			g.sfx("stone", 1.5)
		elif g.used and carry and by_fire:
			carry = false
			heat = minf(heat + 0.62, 1.05)
			g.sfx("fire", 0.8)
			Kit.burst(w, Den.FIRE + Vector3(0, 0.5, 0), Color("ffb060"), 26, 3.0, 0.03)
		await g.frame
	g.ui.meter("")
	g.ui.hint("")
	way = null
	await _born(w, heat)

func step_at(v: float, edge: float) -> float:
	return 1.0 if v > edge else 0.0

func _born(w: Den, heat: float) -> void:
	var h: Hero = g.hero
	var d: Dragon = g.dragon
	g.control = false
	g.cut = true
	await g.ui.fade(1.0, 0.5)
	w.stoke(maxf(heat, 0.75))
	h.egg.hide()
	var spot := Den.FIRE + Vector3(1.75, 0, 0.7)
	g.put(h, Den.FIRE + Vector3(3.0, 0, 2.0), spot)
	h.down = false
	var e := Ulan.egg_mesh(w, spot + Vector3(0, 0.27, 0), 0, 0.85)
	var inside := Kit.lamp(e, Color("ff8a3c"), 1.6, 2.5)
	g.shot(spot + Vector3(1.1, 0.55, 1.35), spot + Vector3(-0.1, 0.3, 0), 40)
	g.ui.fade(0.0, 0.7)
	for i in 4:
		await g.wait(0.75 - i * 0.1)
		g.sfx("ice", 1.5 + i * 0.12)
		e.rotation = Vector3(randf_range(-0.12, 0.12), 0, randf_range(-0.16, 0.16))
		inside.light_energy += 0.9
		Kit.burst(w, e.global_position + Vector3(0, 0.2, 0), Color("d9b48a"), 8, 1.6, 0.02)
	await g.wait(0.5)
	g.sfx("ice", 1.15)
	Kit.burst(w, e.global_position, Color("d9b48a"), 40, 3.2, 0.035)
	e.queue_free()
	var shell := Land.surf("rock", Color("d9b48a"), 2.0, true, 0.0, 0.5, 0.5)
	for i in 9:
		var a := i * 0.7
		Kit.part(w, Kit.tris([Vector3(-0.04, 0, 0), Vector3(0.04, 0, 0.01), Vector3(0.01, 0.035, 0.065)]), shell, spot + Vector3(cos(a) * randf_range(0.2, 0.42), 0.02, sin(a) * randf_range(0.2, 0.42)), Vector3(randf_range(-20, 20), i * 50, 0))
	baby("ground")
	d.size = 0.15
	# Алдымен Еренге емес, отқа қарайды
	g.put(d, spot, Den.FIRE)
	d.look = w.pit
	g.mark("born")
	g.shot(spot + Vector3(0.75, 0.5, -1.25), spot + Vector3(-0.15, 0.28, 0), 40)
	g.sfx("chirp", 1.35)
	await g.wait(3.0)
	d.look = h
	await g.wait(0.9)
	await g.say(Story1.T.hatch)
	g.cut = true
	g.control = false
	var i: int = await g.ask(Story1.NAMES.map(func(n): return n[0]))
	g.save.name = Story1.NAMES[i][0]
	g.store()
	await g.say([["{ат}", Story1.NAMES[i][1]]])
	g.control = false
	# Ұлан екінші жұмыртқаны Еренге қарай жылжытады
	var u: Ulan = cast["Ұлан"]
	u.want_awake = 1.0
	u.want_lift = 1.0
	var eg := u.eggs.global_position
	g.shot(eg + Vector3(1.9, 1.1, 3.4), eg + Vector3(-0.5, 0.7, 0), 44)
	g.sfx("purr", 0.6)
	await g.wait(3.0)
	await g.ui.fade(1.0, 1.0)

# ---------------------------------------------------------------- 4. Виверн шатқалы
func _posts() -> void:
	for v in viverns:
		if is_instance_valid(v):
			v.queue_free()
	viverns.clear()
	for p: Vector3 in g.world.posts:
		var v := Vivern.new(g, p, 0.0)
		g.add_child(v)
		g.put(v, p, Vector3(p.x * 0.5 + 6.0, 0, p.z + 8.0))
		viverns.append(v)
	g.foes = viverns.duplicate()

func do_gorge() -> void:
	await g.enter("jaylau")
	var h: Hero = g.hero
	hearts = true
	baby("shoulder")
	g.music.stop()
	_posts()
	var start: Vector3 = Jaylau.GORGE[0] + Vector3(1, 0, 7)
	g.put(h, start, Jaylau.GORGE[1])
	g.cut = true
	var first: Vector3 = viverns[0].global_position
	var eye: Vector3 = g.world.on(Jaylau.trail_at(-107.0))
	g.shot(eye + Vector3(0, 1.5, 0), first + Vector3(0, 0.6, 0), 34)
	g.ui.fade(0.0, 1.2)
	await g.wait(2.9)
	g.release()
	g.ui.toast("Виверндер нашар көреді, бірақ бәрін естиді. Жүгірме, қиыршық тасты баспа", 6.0)
	fuss = 0.25
	var half := false
	while h.global_position.z > -212.0:
		var dt: float = g.get_process_delta_time()
		way = _gorge_way()
		if h.global_position.z < -152.0 and not half:
			half = true
		# Балапан үндемей отыра алмайды
		var pet: bool = g.control and (g.bot.pet if g.bot else Input.is_physical_key_pressed(KEY_F))
		h.hush = lerpf(h.hush, 1.0 if pet else 0.0, 1.0 - exp(-8.0 * dt))
		h.slow = pet
		fuss = clampf(fuss + dt * (-0.55 if pet else 1.0 / 19.0), 0.0, 1.0)
		if pet and fmod(g.time, 1.6) < dt:
			g.sfx("purr", 1.5)
		if fuss > 0.7 and not told.has("pet"):
			told.pet = true
			g.ui.toast("%s шыдамай тұр. F пернесін ұстап, сипап тыныштандыр" % named(), 5.0)
		if fuss >= 1.0:
			fuss = 0.35
			g.sfx("chirp", 1.5)
			noise(h.global_position, 22.0)
		if viverns.any(func(v): return v.state == "fly") and not told.has("stone"):
			told.stone = true
			g.ui.toast("Тышқанның оң жағы: тас лақтыр, виверн соның дыбысына ұшады", 5.0)
		if fuss > 0.7:
			g.ui.meter("F: %s тыныштандыру" % (named() + "ты" if named() == "Шоқ" else (named() + "ні" if named() == "Көмбе" else named() + "ды")), fuss, Vector2(-1, -1), true)
		else:
			g.ui.meter("Дыбыс", loud, Vector2(-1, -1), loud > 0.4)
		if h.hp <= 0:
			g.control = false
			g.mark("lost")
			await g.ui.fade(1.0, 0.8)
			h.hp = h.max_hp
			_posts()
			fuss = 0.2
			var back: Vector3 = Jaylau.GORGE[2] if half else start
			g.put(h, back, Jaylau.GORGE[3] if half else Jaylau.GORGE[1])
			g.release()
			g.ui.fade(0.0, 0.8)
		await g.frame
	g.ui.meter("")
	h.hush = 0.0
	h.slow = false
	g.control = false
	await g.ui.fade(1.0, 0.8)

## Ботқа: шатқалдың ортасымен, қиыршық тасты айналып өту.
func _gorge_way() -> Vector3:
	var p := Kit.flat(g.hero.global_position)
	for i in range(1, Jaylau.GORGE.size()):
		var a: Vector3 = Jaylau.GORGE[i - 1]
		var b: Vector3 = Jaylau.GORGE[i]
		if p.z > b.z + 0.5:
			var u := clampf((a.z - p.z + 5.0) / (a.z - b.z), 0.0, 1.0)
			var q := a.lerp(b, u)
			for s: Vector3 in Jaylau.SCREE:
				if absf(q.z - s.z) < 5.0:
					var side := (b - a).normalized().cross(Vector3.UP)
					var k := side.dot(q - s)
					q += side * ((3.1 if k >= 0 else -3.1) - k)
			return q
	return Jaylau.GORGE[-1] + Vector3(0, 0, -6)

# ---------------------------------------------------------------- 5. Пырақ
func do_pyraq() -> void:
	await g.enter("jaylau")
	var h: Hero = g.hero
	var w: Jaylau = g.world
	baby("shoulder")
	g.tune("dawn")
	g.put(h, Vector3(11, 0, -224), Jaylau.MEADOW)
	var p: Pyraq = add(Pyraq.new(g), "Пырақ", Jaylau.MEADOW + Vector3(2, 0, -8), Vector3(30, 0, -262))
	g.cut = true
	g.shot(p.global_position + Vector3(6.5, 1.5, 6.0), p.global_position + Vector3(0, 1.3, 0), 44)
	g.ui.fade(0.0, 1.4)
	await g.wait(3.4)
	g.release()
	var trust := 0.0
	var fled := 0
	var quiet := false
	p.speed = 1.1
	while true:
		var dt: float = g.get_process_delta_time()
		var to := Kit.flat(h.global_position - p.global_position)
		var d := to.length()
		var sp := Kit.flat(h.vel).length()
		way = p.global_position + to.normalized() * 21.0
		if h.down:
			trust += dt
			p.look = h
			p.nod = lerpf(p.nod, 0.35 if d > 4.0 else 1.0, dt)
			# Аз-аздан жақындайды: жүреді, тоқтайды, қарайды
			var stay := fmod(trust, 5.2) > 3.4
			p.goal = p.global_position if stay else h.global_position + to.normalized() * -1.9
			if d < 9.0 and not quiet:
				quiet = true
				await _hold_tongue(p)
			if d < 2.7:
				break
		else:
			trust = 0.0
			p.nod = lerpf(p.nod, 0.0, dt)
			p.look = h if d < 24.0 else null
			if (d < 26.0 and sp > 3.4) or (d < 15.0 and sp > 0.4) or d < 8.0:
				fled += 1
				await _flee(p, fled)
				if fled == 1:
					g.ui.toast("Қуған сайын алыстайды", 3.5)
			else:
				p.goal = null
		var can: bool = d < 34.0 and w.field != null
		if g.used and can:
			h.down = not h.down
			if h.down:
				g.mark("lie")
		g.ui.hint(("E  Тұру" if h.down else "E  Шөпке жату") if can else "")
		await g.frame
	g.ui.hint("")
	await _mount(p)

## Балапан дыбыс шығарғысы келеді де, өзі тоқтайды.
func _hold_tongue(p: Pyraq) -> void:
	var d: Dragon = g.dragon
	p.goal = null
	g.control = false
	g.cut = true
	d.look = p
	var f := d.face_at()
	var side := Kit.flat(p.global_position - f).normalized()
	g.cine = {pos = g.world.camera(f + side.rotated(Vector3.UP, 0.7) * 1.15 + Vector3(0, 0.15, 0)), look = f, fov = 34.0, rate = 5.0}
	g.mark("tongue")
	await g.wait(1.3)
	d.yawn = 1.0
	await g.wait(0.9)
	d.yawn = 0.0
	g.sfx("purr", 1.9)
	await g.wait(1.5)
	g.cut = false
	g.cine = null
	g.control = true

func _flee(p: Pyraq, n: int) -> void:
	p.goal = null
	p.look = null
	g.sfx("neigh")
	var from := p.global_position
	var a := n * 2.2 + 0.7
	var to: Vector3 = g.world.on(Jaylau.MEADOW + Vector3(cos(a) * 21.0, 0, sin(a) * 15.0 - 5.0))
	if Kit.flat(to - g.hero.global_position).length() < 27.0:
		to = g.world.on(Jaylau.MEADOW - Kit.flat(g.hero.global_position - Jaylau.MEADOW).normalized() * 23.0)
	p.fly = true
	var t := 0.0
	var long := maxf(from.distance_to(to) / 9.0, 2.6)
	g.sfx("beat", 0.7)
	g.hero.down = false
	while t < 1.0:
		var dt: float = g.get_process_delta_time()
		if fmod(t * long, 0.62) < dt:
			g.sfx("beat", 0.75)
		t += dt / long
		p.spread = clampf(minf(t * 7.0, (1.0 - t) * 7.0), 0.0, 1.0)
		p.flap = 1.7
		var q := from.lerp(to, smoothstep(0.0, 1.0, t))
		q.y = lerpf(from.y, to.y, t) + sin(t * PI) * 7.5
		p.global_position = q
		Kit.face(p, to - from, dt, 5)
		way = null
		await g.frame
	p.fly = false
	p.spread = 0.0

func _mount(p: Pyraq) -> void:
	var h: Hero = g.hero
	g.control = false
	g.cut = true
	p.goal = null
	var mid := (h.global_position + p.global_position) / 2.0
	var side := Kit.flat(p.global_position - h.global_position).normalized().rotated(Vector3.UP, PI / 2)
	h.down = false
	g.dragon.look = p
	g.shot(mid + side * 3.6 + Vector3(0, 1.1, 0), mid + Vector3(0, 1.0, 0), 44)
	g.mark("trust")
	await g.wait(1.4)
	h.rotation.y = atan2(p.global_position.x - h.global_position.x, p.global_position.z - h.global_position.z)
	h.touch = p.face_at() + Vector3(0, 0.02, 0)
	await g.wait(1.0)
	h.touch = p.face_at()
	g.sfx("neigh", 0.62)
	await g.wait(2.0)
	h.touch = null
	await g.ui.fade(1.0, 0.8)
	# Ұшу: жүгіріп барып көтеріледі
	var a: Vector3 = g.world.on(Vector3(14, 0, -252))
	p.global_position = a
	var dir := Vector3(-0.35, 0, -1).normalized()
	p.rotation.y = atan2(dir.x, dir.z)
	h.mount = p.seat
	p.look = null
	p.nod = 0.0
	p.spread = 1.0
	p.speed = 11.0
	p.goal = a + dir * 60.0
	g.cine = {pos = g.world.camera(a + dir * 13.0 + Vector3(4.6, 1.0, 0)), look = a + Vector3(0, 1.8, 0), fov = 50.0, rate = 9.0}
	g.ui.fade(0.0, 0.5)
	g.mark("takeoff")
	var t := 0.0
	while t < 4.6:
		var dt: float = g.get_process_delta_time()
		t += dt
		if t > 1.5:
			if not p.fly:
				p.fly = true
				p.goal = null
				g.sfx("neigh", 0.9)
			p.flap = 1.5
			p.global_position += (dir * 13.0 + Vector3(0, 6.4, 0) * smoothstep(1.5, 2.6, t)) * dt
			if fmod(t, 0.7) < dt:
				g.sfx("beat", 0.7)
		var c: Vector3 = g.cine.pos
		g.cine = {pos = c, look = p.global_position + Vector3(0, 1.6, 0), fov = 50.0, rate = 9.0}
		await g.frame
	await g.ui.fade(1.0, 0.8)

# ---------------------------------------------------------------- 6. Дауыл
func do_storm() -> void:
	await g.enter("storm")
	var w: Storm = g.world
	var h: Hero = g.hero
	var p: Pyraq = add(Pyraq.new(g), "Пырақ", Vector3.ZERO)
	p.fly = true
	p.spread = 1.0
	h.mount = p.seat
	baby("shoulder")
	g.wind.stream = g.sounds.rain
	g.wind.volume_db = -13.0
	g.wind.play()
	g.music.stop()
	g.mouse(true)
	g.control = false
	g.cut = false
	g.cine = null
	g.ui.fade(0.0, 1.2)
	g.ui.toast("W, S: жоғары, төмен. A, D: солға, оңға. Жарық жел ағынымен ұш", 6.0)
	const GATES := [0.0, 600.0, 1240.0, 1570.0]
	var s := 0.0
	var off := Vector2(0, 0)
	var v := Vector2.ZERO
	var power := 1.0
	var next := 0.0
	var warn := []
	var voices := false
	var flap_t := 0.0
	while s < Storm.LENGTH - 20.0:
		var dt: float = g.get_process_delta_time()
		var still := smoothstep(Storm.EYE.x - 30.0, Storm.EYE.x + 40.0, s) * (1.0 - smoothstep(Storm.EYE.y - 40.0, Storm.EYE.y + 30.0, s))
		w.calm = still
		g.wind.volume_db = lerpf(-13.0, -45.0, still)
		var c := Storm.drift(s)
		var gap := off.distance_to(c)
		var flow := gap < 4.6
		if still < 0.3:
			power = clampf(power + dt * (0.13 if flow else -0.105), 0.0, 1.0)
		var speed := lerpf(33.0 if flow else 25.0, 15.0, still)
		s += speed * dt
		g.yaw = 0.0
		var k: Vector3 = g.wish()
		v = v.lerp(Vector2(k.x, -k.z) * 11.5, 1.0 - exp(-3.2 * dt))
		off += v * dt
		off += Vector2(sin(g.time * 1.9) + sin(g.time * 3.7), sin(g.time * 2.3)) * dt * 0.8 * (1.0 - still)
		off = off.limit_length(16.0)
		var f := w.frame(s)
		var pos := f.origin + f.basis.x * off.x + f.basis.y * off.y
		var fwd := -f.basis.z
		var dir := (fwd * 26.0 + f.basis.x * v.x + f.basis.y * v.y).normalized()
		p.global_position = pos + Vector3(0, sin(g.time * 2.6) * 0.12 - 1.6, 0)
		p.global_basis = p.global_basis.orthonormalized().slerp(Basis.looking_at(-dir, (Vector3.UP + f.basis.x * v.x * 0.045).normalized()), 1.0 - exp(-6.0 * dt))
		p.flap = lerpf(p.flap, 0.55 if still > 0.5 else (0.8 if flow else 1.5), dt * 3.0)
		flap_t += dt * p.flap
		if flap_t > 1.2:
			flap_t = 0.0
			g.sfx("beat", 0.62 + randf() * 0.1)
		g.chase = {pos = pos - fwd * 8.6 + f.basis.y * 2.3 - f.basis.x * v.x * 0.09, look = pos + fwd * 14.0 + f.basis.y * 0.6, fov = lerpf(74.0 if flow else 66.0, 58.0, still)}
		flight = {off = off, to = c, s = s, power = power, warn = warn}
		if still < 0.3:
			g.ui.meter("Пырақтың күші", power, Vector2(-1, -1), power < 0.35)
		else:
			g.ui.meter("")
		# Найзағай: жарқыраған бағаннан тайқу керек
		if s > 640.0 and s < 1180.0 and g.time > next:
			next = g.time + 1.9
			var at_s := s + 33.0 * 1.45
			var o := Storm.drift(at_s) if randf() < 0.65 else off + v * 0.5
			var q := w.frame(at_s)
			var hit := q.origin + q.basis.x * o.x + q.basis.y * o.y
			var gm := StandardMaterial3D.new()
			gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			gm.albedo_color = Color(0.5, 0.64, 1.0, 0.0)
			var n := Kit.part(w, Kit.cone(1.5, 1.5, 150, 12), gm, hit)
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.create_tween().tween_property(gm, "albedo_color:a", 0.34, 1.0)
			warn.append({s = at_s, o = o, p = hit, n = n, t = g.time + 1.25})
		for b in warn.duplicate():
			if g.time > b.t:
				warn.erase(b)
				b.n.queue_free()
				w.strike(b.p)
				g.sfx("thunder", 1.0 + randf() * 0.25)
				if absf(b.s - s) < 16.0 and off.distance_to(b.o) < 3.9:
					power = maxf(power - 0.32, 0.0)
					v += (off - b.o).normalized() * 14.0
					g.shake = 1.0
					g.ui.hurt(1)
					g.mark("struck")
				else:
					g.shake = maxf(g.shake, 0.35)
		if randf() < dt * 0.22 and still < 0.1 and warn.is_empty():
			var q := w.frame(s + randf_range(90, 190))
			w.strike(q.origin + q.basis.x * randf_range(-85, 85) + Vector3(0, randf_range(-5, 20), 0))
			g.sfx("thunder", 0.8)
		if still > 0.9 and not voices:
			voices = true
			g.mark("eye")
			_voices()
		if power <= 0.0:
			g.mark("lost")
			await g.ui.fade(1.0, 0.7)
			for b in warn:
				b.n.queue_free()
			warn.clear()
			for q in GATES:
				if q <= s:
					next = q
			s = next
			next = g.time + 3.0
			off = Storm.drift(s)
			v = Vector2.ZERO
			power = 1.0
			g.ui.fade(0.0, 0.8)
			g.ui.toast("Жарық ағыннан шықсаң, пырақ әлсірейді", 4.0)
		await g.frame
	g.chase = null
	flight = {}
	g.ui.meter("")
	g.cut = true
	g.cine = {pos = g.cam.global_position, look = p.global_position, fov = 58.0}
	await g.ui.fade(1.0, 1.0)
	g.wind.stream = g.sounds.wind
	g.wind.volume_db = -14.0
	g.wind.play()

func _voices() -> void:
	await g.wait(2.0)
	g.sfx("whisper")
	g.ui.toast("Екі адамның даусы естіледі. Сөзін айыра алмайсың", 5.5)
	await g.wait(8.5)
	if scene == "storm":
		g.sfx("whisper", 0.9)

# ---------------------------------------------------------------- 7. Жаға
func _attackers() -> void:
	for v in viverns:
		if is_instance_valid(v):
			v.queue_free()
	viverns.clear()
	for i in 3:
		var a := i * 2.1 + 0.4
		var v := Vivern.new(g, Coast.FIGHT, 3.6, false, 0.58)
		v.state = "circle"
		v.turn = a
		g.add_child(v)
		g.put(v, Coast.FIGHT + Vector3(cos(a), 0, sin(a)) * 8.0)
		viverns.append(v)
	g.foes = viverns.duplicate()

func do_shore() -> void:
	await g.enter("coast")
	var w: Coast = g.world
	var h: Hero = g.hero
	w.evening(0.0)
	w.fire.hide()
	hearts = true
	baby("shoulder")
	var p: Pyraq = add(Pyraq.new(g), "Пырақ", Coast.LAND_AT + Vector3(-5, 0, -3), Coast.LAND_AT + Vector3(-9, 0, -20))
	p.look = h
	var q: Qyrau = add(Qyrau.new(g), "Гүлімай", Coast.FIGHT, Coast.FIGHT + Vector3(-4, 0, 2))
	g.put(h, Coast.LAND_AT, Coast.FIGHT)
	_attackers()
	q.guard = true
	g.cut = true
	g.fighting = false
	var c := w.on(Coast.FIGHT)
	g.shot(c + Vector3(-7.0, 1.5, -3.2), c + Vector3(1.0, 1.7, 0.6), 50)
	g.ui.fade(0.0, 1.2)
	g.tune("battle")
	await g.wait(3.2)
	q.guard = false
	q.look = h             # Еренге айқайлайды
	q.rotation.y = atan2(h.global_position.x - q.global_position.x, h.global_position.z - q.global_position.z)
	g.mark("qyrau")
	await g.say(Story1.T.shore)
	# Біреуі шынымен сол жақтан шүйіледі
	var first: Vivern = viverns[0]
	for v: Vivern in viverns:
		v.prey = q          # қалған екеуін Гүлімай ұстап тұр
	first.prey = h
	g.put(first, h.global_position + g.cam.global_basis.x * -8.0 + Vector3(0, 0, 0), h.global_position)
	first.high = 3.4
	first._go("dive_w")
	first.t = -0.5
	var won := false
	while not won:
		g.ui.toast("Тышқанның сол жағын ұстап садақ тарт. Бос орын: жалтару", 5.0)
		q.fight = true
		won = await g.battle(func(): return g.living().is_empty())
		if not won:
			h.hp = h.max_hp
			_attackers()
			g.put(h, Coast.LAND_AT, Coast.FIGHT)
			g.put(q, Coast.FIGHT, Coast.LAND_AT)
			g.release()
			g.ui.fade(0.0, 0.8)
	q.fight = false
	q.foe = null
	g.tune("dawn")
	await g.wait(1.6)
	await _meet(q)
	await _camp(w, q, p)

func _meet(q: Qyrau) -> void:
	var h: Hero = g.hero
	g.control = false
	g.cut = true
	await g.ui.fade(1.0, 0.5)
	for v in viverns:
		if is_instance_valid(v):
			v.queue_free()
	viverns.clear()
	g.foes.clear()
	h.hp = h.max_hp
	hearts = false
	g.put(h, Coast.FIGHT + Vector3(-1.6, 0, -1.2), Coast.FIGHT + Vector3(0.6, 0, -0.6))
	g.put(q, Coast.FIGHT + Vector3(0.7, 0, -0.6), h.global_position)
	q.look = h
	h.vel = Vector3.ZERO
	g.shot(Coast.FIGHT + Vector3(-1.2, 4.9, 4.4), Coast.FIGHT + Vector3(-0.4, 4.6, -0.9), 46)
	g.ui.fade(0.0, 0.6)
	# Оны бірінші болып балапан ұнатады
	g.dragon.perch = null
	g.dragon.size = 0.2
	g.put(g.dragon, h.global_position + Vector3(0.3, 0, 0.6))
	g.dragon.spot = q.global_position + Vector3(-0.35, 0, 0.75)
	g.dragon.look = q
	g.mark("meet")
	await g.wait(1.6)
	var f: Vector3 = g.dragon.global_position
	g.shot(f + Vector3(-1.5, 0.75, 1.6), f + Vector3(0.1, 0.6, -0.1), 40)
	g.sfx("chirp", 1.3)
	await g.wait(2.2)
	g.dragon.look = h
	await g.say(Story1.T.after)
	g.control = false
	g.cut = true
	# Бұл сөзді ол кеше ғана естіген: бірінші рет бұрылып қарайды
	h.rotation.y += 2.2
	var hf: Vector3 = g.focus(h)
	g.shot(hf + (Vector3(q.global_position - h.global_position).normalized().rotated(Vector3.UP, 0.42)) * 1.5, hf, 36)
	await g.wait(1.0)
	var tw := create_tween()
	tw.tween_property(h, "rotation:y", h.rotation.y - 2.2, 1.3).set_trans(Tween.TRANS_SINE)
	await g.wait(2.6)
	await g.ui.fade(1.0, 1.0)

func _camp(w: Coast, q: Qyrau, p: Pyraq) -> void:
	var h: Hero = g.hero
	w.evening(1.0)
	w.fire.show()
	var c := w.on(Coast.CAMP)
	h.seat_at(c + Vector3(-1.75, 0.38, 0.3), c)
	q.sit(c + Vector3(1.75, 0.38, 0.3), c)
	g.dragon.perch = null
	g.dragon.spot = null
	g.dragon.size = 0.2
	g.put(g.dragon, c + Vector3(0.35, 0, 1.45), c)
	g.dragon.look = w.fire
	p.goal = null
	p.look = null
	g.put(p, c + Vector3(-5.5, 0, -5), c + Vector3(-15, 0, -9))
	g.cut = true
	g.control = false
	g.shot(c + Vector3(0.3, 1.35, 5.6), c + Vector3(0, 1.0, 0), 46)
	g.ui.fade(0.0, 1.6)
	g.mark("camp")
	await g.wait(3.2)
	await g.say(Story1.T.fire)
	g.control = false
	g.cut = true
	g.shot(c + Vector3(1.6, 2.4, 9.5), c + Vector3(0, 1.9, 0), 50)
	await g.wait(3.4)

# ---------------------------------------------------------------- Сынақ алаңы: физикамен ұшатын айдаһар
var wyrm: Wyrm
var eye := Vector3.ZERO

func do_yard() -> void:
	await g.enter("yard")
	var w: Yard = g.world
	var h: Hero = g.hero
	wyrm = Wyrm.new(g)
	wyrm.position = w.on(Yard.START) + Vector3(0, Wyrm.STAND, 0)
	wyrm.rotation.y = PI
	w.add_child(wyrm)
	w.wyrm = wyrm
	h.mount = wyrm.seat
	g.dragon.hide()
	g.music.stop()
	g.cut = false
	g.cine = null
	g.control = false
	g.yaw = 0.0
	g.pitch = -0.12
	eye = wyrm.global_position
	g.mouse(true)
	g.ui.fade(0.0, 1.2)
	g.mark("yard")
	var told_i := 0
	var tips := [[0.5, "Бос орын: секіріп ұшып көтеріл. Тышқан: қайда қарасаң, сонда ұшады"], [9.0, "W: қанат қағып жылдамда. S: тежеу, қону. Shift: қанат жиып шүйілу"], [18.0, "Тышқанның сол жағы: от. Мұнараны жылдам жарып өтіп көр"]]
	var t := 0.0
	while true:
		var dt: float = g.get_process_delta_time()
		t += dt
		if told_i < tips.size() and t > tips[told_i][0]:
			g.ui.toast(tips[told_i][1], 6.5)
			told_i += 1
		wyrm.look = -Basis.from_euler(Vector3(g.pitch, g.yaw, 0)).z
		if g.bot:
			g.bot.ride(wyrm, w, dt)
		else:
			wyrm.thrust = float(Input.is_physical_key_pressed(KEY_W))
			wyrm.brake = move_toward(wyrm.brake, float(Input.is_physical_key_pressed(KEY_S)), dt * 4.0)
			wyrm.tuck = float(Input.is_physical_key_pressed(KEY_SHIFT))
			wyrm.climb = float(Input.is_physical_key_pressed(KEY_SPACE))
			wyrm.fire = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		if wyrm.fire and fmod(g.time, 0.9) < dt:
			g.sfx("fire", 0.65)
		var p := wyrm.vis.origin
		var v := wyrm.linear_velocity
		var sp := v.length()
		eye = eye.lerp(p + v * 0.06, 1.0 - exp(-7.5 * dt))
		if eye.distance_to(p) > 12.0:
			eye = p
		var far := lerpf(11.5, 15.0, clampf(sp / 35.0, 0, 1))
		var at := eye - wyrm.look * far + Vector3(0, 2.3, 0)
		if g.bot and g.bot.view != Vector3.ZERO:      # тексеру: айдаһарға бүйірден қарау
			g.chase = {pos = w.camera(p + wyrm.vis.basis * g.bot.view), look = p + wyrm.vis.basis.z * 0.6, fov = 52.0, rate = 60.0, snap = true}
			await g.frame
			continue
		g.chase = {pos = w.camera(at), look = w.camera(at) + wyrm.look * 20.0, fov = lerpf(64.0, 86.0, smoothstep(8.0, 42.0, sp)), rate = 30.0, snap = true}
		g.wind.volume_db = lerpf(-26.0, -4.0, clampf(sp / 40.0, 0, 1))
		# Алаңнан шығып кетсе, көрінбейтін жел қайтарады
		var out := Vector2(p.x, p.z).length() - 170.0
		if out > 0:
			wyrm.apply_central_force(-Kit.flat(p).normalized() * Wyrm.MASS * minf(out, 25.0) * 1.2)
		await g.frame
