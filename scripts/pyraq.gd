class_name Pyraq extends Node3D
## Пырақ: қанатты ат. Қумайсың, күтесің.

var g
var rig: Rig
var wings := []
var tips := []
var hair := []
var seat: Node3D         # Ерен отыратын жер
var back: Node3D         # балапан отыратын жер
var spread := 0.0        # қанаттың жайылуы
var flap := 0.0
var beat := 0.0
var pace := 0.0
var fly := false
var goal = null
var speed := 1.3
var look: Node3D
var nod := 0.0
var lean := 0.0

func _init(game) -> void:
	g = game
	rig = Rig.new("deer", 0.5, {"Main": [Color("b9b3a8")], "Main_Light": [Color("d3cdc2")], "Main_Dark": [Color("8d877d")], "Hooves": [Color("2b2723")], "Eye_Lighter": [Color("1a110b")], "Eye_Black": [Color("0c0806"), 0.0, 0.8], "Eye_White": [Color("1a110b")]})
	add_child(rig)
	rig.model.scale.x *= 1.24     # жылқыдай кеуделі
	for m in rig.mats:
		m.set_shader_parameter("rim", 0.1)
	# Құлағы қысқарып, мойны мен басы жылқыға ұқсайды
	for s: String in ["L", "R"]:
		rig.pose.scales[rig.bone("Ear1." + s)] = Vector3.ONE * 0.62
	rig.pose.scales[rig.bone("Tail1")] = Vector3.ONE * 0.3
	var mane := Kit.mat(Color("e9e4da"), 0.02, 0.0)
	var mane2 := Kit.mat(Color("c3bcae"), 0.0, 0.0)
	seed(12)
	for b in [["Head", 5, 0.13, 0.0], ["Neck3", 9, 0.16, -0.05], ["Neck2", 11, 0.19, -0.08], ["Neck1", 11, 0.22, -0.12]]:
		var h := rig.hold(b[0])
		for i in b[1]:
			for s in [-1, 1]:
				var u: float = (i / float(b[1]) - 0.5) * 0.26
				var l := randf_range(0.3, 0.5)
				var n := Kit.pivot(h, Vector3(s * 0.015, b[2] + u * 0.5, b[3] - u * 0.9))
				Kit.part(n, Kit.tube([Vector3.ZERO, Vector3(s * 0.09, 0.03, -0.03), Vector3(s * 0.17, -l * 0.5, -0.05), Vector3(s * 0.17, -l, -0.03)], 0.026, 0.004, 5), mane if (i + s) % 3 else mane2)
				hair.append(n)
	var rump := rig.hold("Tail1")
	for i in 16:
		var a := i * 0.7
		var n := Kit.pivot(rump, Vector3(cos(a) * 0.035, 0.02 + sin(a) * 0.03, -0.03))
		var l := randf_range(0.75, 1.05)
		Kit.part(n, Kit.tube([Vector3.ZERO, Vector3(cos(a) * 0.05, -0.08, -0.16), Vector3(cos(a) * 0.1, -l * 0.55, -0.22), Vector3(cos(a) * 0.07, -l, -0.14)], 0.024, 0.003, 5), mane if i % 3 else mane2)
		hair.append(n)
	var chest := rig.hold("Torso2")
	seat = Kit.pivot(chest, Vector3(0, 0.34, -0.14))
	back = Kit.pivot(rig.hold("Back"), Vector3(0, 0.3, -0.05))
	var bone := Kit.mat(Color("cfc8bb"), 0.0, 0.0)
	for s in [-1, 1]:
		var w := Kit.pivot(chest, Vector3(0.2 * s, 0.2, 0.12))
		Kit.part(w, Kit.tube([Vector3.ZERO, Vector3(0.5 * s, 0.1, 0.05), Vector3(1.15 * s, 0.06, 0.1)], 0.075, 0.045, 8), bone)
		_feathers(w, s, 0.05, 1.15, 13, 0.62, 0.95, 0.0)
		_feathers(w, s, 0.02, 1.12, 12, 0.36, 0.45, 0.022)
		var tip := Kit.pivot(w, Vector3(1.15 * s, 0.06, 0.1))
		Kit.part(tip, Kit.tube([Vector3.ZERO, Vector3(0.5 * s, 0.0, 0.0), Vector3(1.0 * s, -0.02, -0.12)], 0.045, 0.015, 7), bone)
		_feathers(tip, s, 0.0, 1.0, 12, 0.98, 1.18, 0.0, 0.75)
		_feathers(tip, s, 0.0, 0.9, 10, 0.45, 0.42, 0.022, 0.5)
		wings.append(w)
		tips.append(tip)

