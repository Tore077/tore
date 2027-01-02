class_name WSacred extends Node3D
## Қасиетті айдаһарлар. Әр түрдің бір алып атасы бар: ол ескі ғибадат орнының жанында жатады.
## Жақындасаң, құс үндемейді, жел тынады, аңдар иіледі. Ерен бас исе (E), ата да басын иеді.
## Кейде үстіңнен алып айдаһар ұшып өтеді: алдымен тыныштық, сосын көлеңке, ең соңында өзі.
const ELDERS := {
	ice = {name = "Мұзжал", at = Vector2(-9920, -5740), yaw = 2.6, size = 3.6, land = "muztan", tell = "Мұзжал. Мұз айдаһарларының атасы. Ол қозғалғанда, адамдар «тау оянды» дейтін.", reply = "Мұзжал басын иді. Демі суық, бірақ көзі жылы."},
	stone = {name = "Тасжал", at = Vector2(13760, -1490), yaw = .4, size = 4.2, land = "terentau", tell = "Тасжал. Жүз жыл қозғалмаған. Арқасына мүк өсіп кетті.", reply = "Тасжал басын иді. Арқасынан бір тас домалап түсті."},
	fire = {name = "Отжал", at = Vector2(12010, -2290), yaw = -.9, size = 3.6, land = "kuldi", tell = "Отжал. Кеудесінде от сөнбейді. Бұрын оған ешкім арқасын бермеген.", reply = "Отжал басын иді. Жүзіңе ыстық жел соқты."},
	wood = {name = "Мүкжал", at = Vector2(10850, 3100), yaw = 1.5, size = 2.3, land = "sybyr", tell = "Мүкжал. Алыстан қарасаң, жай ағаш. Мүйізінде құс ұя салған.", reply = "Мүкжал басын иді. Мүйізінен бір жапырақ түсті."},
	steppe = {name = "Желжал", at = Vector2(11120, -595), yaw = 3.6, size = 3.0, land = "dala", tell = "Желжал. Төрт қанаты бар. Ол ұшса, бүкіл далада жел тұрады.", reply = "Желжал басын иді. Алтын жалы желсіз желбіреді."},
}
const MOTE := {ice = Color(.75, .92, 1.0), stone = Color(.75, .70, .58), fire = Color(1.0, .42, .08), wood = Color(.65, 1.0, .30), steppe = Color(1.0, .82, .35)}
const ROCK := {ice = [Color(.34, .40, .46), Color(.78, .84, .90), Color(.45, .58, .70)], stone = [Color(.24, .22, .20), Color(.46, .42, .36), Color(.18, .22, .10)], fire = [Color(.075, .06, .06), Color(.20, .15, .13), Color(.30, .07, .03)], wood = [Color(.20, .21, .16), Color(.24, .34, .10), Color(.14, .22, .06)], steppe = [Color(.36, .30, .22), Color(.60, .52, .38), Color(.34, .34, .14)]}
# мойнының бес буыны (жоғары +), басы, бүйіріне қаншалық иіледі
const POSE := {ice = [[-.16, .10, .20, -.04, -.24], .0, 1.0], stone = [[-.10, .02, .06, .02, -.06], .0, .5], fire = [[-.08, .20, .24, -.12, -.32], .0, -1.0], wood = [[-.02, .16, .18, -.06, -.24], .0, .8], steppe = [[.02, .22, .22, -.12, -.34], .0, -.8]}
const PITCH := {ice = 1.0, stone = .8, fire = .85, wood = .9, steppe = .9, ulan = .8}
const FAR := 1500.0
signal met(text: String)
var g: WGround
var w                                      # әлем
var hush := 0.0                            # 0 кәдімгі дала, 1 толық тыныштық
var known := {}                            # басын иген аталар: сақталады
var old := []                              # {k, at, yaw, size, node, wake, gaze, bow, ...}
var near := {}                             # ең жақын ата
var off := false                           # сюжет жүріп жатса, көрінбейді
var over: WBeast                           # үстіңнен ұшып өтетін алып
var _way := []
var _wait := 70.0
var _told := {}
var _roar := 0.0

