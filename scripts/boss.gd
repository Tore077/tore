class_name Boss extends Node3D
## Жезтырнақ. Әр шабуылдың алдында белгі береді: дәл сол кезде от немесе жалтару керек.

const MAX_HP := 270.0
var g
var hp := MAX_HP
var state := "sleep"
var t := 0.0
var last := ""
var body: Node3D
var arms := []
var hair: Node3D
var mats := []
var claw_mat: ShaderMaterial
var lunge := Vector3.ZERO
var mark: MeshInstance3D
var shards := []
var rings := []
var helped := false

func _init(game) -> void:
	g = game
	var dress := Kit.mat(Color("232a4d"), 0.05, 0.9)
	var hem := Kit.mat(Color("3d4a80"), 0.1, 0.9)
	var skin := Kit.mat(Color("b9c4c9"), 0.12, 0.3)
	var black := Kit.mat(Color("0c0d18"), 0.0, 0.8)
	var brass := Kit.mat(Color("e08a48"), 0.55, 0.6)
	body = Kit.pivot(self)
	Kit.part(body, Kit.cone(0.24, 0.85, 1.5, 11), dress, Vector3(0, 0.75, 0))
	Kit.part(body, Kit.cone(0.72, 0.88, 0.25, 11), hem, Vector3(0, 0.13, 0))
	for i in 9:
		var a := TAU * i / 9.0
		Kit.part(body, Kit.cone(0, 0.2, 0.5, 4), dress, Vector3(cos(a) * 0.72, 0.0, sin(a) * 0.72), Vector3(180, 0, 0))
	Kit.part(body, Kit.cone(0.3, 0.22, 0.65, 10), dress, Vector3(0, 1.8, 0), Vector3.ZERO, Vector3(1.1, 1, 0.75))
	Kit.part(body, Kit.cone(0.25, 0.27, 0.12, 10), brass, Vector3(0, 1.48, 0))
	for i in 3:
		Kit.part(body, Kit.cone(0.09 - i * 0.015, 0.09 - i * 0.015, 0.03, 10), brass, Vector3(0, 2.0 - i * 0.17, 0.23), Vector3(90, 0, 0))
	Kit.part(body, Kit.cone(0.08, 0.1, 0.25, 8), skin, Vector3(0, 2.2, 0))
	Kit.part(body, Kit.ball(0.2, 14, 9), skin, Vector3(0, 2.45, 0.03), Vector3.ZERO, Vector3(0.88, 1.25, 0.95))
	Kit.part(body, Kit.cone(0.012, 0.035, 0.15, 5), skin, Vector3(0, 2.44, 0.215), Vector3(14, 0, 0))
	Kit.part(body, Kit.ball(0.05, 10, 5), Kit.mat(Color("7c1f2c"), 0.25, 0.3), Vector3(0, 2.32, 0.185), Vector3.ZERO, Vector3(1.1, 0.34, 0.6))
	for s in [-1, 1]:
		Kit.part(body, Kit.ball(0.066, 10, 6), Kit.mat(Color("2a1626"), 0.0, 0.2), Vector3(0.078 * s, 2.475, 0.165), Vector3(0, 0, 14 * s), Vector3(1.15, 0.85, 0.7))
		Kit.part(body, Kit.ball(0.032, 8, 5), Kit.mat(Color("ffb648"), 5.0, 0.0), Vector3(0.078 * s, 2.475, 0.205), Vector3(0, 0, 18 * s), Vector3(1.35, 0.6, 0.6))
		Kit.part(body, Kit.tube([Vector3(0.02 * s, 2.52, 0.215), Vector3(0.08 * s, 2.565, 0.205), Vector3(0.145 * s, 2.59, 0.15)], 0.013, 0.004, 5), black)
		# Самай шашы мен жез салпыншақтар
		for i in 4:
			Kit.part(body, Kit.tube([Vector3(0.1 * s + i * 0.03 * s, 2.64, 0.1 - i * 0.06), Vector3(0.21 * s + i * 0.02 * s, 2.45, 0.1 - i * 0.07), Vector3(0.24 * s + i * 0.05 * s, 2.0, 0.1 - i * 0.09), Vector3(0.3 * s + i * 0.06 * s, 1.35 - i * 0.12, 0.02 - i * 0.12)], 0.075, 0.012, 6), black)
		for i in 5:
			Kit.part(body, Kit.ball(0.026 + 0.004 * i, 7, 4), brass, Vector3(0.225 * s, 2.6 - i * 0.085, 0.14))
	# Бас киім: жез тәж
	Kit.part(body, Kit.cone(0.22, 0.24, 0.1, 10), brass, Vector3(0, 2.66, 0))
	Kit.part(body, Kit.cone(0.04, 0.21, 0.62, 10), dress, Vector3(0, 3.0, 0))
	Kit.part(body, Kit.ball(0.06, 8, 5), brass, Vector3(0, 3.33, 0))
	hair = Kit.pivot(body, Vector3(0, 2.6, -0.08))
	for i in 11:
		var x := (i - 5) * 0.06
		Kit.part(hair, Kit.tube([Vector3(x, 0, 0), Vector3(x * 1.7, -0.6, -0.16), Vector3(x * 2.3, -1.3 - (i % 3) * 0.15, -0.2 - (i % 2) * 0.12)], 0.08, 0.015, 5), black)
	for i in 7:
		var a := (i - 3) * 0.33
		Kit.part(body, Kit.cone(0.02, 0.008, 0.09, 5), brass, Vector3(sin(a) * 0.235, 2.585, cos(a) * 0.235))
		Kit.part(body, Kit.ball(0.026, 7, 4), Kit.mat(Color("5fe0d0"), 1.3, 0.3), Vector3(sin(a) * 0.245, 2.67, cos(a) * 0.245))
	for i in 5:
		var a := (i - 2) * 0.42
		Kit.part(body, Kit.tube([Vector3(sin(a) * 0.21, 2.7, cos(a) * 0.21), Vector3(sin(a) * 0.24, 2.9, cos(a) * 0.22), Vector3(sin(a) * 0.3, 3.12 - absf(i - 2) * 0.09, cos(a) * 0.2)], 0.034, 0.006, 5), brass)
	for s in [-1, 1]:
		Kit.part(body, Kit.tube([Vector3(0.19 * s, 2.55, 0.05), Vector3(0.23 * s, 2.0, 0.2), Vector3(0.2 * s, 1.5, 0.3)], 0.05, 0.035, 6), black)
		Kit.part(body, Kit.ball(0.06, 8, 5), brass, Vector3(0.2 * s, 1.46, 0.3))
		var a := Kit.pivot(body, Vector3(0.32 * s, 2.02, 0))
		Kit.part(a, Kit.tube([Vector3.ZERO, Vector3(0.12 * s, -0.45, 0.05), Vector3(0.08 * s, -0.9, 0.22)], 0.12, 0.06, 7), dress)
		for f in 5:
			var fx := (f - 2) * 0.055
			Kit.part(a, Kit.tube([Vector3(0.08 * s + fx * 0.6, -0.9, 0.22), Vector3(0.08 * s + fx * 1.5, -1.15, 0.38), Vector3(0.08 * s + fx * 2.2, -1.5, 0.42), Vector3(0.08 * s + fx * 2.4, -1.75, 0.3)], 0.034, 0.004, 5), brass)
		arms.append(a)
	mats = Kit.own(self)
	for m in mats:
		if m.get_shader_parameter("tint") == Color("e08a48"):
			claw_mat = m
	Kit.lamp(self, Color("ff9a5c"), 0.7, 6, Vector3(0.9, 1.2, 1.2))
	mark = Kit.part(self, Kit.box(1.5, 0.03, 1.0), _warn())
	mark.top_level = true
	mark.visible = false

