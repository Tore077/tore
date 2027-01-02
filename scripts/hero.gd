class_name Hero extends Node3D
## Ерен: жүру, жалтару, садақ тарту.

var g
var vel := Vector3.ZERO
var hp := 5
var max_hp := 5
var safe := 0.0      # жарақат алмайтын уақыт
var roll := 0.0
var roll_dir := Vector3.ZERO
var draw := 0.0      # садақтың тартылуы, 0..1
var rest := 0.0
var stride := 0.0
var rig: Rig
var bow: Node3D
var back: Node3D
var arrow: Node3D
var strings := []
var coat := []
var arm_b := {}      # садақ ұстаған қол
var arm_s := {}      # адырнаны тартқан қол
var aim_dir := Vector3.FORWARD
var side := 1.0
var mount: Node3D        # атқа мінгенде: отыратын жері
var down := false        # шөпке жату
var slow := false        # тек жай жүру (қолы бос емес)
var hush := 0.0          # балапанды сипау, 0..1
var lamp: Node3D         # қолындағы шамшырақ
var egg: Node3D          # қойнындағы жұмыртқа
var low := 0.0
var touch = null         # қол тигізетін нүкте
var touch_k := 0.0
var stuck := 0.0         # жүргісі келіп, жүре алмай тұрған уақыт

func _init(game) -> void:
	g = game
	var felt := Color("4f1d1b") if g.old else Color("3b352e")
	var under := Color("6e5034") if g.old else Color("5c5142")
	rig = Rig.new("adventurer", 1.0, {
		"Adventurer_Body/Skin": [Color("33241d")], "Green": [felt], "LightGreen": [under],
		"Skin": [Color("c08a66")], "Hair": [Color("6d6259")], "Eyebrows": [Color("574c44")], "Brown": [Color("2a2530")], "Brown2": [Color("1f1b25")],
		"Black": [Color("2b1d17")], "Grey": [Color("4a3324")]}, ["Backpack"])
	add_child(rig)
	if not g.old:
		for m in rig.mats:
			m.set_shader_parameter("rim", 0.1)
	var cloth := Kit.mat(felt, 0.0, 0.25)
	var trim := Kit.mat(Color("8f672f") if g.old else Color("6f5f45"), 0.03 if g.old else 0.0, 0.3)
	var wood := Kit.mat(Color("5e3b22"), 0.0, 0.3)
	var skin := Kit.mat(Color("33241d"), 0.0, 0.3)
	Garb.hat(rig, cloth, Garb.fur())
	Garb.collar(rig, Garb.fur())
	Kit.part(rig.hold("Chest"), Kit.tube([Vector3(0.15, 0.13, 0.09), Vector3(0.02, -0.08, 0.15), Vector3(-0.15, -0.3, 0.1)], 0.02, 0.02, 5), skin)
	coat = Garb.coat(rig, cloth, trim, skin)
	# Қорамсақ
	back = rig.hold("Chest")
	var q := Kit.pivot(back, Vector3(-0.07, 0.0, -0.17), Vector3(8, 0, 28))
	Kit.part(q, Kit.cone(0.065, 0.05, 0.5, 10), skin)
	Kit.part(q, Kit.cone(0.069, 0.069, 0.04, 10), trim, Vector3(0, 0.2, 0))
	for i in 6:
		Kit.part(q, Kit.cone(0.006, 0.006, 0.3, 4), wood, Vector3(0.028 * cos(i * 1.1), 0.25, 0.028 * sin(i * 1.1)))
		Kit.part(q, Kit.box(0.035, 0.09, 0.004), Kit.mat(Color("d8c8b0")), Vector3(0.028 * cos(i * 1.1), 0.36, 0.028 * sin(i * 1.1)), Vector3(0, i * 50, 0))
	bow = Kit.pivot(self)
	Kit.part(bow, Kit.tube([Vector3(0, 0.6, -0.14), Vector3(0, 0.52, 0.0), Vector3(0, 0.3, 0.09), Vector3(0, 0.1, 0.02), Vector3(0, 0, 0), Vector3(0, -0.1, 0.02), Vector3(0, -0.3, 0.09), Vector3(0, -0.52, 0.0), Vector3(0, -0.6, -0.14)], 0.019, 0.019, 8), wood)
	Kit.part(bow, Kit.cone(0.026, 0.026, 0.13, 8), skin)
	for s in [-1, 1]:
		Kit.part(bow, Kit.cone(0.024, 0.024, 0.03, 8), trim, Vector3(0, 0.3 * s, 0.09))
		strings.append(Kit.part(bow, Kit.box(0.005, 1, 0.005), Kit.mat(Color("e8dcc0"), 0.4)))
	arrow = Kit.pivot(bow)
	Kit.part(arrow, Kit.cone(0.009, 0.009, 0.74, 5), wood, Vector3(0, 0, 0.36), Vector3(90, 0, 0))
	Kit.part(arrow, Kit.cone(0, 0.026, 0.08, 4), Kit.mat(Color("ffd9a0"), 1.6), Vector3(0, 0, 0.76), Vector3(90, 0, 0))
	arm_b = rig.arm("UpperArm.L", "LowerArm.L", "Wrist.L", Vector3.DOWN)
	arm_s = rig.arm("UpperArm.R", "LowerArm.R", "Wrist.R", Vector3.DOWN)

