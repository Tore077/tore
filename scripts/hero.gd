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
var walk := 0.0
var body: Node3D
var legs := []
var arm_l: Node3D
var arm_r: Node3D
var cape: Node3D
var arrow: Node3D
var strings := []

func _init(game) -> void:
	g = game
	var coat := Kit.mat(Color("7a2f2a"), 0.0, 0.6)
	var trim := Kit.mat(Color("d9a24e"), 0.15, 0.6)
	var fur := Kit.mat(Color("4a3527"), 0.0, 1.0)
	var skin := Kit.mat(Color("d6a27c"), 0.0, 0.4)
	var dark := Kit.mat(Color("2a2230"), 0.0, 0.6)
	var wood := Kit.mat(Color("8a5a32"), 0.0, 0.5)
	body = Kit.pivot(self)
	for s in [-1, 1]:
		var leg := Kit.pivot(body, Vector3(0.14 * s, 0.75, 0))
		Kit.part(leg, Kit.cone(0.12, 0.1, 0.55), dark, Vector3(0, -0.27, 0))
		Kit.part(leg, Kit.box(0.19, 0.24, 0.34), fur, Vector3(0, -0.62, 0.05))
		legs.append(leg)
	Kit.part(body, Kit.cone(0.27, 0.45, 0.8, 12), coat, Vector3(0, 0.78, 0), Vector3.ZERO, Vector3(1, 1, 0.8))
	Kit.part(body, Kit.cone(0.455, 0.475, 0.08, 12), trim, Vector3(0, 0.42, 0), Vector3.ZERO, Vector3(1, 1, 0.8))
	Kit.part(body, Kit.cone(0.24, 0.29, 0.52, 12), coat, Vector3(0, 1.24, 0), Vector3.ZERO, Vector3(1.12, 1, 0.8))
	Kit.part(body, Kit.cone(0.3, 0.31, 0.1, 12), trim, Vector3(0, 1.02, 0), Vector3.ZERO, Vector3(1.05, 1, 0.85))
	Kit.part(body, Kit.box(0.07, 0.95, 0.03), trim, Vector3(0, 0.95, 0.29), Vector3(-8, 0, 0))
	Kit.part(body, Kit.ball(0.27), fur, Vector3(0, 1.47, -0.01), Vector3.ZERO, Vector3(1.15, 0.42, 0.95))
	Kit.part(body, Kit.ball(0.175), skin, Vector3(0, 1.66, 0.02), Vector3.ZERO, Vector3(0.95, 1.1, 1))
	Kit.part(body, Kit.cone(0.02, 0.045, 0.1, 5), skin, Vector3(0, 1.65, 0.2), Vector3(70, 0, 0))
	for s in [-1, 1]:
		Kit.part(body, Kit.ball(0.024, 8, 4), dark, Vector3(0.065 * s, 1.69, 0.175))
		Kit.part(body, Kit.tube([Vector3(0, 1.6, 0.2), Vector3(0.07 * s, 1.585, 0.18), Vector3(0.12 * s, 1.55, 0.14)], 0.03, 0.006, 5), dark)
		Kit.part(body, Kit.ball(0.1, 8, 6), fur, Vector3(0.17 * s, 1.63, -0.02), Vector3.ZERO, Vector3(0.6, 1.5, 1))
	Kit.part(body, Kit.ball(0.215, 12, 6), fur, Vector3(0, 1.8, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
	Kit.part(body, Kit.cone(0.03, 0.19, 0.24, 8), coat, Vector3(0, 1.93, 0))
	cape = Kit.pivot(body, Vector3(0, 1.42, -0.2))
	Kit.part(cape, Kit.tris([Vector3(-0.26, 0, 0), Vector3(0.26, 0, 0), Vector3(-0.4, -0.95, -0.12), Vector3(0.26, 0, 0), Vector3(0.4, -0.95, -0.12), Vector3(-0.4, -0.95, -0.12)]), Kit.mat(Color("33293f"), 0.0, 1.0))
	Kit.part(cape, Kit.cone(0.09, 0.07, 0.6, 8), wood, Vector3(0.16, -0.2, -0.12), Vector3(0, 0, -24))
	for i in 4:
		Kit.part(cape, Kit.box(0.02, 0.18, 0.05), trim, Vector3(0.26 + 0.03 * (i % 2), 0.14, -0.15 + 0.03 * i), Vector3(0, 0, -24))
	arm_l = _arm(-1, coat, skin)
	arm_r = _arm(1, coat, skin)
	# Садақ сол қолда
	var bow := Kit.pivot(arm_l, Vector3(0, -0.56, 0.02), Vector3(90, 0, 0))
	Kit.part(bow, Kit.tube([Vector3(0, 0.62, -0.1), Vector3(0, 0.5, 0.06), Vector3(0, 0.25, 0.16), Vector3(0, 0, 0.1), Vector3(0, -0.25, 0.16), Vector3(0, -0.5, 0.06), Vector3(0, -0.62, -0.1)], 0.022, 0.022, 6), wood)
	for s in [-1, 1]:
		strings.append(Kit.part(bow, Kit.box(0.008, 1, 0.008), Kit.mat(Color("e8dcc0"), 0.3)))
	arrow = Kit.pivot(bow)
	Kit.part(arrow, Kit.cone(0.012, 0.012, 0.75, 5), wood, Vector3(0, 0, 0.3), Vector3(90, 0, 0))
	Kit.part(arrow, Kit.cone(0, 0.035, 0.1, 4), Kit.mat(Color("ffd9a0"), 1.2), Vector3(0, 0, 0.72), Vector3(90, 0, 0))

func _arm(s: int, coat: Material, skin: Material) -> Node3D:
	var a := Kit.pivot(body, Vector3(0.3 * s, 1.42, 0))
	Kit.part(a, Kit.cone(0.1, 0.13, 0.48, 8), coat, Vector3(0, -0.24, 0))
	Kit.part(a, Kit.ball(0.07, 8, 5), skin, Vector3(0, -0.54, 0))
	return a

## move: әлем кеңістігіндегі бағыт (ұзындығы 0..1).
func tick(dt: float, move: Vector3, run: bool, aiming: bool, aim_dir: Vector3) -> void:
	safe = maxf(safe - dt, 0)
	rest = maxf(rest - dt, 0)
	var speed := 2.4 if aiming else (6.2 if run or g.fighting else 3.6)
	var want := move * speed
	if roll > 0:
		roll -= dt
		want = roll_dir * 10.5
		body.rotation.x = (1.0 - roll / 0.42) * TAU
		body.position.y = -sin((1.0 - roll / 0.42) * PI) * 0.1
		body.position.y += 0.9 * (1.0 - cos(body.rotation.x))
		if roll <= 0:
			body.rotation.x = 0
			body.position.y = 0
	vel = vel.lerp(want, 1.0 - exp(-14.0 * dt))
	var step := vel * dt
	for part: Vector3 in [Vector3(step.x, 0, 0), Vector3(0, 0, step.z)]:
		if g.world.clear_at(global_position + part):
			global_position += part
	global_position.y = lerpf(global_position.y, g.world.height(global_position), 1.0 - exp(-18.0 * dt))
	draw = minf(draw + dt / 0.65, 1.0) if aiming and rest <= 0 and roll <= 0 else 0.0
	if roll > 0:
		Kit.face(self, roll_dir, dt, 25)
	elif aiming:
		Kit.face(self, aim_dir, dt, 18)
	else:
		Kit.face(self, move, dt, 11)
	pose(dt, aiming and roll <= 0)

func pose(dt: float, aiming: bool) -> void:
	var sp := Kit.flat(vel).length()
	var before := walk
	walk += sp * dt * 2.3
	if sp > 0.6 and roll <= 0 and int(before / PI) != int(walk / PI):
		g.sfx("step", 0.9 + randf() * 0.25)
	var sw := sin(walk) * minf(sp / 4.0, 1.0)
	legs[0].rotation.x = sw * 0.8
	legs[1].rotation.x = -sw * 0.8
	var k := 1.0 - exp(-14.0 * dt)
	var breathe := sin(g.time * 2.0) * 0.03
	arm_l.rotation.x = lerpf(arm_l.rotation.x, -1.5 if aiming else -sw * 0.6 + breathe, k)
	arm_l.rotation.y = lerpf(arm_l.rotation.y, 0.25 if aiming else 0.0, k)
	arm_r.rotation.x = lerpf(arm_r.rotation.x, -1.35 + draw * 0.1 if aiming else sw * 0.6 + breathe, k)
	arm_r.rotation.y = lerpf(arm_r.rotation.y, -0.75 if aiming else 0.0, k)
	arm_l.rotation.z = lerpf(arm_l.rotation.z, 0.0 if aiming else -0.14, k)
	arm_r.rotation.z = lerpf(arm_r.rotation.z, 0.0 if aiming else 0.14, k)
	cape.rotation.x = lerpf(cape.rotation.x, minf(sp * 0.11, 0.8) + sin(g.time * 5.0) * 0.05 + 0.05, k)
	arrow.visible = aiming and draw > 0.0
	var pull := -0.1 - draw * 0.42
	arrow.position.z = pull
	for i in 2:
		var top := Vector3(0, 0.62 * (1 if i else -1), -0.1)
		var mid := Vector3(0, 0, pull)
		strings[i].position = (top + mid) / 2.0
		strings[i].scale.y = top.distance_to(mid)
		strings[i].rotation.x = atan2(top.z - mid.z, top.y - mid.y)

func dodge(dir: Vector3) -> void:
	if roll > 0 or rest > 0.25:
		return
	roll = 0.42
	safe = maxf(safe, 0.46)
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
