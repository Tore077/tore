class_name Life extends Node3D
## Халықтардың өмірі. Әр адамның күн тәртібі, үйі, ісі және кімнен қорқатыны бар.

class Soul extends Node3D:
	var g
	var life
	var rig: Rig
	var folk := ""       # адам, элф, гном
	var called := ""     # аты, сөйлесуге болады
	var lines := ""
	var home := Vector3.ZERO
	var plan := []       # [сағат, орын, іс] кесте
	var brave := false
	var hp := 6
	var vel := Vector3.ZERO
	var safe := 0.0
	var act := "Idle_Neutral"
	var goal := Vector3.ZERO
	var coat := []
	var busy := 0.0
	var tool_hand: Node3D
	var speed := 1.5
	var idle := "Idle_Neutral"
	var stuck := 0.0
	var turn := 0.0
	var fear := 0.0

	func task(h: float) -> Array:
		var now: Array = plan[-1]
		for p in plan:
			if h >= p[0]:
				now = p
		return now

	func hurt(from: Vector3) -> void:
		if safe > 0:
			return
		hp -= 1
		safe = 0.9
		vel = Kit.flat(global_position - from).normalized() * 5.0
		g.sfx("hurt", 1.2)
		if hp <= 0:
			hp = 0
			fear = 20.0

	func _process(dt: float) -> void:
		if not g.world or g.world.kind != "valley":
			return
		var far := global_position.distance_to(g.cam.global_position)
		rig.anim.active = far < 70.0
		safe = maxf(safe - dt, 0)
		fear = maxf(fear - dt, 0)
		if fear <= 0 and hp <= 0:
			hp = 6
		var t := task(g.clock)
		var spot: Vector3 = t[1]
		var pace := speed
		act = t[2]
		var danger: Goblin = life.nearest_goblin(global_position, 15.0 if not brave else 20.0)
		if danger and hp > 0:
			if brave:
				var gap := global_position.distance_to(danger.global_position)
				var reach := 13.0 if folk == "элф" else 1.6
				busy -= dt
				if gap < reach:
					spot = global_position
					Kit.face(self, danger.global_position - global_position, dt, 10)
					if busy <= 0:
						busy = 1.4
						rig.play("Sword_Slash" if folk != "элф" else "Gun_Shoot", 1.2, 0.08, true)
						if folk == "элф":
							life.bolt(global_position + Vector3(0, 1.4, 0), danger)
						else:
							danger.damage(5.0)
						if danger.alive() and not is_instance_valid(danger.prey):
							danger.prey = self
					act = "fight"
				else:
					spot = danger.global_position
					pace = 5.0
			else:
				spot = home
				pace = 5.2
				fear = maxf(fear, 4.0)
		elif hp <= 0 or fear > 0:
			spot = home
			pace = 4.6
		var d := Kit.flat(spot - global_position)
		var inside := (act == "home" or fear > 0) and Kit.flat(home - global_position).length() < 1.6
		visible = not inside
		if g.speaking == self or life.partner == self:
			d = Vector3.ZERO
			Kit.face(self, g.hero.global_position - global_position, dt, 6)
		var want := Vector3.ZERO
		if d.length() > 1.2:
			want = d.normalized().rotated(Vector3.UP, turn) * pace
		vel = vel.lerp(want, 1.0 - exp(-7.0 * dt))
		var before := global_position
		for part: Vector3 in [Vector3(vel.x * dt, 0, 0), Vector3(0, 0, vel.z * dt)]:
			var p := global_position + part
			if g.world.clear_at(p) or not g.world.clear_at(global_position) or Kit.flat(p - home).length() < 3.6:
				global_position = p
		# Кедергіге тірелсе, айналып өтеді
		if want.length() > 0.5 and Kit.flat(global_position - before).length() < want.length() * dt * 0.35:
			stuck += dt
			if stuck > 0.25:
				turn = (1.0 if randf() < 0.5 else -1.0) * randf_range(0.8, 1.6)
				stuck = -0.9
		elif stuck < 0:
			stuck = minf(stuck + dt, 0)
			if stuck == 0:
				turn = 0
		global_position.y = g.world.height(global_position)
		var sp := Kit.flat(vel).length()
		if sp > 3.2:
			rig.play("Run", sp / 5.4, 0.2)
		elif sp > 0.35:
			rig.play("Walk", sp / (1.7 * scale.x), 0.2)
		elif act != "fight":
			_work(dt, t)
		if sp > 0.35:
			Kit.face(self, vel, dt, 8)
		if tool_hand:
			tool_hand.visible = act in ["chop", "forge"] and sp < 0.4 or brave
		if far < 40.0:
			Garb.sway(coat, sp, g.time, 1.0 - exp(-10.0 * dt))

	func _work(dt: float, t: Array) -> void:
		if t.size() > 3 and g.speaking != self and life.partner != self:
			Kit.face(self, t[3] - global_position, dt, 5)
		busy -= dt
		match act:
			"chop", "forge":
				if busy <= 0:
					busy = 1.3
					rig.play("Sword_Slash", 1.0, 0.12, true)
					if act == "forge" and global_position.distance_to(g.hero.global_position) < 26:
						g.sfx("metal", 1.7 + randf() * 0.2)
						Kit.burst(g.world, global_position + global_basis.z * 0.7 + Vector3(0, 0.7, 0), Color("ffb050"), 14, 3.0, 0.025)
			"cook", "tend":
				rig.play("Interact", 0.6, 0.3)
			"talk":
				if busy <= 0:
					busy = randf_range(2.5, 6.0)
					rig.play(["Idle_Neutral", "Wave", "Interact"].pick_random(), 0.8, 0.35, true)
			"play":
				if busy <= 0:
					busy = randf_range(1.2, 2.5)
					rig.play(["Wave", "Punch_Left", "Kick_Right"].pick_random(), 1.0, 0.2, true)
			"guard":
				rig.play("Idle_Sword", 1.0, 0.3)
			_:
				rig.play("Idle_Neutral", 1.0, 0.3)

