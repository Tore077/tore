class_name Fort extends Node3D
## Қирайтын құрылыстар: әр тас пен бөрене бөлек дене. Тірегінен айырылған бөлік өзі құлайды, ағаш жанады.

class Piece extends RefCounted:
	var body: RigidBody3D
	var mesh: MeshInstance3D
	var half := Vector3.ONE
	var box := AABB()          # әлемдегі орны
	var wood := false
	var free := false
	var anchor := false
	var links := []
	var group := 0
	var heat := 0.0
	var burn := -1.0           # қалған жану уақыты
	var life := 0.0
	var flame: CPUParticles3D

const LAYER := 4
var g
var pieces := []
var groups := []               # {list, box, wood, dirty}
var of_body := {}
var burning := []
var broken := 0
var dusts := 0
var quiet := {}
var blocks := []
var beams := []
var char_m: ShaderMaterial
var stone_m := []
var wood_m := []
var straw_m: ShaderMaterial
var smooth_iron: ShaderMaterial

func _init(game) -> void:
	g = game
	for i in 5:
		blocks.append(_block(i, 0.075))
	for i in 3:
		beams.append(_block(20 + i, 0.05))
	for c in [Color("ddd6c4") * 1.15, Color("cbc7b8") * 1.15, Color("e6dabf") * 1.15]:
		stone_m.append(Land.surf("rock", c, 0.55, true, 0.0, 0.8))
	for c in [Color("c08a5a"), Color("a87548"), Color("cf9c6a")]:
		wood_m.append(Land.surf("wood", c, 0.7, true, 0.0, 0.9))
	char_m = Land.surf("wood", Color("2a2422"), 0.7, true, 0.0, 1.2)
	straw_m = Land.surf("turf", Color("e8cf7a") * 1.6, 0.9, true, 0.0, 1.0)
	smooth_iron = Kit.mat(Color("8b98a3"), 0.0, 0.0).duplicate()
	smooth_iron.set_shader_parameter("metal", 0.9)

