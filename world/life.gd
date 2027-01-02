class_name WLife extends Node3D
## Тылсымның жаратылыстары мен теңіз құбыжықтары. Жақындағанда пайда болады, алыстағанда өшеді.
const LOOKS := {"Мұз айдаһары": "ice", "Тас айдаһары": "stone", "От айдаһары": "fire", "Орман айдаһары": "wood", "Дала айдаһары": "steppe"}
var g: WGround
var spots := []
var sea := []
var top := 14
var hide_looks := []               # сюжет өзі көрсететіндер
var _n := 0
var mates := {}                    # басын иген аталардың түрлері: Еренмен қатар ұшады
var _call := 9.0
var _dark := 0.0
# түрдің мінезі: өлшемі, аумағы, биіктігі, жылдамдығы, жерде жүру мүмкіндігі
const TEMPER := {
	ice = {size = [1.5, 2.0], rad = [260, 460], up = [120, 230], v = [24, 30], ground = 0.0},          # түнде ұшады, күндіз ұйықтайды
	stone = {size = [2.1, 2.8], rad = [18, 30], up = [60, 90], v = [16, 18], ground = 1.0},            # баяу, көбіне қозғалмай жатады
	fire = {size = [1.6, 2.2], rad = [220, 380], up = [90, 190], v = [32, 40], ground = .25},          # жылдам, ашуланшақ
	night = {size = [1.9, 2.3], rad = [240, 420], up = [140, 260], v = [28, 35], ground = 0.0},        # күндіз жанартаудың етегінде ұйықтайды, түнде ұшады
	wood = {size = [.50, .72], rad = [50, 90], up = [30, 50], v = [16, 20], ground = 1.0},             # ұсақ, қорқақ: адамнан қашады
	steppe = {size = [1.2, 1.6], rad = [420, 700], up = [210, 330], v = [17, 21], ground = 0.0},       # биікте қалықтайды
}

func setup(ground: WGround, d: Dictionary, flora: WFlora) -> void:
	g = ground
	var r := RandomNumberGenerator.new()
	r.seed = 19
	for c in d.creatures:
		for q in c.at:
			var h := Vector3(q[0] * 10.0 - 16500.0, 0, q[1] * 10.0 - 8000.0)
			h.y = maxf(g.height(h.x, h.z), 0.0)
			match c.i:
				"griffin":
					for i in 5:
						_spot("griffin", "", h, r.randf_range(110, 330), r.randf_range(50, 190), r.randf_range(17, 24), i > 3, r.randf_range(1.5, 2.0))
				"pyraq":
					for i in 9:
						_spot("pyraq", "", h, r.randf_range(60, 150) if i < 7 else r.randf_range(140, 260), r.randf_range(25, 80), 19.0, i < 7, r.randf_range(.95, 1.1))
				"wyvern":
					for i in 4:
						_spot("wyrm", "wyvern", h, r.randf_range(120, 360), r.randf_range(60, 200), r.randf_range(21, 28), i == 3, r.randf_range(.50, .66))
				"bird":
					for i in 3:
						_spot("bird", "", h, r.randf_range(240, 520), r.randf_range(110, 260), r.randf_range(19, 25), false, r.randf_range(4.2, 6.0))
					for i in 5:
						_spot("bird", "", h + Vector3(120, 0, 60), r.randf_range(50, 120), r.randf_range(45, 80), 13.0, false, r.randf_range(.5, .7))
				"wild":
					var k: String = LOOKS[c.n]
					var m: Dictionary = TEMPER[k]
					for i in 3 if k == "wood" else 1:
						_spot("drake", k, h + Vector3(i * 14.0, 0, i * 9.0), r.randf_range(m.rad[0], m.rad[1]), r.randf_range(m.up[0], m.up[1]), r.randf_range(m.v[0], m.v[1]), r.randf() < m.ground, r.randf_range(m.size[0], m.size[1]))
					if k == "fire":                    # от айдаһарымен бір жерде түн айдаһары да тұрады
						var q_: Dictionary = TEMPER.night
						_spot("drake", "night", h + Vector3(-70, 0, 55), r.randf_range(q_.rad[0], q_.rad[1]), r.randf_range(q_.up[0], q_.up[1]), r.randf_range(q_.v[0], q_.v[1]), false, r.randf_range(q_.size[0], q_.size[1]))
				"kraken":
					_kraken(h, r)
				"snake":
					_snake(h)
				"turtle":
					_turtle(h, flora)
	for p in d.places:
		if p.id == "ungir":                  # қарт Ұлан үңгірдің аузында ұйықтап жатыр
			var a := deg_to_rad(float(p.dir))
			var h := Vector3(p.at[0] * 10.0 - 16500.0 + sin(a) * 24.0 + cos(a) * 20.0, 0, p.at[1] * 10.0 - 8000.0 + cos(a) * 24.0 - sin(a) * 20.0)
			h.y = g.height(h.x, h.z)
			_spot("drake", "ulan", h, 1, 0, 0, true, 2.1)
			spots[-1].sleep = true
			spots[-1].yaw = a + PI + .7
	# қарапайым құстар: әр қаланың үстінде, айлақта
	for p in d.places:
		if p.t in ["port", "capital", "city", "village", "fortress"]:
			var h := Vector3(p.at[0] * 10.0 - 16500.0, 0, p.at[1] * 10.0 - 8000.0)
			h.y = maxf(g.height(h.x, h.z), 0.0)
			for i in 4:
				_spot("bird", "", h, r.randf_range(50, 170), r.randf_range(35, 80), r.randf_range(10, 14), false, r.randf_range(.32, .46))