func _warn() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1, 0.3, 0.12, 0.5)
	return m

func begin() -> void:
	hp = MAX_HP
	helped = false
	body.rotation = Vector3.ZERO
	body.position = Vector3.ZERO
	go("stalk")

func go(s: String) -> void:
	state = s
	t = 0
	mark.visible = false
	glow(0.55)

func glow(v: float) -> void:
	claw_mat.set_shader_parameter("glow", v)

func angry() -> bool:
	return hp < MAX_HP * 0.5

func clear() -> void:
	for a in shards + rings:
		a.node.queue_free()
	shards.clear()
	rings.clear()
	mark.visible = false

func winding() -> bool:
	return state in ["lunge_w", "claws_w", "ring_w"]

func damage(n: float) -> void:
	if state in ["sleep", "down"]:
		return
	hp -= n * (1.7 if state == "stun" else 1.0)
	for m in mats:
		m.set_shader_parameter("flash", 0.8)
	create_tween().tween_method(_flash, 0.8, 0.0, 0.2)
	g.sfx("hit", 0.9 + randf() * 0.2)
	g.ui.boss(hp / MAX_HP)
	if hp <= 0:
		hp = 0
		clear()
		go("down")
		g.sfx("scream", 0.75)

func _flash(v: float) -> void:
	for m in mats:
		m.set_shader_parameter("flash", v)

func alive() -> bool:
	return visible and not state in ["sleep", "down"]

func center() -> Vector3:
	return global_position + Vector3(0, 1.6, 0)

func size() -> Vector2:
	return Vector2(0.8, 3.0)

func stun(sec: float) -> void:
	go("stun")
	t = -sec
	g.sfx("metal", 0.7)