class Beast extends Node3D:
	## Ауылдың иті, қой, түлкі, маралдар: үйірі, қорқатыны бар қарапайым жануар.
	var g
	var life
	var rig: Rig
	var home := Vector3.ZERO
	var goal := Vector3.ZERO
	var range := 6.0
	var shy := 0.0
	var wait := 0.0
	var run := 0.0
	var master: Node3D
	var legs := []
	func _process(dt: float) -> void:
		if not g.world or g.world.kind != "valley":
			return
		run = maxf(run - dt, 0)
		wait -= dt
		var from: Vector3 = Kit.flat(global_position - g.hero.global_position)
		if shy > 0 and from.length() < shy and run <= 0:
			run = 3.0
			goal = global_position + from.normalized().rotated(Vector3.UP, randf_range(-0.6, 0.6)) * 26.0
			if g.world._edge(goal.x, goal.z) > 0.9:
				goal = home
		elif wait <= 0:
			wait = randf_range(3.0, 9.0)
			var c: Vector3 = master.global_position if master else home
			goal = c + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * range
		var d := Kit.flat(goal - global_position)
		var v := 0.0
		if d.length() > 0.6:
			v = 7.5 if run > 0 else (2.8 if master and d.length() > 5 else 1.1)
			var p := global_position + d.normalized() * v * dt
			if g.world.clear_at(p) or run > 0:
				global_position = p
			else:
				goal = global_position
			Kit.face(self, d, dt, 6)
		global_position.y = g.world.height(global_position)
		if rig:
			rig.anim.active = global_position.distance_to(g.cam.global_position) < 70.0
			rig.play("Gallop" if v > 2.0 else ("Walk" if v > 0 else "Eating"), 1.0, 0.3)
		for i in legs.size():
			legs[i].rotation.x = sin(g.time * 9.0 + (PI if i in [0, 3] else 0.0)) * (0.5 if v > 0 else 0.0)

var g
var souls := []
var raid := []
var raid_day := -1
var day := 0
var bolts := []
var drakes := []
var partner: Node3D
const A := Valley.AUYL
const E := Valley.GROVE
const S := Valley.SMITH