func _spot(kind: String, look: String, home: Vector3, rad: float, up: float, v: float, ground: bool, size: float) -> void:
	spots.append({kind = kind, look = look, home = home, rad = rad, up = up, v = v, ground = ground, size = size, node = null, sleep = false, yaw = 0.0, far = 900.0 + 700.0 * size if kind != "bird" else 500.0 + 420.0 * size})

func follow(p: Vector3, dt: float, hero := Vector3(1e6, 0, 0), dark := 0.0) -> void:
	_n += 1
	_dark = dark
	_call -= dt
	var want := []
	for s in spots:
		var d: float = Vector2(s.home.x - p.x, s.home.z - p.z).length() - float(s.rad)
		if d < s.far * (1.15 if s.node else 1.0):
			want.append([d / s.far, s])
		elif s.node:
			s.node.queue_free()
			s.node = null
	want.sort_custom(func(a, b): return a[0] < b[0])
	var made := 0
	for i in want.size():
		var s: Dictionary = want[i][1]
		if s.look in hide_looks:
			if s.node:
				s.node.queue_free()
				s.node = null
			continue
		if i >= top:
			if s.node:
				s.node.queue_free()
				s.node = null
			continue
		if s.node == null:
			if made > 0:                       # бір кадрда бір ғана жаңасын жасаймыз
				continue
			made += 1
			var b := WBeast.new()
			b.home = s.home
			b.rad = s.rad
			b.up = s.up
			b.v = s.v
			b.ground = s.ground or s.look in ["ice", "night"] and dark < .5
			b.sleep = s.sleep
			add_child(b)
			b.setup(g, s.kind, s.look, s.size)
			if b.ground:
				var a := randf() * TAU
				b.position = s.home + (Vector3(cos(a), 0, sin(a)) * minf(s.rad, 60.0) * .6 if not s.sleep else Vector3.ZERO)
				b.rotation.y = s.yaw if s.sleep else randf() * TAU
			s.node = b
		var n: WBeast = s.node
		var l := n.position.distance_to(p)
		if s.kind == "drake" and not s.sleep:
			_mind(n, s, dt, hero, l)
		n.tick(dt, l < 260.0 * maxf(s.size, .5) or (_n + i) % 3 == 0)
	for q in sea:
		q.visible = Vector2(q.position.x - p.x, q.position.z - p.z).length() < 4200.0

## Әр түрдің мінезі
func _mind(b: WBeast, s: Dictionary, dt: float, hero: Vector3, l: float) -> void:
	match s.look:
		"ice", "night":                           # күндіз ұйықтайды, түнде ұшады
			if b.ground:
				b.doze = move_toward(maxf(b.doze, 0.0), 0.0 if l < 60.0 else 1.0, dt * .3)
				b.sleep = true
				if _dark > .7 and l > 200.0:
					b.ground = false
					b.doze = -1.0
					b.last = Vector3.ZERO
		"stone":                                  # жүз жыл отырады: жақындасаң, басын ғана көтереді
			b.sleep = fmod(b.t, 180.0) > 25.0
			b.lie = 1.0 if b.sleep else -1.0
			b.doze = move_toward(maxf(b.doze, 0.0), 0.0 if l < 55.0 or not b.sleep else 1.0, dt * .25)
		"wood":                                   # жақындасаң, қашып кетеді
			b.scare(hero if l < 60.0 else Vector3(1e6, 0, 0), 24.0)
	if not b.ground:
		var with_: bool = mates.has(s.look) and l < 1100.0 and s.look != "stone"
		if with_:                                 # атасы таныған адаммен қатар ұшады
			b.home = b.home.lerp(hero - Vector3(0, b.up, 0) + Vector3(0, 14, 0), 1.0 - exp(-dt * .5))
			b.rad = lerpf(b.rad, 60.0 + 12.0 * s.size, 1.0 - exp(-dt * .25))
		elif b.rad != s.rad:
			b.home = b.home.lerp(s.home, 1.0 - exp(-dt * .3))
			b.rad = lerpf(b.rad, s.rad, 1.0 - exp(-dt * .3))
	if _call < 0.0 and l < 700.0 and b.doze < .5 and heard.is_valid():
		_call = randf_range(14.0, 32.0)
		heard.call(WBeast.BODY.get(s.look, s.look), l * 1.3, .5, 1.25 / sqrt(maxf(s.size, .4)))