func setup(world, ground: WGround) -> void:
	w = world
	g = ground
	for k in ELDERS:
		var e: Dictionary = ELDERS[k].duplicate()
		e.merge({k = k, node = null, wake = 0.0, gaze = 0.0, bow = 0.0, open = 0.0, show = 0.0, ang = 0.0, pit = 0.0, up = 0.0, t = 0.0, awake = false, bent = false})
		e.pos = Vector3(e.at.x, g.height(e.at.x, e.at.y), e.at.y)
		e.f = Vector3(-sin(e.yaw), 0, -cos(e.yaw))
		e.altar = e.pos + e.f * (8.6 * e.size + 7.0)
		e.altar.y = g.height(e.altar.x, e.altar.z)
		old.append(e)
		_shrine(e)
		world.flora.open.append([e.at, 11.0 * e.size])            # айналасы ашық алаң
		for i in 5:
			var q: Vector3 = e.altar + e.f * (i * 17.0)
			world.flora.open.append([Vector2(q.x, q.z), 17.0])

# ---------------------------------------------------------------- ғибадат орны
func _put(e: Dictionary, part: String, fwd: float, side: float, turn := 0.0, s := 1.0, up := 0.0, lean := 0.0) -> void:
	var r := Vector3(-e.f.z, 0, e.f.x)
	var p: Vector3 = e.altar + e.f * fwd + r * side
	p.y = g.height(p.x, p.z) + up
	var own: Dictionary = WMesh.info("drake")
	var mine := own.has(part)                                # өз тасымыз ба, қаладағы дайын бөлік пе
	var mi := MeshInstance3D.new()
	mi.mesh = WMesh.make("drake", part, {rock = e.rock}) if mine else WMesh.make("props", part, w.places.mat(e.land))
	mi.transform = Transform3D((Basis(Vector3.UP, e.yaw + turn) * Basis(Vector3.RIGHT, lean)).scaled(Vector3.ONE * s), p)
	mi.visibility_range_end = 1600.0
	e.hold.add_child(mi)
	if mine:
		for x in [-5.2, 5.2] if part == "tor" else [0.0]:
			var c := CollisionShape3D.new()
			c.shape = CylinderShape3D.new()
			c.shape.radius = 1.0 * s
			c.shape.height = 9.0 * s
			c.position = p + mi.transform.basis * Vector3(x, 0, 0) + Vector3(0, c.shape.height * .5, 0)
			if absf(lean) < .5:
				e.body.add_child(c)

func _shrine(e: Dictionary) -> void:
	e.hold = Node3D.new()
	add_child(e.hold)
	e.body = StaticBody3D.new()
	e.hold.add_child(e.body)
	var c: Array = ROCK[e.k]
	e.rock = WLook.rock({tone = c[0], under = c[1], accent = c[2], size_a = 3.0, size_b = .9, bump = 1.3, rough = .95, gloss = .15, horn = 1.0})
	var r := RandomNumberGenerator.new()
	r.seed = hash(e.k)
	for i in 9:                                              # ортадағы тас шеңбер
		var a := i * TAU / 9.0 + .35
		_put(e, "menhir%d" % (i % 3), cos(a) * 10.0, sin(a) * 10.0, a + PI * .5, r.randf_range(.38, .58), 0.0, r.randf_range(-.12, .12))
	_put(e, "stepb", -.6, 0, 0, 1.0, .5)
	_put(e, "stepb", .9, 0, 0, 1.0, .25)
	for i in 4:                                              # адамдар келген жол: екі қатар айдаһар басты баған
		for s in [-1, 1]:
			if i == 2 and s == 1:                            # біреуі баяғыда құлаған
				_put(e, "idol", 18.0 + i * 12.0, s * 9.0, 1.2, .95, .9, 1.45)
			else:
				_put(e, "idol", 18.0 + i * 12.0, s * 9.0, -s * PI * .5, r.randf_range(.92, 1.05), 0.0, r.randf_range(-.04, .04))
	_put(e, "tor", 66.0, 0, 0, 1.15)                         # қақпа
	for i in 7:                                              # алып келген сыйлары
		var a := r.randf() * TAU
		_put(e, ["crates", "bonepile", "rock0", "col0", "barrels", "rock2", "col3"][i], cos(a) * 6.0, sin(a) * 6.0, r.randf() * TAU, .8 if i != 1 else .6)

