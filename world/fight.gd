class_name WFight extends Node3D
## Қол ұрысы: қылыштың үш соққысы, нысанаға алғандағы камера, балапанның оты, тиген сәттің тоқтауы.
## Басқару: сол жақ батырма қылыш, оң жақты ұстап тұрса садақ (сол жағымен атады), F от, бос орын жалтару.
var t: WTale
var on := false                     # қазір ұрыс кезі ме (t.armed)
var sword: Node3D
var sheath: Node3D
var out := 0.0                      # қылыш қынынан шыққан: қанша секунд қолында қалады
var cut := -1                       # қай соққы: 0, 1, 2; -1 жоқ
var k := 0.0                        # сол соққының басынан бері
var next := false                   # келесі соққы кезекте
var rest := 0.0                     # тізбек үзілмейтін уақыт
var last := -1
var struck := []
var prey: WFoe                      # соққы бағытталған жау
var aimk := 0.0                     # нысанаға алу: 0..1
var flame := false                  # балапан от шаша ала ма
var heat := 0.0                     # от шашып жатқан уақыты
var cool := 0.0                     # келесі отқа дейін
var score := {cut = 0, counter = 0, fall = 0, fire = 0, clean = 0, leap = 0}          # бот оқиды
var wake := Vector2.ZERO            # x қалған уақыты, y жылдамдығы: баяулаған сәт
var _stop := 0.0
var _jet: GPUParticles3D
var _glow: OmniLight3D
var _flash: OmniLight3D
var _trail: MeshInstance3D
var _dots: Array = []               # қылыш ізі: [түбі, ұшы, жасы]
var _was := {}
var _burn := []                     # жерде жанып қалған от: {n, t, f}
var _told := {}

## Сабы алақанның қай тұсында: қолдың өз осінде, білезіктен
const PALM := Vector3(-.034, -.082, -.012)
const COOL := 7.0
const REACH := 2.7
## Алақанның жолы (м, дененің өз осі: +X оң қол жағы, -Z алды) мен жүзінің бағыты: сермеу, өту, аяқталу, тоқтау.
## tm: толық ұзақтығы, a..b: жүзі кесетін кезі, p: күші, tw: кеуденің бұрылуы (сермегенде, аяқтағанда)
const CUTS := [
	{tm = .46, a = .13, b = .25, p = 7.0, tw = Vector2(-.62, .58), lean = Vector2(-.02, -.20), snd = 1.12, edge = Vector3(-.86, -.5, 0), roll = 1.3, at = [
		[Vector3(.46, 1.56, .06), Vector3(.35, .75, .56)], [Vector3(.26, 1.33, -.48), Vector3(.45, .18, -.87)], [Vector3(-.16, 1.06, -.46), Vector3(-.80, -.30, -.52)], [Vector3(-.28, 1.00, -.26), Vector3(-.90, -.20, .38)]]},
	{tm = .46, a = .12, b = .24, p = 7.0, tw = Vector2(.55, -.55), lean = Vector2(-.10, -.12), snd = 1.0, edge = Vector3(1, .08, 0), roll = -1.1, at = [
		[Vector3(-.24, 1.20, -.28), Vector3(-.85, .20, .48)], [Vector3(.04, 1.26, -.52), Vector3(-.40, .06, -.91)], [Vector3(.44, 1.30, -.34), Vector3(.84, .16, -.52)], [Vector3(.52, 1.28, -.08), Vector3(.80, .25, .55)]]},
	{tm = .74, a = .27, b = .40, p = 13.0, tw = Vector2(-.18, .14), lean = Vector2(.20, -.52), snd = .8, edge = Vector3(0, -1, 0), roll = 0.0, at = [
		[Vector3(.14, 1.90, .02), Vector3(.05, .45, .89)], [Vector3(.10, 1.66, -.46), Vector3(0, .62, -.78)], [Vector3(.05, 1.06, -.56), Vector3(0, -.28, -.96)], [Vector3(.05, .92, -.48), Vector3(0, -.55, -.83)]]}]

func _init(tale: WTale) -> void:
	t = tale
	t.add_child(self)
	sword = Node3D.new()
	sheath = Node3D.new()
	for n in [sword, sheath]:
		add_child(n)
		n.visible = false
	t.thing(sword, "eskiqylysh")
	t.thing(sheath, "qyn")
	_trail = MeshInstance3D.new()
	_trail.mesh = ImmediateMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trail.material_override = m
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail.extra_cull_margin = 9.0
	add_child(_trail)
	_flash = t.light(self, Color(1, .82, .55), 0.0, 6.0)
	_flash.shadow_enabled = false
	_glow = t.light(self, Color(1, .55, .2), 0.0, 17.0)
	_glow.shadow_enabled = false

