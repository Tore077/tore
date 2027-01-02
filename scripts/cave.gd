class_name Cave extends Node3D
## Айдаһардың үңгірі. Ортасында анасының сүйектері, арасында ұя.

const R := 11.5
const NEST := Vector3(0, 0, -1)
const EXIT := Vector3(0, 0, -11.2)
var kind := "cave"
var g
var torches := []
var ice: MeshInstance3D
var egg: Node3D
var open := false

func _init(game) -> void:
	g = game
	seed(5)
	var noise := FastNoiseLite.new()
	noise.seed = 3
	noise.frequency = 0.11
	var rock := Kit.rock(Color("6d6078"), Color("1f1b2c"), 0.0, 0.16, 1.4)
	var warm := Kit.rock(Color("6e5a5c"), Color("241c26"), 0.0, 0.3, 0.7)
	var bone := Kit.rock(Color("d9c8a8"), Color("a8977c"), 0.0, 0.5, 0.12, 0.02)
	# Күмбез: сфераның төбелері шумен ығысқан, шығар жолға қарай созылған
	var arr := Kit.ball(16, 72, 36).get_mesh_arrays()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in vs.size():
		var v := vs[i]
		v *= 1.0 + noise.get_noise_3dv(v) * 0.42
		v.y = maxf(v.y * 0.72, -0.4)
		if v.z < -9.0 and absf(v.x) < 3.2 and v.y < 4.4:
			v.z -= 9.0
		vs[i] = v
	arr[Mesh.ARRAY_VERTEX] = vs
	Kit.part(self, Kit.smooth(arr), rock)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-18, 18, 2):
		for z in range(-26, 18, 2):
			var q := [Vector3(x, 0, z), Vector3(x + 2, 0, z), Vector3(x, 0, z + 2), Vector3(x + 2, 0, z + 2)]
			for i in 4:
				q[i].y = noise.get_noise_2d(q[i].x * 3, q[i].z * 3) * 0.16 - 0.04
			for i in [0, 1, 2, 2, 1, 3]:
				st.add_vertex(q[i])
	st.generate_normals()
	Kit.part(self, st.commit(), warm)
	for i in 34:
		var a := randf() * TAU
		if absf(wrapf(a + PI / 2, -PI, PI)) < 0.34:
			continue
		var r := randf_range(12.0, 14.5)
		var h := randf_range(1.2, 4.2)
		Kit.part(self, Kit.cone(0.04, randf_range(0.4, 0.95), h, 14), rock if i % 2 else warm, Vector3(cos(a) * r, h / 2 - 0.2, sin(a) * r), Vector3(randf() * 10, randf() * 90, 0))
		var b := randf() * TAU
		var br := randf_range(3, 11)
		var bh := randf_range(1.2, 3.6)
		Kit.part(self, Kit.cone(randf_range(0.3, 0.7), 0.02, bh, 14), rock, Vector3(cos(b) * br, 11.2 - br * 0.32 - bh / 2, sin(b) * br))
	for c in [Vector3(-10.5, 0, 4), Vector3(10.8, 0, 5), Vector3(11, 0, -5.5), Vector3(-9.6, 0, -7)]:
		for i in 5:
			Kit.part(self, Kit.cone(0, 0.2, randf_range(0.7, 1.9), 5), Kit.mat(Color("4fd6d0"), 1.1, 1.0), c + Vector3(randf_range(-0.6, 0.6), 0.45, randf_range(-0.6, 0.6)), Vector3(randf_range(-26, 26), 0, randf_range(-26, 26)))
		Kit.lamp(self, Color("4fd6d0"), 1.3, 6, c + Vector3(0, 1.4, 0))
	# Анасының сүйектері
	for i in 8:
		var z := 6.4 - i * 1.55
		var w: float = [2.4, 3.1, 3.6, 3.8, 3.7, 3.3, 2.8, 2.2][i]
		for s in [-1, 1]:
			var pts := []
			var cut := 6 if (i * 2 + s) % 5 == 0 else 9
			for k in cut:
				var an := k / 8.0 * PI * 0.5
				pts.append(Vector3(cos(an) * w * s, sin(an) * (w + 0.7), z + sin(an) * 0.4))
			Kit.part(self, Kit.tube(pts, 0.2, 0.13, 12), bone)
		Kit.part(self, Kit.ball(0.36, 8, 6), bone, Vector3(0, w + 0.75, z + 0.4), Vector3.ZERO, Vector3(1, 0.8, 1.5))
		Kit.part(self, Kit.cone(0, 0.16, 0.9, 5), bone, Vector3(0, w + 1.35, z + 0.4))
	var skull := Kit.pivot(self, Vector3(4.6, 0.95, -7.6), Vector3(4, 28, 8))
	Kit.part(skull, Kit.lump(1.25, 0.12, 3, 26), bone, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.85, 1.1))
	Kit.part(skull, Kit.tube([Vector3(0, -0.1, 0.6), Vector3(0, -0.2, 1.9), Vector3(0, -0.4, 3.0)], 0.85, 0.4, 16), bone)
	for s in [-1, 1]:
		Kit.part(skull, Kit.ball(0.36, 9, 6), Kit.mat(Color("120d16")), Vector3(0.68 * s, 0.3, 0.85))
		Kit.part(skull, Kit.tube([Vector3(0.7 * s, 0.7, -0.5), Vector3(1.3 * s, 1.5, -1.3), Vector3(1.2 * s, 2.3, -2.5)], 0.3, 0.03, 7), bone)
		for i in 5:
			Kit.part(skull, Kit.cone(0.1, 0, 0.42, 5), bone, Vector3((0.62 - i * 0.05) * s, -0.75, 1.3 + i * 0.38))
	# Ұя
	Kit.part(self, Kit.cone(1.4, 1.75, 0.16, 16), Kit.mat(Color("2b2630")), NEST + Vector3(0, 0.08, 0))
	for i in 15:
		var a := TAU * i / 15.0
		Kit.part(self, Kit.lump(0.34, 0.5, i, 12), warm, NEST + Vector3(cos(a) * 1.65, 0.12, sin(a) * 1.65), Vector3(randf() * 90, randf() * 90, 0), Vector3(1, 0.8, 1.2))
	egg = Kit.pivot(self, NEST + Vector3(0, 0.15, 0))
	var shell := Kit.rock(Color("d8a56c"), Color("a8703f"), 0.0, 1.8, 0.08, 0.1, 0.5)
	for i in 9:
		var a := TAU * i / 9.0
		var w := TAU / 18.0
		var h := 0.16 + 0.07 * ((i * 5) % 3)
		var p := func(u: float, r: float, y: float) -> Vector3: return Vector3(cos(a + u) * r, y, sin(a + u) * r)
		Kit.part(egg, Kit.tris([p.call(-w, 0.46, 0), p.call(w, 0.46, 0), p.call(-w, 0.66, h * 0.7), p.call(w, 0.46, 0), p.call(w, 0.66, h * 0.7), p.call(-w, 0.66, h * 0.7), p.call(-w, 0.66, h * 0.7), p.call(w, 0.66, h * 0.7), p.call(0.1, 0.72, h * 1.7)]), shell)
	Kit.lamp(self, Color("ff8a3c"), 3.4, 9, NEST + Vector3(0, 1.3, 0)).shadow_enabled = true
	Kit.sparks(self, Color(1, 0.62, 0.25), 40, 3.2, 0.025, {speed = 0.9, radius = 1.3, pos = NEST + Vector3(0, 0.2, 0), to = Color(1, 0.2, 0.05)})
	for p in [Vector3(-7.6, 0, 1.5), Vector3(8.2, 0, -0.5), Vector3(-5.2, 0, -7.4)]:
		var n := Kit.pivot(self, p)
		for i in 3:
			var a := TAU * i / 3.0
			Kit.part(n, Kit.cone(0.05, 0.07, 1.1, 6), Kit.rock(Color("5a4030"), Color("1c1412"), 0.0, 1.4, 0.2), Vector3(cos(a) * 0.3, 0.5, sin(a) * 0.3), Vector3(sin(a) * 14, 0, -cos(a) * 14))
		Kit.part(n, Kit.cone(0.55, 0.3, 0.36, 20), Kit.rock(Color("b07a45"), Color("4a2e1c"), 0.0, 1.2, 0.1, 0.03, 0.45), Vector3(0, 1.12, 0))
		Kit.part(n, Kit.cone(0.47, 0.47, 0.03, 10), Kit.mat(Color("1d1518")), Vector3(0, 1.3, 0))
		torches.append({node = n, lit = false})
	var im := StandardMaterial3D.new()
	im.albedo_color = Color(0.55, 0.8, 1.0, 0.86)
	im.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	im.emission_enabled = true
	im.emission = Color(0.16, 0.36, 0.62)
	im.roughness = 0.1
	var crag := Kit.lump(1, 0.35, 4, 24)
	ice = Kit.part(self, crag, im, Vector3(0, 1.6, -14.2), Vector3(20, 15, 0), Vector3(4.0, 3.6, 1.3))
	Kit.part(self, Kit.box(9, 7, 0.1), Kit.mat(Color("8fb6ea"), 0.9, 0.0), Vector3(0, 3, -22.5))
	Kit.lamp(self, Color("8ab8ff"), 2.4, 12, Vector3(0, 4.2, -11.0))