# ---------------------------------------------------------------- атаның өзі
func _wake_up(e: Dictionary) -> void:
	var b := WBeast.new()
	add_child(b)
	b.setup(g, "drake", e.k, e.size)
	b.ground = true
	b.sleep = true
	b.home = e.pos
	b.position = e.pos + Vector3(0, (b.foot - .28) * e.size, 0)          # кеудесі жерге батыңқы: ауада ілініп тұрғандай болмасын
	var n := g.normal(e.pos.x, e.pos.z, 14.0)
	b.rotation = Vector3(asin(clampf(-n.dot(e.f), -.3, .3)) * .8, e.yaw, 0)
	b.doze = 1.0
	b.lie = 1.0
	b.t = 3.0
	b.rig.mesh.visibility_range_end = 420.0                   # алып денеге алыстан да толық үлгі керек
	for c in b.rig.sk.get_children():
		if c is MeshInstance3D and c != b.rig.mesh:
			c.visibility_range_begin = 420.0
		if c is MeshInstance3D:
			c.extra_cull_margin = 40.0
	e.node = b
	e.wake = 0.0
	var m := GPUParticles3D.new()                             # айналасындағы ұшқын, қар, жапырақ
	m.amount = 160
	m.lifetime = 7.0
	m.preprocess = 7.0
	m.visibility_aabb = AABB(Vector3(-70, -20, -70), Vector3(140, 80, 140))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(11, 4, 11) * e.size
	pm.gravity = Vector3(0, .35 if e.k != "ice" else -.25, 0)
	pm.initial_velocity_min = .1
	pm.initial_velocity_max = .6
	pm.spread = 180.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = .6
	pm.scale_min = .4
	pm.scale_max = 1.3
	var cu := Curve.new()
	cu.add_point(Vector2(0, 0))
	cu.add_point(Vector2(.3, 1))
	cu.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = cu
	pm.scale_curve = ct
	m.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(.16, .16)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = MOTE[e.k]
	var gr := GradientTexture2D.new()
	gr.fill = GradientTexture2D.FILL_RADIAL
	gr.fill_from = Vector2(.5, .5)
	gr.fill_to = Vector2(.5, 0)
	gr.gradient = Gradient.new()
	gr.gradient.set_color(0, Color(1, 1, 1, 1))
	gr.gradient.set_color(1, Color(1, 1, 1, 0))
	sm.albedo_texture = gr
	q.material = sm
	m.draw_pass_1 = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(m)
	e.motes = m
	var li := OmniLight3D.new()                               # өз түсімен айналасын сәл жарықтандырады
	li.light_color = MOTE[e.k]
	li.omni_range = 11.0 * e.size
	li.light_energy = 3.5 if e.k == "fire" else 1.2
	li.position = Vector3(0, 1.0, -6.0) * e.size
	li.distance_fade_enabled = true
	li.distance_fade_begin = 260.0
	li.shadow_enabled = false
	b.add_child(li)

func follow(p: Vector3, dt: float, hero: Vector3, foot: bool) -> void:
	near = {}
	var want := 0.0
	visible = not off
	if off:
		hush = 0.0
		if over:
			over.queue_free()
			over = null
		return
	var best := 1e9
	for e in old:
		var l: float = Vector2(e.pos.x - p.x, e.pos.z - p.z).length()
		if l > FAR * (1.1 if e.node else 1.0):
			if e.node:
				e.node.queue_free()
				e.node = null
				e.awake = false
			continue
		if e.node == null:
			_wake_up(e)
		var h: float = Vector2(e.pos.x - hero.x, e.pos.z - hero.z).length()
		if h < best:
			best = h
			near = e
		_tick(e, dt, hero, h, foot)
		want = maxf(want, smoothstep(330.0, 130.0, h))
	_pass(dt, hero, foot)
	if over:
		want = maxf(want, smoothstep(620.0, 330.0, over.position.distance_to(hero)))
	hush = move_toward(hush, want, dt * .45)