func _ready() -> void:
	rig.play("Idle_Neutral")
	# Модельдің сол қолы қай жақта тұрғанын өзінен білеміз
	side = signf((rig._rel(rig.skel) * rig.skel.get_bone_global_rest(rig.bone("Wrist.L"))).origin.x)

## move: әлем кеңістігіндегі бағыт (ұзындығы 0..1).
func tick(dt: float, move: Vector3, run: bool, aiming: bool, look: Vector3) -> void:
	safe = maxf(safe - dt, 0)
	rest = maxf(rest - dt, 0)
	aim_dir = look.normalized()
	if mount:
		_ride(dt)
		return
	if down:
		move = Vector3.ZERO
		aiming = false
	if slow:
		run = false
	var speed := 2.1 if aiming else (5.8 if run or g.fighting else 2.6)
	var want := move * speed
	if roll > 0:
		roll -= dt
		want = roll_dir * 9.5
	vel = vel.lerp(want, 1.0 - exp(-13.0 * dt))
	var step := vel * dt
	var was := global_position
	for part: Vector3 in [Vector3(step.x, 0, 0), Vector3(0, 0, step.z)]:
		if g.world.clear_at(global_position + part) or not g.world.clear_at(global_position):
			global_position += part
		elif stuck > 1.0 and g.world is Land and g.world.open_at(global_position + part):
			global_position += part * 0.6     # тастардың арасына қысылып қалса, сығылып шығады
	if move.length() > 0.5 and Kit.flat(global_position - was).length() < 0.2 * dt:
		stuck += dt
	elif g.world.clear_at(global_position):
		stuck = maxf(stuck - dt * 2.0, 0.0)
	global_position.y = lerpf(global_position.y, g.world.height(global_position), 1.0 - exp(-18.0 * dt))
	draw = minf(draw + dt / 0.65, 1.0) if aiming and rest <= 0 and roll <= 0 else 0.0
	if roll > 0:
		Kit.face(self, roll_dir, dt, 25)
	elif aiming:
		Kit.face(self, Kit.flat(aim_dir).rotated(Vector3.UP, -0.9 * side), dt, 16)
	else:
		Kit.face(self, move, dt, 10)
	_animate(dt, aiming and roll <= 0)

func _animate(dt: float, aiming: bool) -> void:
	var sp := Kit.flat(vel).length()
	if roll > 0:
		rig.play("Roll", 2.3, 0.05)
	elif safe > 0.75:
		rig.play("HitRecieve", 1.3, 0.06)
	elif sp > 3.6:
		rig.play("Run", sp / 5.6, 0.16)
	elif sp > 0.35:
		rig.play("Walk", sp / 1.7, 0.18)
	else:
		rig.play("Idle_Neutral", 1.0, 0.25)
	if touch == null:
		touch_k = 0.0
	low = lerpf(low, 1.0 if down else 0.0, 1.0 - exp(-5.0 * dt))
	rig.rotation.x = low * 1.42
	rig.position = Vector3(0, low * 0.2, -low * 0.75)
	if low > 0.01:
		rig.pose.turns[rig.bone("Head")] = Quaternion.from_euler(Vector3(-low * 1.05, 0, 0))
	else:
		rig.pose.turns.erase(rig.bone("Head"))
	stride += sp * dt
	if stride > (1.15 if sp > 3.6 else 0.72) and roll <= 0:
		stride = 0
		g.sfx("step", 0.9 + randf() * 0.25)
		g.footprint(global_position, rotation.y)
		g.part.step(global_position, sp)
	var k := 1.0 - exp(-14.0 * dt)
	arm_b.amount = lerpf(arm_b.amount, 1.0 if aiming else 0.0, k)
	arm_s.amount = lerpf(arm_s.amount, 1.0 if aiming and draw > 0 else 0.0, k)
	if not aiming and (touch != null or hush > 0.01 or (lamp and lamp.visible) or (egg and egg.visible)):
		_busy(dt)
		Garb.sway(coat, sp, g.time, k)
		return
	var chest := global_position + Vector3(0, 1.42, 0)
	var grip := chest + aim_dir * 0.6
	arm_b.goal = grip
	arm_b.pole = Vector3.DOWN
	var nock := grip - aim_dir * (0.14 + draw * 0.46)
	arm_s.goal = nock - aim_dir * 0.06
	arm_s.pole = Vector3(0, 0.25, 0) - aim_dir
	# Садақ: көздегенде қолда, әйтпесе арқада
	if arm_b.amount > 0.35:
		bow.visible = true
		bow.global_transform = Transform3D(Basis.looking_at(-aim_dir, Vector3.UP), rig.tip("Wrist.L") + aim_dir * 0.07)
	else:
		bow.global_transform = back.global_transform.orthonormalized() * Transform3D(Basis.from_euler(Vector3(0, PI, 0.55)), Vector3(0.05, -0.02, -0.24))
	arrow.visible = aiming and draw > 0.02
	var pull := -0.14 - draw * 0.46 if aiming and draw > 0 else -0.14
	arrow.position.z = pull
	for i in 2:
		var top := Vector3(0, 0.6 * (1 if i else -1), -0.14)
		var mid := Vector3(0, 0, pull)
		strings[i].position = (top + mid) / 2.0
		strings[i].scale.y = top.distance_to(mid)
		strings[i].rotation.x = atan2(top.z - mid.z, top.y - mid.y)
	Garb.sway(coat, sp, g.time, k)

