class_name WMount extends WDragon
## Ереннің айдаһары, физикамен ұшады. Денесі мен қозғалысы scripts/wyrm.gd ішінде,
## бұл файл оны ашық әлемге жалғайды: жер, су, төбе, қону, шақырғанда келу.
## WDragon сияқты басқарылады, сондықтан ойыншы, дыбыс пен экран екеуінің айырмасын білмейді.

## Wyrm «ойыннан» күтетін нәрселер: жердің биіктігі, дыбыс, сілкініс
class Host:
	var world
	var shake := 0.0
	var heard := []
	func sfx(n: String, pitch := 1.0) -> void:
		if heard.size() < 6:
			heard.append([n, pitch])

const SWIM := 2.0                   # терең суда денесінің жартысы батып жүзеді
const EDGE := Vector2(17150, 8650)
var w: Wyrm
var host := Host.new()
var water := Callable()             # нүктедегі су деңгейі (көл), су жоқ болса 0
var _wet := 0.0
var _wet_t := 0.0
var _rise := 0.0                    # көтерілген соң біраз күшті қағады
var _site = null
var _still := false
var _held := [Vector3.ZERO, Vector3.ZERO]

func setup(ground: WGround, _kind := "hero") -> void:
	g = ground
	host.world = self
	w = Wyrm.new(host)
	w.bare = true
	w.thick = 2.6
	w.top_level = true
	w.set_process(false)            # көрінісін өзіміз жаңартамыз: Ерен мен камера бір кадр қалып қоймауы үшін
	add_child(w)
	w.hide_mat.set_shader_parameter("tint", Color(1.32, .92, .74))        # ашық аспанның көгі терісін күлгін қылып жібермесін
	w.hide_mat.set_shader_parameter("rim", 0.04)

## Жердің, судың не төбенің биіктігі
func height(p: Vector3) -> float:
	var h := g.height(p.x, p.z)
	h = maxf(h, _wet - SWIM)
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.2, 0), p - Vector3(0, 7.0, 0), 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return maxf(h, r.position.y) if r else h

func put(p: Vector3, dir: float, v: float, ground := false) -> void:
	mode = GROUND if ground else FLY
	_site = null
	_rise = 0.0
	_wet_t = 0.0
	var at := p + Vector3(0, Wyrm.STAND, 0) if ground else p
	w.guide = null
	w.global_transform = Transform3D(Basis(Vector3.UP, dir + PI), at)
	w.linear_velocity = Vector3(-sin(dir), 0, -cos(dir)) * v
	w.angular_velocity = Vector3.ZERO
	w.look = Vector3(-sin(dir), 0, -cos(dir))
	w.grounded = ground
	w.on_ground = 1.0 if ground else 0.0
	w.spread = 0.0 if ground else 1.0
	w.effort = 0.0
	w.brake = 0.0
	w.tuck = 0.0
	w.leap = -1.0
	w.air_t = 9.0
	w.land_t = 9.0
	w.reset_pose()
	_sync(0.0)

func saddle() -> Transform3D:
	var s := w.seat.global_transform
	var b := s.basis.orthonormalized()
	return Transform3D(Basis(-b.x, b.y, -b.z), s.origin - b.y * 0.90)

func burning() -> bool:
	return w.flame.emitting

func mouth() -> Vector3:
	return w.mouth().origin

func hold(on: bool) -> void:
	if on == w.freeze or _still:
		return
	if on:
		_held = [w.linear_velocity, w.angular_velocity]
		w.freeze = true
	else:
		w.freeze = false
		w.linear_velocity = _held[0]
		w.angular_velocity = _held[1]

func heard() -> Array:
	var h := host.heard
	host.heard = []
	return h

func take_off() -> void:
	if mode == GROUND:
		_rise = 1.7

func _way(yw: float, pt: float) -> Vector3:
	return Vector3(-sin(yw) * cos(pt), sin(pt), -cos(yw) * cos(pt))

