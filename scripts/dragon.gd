class_name Dragon extends Node3D
## Айдаһар балапаны: ереді, от шашады, таңдауға қарай өседі.

var g
var body: Node3D
var head: Node3D
var jaw: Node3D
var pupils := []
var lids := []
var wings := []
var legs := []
var tail := []
var belly: OmniLight3D
var flame: CPUParticles3D
var phase := 0.0
var pace := 0.0
var cool := 0.0
var follow := false
var grown := false
var look: Node3D
var spot = null      # баруы керек нүкте
var breath := 0.0
var aim := Vector3.ZERO

func _init(game) -> void:
	g = game
	var red := Kit.mat(Color("c4472f"), 0.12, 0.45)
	var gold := Kit.mat(Color("ffb45c"), 0.3, 0.45)
	var horn := Kit.mat(Color("f0dcb8"), 0.1, 0.5)
	var web := Kit.mat(Color("ff7d3c"), 0.35, 1.0)
	body = Kit.pivot(self, Vector3(0, 0.62, 0))
	Kit.part(body, Kit.ball(0.4, 18, 10), red, Vector3.ZERO, Vector3(12, 0, 0), Vector3(0.95, 0.95, 1.25))
	Kit.part(body, Kit.ball(0.34, 16, 8), gold, Vector3(0, -0.1, 0.1), Vector3(12, 0, 0), Vector3(0.9, 0.9, 1.2))
	Kit.part(body, Kit.tube([Vector3(0, 0.1, 0.3), Vector3(0, 0.32, 0.45), Vector3(0, 0.55, 0.5)], 0.24, 0.17, 10), red)
	head = Kit.pivot(body, Vector3(0, 0.68, 0.52))
	Kit.part(head, Kit.ball(0.36, 18, 10), red, Vector3(0, 0.08, 0), Vector3.ZERO, Vector3(1.08, 0.95, 1))
	Kit.part(head, Kit.ball(0.22, 14, 8), red, Vector3(0, -0.03, 0.32), Vector3.ZERO, Vector3(1.05, 0.72, 1.05))
	jaw = Kit.pivot(head, Vector3(0, -0.12, 0.15))
	Kit.part(jaw, Kit.ball(0.19, 12, 6), gold, Vector3(0, -0.02, 0.15), Vector3.ZERO, Vector3(1, 0.4, 1.1))
	for s in [-1, 1]:
		Kit.part(head, Kit.ball(0.03, 6, 4), Kit.mat(Color("3a1210")), Vector3(0.08 * s, 0.05, 0.52))
		Kit.part(head, Kit.ball(0.145, 16, 8), Kit.mat(Color("fff3d6"), 0.35, 0.0), Vector3(0.2 * s, 0.15, 0.22), Vector3.ZERO, Vector3(0.9, 1.1, 0.8))
		pupils.append(Kit.part(head, Kit.ball(0.088, 14, 8), Kit.mat(Color("1b0f1e"), 0.0, 0.0), Vector3(0.222 * s, 0.15, 0.295), Vector3.ZERO, Vector3(0.85, 1.1, 0.7)))
		Kit.part(head, Kit.ball(0.028, 8, 4), Kit.mat(Color.WHITE, 2.0, 0.0), Vector3(0.2 * s, 0.21, 0.355))
		lids.append(Kit.part(head, Kit.ball(0.158, 14, 8), red, Vector3(0.2 * s, 0.3, 0.2), Vector3.ZERO, Vector3(0.95, 0.15, 0.85)))
		Kit.part(head, Kit.tube([Vector3(0.16 * s, 0.32, -0.1), Vector3(0.22 * s, 0.48, -0.2), Vector3(0.2 * s, 0.6, -0.36)], 0.065, 0.01, 7), horn)
		Kit.part(head, Kit.tris([Vector3(0.32 * s, 0.1, -0.08), Vector3(0.62 * s, 0.26, -0.26), Vector3(0.34 * s, -0.06, -0.2)]), web)
		var w := Kit.pivot(body, Vector3(0.26 * s, 0.26, 0.0))
		var a := Vector3.ZERO
		var tip := Vector3(0.95 * s, 0.42, -0.2)
		Kit.part(w, Kit.tris([a, tip, Vector3(0.78 * s, -0.02, -0.5), a, Vector3(0.78 * s, -0.02, -0.5), Vector3(0.42 * s, -0.08, -0.58), a, Vector3(0.42 * s, -0.08, -0.58), Vector3(0.05 * s, -0.08, -0.42)]), web)
		Kit.part(w, Kit.tube([a, Vector3(0.45 * s, 0.32, -0.05), tip], 0.045, 0.012, 6), red)
		wings.append(w)
		for z in [0.26, -0.26]:
			var l := Kit.pivot(body, Vector3(0.24 * s, -0.18, z))
			Kit.part(l, Kit.ball(0.15, 10, 6), red, Vector3(0, -0.06, 0), Vector3.ZERO, Vector3(0.9, 1.3, 1))
			Kit.part(l, Kit.cone(0.08, 0.1, 0.24, 8), red, Vector3(0.02 * s, -0.27, 0.02))
			Kit.part(l, Kit.ball(0.12, 8, 5), gold, Vector3(0.02 * s, -0.39, 0.06), Vector3.ZERO, Vector3(1, 0.5, 1.3))
			legs.append(l)
	for i in 5:
		Kit.part(body, Kit.cone(0, 0.07, 0.17, 4), web, Vector3(0, 0.36 - absf(i - 1.5) * 0.035, 0.28 - i * 0.15), Vector3(-20, 0, 0))
	var at := body
	for i in 7:
		var seg := Kit.pivot(at, Vector3(0, -0.02, -0.4) if i == 0 else Vector3(0, 0, -0.17))
		Kit.part(seg, Kit.ball(0.22 - i * 0.026, 10, 6), red, Vector3(0, 0, -0.07), Vector3.ZERO, Vector3(1, 1, 1.25))
		if i % 2 == 1:
			Kit.part(seg, Kit.cone(0, 0.05, 0.13, 4), web, Vector3(0, 0.2 - i * 0.018, -0.07), Vector3(-25, 0, 0))
		tail.append(seg)
		at = seg
	Kit.part(at, Kit.tris([Vector3(0, 0, -0.08), Vector3(0.17, 0.04, -0.26), Vector3(0, 0.02, -0.5), Vector3(0, 0, -0.08), Vector3(0, 0.02, -0.5), Vector3(-0.17, 0.04, -0.26)]), web)
	belly = Kit.lamp(self, Color("ff9a4a"), 1.6, 4.5, Vector3(0, 0.9, 0.5))
	flame = Kit.sparks(head, Color(1.0, 0.75, 0.3), 90, 0.55, 0.12, {on = false, spread = 11.0, speed = 13.0, dir = Vector3(0, 0, 1), to = Color(0.9, 0.12, 0.02), radius = 0.06, pos = Vector3(0, -0.08, 0.5)})
	scale = Vector3.ONE * 0.62

