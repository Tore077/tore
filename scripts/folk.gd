class_name Folk
## Ұрыспайтын кейіпкерлер мен сахна алыптары: гном, грифон, алып, кракен.

class Gnome extends Node3D:
	var g
	var body: Node3D
	var arms := []
	func _init(game) -> void:
		g = game
		var blue := Kit.mat(Color("3f5f8a"), 0.05, 0.6)
		var hat := Kit.mat(Color("c8553a"), 0.1, 0.7)
		var skin := Kit.mat(Color("e0a884"), 0.05, 0.3)
		var beard := Kit.mat(Color("efe3d0"), 0.12, 0.9)
		var dark := Kit.mat(Color("33251f"))
		body = Kit.pivot(self)
		for s in [-1, 1]:
			Kit.part(body, Kit.ball(0.13, 9, 6), dark, Vector3(0.14 * s, 0.09, 0.05), Vector3.ZERO, Vector3(0.9, 0.75, 1.5))
			var a := Kit.pivot(body, Vector3(0.3 * s, 0.68, 0))
			Kit.part(a, Kit.cone(0.08, 0.1, 0.36, 8), blue, Vector3(0, -0.17, 0))
			Kit.part(a, Kit.ball(0.08, 8, 5), skin, Vector3(0, -0.38, 0))
			arms.append(a)
			Kit.part(body, Kit.ball(0.028, 8, 5), dark, Vector3(0.085 * s, 1.03, 0.235))
			Kit.part(body, Kit.ball(0.07, 8, 5), beard, Vector3(0.09 * s, 1.09, 0.225), Vector3(0, 0, -14 * s), Vector3(1.1, 0.35, 0.5))
			Kit.part(body, Kit.ball(0.06, 8, 5), skin, Vector3(0.25 * s, 1.0, 0.02))
		Kit.part(body, Kit.cone(0.22, 0.33, 0.6, 11), blue, Vector3(0, 0.46, 0))
		Kit.part(body, Kit.cone(0.315, 0.325, 0.09, 11), dark, Vector3(0, 0.42, 0))
		Kit.part(body, Kit.box(0.12, 0.1, 0.04), Kit.mat(Color("ffcf6a"), 0.5), Vector3(0, 0.42, 0.32))
		Kit.part(body, Kit.ball(0.24, 14, 8), skin, Vector3(0, 0.98, 0.02))
		Kit.part(body, Kit.ball(0.07, 8, 6), Kit.mat(Color("e58a6a"), 0.05, 0.2), Vector3(0, 0.96, 0.27))
		Kit.part(body, Kit.tube([Vector3(0, 0.9, 0.16), Vector3(0, 0.7, 0.3), Vector3(0, 0.42, 0.34)], 0.2, 0.03, 9), beard)
		Kit.part(body, Kit.cone(0.26, 0.29, 0.1, 12), dark, Vector3(0, 1.14, 0))
		Kit.part(body, Kit.tube([Vector3(0, 1.16, 0), Vector3(0, 1.45, -0.03), Vector3(0.06, 1.68, -0.12), Vector3(0.16, 1.74, -0.24)], 0.25, 0.03, 10), hat)
		Kit.part(body, Kit.box(0.44, 0.46, 0.26), Kit.mat(Color("6b4a2e")), Vector3(0, 0.66, -0.34))
		Kit.part(body, Kit.cone(0.02, 0.02, 0.6, 5), dark, Vector3(0.2, 0.95, -0.36), Vector3(0, 0, -20))
		Kit.part(body, Kit.box(0.24, 0.12, 0.12), Kit.mat(Color("9aa3b5"), 0.1), Vector3(0.31, 1.24, -0.36), Vector3(0, 0, -20))
	func _process(dt: float) -> void:
		var talk: bool = g.speaking == self
		Kit.face(self, g.hero.global_position - global_position, dt, 5)
		body.scale.y = 1.0 + sin(g.time * (9.0 if talk else 2.0)) * (0.03 if talk else 0.012)
		for i in 2:
			arms[i].rotation.x = -0.9 - sin(g.time * 7.0 + i * 2.0) * 0.6 if talk else -0.15
			arms[i].rotation.z = (0.4 if i else -0.4)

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
	var awake := false
	func _init(game) -> void:
		g = game
		var rock := Kit.mat(Color("4b5470"), 0.0, 1.0, 0.95)
		var deep := Kit.mat(Color("363d57"), 0.0, 1.0, 0.8)
		var pale := Kit.mat(Color("8d9cc0"), 0.05, 1.0)
		var pine := Kit.mat(Color("22404a"), 0.0, 1.0, 0.8)
		eyes = Kit.mat(Color("7fe0ff"), 0.0, 0.0).duplicate()
		chest = Kit.pivot(self, Vector3(0, 11, 0))
		Kit.part(chest, Kit.ball(9.5, 13, 8), rock, Vector3(0, 0, 0), Vector3(10, 20, 0), Vector3(1.25, 1.2, 0.95))
		Kit.part(self, Kit.ball(8, 11, 6), deep, Vector3(0, 4, 2), Vector3.ZERO, Vector3(1.6, 0.9, 1.2))
		head = Kit.pivot(chest, Vector3(0, 13.5, 4.5), Vector3(24, 0, 0))
		Kit.part(head, Kit.ball(5, 9, 6), rock, Vector3(0, 0.6, -0.6), Vector3(0, 12, 0), Vector3(1.1, 1, 1))
		Kit.part(head, Kit.box(7.4, 5.5, 6), rock, Vector3(0, -2.6, 1.0), Vector3(8, 0, 0))
		Kit.part(head, Kit.box(8, 1.6, 2.6), deep, Vector3(0, 1.4, 3.6), Vector3(12, 0, 0))
		Kit.part(head, Kit.cone(0.6, 1.3, 3, 5), rock, Vector3(0, -0.7, 5), Vector3(16, 0, 0))
		for i in 7:
			Kit.part(head, Kit.cone(0.2, 1.3, 5.0 + (i % 3) * 1.6, 5), pale, Vector3((i - 3) * 1.15, -4.6, 3.2 - absf(i - 3) * 0.5), Vector3(180, 0, 0))
		for s in [-1, 1]:
			Kit.part(head, Kit.ball(0.75, 10, 6), eyes, Vector3(1.9 * s, 0.25, 4.45), Vector3.ZERO, Vector3(1.4, 0.55, 0.6))
			Kit.part(chest, Kit.ball(6.6, 8, 5), rock, Vector3(12.5 * s, 8, 0), Vector3(10, 30 * s, 15 * s), Vector3(1.15, 0.95, 1.1))
			for i in 3:
				Kit.part(chest, Kit.cone(0.2, 1.7, 5.5 - i, 5), deep, Vector3((10.5 + i * 2.6) * s, 14.5 - i * 1.6, -1), Vector3(0, 0, -16 * s * (i + 1)))
			Kit.part(head, Kit.tube([Vector3(4 * s, 2.5, 0), Vector3(7.5 * s, 4, 0), Vector3(8.6 * s, 7.6, 1.5)], 1.2, 0.15, 6), deep)
			Kit.part(chest, Kit.tube([Vector3(13 * s, 4, 1), Vector3(16 * s, -4, 5), Vector3(11 * s, -9, 13)], 3.6, 2.6, 8), rock)
			Kit.part(self, Kit.tube([Vector3(7 * s, 4, 4), Vector3(12 * s, 11, 13), Vector3(11 * s, 1, 18)], 5, 3.4, 8), deep)
			Kit.part(self, Kit.ball(3.6, 9, 6), rock, Vector3(11 * s, 1.5, 17))
		for i in 11:
			var a := i * 1.9
			Kit.part(chest, Kit.cone(0, 0.9, 3.6, 6), pine, Vector3(cos(a) * 9, 9.6 - absf(cos(a)) * 1.5, sin(a) * 4 - 3))
	func wake() -> void:
		awake = true
		create_tween().tween_method(func(v): eyes.set_shader_parameter("glow", v), 0.0, 5.0, 1.6)
		create_tween().tween_property(head, "rotation:y", 0.35, 4.0).set_trans(Tween.TRANS_SINE)
	func _process(_dt: float) -> void:
		var b := sin(g.time * 0.55) * 0.012
		chest.scale = Vector3(1 + b, 1 + b * 1.5, 1 + b)

