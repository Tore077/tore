class_name Qyrau extends Node3D
## Қырау: қылышшы, сөз тасушы. Алда жүріп соғысады, жауды өзіне тартады.

var g
var rig: Rig
var coat := []
var braid := []
var vel := Vector3.ZERO
var goal = null
var look: Node3D
var act := 0.0
var hp := 99
var staggered := 0.0
var foe: Node3D
var ready_t := 0.0
var fight := false
var guard := false       # орнында тұрып қорғану (кино кезінде)
var sat := false

func _init(game) -> void:
	g = game
	var cloth := Color("34383d")
	rig = Rig.new("hooded_adventurer", 0.97, {"Medieval_Head/DarkBrown": [], "Medieval_Head/Black": [], "White": [Color("aebfcb")], "Skin": [Color("d3ab92")], "Brown": [Color("4f7f9c"), 0.05],
		"Black": [cloth], "LightBrown": [Color("4a4a48")], "DarkBrown": [Color("54422f")], "Gold": [Color("7d7a72")], "Metal": [Color("a9b4bd"), 0.0, 0.8], "Metal_Dark": [Color("4a4038")], "Brown2": [Color("33261c")]})
	add_child(rig)
	for m in rig.mats:
		m.set_shader_parameter("rim", 0.12)
	var fur := Garb.fur(Color("6b625a"))
	var coat_m := Kit.mat(Color("3a352f"), 0.0, 0.25)
	Garb.collar(rig, fur)
	coat = Garb.coat(rig, coat_m, Kit.mat(Color("7a6f62"), 0.0, 0.3), Kit.mat(Color("2b211a"), 0.0, 0.3), 0.82, 0.55)
	# Шашы: төбесі, шекесі және тізеге дейінгі бұрым
	var pale := Kit.mat(Color("a7bccb"), 0.02, 0.0)
	var pale2 := Kit.mat(Color("8ea6b8"), 0.0, 0.0)
	var head := rig.hold("Head")
	Kit.part(head, Kit.lump(0.128, 0.05, 3, 26), pale, Vector3(0, 0.125, -0.022), Vector3.ZERO, Vector3(1.0, 1.0, 1.06))
	seed(9)
	for i in 26:
		var a := lerpf(-2.5, 2.5, i / 25.0)
		var out := Vector3(sin(a), 0, cos(a) * 0.95)
		var front := absf(a) < 0.9
		var l := randf_range(0.06, 0.1) if front else randf_range(0.17, 0.27)
		Kit.part(head, Kit.tube([Vector3(sin(a) * 0.04, 0.245, cos(a) * 0.04 - 0.02), out * 0.118 + Vector3(0, 0.2, -0.015), out * (0.138 if front else 0.13) + Vector3(0, 0.2 - l * 0.6, -0.012), out * (0.133 if front else 0.115) + Vector3(sin(i * 3.0) * 0.01, 0.2 - l, -0.012)], 0.026, 0.004, 6), pale if i % 3 else pale2)
	var node: Node3D = Kit.pivot(head, Vector3(0, 0.05, -0.125))
	for i in 11:
		var r := lerpf(0.05, 0.026, i / 10.0)
		for s in [-1, 1]:
			Kit.part(node, Kit.ball(r, 12, 8), pale if (i + s) % 3 else pale2, Vector3(s * r * 0.45, -0.035, 0), Vector3(0, 0, s * 32), Vector3(0.72, 1.35, 0.8))
		braid.append(node)
		node = Kit.pivot(node, Vector3(0, -0.088, -0.012 if i < 2 else 0.0))
	Kit.part(node, Kit.tube([Vector3.ZERO, Vector3(0.005, -0.07, 0), Vector3(0, -0.15, 0.01)], 0.024, 0.003, 7), pale2)
	Kit.part(node, Kit.cone(0.026, 0.026, 0.03, 9), Kit.mat(Color("54422f")))
	# Арқасындағы қорап: ішінде қатқан бір сөз
	var chest := rig.hold("Chest")
	var box := Kit.pivot(chest, Vector3(0.05, -0.06, -0.235), Vector3(6, 0, -9))
	Kit.part(box, Kit.box(0.3, 0.2, 0.13), Land.surf("wood", Color("8f7c66"), 2.4, true))
	for x in [-0.1, 0.1]:
		Kit.part(box, Kit.box(0.03, 0.208, 0.138), Kit.mat(Color("6d7a82"), 0.0, 0.2), Vector3(x, 0, 0))
	Kit.part(box, Kit.box(0.31, 0.012, 0.135), Kit.mat(Color("bfe4f2"), 0.9, 0.0), Vector3(0, 0.04, 0))
	Kit.part(chest, Kit.tube([Vector3(0.15, 0.13, 0.09), Vector3(0.02, -0.08, 0.15), Vector3(-0.15, -0.3, 0.1)], 0.016, 0.016, 5), Kit.mat(Color("2b211a")))