## Уақытты тоқтату мен баяулату нақты секундпен саналады. Мәзір ашылса да, ойын баяу күйінде қалып қоймайды.
func _process(dt: float) -> void:
	var s := Engine.time_scale
	var real := dt / maxf(s, .01)
	_stop = maxf(_stop - real, 0.0)
	wake.x = maxf(wake.x - real, 0.0)
	Engine.time_scale = .04 if _stop > 0.0 else wake.y if wake.x > 0.0 else 1.0

func _exit_tree() -> void:
	Engine.time_scale = 1.0

func stop(sec: float) -> void:
	_stop = maxf(_stop, sec)

func slow(sec: float, v := .32) -> void:
	wake = Vector2(sec, v)

func clear() -> void:
	on = false
	out = 0.0
	cut = -1
	next = false
	aimk = 0.0
	heat = 0.0
	cool = 0.0
	prey = null
	_stop = 0.0
	wake = Vector2.ZERO
	_dots.clear()
	for b in _burn:
		b.n.queue_free()
	_burn.clear()
	if is_instance_valid(_jet):
		_jet.emitting = false
	t.w.me.aim = 0.0
	t.w.me.melee = 0.0
	t.hero.face = null
	t.ui.marks = []
	t.ui.flame = -1.0
	_hide()

func _hide() -> void:
	sword.visible = false
	sheath.visible = false
	(_trail.mesh as ImmediateMesh).clear_surfaces()

# ---------------------------------------------------------------- басқару
func _down(key: Key, b: MouseButton, pad: JoyButton, id: String) -> bool:
	if not t.control:
		return false
	return key != KEY_NONE and Input.is_physical_key_pressed(key) or b != MOUSE_BUTTON_NONE and Input.is_mouse_button_pressed(b) or pad != JOY_BUTTON_INVALID and Input.is_joy_button_pressed(0, pad) or t.bot.get(id, false)

## Осы кадрда ғана басылды ма
func _hit_key(id: String, down: bool) -> bool:
	var was: bool = _was.get(id, false)
	_was[id] = down
	return down and not was

func aiming() -> bool:
	return t.control and on and t.hush < .3 and heat <= 0.0 and t.roll <= 0.0 and cut < 0 and (Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) > .4 or t.bot.get("draw", false))

func trigger() -> bool:
	return t.control and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > .4)

## Дене қимылына дейін: соққыға қарай ұмтылу
func before(dt: float) -> void:
	on = t.armed
	if cut < 0 or not on:
		return
	var h := t.hero
	var c: Dictionary = CUTS[cut]
	var go := 0.0
	if k < c.b:
		go = 1.6
		if is_instance_valid(prey) and prey.alive():
			var d := WTale.flat(prey.position - h.global_position).length() - 1.75 * prey.big
			go = clampf(d / maxf(c.b - k, .05), 0.0, 9.0 if cut < 2 else 11.0)
	var v := -Vector3(sin(h.yaw), 0, cos(h.yaw)) * go
	h.vel = Vector3(v.x, h.vel.y, v.z)

func tick(dt: float) -> void:
	on = t.armed
	var ui := t.ui
	t.w.me.aim = aimk
	var close := 0.0                                 # жау жерде, қасында: камера жақындайды. Ұшып жүрсе, алыстан көрінгені керек
	for f in t.foes:
		if f.alive() and f.high < 1.6:
			close = maxf(close, smoothstep(9.0, 5.0, WTale.flat(f.global_position - t.hero.global_position).length()))
	t.w.me.melee = lerpf(t.w.me.melee, maxf(close, smoothstep(0.0, .3, heat)) * (1.0 - aimk), 1.0 - exp(-dt * 2.4))
	_fade(dt)
	if not on:
		if aimk > 0.0 or out > 0.0 or sheath.visible:
			aimk = 0.0
			out = 0.0
			cut = -1
			heat = 0.0
			t.hero.face = null
			_hide()
			ui.marks = []
			ui.flame = -1.0
		return
	var h := t.hero
	cool = maxf(cool - dt, 0.0)
	rest = maxf(rest - dt, 0.0)
	out = maxf(out - dt, 0.0)
	var aim := aiming()
	aimk = lerpf(aimk, 1.0 if aim else 0.0, 1.0 - exp(-dt * (11.0 if aim else 7.0)))
	if aimk < .01:
		aimk = 0.0
	h.face = t.w.me.look.x if aim else null
	if aim:
		out = minf(out, .0)
	if not aim and _hit_key("cut", trigger() or _down(KEY_NONE, MOUSE_BUTTON_NONE, JOY_BUTTON_X, "cut")) and t.hush < .3 and heat <= 0.0 and t.roll <= 0.0 and not t.used:
		if cut < 0:
			_begin()
		elif k > .10:
			next = true
	elif aim:
		_was["cut"] = true                   # атқан сәтте қылыш сермелмейді
	_swing(dt)
	if flame and _hit_key("fire", _down(KEY_F, MOUSE_BUTTON_NONE, JOY_BUTTON_RIGHT_SHOULDER, "fire")) and cool <= 0.0 and heat <= 0.0 and t.baby:
		_ignite()
	_breathe(dt)
	_apart()
	_mark(dt)
	_wear()

