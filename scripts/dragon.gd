class_name Dragon extends Node3D
## Айдаһар балапаны: ереді, от шашады, таңдауға қарай өседі.

const BABY := 0.3
const ADULT := 1.25
var g
var rig: Rig
var head: Node3D
var belly: OmniLight3D
var flame: CPUParticles3D
var belly_mat: ShaderMaterial
var eye_mat: ShaderMaterial
var follow := false
var grown := false
var look: Node3D
var spot = null      # баруы керек нүкте
var breath := 0.0
var aim := Vector3.ZERO
var cool := 0.0
var pace := 0.0
var lift := 0.0
var size := BABY
var big := 1.5       # басының үлкендігі (балапанда үлкен)
var perch: Node3D    # отырған жері: иық
var yawn := 0.0      # аузын ашқысы келгені

func _init(game) -> void:
	g = game
	rig = Rig.new("wyvern", 1.0, {"Main": [Color("731f18"), 0.02], "Belly": [Color("8a4a22"), 0.04], "Claws": [Color("3a1416"), 0.04], "Dragon/Eyes": [Color("8f3f22"), 0.05], "Eyes/Eyes": [Color("150b10"), 0.0, 1.0]})
	add_child(rig)
	for m in rig.mats:
		if m.get_shader_parameter("tint") == Color("8a4a22"):
			belly_mat = m
		elif m.get_shader_parameter("tint") == Color("150b10"):
			eye_mat = m
	if not g.old:
		# Жаңа бөлікте түсі табиғи: күйген топырақтай
		for m in rig.mats:
			var c: Color = m.get_shader_parameter("tint")
			if c == Color("731f18"): m.set_shader_parameter("tint", Color("4a2c22"))
			elif c == Color("8a4a22"): m.set_shader_parameter("tint", Color("866140"))
			elif c == Color("8f3f22"): m.set_shader_parameter("tint", Color("63392a"))
			m.set_shader_parameter("rim", 0.1)
		eye_mat.set_shader_parameter("pupil", 0.7)
		eye_mat.set_shader_parameter("slit", 0.8)
		eye_mat.set_shader_parameter("gaze", Vector2(-0.35, 0.0))
	head = rig.hold("Head")
	# Қарашықтары мен қабақтары: тірі көрінуі үшін
	belly = Kit.lamp(self, Color("ff9a4a"), 0.5, 3.0, Vector3(0, 0.5, 0.9))
	flame = Kit.sparks(head, Color(1.0, 0.75, 0.3), 110, 0.55, 0.12, {on = false, spread = 11.0, speed = 13.0, dir = Vector3(0, 0, 1), to = Color(0.9, 0.12, 0.02), radius = 0.06, pos = Vector3(0, 0.1, 0.9)})
	reset()

func reset() -> void:
	grown = false
	size = BABY
	big = 1.5
	belly.light_energy = 0.5
	belly.light_color = Color("ff9a4a")
	belly_mat.set_shader_parameter("glow", 0.04)
	eye_mat.set_shader_parameter("tint", Color("150b10") if g.old else Color("b9762a"))
	eye_mat.set_shader_parameter("glow", 0.0)
	cool = 0
	breath = 0
	spot = null

func height() -> float:
	return size * 3.1

func face_at() -> Vector3:
	return rig.tip("Head") + Vector3(0, 0.12 * size * big, 0)