func _init(game, world: Valley) -> void:
	g = game
	var fire := A + Vector3(0, 0, 0)
	var yurts := [0.7, 2.2, 3.7, 5.3].map(func(a): return A + Vector3(cos(a) * 11.0, 0, sin(a) * 11.0))
	var pen := A + Vector3(-9, 0, 15)
	var red := Color("602620"); var blue := Color("2b4c74"); var gold := Color("6b4d22"); var green := Color("35573f")
	_man("Бәйтөре", "elder", 0.98, green, yurts[0], [[0, yurts[0], "home"], [6.5, fire + Vector3(2.2, 0, 1.5), "talk", fire], [12, A + Vector3(6.5, 0, -3.4), "talk", A + Vector3(5, 0, -2)], [17, fire + Vector3(2.2, 0, 1.5), "talk", fire], [23, yurts[0], "home"]], true)
	_man("Дәурен", "herder", 1.0, blue, yurts[1], [[0, yurts[1], "home"], [6, pen + Vector3(4.2, 0, 3.0), "tend", pen], [8, A + Vector3(-24, 0, 24), "tend"], [16.5, pen + Vector3(4.2, 0, 3.0), "tend", pen], [18.5, fire + Vector3(-2.0, 0, 2.0), "talk", fire], [22.5, yurts[1], "home"]])
	_man("", "", 1.02, gold, yurts[2], [[0, A + Vector3(-14, 0, -6), "guard"], [6, yurts[2], "home"], [13, A + Vector3(-7, 0, -8), "chop"], [18, fire + Vector3(-2.6, 0, -1.0), "talk", fire], [21, A + Vector3(-14, 0, -6), "guard"]], false, true)
	_man("Сапар", "trader", 1.0, red, yurts[3], [[0, yurts[3], "home"], [7, S + Vector3(-1.8, 0, 1.6), "talk", S], [13, Valley.CROSS + Vector3(-2, 0, 2), "talk"], [16, A + Vector3(3.6, 0, -2.6), "talk", A + Vector3(5, 0, -2)], [18.5, fire + Vector3(1.0, 0, -2.4), "talk", fire], [23, yurts[3], "home"]])
	_woman("Күнсұлу", "cook", 0.97, Color("f0ece2"), Color("7a2b3c"), yurts[1], [[0, yurts[1], "home"], [6, A + Vector3(3.8, 0, -1.4), "cook", A + Vector3(5, 0, -2)], [11, Valley.LAKE + Vector3(-22.5, 0, 4), "tend"], [14, A + Vector3(3.8, 0, -1.4), "cook", A + Vector3(5, 0, -2)], [19, fire + Vector3(-0.4, 0, 2.8), "talk", fire], [22, yurts[1], "home"]])
	_woman("", "", 0.95, Color("e9e2d2"), Color("2f5b66"), yurts[2], [[0, yurts[2], "home"], [7, A + Vector3(-3, 0, 6), "tend"], [12, A + Vector3(6.4, 0, -0.6), "cook", A + Vector3(5, 0, -2)], [18, fire + Vector3(-2.6, 0, 0.8), "talk", fire], [21.5, yurts[2], "home"]])
	for i in 2:
		var k := _man(["Ерке", ""][i], ["child", ""][i], [0.62, 0.55][i], [red, blue][i], yurts[1 + i], [[0, yurts[1 + i], "home"], [8, A + Vector3(-2 + i * 2, 0, 8), "play", A + Vector3(-1, 0, 8)], [13, A + Vector3(-5, 0, 10 + i), "play", pen], [18, fire + Vector3(1.8, 0, -1.6 - i), "talk", fire], [21, yurts[1 + i], "home"]])
		k.rig.pose.scales[k.rig.bone("Head")] = Vector3.ONE * 1.35
		k.speed = 2.2
	# Элфтер: күндіз тоғайда, түнде қақпада
	for i in 5:
		var gate: Vector3 = Valley.GATE + Vector3([-3.7, 3.7, 2.4][i % 3], 0, [4.0, 4.0, 10.0][i % 3])
		var a := TAU * i / 5.0
		var own: Vector3 = E + Vector3(cos(a) * 4.0, 0, sin(a) * 4.0)
		var plan := [[0, gate, "guard"], [6, own, "tend", E], [12, E + Vector3(cos(a + 1) * 6.5, 0, sin(a + 1) * 6.5), "tend"], [18, own, "guard", E], [20, gate, "guard"]] if i < 3 else [[0, own, "guard", E], [7, E + Vector3(cos(a) * 6.5, 0, sin(a) * 6.5), "tend"], [15, own, "talk", E]]
		if i == 1:
			plan = [[0, gate, "guard"]]
		_elf(["", "Сәулен", "", "Айқын", ""][i], ["", "elf_guard", "", "elf_keeper", ""][i], own, plan)
	# Гномдар: ұстахана
	var hut := S + Vector3(0, 0, -2.4)
	_gnome("Тоқпақ", "smith", Color("a8452c"), hut, [[0, hut, "home"], [6, S + Vector3(0, 0, 0.95), "forge", S], [13, S + Vector3(-2.5, 0, 2.6), "talk", S], [14.5, S + Vector3(0, 0, 0.95), "forge", S], [23, hut, "home"]])
	_gnome("", "", Color("3f6a48"), hut, [[0, hut, "home"], [7, S + Vector3(3.4, 0, 1.9), "tend", S + Vector3(3.6, 0, 0)], [13, S + Vector3(-1.2, 0, 3.0), "talk", S + Vector3(-2.5, 0, 2.6)], [15, S + Vector3(3.4, 0, 1.9), "tend", S + Vector3(3.6, 0, 0)], [22, hut, "home"]])
	# Жабайы айдаһарлар: үш ұя және далада қалықтаған жұп
	for k in ["ice", "stone", "wood", "sand", "sand", "wood", "ice"]:
		var second := drakes.any(func(d): return d.kind == k)
		var x := Drake.new(g, self, k, Valley.NESTS[k])
		x.position = Valley.NESTS[k] + (Vector3(18, 0, 6) if second else Vector3.ZERO)
		if second:
			# Екінші дарасы ұяға отырмайды, айналып ұшып жүреді
			x.state = "soar"
			x.high = 18.0
			x.span = 40.0 if k == "sand" else 24.0
			x.guest = true
		add_child(x)
		drakes.append(x)
	# Жануарлар
	var herder: Soul = souls[1]
	for i in 9:
		_sheep(pen, herder, i)
	_beast("husky", 0.4, A, 9.0, 0.0, {"Main": [Color("5a4a40")]})
	for i in 2:
		_beast("fox", 0.34, [Vector3(-20, 0, 30), Vector3(30, 0, 8)][i], 14.0, 11.0, {})
	for i in 7:
		_beast("stag" if i % 4 == 0 else "deer", 0.4, [Vector3(-24, 0, 66), Vector3(-26, 0, 62), Vector3(-21, 0, 60), Vector3(-30, 0, 66), Vector3(80, 0, -18), Vector3(76, 0, -22), Vector3(82, 0, -24)][i], 9.0, 14.0, {})