## Айдаһардың ішіне кіріп кетпейді
func _apart() -> void:
	for f in t.foes:
		if not f.alive() or f.high > 1.2 * f.big:
			continue
		var d := WTale.flat(t.hero.global_position - f.position)
		var r := 1.15 * f.big
		if d.length() < r and d.length() > .01:
			var p := t.hero.global_position + d.normalized() * (r - d.length()) * .35
			t.hero.global_position = Vector3(p.x, t.hero.global_position.y, p.z)

# ---------------------------------------------------------------- қылыш
func _begin() -> void:
	cut = (last + 1) % 3 if rest > 0.0 else 0
	last = cut
	k = 0.0
	next = false
	struck = []
	if out <= 0.0 and not _told.has("sword"):
		_told.sword = true
		t.bark("sword")
	out = 4.5
	prey = _near(6.0, .1)
	var h := t.hero
	var d := Vector3(-sin(t.w.me.look.x), 0, -cos(t.w.me.look.x))
	if prey:
		d = WTale.flat(prey.position - h.global_position).normalized()
	elif WTale.flat(h.vel).length() > 1.0:
		d = WTale.flat(h.vel).normalized()
	h.set_meta("turn", atan2(-d.x, -d.z))
	t.sfx("dodge", CUTS[cut].snd * (.96 + randf() * .08), -6)

## Қасындағы жау. dot: қараған бағыттан қаншалық ауытқуы мүмкін
func _near(r: float, dot: float) -> WFoe:
	var best: WFoe = null
	var s := 1e9
	var look := Vector3(-sin(t.w.me.look.x), 0, -cos(t.w.me.look.x))
	for f in t.foes:
		var d := WTale.flat(f.position - t.hero.global_position)
		if not f.alive() or d.length() > r * lerpf(1.0, f.big, .5) or f.high > 3.0 * f.big or d.length() > 2.0 and d.normalized().dot(look) < dot:
			continue
		var q := d.length() * (1.6 - d.normalized().dot(look))
		if q < s:
			s = q
			best = f
	return best

func _swing(dt: float) -> void:
	if cut < 0:
		return
	var h := t.hero
	var c: Dictionary = CUTS[cut]
	var was := k
	k += dt
	out = 4.5
	h.yaw = lerp_angle(h.yaw, float(h.get_meta("turn", h.yaw)), 1.0 - exp(-dt * 22.0))
	h.face = h.yaw
	if was < c.a and k >= c.a:
		t.sfx("slash", c.snd * (.95 + randf() * .1), -3)
		if cut == 2:
			t.w.me.shake = maxf(t.w.me.shake, .25)
	if k >= c.a and was <= c.b:
		for f in t.foes:
			if f.alive() and not f in struck and _touch(f):
				struck.append(f)
				_land(f, c)
	if t.roll > 0.0:
		cut = -1
	elif next and k > c.b + .07 or k >= c.tm:
		rest = .45
		var go := next
		cut = -1
		if go:
			_begin()
	if cut < 0:
		h.face = null

func _touch(f: WFoe) -> bool:
	var d := WTale.flat(f.position - t.hero.global_position)
	var fw := -Vector3(sin(t.hero.yaw), 0, cos(t.hero.yaw))
	return d.length() < REACH * lerpf(1.0, f.big, .55) and f.high < 2.5 * f.big and (d.length() < 1.3 * f.big or d.normalized().dot(fw) > .25)