func reset() -> void:
	grown = false
	scale = Vector3.ONE * 0.62
	pupils.map(func(p): p.scale = Vector3(0.85, 1.1, 0.7))
	belly.light_energy = 1.6
	belly.light_color = Color("ff9a4a")
	cool = 0
	breath = 0
	spot = null

func _process(dt: float) -> void:
	cool = maxf(cool - dt, 0)
	var goal := global_position
	if spot != null:
		goal = spot
	elif follow:
		var h: Hero = g.hero
		var side := h.global_basis.x * (-1.3 if not grown else -3.0)
		goal = h.global_position + side - h.global_basis.z * (0.7 if not grown else 2.0)
	var d := Kit.flat(goal - global_position)
	var sp := 0.0
	if d.length() > 0.35:
		sp = clampf(d.length() * 2.6, 1.2, 11.0)
		global_position += d.normalized() * minf(sp * dt, d.length())
	pace = lerpf(pace, sp, 1.0 - exp(-10.0 * dt))
	if g.world:
		global_position.y = g.world.height(global_position)
	if breath > 0:
		breath -= dt
		Kit.face(self, aim - global_position, dt, 20)
		flame.emitting = breath > 0.15
	elif pace > 0.8:
		Kit.face(self, d, dt, 9)
	elif look:
		Kit.face(self, look.global_position - global_position, dt, 5)
	_pose(dt)

func _pose(dt: float) -> void:
	var t: float = g.time
	phase += dt * (3.0 + pace * 2.4)
	var run := clampf(pace / 4.0, 0, 1)
	body.position.y = 0.62 + absf(sin(phase)) * 0.2 * run + sin(t * 2.4) * 0.012
	body.rotation.x = -0.1 * run + sin(phase * 2.0) * 0.07 * run
	for i in 4:
		legs[i].rotation.x = sin(phase + (PI if i in [0, 3] else 0.0)) * 0.9 * run
	for i in 2:
		var s := -1 if i == 0 else 1
		var beat := sin(t * (16.0 if run > 0.3 else 2.2)) * (0.45 if run > 0.3 else 0.1)
		wings[i].rotation.z = s * (0.15 + beat)
		wings[i].rotation.y = s * (0.35 - 0.3 * run)
	for i in tail.size():
		tail[i].rotation.y = sin(t * (1.6 if grown else 3.4) - i * 0.55) * (0.1 + 0.025 * i)
		tail[i].rotation.x = 0.1 - i * 0.045
	head.rotation.z = 0.0 if grown else sin(t * 0.9) * 0.13
	head.rotation.x = -0.12 if breath > 0 else sin(t * 1.7) * 0.04
	jaw.rotation.x = lerpf(jaw.rotation.x, 0.6 if breath > 0 or g.speaking == self and sin(t * 17.0) > 0 else 0.0, 1.0 - exp(-22.0 * dt))
	var blink := 1.1 if fmod(t, 3.7) < 0.13 else (0.38 if grown else 0.15)
	for l in lids:
		l.scale.y = blink
		l.position.y = 0.3 - (blink - 0.15) * 0.155

func fire(at: Vector3) -> void:
	aim = at
	breath = 0.75 if not grown else 1.6
	g.sfx("fire", 1.25 if not grown else 0.7)
	var l := Kit.lamp(self, Color("ff8a3c"), 6, 9, Vector3(0, 1, 2))
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.9)
	tw.tween_callback(l.queue_free)

## Жезтырнақтың сиқыры өткенде: денесі өседі, қарашығы жыланның көзіндей тарылады.
func grow() -> void:
	grown = true
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector3.ONE * 2.1, 2.2)
	for p in pupils:
		tw.tween_property(p, "scale", Vector3(0.26, 1.45, 0.7), 1.4)
	tw.tween_property(belly, "light_energy", 5.0, 1.5)
	tw.tween_property(belly, "light_color", Color("ff5a2a"), 1.5)