func _tick(e: Dictionary, dt: float, hero: Vector3, l: float, foot: bool) -> void:
	var b: WBeast = e.node
	e.t += dt
	b.t += dt * lerpf(.45, .8, e.wake)
	var see: bool = l < (24.0 * e.size + 45.0 if foot else 300.0)
	if see and not e.awake and e.wake < .05:                   # бірінші рет басын көтереді
		e.awake = true
		e.show = 7.0
		_voice(e.k, l, 1.0)
		if not _told.has(e.k):
			_told[e.k] = true
			met.emit(e.tell)
	elif not see and l > 420.0:
		e.awake = false
	e.show = maxf(0.0, e.show - dt)
	e.wake = move_toward(e.wake, 1.0 if e.awake else 0.0, dt * .28)
	e.open = move_toward(e.open, 1.0 if e.show > 0.0 and e.show < 6.0 else 0.0, dt * .42)
	e.bow = move_toward(e.bow, 1.0 if e.bent and foot and l < 24.0 * e.size + 25.0 else 0.0, dt * .30)
	if not foot or l > 24.0 * e.size + 60.0:
		e.bent = false
	var to: Vector3 = hero + Vector3(0, 1.4, 0) - (b.position + b.basis * Vector3(0, 2.4, -4.5) * e.size)
	e.ang = lerp_angle(e.ang, clampf(wrapf(atan2(-to.x, -to.z) - b.rotation.y, -PI, PI), -1.5, 1.5) * e.wake, 1.0 - exp(-dt * .9))
	e.pit = lerpf(e.pit, clampf(atan2(to.y, Vector2(to.x, to.z).length()), -.7, .8) * e.wake, 1.0 - exp(-dt * .9))
	b.doze = 1.0 - smoothstep(0.0, 1.0, e.wake)
	b.lie = 1.0
	b.bank = 0.0
	b._pose_ground()
	var k := smoothstep(0.0, 1.0, e.wake)
	var d := smoothstep(0.0, 1.0, e.bow)
	var up: Array = POSE[e.k][0]                              # ояу кездегі мойын: аққудың мойнындай иіледі
	var dn: Array = [-.50, -.34, -.08, .14, .22]
	var bend := (sin(b.t * .11 + e.yaw) * .35 + .65) * k * (1.0 - d) * float(POSE[e.k][2])          # бүйіріне де сәл иіледі, баяу ауысады
	var sum := b.rotation.x
	for i in 5:
		var x := lerpf(lerpf([-.55, -.30, -.12, .05, .10][i], up[i] + e.pit * .10, k), dn[i], d) + sin(b.t * .8 + i * .4) * .012
		x += e.up * [.45, .30, .10, -.25, -.35][i]
		sum += x
		b.rig.turn("neck%d" % i, x, lerpf(.26 * (1.0 - k), 0.0, d) + e.ang * .17 + [.26, .20, -.04, -.22, -.24][i] * bend)
	b.rig.turn("head", lerpf(lerpf(.32, clampf(e.pit * .9 - .05 + float(POSE[e.k][1]) - sum, -.95, .8), k), .20, d), e.ang * .15, (sin(b.t * .3) * .05 + bend * .16) * k * (1.0 - d))
	b.rig.turn("jaw", -.0 + (.30 if e.show > 3.4 and e.show < 6.4 else 0.0) * k)
	if e.open > 0.0:                                          # қанатын бір жайып, қайта жинайды
		var o := smoothstep(0.0, 1.0, e.open) * .92
		for pre in ["", "h_"]:
			for q in ["L", "R"]:
				if not b.rig.id.has(pre + "arm" + q):
					continue
				var s := 1.0 if q == "L" else -1.0
				for n in ["arm", "fore", "fa", "fb", "fc", "fd", "fa2", "fb2", "fc2", "fd2"]:
					var z := Quaternion.from_euler(Vector3(0, 0, s * ((.62 if pre == "" else .30) if n == "arm" else 0.0)))
					var bn: String = pre + n + q
					b.rig.pose[bn] = (b.fold[bn] as Quaternion).slerp(z, o)
	b.rig.flush(1.0 - exp(-dt * 3.5))
	var hp: Vector3 = head_of(e)                              # басы жерге кірмейді
	var gap: float = hp.y - g.height(hp.x, hp.z) - .62 * e.size
	e.up = clampf(e.up - gap * dt * .35, 0.0, 1.6)
	e.motes.emitting = e.wake > .02 or l < 500.0
	if foot:
		_block(e, hero)

## Ерен атаның денесінен өтіп кетпейді
func _block(e: Dictionary, hero: Vector3) -> void:
	var b: WBeast = e.node
	for q in [["root", 1.5], ["chest", 1.6], ["neck1", .8], ["neck3", .7], ["head", .8], ["tail1", .7], ["tail3", .5]]:
		var c: Vector3 = b.rig.at(q[0]).origin
		var r: float = q[1] * e.size + .5
		var d := hero - c
		if absf(d.y) > r + 1.6:
			continue
		d.y = 0
		if d.length() < r and d.length() > .01:
			w.me.eren.global_position += d.normalized() * (r - d.length())

func head_of(e: Dictionary) -> Vector3:
	return e.node.rig.at("head").origin