func _land(f: WFoe, c: Dictionary) -> void:
	var d := WTale.flat(f.position - t.hero.global_position).normalized()
	var at := f.center() - d * .75 * f.big
	at.y = clampf(at.y, t.hero.global_position.y + .7, t.hero.global_position.y + 1.9)
	var counter: bool = f.state in ["dive", "leap"] or f.state == "wind2" and f.c > .3
	score.cut += 1
	f.damage(c.p * (1.5 if counter else 1.0), d, "heavy" if cut == 2 else "cut")
	Kit.burst(t, at, Color("ffe2a8"), 16 if cut < 2 else 30, 5.5, .018)
	Kit.burst(t, at, Color("ff9a4a"), 8, 3.0, .03)
	_flash.global_position = at
	_flash.light_energy = 3.5
	t.w.me.shake = maxf(t.w.me.shake, .55 if cut < 2 else 1.1)
	stop(.055 if cut < 2 else .10)
	if counter and f.alive():                # шабуылын дәл сәтінде кесіп тастады
		score.counter += 1
		f.stagger(2.6 if f.big < 1.2 else 1.6)
		t.safe = maxf(t.safe, .7)
		t.sfx("metal", 1.25, 0.0)
		slow(.45)
		t.ui.flash("Қайтардың!")

# ---------------------------------------------------------------- жалтару
## Жау тістейтін сәтте домалап кетті: уақыт баяулайды
func clean() -> void:
	if wake.x > 0.0:
		return
	score.clean += 1
	slow(.55)
	t.sfx("dodge", .7, 0.0)
	t.ui.flash("Дәл жалтардың!")

# ---------------------------------------------------------------- балапанның оты
static func jet() -> GPUParticles3D:
	var fl := GPUParticles3D.new()
	fl.amount = 170
	fl.visibility_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, .02, -1)
	pm.spread = 9.0
	pm.initial_velocity_min = 11.0
	pm.initial_velocity_max = 15.0
	pm.gravity = Vector3(0, 1.5, 0)
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.scale_min = .7
	pm.scale_max = 1.3
	var sc := Curve.new()
	sc.add_point(Vector2(0, .10))
	sc.add_point(Vector2(1, 1))
	var ct := CurveTexture.new()
	ct.curve = sc
	pm.scale_curve = ct
	var qm := QuadMesh.new()
	qm.size = Vector2(1.7, 1.7)
	var fm := ShaderMaterial.new()
	fm.shader = load("res://world/flame.gdshader")
	qm.material = fm
	fl.draw_pass_1 = qm
	fl.process_material = pm
	fl.lifetime = .85
	fl.emitting = false
	return fl

func _ignite() -> void:
	if not is_instance_valid(_jet):
		_jet = jet()
		add_child(_jet)
		var s := Kit.sparks(_jet, Color(1, .66, .26), 90, 1.1, .026, {speed = 13.0, spread = 17.0, dir = Vector3(0, .05, -1), gravity = Vector3(0, -3.5, 0)})
		s.emitting = false
		_jet.set_meta("sparks", s)
	heat = 1.05
	cool = COOL
	cut = -1
	score.fire += 1
	prey = _near(13.0, .5)
	t.hero.set_meta("turn", t.w.me.look.x)
	t.sfx("chirp", .8, 0.0)
	t.sfx("fire", 1.0, 2.0)
	if not _told.has("fire"):
		_told.fire = true
		t.bark("fire")

func _breathe(dt: float) -> void:
	if is_instance_valid(_jet):
		_jet.emitting = heat > .12
		(_jet.get_meta("sparks") as CPUParticles3D).emitting = heat > .12
	if heat <= 0.0 or t.baby == null:
		_glow.light_energy = lerpf(_glow.light_energy, 0.0, 1.0 - exp(-dt * 6.0))
		return
	heat = maxf(heat - dt, 0.0)
	var h := t.hero
	var ray := t.aim_ray()
	var mouth := t.baby.rig.at("head").origin - Vector3(sin(h.yaw), 0, cos(h.yaw)) * .12
	var to: Vector3 = ray[0] + ray[1] * 16.0
	if is_instance_valid(prey) and prey.alive():
		to = prey.center()
	var d := (to - mouth).normalized()
	h.face = atan2(-d.x, -d.z)
	_jet.global_position = mouth
	_jet.look_at(mouth + d, Vector3.UP if absf(d.y) < .98 else Vector3.RIGHT)
	_glow.global_position = mouth + d * 3.2
	_glow.light_energy = 10.0 * (1.0 + sin(t.time * 31.0) * .16 + sin(t.time * 47.0) * .08) * smoothstep(0.0, .2, heat)
	t.w.me.shake = maxf(t.w.me.shake, .16)
	if fmod(heat, .17) > fmod(heat + dt, .17):          # секундына алты рет тиеді
		for f in t.foes:
			var v := f.center() - mouth
			var l := v.dot(d)
			if f.alive() and l > 0.0 and l < 12.5 and (v - d * l).length() < .9 + l * .17 + .5 * f.big:
				f.damage(2.6, d, "fire")
				Kit.burst(t, f.center(), Color("ffb060"), 12, 4.0, .045)
		var g := mouth + d * (4.0 + (1.0 - heat) * 7.0)
		if d.y < .12 and g.y - t.g.height(g.x, g.z) < 2.4 and t.g.height(g.x, g.z) > .15 and _burn.size() < 7:
			_kindle(t.on(g.x + randf_range(-.8, .8), g.z + randf_range(-.8, .8)))