var heard := Callable()                # даусын естіртеді (sacred._voice)

func _tube(seg: int, sides: int, rad: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in seg + 1:
		var y := i / float(seg)
		for j in sides + 1:
			var a := TAU * j / sides
			st.set_normal(Vector3(cos(a), 0, sin(a)))
			st.set_uv(Vector2(j / float(sides), y))
			st.set_uv2(Vector2(rad.call(y), 0))
			st.add_vertex(Vector3(cos(a) * rad.call(y), y, sin(a) * rad.call(y)))
	for i in seg:
		for j in sides:
			var a := i * (sides + 1) + j
			for q in [a, a + sides + 1, a + 1, a + 1, a + sides + 1, a + sides + 2]:
				st.add_index(q)
	return st.commit()

func _limb(mesh: Mesh, kind: float, tone: Color, under: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://world/limb.gdshader")
	m.set_shader_parameter("skins", load("res://world/data/skins.webp"))
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("tone", tone)
	m.set_shader_parameter("under", under)
	return m

func _kraken(at: Vector3, r: RandomNumberGenerator) -> void:
	var o := Node3D.new()
	o.position = Vector3(at.x, 0, at.z)
	add_child(o)
	sea.append(o)
	var mesh := _tube(44, 12, func(y): return pow(1.0 - y, .75) * .95 + .05)
	var m := _limb(mesh, 0.0, Color(.20, .085, .075), Color(.52, .34, .30))
	for i in 9:
		var a := TAU * i / 9.0 + r.randf_range(-.2, .2)
		var n := MeshInstance3D.new()
		n.mesh = mesh
		n.material_override = m
		n.position = Vector3(cos(a), 0, sin(a)) * r.randf_range(17, 34) + Vector3(0, -7, 0)
		n.rotation.y = -a
		n.scale = Vector3(2.6, r.randf_range(34, 58), 2.6) * r.randf_range(.85, 1.2)
		n.extra_cull_margin = 60
		o.add_child(n)

func _snake(at: Vector3) -> void:
	var o := Node3D.new()
	o.position = Vector3(at.x, 0, at.z)
	add_child(o)
	sea.append(o)
	var mesh := _tube(130, 14, func(y): return (.55 + .45 * smoothstep(.10, .25, y)) * pow(1.0 - y, .55) if y > .045 else .62 * sqrt(maxf(y, 0.0) / .045) * 1.15)
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = _limb(mesh, 1.0, Color(.055, .10, .10), Color(.36, .40, .34))
	n.extra_cull_margin = 260
	o.add_child(n)

func _turtle(at: Vector3, flora: WFlora) -> void:
	var o := Node3D.new()
	o.position = Vector3(at.x, 0, at.z)
	add_child(o)
	sea.append(o)
	var b := MeshInstance3D.new()
	var pl := WPlaces.new()
	b.mesh = WMesh.make("props", "turtle", pl.mat("aral"))
	pl.free()
	o.add_child(b)
	var info := WMesh.info("trees")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = WMesh.make("trees", "ash0_0", {bark = flora._mat("bark", info.ash0_0.bark, Vector2(0, 1e6)), leaf = flora._mat("leaf", info.ash0_0.leaf, Vector2(0, 1e6))})
	var r := RandomNumberGenerator.new()
	r.seed = 3
	mm.instance_count = 34
	for i in 34:
		var a := r.randf() * TAU
		var d := sqrt(r.randf()) * .74
		var p := Vector3(cos(a) * d * 46.0, 0, sin(a) * d * 60.0)
		p.y = 24.0 * sqrt(maxf(0.0, 1.0 - d * d)) + 1.0
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(.45, .8)), p))
		mm.set_instance_custom_data(i, Color(1, 0, 9, 0))
	var t := MultiMeshInstance3D.new()
	t.multimesh = mm
	o.add_child(t)
	o.set_meta("bob", true)

func _process(_dt: float) -> void:
	var t := Time.get_ticks_msec() * .001
	for o in sea:
		if o.has_meta("bob"):
			o.position.y = sin(t * .25) * 1.6 - 1.0
			o.rotation = Vector3(sin(t * .19) * .012, o.rotation.y, sin(t * .23) * .015)