func fly(dt: float, want: Vector2, inp: Vector3, boost: bool) -> void:
	_site = null
	w.guide = null
	_rise = maxf(_rise - dt, 0.0)
	var yw := want.x - inp.x * 1.1
	var pt := clampf(want.y + inp.z * 0.75, -1.25, 1.05)
	var dive := boost and pt < -.30
	w.brake = move_toward(w.brake, clampf(-inp.y, 0.0, 1.0), dt * 4.0)
	w.tuck = move_toward(w.tuck, 1.0 if dive else 0.0, dt * 3.0)
	w.power = lerpf(w.power, 2.1 if boost else 1.25, 1.0 - exp(-dt * 2.0))
	w.thrust = 0.0 if w.brake > .2 else (1.0 if boost else .48 + .52 * maxf(inp.y, 0.0))
	w.climb = 1.0 if inp.z > .5 or _rise > 0.0 else 0.0
	w.fire = fire
	if w.brake < .3:
		pt = maxf(pt, _clear(yw))
		if _too_low():                      # шүйілуден дер кезінде шығады
			pt = maxf(pt, .35)
			w.tuck = move_toward(w.tuck, 0.0, dt * 8.0)
	if w.global_position.y > limit:
		pt = minf(pt, (limit - w.global_position.y) / 200.0)
	w.look = _way(yw, pt)
	_sync(dt)
	mode = GROUND if w.grounded else FLY

## Алдында тау тұрса, соның үстінен өтетін бұрыш: тірі айдаһар өзі соғылмайды
func _clear(yw: float) -> float:
	var p := w.global_position
	var v := Kit.flat(w.linear_velocity)
	var f := (v.normalized() + Vector3(-sin(yw), 0, -cos(yw)) * .6).normalized()
	var out := -9.0
	for t in [.35, .8, 1.4, 2.2]:
		var d := maxf(v.length(), 12.0) * float(t)
		var q := p + f * d
		var need: float = maxf(g.height(q.x, q.z), _wet) + 6.5 - p.y
		if need > d * -.6:
			out = maxf(out, atan2(need, d))
	return minf(out, 1.05)

## Осы жылдамдықпен түссе, жерге соғылмай көтеріліп үлгере ме
func _too_low() -> bool:
	var v := w.linear_velocity
	if v.y > -4.0:
		return false
	var p := w.global_position
	var sp := v.length()
	var q := p + Kit.flat(v) * .8
	var room := p.y - maxf(maxf(g.height(p.x, p.z), g.height(q.x, q.z)), _wet) - 7.0
	return room < sp * sp * (1.0 - Kit.flat(v).length() / sp) / 24.0 - v.y * .25

func ground_step(dt: float, dir: Vector3, run: bool) -> void:
	if _still:
		return
	w.guide = null
	_site = null
	var v := dir.length()
	var f := Kit.flat(w.global_basis.z).normalized()
	w.power = 1.25
	w.brake = 0.0
	w.thrust = minf(v, 1.0)
	w.tuck = 1.0 if run else 0.0
	w.look = dir.normalized() if v > .05 else f
	_rise = maxf(_rise - dt, 0.0)
	w.climb = 1.0 if _rise > 0.0 else 0.0
	w.fire = fire
	_sync(dt)
	mode = GROUND if w.grounded else FLY

func land_step(dt: float) -> bool:
	if _site == null:                       # алдындағы ең жазық жер
		var p := w.global_position
		var f := Kit.flat(w.linear_velocity)
		f = f.normalized() if f.length() > 2.0 else Vector3(-sin(yaw), 0, -cos(yaw))
		var best := 1e9
		for d in [14.0, 20.0, 27.0, 35.0]:
			for a in [0.0, .35, -.35]:
				var q := p + f.rotated(Vector3.UP, a) * float(d)
				var h := g.height(q.x, q.z)
				var bad: float = (1.0 - g.normal(q.x, q.z, 4.0).y) * 40.0 + absf(a) + absf(float(d) - 20.0) * .03 + (30.0 if h < _wet - .8 else 0.0) + (12.0 if height(Vector3(q.x, h + 4.0, q.z)) > h + .5 else 0.0)
				if bad < best:
					best = bad
					_site = Vector3(q.x, h, q.z)
	_guide(_site)
	_sync(dt)
	if w.grounded:
		mode = GROUND
		_site = null
		w.guide = null
		return true
	return false

