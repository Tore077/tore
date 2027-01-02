class_name Goblin extends Node3D
## Гоблин: таяқшысы жақындап ұрады, тасшысы алыстан лақтырады.

var g
var thrower := false
var hp := 16.0
var state := "wait"
var t := 0.0
var rig: Rig
var club: Node3D
var mats := []
var phase := randf() * 6.0
var pace := 0.0
var home := Vector3.ZERO
var prey: Node3D        # кімді қуып жүр (бос болса, Еренді)
var goal = null         # шапқыншы баратын жер

func _init(game, throws := false) -> void:
	g = game
	thrower = throws
	var skin := Color("6f8a3c") if not throws else Color("8d7a3a")
	var cloth := Color("4a2f24") if not throws else Color("3a3348")
	rig = Rig.new("rogue", 0.5, {"Skin": [skin, 0.04], "Hair": [Color("1c1716")], "UnderShirt": [Color("2c211d")], "Pants": [Color("3b2d26")], "Shirt": [cloth], "Detail": [Color("8b6a4a")], "Boots": [Color("241a17")],
		"White": [Color("ffdf5a"), 1.6], "Pupil": [Color("2a0d08")], "Eye": [Color("ffdf5a"), 1.8], "Material.006": [Color("7a4a2a")]})
	add_child(rig)
	var green := Kit.mat(skin, 0.04, 0.3)
	var iron := Kit.mat(Color("7d8494"), 0.03, 0.6).duplicate() as ShaderMaterial
	iron.set_shader_parameter("metal", 0.9)
	var wood := Kit.mat(Color("3d2a20"), 0.0, 0.6)
	var tusk := Kit.mat(Color("efe0ba"), 0.05, 0.3)
	var head := rig.hold("Head")
	for s in [-1, 1]:
		Kit.part(head, Kit.tris([Vector3(0.15 * s, 0.17, 0.02), Vector3(0.44 * s, 0.27, -0.09), Vector3(0.16 * s, 0.04, 0.0), Vector3(0.15 * s, 0.17, 0.02), Vector3(0.18 * s, 0.1, 0.07), Vector3(0.44 * s, 0.27, -0.09), Vector3(0.16 * s, 0.04, 0.0), Vector3(0.44 * s, 0.27, -0.09), Vector3(0.18 * s, 0.1, 0.07)]), green)
		Kit.part(head, Kit.tube([Vector3(0.05 * s, -0.01, 0.17), Vector3(0.06 * s, 0.03, 0.2), Vector3(0.062 * s, 0.075, 0.195)], 0.014, 0.002, 6), tusk)
	Kit.part(head, Kit.tube([Vector3(0, 0.13, 0.17), Vector3(0, 0.1, 0.26), Vector3(0, 0.04, 0.29)], 0.03, 0.012, 7), green)
	if throws:
		var hood := Kit.mat(cloth, 0.0, 0.5)
		Kit.part(head, Kit.lump(0.235, 0.12, 4, 14), hood, Vector3(0, 0.2, -0.05), Vector3.ZERO, Vector3(1, 0.95, 0.95))
		var sack := rig.hold("Torso")
		Kit.part(sack, Kit.lump(0.15, 0.25, 8, 12), wood, Vector3(0, 0.03, -0.17), Vector3.ZERO, Vector3(1.1, 1.2, 0.9))
	else:
		Kit.part(head, Kit.lump(0.215, 0.06, 3, 14), iron, Vector3(0, 0.235, -0.01), Vector3.ZERO, Vector3(1.02, 0.6, 1.05))
		for s in [-1, 1]:
			Kit.part(head, Kit.tube([Vector3(0.15 * s, 0.29, 0), Vector3(0.24 * s, 0.35, 0.02), Vector3(0.25 * s, 0.45, 0.06)], 0.03, 0.003, 7), tusk)
		var fist := rig.hold("Fist.R")
		club = Kit.pivot(fist, Vector3(0, -0.03, 0.02))
		Kit.part(club, Kit.tube([Vector3(0, 0, -0.12), Vector3(0, 0, 0.25), Vector3(0, 0, 0.55)], 0.022, 0.065, 8), wood)
		for i in 9:
			var a := i * 2.1
			var d := Vector3(cos(a), sin(a), 0)
			Kit.part(club, Kit.tube([d * 0.04 + Vector3(0, 0, 0.36 + i * 0.02), d * 0.12 + Vector3(0, 0, 0.37 + i * 0.02)], 0.014, 0.001, 5), iron)
	var chest := rig.hold("Torso")
	for i in 7:
		var a := TAU * i / 7.0
		Kit.part(chest, Kit.lump(0.06, 0.5, i, 8), Kit.rock(Color("6d5644"), Color("2b1f1a"), 0.2, 3.0, 0.05), Vector3(sin(a) * 0.12, 0.13, cos(a) * 0.09))
	mats = rig.mats

