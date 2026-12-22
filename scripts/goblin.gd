class_name Goblin extends Node3D
## Гоблин: таяқшысы жақындап ұрады, тасшысы алыстан лақтырады.

var g
var thrower := false
var hp := 16.0
var state := "wait"
var t := 0.0
var body: Node3D
var legs := []
var arms := []
var mats := []
var phase := randf() * 6.0
var pace := 0.0
var home := Vector3.ZERO

func _init(game, throws := false) -> void:
	g = game
	thrower = throws
	var green := Kit.mat(Color("7f9c4a") if not throws else Color("a08a4a"), 0.06, 0.7)
	var rag := Kit.mat(Color("5a3a2c"), 0.0, 1.0)
	var dark := Kit.mat(Color("231a1c"), 0.0, 0.8)
	var iron := Kit.mat(Color("8a8f9c"), 0.05, 1.0)
	body = Kit.pivot(self)
	for s in [-1, 1]:
		var l := Kit.pivot(body, Vector3(0.13 * s, 0.42, 0))
		Kit.part(l, Kit.cone(0.08, 0.06, 0.36, 7), green, Vector3(0, -0.18, 0))
		Kit.part(l, Kit.ball(0.1, 8, 5), dark, Vector3(0, -0.37, 0.05), Vector3.ZERO, Vector3(0.9, 0.55, 1.5))
		legs.append(l)
	Kit.part(body, Kit.ball(0.27, 12, 8), green, Vector3(0, 0.66, 0), Vector3.ZERO, Vector3(1, 1.1, 0.9))
	Kit.part(body, Kit.cone(0.26, 0.34, 0.34, 9), rag, Vector3(0, 0.5, 0))
	Kit.part(body, Kit.box(0.62, 0.09, 0.42), rag, Vector3(0, 0.86, 0), Vector3(0, 0, 14))
	Kit.part(body, Kit.ball(0.25, 14, 8), green, Vector3(0, 1.12, 0.06), Vector3.ZERO, Vector3(1.15, 0.92, 1))
	Kit.part(body, Kit.tube([Vector3(0, 1.13, 0.28), Vector3(0, 1.1, 0.42), Vector3(0, 1.0, 0.5)], 0.06, 0.02, 6), green)
	Kit.part(body, Kit.box(0.24, 0.02, 0.03), dark, Vector3(0, 0.99, 0.28))
	for s in [-1, 1]:
		Kit.part(body, Kit.ball(0.06, 10, 6), Kit.mat(Color("ffe45c"), 2.2, 0.0), Vector3(0.12 * s, 1.18, 0.26))
		Kit.part(body, Kit.ball(0.022, 6, 4), dark, Vector3(0.12 * s, 1.18, 0.315))
		Kit.part(body, Kit.tris([Vector3(0.24 * s, 1.2, 0.05), Vector3(0.68 * s, 1.34, -0.1), Vector3(0.25 * s, 1.02, 0.02)]), green)
		Kit.part(body, Kit.cone(0, 0.025, 0.09, 4), Kit.mat(Color("f4e6c4")), Vector3(0.08 * s, 1.03, 0.29))
		var a := Kit.pivot(body, Vector3(0.3 * s, 0.84, 0))
		Kit.part(a, Kit.cone(0.06, 0.07, 0.42, 7), green, Vector3(0, -0.2, 0))
		Kit.part(a, Kit.ball(0.08, 8, 5), green, Vector3(0, -0.43, 0))
		arms.append(a)
	if throws:
		Kit.part(body, Kit.ball(0.26, 10, 6), rag, Vector3(0, 0.72, -0.3), Vector3.ZERO, Vector3(1, 1.1, 0.8))
	else:
		Kit.part(body, Kit.ball(0.27, 10, 5), iron, Vector3(0, 1.26, 0.02), Vector3.ZERO, Vector3(1.08, 0.6, 1))
		Kit.part(body, Kit.cone(0, 0.05, 0.2, 5), iron, Vector3(0, 1.48, 0.02))
		Kit.part(arms[1], Kit.cone(0.1, 0.045, 0.75, 7), rag, Vector3(0, -0.45, 0.36), Vector3(90, 0, 0))
		for i in 4:
			Kit.part(arms[1], Kit.cone(0, 0.03, 0.12, 4), iron, Vector3([0.1, -0.1, 0.0, 0.0][i], -0.45 + [0.0, 0.0, 0.1, -0.1][i], 0.62), Vector3([0, 0, 0, 180][i], 0, [-90, 90, 0, 0][i]))
	mats = Kit.own(self)

func alive() -> bool:
	return state != "dead"

func center() -> Vector3:
	return global_position + Vector3(0, 0.85, 0)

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
		tw.tween_property(body, "rotation:x", -1.5, 0.35).set_ease(Tween.EASE_IN)
		tw.tween_interval(1.0)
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
	var h: Hero = g.hero
	var to := Kit.flat(h.global_position - global_position)
	var dist := to.length()
	var move := Vector3.ZERO
	match state:
		"wait":
			Kit.face(self, to, dt, 5)
			if g.fighting:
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
	phase += dt * (2.0 + pace * 3.4)
	var run := clampf(pace / 3.0, 0, 1)
	for i in 2:
		legs[i].rotation.x = sin(phase + i * PI) * run
	if state != "dead":
		body.position.y = absf(sin(phase)) * 0.09 * run
		body.rotation.x = lerpf(body.rotation.x, -0.35 if state == "hurt" else 0.12 * run, 1.0 - exp(-12.0 * dt))
	var up := {windup = -2.9, strike = -0.4}.get(state, -0.5 + sin(phase) * 0.4) as float
	arms[1].rotation.x = lerpf(arms[1].rotation.x, up, 1.0 - exp(-(26.0 if state == "strike" else 9.0) * dt))
	arms[0].rotation.x = -sin(phase) * 0.5 * run - (0.9 if state == "hurt" else 0.1)

func _throw(h: Hero) -> void:
	var from := center() + Vector3(0, 0.6, 0)
	var d := Kit.flat(h.global_position + h.vel * 0.25 - from)
	var time := clampf(d.length() / 12.0, 0.45, 1.0)
	var v := d / time
	v.y = (h.global_position.y + 0.9 - from.y) / time + 0.5 * 14.0 * time
	g.stones.append({node = Kit.part(g.world, Kit.ball(0.17, 7, 4), Kit.mat(Color("9aa0b4"), 0.2), from), vel = v, from = from})