func _add(s: Soul, folk: String, called: String, lines: String, home: Vector3, plan: Array) -> Soul:
	s.g = g
	s.life = self
	s.folk = folk
	s.called = called
	s.lines = lines
	s.home = home
	s.plan = plan
	s.add_child(s.rig)
	s.position = s.task(g.clock)[1]
	add_child(s)
	souls.append(s)
	return s

func _man(called: String, lines: String, k: float, c: Color, home: Vector3, plan: Array, old := false, brave := false) -> Soul:
	var s := Soul.new()
	var hair := Color("d8d4cc") if old else Color("2b1d16")
	if old:
		s.rig = Rig.new("monarch", 1.0, {"Gold": [], "Metal": [c], "Metal_Dark": [c.darkened(0.3)], "Blue": [c], "DarkBlue": [c.darkened(0.2)], "Grey": [c.darkened(0.3)], "White": [Color("ece6da"), 0.05], "Skin": [Color("bd8762")]})
	else:
		s.rig = Rig.new("adventurer", 1.0, {"Adventurer_Body/Skin": [Color("5b4030")], "Green": [c], "LightGreen": [c.lightened(0.15)], "Skin": [Color("c48d68")], "Hair": [hair], "Eyebrows": [hair], "Brown": [Color("3a2f2c")], "Brown2": [Color("2c2422")], "Black": [Color("2b1d17")], "Grey": [Color("4a3324")]}, ["Backpack"])
	s.scale = Vector3.ONE * k
	var cloth := Kit.mat(c, 0.0, 0.25)
	Garb.hat(s.rig, cloth, Garb.fur(Color("8a7260") if not old else Color("cfc4b4")), k > 0.7)
	Garb.collar(s.rig, Garb.fur(Color("8a7260")))
	s.coat = Garb.coat(s.rig, cloth, Kit.mat(Color("94703a"), 0.02, 0.3), Kit.mat(Color("33241d"), 0.0, 0.3), 0.72 if old else 0.6)
	s.brave = brave
	if brave or plan.any(func(p): return p[2] == "chop"):
		s.tool_hand = _axe(s.rig, 1.0)
	return _add(s, "адам", called, lines, home, plan)

