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
var rig: Rig
var hair := []
var dress := []
var veils := []
var raise := [0.35, 0.35]
var mats := []
var claw_mat: ShaderMaterial
var lunge := Vector3.ZERO
var mark: MeshInstance3D
var shards := []
var rings := []
var helped := false

func _init(game) -> void:
	g = game
	var velvet := Color("1c1f45")
	body = Kit.pivot(self)
	rig = Rig.new("hooded_adventurer", 1.3, {"Black": [velvet, 0.03], "LightBrown": [Color("2b2350"), 0.03], "DarkBrown": [Color("8a4f2a"), 0.1, 0.8], "Metal": [Color("c97a3e"), 0.25, 1.0],
		"Gold": [Color("e08a48"), 0.5, 1.0], "Skin": [Color("b7c2d2"), 0.08], "White": [Color("e6ecff"), 0.22], "Brown": [Color("ffb040"), 4.0],
		"Medieval_Head/DarkBrown": [Color("15173a"), 0.02], "Medieval_Head/Black": [Color("0d0e22")]}, ["Sword"])
	body.add_child(rig)
	var brass := Kit.mat(Color("e08a48"), 0.55, 0.3).duplicate() as ShaderMaterial
	brass.set_shader_parameter("metal", 1.0)
	claw_mat = brass
	var trim := Kit.mat(Color("b8652f"), 0.3, 0.3)
	var cloth := Kit.mat(velvet, 0.03, 0.2)
	var white := Kit.mat(Color("dfe7ff"), 0.2, 0.3)
	# Саусақтың ұшынан шыққан жез тырнақтар
	for s: String in ["L", "R"]:
		var w := (rig._rel(rig.skel) * rig.skel.get_bone_global_rest(rig.bone("Wrist." + s))).origin
		for f: String in ["Index4.", "Middle4.", "Ring4.", "Pinky4.", "Thumb3."]:
			var h := rig.hold(f + s)
			var o := (rig._rel(rig.skel) * rig.skel.get_bone_global_rest(rig.bone(f + s))).origin
			var d := (o - w).normalized()
			var long := 0.46 if f != "Thumb3." else 0.28
			Kit.part(h, Kit.tube([-d * 0.03, d * long * 0.45 + Vector3(0, 0.02, 0), d * long + Vector3(0, -0.06, 0)], 0.017, 0.002, 6), brass)
	# Тәж
	var head := rig.hold("Head")
	for i in 9:
		var a := (i - 4) * 0.34
		var tall: float = [0.12, 0.17, 0.2, 0.27, 0.36, 0.27, 0.2, 0.17, 0.12][i]
		var out := Vector3(sin(a), 0, cos(a))
		Kit.part(head, Kit.tube([out * 0.14 + Vector3(0, 0.2, -0.02), out * 0.165 + Vector3(0, 0.2 + tall * 0.5, -0.02), out * (0.15 + tall * 0.16) + Vector3(0, 0.2 + tall, -0.03)], 0.016, 0.002, 5), brass)
		if i % 2 == 0:
			Kit.part(head, Kit.ball(0.014, 8, 5), Kit.mat(Color("6ff0e0"), 2.6, 0.0), out * 0.155 + Vector3(0, 0.215, -0.01))
	Kit.part(head, Kit.tube(range(13).map(func(i: int): return Vector3(sin((i - 6) * 0.26) * 0.143, 0.2, cos((i - 6) * 0.26) * 0.143 - 0.02)), 0.014, 0.014, 6), brass)
	for s in [-1, 1]:
		for i in 5:
			Kit.part(head, Kit.ball(0.012 + 0.0015 * i, 7, 4), brass, Vector3(0.135 * s, 0.17 - i * 0.042, 0.055))
		# Ұзын ақ шаш
		for i in 4:
			hair.append(Kit.pivot(head, Vector3((0.05 + i * 0.022) * s, 0.05, 0.075 - i * 0.03)))
			Kit.part(hair[-1], Kit.tube([Vector3.ZERO, Vector3(0.03 * s, -0.22, 0.05), Vector3(0.05 * s, -0.5, 0.05), Vector3(0.03 * s, -0.78 - 0.06 * (i % 3), 0.02)], 0.03, 0.004, 6), white)
	# Көйлектің етегі мен ұшқан перделер
	var hips := rig.hold("Hips")
	dress = Kit.drape(hips, 14, 0.15, 0.62, 1.12, cloth, trim)
	Kit.part(hips, Kit.cone(0.17, 0.2, 0.1, 16), brass, Vector3(0, 0.06, 0), Vector3.ZERO, Vector3(1, 1, 0.8))
	var chest := rig.hold("Chest")
	for i in 5:
		veils.append(Kit.pivot(chest, Vector3((i - 2) * 0.07, 0.1, -0.12)))
		var w := 0.09
		var l := 1.25 + 0.2 * (i % 2)
		Kit.part(veils[-1], Kit.tris([Vector3(-w, 0, 0), Vector3(w, 0, 0), Vector3(-w * 1.5, -l * 0.5, -0.12), Vector3(w, 0, 0), Vector3(w * 1.5, -l * 0.5, -0.12), Vector3(-w * 1.5, -l * 0.5, -0.12), Vector3(-w * 1.5, -l * 0.5, -0.12), Vector3(w * 1.5, -l * 0.5, -0.12), Vector3(0, -l, -0.3)]), Kit.mat(Color("343a78"), 0.06, 0.2))
	arms = [rig.arm("UpperArm.R", "LowerArm.R", "Wrist.R", Vector3.BACK), rig.arm("UpperArm.L", "LowerArm.L", "Wrist.L", Vector3.BACK)]
	mats = rig.mats + [brass]
	for m in rig.mats:
		m.set_shader_parameter("rim", 1.0)
		m.set_shader_parameter("rim_tint", Color("ff9a7a"))
	Kit.lamp(self, Color("ff9a5c"), 1.9, 7, Vector3(0.9, 1.5, 1.4))
	Kit.sparks(self, Color(1.0, 0.62, 0.35, 0.9), 26, 1.8, 0.018, {speed = 0.7, radius = 0.6, pos = Vector3(0, 0.8, 0)})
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
	return global_position + Vector3(0, 1.5, 0)