## Жиегі қиылған, сәл қисық бірлік текше: қолдан қашалғандай көрінеді.
static func _block(sd: int, cut: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd + 900
	var c := []
	for i in 8:
		c.append(Vector3((i & 1) * 2 - 1, ((i >> 1) & 1) * 2 - 1, ((i >> 2) & 1) * 2 - 1) * (1.0 + Vector3(rng.randf_range(-0.05, 0.03), 0, 0).x))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corner := func(i: int, ax: int) -> Vector3:
		var v: Vector3 = c[i]
		for k in 3:
			if k != ax:
				v[k] -= signf(v[k]) * cut * 2.0
		return v
	var quad := func(p: Array, out: Vector3) -> void:
		var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
		var o := [0, 1, 2, 0, 2, 3] if n.dot(out) > 0 else [0, 2, 1, 0, 3, 2]
		for i in o:
			st.set_normal(n if n.dot(out) > 0 else -n)
			st.add_vertex(p[i])
	for ax in 3:
		var a := (ax + 1) % 3
		var b := (ax + 2) % 3
		for s in [0, 1]:
			var id := func(x: int, y: int) -> int: return (s << ax) | (x << a) | (y << b)
			var out := Vector3.ZERO
			out[ax] = s * 2 - 1
			quad.call([corner.call(id.call(0, 0), ax), corner.call(id.call(1, 0), ax), corner.call(id.call(1, 1), ax), corner.call(id.call(0, 1), ax)], out)
			# Қырдың қиығы (әр қыр бір рет)
			for t in [0, 1]:
				var i0: int = (s << ax) | (t << a)
				var i1: int = i0 | (1 << b)
				var o2 := Vector3.ZERO
				o2[ax] = s * 2 - 1
				o2[a] = t * 2 - 1
				quad.call([corner.call(i0, ax), corner.call(i1, ax), corner.call(i1, a), corner.call(i0, a)], o2)
	for i in 8:
		var p := [corner.call(i, 0), corner.call(i, 1), corner.call(i, 2)]
		var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
		for k in ([0, 1, 2] if n.dot(c[i]) > 0 else [0, 2, 1]):
			st.set_normal((c[i] as Vector3).normalized())
			st.add_vertex(p[k])
	return st.commit()

# ---------------------------------------------------------------- Құрастыру
func _open() -> int:
	groups.append({list = [], box = AABB(), dirty = -1.0})
	return groups.size() - 1

func add(gr: int, at: Transform3D, half: Vector3, wood: bool, loose := false, mesh: Mesh = null, mat: Material = null) -> Piece:
	var p := Piece.new()
	p.wood = wood
	p.half = half
	p.group = gr
	var b := RigidBody3D.new()
	b.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	b.freeze = not loose
	b.collision_layer = LAYER
	b.collision_mask = 1 | 2 | LAYER
	b.mass = clampf(half.x * half.y * half.z * 8.0 * (300.0 if wood else 520.0), 5.0, 420.0)
	var pm := PhysicsMaterial.new()
	pm.friction = 0.8
	pm.bounce = 0.04
	b.physics_material_override = pm
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = half * 1.94
	c.shape = s
	b.add_child(c)
	p.mesh = Kit.part(b, mesh if mesh else (beams[randi() % 3] if wood else blocks[randi() % 5]), mat if mat else (wood_m[randi() % 3] if wood else stone_m[randi() % 3]))
	p.mesh.scale = Vector3.ONE if mesh else half
	b.transform = at
	add_child(b)
	p.body = b
	p.free = loose
	p.life = randf_range(6.0, 11.0)
	p.box = at * AABB(-half, half * 2.0)
	of_body[b] = p
	pieces.append(p)
	if gr >= 0:
		var q: Dictionary = groups[gr]
		q.list.append(p)
		q.box = p.box if q.list.size() == 1 else q.box.merge(p.box)
	if loose:
		b.sleeping = true
	return p

## Көршілерді табу, жерге тіреліп тұрғандарын белгілеу.
func _close(gr: int, slack := 0.07) -> void:
	var l: Array = groups[gr].list
	for i in l.size():
		var a: Piece = l[i]
		var ab := a.box.grow(slack)
		a.anchor = a.box.position.y < g.world.height(a.box.get_center()) + 0.30
		for j in range(i + 1, l.size()):
			if ab.intersects(l[j].box):
				a.links.append(l[j])
				l[j].links.append(a)

func _beam(gr: int, a: Vector3, b: Vector3, w: float, h := -1.0) -> Piece:
	var d := b - a
	var t := Wyrm.fr((a + b) / 2.0, d, Vector3.UP if absf(d.normalized().y) < 0.9 else Vector3.RIGHT)
	return add(gr, t, Vector3(w, w if h < 0 else h, d.length() / 2.0), true)

## Дөңгелек тас мұнара, төбесі ағаш.
func tower(at: Vector3, r: float, rows: int) -> void:
	var gr := _open()
	var n := int(TAU * r / 1.25)
	for y in rows:
		var rr := r * (1.0 - 0.012 * y) + (0.32 if y >= rows - 2 else 0.0)
		for i in n:
			var a := TAU * (i + 0.5 * (y % 2)) / n
			if y == rows - 1 and i % 2:
				continue
			if y < 3 and absf(wrapf(a - PI / 2, -PI, PI)) < 0.24:
				continue
			if y in [5, 6] and absf(wrapf(a * 2.0, -PI, PI)) < 0.22:
				continue
			var p := at + Vector3(cos(a) * rr, 0.42 + y * 0.80, sin(a) * rr)
			add(gr, Transform3D(Basis(Vector3.UP, -a + PI / 2), p), Vector3(PI * rr / n * 1.0, 0.405, 0.42), false)
	# Еден мен шатыр
	var top := 0.42 + (rows - 3) * 0.80
	for i in 6:
		var x := (i - 2.5) * r * 0.32
		var l := sqrt(maxf(r * r - x * x, 0.2)) * 0.98
		_beam(gr, at + Vector3(x, top + 0.46, -l), at + Vector3(x, top + 0.46, l), 0.22, 0.09)
	var y1 := 0.42 + (rows - 1) * 0.80 + 0.3
	var tip := at + Vector3(0, y1 + r * 1.75, 0)
	_beam(gr, at + Vector3(0, top + 0.5, 0), tip, 0.14)
	for i in 14:
		var a := TAU * i / 14.0
		var o := at + Vector3(cos(a) * (r + 0.75), y1, sin(a) * (r + 0.75))
		var m := o.lerp(tip, 0.5)
		_beam(gr, o, m, 0.46, 0.07)
		_beam(gr, m, tip, 0.26, 0.07)
	_close(gr)

func wall(a: Vector3, b: Vector3, rows: int, gate := false) -> void:
	var gr := _open()
	var d := (b - a).normalized()
	var len := a.distance_to(b)
	var n := int(len / 1.35)
	var yaw := atan2(d.x, d.z) + PI / 2
	for y in rows:
		for i in n:
			var u := (i + 0.5 + 0.5 * (y % 2)) / n
			if u > 1.0 or (y == rows - 1 and i % 2):
				continue
			if gate and absf(u - 0.5) * len < 1.9 and y < 5:
				continue
			var p := a.lerp(b, u)
			add(gr, Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, g.world.height(p) * 0.15 + a.y * 0.85 + 0.42 + y * 0.80, p.z)), Vector3(len / n * 0.5, 0.405, 0.55), false)
	if gate:
		var m := a.lerp(b, 0.5)
		for s in [-1, 1]:
			_beam(gr, m + d * s * 1.75 + Vector3(0, 0, 0), m + d * s * 1.75 + Vector3(0, 4.1, 0), 0.2)
		_beam(gr, m - d * 2.6 + Vector3(0, 4.25, 0), m + d * 2.6 + Vector3(0, 4.25, 0), 0.26)
	_close(gr)

