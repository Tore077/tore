class_name Drake extends Node3D
## Жабайы айдаһарлар. Сиқыры жоқ, сөйлемейді: ұясы, аңы, ұйқысы бар үлкен жыртқыш.

const KINDS := {
	"ice": {name = "Мұз айдаһары", size = 0.82, main = "6d9cc4", web = "a9d8f0", belly = "dff2ff", eye = "bff4ff", shot = "9fe4ff", hp = 95.0, night = true},
	"stone": {name = "Тас айдаһары", size = 1.15, main = "5c6072", web = "3d4152", belly = "8d8f9c", eye = "ffb347", shot = "c9b08a", hp = 130.0, night = false},
	"wood": {name = "Орман айдаһары", size = 0.62, main = "3f6b3a", web = "8a9a3e", belly = "c2b45e", eye = "e8ff7a", shot = "b8f06a", hp = 75.0, night = false},
	"sand": {name = "Дала айдаһары", size = 0.7, main = "a8803f", web = "d9b066", belly = "f0dca8", eye = "fff0b0", shot = "ffd070", hp = 80.0, night = false},
}
var g
var life
var kind := ""
var info := {}
var rig: Rig
var nest := Vector3.ZERO
var state := "perch"     # perch, soar, stoop, sleep, fight, gone
var t := 0.0
var hp := 80.0
var high := 0.0
var mats := []
var shots := []
var move := ""
var prey: Node3D
var turn := randf() * TAU
var span := 26.0
var foe := false
var guest := false     # ұясы жоқ, үнемі аспанда
var flame_mat: Material
var eyes: ShaderMaterial

func _init(game, l, k: String, at: Vector3) -> void:
	g = game
	life = l
	kind = k
	info = KINDS[k]
	nest = at
	hp = info.hp
	rig = Rig.new("wyvern", info.size, {"Main": [Color(info.main), 0.02], "Belly": [Color(info.belly), 0.03], "Claws": [Color("1c1a22")], "Dragon/Eyes": [Color(info.web), 0.04], "Eyes/Eyes": [Color(info.eye), 0.45]})
	add_child(rig)
	mats = rig.mats
	flame_mat = Kit.mat(Color(info.shot), 3.0, 0.2)
	var head := rig.hold("Head")
	var body := rig.hold("Body")
	var z: float = info.size
	match k:
		"ice":
			var ice := Kit.rock(Color("d6f1ff"), Color("8cc4e6"), 0.0, 0.7, 0.3, 0.18, 0.12)
			for i in 9:
				var a := (i - 4) * 0.42
				Kit.part(head, Kit.cone(0, 0.07 * z, (0.55 - absf(a) * 0.16) * z, 5), ice, Vector3(sin(a) * 0.3, 0.42 - absf(a) * 0.06, -0.18) * z, Vector3(-38, 0, -rad_to_deg(a) * 0.7))
			for i in 6:
				Kit.part(body, Kit.cone(0, 0.09 * z, (0.6 - i * 0.05) * z, 5), ice, Vector3(0, 0.55 - i * 0.2, -0.42 - i * 0.05) * z, Vector3(-62 - i * 9, 0, 0))
			Kit.sparks(self, Color(0.8, 0.94, 1.0, 0.7), 22, 2.2, 0.03, {speed = 0.5, radius = 1.2, pos = Vector3(0, 1.4, 0), gravity = Vector3(0, -0.4, 0)})
		"stone":
			var rock := Kit.rock(Color("77809a"), Color("333848"), 0.8, 0.5, 0.7)
			for i in 9:
				Kit.part(body, Kit.lump((0.3 - absf(i - 4) * 0.02) * z, 0.7, i + 5, 12), rock, Vector3(sin(i * 2.4) * 0.26, 0.65 - i * 0.14, -0.36 - 0.03 * (i % 3)) * z)
			for s in [-1, 1]:
				Kit.part(head, Kit.tube([Vector3(0.24 * s, 0.34, -0.1) * z, Vector3(0.6 * s, 0.42, -0.1) * z, Vector3(0.74 * s, 0.3, 0.32) * z, Vector3(0.6 * s, 0.2, 0.6) * z], 0.12 * z, 0.015 * z, 9), rock)
		"wood":
			var bark := Kit.rock(Color("8a6a48"), Color("4a3626"), 0.0, 1.2, 0.3)
			for s in [-1, 1]:
				Kit.part(head, Kit.tube([Vector3(0.17 * s, 0.36, -0.08) * z, Vector3(0.4 * s, 0.72, -0.22) * z, Vector3(0.44 * s, 1.1, -0.14) * z], 0.055 * z, 0.012 * z, 7), bark)
				for q in 3:
					var u := 0.45 + q * 0.2
					Kit.part(head, Kit.tube([Vector3(0.3 * s + q * 0.05 * s, u + 0.08, -0.17) * z, Vector3(0.58 * s + q * 0.03 * s, u + 0.3, -0.02) * z], 0.032 * z, 0.006 * z, 6), bark)
			for i in 14:
				Kit.part(body, Kit.tris([Vector3(-0.09, 0, 0) * z, Vector3(0.09, 0, 0) * z, Vector3(sin(i * 1.9) * 0.12, 0.05, -0.38) * z]), Kit.mat(Color("6f8f3a").lerp(Color("b08a3a"), (i % 4) / 4.0), 0.03, 0.3), Vector3(sin(i * 2.4) * 0.24, 0.7 - i * 0.09, -0.33) * z, Vector3(20, sin(i * 2.0) * 40, 0))
		"sand":
			for i in 7:
				var a := (i - 3) * 0.4
				Kit.part(head, Kit.tris([Vector3(sin(a) * 0.2, 0.24, -0.1) * z, Vector3(sin(a + 0.32) * 0.2, 0.24, -0.1) * z, Vector3(sin(a + 0.16) * 0.62, 0.2 + cos(a) * 0.5, -0.42) * z]), Kit.mat(Color("d98a3a"), 0.05, 0.3))
	if k == "sand":
		state = "soar"
		high = 24.0
		span = 48.0

