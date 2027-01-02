class_name Wolf extends Node3D
## Көкбөрі: жол көрсетеді, дос болса шайқаста көмектеседі.

var g
var rig: Rig
var goal := Vector3.ZERO
var pace := 0.0
var steps := 0.0

func _init(game) -> void:
	g = game
	rig = Rig.new("wolf", 0.56, {"Main": [Color("34486a"), 0.12], "Main_Light": [Color("b4cdea"), 0.16], "Eyes_Black": [Color("aee6ff"), 5.0], "Nose": [Color("10141f")]})
	for m in rig.mats:
		m.set_shader_parameter("rim", 1.1)
	add_child(rig)
	Kit.lamp(self, Color("7fb4ff"), 1.3, 6, Vector3(0, 1.7, 0))
	Kit.sparks(self, Color(0.55, 0.78, 1.0, 0.8), 30, 1.8, 0.022, {speed = 0.5, radius = 0.9, pos = Vector3(0, 0.9, 0)})

func _process(dt: float) -> void:
	if not visible or not g.world:
		return
	var d := Kit.flat(goal - global_position)
	var sp := 0.0
	if d.length() > 0.3:
		sp = clampf(d.length() * 2.0, 1.6, 10.0)
		global_position += d.normalized() * minf(sp * dt, d.length())
		Kit.face(self, d, dt, 9)
	else:
		Kit.face(self, g.hero.global_position - global_position, dt, 3)
	global_position.y = g.world.height(global_position)
	pace = lerpf(pace, sp, 1.0 - exp(-8.0 * dt))
	if pace > 3.0:
		rig.play("Gallop", clampf(pace / 7.0, 0.6, 1.4), 0.2)
	elif pace > 0.5:
		rig.play("Walk", pace / 1.4, 0.2)
	else:
		rig.play("Idle_2" if int(g.time / 9.0) % 2 else "Idle", 1.0, 0.4)
	steps += sp * dt
	if steps > 1.1:
		steps = 0
		_paw()

func bite() -> void:
	rig.play("Attack", 1.3, 0.05, true)

func _paw() -> void:
	var p := Kit.part(g.world, Kit.ball(0.12, 10, 3), Kit.mat(Color("7fb8ff"), 2.2, 0.0), global_position + Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 0.12, 1.3))
	var tw := p.create_tween()
	tw.tween_interval(14.0)
	tw.tween_property(p, "scale", Vector3(0.01, 0.01, 0.01), 2.0)
	tw.tween_callback(p.queue_free)