## Ағаш күзет мұнарасы.
func lookout(at: Vector3) -> void:
	var gr := _open()
	var w := 1.9
	var h := 7.4
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var o := at + Vector3(sx * w * 1.25, 0, sz * w * 1.25)
			var t := at + Vector3(sx * w, h, sz * w)
			for i in 3:
				_beam(gr, o.lerp(t, i / 3.0), o.lerp(t, (i + 1) / 3.0), 0.17)
	for y in [2.3, 4.8]:
		var k := w * lerpf(1.25, 1.0, y / h)
		for s in [-1, 1]:
			_beam(gr, at + Vector3(-k, y, s * k), at + Vector3(k, y, s * k), 0.12)
			_beam(gr, at + Vector3(s * k, y, -k), at + Vector3(s * k, y, k), 0.12)
			_beam(gr, at + Vector3(-k, y - 2.0, s * k), at + Vector3(k, y - 0.15, s * k), 0.08)
	for i in 8:
		var x := (i - 3.5) * 0.62
		_beam(gr, at + Vector3(x, h + 0.12, -2.5), at + Vector3(x, h + 0.12, 2.5), 0.30, 0.09)
	for s in [-1, 1]:
		for i in 3:
			_beam(gr, at + Vector3(-2.3, h + 0.6 + i * 0.42, s * 2.35), at + Vector3(2.3, h + 0.6 + i * 0.42, s * 2.35), 0.07, 0.17)
			_beam(gr, at + Vector3(s * 2.35, h + 0.6 + i * 0.42, -2.3), at + Vector3(s * 2.35, h + 0.6 + i * 0.42, 2.3), 0.07, 0.17)
		for q in [-1, 1]:
			_beam(gr, at + Vector3(s * 2.1, h + 0.2, q * 2.1), at + Vector3(s * 2.1, h + 3.0, q * 2.1), 0.12)
	for s in [-1, 1]:
		for i in 7:
			var z := (i - 3) * 0.78
			_beam(gr, at + Vector3(s * 2.9, h + 2.85, z), at + Vector3(0, h + 4.4, z), 0.38, 0.07)
	_close(gr, 0.10)

func hut(at: Vector3, turn: float) -> void:
	var gr := _open()
	var t := Transform3D(Basis(Vector3.UP, turn), at)
	var w := 2.6
	var d := 3.3
	for y in 6:
		var h := 0.24 + y * 0.45
		for s in [-1, 1]:
			_beam(gr, t * Vector3(s * w, h, -d), t * Vector3(s * w, h, d), 0.21)
			if s > 0 or y > 4:
				_beam(gr, t * Vector3(-w, h + 0.05, s * d), t * Vector3(w, h + 0.05, s * d), 0.21)
			else:
				_beam(gr, t * Vector3(-w, h + 0.05, s * d), t * Vector3(-0.75, h + 0.05, s * d), 0.21)
				_beam(gr, t * Vector3(0.75, h + 0.05, s * d), t * Vector3(w, h + 0.05, s * d), 0.21)
	for z in [-d, 0.0, d]:
		_beam(gr, t * Vector3(0, 2.7, z), t * Vector3(0, 4.7, z), 0.13)
		_beam(gr, t * Vector3(-w, 2.78, z), t * Vector3(w, 2.78, z), 0.12)
	_beam(gr, t * Vector3(0, 4.75, -d - 0.4), t * Vector3(0, 4.75, d + 0.4), 0.13)
	for s in [-1, 1]:
		for i in 8:
			var z := (i - 3.5) * 1.0
			_beam(gr, t * Vector3(s * 3.3, 2.75, z), t * Vector3(0, 4.92, z), 0.48, 0.09)
	_close(gr, 0.10)

func crate(at: Vector3, k: float) -> void:
	add(-1, Transform3D(Basis(Vector3.UP, randf() * 3.0), at + Vector3(0, k, 0)), Vector3.ONE * k, true, true)

