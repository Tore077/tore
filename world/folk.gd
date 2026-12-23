class_name WFolk extends Node3D
## Қала халқы: жақын маңдағы қаланың көшелерімен жүреді.
const RACE := {sybyr = 1, terentau = 2, kuldi = 3}
const BODY := [Vector3(1, 1, 1), Vector3(.92, 1.08, .92), Vector3(1.26, .74, 1.26), Vector3(1.0, .64, 1.05)]
var g: WGround
var sites := []
var now := ""
var men := []
var sets := []
var most := 70

func setup(ground: WGround, places: WPlaces) -> void:
	g = ground
	for id in places.idx.sites:
		var s: Dictionary = places.idx.sites[id]
		if s.has("walk") and s.walk.size():
			sites.append({id = id, land = s.land, at = Vector2(s.c[0], s.c[1]), r = float(s.r), walk = s.walk})
	var m := ShaderMaterial.new()
	m.shader = load("res://world/folk.gdshader")
	m.set_shader_parameter("skins", load("res://world/data/skins.webp"))
	m.set_shader_parameter("light_map", load("res://world/data/light.png"))
	for w in 2:
		for l in 2:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = WMesh.make("folk", "folk%d_%d" % [w, l], {folk = m})
			mm.instance_count = 90
			mm.visible_instance_count = 0
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.custom_aabb = AABB(Vector3(-20000, -100, -10000), Vector3(40000, 2000, 20000))
			add_child(mi)
			sets.append(mm)

func follow(p: Vector3, dt: float, night: float) -> void:
	var best := {}
	var bd := 330.0
	for s in sites:
		var d: float = Vector2(p.x, p.z).distance_to(s.at) - s.r
		if d < bd:
			bd = d
			best = s
	var id: String = best.id if best else ""
	if id != now:
		now = id
		men.clear()
		if best:
			_fill(best)
	var n := [0, 0, 0, 0]
	var b := [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	if men.size():
		dt = minf(dt, .1)
		var show := int(men.size() * lerpf(1.0, .25, night))         # түнде көше босайды
		for i in show:
			var q: Dictionary = men[i]
			var w: PackedVector2Array = q.path
			var v: float = q.v
			if v > 0.0:
				q.t += q.dir * v * dt
				if q.t < 0.0 or q.t > q.len:
					q.dir = -q.dir
					q.t = clampf(q.t, 0.0, q.len)
			var s: float = q.t
			var k := 0
			while k < w.size() - 2 and s > q.cut[k + 1]:
				k += 1
			var a := w[k]
			var c := w[k + 1]
			var d := (c - a).normalized()
			var at: Vector2 = a + d * (s - float(q.cut[k])) + Vector2(-d.y, d.x) * float(q.side)
			var y := g.height(at.x, at.y)
			if y < .2:
				continue
			d *= q.dir
			var to := atan2(-d.x, -d.y) if v > 0.0 else float(q.face)
			q.yaw = lerp_angle(q.yaw, to, 1.0 - exp(-dt * 5.0))
			q.ph += dt * v * 4.4 / BODY[q.race].y
			var l := Vector3(at.x, y, at.y).distance_to(p)
			if l > 420.0:
				continue
			var j: int = q.sex * 2 + (0 if l < 45.0 else 1)
			var co := cos(q.yaw)
			var si := sin(q.yaw)
			var z: Vector3 = BODY[q.race] * q.k
			b[j].append_array([co * z.x, 0, si * z.z, at.x, 0, z.y, 0, y, -si * z.x, 0, co * z.z, at.y, q.hue, q.ph, q.race, v])
			n[j] += 1
	for j in 4:
		sets[j].visible_instance_count = n[j]
		if n[j]:
			b[j].resize(90 * 16)
			sets[j].buffer = b[j]

func _fill(s: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(s.id)
	var total := 0.0
	var W := []
	for w in s.walk:
		var p := PackedVector2Array()
		var cut := PackedFloat32Array([0.0])
		for i in range(0, w.size(), 2):
			p.append(Vector2(w[i], w[i + 1]))
			if p.size() > 1:
				cut.append(cut[-1] + p[-1].distance_to(p[-2]))
		if cut[-1] > 12.0:
			W.append([p, cut])
			total += cut[-1]
	if W.is_empty():
		return
	for i in mini(most, int(total / 13.0) + 5):
		var x := r.randf() * total
		for w in W:
			if x < w[1][-1]:
				men.append({path = w[0], cut = w[1], len = w[1][-1], t = x, dir = 1.0 if r.randf() < .5 else -1.0, side = r.randf_range(-2.1, 2.1), v = 0.0 if r.randf() < .22 else r.randf_range(.8, 1.5), yaw = 0.0, face = r.randf() * TAU, ph = r.randf() * 6.0, hue = r.randf(), sex = 1 if r.randf() < .48 else 0, race = RACE.get(s.land, 0), k = r.randf_range(.92, 1.07)})
				break
			x -= w[1][-1]
