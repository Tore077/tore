class_name WSteed extends WBeast
## Мінетін Пырақ. Салмағы бар: бірден шаппайды, бірден тоқтамайды, жылдам болса кең айналады, еңісте таяды.
## Қанаты жерден ұшып кетуге емес, секіргенде қалықтауға жетеді.
signal thud(p: Vector3, k: float)               # тұяқ жерге тиді
signal voice(n: String)                          # кісінеу, қанат қағу
const WALK := 1.7
const TROT := 4.4
const TOP := 15.0
const SKID := .70                                # жердің тіктігі (normal.y) осыдан аз болса, таяды
var sp := 0.0
var rate := 0.0
var vy := 0.0
var on_ground := true
var slide := Vector3.ZERO
var flaps := 0
var hit := 0.0                                   # жерге түскен соққы, камера соны сезеді
var water := -1e6
var stop_ := 0.0                                 # кедергінің алдында тоқтап тұр
var _hop := false
var _rear := 0.0                                 # тік тұрғанына қанша уақыт болды
var _wet := false
var _from := 0.0
const REAR := 2.4

func start(ground_: WGround, p: Vector3, yaw: float, s := 1.02) -> void:
	setup(ground_, "pyraq", "", s)
	ground = true
	position = Vector3(p.x, ground_.height(p.x, p.z), p.z)
	rotation = Vector3(0, yaw, 0)
	hoof.plant()
	hoof.beat = func(at: Vector3, k: float): thud.emit(at, k)
	gait(0.0, 0.0)

func fwd() -> Vector3:
	return Vector3(-sin(rotation.y), 0, -cos(rotation.y))

func floor_y(p: Vector3) -> float:
	var h := g.height(p.x, p.z)
	if not is_inside_tree():
		return h
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, position.y + 1.1, p.z), Vector3(p.x, position.y - 2.4, p.z), 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return maxf(h, r.position.y) if r else h

## Алдында қабырға не ағаш бар ма: кеудесінің екі жағынан қарайды
func _blocked(f: Vector3, far: float) -> bool:
	var sd := Vector3(-f.z, 0, f.x) * .32 * size
	for e in [-1.0, 1.0]:
		var a: Vector3 = position + Vector3(0, 1.15 * size, 0) + sd * e
		var q := PhysicsRayQueryParameters3D.create(a, a + f * far, 1)
		var r := get_world_3d().direct_space_state.intersect_ray(q)
		if r and absf(r.normal.y) < .6:
			return true
	return false

func busy() -> bool:
	return _rear > 0.0 or not on_ground

func speed() -> float:
	return sp