## Қауырсындар: иілген, жиегі жіңішке тілімдер.
func _feathers(w: Node3D, s: int, x0: float, x1: float, n: int, l0: float, l1: float, up: float, fan := 0.12) -> void:
	for i in n:
		var u := i / float(n - 1)
		var o := Vector3(lerpf(x0, x1, u) * s, up, 0.02)
		var l := lerpf(l0, l1, sin(u * PI * 0.6 + 0.3))
		var d := Vector3(sin(fan * u * 1.7) * s, 0, -cos(fan * u * 1.7))
		var side := Vector3(-d.z, 0, d.x) * 0.108
		var pts := [o, o + d * l * 0.5 + Vector3(0, 0.03, 0), o + d * l * 0.86 + Vector3(0, 0.01, 0), o + d * l + Vector3(0, -0.03, 0)]
		var ws := [0.7, 1.0, 0.8, 0.12]
		var tri := []
		for k in 3:
			var a: Vector3 = pts[k] - side * ws[k]
			var b: Vector3 = pts[k] + side * ws[k]
			var c: Vector3 = pts[k + 1] - side * ws[k + 1]
			var e: Vector3 = pts[k + 1] + side * ws[k + 1]
			tri.append_array([a, b, c, b, e, c])
		var tone := Color("e4dfd4").lerp(Color("8f887b"), clampf(u * fan * 1.1 + (i % 3) * 0.08, 0, 1))
		Kit.part(w, Kit.tris(tri), Kit.mat(tone, 0.0, 0.0), Vector3(0, i * 0.0025, 0))

func face_at() -> Vector3:
	return rig.tip("Head") + Vector3(0, 0.06, 0)
func reach() -> float:
	return 3.4
func height() -> float:
	return 2.2

func _process(dt: float) -> void:
	if not visible:
		return
	var time: float = g.time
	var v := 0.0
	if goal != null:
		var d := Kit.flat(goal - global_position)
		if d.length() > 0.25:
			v = minf(speed, d.length() * 2.0 + 0.3)
			global_position += d.normalized() * minf(v * dt, d.length())
			Kit.face(self, d, dt, 4)
		elif look:
			Kit.face(self, look.global_position - global_position, dt, 2)
	pace = lerpf(pace, v, 1.0 - exp(-6.0 * dt))
	if not fly and g.world:
		global_position.y = g.world.height(global_position)
	if fly:
		rig.play("Gallop", 0.42, 0.4)
	elif pace > 3.0:
		rig.play("Gallop", clampf(pace / 7.0, 0.6, 1.4), 0.2)
	elif pace > 0.2:
		rig.play("Walk", clampf(pace / 1.5, 0.4, 1.4), 0.3)
	else:
		rig.play("Idle" if nod > 0.5 or look else "Eating", 0.8, 0.6)
	rig.pose.turns[rig.bone("Neck1")] = Quaternion.from_euler(Vector3(nod * 0.55 - (0.0 if not fly else -0.25), 0, 0))
	beat += dt * (flap if fly else 1.0)
	var open := lerpf(0.0, 1.0, spread)
	for i in 2:
		var s := 1.0 if i else -1.0
		var b := sin(beat * 5.2)
		# Жиналғанда бүйіріне жабысады, жайылғанда желпиді
		wings[i].rotation = Vector3(0.0, s * lerpf(1.32, 0.05, open), s * lerpf(-0.32, 0.16 + b * 0.62 * (1.0 if fly else 0.15), open))
		tips[i].rotation = Vector3(0.0, s * lerpf(-2.55 * 0.0 + 0.25, 0.12, open), s * lerpf(-0.12, 0.05 + sin(beat * 5.2 - 0.9) * 0.5 * (1.0 if fly else 0.15), open))
		wings[i].scale = Vector3.ONE * lerpf(0.82, 1.0, open)
	var wind := 0.5 if fly else 0.08 + pace * 0.05
	for i in hair.size():
		hair[i].rotation.x = -wind * 1.5 + sin(time * (2.0 + wind * 9.0) + i * 0.7) * (0.05 + wind * 0.3)
		hair[i].rotation.z = sin(time * 1.6 + i * 1.1) * 0.05