## Оттан кейін жерде аз уақыт жанып қалады
func _kindle(p: Vector3) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = p
	_burn.append({n = n, t = 0.0, f = t.blaze(n, 3, .5, .05)})

func _fade(dt: float) -> void:
	_flash.light_energy = lerpf(_flash.light_energy, 0.0, 1.0 - exp(-dt * 14.0))
	if not on:
		_glow.light_energy = lerpf(_glow.light_energy, 0.0, 1.0 - exp(-dt * 6.0))
	for b in _burn.duplicate():
		b.t += dt
		var s: float = smoothstep(0.0, .25, b.t) * smoothstep(4.2, 2.6, b.t)
		for i in 3:
			(b.f as MultiMesh).set_instance_custom_data(i, Color(0, .5 * s * (1.0 if i == 0 else .7), .5, .2))
		if b.t > 4.2:
			b.n.queue_free()
			_burn.erase(b)
	for q in _dots:
		q[2] += dt
	while _dots and _dots[0][2] > .20:
		_dots.pop_front()
	if sheath.visible or _dots:
		_ribbon()

# ---------------------------------------------------------------- қалыптары
static func ease_(a: float) -> float:
	return a * a * (3.0 - 2.0 * a)

## Соққының u сәтіндегі алақан мен жүзі: [орны, бағыты, кеуде бұрылысы, еңісі]
static func path(i: int, s: float) -> Array:
	var c: Dictionary = CUTS[i]
	var p: Array = c.at
	var m: float = (c.a + c.b) * .5
	var u := 0.0
	var tw := 0.0
	var a := 0
	if s < c.a:
		u = ease_(clampf(s / c.a, 0, 1))
		return [p[0][0], p[0][1], lerpf(0.0, c.tw.x, u), lerpf(0.0, c.lean.x, u)]
	if s < m:
		u = (s - c.a) / (m - c.a)
		u = u * u
		tw = .5 * u
	elif s < c.b:
		a = 1
		u = (s - m) / (c.b - m)
		u = 1.0 - (1.0 - u) * (1.0 - u)
		tw = .5 + .5 * u
	else:
		a = 2
		u = 1.0 - pow(1.0 - clampf((s - c.b) / .10, 0, 1), 2.0)
		tw = 1.0
	return [(p[a][0] as Vector3).lerp(p[a + 1][0], u), (p[a][1] as Vector3).slerp((p[a + 1][1] as Vector3).normalized(), u), lerpf(c.tw.x, c.tw.y, tw), lerpf(c.lean.x, c.lean.y, tw)]

## Қолын p нүктесіне апарып, ұстағанын d бағытына қаратады. side: "L" оң қолы (+X), "R" сол қолы
## edge: жүзі қай жаққа қарайды, roll: білектің бұралуы
static func grip(r: WRig, side: String, p: Vector3, d: Vector3, twist := 1.35, edge := Vector3.ZERO, roll := 0.0) -> void:
	r.reach(side, WDeep.by_chest(r, r.sk.global_transform * p), roll)
	r.curl(side, 1.0)
	var y := d.normalized()
	var z := Vector3.RIGHT if edge == Vector3.ZERO else edge.cross(y)
	if z.length() < .2 or absf(z.normalized().dot(y)) > .95:
		z = Vector3.BACK
	z = (z - y * z.dot(y)).normalized()
	var want := Basis(y.cross(z), y, z) * WDeep.FIST.transposed()
	var q := (r.sk.get_bone_global_pose(r.id.chest).basis.get_rotation_quaternion() * WRig.quat(r.pose["arm" + side]) * WRig.quat(r.pose["fore" + side])).inverse() * want.orthonormalized().get_rotation_quaternion()
	var w := q.get_angle() if q.get_angle() < PI else TAU - q.get_angle()
	r.pose["hand" + side] = Quaternion.IDENTITY.slerp(q, minf(1.0, twist / maxf(w, .01)))