func _guide(t: Vector3) -> void:
	w.guide = Vector3(t.x, g.height(t.x, t.z), t.z)
	w.fire = false
	w.climb = 0.0
	w.brake = 1.0
	w.tuck = 0.0
	var d := Kit.flat(t - w.global_position)
	if d.length() > 5.0:
		w.look = d.normalized()

func fetch_step(dt: float, t: Vector3) -> void:
	var d := t - w.global_position
	var f := Vector2(d.x, d.z).length()
	if w.grounded and f > 7.0:              # жерден серпіліп көтеріледі
		w.guide = null
		w.look = Kit.flat(d).normalized()
		w.climb = 1.0
		w.thrust = 0.0
		_sync(dt)
		mode = FLY
	elif w.grounded:
		w.guide = null
		mode = GROUND
		_sync(dt)
	elif f > 75.0:
		fly(dt, Vector2(atan2(-d.x, -d.z), clampf((d.y + 14.0 + f * .12) / maxf(f, 1.0), -.6, .5)), Vector3(0, .4, 0), f > 260.0)
		mode = FLY
	else:
		_guide(t)
		_sync(dt)
		mode = FLY

func still(p: Vector3, dir: float, air: bool, ph := 0.0) -> void:
	_still = true
	w.freeze = true
	put(p, dir, 0.0, not air)
	w.effort = 0.9 if air else 0.0
	w.phase = ph
	w.load_g = 1.2 if air else 0.0
	if air:
		w.global_basis = w.global_basis * Basis.from_euler(Vector3(-.06, 0, -.30))
		w.arm_a = [sin(ph) * .5, sin(ph - .5) * .55, sin(ph - 1.0) * .6]
	w.reset_pose()
	for i in 3:
		w._process(.001)
	_sync(0.0)

## Физика күйін WDragon айнымалыларына көшіреді
func _sync(dt: float) -> void:
	_wet_t -= dt
	if _wet_t <= 0.0:
		_wet_t = .3
		_wet = water.call(w.global_position) if water.is_valid() else 0.0
	w._process(dt)
	var t := w.vis
	global_transform = Transform3D(Basis(), t.origin)
	var f := t.basis.z
	if absf(f.y) < .99:
		yaw = atan2(-f.x, -f.z)
	pitch = asin(clampf(f.y, -1, 1))
	bank = -asin(clampf(t.basis.x.y, -1, 1))
	rate = Vector2(w.angular_velocity.y, 0)
	speed = w.linear_velocity.length() if not w.grounded else Kit.flat(w.linear_velocity).length()
	flap = clampf(w.effort, 0.0, 1.0)
	phase = w.phase
	hot = lerpf(hot, 1.0 if burning() else 0.0, 1.0 - exp(-dt * 10.0))
	bump = host.shake
	host.shake = 0.0
	# Әлемнің шеті
	if not _still and (absf(t.origin.x) > EDGE.x or absf(t.origin.z) > EDGE.y):
		var p := w.global_position
		var v := w.linear_velocity
		if absf(p.x) > EDGE.x:
			v.x = -signf(p.x) * minf(absf(v.x), 12.0)
		if absf(p.z) > EDGE.y:
			v.z = -signf(p.z) * minf(absf(v.z), 12.0)
		w.global_position = Vector3(clampf(p.x, -EDGE.x, EDGE.x), p.y, clampf(p.z, -EDGE.y, EDGE.y))
		w.linear_velocity = v