func _woman(called: String, lines: String, k: float, scarf: Color, dress: Color, home: Vector3, plan: Array) -> Soul:
	var s := Soul.new()
	s.rig = Rig.new("hooded_adventurer", 1.0, {"Medieval_Head/DarkBrown": [scarf, 0.03], "Medieval_Head/Black": [scarf.darkened(0.15)], "White": [Color("241913")], "Skin": [Color("cf9a76")], "LightBrown": [dress.lightened(0.08)], "DarkBrown": [Color("b98436"), 0.05], "Black": [dress], "Metal": [scarf], "Gold": [Color("d8a045"), 0.1, 0.8]}, ["Sword"])
	s.scale = Vector3.ONE * k
	s.coat = Garb.coat(s.rig, Kit.mat(dress, 0.0, 0.25), Kit.mat(Color("d8b070"), 0.05, 0.3), Kit.mat(Color("d8a045"), 0.05, 0.3), 0.95, 0.0)
	return _add(s, "адам", called, lines, home, plan)

func _elf(called: String, lines: String, home: Vector3, plan: Array) -> Soul:
	var s := Soul.new()
	var c := Color("5f8f8c")
	s.rig = Rig.new("hooded_adventurer", 1.06, {"Medieval_Head/DarkBrown": [Color("dfe8f2"), 0.06], "Medieval_Head/Black": [Color("8fb3b8")], "White": [Color("f4f0da"), 0.15], "Skin": [Color("dfcdbf"), 0.05], "LightBrown": [Color("dfe8f2"), 0.04], "DarkBrown": [Color("c9a65a"), 0.12, 0.8], "Black": [c], "Metal": [Color("dfe8f2"), 0.1, 0.6], "Gold": [Color("e8cf8a"), 0.2, 0.9], "Brown": [Color("6ff0d8"), 1.8]}, ["Sword"])
	var head := s.rig.hold("Head")
	var ear := Kit.mat(Color("dfcdbf"), 0.08, 0.2)
	for q in [-1, 1]:
		Kit.part(head, Kit.tube([Vector3(0.1 * q, 0.06, 0.02), Vector3(0.18 * q, 0.1, -0.02), Vector3(0.27 * q, 0.17, -0.06)], 0.028, 0.002, 7), ear)
	s.coat = Garb.coat(s.rig, Kit.mat(c, 0.02, 0.2), Kit.mat(Color("e8cf8a"), 0.15, 0.3), Kit.mat(Color("c9a65a"), 0.1, 0.3), 0.85, 0.7)
	var back := s.rig.hold("Chest")
	Kit.part(back, Kit.tube([Vector3(-0.32, 0.5, -0.2), Vector3(-0.12, 0.3, -0.27), Vector3(0.05, 0.0, -0.24), Vector3(0.14, -0.3, -0.27), Vector3(0.34, -0.55, -0.2)], 0.018, 0.018, 7), Kit.mat(Color("eef3fa"), 0.15, 0.2))
	s.brave = true
	s.speed = 1.8
	return _add(s, "элф", called, lines, home, plan)

func _gnome(called: String, lines: String, c: Color, home: Vector3, plan: Array) -> Soul:
	var s := Soul.new()
	var n := Folk.Gnome.new(g, c)
	s.rig = n.rig
	n.remove_child(n.rig)
	n.free()
	s.speed = 1.2
	s.tool_hand = _axe(s.rig, 0.6)
	return _add(s, "гном", called, lines, home, plan)

func _axe(rig: Rig, k: float) -> Node3D:
	var h := Kit.pivot(rig.hold("Wrist.R"), Vector3(0, -0.08 * k, 0.02))
	var iron := Kit.rock(Color("9aa3b5"), Color("4b5262"), 0.0, 1.0, 0.05, 0.0, 0.3)
	Kit.part(h, Kit.tube([Vector3(0, 0, -0.15) * k, Vector3(0, 0, 0.6) * k], 0.02 * k, 0.02 * k, 6), Kit.mat(Color("5e3b22"), 0.0, 0.3))
	Kit.part(h, Kit.box(0.05 * k, 0.24 * k, 0.13 * k), iron, Vector3(0, 0.06, 0.55) * k)
	return h

func _beast(model: String, k: float, home: Vector3, range: float, shy: float, paint: Dictionary) -> Beast:
	var b := Beast.new()
	b.g = g
	b.life = self
	b.rig = Rig.new(model, k, paint)
	b.add_child(b.rig)
	b.home = home
	b.range = range
	b.shy = shy
	b.position = home + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
	b.goal = b.position
	add_child(b)
	return b