## Соққы. still: 1 тұрған жерінде, 0 жүгіріп келе жатып
static func strike(r: WRig, i: int, s: float, still := 1.0) -> void:
	var c: Dictionary = CUTS[i]
	var q := path(i, s)
	var w := ease_(clampf(s / .07, 0, 1))
	r.turn("spine", q[3] * .6, q[2] * .45)
	r.turn("chest", q[3] * .5, q[2] * .55)
	r.turn("neck", -q[3] * .35, -q[2] * .45)
	r.turn("head", -q[3] * .35, -q[2] * .45)
	var st: float = smoothstep(c.a * .4, c.b, s) * smoothstep(c.tm + .1, c.b + .1, s)          # алға аттап тұру
	var f := "R" if i != 1 else "L"
	var b := "L" if i != 1 else "R"
	r.turn("thigh" + f, lerpf(.30, .78, st))
	r.turn("shin" + f, lerpf(-.35, -.80, st))
	r.turn("foot" + f, .05)
	r.turn("thigh" + b, lerpf(-.12, -.42, st))
	r.turn("shin" + b, lerpf(-.20, -.42, st))
	r.turn("foot" + b, lerpf(0.0, .35, st))
	r.sk.position.y = -lerpf(.04, .14, st) * maxf(still, .6)
	grip(r, "L", q[0], q[1], 1.5, c.edge, float(c.roll) * w)
	if i == 2:
		r.reach("R", WDeep.by_chest(r, r.sk.global_transform * ((q[0] as Vector3) - (q[1] as Vector3).normalized() * .10)))
		r.curl("R", 1.0)
	else:
		r.turn("armR", .25 - .35 * w, 0, -.45)
		r.turn("foreR", 1.0)

## Қылышы қолында, дайын тұр. k: қаншалық
static func ready(r: WRig, time: float, k := 1.0) -> void:
	var keep := {}
	for b in ["armL", "foreL", "handL"]:
		keep[b] = WRig.quat(r.pose.get(b, Vector3.ZERO))
	grip(r, "L", Vector3(.30, 1.02 + sin(time * 1.7) * .008, -.30), Vector3(-.25, .62, -.75), 1.2)
	for b in keep:
		r.pose[b] = keep[b].slerp(WRig.quat(r.pose[b]), k)

## Сол қолымен көрсетіп, балапанға бұйырады
static func command(r: WRig, a: float, up: float) -> void:
	r.turn("chest", -.05, -.25 * a)
	r.turn("armR", lerpf(.1, 1.45, a) + up, 0, -.12)
	r.turn("foreR", lerpf(.3, .12, a))
	r.turn("handR", -.25 * a)

## Садақ тарту: сол қолында садақ, оң қолы жібін бетіне дейін тартады. up: көзінің еңісі
static func bend(r: WRig, pull: float, up: float) -> void:
	var a := clampf(up, -.9, .9)
	var u := smoothstep(0.0, .5, pull)
	r.turn("spine", a * .25, -.42 * u)
	r.turn("chest", a * .25, -.42 * u)
	r.turn("neck", a * .1, .30 * u)
	r.turn("head", a * .1, .42 * u, -.06 * u)
	r.curl("R", 1.0)
	r.curl("L", .8, .4)
	var eye := Vector3(0, r.rest.armL.y + .07, -.02)
	var d := Vector3(0, sin(a), -cos(a))
	r.reach("R", WDeep.by_chest(r, r.sk.global_transform * (eye + d * lerpf(.34, .62, u) + Vector3(-.03, 0, 0))), 0.0, Vector3(.9, -.5, .1))
	r.reach("L", WDeep.by_chest(r, r.sk.global_transform * (eye + d * lerpf(.50, .06, pull) + Vector3(.07, .02, 0))), 0.0, Vector3(1.0, .15, .6))

