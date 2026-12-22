class_name Folk
## Ұрыспайтын кейіпкерлер мен сахна алыптары: гном, грифон, алып, кракен.

class Gnome extends Node3D:
	var g
	var rig: Rig
	func _init(game, tone := Color("b23f2c")) -> void:
		g = game
		rig = Rig.new("monarch", 0.52, {"Gold": [Color("d8a045"), 0.2, 0.9], "Metal": [Color("8a5a34")], "Metal_Dark": [Color("5d3b24")], "Blue": [Color("2f5a72")], "DarkBlue": [Color("24465c")], "Black": [Color("2a1d18")], "Grey": [Color("6b4a2e")], "White": [Color("f2e8d8"), 0.1], "Skin": [Color("d79a76"), 0.04]})
		add_child(rig)
		rig.pose.scales[rig.bone("Head")] = Vector3.ONE * 1.75
		var head := rig.hold("Head")
		var hat := Kit.mat(tone, 0.06, 0.3)
		Kit.part(head, Kit.tube([Vector3(0, 0.05, 0), Vector3(0, 0.16, -0.01), Vector3(0.01, 0.27, -0.03), Vector3(0.05, 0.36, -0.08), Vector3(0.11, 0.38, -0.13)], 0.108, 0.012, 14), hat)
		Kit.part(head, Kit.cone(0.112, 0.118, 0.035, 16), Kit.mat(Color("4a3020"), 0.0, 0.3), Vector3(0, 0.055, 0))
		Kit.part(head, Kit.lump(0.028, 0.2, 3, 12), Kit.mat(Color("e08a68"), 0.06, 0.2), Vector3(0, 0.0, 0.1))
		Kit.part(head, Kit.tube([Vector3(0, -0.05, 0.07), Vector3(0, -0.14, 0.12), Vector3(0, -0.27, 0.12)], 0.075, 0.008, 10), Kit.mat(Color("f2e8d8"), 0.08, 0.5))
		var pack := rig.hold("Chest")
		Kit.part(pack, Kit.lump(0.16, 0.2, 6, 14), Kit.rock(Color("7a5636"), Color("33221a"), 0.2, 2.0, 0.08), Vector3(0, 0.02, -0.16), Vector3.ZERO, Vector3(1, 1.15, 0.75))
		Kit.part(pack, Kit.cone(0.012, 0.012, 0.44, 6), Kit.mat(Color("4a3020")), Vector3(0.1, 0.16, -0.2), Vector3(0, 0, -24))
		Kit.part(pack, Kit.box(0.15, 0.07, 0.07), Kit.mat(Color("9aa3b5"), 0.05), Vector3(0.18, 0.34, -0.2), Vector3(0, 0, -24))
	func _process(dt: float) -> void:
		Kit.face(self, g.hero.global_position - global_position, dt, 5)
		rig.play("Wave" if g.speaking == self else "Idle_Neutral", 0.9, 0.3)

## Элфтердің рунасы: қалқып тұрған жарық белгі.
class Rune extends Node3D:
	var g
	var lit := true
	var mat: ShaderMaterial
	var lamp: OmniLight3D
	func _init(game) -> void:
		g = game
		mat = Kit.mat(Color("6ff0d8"), 2.2, 0.0).duplicate()
		for s in [-1, 1]:
			Kit.part(self, Kit.tube(range(15).map(func(i: int):
				var a := i * 0.42
				var r := 0.34 - i * 0.019
				return Vector3(s * (0.06 + r * sin(a) * 0.9), 0.1 - r * cos(a), 0)), 0.026, 0.02, 6), mat)
		Kit.part(self, Kit.tube([Vector3(0, -0.52, 0), Vector3(0, 0.0, 0), Vector3(0, 0.5, 0)], 0.012, 0.03, 6), mat)
		lamp = Kit.lamp(self, Color("6ff0d8"), 1.6, 5)
	func _process(dt: float) -> void:
		mat.set_shader_parameter("glow", lerpf(mat.get_shader_parameter("glow"), 2.4 + sin(g.time * 2.0) * 0.5 if lit else 0.05, dt * 4.0))
		lamp.light_energy = lerpf(lamp.light_energy, 1.8 if lit else 0.0, dt * 4.0)
		rotation.y = sin(g.time * 0.8) * 0.5

