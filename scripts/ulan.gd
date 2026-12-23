class_name Ulan extends Node3D
## Ұлан: соңғы сиқырлы айдаһар. Қартайған, ұша алмайды. Алыстан сүйек үйіндісіне ұқсайды.

const K := 2.1
var g
var rig: Rig
var awake := 0.0         # басының көтерілуі
var want_awake := 0.0
var lift := 0.0          # қанатының көтерілуі
var want_lift := 0.0
var eye: ShaderMaterial
var eggs: Node3D
var breath: OmniLight3D

func _init(game) -> void:
	g = game
	rig = Rig.new("wyvern", K, {"Main": [Color("5c5852")], "Belly": [Color("7d766a")], "Claws": [Color("26231f")], "Dragon/Eyes": [Color("4d4842")], "Eyes/Eyes": [Color("e0a24a"), 0.0, 0.4]})
	add_child(rig)
	for m in rig.mats:
		m.set_shader_parameter("rim", 0.05)
		if m.get_shader_parameter("tint") == Color("e0a24a"):
			eye = m
	eye.set_shader_parameter("pupil", 0.62)
	eye.set_shader_parameter("slit", 0.28)
	eye.set_shader_parameter("gaze", Vector2(-0.42, 0.0))
	# Арқасына шаң мен тас қонған, мүйізі сынған
	var stone := Land.surf("rock", Color("8f8a80"), 0.8, true, 0.3)
	var horn := Land.surf("wood", Color("a39a8a"), 0.7, true)
	var body := rig.hold("Body")
	var head := rig.hold("Head")
	seed(6)
	for i in 16:
		var y := 0.75 - i * 0.075
		Kit.part(body, Land.crag(500 + i, 9, 12), stone, Vector3(sin(i * 2.1) * 0.32, y, -0.36 - 0.05 * cos(i * 1.7)) * K, Vector3(randf() * 90, randf() * 90, 0), Vector3(1.2, 0.8, 0.6) * randf_range(0.13, 0.24) * K)
	for i in 7:
		Kit.part(body, Kit.cone(0, 0.075 * K, (0.5 - i * 0.04) * K, 6), horn, Vector3(0, 0.62 - i * 0.18, -0.45 - i * 0.03) * K, Vector3(-60 - i * 9, 0, (i % 3 - 1) * 9))
	Kit.part(head, Kit.tube([Vector3(0.2, 0.32, -0.1) * K, Vector3(0.36, 0.5, -0.36) * K, Vector3(0.42, 0.46, -0.72) * K, Vector3(0.36, 0.36, -1.0) * K], 0.085 * K, 0.012 * K, 9), horn)
	Kit.part(head, Kit.tube([Vector3(-0.2, 0.32, -0.1) * K, Vector3(-0.33, 0.47, -0.3) * K, Vector3(-0.37, 0.47, -0.42) * K], 0.085 * K, 0.055 * K, 9), horn)
	for i in 5:
		for s in [-1, 1]:
			Kit.part(head, Kit.tube([Vector3(0.12 * s, -0.12, 0.25 - i * 0.09) * K, Vector3(0.15 * s, -0.3 - (i % 2) * 0.07, 0.2 - i * 0.1) * K], 0.022 * K, 0.002, 5), horn)
	breath = Kit.lamp(self, Color("ffc08a"), 0.0, 9.0, Vector3(0.6, 1.7, 5.2))
	eggs = Kit.pivot(self, Vector3(1.75, 0.1, 1.5))
	for i in 2:
		egg_mesh(eggs, Vector3(i * 0.62 - 0.2, 0.28, i * 0.12), i)

static func egg_mesh(parent: Node3D, at: Vector3, i: int, k := 1.0) -> Node3D:
	var n := Kit.pivot(parent, at)
	var shell := Land.surf("rock", Color("d9b48a") if i == 0 else Color("8fa3b0"), 1.6 / k, true, 0.0, 0.5, 0.5)
	Kit.part(n, Kit.ball(0.24 * k, 24, 14), shell, Vector3.ZERO, Vector3(0, i * 70, 0), Vector3(1, 1.32, 1))
	return n

func face_at() -> Vector3:
	return rig.tip("Head") + Vector3(0, 0.1, 0.0)

func reach() -> float:
	return 6.6

func height() -> float:
	return 3.0

func wake() -> void:
	want_awake = 1.0
	g.sfx("roar", 0.42)
	create_tween().tween_method(func(v): eye.set_shader_parameter("glow", v), 0.0, 0.55, 1.6)

func _process(dt: float) -> void:
	var time: float = g.time
	awake = lerpf(awake, want_awake, 1.0 - exp(-1.1 * dt))
	lift = lerpf(lift, want_lift, 1.0 - exp(-1.4 * dt))
	if rig.now != "stand":
		rig.play("Dragon_Hit", 0.0, 0.0)
		rig.anim.seek(0.4, true)
		rig.now = "stand"
	var br := sin(time * 0.9)
	# Жерге жатқан қалпы: аяғы астында, денесі алға еңкейген
	rig.position = Vector3(0, -1.75 + br * 0.03 + awake * 0.1, -1.5)
	rig.rotation.x = 1.02 - awake * 0.10
	eggs.visible = lift > 0.2
	var talk: float = (sin(time * 5.0) * 0.05 + sin(time * 8.3) * 0.03) if g.speaking == self else 0.0
	rig.pose.turns[rig.bone("Body")] = Quaternion.from_euler(Vector3(br * 0.02, 0, 0))
	rig.pose.turns[rig.bone("Neck")] = Quaternion.from_euler(Vector3(0.1 - awake * 0.72 + br * 0.03, 0.25 * (1.0 - awake), 0))
	rig.pose.turns[rig.bone("Head")] = Quaternion.from_euler(Vector3(0.05 - awake * 0.42 + talk, sin(time * 0.3) * 0.1 * awake, 0.12 * (1.0 - awake)))
	for s: String in ["L", "R"]:
		var q := 1.0 if s == "L" else -1.0
		var up: float = lift if q * eggs.position.x > 0 else 0.0
		rig.pose.turns[rig.bone("Wing1." + s)] = Quaternion.from_euler(Vector3(0, 0, q * (up * 0.85 - 0.30)))
	for i in 4:
		rig.pose.turns[rig.bone("Tail%d" % (i + 1))] = Quaternion.from_euler(Vector3(-0.18, 0.32, 0))
	breath.light_energy = awake * (1.5 + 0.2 * br)