func size() -> Vector2:
	return Vector2(0.85, 2.9)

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
	body.position.y = lerpf(body.position.y, -0.72 if state == "down" else (0.0 if low else 0.18 + sin(g.time * 2.2) * 0.08), k)
	body.rotation.x = lerpf(body.rotation.x, 0.24 if low else (0.45 if state == "lunge" else 0.06), k)
	body.rotation.z = sin(g.time * 14.0) * 0.05 if state == "stun" else 0.0
	rig.play("Idle_Sword" if state != "sleep" else "Idle", 1.0 if not low else 0.5, 0.3)
	var rush := 1.0 if state == "lunge" else 0.0
	for i in 2:
		raise[i] = lerpf(raise[i], lift[i] + sin(g.time * 2.0 + i) * 0.06, k)
		var s := -1.0 if i == 0 else 1.0
		var l: float = raise[i]
		var out := 0.3 + 0.3 * sin(minf(l, PI))
		arms[i].amount = 0.92
		arms[i].goal = body.to_global(Vector3(s * out, 1.86 - cos(l) * 0.68, 0.12 + sin(l) * 0.6)) if not low else global_transform * Vector3(s * 0.42, 0.16, 0.75)
		arms[i].pole = body.global_basis * Vector3(s * 0.8, -0.3, -0.6)
	rig.pose.turns[rig.bone("Head")] = Quaternion.from_euler(Vector3(0.12 if low else -0.05, 0, sin(g.time * 1.1) * 0.08))
	for i in hair.size():
		hair[i].rotation.x = 0.12 + rush * 0.9 + sin(g.time * 2.1 + i * 0.8) * 0.1
		hair[i].rotation.z = sin(g.time * 1.4 + i) * 0.07
	for i in dress.size():
		dress[i].rotation.x = sin(g.time * 2.4 + i * 1.1) * 0.07 + (0.35 * maxf(-cos(dress[i].rotation.y), 0) * -1.0 * rush) - (0.32 if low else 0.0)
	for i in veils.size():
		veils[i].rotation.x = 0.25 + rush * 0.8 + sin(g.time * 1.7 + i * 1.3) * 0.16
		veils[i].rotation.z = (i - 2) * 0.12 + sin(g.time * 1.2 + i * 2.0) * 0.12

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