func _sheep(pen: Vector3, herder: Soul, i: int) -> void:
	var b := Beast.new()
	b.g = g
	b.life = self
	b.home = pen
	b.master = herder
	b.range = 4.5
	var wool := Kit.rock(Color("efe8da") if i != 4 else Color("4a3f3a"), Color("a89c8a") if i != 4 else Color("201a18"), 0.0, 2.2, 0.12)
	var dark := Kit.mat(Color("2c2220"), 0.0, 0.4)
	Kit.part(b, Kit.lump(0.36, 0.4, i, 18), wool, Vector3(0, 0.62, 0), Vector3.ZERO, Vector3(0.95, 0.9, 1.35))
	Kit.part(b, Kit.lump(0.19, 0.35, i + 9, 12), wool, Vector3(0, 0.62, -0.5))
	Kit.part(b, Kit.tube([Vector3(0, 0.8, 0.42), Vector3(0, 0.86, 0.62), Vector3(0, 0.74, 0.82)], 0.13, 0.07, 9), dark)
	for s in [-1, 1]:
		Kit.part(b, Kit.tube([Vector3(0.09 * s, 0.93, 0.56), Vector3(0.2 * s, 0.95, 0.5), Vector3(0.22 * s, 0.82, 0.55), Vector3(0.16 * s, 0.78, 0.62)], 0.035, 0.008, 6), Kit.mat(Color("c9b48c"), 0.0, 0.3))
		for z in [0.25, -0.28]:
			var l := Kit.pivot(b, Vector3(0.16 * s, 0.45, z))
			Kit.part(l, Kit.cone(0.045, 0.035, 0.45, 7), dark, Vector3(0, -0.22, 0))
			b.legs.append(l)
	b.position = pen + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
	b.goal = b.position
	add_child(b)

func nearest_goblin(p: Vector3, reach: float) -> Goblin:
	var best: Goblin = null
	for x in raid:
		if is_instance_valid(x) and x.alive():
			var d: float = x.global_position.distance_to(p)
			if d < reach:
				reach = d
				best = x
	return best

func bolt(from: Vector3, at: Goblin) -> void:
	g.sfx("shoot", 1.3)
	var n := Kit.pivot(g.world, from)
	Kit.part(n, Kit.ball(0.05, 6, 4), Kit.mat(Color("7ff2dc"), 4.0, 0.0), Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 7))
	bolts.append({node = n, at = at})

func named_near(p: Vector3) -> Soul:
	for s in souls:
		if s.called != "" and s.visible and s.act != "fight" and s.global_position.distance_to(p) < 2.6:
			return s
	return null

func _process(dt: float) -> void:
	for b in bolts.duplicate():
		if not is_instance_valid(b.at) or not b.at.alive():
			b.node.queue_free()
			bolts.erase(b)
			continue
		var to: Vector3 = b.at.center() - b.node.global_position
		if to.length() < 0.8:
			b.at.damage(6.0)
			Kit.burst(g.world, b.at.center(), Color("7ff2dc"), 14, 4.0, 0.04)
			b.node.queue_free()
			bolts.erase(b)
		else:
			b.node.look_at(b.node.global_position + to)
			b.node.global_position += to.normalized() * 30.0 * dt
	raid = raid.filter(func(x): return is_instance_valid(x) and x.alive())
	# Түнде гоблиндер шапқынға шығады, лагері талқандалғанша
	if g.clock > 21.0 and raid_day != day and not g.done("camp") and not g.fighting:
		raid_day = day
		var to: Vector3 = [A + Vector3(-13, 0, -4), S + Vector3(-3, 0, 4)][day % 2]
		for i in 3:
			var x := Goblin.new(g, i == 2)
			x.goal = to + Vector3(i * 1.5, 0, 0)
			g.add_child(x)
			g.put(x, Valley.CAMP + Vector3(16 + i * 1.4, 0, 3))
			raid.append(x)
	for x in raid:
		if not is_instance_valid(x.prey) or x.prey.hp <= 0:
			x.prey = null
			for s in souls:
				if s.visible and s.hp > 0 and s.global_position.distance_to(x.global_position) < 11.0:
					x.prey = s
					break
			if x.prey == null and x.state in ["chase"] and not g.fighting:
				x.state = "wait"
	# Таң атқанда аман қалғандары лагеріне қайтады
	if g.clock > 6.0 and g.clock < 20.0:
		for x in raid:
			x.goal = Valley.CAMP