func clear_at(p: Vector3) -> bool:
	if open and absf(p.x) < 1.7 and p.z < -8 and p.z > -19:
		return true
	if Vector2(p.x, p.z).length() > R:
		return false
	for t in torches:
		if Kit.flat(p - t.node.position).length() < 0.95:
			return false
	return true

func height(_p: Vector3) -> float:
	return 0.0

func camera(p: Vector3) -> Vector3:
	var f := Vector2(p.x, p.z)
	if f.length() > 12.4 and not (open and absf(p.x) < 2.0 and p.z < 0):
		f = f.normalized() * 12.4
	return Vector3(f.x, clampf(p.y, 0.35, 7.0), f.y)

func light(i: int) -> void:
	var t: Dictionary = torches[i]
	t.lit = true
	Kit.sparks(t.node, Color(1.0, 0.72, 0.28), 60, 0.8, 0.13, {speed = 2.6, radius = 0.32, spread = 12.0, pos = Vector3(0, 1.35, 0), to = Color(0.85, 0.1, 0.02)})
	var l := Kit.lamp(t.node, Color("ff9a48"), 0, 12, Vector3(0, 2.3, 0))
	create_tween().tween_property(l, "light_energy", 3.6, 0.8)

func melt() -> void:
	open = true
	g.sfx("ice")
	Kit.burst(self, ice.position, Color("bfe4ff"), 70, 7.0, 0.09)
	var tw := create_tween()
	tw.tween_property(ice, "scale", Vector3(4.4, 0.05, 1.8), 1.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(ice, "position:y", 0.02, 1.6)

func boom(_from: Vector3, _to: Vector3) -> float:
	return 1.0