func barrel(at: Vector3) -> void:
	var m := Kit.cone(0.42, 0.42, 1.1, 16)
	add(-1, Transform3D(Basis(), at + Vector3(0, 0.56, 0)), Vector3(0.38, 0.55, 0.38), true, true, m)

## Сабаннан жасалған сарбаз.
func dummy(at: Vector3, turn: float) -> void:
	var p := add(-1, Transform3D(Basis(Vector3.UP, turn), at + Vector3(0, 0.95, 0)), Vector3(0.34, 0.92, 0.26), true, true, Kit.cone(0.26, 0.34, 1.0, 12), straw_m)
	p.body.mass = 24.0
	var n := p.mesh
	Kit.part(n, Kit.ball(0.24, 14, 8), straw_m, Vector3(0, 0.76, 0))
	Kit.part(n, Kit.cone(0.05, 0.27, 0.34, 14), smooth_iron, Vector3(0, 0.93, 0))
	Kit.part(n, Kit.cone(0.28, 0.28, 0.06, 14), smooth_iron, Vector3(0, 0.77, 0))
	Kit.part(n, Kit.cone(0.06, 0.06, 1.35, 7), wood_m[0], Vector3(0, 0.32, 0), Vector3(0, 0, 90))
	Kit.part(n, Kit.cone(0.06, 0.06, 0.6, 7), wood_m[0], Vector3(0, -0.72, 0))
	Kit.part(n, Kit.cone(0.42, 0.42, 0.06, 18), wood_m[1], Vector3(0.45, 0.25, 0.26), Vector3(90, 0, 0))

# ---------------------------------------------------------------- Қирау
func loosen(p: Piece, v: Vector3, spin := 3.0) -> void:
	if p.free:
		return
	p.free = true
	broken += 1
	var b := p.body
	b.freeze = false
	b.sleeping = false
	b.linear_velocity = v + Vector3(randf_range(-1, 1), randf_range(-0.5, 1.2), randf_range(-1, 1)) * (0.5 + v.length() * 0.08)
	b.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * spin
	_ghost(b, 0.7)
	b.contact_monitor = true
	b.max_contacts_reported = 2
	b.body_entered.connect(_knock.bind(p))
	if p.group >= 0:
		groups[p.group].dirty = 0.07
	_sound("crack" if p.wood else "crumble", b.global_position)

## Соққан сәтте айдаһар бөлшекке тіреліп қалмайды: жарып өтеді.
func _ghost(b: RigidBody3D, sec: float) -> void:
	var w: Wyrm = g.part.wyrm
	if not is_instance_valid(w) or b.global_position.distance_to(w.global_position) > 9.0:
		return
	b.add_collision_exception_with(w)
	get_tree().create_timer(sec, false).timeout.connect(func():
		if is_instance_valid(b) and is_instance_valid(w):
			b.remove_collision_exception_with(w))

## Үйіндіні кеудесімен ысырып, жол ашады.
func plough(c: Vector3, r: float, dir: Vector3) -> int:
	var n := 0
	for p: Piece in pieces:
		if p.free and p.body.global_position.distance_to(c) < r:
			var side := Kit.flat(p.body.global_position - c)
			p.body.sleeping = false
			p.body.linear_velocity = dir * 3.5 + side.normalized() * 2.5 + Vector3(0, 2.2, 0)
			_ghost(p.body, 1.2)
			n += 1
	return n

## Құлаған бөлік тұрған бөлікке соғылды.
func _knock(o: Node, p: Piece) -> void:
	var q: Piece = of_body.get(o)
	var v := p.body.linear_velocity
	if q and not q.free:
		var hit := p.body.mass * v.length()
		if hit > (420.0 if q.wood else 1150.0):
			loosen.call_deferred(q, v * 0.4, 1.5)
	elif v.length() > 6.0 and p.body.mass > 60.0:
		_sound("thud", p.body.global_position)
		if randf() < 0.25:
			dust(p.body.global_position, 1.4)
	if v.length() < 2.0:
		p.body.set_deferred("contact_monitor", false)

## Айдаһардың денесі өткен жер. Қайтарады: қанша масса жұлынды.
func smash(c: Vector3, r: float, v: Vector3, power: float) -> float:
	var sum := 0.0
	for q in groups:
		if not (q.box as AABB).grow(r + 1.0).has_point(c):
			continue
		for p: Piece in q.list:
			if p.free:
				continue
			var near := c.clamp(p.box.position, p.box.end)
			var d := near.distance_to(c)
			if d < r and power * (1.25 - d / r) > (0.35 if p.wood else 0.9):
				loosen(p, v * randf_range(0.45, 0.8))
				sum += p.body.mass
	if sum > 0:
		dust(c, clampf(1.5 + sum * 0.0012, 1.5, 4.5))
	return sum