func alive() -> bool:
	return state != "dead"

func center() -> Vector3:
	return global_position + Vector3(0, 0.75, 0)

func size() -> Vector2:
	return Vector2(0.5, 1.5)

func winding() -> bool:
	return state == "windup"

func damage(n: float) -> void:
	if state == "dead":
		return
	hp -= n
	for m in mats:
		m.set_shader_parameter("flash", 0.8)
	create_tween().tween_method(_flash, 0.8, 0.0, 0.2)
	g.sfx("hit", 1.2)
	state = "hurt"
	t = 0
	if hp <= 0:
		state = "dead"
		g.sfx("chirp", 0.55)
		Kit.burst(g.world, center(), Color("ffd060"), 22, 5.0)
		var tw := create_tween()
		tw.tween_interval(2.2)
		tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.5)
		tw.tween_callback(hide)

func _flash(v: float) -> void:
	for m in mats:
		m.set_shader_parameter("flash", v)

func stun(_sec: float) -> void:
	state = "hurt"
	t = -1.4

func _process(dt: float) -> void:
	if not g.world:
		return
	t += dt
	var h: Node3D = prey if is_instance_valid(prey) and prey.hp > 0 else g.hero
	var to := Kit.flat(h.global_position - global_position)
	var dist := to.length()
	var move := Vector3.ZERO
	match state:
		"wait":
			if goal != null and not g.fighting:
				var way: Vector3 = Kit.flat(goal - global_position)
				if way.length() > 1.5:
					move = way.normalized() * 2.3
					Kit.face(self, way, dt, 6)
			else:
				Kit.face(self, to, dt, 5)
			if g.fighting or is_instance_valid(prey):
				state = "chase"
				t = randf()
		"chase":
			Kit.face(self, to, dt, 8)
			var near := 9.0 if thrower else 1.35
			var ring := 9.0 if thrower else (1.35 if g.time > g.turn else 3.6)
			if dist > ring + 0.3:
				move = to.normalized() * 3.7
			elif dist < ring - 1.0:
				move = -to.normalized() * 2.0
			else:
				move = to.normalized().cross(Vector3.UP) * sin(g.time * 0.8 + phase) * 1.6
			for o in g.foes:
				if o != self and o.alive():
					var away: Vector3 = Kit.flat(global_position - o.global_position)
					if away.length() < 1.3:
						move += away.normalized() * 2.0
			if g.time > g.turn and t > 0.6 and dist < near + 1.5:
				state = "windup"
				t = 0
				g.turn = g.time + (1.5 if thrower else 1.1)
				g.sfx("chirp", 0.8)
		"windup":
			Kit.face(self, to, dt, 9)
			if t > (0.8 if thrower else 0.55):
				state = "strike"
				t = 0
				if thrower:
					_throw(h)
				else:
					g.sfx("dodge", 0.8)
		"strike":
			if not thrower and t < 0.16:
				move = global_basis.z * 8.0
				if dist < 1.25:
					h.hurt(global_position)
			if t > 0.55:
				state = "chase"
				t = 0
		"hurt":
			if t > 0.45:
				state = "chase"
	if state != "dead" and move != Vector3.ZERO:
		var p := global_position + move * dt
		if g.world.clear_at(p):
			global_position = p
	global_position.y = g.world.height(global_position)
	pace = lerpf(pace, move.length(), 1.0 - exp(-10.0 * dt))
	match state:
		"dead": rig.play("Death", 1.2, 0.08)
		"hurt": rig.play("RecieveHit_Attacking", 1.1, 0.05)
		"windup": rig.play("Dagger_Attack2" if not thrower else "Punch", 0.32, 0.12)
		"strike": rig.play("Dagger_Attack" if not thrower else "Punch", 1.7, 0.05)
		_:
			if pace > 2.6: rig.play("Run", pace / 3.4, 0.15)
			elif pace > 0.4: rig.play("Walk", pace / 1.3, 0.15)
			else: rig.play("Attacking_Idle", 1.0, 0.2)

func _throw(h: Node3D) -> void:
	var from := center() + Vector3(0, 0.6, 0)
	var d := Kit.flat(h.global_position + h.vel * 0.25 - from)
	var time := clampf(d.length() / 12.0, 0.45, 1.0)
	var v := d / time
	v.y = (h.global_position.y + 0.9 - from.y) / time + 0.5 * 14.0 * time
	g.stones.append({node = Kit.part(g.world, Kit.ball(0.17, 7, 4), Kit.mat(Color("9aa0b4"), 0.2), from), vel = v, from = from})
