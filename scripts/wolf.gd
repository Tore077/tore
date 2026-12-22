class_name Wolf extends Node3D
## Көкбөрі: жол көрсетеді, дос болса шайқаста көмектеседі.

var g
var body: Node3D
var legs := []
var tail: Node3D
var goal := Vector3.ZERO
var phase := 0.0
var pace := 0.0
var steps := 0.0

func _init(game) -> void:
	g = game
	var fur := Kit.mat(Color("8fb4e6"), 0.35, 0.9)
	var pale := Kit.mat(Color("dcecff"), 0.45, 0.9)
	body = Kit.pivot(self, Vector3(0, 1.0, 0))
	Kit.part(body, Kit.ball(0.36, 12, 8), fur, Vector3(0, 0.03, 0.38), Vector3.ZERO, Vector3(0.95, 1.1, 1.2))
	Kit.part(body, Kit.ball(0.3, 12, 8), fur, Vector3(0, 0, -0.35), Vector3.ZERO, Vector3(0.9, 1, 1.5))
	Kit.part(body, Kit.ball(0.3, 10, 6), pale, Vector3(0, -0.08, 0.55), Vector3.ZERO, Vector3(0.85, 1.1, 0.8))
	Kit.part(body, Kit.tube([Vector3(0, 0.1, 0.55), Vector3(0, 0.38, 0.85)], 0.27, 0.2, 9), fur)
	Kit.part(body, Kit.ball(0.23, 12, 8), fur, Vector3(0, 0.48, 0.95), Vector3.ZERO, Vector3(1, 0.95, 1.1))
	Kit.part(body, Kit.cone(0.07, 0.15, 0.36, 8), pale, Vector3(0, 0.41, 1.24), Vector3(84, 0, 0))
	Kit.part(body, Kit.ball(0.05, 8, 5), Kit.mat(Color("131a30")), Vector3(0, 0.44, 1.42))
	for s in [-1, 1]:
		Kit.part(body, Kit.cone(0, 0.09, 0.28, 4), fur, Vector3(0.13 * s, 0.74, 0.88), Vector3(-12, 0, -10 * s))
		Kit.part(body, Kit.ball(0.04, 8, 5), Kit.mat(Color("eaf6ff"), 4.0, 0.0), Vector3(0.11 * s, 0.53, 1.14))
		for z in [0.45, -0.6]:
			var l := Kit.pivot(body, Vector3(0.17 * s, -0.12, z))
			Kit.part(l, Kit.tube([Vector3.ZERO, Vector3(0, -0.42, -0.06 if z < 0 else 0.0), Vector3(0, -0.85, 0)], 0.13, 0.055, 7), fur)
			Kit.part(l, Kit.ball(0.08, 8, 5), pale, Vector3(0, -0.85, 0.05), Vector3.ZERO, Vector3(1, 0.6, 1.4))
			legs.append(l)
	tail = Kit.pivot(body, Vector3(0, 0.1, -0.75))
	Kit.part(tail, Kit.tube([Vector3.ZERO, Vector3(0, -0.18, -0.3), Vector3(0, -0.32, -0.7)], 0.17, 0.03, 8), pale)
	Kit.lamp(self, Color("8fc0ff"), 2.0, 7, Vector3(0, 1.6, 0))
	Kit.sparks(self, Color(0.6, 0.8, 1.0, 0.8), 24, 1.6, 0.035, {speed = 0.6, radius = 0.8, pos = Vector3(0, 1, 0)})

func _process(dt: float) -> void:
	if not visible or not g.world:
		return
	var d := Kit.flat(goal - global_position)
	var sp := 0.0
	if d.length() > 0.3:
		sp = clampf(d.length() * 2.0, 2.0, 10.0)
		global_position += d.normalized() * minf(sp * dt, d.length())
		Kit.face(self, d, dt, 9)
	else:
		Kit.face(self, g.hero.global_position - global_position, dt, 4)
	global_position.y = g.world.height(global_position)
	pace = lerpf(pace, sp, 1.0 - exp(-8.0 * dt))
	phase += dt * pace * 1.6
	var run := clampf(pace / 4.0, 0, 1)
	for i in 4:
		legs[i].rotation.x = sin(phase + [0.0, PI, PI, 0.0][i]) * 0.8 * run
	body.position.y = 1.0 + absf(sin(phase)) * 0.12 * run
	tail.rotation.y = sin(g.time * 2.0) * 0.25
	steps += sp * dt
	if steps > 1.1:
		steps = 0
		_paw()

func _paw() -> void:
	var p := Kit.part(g.world, Kit.ball(0.14, 8, 3), Kit.mat(Color("7fb8ff"), 1.6, 0.0), global_position + Vector3(0, 0.04, 0), Vector3.ZERO, Vector3(1, 0.15, 1.3))
	var tw := p.create_tween()
	tw.tween_interval(14.0)
	tw.tween_property(p, "scale", Vector3(0.01, 0.01, 0.01), 2.0)
	tw.tween_callback(p.queue_free)