class Rag extends Node3D:
	var g
	var seedy := randf() * 9.0
	func _init(game, c: Color, l: float) -> void:
		g = game
		Kit.part(self, Kit.tris([Vector3(-0.045, 0, 0), Vector3(0.045, 0, 0), Vector3(-0.05, -l * 0.5, 0.06), Vector3(0.045, 0, 0), Vector3(0.05, -l * 0.5, 0.06), Vector3(-0.05, -l * 0.5, 0.06), Vector3(-0.05, -l * 0.5, 0.06), Vector3(0.05, -l * 0.5, 0.06), Vector3(0.01, -l, 0)]), Kit.mat(c, 0.05, 0.2))
	func _process(_dt: float) -> void:
		rotation = Vector3(sin(g.time * 1.8 + seedy) * 0.25, seedy, 0.5 + sin(g.time * 2.3 + seedy) * 0.3)

class Griffin extends Node3D:
	var g
	var wings := []
	var tips := []
	var mid := Vector3.ZERO
	var reach := 34.0
	func _init(game, at: Vector3) -> void:
		g = game
		mid = at
		var gold := Kit.mat(Color("b88a4e"), 0.12, 0.9)
		var white := Kit.mat(Color("efe6d8"), 0.2, 0.9)
		var dark := Kit.mat(Color("5a4030"), 0.05, 1.0)
		var beak := Kit.mat(Color("ffbe4a"), 0.4, 0.7)
		Kit.part(self, Kit.tube([Vector3(0, 0, 1.2), Vector3(0, -0.1, 0), Vector3(0, 0, -1.6)], 0.62, 0.42, 9), gold)
		Kit.part(self, Kit.tube([Vector3(0, 0.05, 0.9), Vector3(0, 0.35, 1.6), Vector3(0, 0.6, 2.0)], 0.6, 0.36, 9), white)
		Kit.part(self, Kit.ball(0.42, 12, 8), white, Vector3(0, 0.72, 2.2))
		Kit.part(self, Kit.tube([Vector3(0, 0.75, 2.5), Vector3(0, 0.7, 2.85), Vector3(0, 0.45, 3.0)], 0.2, 0.02, 7), beak)
		Kit.part(self, Kit.tube([Vector3(0, 0, -1.6), Vector3(0, -0.1, -2.6), Vector3(0, 0.2, -3.5)], 0.1, 0.06, 6), gold)
		Kit.part(self, Kit.ball(0.22, 8, 5), dark, Vector3(0, 0.22, -3.6), Vector3.ZERO, Vector3(1, 1, 1.6))
		for s in [-1, 1]:
			for z in [0.8, -1.3]:
				Kit.part(self, Kit.tube([Vector3(0.32 * s, -0.3, z), Vector3(0.36 * s, -0.8, z - 0.3), Vector3(0.36 * s, -1.0, z - 0.8)], 0.2, 0.08, 7), beak if z > 0 else gold)
			var w := Kit.pivot(self, Vector3(0.4 * s, 0.3, 0.6))
			for f in 5:
				Kit.part(w, Kit.tris([Vector3(0.5 * f * s, 0, 0.3), Vector3((0.5 * f + 0.7) * s, 0, 0.3), Vector3((0.55 * f + 0.4) * s, 0, -1.7)]), gold if f % 2 else dark)
			var tip := Kit.pivot(w, Vector3(2.6 * s, 0, 0))
			for f in 6:
				Kit.part(tip, Kit.tris([Vector3(0.4 * f * s, 0, 0.3 - f * 0.05), Vector3((0.4 * f + 0.6) * s, 0, 0.25 - f * 0.07), Vector3((0.62 * f + 0.6) * s, 0, -1.9 + f * 0.12)]), dark if f % 2 else white)
			wings.append(w)
			tips.append(tip)
	func _process(_dt: float) -> void:
		var a: float = g.time * 0.26
		position = mid + Vector3(cos(a) * reach, sin(a * 2.0) * 3.0, sin(a) * reach)
		rotation = Vector3(0, -a, 0)
		rotate_object_local(Vector3(0, 0, 1), 0.35)
		var b := sin(g.time * 3.2) * (0.35 + 0.35 * maxf(sin(g.time * 0.6), 0.0))
		for i in 2:
			var s := 1 if i else -1
			wings[i].rotation.z = s * (0.18 + b)
			tips[i].rotation.z = s * (0.1 + sin(g.time * 3.2 - 0.9) * 0.4)