func _process(dt: float) -> void:
	cool = maxf(cool - dt, 0)
	rig.scale = Vector3.ONE * size
	rig.pose.scales[rig.bone("Head")] = Vector3.ONE * big
	rig.pose.scales[rig.bone("Eyes")] = Vector3.ONE * (1.0 + (big - 1.0) * 0.7)
	var goal := global_position
	if spot != null:
		goal = spot
	elif follow:
		var h: Hero = g.hero
		# Экранның сол жағында, Ереннен сәл алда: камераны да, жауды да жаппайды
		var eye := Basis(Vector3.UP, g.yaw)
		goal = h.global_position - eye.x * (2.3 if g.fighting else 1.5) - eye.z * 1.3
	if perch:
		_perch(dt)
		return
	var d := Kit.flat(goal - global_position)
	var sp := 0.0
	if d.length() > 0.35:
		sp = clampf(d.length() * 2.6, 1.0, 10.0)
		global_position += d.normalized() * minf(sp * dt, d.length())
	pace = lerpf(pace, sp, 1.0 - exp(-8.0 * dt))
	if g.world:
		global_position.y = g.world.height(global_position)
	if breath > 0:
		breath -= dt
		Kit.face(self, aim - global_position, dt, 20)
		flame.emitting = breath > 0.15
	elif pace > 0.8:
		Kit.face(self, d, dt, 9)
	elif look:
		Kit.face(self, look.global_position - global_position, dt, 5)
	_animate(dt)

func _animate(dt: float) -> void:
	var t: float = g.time
	var fly := pace > 0.7
	if breath > 0:
		if rig.now != "Dragon_Attack2":
			rig.play("Dragon_Attack2", 1.0, 0.1, true)
	elif fly:
		rig.play("Dragon_Flying", 1.6 if not grown else 1.0, 0.25)
	elif rig.now != "stand":
		# Тұрған қалпы: соққы анимациясының қанат жиған кадры
		rig.play("Dragon_Hit", 0.0, 0.3)
		rig.anim.seek(0.4, true)
		rig.now = "stand"
	lift = lerpf(lift, (0.45 if not grown else 1.2) if fly else 0.0, 1.0 - exp(-6.0 * dt))
	rig.position.y = lift + (sin(t * 5.0) * 0.05 if fly else 0.0)
	var talk: bool = g.speaking == self
	var nod := sin(t * 11.0) * 0.09 if talk else sin(t * 1.6) * 0.04
	nod -= yawn * 0.5
	var tilt := 0.0 if grown else sin(t * 0.8) * 0.16
	rig.pose.turns[rig.bone("Head")] = Quaternion.from_euler(Vector3(nod, sin(t * 0.55) * 0.18 * (0.3 if grown else 1.0), tilt))
	rig.pose.turns[rig.bone("Body")] = Quaternion.from_euler(Vector3(sin(t * 2.0) * 0.02, 0, 0))
	for i in 4:
		rig.pose.turns[rig.bone("Tail%d" % (i + 1))] = Quaternion.from_euler(Vector3(0, sin(t * (1.5 if grown else 3.2) - i * 0.6) * 0.14, 0))

## Ереннің иығында немесе пырақтың үстінде отыру.
func _perch(dt: float) -> void:
	pace = 0.0
	global_position = perch.global_position
	global_basis = perch.global_basis.orthonormalized()
	_animate(dt)

func fire(at: Vector3) -> void:
	aim = at
	breath = 0.75 if not grown else 1.6
	g.sfx("fire", 1.25 if not grown else 0.7)
	var l := Kit.lamp(self, Color("ff8a3c"), 6, 9, Vector3(0, 1, 2))
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.9)
	tw.tween_callback(l.queue_free)

## Жезтырнақтың сиқыры өткенде: денесі өседі, баласымақ басы ересектікіне айналады.
func grow() -> void:
	grown = true
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "size", ADULT, 2.0)
	tw.tween_property(self, "big", 1.0, 2.0)
	tw.tween_property(belly, "light_energy", 2.6, 1.5)
	tw.tween_property(belly, "light_color", Color("ff5a2a"), 1.5)
	tw.tween_method(func(v): belly_mat.set_shader_parameter("glow", v), 0.04, 0.9, 1.5)
	# Жылы қара көз суық алтынға айналады: ол енді сені танымайды
	eye_mat.set_shader_parameter("tint", Color("ffc23c"))
	tw.tween_method(func(v): eye_mat.set_shader_parameter("glow", v), 0.0, 3.0, 1.5)
