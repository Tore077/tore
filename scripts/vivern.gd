class_name Vivern extends Node3D
## Виверн. Көзі нашар, құлағы өткір: шатқалда дыбысқа ұшады, жағада шайқасады.

var g
var rig: Rig
var hp := 26.0
var hunt := true         # true: дыбыс аңдиды, false: шайқасады
var post := Vector3.ZERO # отырған жартасы
var perch_y := 0.0
var state := "roost"
var t := 0.0
var at := Vector3.ZERO   # дыбыс шыққан жер
var high := 0.0
var bites := 0
var prey: Node3D
var phase := randf() * 6.0
var size_k := 0.62
var last_loud := 0.0
var turn := 0.0
var from := Vector3.ZERO
var drop := 0.0          # жер деңгейі күрт өзгергендегі айырма
var was_y = null

func _init(game, p: Vector3, up: float, hunter := true, k := 0.62) -> void:
	g = game
	post = p
	perch_y = up
	high = up
	hunt = hunter
	size_k = k
	hp = 26.0 if hunter else 24.0
	rig = Rig.new("wyvern", k, {"Main": [Color("3f3a33")], "Belly": [Color("6d5c46")], "Claws": [Color("191512")], "Dragon/Eyes": [Color("55402f")], "Eyes/Eyes": [Color("c9b06a"), 0.25, 0.6]})
	for m in rig.mats:
		m.set_shader_parameter("rim", 0.08)
		if m.get_shader_parameter("tint") == Color("c9b06a"):
			m.set_shader_parameter("pupil", 0.4)
			m.set_shader_parameter("slit", 0.3)
			m.set_shader_parameter("gaze", Vector2(-0.4, 0.0))
	add_child(rig)
	var body := rig.hold("Body")
	var head := rig.hold("Head")
	var horn := Land.surf("wood", Color("5d5347"), 1.4, true)
	for i in 6:
		Kit.part(body, Kit.cone(0, 0.06 * k, 0.4 * k, 5), horn, Vector3(0, 0.6 - i * 0.2, -0.42 - i * 0.04) * k, Vector3(-66 - i * 8, 0, 0))
	for s in [-1, 1]:
		Kit.part(head, Kit.tube([Vector3(0.18 * s, 0.34, -0.12) * k, Vector3(0.28 * s, 0.5, -0.38) * k, Vector3(0.26 * s, 0.52, -0.74) * k], 0.07 * k, 0.01, 7), horn)
	turn = randf() * TAU

func alive() -> bool:
	return state not in ["dead", "gone"]
func center() -> Vector3:
	return global_position + Vector3(0, maxf(high + drop, 0.0) + 1.55 * size_k, 0)
func size() -> Vector2:
	return Vector2(0.95 * size_k + 0.3, high + 3.0 * size_k)
func winding() -> bool:
	return state in ["wind", "dive_w", "wind2"]
func height() -> float:
	return size_k * 3.1

func _go(s: String) -> void:
	state = s
	t = 0.0
	if s == "circle":
		prey = null       # әр айналымда жемін қайта таңдайды

func hear(p: Vector3, loud: float) -> void:
	if not hunt or state in ["dead", "gone", "wind", "lunge"]:
		return
	var d := Kit.flat(p - global_position).length()
	if d > loud * (1.25 if state == "search" else 1.0):
		return
	at = p + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * clampf(d * 0.06, 0.2, 1.4)
	if state in ["roost", "back"]:
		_go("wake")
		g.sfx("chirp", 0.42)
	elif state == "search":
		t = minf(t, 1.0)
		if d > 5.0:
			_go("fly")

func damage(n: float) -> void:
	if not alive():
		return
	hp -= n
	for m in rig.mats:
		m.set_shader_parameter("flash", 0.5)
	create_tween().tween_method(rig.flash, 0.5, 0.0, 0.2)
	g.sfx("hit", 0.9)
	if hp > 0:
		if state in ["wind", "dive_w"]:
			_go("hurt")
		elif hunt and state != "lunge":
			at = g.hero.global_position
			_go("fly")
		return
	g.sfx("roar", 1.5)
	if hunt:
		_go("gone")
	else:
		_go("dead")
		rig.play("Dragon_Death", 1.0, 0.1)
		from = global_position

func stun(_sec: float) -> void:
	_go("hurt")
	t = -1.0