class Giant extends Node3D:
	var g
	var chest: Node3D
	var head: Node3D
	var eyes: ShaderMaterial
	var hand: Node3D
	var ice: Node3D
	func _init(game) -> void:
		g = game
		var rock := Kit.rock(Color("626b88"), Color("232838"), 1.0, 0.09, 1.8)
		var pale := Kit.rock(Color("a9b4d0"), Color("4a5470"), 0.8, 0.14, 1.0)
		eyes = Kit.mat(Color("7fe0ff"), 0.0, 0.0).duplicate()
		chest = Kit.pivot(self, Vector3(0, 11, 0))
		Kit.part(chest, Kit.lump(9.5, 0.45, 3, 36), rock, Vector3.ZERO, Vector3(8, 0, 0), Vector3(1.2, 1.15, 0.9))
		Kit.part(self, Kit.lump(9, 0.4, 5, 32), rock, Vector3(0, 3, 1), Vector3.ZERO, Vector3(1.5, 0.8, 1.15))
		head = Kit.pivot(chest, Vector3(0, 13.4, 4.4), Vector3(22, 0, 0))
		Kit.part(head, Kit.lump(4.8, 0.35, 11, 32), rock, Vector3(0, 0.4, -0.4), Vector3.ZERO, Vector3(1.0, 1.15, 1))
		Kit.part(head, Kit.lump(3.6, 0.4, 12, 24), rock, Vector3(0, -3.2, 1.6), Vector3.ZERO, Vector3(1.05, 0.8, 0.95))
		Kit.part(head, Kit.tube([Vector3(-4.0, 1.3, 2.6), Vector3(-1.9, 2.0, 4.2), Vector3(0, 1.5, 4.7), Vector3(1.9, 2.0, 4.2), Vector3(4.0, 1.3, 2.6)], 0.95, 0.95, 9), rock)
		Kit.part(head, Kit.tube([Vector3(0, 1.4, 4.4), Vector3(0, -0.2, 5.4), Vector3(0, -1.2, 5.3)], 0.6, 1.0, 9), rock)
		for i in 15:
			var u := (i - 7) / 7.0
			var l := 7.5 - absf(u) * 3.0 + (i % 3) * 0.8
			Kit.part(head, Kit.tube([Vector3(u * 3.6, -2.8 + absf(u) * 1.4, 3.9 - absf(u) * 2.2), Vector3(u * 3.4, -2.8 - l * 0.5, 4.8 - absf(u) * 2.0), Vector3(u * 2.6, -2.8 - l, 4.0 - absf(u) * 1.6)], 0.8, 0.08, 7), pale)
		for s in [-1, 1]:
			Kit.part(head, Kit.ball(0.72, 12, 8), eyes, Vector3(1.85 * s, 0.45, 4.05), Vector3.ZERO, Vector3(1.35, 0.55, 0.6))
			Kit.part(head, Kit.tube([Vector3(3.6 * s, 2.6, 0), Vector3(7.0 * s, 3.8, 0), Vector3(8.8 * s, 7.0, 1.0), Vector3(8.0 * s, 10.2, 2.6)], 1.25, 0.12, 10), pale)
			Kit.part(chest, Kit.lump(6.4, 0.5, 20 + s, 28), rock, Vector3(12.0 * s, 7.6, 0), Vector3.ZERO, Vector3(1.15, 0.95, 1.1))
		# Оң қолы тізеде, сол қолы ойыншыға қарай созылған
		Kit.part(self, Kit.tube([Vector3(-14, 17, 1), Vector3(-17, 9, 6), Vector3(-11, 5.5, 13)], 3.7, 2.5, 12), rock)
		Kit.part(self, Kit.tube([Vector3(14, 17, 1), Vector3(17, 8, 8), Vector3(9, 2.0, 18)], 3.7, 2.2, 12), rock)
		for s in [-1, 1]:
			Kit.part(self, Kit.tube([Vector3(6 * s, 3, 3), Vector3(11 * s, 9.5, 11), Vector3(10 * s, -1, 16)], 4.6, 3.0, 12), rock)
		hand = Kit.pivot(self, Vector3(8, 1.4, 19))
		Kit.part(hand, Kit.lump(2.2, 0.3, 31, 24), rock, Vector3.ZERO, Vector3.ZERO, Vector3(1.25, 0.55, 1.1))
		for i in 4:
			Kit.part(hand, Kit.tube([Vector3((i - 1.5) * 1.1, 0.1, 1.6), Vector3((i - 1.5) * 1.25, 0.6, 3.2), Vector3((i - 1.5) * 1.2, -0.3, 4.4)], 0.62, 0.36, 9), rock)
		ice = Kit.pivot(hand)
		var im := Kit.rock(Color("bfe6ff"), Color("5a9fd0"), 0.0, 0.4, 0.3, 0.12, 0.15)
		for i in 12:
			var a := i * 2.4
			Kit.part(ice, Kit.cone(0, 0.42, 1.6 + (i % 4) * 0.6, 6), im, Vector3(cos(a) * 1.9, 0.5, 1.4 + sin(a) * 2.2), Vector3(sin(a) * 26, 0, -cos(a) * 26))
	func wake() -> void:
		create_tween().tween_method(func(v): eyes.set_shader_parameter("glow", v), 0.0, 5.0, 1.6)
		create_tween().tween_property(head, "rotation:y", 0.28, 4.0).set_trans(Tween.TRANS_SINE)
	func thaw() -> void:
		Kit.burst(g.world, hand.global_position + Vector3(0, 1, 0), Color("bfe6ff"), 80, 8.0, 0.09)
		create_tween().tween_property(ice, "scale", Vector3(1.1, 0.01, 1.1), 1.0)
	func _process(_dt: float) -> void:
		var b := sin(g.time * 0.55) * 0.012
		chest.scale = Vector3(1 + b, 1 + b * 1.5, 1 + b)

