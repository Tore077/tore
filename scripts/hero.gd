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

func _init(game) -> void:
	g = game
	rig = Rig.new("adventurer", 1.0, {
		"Adventurer_Body/Skin": [Color("33241d")], "Green": [Color("4f1d1b")], "LightGreen": [Color("6e5034")],
		"Skin": [Color("c08a66")], "Hair": [Color("6d6259")], "Eyebrows": [Color("574c44")], "Brown": [Color("2a2530")], "Brown2": [Color("1f1b25")],
		"Black": [Color("2b1d17")], "Grey": [Color("4a3324")]}, ["Backpack"])
	add_child(rig)
	var cloth := Kit.mat(Color("4f1d1b"), 0.0, 0.25)
	var trim := Kit.mat(Color("8f672f"), 0.03, 0.3)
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
	var speed := 2.1 if aiming else (5.8 if run or g.fighting else 2.6)
	var want := move * speed
	if roll > 0:
		roll -= dt
		want = roll_dir * 9.5
	vel = vel.lerp(want, 1.0 - exp(-13.0 * dt))
	var step := vel * dt
	for part: Vector3 in [Vector3(step.x, 0, 0), Vector3(0, 0, step.z)]:
		if g.world.clear_at(global_position + part) or not g.world.clear_at(global_position):
			global_position += part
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
	stride += sp * dt
	if stride > (1.15 if sp > 3.6 else 0.72) and roll <= 0:
		stride = 0
		g.sfx("step", 0.9 + randf() * 0.25)
		g.footprint(global_position, rotation.y)
	var k := 1.0 - exp(-14.0 * dt)
	arm_b.amount = lerpf(arm_b.amount, 1.0 if aiming else 0.0, k)
	arm_s.amount = lerpf(arm_s.amount, 1.0 if aiming and draw > 0 else 0.0, k)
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