## Ойыншы бас ие алатын жерде тұр ма
func can_bow() -> bool:
	return not off and not near.is_empty() and near.node != null and near.wake > .6 and not near.bent and w.me.on == "foot" and head_of(near).distance_to(w.me.eren.global_position) < 13.0 * near.size + 16.0

func bow() -> bool:
	if not can_bow():
		return false
	var e := near
	e.bent = true
	e.show = 0.0
	var h := head_of(e)
	var d: Vector3 = h - w.me.eren.global_position
	w.me.kneel(atan2(-d.x, -d.z))
	_voice(e.k, 0.0, .55, .72)
	var first := not known.has(e.k)
	known[e.k] = true
	get_tree().create_timer(3.4).timeout.connect(func():
		if known.size() == ELDERS.size() and first:
			met.emit(e.reply + " Бес ата да сені таныды.")
		elif first:
			met.emit(e.reply + " Енді бұл түрдің айдаһарлары қасыңда ұшады. %d/5" % known.size())
		else:
			met.emit(e.reply))
	return true

func _voice(k: String, l: float, loud := 1.0, pitch := 1.0) -> void:
	if w.shots:
		return
	w.sound.hit("res://world/data/v_%s.wav" % k, linear_to_db(clampf(loud * 60.0 / maxf(l, 60.0), .05, 1.0)), PITCH[k] * pitch)
	w.me.shake = maxf(w.me.shake, .55 * loud * clampf(130.0 / maxf(l, 130.0), 0, 1))

# ---------------------------------------------------------------- үстіңнен өтетін алып
func _pass(dt: float, hero: Vector3, foot: bool) -> void:
	if over == null:
		var l: int = g.land(hero.x, hero.z)
		var id: String = w.data.rid[l - 1] if l else ""
		if not foot or not id in ["tylsym", "ajdar", "pyraq", "griffin", "wyvern", "qus"] or hush > .1 or w.inside:
			return
		_wait -= dt
		if _wait < 0.0:
			send(["fire", "ice", "steppe", "stone", "night"].pick_random(), hero)
		return
	_way[2] += dt
	var a: Vector3 = _way[0]
	var d: Vector3 = _way[1]
	var p: Vector3 = a + d * _way[2] * 34.0
	p.y = maxf(hero.y + 46.0 + pow((p - hero).length() * .011, 2.0) * 1.4, maxf(g.height(p.x, p.z), 0.0) + 30.0)
	over.position = Vector3(p.x, lerpf(over.position.y, p.y, 1.0 - exp(-dt * 1.2)), p.z)
	over.rotation = Vector3(0, atan2(-d.x, -d.z), sin(_way[2] * .4) * .08)
	over.t += dt
	over.flap = lerpf(over.flap, .15 if over.position.distance_to(hero) < 170.0 else 1.0, 1.0 - exp(-dt * 1.2))          # төбеңнен қалықтап өтеді
	over.ph += dt * TAU * .30
	over._pose_air()
	over.rig.flush(1.0 - exp(-dt * 10.0))
	if _way[2] > 17.0 and not _way[3]:
		_way[3] = true
		_voice(over.get_meta("k"), over.position.distance_to(hero), 1.0)
	if _way[2] > 44.0:
		over.queue_free()
		over = null
		_wait = randf_range(200.0, 340.0)

func send(k: String, hero: Vector3) -> void:
	over = WBeast.new()
	add_child(over)
	over.setup(g, "drake", k, 3.2)
	over.set_meta("k", k)
	var a := randf() * TAU
	var d := Vector3(cos(a), 0, sin(a))
	_way = [hero - d * 640.0, d, 0.0, false]
	over.position = _way[0] + Vector3(0, 90, 0)
	over.rig.mesh.visibility_range_end = 420.0
	for c in over.rig.sk.get_children():
		if c is MeshInstance3D:
			c.extra_cull_margin = 40.0
			if c != over.rig.mesh:
				c.visibility_range_begin = 420.0

## Аңдар кімге иіледі: ояу ата не төбедегі алып. Жоқ болса, null
func lord(p: Vector3) -> Variant:
	if off:
		return null
	if over and over.position.distance_to(p) < 260.0:
		return over.position
	for e in old:
		if e.node and e.wake > .3 and Vector2(e.pos.x - p.x, e.pos.z - p.z).length() < 240.0:
			return e.pos
	return null