func _process(dt: float) -> void:
	if not g.world or not is_inside_tree():
		return
	t += dt
	var goal_y := 0.0
	var h: Hero = g.hero
	var to := Kit.flat(h.global_position - global_position)
	match state:
		"roost":
			goal_y = perch_y
			var home := Kit.flat(post - global_position)
			if home.length() > 0.3:
				global_position += home.normalized() * minf(8.0 * dt, home.length())
			rig.rotation.y = lerp_angle(rig.rotation.y, sin(g.time * 0.35 + phase) * 0.7, dt)
		"wake":
			goal_y = perch_y
			Kit.face(self, at - global_position, dt, 6)
			if t > 0.75:
				_go("fly")
				g.sfx("beat", 0.9)
		"fly":
			var d := Kit.flat(at - global_position)
			goal_y = 1.8 if d.length() > 4.0 else 0.0
			_move(d.normalized() * minf(12.0, d.length() * 3.0 + 3.0) * dt, true)
			Kit.face(self, d, dt, 6)
			# Жүгіріп бара жатқанды ұшып келе жатып-ақ байқайды
			if g.part.can_be_eaten() and to.length() < 6.0 and high + drop < 4.0 and Kit.flat(h.vel).length() > 3.6:
				_go("wind")
				g.sfx("roar", 1.7)
			elif d.length() < 0.8 or t > 6.0:
				_go("search")
				bites = 0
		"search":
			Kit.face(self, Vector3(sin(turn + t * 1.3), 0, cos(turn + t * 1.3)), dt, 2)
			var near := to.length()
			if g.part.can_be_eaten() and (near < 2.6 or (near < 5.5 and Kit.flat(h.vel).length() > 1.2)):
				_go("wind")
				g.sfx("roar", 1.7)
			elif t > 4.6:
				_go("back")
				g.sfx("beat", 0.8)
		"wind":
			Kit.face(self, to, dt, 8)
			if t > 0.85 or (t > 0.45 and Kit.flat(h.vel).length() > 3.6):
				_go("lunge")
				from = (to + Kit.flat(h.vel) * 0.4).normalized()
		"lunge":
			_move(from * 13.5 * dt)
			if t < 0.5 and to.length() < 1.0 + size_k * 0.7:
				if h.safe <= 0:
					bites = 9
				h.hurt(global_position)
			if t > 0.5:
				bites += 1
				if to.length() < 9.0 and bites < 3 and h.hp > 0:
					at = h.global_position
					_go("search")
					t = 2.4
				else:
					_go("back")
		"back":
			var d := Kit.flat(post - global_position)
			goal_y = perch_y + 1.0
			if high > perch_y * 0.5:
				_move(d.normalized() * minf(7.5 * dt, d.length()), true)
			Kit.face(self, d, dt, 4)
			if d.length() < 0.4:
				_go("roost")
		"gone":
			goal_y = 34.0
			global_position += global_basis.z * 8.0 * dt
			if t > 24.0:
				hp = 26.0
				_go("back")
		"hurt":
			goal_y = 0.0
			if t > 0.6:
				_go("search" if hunt else "circle")
		"dead":
			if t > 3.0:
				rig.position.y -= dt * 0.5
			if t > 6.0:
				hide()
		_:
			goal_y = _fight(dt)
	var gy: float = g.world.height(global_position)
	if was_y != null:
		drop = clampf(drop + was_y - gy, -4.0, 40.0)
	was_y = gy
	drop *= exp(-(2.4 if state != "roost" else 9.0) * dt)
	if state != "dead":
		high = lerpf(high, goal_y, 1.0 - exp(-(2.6 if state in ["fly", "dive"] else 1.8) * dt))
		global_position.y = gy
		rig.position.y = maxf(high + drop, 0.0)
	else:
		high = lerpf(high, 0.0, 1.0 - exp(-7.0 * dt))
		global_position.y = g.world.height(global_position)
		if t < 3.0:
			rig.position.y = high
	_pose(dt)

func _move(v: Vector3, air := false) -> void:
	var p := global_position + v
	if air or g.world.clear_at(p):
		global_position = p