func dodge(dir: Vector3) -> void:
	if mount:
		return
	if roll > 0 or rest > 0.25:
		return
	roll = 0.45
	safe = maxf(safe, 0.5)
	roll_dir = dir.normalized() if dir.length() > 0.1 else -global_basis.z
	g.sfx("dodge")

func hurt(from: Vector3) -> void:
	if safe > 0 or hp <= 0:
		return
	hp -= 1
	safe = 1.1
	vel += Kit.flat(global_position - from).normalized() * 9.0
	g.sfx("hurt")
	g.shake = 0.5
	g.ui.hurt(hp)

## Қолы бос емес: шамшырақ көтеру, жұмыртқа ұстау, балапанды сипау.
func _busy(_dt: float) -> void:
	var fwd := global_basis.z
	var right := -global_basis.x * side
	var at := global_position
	arrow.visible = false
	bow.global_transform = back.global_transform.orthonormalized() * Transform3D(Basis.from_euler(Vector3(0, PI, 0.55)), Vector3(0.05, -0.02, -0.24))
	if touch != null:
		touch_k = lerpf(touch_k, 1.0, 1.0 - exp(-2.6 * _dt))
		arm_s.amount = touch_k
		arm_s.goal = touch
		arm_s.pole = Vector3.DOWN
	elif hush > 0.01 and g.dragon.visible:
		arm_s.amount = hush
		arm_s.goal = g.dragon.face_at() + Vector3(0, 0.12, 0)
		arm_s.pole = Vector3.DOWN
	elif egg and egg.visible:
		arm_b.amount = 0.9
		arm_s.amount = 0.9
		arm_b.goal = at + Vector3(0, 1.08, 0) + fwd * 0.33 - right * 0.13
		arm_s.goal = at + Vector3(0, 1.02, 0) + fwd * 0.33 + right * 0.13
		arm_b.pole = Vector3.DOWN - right
		arm_s.pole = Vector3.DOWN + right
	elif lamp and lamp.visible:
		arm_b.amount = 0.85
		arm_b.goal = at + Vector3(0, 1.32, 0) + fwd * 0.45 - right * 0.28
		arm_b.pole = Vector3.DOWN - right * 0.5
		lamp.global_position = rig.tip("Wrist.L") + fwd * 0.06 - Vector3(0, 0.04, 0)

## Пырақтың үстінде.
func _ride(dt: float) -> void:
	vel = Vector3.ZERO
	draw = 0.0
	global_transform = Transform3D(mount.global_basis.orthonormalized(), mount.global_position)
	rig.play("Idle_Neutral", 1.0, 0.2)
	rig.rotation.x = 0.12
	rig.position = Vector3(0, -0.92 if not sitting else -0.86, 0)
	for s: String in ["L", "R"]:
		var q := side * (1.0 if s == "L" else -1.0)
		rig.pose.turns[rig.bone("UpperLeg." + s)] = Quaternion.from_euler(Vector3(-1.05 if not sitting else -1.42, 0, q * (0.62 if not sitting else 0.16)))
		rig.pose.turns[rig.bone("LowerLeg." + s)] = Quaternion.from_euler(Vector3(1.15 if not sitting else 1.35, 0, -q * (0.25 if not sitting else 0.05)))
	var fwd := global_basis.z
	for a in [arm_b, arm_s]:
		a.amount = lerpf(a.amount, 1.0, 1.0 - exp(-6.0 * dt))
		a.pole = Vector3.DOWN
	var out := global_basis.x * side * 0.1
	arm_b.goal = global_position + fwd * 0.52 + global_basis.y * 0.3 + out
	arm_s.goal = global_position + fwd * 0.52 + global_basis.y * 0.3 - out
	arrow.visible = false
	bow.global_transform = back.global_transform.orthonormalized() * Transform3D(Basis.from_euler(Vector3(0, PI, 0.55)), Vector3(0.05, -0.02, -0.24))
	Garb.sway(coat, 6.0, g.time, 1.0 - exp(-8.0 * dt))

## От басында отыру.
var sitting := false
func seat_at(p: Vector3, face_to: Vector3) -> void:
	mount = Kit.pivot(g.world, p)
	mount.rotation.y = atan2(face_to.x - p.x, face_to.z - p.z)
	sitting = true

func dismount() -> void:
	mount = null
	sitting = false
	rig.rotation.x = 0
	rig.position = Vector3.ZERO
	rotation = Vector3(0, rotation.y, 0)
	for s: String in ["UpperLeg.L", "LowerLeg.L", "UpperLeg.R", "LowerLeg.R"]:
		rig.pose.turns.erase(rig.bone(s))