## Алға домалау: бүк түсіп, бір айналады. u: 0..1. Денесінің ортасы жерге жақындайды, сосын аяғына тұрады
static func tumble(r: WRig, u: float) -> void:
	var a := -TAU * smoothstep(0.0, 1.0, u)
	var hub := Vector3(0, .98, -.10)
	var z := smoothstep(0.0, .28, u) * smoothstep(1.0, .66, u)
	r.rotation.x = a
	r.position = Vector3(0, lerpf(hub.y, .44, z), hub.z * (1.0 - z)) - Basis(Vector3.RIGHT, a) * hub
	r.sk.position.y = -.10 * z
	r.turn("spine", -.75 * z)
	r.turn("chest", -.55 * z)
	r.turn("neck", -.45 * z)
	r.turn("head", -.45 * z)
	for s in ["L", "R"]:
		r.turn("thigh" + s, 2.0 * z)
		r.turn("shin" + s, -2.1 * z)
		r.turn("arm" + s, 1.0 * z, 0, (-.2 if s == "L" else .2) * z)
		r.turn("fore" + s, 1.5 * z)

## WTale._pose шақырады: Ереннің ұрыс кезіндегі қолы, кеудесі, аяғы
func pose(_dt: float) -> void:
	if not on:
		return
	var h := t.hero
	var r := h.rig
	if t.roll > 0.0:
		return
	if cut >= 0:
		var c: Dictionary = CUTS[cut]
		h.quick = k > c.a * .5 and k < c.b + .12
		strike(r, cut, k, 1.0 - h.run_k)
		return
	if heat > 0.0:                          # сол қолымен көрсетіп, балапанға бұйырады
		command(r, smoothstep(0.0, .2, heat) * smoothstep(1.05, .85, heat), t.w.me.look.y)
		return
	if out > 0.0 and aimk < .1:             # қылышы қолында, дайын тұр
		var w := 1.0 - h.run_k
		var o := minf(out * 2.0, 1.0)
		if w * o > .05:
			ready(r, h._t, w * o)

## Сол қолымен ұстағандар (Гүлімай): дәл сол соққы, айнадағыдай
static func left(r: WRig, i: int, s: float) -> void:
	var c: Dictionary = CUTS[i]
	var q := path(i, s)
	var m := Vector3(-1, 1, 1)
	r.turn("spine", q[3] * .6, -q[2] * .45)
	r.turn("chest", q[3] * .5, -q[2] * .55)
	r.turn("neck", -q[3] * .35, q[2] * .45)
	r.turn("head", -q[3] * .35, q[2] * .45)
	grip(r, "R", q[0] * m, q[1] * m, 1.5, c.edge * m, -float(c.roll))
	if i == 2:
		r.curl("L", 1.0)
		r.reach("L", WDeep.by_chest(r, r.sk.global_transform * ((q[0] as Vector3) * m - ((q[1] as Vector3) * m).normalized() * .10)))
	else:
		r.turn("armL", -.05, 0, .45)
		r.turn("foreL", 1.0)

## Қылыш пен қынның орны: сүйектер соңғы қалпына келген соң
func _wear() -> void:
	var r := t.hero.rig
	var hip := r.at("hips").orthonormalized()
	sheath.visible = true
	sword.visible = true
	sheath.global_transform = hip * SIDE
	if out > 0.0:
		var hand := r.at("handL").orthonormalized()
		sword.global_transform = hand * Transform3D(WDeep.FIST, PALM)
		if cut >= 0 and k > CUTS[cut].a - .03 and k < CUTS[cut].b + .08:
			var x := sword.global_transform
			_dots.append([x * Vector3(0, .24, 0), x * Vector3(.02, .73, 0), 0.0])
	else:
		sword.global_transform = hip * SIDE * Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, -1)), Vector3(0, .078, 0))

static var SIDE := Transform3D(Basis.from_euler(Vector3(-.62, 0, .06)) * Basis(Vector3.UP, PI / 2), Vector3(-.190, .035, -.075))

func _ribbon() -> void:
	var m: ImmediateMesh = _trail.mesh
	m.clear_surfaces()
	if _dots.size() < 2:
		return
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := _dots.size()
	for i in n - 1:
		var a: Array = _dots[maxi(i - 1, 0)]
		var b: Array = _dots[i]
		var c: Array = _dots[i + 1]
		var d: Array = _dots[mini(i + 2, n - 1)]
		for j in 5 if i == n - 2 else 4:
			var u := j / 4.0
			var age: float = lerpf(b[2], c[2], u) / .20
			var col := Color(.95, .97, 1.0, .60 * pow(maxf(1.0 - age, 0.0), 1.6))
			for e in 2:
				m.surface_set_color(Color(col, 0.0) if e == 0 else col)
				m.surface_add_vertex((b[e] as Vector3).cubic_interpolate(c[e], a[e], d[e], u))
	m.surface_end()