func _pose(dt: float) -> void:
	var fly := high + drop > 0.5 and not (state in ["roost", "wake"] and absf(high - perch_y) < 0.6)
	if state == "dead":
		return
	if state != "roost":
		rig.rotation.y = lerp_angle(rig.rotation.y, 0.0, dt * 5.0)
	if state == "lunge":
		if rig.now != "Dragon_Attack": rig.play("Dragon_Attack", 1.8, 0.08, true)
	elif fly or state == "dive":
		rig.play("Dragon_Flying", 1.35 if state != "gone" else 1.0, 0.25)
		if fmod(g.time + phase, 0.85) < dt and global_position.distance_to(h_pos()) < 30.0 and state in ["fly", "back"]:
			g.sfx("beat", 0.8 + randf() * 0.15)
	elif rig.now != "stand":
		rig.play("Dragon_Hit", 0.0, 0.35)
		rig.anim.seek(0.4, true)
		rig.now = "stand"
	rig.rotation.x = lerpf(rig.rotation.x, 0.5 if fly and state in ["fly", "back", "gone"] else (0.95 if state == "dive" else 0.0), 1.0 - exp(-4.0 * dt))
	var sniff := 1.0 if state == "search" else 0.0
	rig.pose.turns[rig.bone("Neck")] = Quaternion.from_euler(Vector3((0.5 if state == "search" else (0.35 if state == "roost" else (-0.35 if state in ["wind", "wake"] else 0.0))) + sin(g.time * 1.7 + phase) * 0.06, sin(g.time * 2.3 + phase) * 0.35 * sniff, 0))
	rig.pose.turns[rig.bone("Head")] = Quaternion.from_euler(Vector3((0.2 if state == "roost" else 0.0), sin(g.time * (3.1 if sniff > 0 else 0.7) + phase) * 0.4, sin(g.time * 1.1 + phase) * 0.12))
	for i in 4:
		rig.pose.turns[rig.bone("Tail%d" % (i + 1))] = Quaternion.from_euler(Vector3(0, sin(g.time * 1.6 - i * 0.6 + phase) * 0.14, 0))

func h_pos() -> Vector3:
	return g.hero.global_position

# ---------------------------------------------------------------- Жағадағы шайқас
func _fight(dt: float) -> float:
	if not is_instance_valid(prey):
		var q: Node3D = g.part.cast.get("Гүлімай")
		# Еренге бір мезгілде бір ғана виверн тиіседі, қалғанын Гүлімай өзіне тартады
		var taken: bool = g.living().any(func(v): return v != self and v.prey == g.hero)
		prey = q if q and (taken or randf() < 0.6) else g.hero
	var to := Kit.flat(prey.global_position - global_position)
	var d := to.length()
	match state:
		"circle":
			turn += dt * 0.75
			var c := Kit.flat(prey.global_position) + Vector3(cos(turn + phase), 0, sin(turn + phase)) * 8.5
			var v := c - Kit.flat(global_position)
			_move(v.normalized() * minf(7.5 * dt, v.length()), true)
			Kit.face(self, v if v.length() > 1.0 else to, dt, 5)
			if t > 1.9 and g.time > g.turn and g.fighting:
				g.turn = g.time + 1.9
				_go("dive_w")
				g.sfx("roar", 1.6)
			return 3.6 + sin(g.time * 1.3 + phase) * 0.6
		"dive_w":
			Kit.face(self, to, dt, 9)
			if t > 0.75:
				_go("dive")
				from = to.normalized()
			return 3.0
		"dive":
			_move(from * 15.0 * dt, true)
			if d < 1.5 and high < 2.2:
				prey.hurt(global_position)
				_go("ground")
			elif t > 1.0:
				_go("ground")
			return 0.0
		"ground":
			Kit.face(self, to, dt, 5)
			if d > 2.4:
				_move(to.normalized() * 2.6 * dt)
			elif t > 0.9 and g.time > g.turn:
				g.turn = g.time + 1.3
				_go("wind2")
			if t > 4.2:
				_go("circle")
				g.sfx("beat", 0.8)
			return 0.0
		"wind2":
			Kit.face(self, to, dt, 8)
			if t > 0.8:
				rig.play("Dragon_Attack", 1.6, 0.08, true)
				if d < 2.0 and to.normalized().dot(global_basis.z) > 0.4:
					prey.hurt(global_position)
				_go("rest")
			return 0.0
		"rest":
			if t > 1.5:
				_go("circle" if randf() < 0.6 else "ground")
				g.sfx("beat", 0.85)
			return 0.0
	return 0.0