func face_at() -> Vector3:
	return rig.tip("Head") + Vector3(0, 0.09, 0)
func reach() -> float:
	return 1.9
func height() -> float:
	return 1.75

func hurt(from: Vector3) -> void:
	if staggered > 0:
		return
	staggered = 0.9
	vel += Kit.flat(global_position - from).normalized() * 6.0
	g.sfx("metal", 1.2)
	Kit.burst(g.world, face_at() - Vector3(0, 0.4, 0), Color("ffe0b0"), 14, 4.0, 0.03)

func _process(dt: float) -> void:
	if not visible or not g.world:
		return
	if sat:
		_sit()
		return
	staggered = maxf(staggered - dt, 0)
	act = maxf(act - dt, 0)
	ready_t -= dt
	var want := Vector3.ZERO
	var turn_to := Vector3.ZERO
	if guard:
		var near := 99.0
		for e in g.living():
			var d := Kit.flat(e.global_position - global_position)
			if d.length() < near:
				near = d.length()
				turn_to = d
		if act <= 0 and ready_t <= 0 and near < 9.5:
			ready_t = 1.9
			act = 0.62
			rig.play("Sword_Slash", 1.5, 0.06, true)
			g.sfx("slash")
	elif fight:
		if not is_instance_valid(foe) or not foe.alive() or randf() < dt * 0.5:
			foe = null
			var best := 99.0
			for e in g.living():
				var d: float = Kit.flat(e.global_position - global_position).length() + e.high * 3.0
				if d < best:
					best = d
					foe = e
		if foe:
			var to := Kit.flat(foe.global_position - global_position)
			turn_to = to
			if to.length() > 2.1:
				want = to.normalized() * (4.6 if foe.high < 1.5 else 1.6)
			elif ready_t <= 0 and foe.high < 1.6 and staggered < 0.4:
				ready_t = 1.25
				act = 0.62
				rig.play("Sword_Slash", 1.5, 0.06, true)
				_hit(foe)
	elif goal != null:
		var to := Kit.flat(goal - global_position)
		if to.length() > 0.3:
			want = to.normalized() * clampf(to.length() * 1.6, 0.9, 4.2)
			turn_to = to
	if turn_to == Vector3.ZERO and look:
		turn_to = look.global_position - global_position
	vel = vel.lerp(want, 1.0 - exp(-9.0 * dt))
	var p := global_position + vel * dt
	if g.world.clear_at(p) or not g.world.clear_at(global_position):
		global_position = p
	global_position.y = g.world.height(global_position)
	Kit.face(self, turn_to, dt, 7)
	var sp := Kit.flat(vel).length()
	if act > 0:
		pass
	elif staggered > 0.45:
		rig.play("HitRecieve", 1.3, 0.06)
	elif sp > 3.0:
		rig.play("Run", sp / 5.4, 0.16)
	elif sp > 0.3:
		rig.play("Walk", sp / 1.6, 0.2)
	else:
		rig.play("Idle_Sword" if fight or guard else "Idle_Neutral", 1.0, 0.25)
	for i in braid.size():
		braid[i].rotation.x = -minf(sp * 0.045, 0.22) * (1.0 if i < 5 else 0.2) + sin(g.time * 2.0 - i * 0.5) * 0.025
		braid[i].rotation.z = sin(g.time * 1.4 - i * 0.6) * 0.03
	Garb.sway(coat, sp, g.time, 1.0 - exp(-12.0 * dt))

func sit(p: Vector3, face_to: Vector3) -> void:
	sat = true
	global_position = p
	rotation.y = atan2(face_to.x - p.x, face_to.z - p.z)

func _sit() -> void:
	rig.play("Idle_Neutral", 1.0, 0.2)
	rig.rotation.x = 0.14
	rig.position = Vector3(0, -0.84, 0)
	for s: String in ["L", "R"]:
		var q := signf((rig._rel(rig.skel) * rig.skel.get_bone_global_rest(rig.bone("Wrist." + s))).origin.x)
		rig.pose.turns[rig.bone("UpperLeg." + s)] = Quaternion.from_euler(Vector3(-1.42, 0, q * 0.13))
		rig.pose.turns[rig.bone("LowerLeg." + s)] = Quaternion.from_euler(Vector3(1.3, 0, 0))
	Garb.sway(coat, 5.5, g.time, 0.2)

func _hit(e: Node3D) -> void:
	g.sfx("slash", 1.0 + randf() * 0.15)
	await g.wait(0.2)
	if is_instance_valid(e) and e.alive() and Kit.flat(e.global_position - global_position).length() < 2.9:
		e.damage(7.0)
		Kit.burst(g.world, e.center(), Color("dfe8ee"), 12, 3.5, 0.03)