static func tentacle(parent: Node3D, at: Vector3, tall: float, lean: float) -> Node3D:
	var skin := Kit.rock(Color("7d4a86"), Color("2e1b42"), 0.35, 0.45, 0.35, 0.05, 0.4)
	var cup := Kit.mat(Color("e59ab0"), 0.25, 0.4)
	var n := Kit.pivot(parent, at, Vector3(0, lean * 60, 0))
	var pts := []
	for i in 15:
		var u := i / 14.0
		var curl := pow(u, 2.2) * 5.2
		pts.append(Vector3(sin(curl) * tall * 0.24 * (0.4 + u), tall * (u - 0.34 * pow(u, 3.0)) - (1.0 - cos(curl)) * tall * 0.07, sin(u * 3.0) * 0.6))
	Kit.part(n, Kit.tube(pts, tall * 0.13, tall * 0.012, 16), skin)
	for i in range(2, 13):
		for s in [-1, 1]:
			var r := tall * lerpf(0.13, 0.012, i / 14.0)
			Kit.part(n, Kit.ball(r * 0.32, 8, 5), cup, pts[i] + Vector3(r * 0.5 * s, 0, r * 0.85), Vector3.ZERO, Vector3(1, 1, 0.5))
	for i in 8:
		var a := TAU * i / 8.0
		Kit.part(n, Kit.cone(0, tall * 0.06, tall * (0.16 + 0.07 * (i % 3)), 5), Kit.rock(Color("bfe6ff"), Color("5a9fd0"), 0.0, 0.5, 0.3, 0.1, 0.15), Vector3(cos(a), 0.02, sin(a)) * tall * 0.17, Vector3(sin(a) * 24, 0, -cos(a) * 24))
	return n