# ---------------------------------------------------------------- экран
## Жаудың төбесіндегі өмір сызығы: соңғы тиген не ең жақын жаудыкі
func _mark(dt: float) -> void:
	var list := []
	var c: Camera3D = t.w.cam
	for f in t.foes:
		if not f.alive() or f.hunt and f.hp >= f.full:
			continue
		f.ghost = move_toward(f.ghost, f.hp, dt * f.full * .55) if f.sore <= 0.0 else f.ghost
		var p := f.center() + Vector3(0, .95 * f.big + .25, 0)
		var d := c.global_position.distance_to(p)
		if d > 60.0 or c.is_position_behind(p):
			continue
		var a := clampf((60.0 - d) / 12.0, 0, 1) * (1.0 if f.hp < f.full or f.big > 1.2 else .55)
		list.append({p = c.unproject_position(p), k = f.hp / f.full, g = f.ghost / f.full, a = a, w = clampf(560.0 / d, 44.0, 120.0) * (1.9 if f.big > 1.2 else 1.0), n = "Алып виверн" if f.big > 1.2 else "", s = f.state in ["stun", "burn", "fall"]})
	t.ui.marks = list
	t.ui.flame = 1.0 - cool / COOL if flame else -1.0

# ---------------------------------------------------------------- ұрыс алаңы (мәзірден)
const WAVES := [["Екі виверн", 2, false], ["Үш виверн", 3, false], ["Алып виверн", 1, true]]
## Сюжетсіз ұрыс: шалғында үш толқын. Бәрі ашық: қылыш, садақ, от.
func arena() -> void:
	var w = t.w
	w.day.hour = 16.9
	var c := t.on(WTale.MEADOW.x + 46.0, WTale.MEADOW.y + 20.0)
	t.add_baby("shoulder")
	t._lives(5)
	w.me.jumps = false
	t.put(c, c + Vector3(10, 0, -18))
	t.armed = true
	flame = true
	t.free_hands()
	w.sound.loops.calm.stream_paused = true
	t.fade(0.0, 1.0)
	t.toast("Сол жақ батырма: қылыш.   Оң жағын ұстап тұр: садақ, сол жағымен ат.   Бос орын: жалтару.   F: от", 12.0)
	var i := 0
	while true:
		t.ui.big(WAVES[i][0], 2.6, .30)
		t.mark("толқын %d" % (i + 1))
		await t.wait(1.2)
		if t.bot.has("still"):                 # сынақ: жауды өзі қояды
			return
		_call(t.hero.global_position, WAVES[i][1], WAVES[i][2])
		while t.hp > 0 and t.foes.any(func(f): return f.alive()):
			if t.bot:
				t.bot.foe = null
				for f in t.foes:
					if f.alive() and (t.bot.foe == null or f.position.distance_to(t.hero.global_position) < t.bot.foe.position.distance_to(t.hero.global_position)):
						t.bot.foe = f
			await t.frame
		t.bot.erase("foe")
		t.bot.erase("draw")
		if t.hp <= 0:
			t.control = false
			t.mark("lost")
			await t.fade(1.0, .8)
			t._lives(5)
			t.put(c, c + Vector3(10, 0, -18))
			t.free_hands()
			t.fade(0.0, .8)
			continue                         # сол толқын қайта басталады
		t.mark("жеңіс %d" % (i + 1))
		i += 1
		await t.wait(2.2)
		t._lives(mini(t.hp + 2, 5))
		if i >= WAVES.size():
			t.ui.big("Жеңдің!", 4.0, .36)
			t.mark("алаң бітті")
			await t.wait(5.0)
			i = 0

func _call(c: Vector3, n: int, boss: bool) -> void:
	for f in t.foes:
		f.queue_free()
	t.foes.clear()
	for i in n:
		var a: float = t.w.me.look.x + PI * .5 + (i - (n - 1) * .5) * 1.1
		var p := c + Vector3(cos(a), 0, -sin(a)) * 24.0
		var f := WFoe.new()
		t.add_child(f)
		f.begin(t, t.on(p.x, p.z), 9.0, false, 2.1 if boss else 1.0)
		f.life(220.0 if boss else 30.0)
		f.turn = a
		f.bite.connect(t.hurt)
		t.foes.append(f)