## dir: қайда барғысы келеді (көлденең, 0..1), run: шап, hop: бос орын басылды, hold: басып тұр
func drive(dt: float, dir: Vector3, run: bool, hop := false, hold := false) -> void:
	t += dt
	var f := fwd()
	var want := 0.0
	var turn_to := 0.0
	var L := clampf(dir.length(), 0, 1)
	var n := g.normal(position.x, position.z, 1.6)
	var deck := position.y - g.height(position.x, position.z) > .4          # көпір, алаң: жердің еңісі бұған қатысы жоқ
	if deck:
		n = Vector3.UP
	var grade := -(n.x * f.x + n.z * f.z) / maxf(n.y, .2)          # өрге қарай оң
	if L > .05:
		var d := wrapf(atan2(-dir.x, -dir.z) - rotation.y, -PI, PI)
		want = TOP if run else lerpf(WALK * .7, TROT, smoothstep(.25, .9, L))
		want *= clampf(1.0 - 1.4 * maxf(grade - .10, 0.0), .22, 1.0) * clampf(1.0 - .9 * maxf(-grade - .25, 0.0), .45, 1.0)
		var wide := absf(d)
		want = lerpf(want, minf(want, 2.2), smoothstep(1.5, 2.5, wide))          # артқа бұрылса, әуелі баяулайды
		want = lerpf(want, minf(want, 7.5), smoothstep(.7, 1.5, wide))
		turn_to = clampf(d * 2.8, -1.0, 1.0) * clampf(8.2 / maxf(sp, .1), .50, 2.1)
		if absf(d) < .03:
			turn_to *= absf(d) / .03
	var deep := water - g.height(position.x, position.z)
	if deep > .45 * size and not deck:
		want *= .55
	if on_ground and _rear <= 0.0 and sp > .2:
		var nose := position + f * (1.5 * size + sp * .30)
		var sea := maxf(water, 0.0) - g.height(nose.x, nose.z) > 1.25 * size and not deck          # терең суға кірмейді
		if sea or _blocked(f, 1.25 * size + sp * .22):
			want = 0.0
			if sp > 7.0 and stop_ <= 0.0:
				voice.emit("neigh")
			stop_ = .5
			sp = maxf(sp - 26.0 * dt, 0.0)
	stop_ -= dt
	if n.y < SKID and not deck and grade > 0.0:          # тым тік: өрлей алмайды
		want = minf(want, .6)
	if _rear > 0.0:
		want = 0.0
		turn_to *= .3
	# екпін: шапқан сайын қиындайды; тоқтау екі секундтай созылады
	var acc := lerpf(4.0, 1.3, clampf(sp / TOP, 0, 1)) if want > sp else (3.4 if L > .05 else 6.2)
	if on_ground:
		sp = move_toward(sp, want, acc * dt)
	rate = lerpf(rate, turn_to * (1.0 if on_ground else .45), 1.0 - exp(-dt * lerpf(5.5, 3.2, clampf(sp / TOP, 0, 1))))
	rotation.y = wrapf(rotation.y + rate * dt, -PI, PI)
	f = fwd()
	# таю
	if on_ground:
		var down := Vector3(n.x, 0, n.z)
		if n.y < SKID + .04 and not deck:
			slide += down.normalized() * (SKID + .06 - n.y) * 60.0 * dt
		slide = slide.limit_length(9.0) * exp(-dt * (1.2 if n.y < SKID + .04 else 5.0))
		if slide.length() > .02:
			for q in hoof.feet:                     # тұяқтары жермен сырғиды
				q.at += slide * dt
				q.at.y = g.height(q.at.x, q.at.z)
	position += (f * sp + slide) * dt
	var y0 := floor_y(position + f * .62 * size)
	var y1 := floor_y(position - f * .74 * size)
	var mid := (y0 + y1) * .5
	if on_ground:
		if hop and _rear <= 0.0:
			if sp > 2.2:
				vy = 4.9 + sp * .11
				on_ground = false
				flaps = 2
				_from = position.y
				voice.emit("flap")
			elif L < .05:
				_rear = .001
				voice.emit("neigh")
		if on_ground and mid < position.y - 1.1:            # жардан түсіп кетті
			on_ground = false
			vy = 0.0
			flaps = 2
			_from = position.y
		if on_ground:
			position.y = lerpf(position.y, mid, 1.0 - exp(-dt * 16.0))
	else:
		_fly(dt, hop, hold, mid)
	if _rear > 0.0:
		_rear += dt
		if _rear > REAR:
			_rear = 0.0
	hoof.rear = smoothstep(0.0, .55, _rear) * (1.0 - smoothstep(REAR - .75, REAR - .05, _rear))
	hoof.dip = lerpf(hoof.dip, 0.0, 1.0 - exp(-dt * 6.0))
	hit = lerpf(hit, 0.0, 1.0 - exp(-dt * 5.0))
	var pitch := atan2(y0 - y1, 1.36 * size) * .88 if on_ground else clampf(vy * .045, -.30, .34)
	rotation.x = lerpf(rotation.x, clampf(pitch, -.55, .55), 1.0 - exp(-dt * (9.0 if on_ground else 4.0)))
	rotation.z = lerpf(rotation.z, clampf(atan(sp * rate / 9.8) * .62, -.38, .38), 1.0 - exp(-dt * 5.0))
	hoof.gaze.x = lerpf(hoof.gaze.x, clampf(turn_to * .22, -.5, .5) if L > .05 else sin(t * .31) * .30 + sin(t * .13) * .2, 1.0 - exp(-dt * 3.0))
	hoof.graze = 0.0
	hoof.air = move_toward(hoof.air, 0.0 if on_ground else 1.0, dt * (9.0 if on_ground else 6.0))
	hoof.open = move_toward(hoof.open, 0.0 if on_ground and _rear <= 0.0 else hoof.rear if on_ground else 1.0, dt * (3.0 if on_ground else 4.5))
	flap = lerpf(flap, .9 if _rear > 0.0 else .25, 1.0 - exp(-dt * 2.5))
	ph += dt * TAU * (1.1 + flap)
	if sp < .02 and on_ground:
		sp = maxf(sp, 0.0)
	hoof.go(dt, sp, rate)
	_wings(dt)
	rig.flush(1.0)

## Ауада: бос орын басулы тұрса қалықтайды, тағы басса екі рет қанат қағады
func _fly(dt: float, hop: bool, hold: bool, low: float) -> void:
	var up := hold and vy < 1.2
	vy -= (4.5 if up else 13.0) * dt
	if up:
		vy = maxf(vy, lerpf(vy, -2.4, 1.0 - exp(-dt * 6.0)))
	if hop and flaps > 0:
		flaps -= 1
		vy = maxf(vy, 0.0) + 4.4
		flap = 1.0
		ph = -PI * .5
		voice.emit("flap")
	position.y += vy * dt
	sp = move_toward(sp, maxf(sp - 1.0, 4.0), dt * .6)
	if position.y <= low:
		var k := clampf(-vy / 14.0, 0, 1)
		position.y = low
		on_ground = true
		vy = 0.0
		hoof.dip = .05 + .20 * k
		hit = k
		sp *= 1.0 - .35 * k
		thud.emit(position, .6 + .4 * k)