func alive() -> bool:
	return foe and hp > 0
func center() -> Vector3:
	return global_position + Vector3(0, high + rig.position.y * 0.0 + 1.7 * info.size, 0)
func size() -> Vector2:
	return Vector2(0.95 * info.size + 0.35, high + 3.2 * info.size)
func winding() -> bool:
	return foe and move in ["breath_w", "dive_w"]
func height() -> float:
	return info.size * 3.1

func damage(n: float) -> void:
	hp -= n * (1.6 if move == "stun" else 1.0)
	for m in mats: m.set_shader_parameter("flash", 0.8)
	create_tween().tween_method(rig.flash, 0.8, 0.0, 0.2)
	g.sfx("hit", 0.8)
	if hp <= 0:
		foe = false
		state = "gone"
		t = 0
		g.sfx("roar", 0.75)

func stun(sec: float) -> void:
	move = "stun"
	t = -sec

func begin() -> void:
	foe = true
	state = "fight"
	move = "circle"
	t = 0

func calm_down() -> void:
	foe = false
	hp = info.hp
	state = "perch"
	t = 0
	for s in shots: s.node.queue_free()
	shots.clear()

func resting() -> bool:
	return state in ["perch", "sleep"] and high < 0.3 and Kit.flat(global_position - nest).length() < 1.2