## Жерден жоғары қарай жүріп, тірексіз қалғандарын табу.
func _check(q: Dictionary) -> void:
	var cost := {}
	var front := []
	for p: Piece in q.list:
		if p.anchor and not p.free:
			cost[p] = 0.0
			front.append(p)
	while front.size():
		var next := []
		for p: Piece in front:
			var c0: float = cost[p]
			for o: Piece in p.links:
				if o.free:
					continue
				var a := p.box.get_center()
				var b := o.box.get_center()
				var up := b.y - a.y
				var over := Vector2(b.x - a.x, b.z - a.z).length()
				var c := c0 + (0.0 if up > 0.2 and over < 1.0 else (0.35 if up > 0.1 else 1.0))
				if c <= (4.2 if o.wood else 1.8) and c < cost.get(o, 99.0) - 0.01:
					cost[o] = c
					next.append(o)
		front = next
	for p: Piece in q.list:
		if not p.free and not cost.has(p):
			_later(p)

func _later(p: Piece) -> void:
	# Төменгісі бұрын құлайды: мұнара толқын болып опырылады
	var t := clampf((p.box.position.y - g.world.height(p.box.position)) * 0.035, 0.0, 0.5) + randf() * 0.12
	await get_tree().create_timer(t, false).timeout
	if is_instance_valid(self) and not p.free:
		loosen(p, Vector3.ZERO, 0.6)

func _sound(n: String, at: Vector3) -> void:
	var t: float = g.time
	if t - quiet.get(n, -9.0) < 0.09 or at.distance_to(g.cam.global_position) > 140.0:
		return
	quiet[n] = t
	g.sfx(n, randf_range(0.8, 1.2))

func dust(at: Vector3, big: float, c := Color(0.72, 0.66, 0.55, 0.5)) -> void:
	if dusts > 16:
		return
	dusts += 1
	var p := Kit.sparks(self, c, 12, 1.9, 0.1, {once = true, burst = 0.9, spread = 180.0, speed = 2.4 * big, add = false, gravity = Vector3(0, 0.3, 0), radius = 0.5 * big})
	var q := QuadMesh.new()
	q.size = Vector2.ONE * big * 1.5
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Land.pic("puff.png")
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	q.material = m
	p.mesh = q
	p.angle_min = -180
	p.angle_max = 180
	p.damping_min = 2.0
	p.damping_max = 3.0
	p.global_position = at
	p.finished.connect(func(): dusts -= 1; p.queue_free())

# ---------------------------------------------------------------- От
func scorch(o: Vector3, d: Vector3, far: float, dt: float) -> void:
	for p: Piece in pieces:
		var to := p.body.global_position - o
		var l := to.length()
		if l > far or l < 0.1:
			continue
		var side := to.normalized().dot(d)
		if side < 0.93 - minf(l, 6.0) * -0.005:
			continue
		if p.free:
			p.body.sleeping = false
			p.body.apply_central_impulse(d * minf(p.body.mass * 7.0, 420.0) * dt * (1.0 - l / far))
		if p.wood:
			warm(p, dt * 2.2 * (1.2 - l / far))

func warm(p: Piece, h: float) -> void:
	if p.burn >= 0.0 or p.life <= 0.0:
		return
	p.heat += h
	if p.heat > 0.5:
		p.burn = p.life
		burning.append(p)
		if burning.filter(func(x): return x.flame != null).size() < 34:
			p.flame = Land.flame(p.body, clampf(p.half.length() * 0.9, 0.7, 1.7))
			p.flame.amount = 22
			p.flame.local_coords = false
		_sound("fire", p.body.global_position)

func _physics_process(dt: float) -> void:
	for q in groups:
		if q.dirty > 0:
			q.dirty -= dt
			if q.dirty <= 0:
				_check(q)
	for p: Piece in burning.duplicate():
		p.burn -= dt
		if p.burn < p.life * 0.65 and p.mesh.material_override != char_m:
			p.mesh.material_override = char_m
		if randf() < dt * 0.9:
			for o: Piece in p.links:
				if o.wood and o.body.global_position.distance_to(p.body.global_position) < 5.0:
					warm(o, randf() * 0.45)
		if p.burn <= 0.0:
			burning.erase(p)
			p.life = 0.0
			if p.flame:
				p.flame.emitting = false
				var f := p.flame
				p.flame = null
				get_tree().create_timer(1.5, false).timeout.connect(func(): if is_instance_valid(f): f.queue_free())
			if not p.free:
				loosen(p, Vector3.ZERO, 0.5)