func _process(dt: float) -> void:
	if not visible or not g.world:
		return
	var h: Hero = g.hero
	var to := Kit.flat(h.global_position - global_position)
	var dist := to.length()
	t += dt
	var fast := 1.35 if angry() else 1.0
	var move := Vector3.ZERO
	var lift := [0.35, 0.35]
	match state:
		"stalk":
			Kit.face(self, to, dt, 6)
			var side := to.normalized().cross(Vector3.UP) * sin(g.time * 0.7)
			move = (to.normalized() * (1.0 if dist > 5.0 else -0.5) + side) * 2.6 * fast
			if t > 1.15 / fast:
				var kinds := ["lunge", "claws"] + (["ring"] if angry() else [])
				kinds.erase(last)
				last = kinds.pick_random()
				go(last + "_w")
				g.sfx("metal", 1.0 if last == "lunge" else 1.3)
		"lunge_w":
			glow(1.0 + t * 5.0)
			lift = [1.5, 1.5]
			if t < 0.5 / fast:
				Kit.face(self, to, dt, 12)
				lunge = to.normalized()
			mark.visible = true
			mark.scale = Vector3(1, 1, 11)
			mark.global_position = global_position + lunge * 5.5 + Vector3(0, 0.08, 0)
			mark.rotation.y = atan2(lunge.x, lunge.z)
			if t > 0.85 / fast:
				go("lunge")
				g.sfx("scream", 1.5)
		"lunge":
			glow(4.0)
			lift = [2.6, 2.6]
			move = lunge * 27.0
			if dist < 1.7:
				h.hurt(global_position)
			if t > 0.4:
				go("rest")
		"claws_w":
			glow(1.0 + t * 5.0)
			lift = [2.7, 0.3]
			Kit.face(self, to, dt, 10)
			if t > 0.75 / fast:
				_throw(to.normalized(), 7 if angry() else 5)
				go("rest")
		"ring_w":
			glow(1.0 + t * 5.0)
			lift = [2.9, 2.9]
			if t > 0.95:
				_ring()
				go("rest")
		"rest":
			lift = [0.1, 0.1]
			if t > 0.75 / fast:
				go("stalk")
		"stun":
			lift = [0.1, 0.1]
			if t > 0:
				go("stalk")
	if move != Vector3.ZERO:
		var p := global_position + move * dt
		if g.world.clear_at(p) and g.world.in_arena(p):
			global_position = p
	global_position.y = g.world.height(global_position)
	_shots(dt, h)
	# Қалыбы
	var low := state in ["down", "stun"]
	var k := 1.0 - exp(-9.0 * dt)
	body.position.y = lerpf(body.position.y, -0.55 if state == "down" else (0.0 if low else 0.18 + sin(g.time * 2.2) * 0.08), k)
	body.rotation.x = lerpf(body.rotation.x, 0.45 if low else (0.5 if state == "lunge" else 0.06), k)
	body.rotation.z = sin(g.time * 14.0) * 0.05 if state == "stun" else 0.0
	hair.rotation.x = lerpf(hair.rotation.x, 0.9 if state == "lunge" else 0.12 + sin(g.time * 1.8) * 0.08, k)
	for i in 2:
		arms[i].rotation.x = lerpf(arms[i].rotation.x, -lift[i] + sin(g.time * 2.0 + i) * 0.06, k)
		arms[i].rotation.z = lerpf(arms[i].rotation.z, (0.28 if i else -0.28), k)

func _throw(dir: Vector3, n: int) -> void:
	g.sfx("dodge", 1.4)
	for i in n:
		var d := dir.rotated(Vector3.UP, (i - (n - 1) / 2.0) * 0.21)
		var s := Kit.pivot(g.world, global_position + Vector3(0, 1.0, 0) + d)
		s.rotation.y = atan2(d.x, d.z)
		Kit.part(s, Kit.tube([Vector3(0, 0, -0.4), Vector3(0, 0.1, 0), Vector3(0, 0, 0.5)], 0.09, 0.01, 6), Kit.mat(Color("ffa35c"), 2.5))
		shards.append({node = s, dir = d, age = 0.0})

func _ring() -> void:
	g.sfx("metal", 0.5)
	g.shake = 0.35
	var tm := TorusMesh.new()
	tm.inner_radius = 0.94
	tm.outer_radius = 1.0
	tm.rings = 48
	tm.ring_segments = 5
	rings.append({node = Kit.part(g.world, tm, Kit.mat(Color("ff9a50"), 2.5, 0.0), global_position + Vector3(0, 0.35, 0)), r = 1.0})

func _shots(dt: float, h: Hero) -> void:
	for s in shards.duplicate():
		s.age += dt
		s.node.global_position += s.dir * 13.0 * dt
		if Kit.flat(s.node.global_position - h.global_position).length() < 0.65:
			h.hurt(s.node.global_position - s.dir)
			s.age = 9
		if s.age > 2.2:
			s.node.queue_free()
			shards.erase(s)
	for r in rings.duplicate():
		r.r += 10.0 * dt
		r.node.scale = Vector3(r.r, 1.0 + r.r * 0.2, r.r)
		if absf(Kit.flat(h.global_position - r.node.global_position).length() - r.r) < 0.45:
			h.hurt(r.node.global_position)
		if r.r > 20:
			r.node.queue_free()
			rings.erase(r)