func _process(dt: float) -> void:
	if not g.world or g.world.kind != "valley":
		return
	t += dt
	rig.anim.active = true
	var h: Hero = g.hero
	var goal_high := 0.0
	match state:
		"perch", "sleep":
			var asleep: bool = info.night == (g.clock > 7.0 and g.clock < 19.0)
			state = "sleep" if asleep else "perch"
			var home := Kit.flat(nest - global_position)
			if home.length() > 0.5:
				global_position += home.normalized() * minf((9.0 if home.length() > 4.0 else 4.0) * dt, home.length())
				Kit.face(self, home, dt, 4)
			elif Kit.flat(h.global_position - global_position).length() < 22:
				Kit.face(self, h.global_position - global_position, dt, 2)
			if state == "perch" and t > 26.0 and Kit.flat(h.global_position - global_position).length() > 25:
				state = "soar"
				t = 0
		"soar":
			turn += dt * (9.0 / span)
			goal_high = 22.0 if kind == "sand" else 15.0
			var p := nest + Vector3(cos(turn), 0, sin(turn)) * span
			var d := Kit.flat(p - global_position)
			global_position += d.normalized() * minf(11.0 * dt, d.length())
			Kit.face(self, d, dt, 3)
			if t > 14.0 and prey == null and randf() < dt * 0.25:
				for b in life.get_children():
					if b is Life.Beast and b.shy > 0 and Kit.flat(b.global_position - global_position).length() < 45:
						prey = b
						state = "stoop"
						t = 0
						break
			# Біреу ұясына жақындаса, аңын тастап қайтады
			var intruder: bool = Kit.flat(h.global_position - nest).length() < 18.0 and not g.done(kind)
			if kind != "sand" and not guest and (t > 40.0 or intruder):
				state = "perch"
				t = 0
		"stoop":
			# Аңға шүйілу: бұғы көбіне қашып құтылады
			goal_high = 0.6 if t < 3.0 else 15.0
			if is_instance_valid(prey):
				var d := Kit.flat(prey.global_position - global_position)
				global_position += d.normalized() * minf((14.0 if t < 3.0 else 9.0) * dt, d.length())
				Kit.face(self, d, dt, 5)
				if d.length() < 14 and prey.run <= 0:
					prey.run = 4.0
					prey.goal = prey.global_position + d.normalized().rotated(Vector3.UP, randf_range(-0.8, 0.8)) * 30.0
			if t > 5.0:
				prey = null
				state = "soar"
				t = 0
		"gone":
			goal_high = 40.0
			global_position += global_basis.z * 9.0 * dt
			if t > 7.0:
				hide()
		"fight":
			_fight(dt, h)
			goal_high = {"circle": 1.0, "breath_w": 1.6, "breath": 1.2, "dive_w": 2.6, "dive": 0.2, "stun": 0.0}.get(move, 0.6)
	high = lerpf(high, goal_high, 1.0 - exp(-(1.1 if state in ["soar", "gone"] else 3.4) * dt))
	global_position.y = g.world.height(global_position)
	rig.position.y = high
	var fly := high > 0.35
	var bank := 0.0
	if fly:
		rig.play("Dragon_Flying", 1.0 if state != "soar" else 0.65, 0.3)
		bank = -0.35 if state == "soar" else 0.0
	elif rig.now != "stand":
		rig.play("Dragon_Hit", 0.0, 0.4)
		rig.anim.seek(0.4, true)
		rig.now = "stand"
	rig.rotation.x = lerpf(rig.rotation.x, 0.85 if state in ["soar", "stoop", "gone"] else (1.1 if move == "dive" and foe else 0.0), 1.0 - exp(-4.0 * dt))
	rig.rotation.z = lerpf(rig.rotation.z, bank, 1.0 - exp(-2.0 * dt))
	var nap := state == "sleep"
	rig.pose.turns[rig.bone("Neck")] = Quaternion.from_euler(Vector3((0.95 if nap else 0.0) + sin(g.time * (0.9 if nap else 1.7)) * 0.05, 0, 0))
	rig.pose.turns[rig.bone("Head")] = Quaternion.from_euler(Vector3((0.4 if nap else 0.0) + (-0.5 if move == "breath_w" and foe else 0.0), sin(g.time * 0.6 + turn) * (0.0 if nap else 0.3), 0))
	for i in 4:
		rig.pose.turns[rig.bone("Tail%d" % (i + 1))] = Quaternion.from_euler(Vector3(0, sin(g.time * 1.6 - i * 0.6 + turn) * 0.14, 0))
	_shots(dt, h)

func _fight(dt: float, h: Hero) -> void:
	var to := Kit.flat(h.global_position - global_position)
	var d := to.length()
	var go := Vector3.ZERO
	match move:
		"circle":
			Kit.face(self, to, dt, 5)
			go = to.normalized().cross(Vector3.UP) * 3.2 + to.normalized() * (2.5 if d > 9.0 else (-2.5 if d < 5.5 else 0.0))
			if t > 1.6:
				move = "breath_w" if randf() < 0.6 else "dive_w"
				t = 0
				g.sfx("roar", 1.1)
		"breath_w":
			Kit.face(self, to, dt, 6)
			if t > 0.85:
				move = "breath"
				t = 0
				g.sfx("fire", 0.85)
				for i in 5:
					var a := to.normalized().rotated(Vector3.UP, (i - 2) * 0.17)
					var n := Kit.pivot(g.world, center() + a * 1.4)
					Kit.part(n, Kit.lump(0.24, 0.4, i, 12), flame_mat)
					Kit.sparks(n, Color(info.shot), 20, 0.4, 0.07, {speed = 0.6, radius = 0.12})
					shots.append({node = n, dir = (a * 11.0 + Vector3(0, -(center().y - h.global_position.y - 0.8) / maxf(d / 11.0, 0.4), 0)), age = 0.0})
		"breath":
			if t > 0.7:
				move = "circle"
				t = 0
		"dive_w":
			Kit.face(self, to, dt, 8)
			if t > 0.8:
				move = "dive"
				t = 0
		"dive":
			go = global_basis.z * 17.0
			if d < 1.5 + info.size * 0.6:
				h.hurt(global_position)
			if t > 0.75:
				move = "circle"
				t = -0.4
		"stun":
			if t > 0:
				move = "circle"
	var p := global_position + go * dt
	if go != Vector3.ZERO and Kit.flat(p - nest).length() < 24 and g.world._edge(p.x, p.z) < 0.95:
		global_position = p

func _shots(dt: float, h: Hero) -> void:
	for s in shots.duplicate():
		s.age += dt
		s.node.global_position += s.dir * dt
		var p: Vector3 = s.node.global_position
		var hit: bool = p.distance_to(h.global_position + Vector3(0, 0.9, 0)) < 0.8
		if hit:
			h.hurt(p - s.dir)
		if hit or s.age > 2.0 or p.y < g.world.height(p):
			Kit.burst(g.world, p, Color(info.shot), 14, 4.0, 0.05)
			s.node.queue_free()
			shots.erase(s)