static func tentacle(parent: Node3D, at: Vector3, tall: float, lean: float) -> void:
	var skin := Kit.mat(Color("6a3f78"), 0.12, 0.7, 0.55)
	var cup := Kit.mat(Color("e59ab0"), 0.25, 0.4)
	var n := Kit.pivot(parent, at, Vector3(0, lean * 60, 0))
	var pts := []
	for i in 15:
		var u := i / 14.0
		var curl := pow(u, 2.2) * 5.2
		pts.append(Vector3(sin(curl) * tall * 0.24 * (0.4 + u), tall * (u - 0.34 * pow(u, 3.0)) - (1.0 - cos(curl)) * tall * 0.07, sin(u * 3.0) * 0.6))
	Kit.part(n, Kit.tube(pts, tall * 0.13, tall * 0.012, 10), skin)
	for i in range(2, 13):
		for s in [-1, 1]:
			var r := tall * lerpf(0.13, 0.012, i / 14.0)
			Kit.part(n, Kit.ball(r * 0.32, 8, 5), cup, pts[i] + Vector3(r * 0.5 * s, 0, r * 0.85), Vector3.ZERO, Vector3(1, 1, 0.5))
	for i in 8:
		var a := TAU * i / 8.0
		Kit.part(n, Kit.cone(0, tall * 0.06, tall * (0.16 + 0.07 * (i % 3)), 5), Kit.mat(Color("9fd4f2"), 0.3, 1.0), Vector3(cos(a), 0.02, sin(a)) * tall * 0.17, Vector3(sin(a) * 24, 0, -cos(a) * 24))
