class_name WHoof extends RefCounted
## Аттың жүрісі (Пырақ). Тұяқ жерге тиген соң сол орнында қалады, оны дене басып өтеді: сырғымайды.
## Сандары YouTube видеоларынан өлшенген (жоба папкасы, at-qimyly.md). Ешбір ойынның коды не анимациясы алынған жоқ.
##
## Айналым (ph) 0..1. Аяқтың реті: 0 сол артқы, 1 сол алдыңғы, 2 оң артқы, 3 оң алдыңғы.
##   T: бір адымның уақыты, duty: оның қанша бөлігінде тұяқ жерде тұрады, off: әр аяқ қашан басады
##   up: денесінің көтеріліп түсуі (биіктігі, неше рет, қай сәтте), pitch: тұмсығының көтерілуі, bend: белінің бүгілуі, nod: басын изеуі
##   hi: алдыңғы, артқы тұяқтың көтерілуі, low: денесі қанша төмендейді, neck: мойнын созуы
const GAIT := [
	{T = 1.10, duty = .62, off = [0.0, .25, .50, .75], up = [.016, 2, .10], pitch = [.010, 2, .30], bend = [.0, 1, 0.0], nod = [.055, 2, .30], hi = [.11, .09], low = .030, neck = .10},
	{T = .66, duty = .42, off = [0.0, .50, .50, 1.0], up = [.050, 2, .46], pitch = [.008, 2, .2], bend = [.0, 1, 0.0], nod = [.015, 2, .10], hi = [.24, .17], low = .045, neck = .0},
	{T = .52, duty = .33, off = [0.0, .31, .68, 1.0], up = [.060, 1, .64], pitch = [.075, 1, .86], bend = [.10, 1, .72], nod = [.10, 1, .36], hi = [.27, .20], low = .075, neck = .16},
	{T = .43, duty = .24, off = [0.0, .43, .88, 1.30], up = [.060, 1, .78], pitch = [.050, 1, .02], bend = [.20, 1, .78], nod = [.12, 1, .46], hi = [.29, .25], low = .125, neck = .46}]
const FROM := [0.0, 2.6, 5.9, 9.6]                  # осы жылдамдықтан асса, келесі жүріске көшеді, м/с

var b: WBeast
var rig: WRig
var ph := 0.0
var gait := 0.0                                     # 0 аяң, 1 желіс, 2 шоқырақ, 3 шабыс; арасындағысы ауысып жатқан сәт
var lead := 1                                       # 1 сол, -1 оң аяғын алға салып шабады (бұрылған жағы)
var v := 0.0
var turn := 0.0                                     # рад/с
var w := 0.0                                        # 0 тұр, 1 жүріп барады
var feet := []
var air := 0.0                                      # 1: жерден үзілді (секіру, ұшу)
var rear := 0.0                                     # 1: артқы аяғына тік тұр
var graze := 0.0                                    # 1: жайылып тұр
var dip := 0.0                                      # жерге түскендегі серпілуі, метр
var gaze := Vector2.ZERO                            # басын бұруы (жанына, жоғары)
var open := 0.0                                     # қанатының жайылуы
var beat := Callable()                              # тұяқ жерге тиді: (орны, күші)
var t := 0.0
var frame := 0                                     # соңғы рет қай кадрда қозғалды
var _body := Vector3.ZERO                           # y: биіктігі, x: еңісі, z: белінің бүгілуі
var _still := 0.0
var _ear := [0.0, 0.0]
var _ear_t := 0.0
var _rest := 0                                      # тұрғанда қай артқы аяғын демалдырады
var _toe := []                                      # тұяқтың ұшы (бастапқы қалпында)
var _fet := []
var _sag := 0.0                                     # аяғы жетпей қалса, денесі сонша төмендейді
var worst := ""
var slip := 0.0                                     # сынақ үшін: тұяқ орнынан қанша ауытқыды

const NAME := ["hoofL", "fhoofL", "hoofR", "fhoofR"]

func setup(beast: WBeast) -> void:
	b = beast
	rig = b.rig
	t = randf() * 20.0
	for i in 4:
		var a: Vector3 = rig.tip[NAME[i]]
		_toe.append(Vector3(a.x, 0, a.z))
		_fet.append(rig.rest[NAME[i]])
		feet.append({fly = false, k = 0.0, tired = false, load = 0.0, age = 0.0, u0 = 0.0, dur = .4, at = Vector3.ZERO, from = Vector3.ZERO, to = Vector3.ZERO, tilt = 0.0, hi = 0.0, set = false})

## Осы орынға лезде тұрады (көрініс ауысқанда)
func plant() -> void:
	for i in 4:
		var f: Dictionary = feet[i]
		f.at = _home(i, 0.0)
		f.fly = false
		f.set = true
		f.tilt = 0.0
	v = 0.0
	w = 0.0

func _floor(p: Vector3) -> Vector3:
	return Vector3(p.x, b.floor_y(p), p.z)

## Тұяқтың өз орны: дене осы уақыттан (ahead, секунд) кейін қайда болса, соның астында
func _home(i: int, ahead: float, push := 0.0) -> Vector3:
	var yaw := b.rotation.y + turn * ahead
	var mid := b.rotation.y + turn * ahead * .5
	var p := b.global_position + Vector3(-sin(mid), 0, -cos(mid)) * v * ahead
	var q: Vector3 = _toe[i] * b.size
	q.x *= lerpf(1.0, .62, clampf(v / 11.0, 0, 1))       # шапқанда іздері ортаға жиналады
	q.z -= push
	return _floor(p + Basis(Vector3.UP, yaw) * q)

func _mix(k: String, i := -1) -> float:
	var a := int(gait)
	var c := mini(a + 1, 3)
	var x: float = GAIT[a][k] if i < 0 else GAIT[a][k][i]
	var y: float = GAIT[c][k] if i < 0 else GAIT[c][k][i]
	return lerpf(x, y, gait - a)

func _wave(k: String) -> float:
	var a := int(gait)
	var c := mini(a + 1, 3)
	var x: Array = GAIT[a][k]
	var y: Array = GAIT[c][k]
	return lerpf(x[0] * cos(TAU * x[1] * (ph - x[2])), y[0] * cos(TAU * y[1] * (ph - y[2])), gait - a)

func off(i: int) -> float:
	return _mix("off", i if lead > 0 else (i + 2) % 4)

func stride() -> float:
	return _mix("T") * sqrt(b.size)

## Бір кадр. speed: алға қарай, м/с; rate: бұрылуы, рад/с
func go(dt: float, speed: float, rate := 0.0) -> void:
	t += dt
	frame = Engine.get_process_frames()
	v = speed
	turn = rate
	if not feet[0].set or air < .5 and (feet[0].at as Vector3).distance_to(b.global_position) > 4.0 * b.size:          # алыстан қайта көрінді
		plant()
		v = speed
	var s := v / sqrt(b.size)
	var aim := 0
	for i in 4:
		if s > FROM[i] - (.5 if gait > i - .5 else 0.0):
			aim = i
	if aim >= 2 and gait < 1.2 and absf(turn) > .15:       # шабар алдында бұрылған жағының аяғын таңдайды
		var was := lead
		lead = 1 if turn > 0.0 else -1
		if was != lead:
			ph = fposmod(ph + .5, 1.0)
	gait = move_toward(gait, float(aim), dt / .38)
	w = lerpf(w, smoothstep(.25, 1.3, absf(s)), 1.0 - exp(-dt * 7.0))
	_still = _still + dt if absf(v) < .2 else 0.0
	var T := stride()
	ph = fposmod(ph + dt / T * (1.0 if v >= 0.0 else -1.0), 1.0)
	if air > .5:
		for i in 4:
			var f: Dictionary = feet[i]
			f.fly = true
			f.at = _home(i, 0.0)                             # жерге түскенде осы жерден басады
			f.from = f.at
			f.to = f.at
			f.k = .6
			f.u0 = -1.0
			f.dur = .22
	else:
		_steps(dt, T)
	_pose(dt)

func _steps(dt: float, T: float) -> void:
	var moving := absf(v) > .45 * sqrt(b.size)
	var reach := 1.0 - .8 * minf(absf(sin(b.rotation.x)), .5)          # еңісте адымы қысқарады
	var busy := 0
	for f in feet:
		busy += int(f.fly)
	for i in 4:
		var f: Dictionary = feet[i]
		var front := i % 2 == 1
		var u := fposmod(ph - off(i), 1.0)
		if v < 0.0:
			u = fposmod(1.0 - u, 1.0)
		var d := minf(_mix("duty"), 1.16 * reach * b.size / maxf(absf(v) * T, .01))
		if rear > .3 and front:
			f.fly = true
			f.k = .5
			f.u0 = -1.0
			f.at = _home(i, 0.0)
			continue
		if f.fly:
			var was: float = f.k
			if moving and f.u0 >= 0.0:
				f.k = clampf((u - f.u0) / (1.0 - f.u0), was, 1.0) if u >= f.u0 else 1.0
			else:
				f.u0 = -1.0
				f.k = minf(was + dt / f.dur, 1.0)
			var left: float = (1.0 - f.k) * ((1.0 - f.u0) * T if f.u0 >= 0.0 else f.dur)
			f.to = _home(i, left, minf(absf(v) * T * d * .5, .58 * reach * b.size) * signf(v)) if moving else _home(i, 0.0)
			if f.k >= 1.0:
				f.fly = false
				f.at = f.to
				f.age = 0.0
				if beat.is_valid():
					beat.call(f.at, clampf(.25 + absf(v) / 12.0, 0, 1) if moving else .15)
			else:
				var e := smoothstep(0.0, 1.0, f.k)
				f.at = (f.from as Vector3).lerp(f.to, e)
				var h: float = lerpf(_mix("hi", 0 if front else 1), .07, 1.0 - w) * b.size
				f.at.y += sin(PI * pow(f.k, .80)) * h
		else:
			f.age = f.get("age", 0.0) + dt
			var far: float = (f.at - _home(i, 0.0)).length() / b.size
			if moving and (u >= d and u < .80 and f.age > .05 or far > .86 or f.tired and u > d * .6):
				_lift(f, u if u < .82 else -1.0, T * .5)
			elif not moving and busy == 0 and far > .10:
				_lift(f, -1.0, .34)
				busy += 1
		f.load = clampf(u / d, 0, 1) if moving and not f.fly else 0.0

func _lift(f: Dictionary, u: float, dur: float) -> void:
	f.fly = true
	f.k = 0.0
	f.u0 = u
	f.dur = dur
	f.from = f.at

static func _arc(a: Vector3, c: Vector3) -> Quaternion:
	return Quaternion(a.normalized(), c.normalized())

func _pose(dt: float) -> void:
	var k := 1.0 - exp(-dt * 12.0)
	var br := sin(t * 1.3)
	var run := clampf(gait - 1.0, 0, 2) * .5
	var up := _wave("up") * w - _mix("low") * w - .012 * (1.0 - w) + br * .003
	var pitch := _wave("pitch") * w
	var bend := _wave("bend") * w
	_body = _body.lerp(Vector3(pitch, up, bend), 1.0 - exp(-dt * 30.0))
	# артқы аяғына тік тұрғанда бүкіл денесі жамбасынан көтеріледі
	var hip := Vector3(0, 1.30, .74)
	var mid := Vector3(0, 1.45, .10)
	var tilt := _body.x + _body.z * .5 + b.lean_x
	var q := Quaternion(Vector3.RIGHT, tilt)
	var pos := mid - q * mid + Vector3(0, _body.y - dip - _sag, 0)
	if rear > 0.0:
		var r := smoothstep(0.0, 1.0, rear)
		var qr := Quaternion(Vector3.RIGHT, .92 * r)
		pos = hip + Vector3(0, -.16 * r, -.10 * r) - qr * hip + qr * pos
		q = qr * q
	rig.quaternion = q
	rig.position = pos * b.size
	rig.scale = Vector3.ONE * b.size
	var flex := _body.z
	rig.pose.hips = Quaternion.IDENTITY
	var qc := Quaternion(Vector3.UP, clampf(turn * .10, -.14, .14)) * Quaternion(Vector3.RIGHT, -flex - .06 * smoothstep(0, 1, rear))
	rig.pose.chest = qc
	var inv := rig.global_transform.affine_inverse()
	var flat := (rig.global_basis.orthonormalized().inverse() * Basis(Vector3.UP, b.global_rotation.y)).get_rotation_quaternion()
	slip = 0.0
	for i in 4:
		if i % 2 == 1:
			_fore(i, inv, flat, qc, dt)
		else:
			_hind(i, inv, flat, dt)
	_sag = clampf(maxf(_sag - dt * .10, _sag + (slip / b.size - .004) * minf(dt * 22.0, 1.0)), 0.0, .20)
	_head(dt, k, br, run)

## Тұяқтың жердегі не ауадағы бұрышы: теріс болса өкшесі көтерулі, ұшымен тіреліп тұр
func _tilt(i: int) -> float:
	var f: Dictionary = feet[i]
	var front := i % 2 == 1
	if air > .5:
		return (-1.3 if front else -.8) * air
	if f.fly:
		if f.u0 < -.5 and rear > .3 and front:
			return -1.5
		var a := lerpf(.55, 1.0, run_()) * (1.35 if front else 1.05) * lerpf(.35, 1.0, w)
		return -a * sin(PI * clampf(pow(f.k, .62), 0, 1)) * (1.0 - .2 * f.k) - .42 * w * (1.0 - smoothstep(0.0, .3, f.k)) + .16 * w * smoothstep(.72, .92, f.k) * (1.0 - smoothstep(.92, 1.0, f.k))
	return -.42 * w * smoothstep(.72, 1.0, f.load)

func run_() -> float:
	return clampf(gait, 0, 1)

func _note(i: int, x: float, f: Dictionary) -> void:
	f.tired = x > .035 and f.load > .6                # жетпей қалды: аяғын сәл ертерек көтереді
	if x > slip:
		slip = x
		worst = "%s %.2f м, басқаны %.2f, алды %.2f, денесі -%.2f" % [NAME[i], x, f.load, (b.global_basis.inverse() * (f.at - _home(i, 0.0))).z, _sag]

func _ease(f: Dictionary, to: float, dt: float) -> float:
	return move_toward(f.tilt, to, dt * 20.0)

func _fore(i: int, inv: Transform3D, flat: Quaternion, qc: Quaternion, dt: float) -> void:
	var k := "L" if i == 1 else "R"
	var f: Dictionary = feet[i]
	var c0: Vector3 = rig.rest.chest
	var s0: Vector3 = rig.rest["fup" + k]
	var e0: Vector3 = rig.rest["fleg" + k]
	var k0: Vector3 = rig.rest["claw" + k]
	var f0: Vector3 = _fet[i]
	var s := c0 + qc * (s0 - c0)
	var toe: Vector3 = inv * f.at if air < .5 else s + qc * Vector3(0, -1.30, -.30 + .22 * sin(t * 3.0 + i))
	if rear > .3:
		var r := smoothstep(.3, 1.0, rear)
		toe = toe.lerp(s + Vector3(0, -.78 + .16 * sin(t * 6.5 + i * 1.5), -.62 + .14 * cos(t * 6.5 + i * 1.5)), r)
	var tl := _ease(f, _tilt(i), dt)
	var la := (k0 - e0).length()
	var lb := (f0 - k0).length()
	var qh: Quaternion
	var fet: Vector3
	var qf: Quaternion
	var e: Vector3
	var rest_len := (f0 - s0).length()
	for n in 6:                                          # жетпей қалса, өкшесін көтеріп, ұшымен тіреледі
		qh = flat * Quaternion(Vector3.RIGHT, tl)
		fet = toe + qh * (f0 - _toe[i])
		var d := fet - s
		var psi := atan2(-d.z, -d.y) - atan2(-(f0.z - s0.z), -(f0.y - s0.y))
		var fold := clampf(1.0 - d.length() / rest_len, 0, 1)
		qf = Quaternion(Vector3.RIGHT, clampf(.74 * psi + .75 * fold, -.50, .62))
		e = s + qf * (e0 - s0)
		if f.fly or f.load < .45 or (fet - e).length() < (la + lb) * .99:
			break
		tl -= .11
	f.tilt = tl
	var more := (fet - e).length() - (la + lb) * .985          # жауырыны сырғып, аяғын ұзартады
	var slide := (fet - e).normalized() * clampf(more, 0.0, .10)
	f.slide = (f.get("slide", Vector3.ZERO) as Vector3).lerp(slide, 1.0 - exp(-dt * 40.0))
	e += f.slide
	rig.sk.set_bone_pose_position(rig.id["fleg" + k], e0 - s0 + qf.inverse() * f.slide)
	var j := Wyrm.ik(e, fet, la, lb, Vector3(0, .15, -1))
	var q1 := _arc(k0 - e0, j[0] - e)
	var q2 := _arc(f0 - k0, j[1] - j[0])
	if not f.fly and air < .5 and rear < .3:
		_note(i, (j[1] - fet).length() * b.size, f)
	rig.pose["fup" + k] = qc.inverse() * qf
	rig.pose["fleg" + k] = qf.inverse() * q1
	rig.pose["claw" + k] = q1.inverse() * q2
	rig.pose["fhoof" + k] = q2.inverse() * qh

func _hind(i: int, inv: Transform3D, flat: Quaternion, dt: float) -> void:
	var k := "L" if i == 0 else "R"
	var f: Dictionary = feet[i]
	var h0: Vector3 = rig.rest["thigh" + k]
	var s0: Vector3 = rig.rest["shin" + k]
	var c0: Vector3 = rig.rest["paw" + k]
	var f0: Vector3 = _fet[i]
	var toe: Vector3 = inv * f.at if air < .5 else h0 + Vector3(0, -1.30, .34 + .20 * sin(t * 3.0 + i * 1.4))
	var tl := _ease(f, _tilt(i), dt)
	var A := s0 - h0
	var B := c0 - s0
	var C := f0 - c0
	var most := _chain(A, B, C, -.30).length()
	var qh: Quaternion
	var fet: Vector3
	for n in 6:
		qh = flat * Quaternion(Vector3.RIGHT, tl)
		fet = toe + qh * (f0 - _toe[i])
		if f.fly or f.load < .45 or (fet - h0).length() < most:
			break
		tl -= .11
	f.tilt = tl
	var d := fet - h0
	var roll := atan2(d.x - (f0.x - h0.x), -d.y)
	var qr := Quaternion(Vector3.BACK, roll)
	var p := qr.inverse() * d
	var want := minf(Vector2(p.y, p.z).length(), most)
	var lo := -.30
	var hi := 1.75
	for n in 14:                                         # тізесі мен тілерсегі бірге бүгіледі, нағыз аттағыдай
		var m := (lo + hi) * .5
		if Vector2(_chain(A, B, C, m).y, _chain(A, B, C, m).z).length() > want:
			lo = m
		else:
			hi = m
	var x := (lo + hi) * .5
	var end := _chain(A, B, C, x)
	var a := atan2(-p.z, -p.y) - atan2(-end.z, -end.y)
	var q1 := qr * Quaternion(Vector3.RIGHT, a)
	var q2 := q1 * Quaternion(Vector3.RIGHT, -x)
	var q3 := q2 * Quaternion(Vector3.RIGHT, x * 1.06)
	if not f.fly and air < .5:
		_note(i, (h0 + q1 * A + q2 * B + q3 * C - fet).length() * b.size, f)
	rig.pose["thigh" + k] = q1
	rig.pose["shin" + k] = q1.inverse() * q2
	rig.pose["paw" + k] = q2.inverse() * q3
	rig.pose["hoof" + k] = q3.inverse() * qh

static func _chain(A: Vector3, B: Vector3, C: Vector3, x: float) -> Vector3:
	return A + Quaternion(Vector3.RIGHT, -x) * B + Quaternion(Vector3.RIGHT, x * .06) * C

func _head(dt: float, k: float, br: float, run: float) -> void:
	var eat := smoothstep(0.0, 1.0, graze) * (1.0 - w)
	var nod := _wave("nod") * w
	var reach := _mix("neck") * w
	var side := clampf(turn * .16, -.34, .34) + gaze.x * (1.0 - eat)
	var x0 := .10 * (1.0 - run) - .62 * reach - nod + br * .010 - .98 * eat + .16 * smoothstep(0, 1, rear) + gaze.y * .4
	var x1 := -.20 * reach - nod * .3 - .44 * eat + .10 * smoothstep(0, 1, rear)
	var x2 := -.34 * (1.0 - run) + .62 * reach + nod * .55 + .10 * eat + sin(t * 3.1) * .05 * eat - .34 * smoothstep(0, 1, rear) + gaze.y * .6
	var body := rig.quaternion.get_euler().x * (1.0 - smoothstep(0, 1, rear))
	rig.pose.neck = Quaternion(Vector3.UP, side * .45) * Quaternion(Vector3.RIGHT, x0 - body * .55)          # денесі тербелсе де, басы тыныш
	rig.pose.nape = Quaternion(Vector3.UP, side * .30) * Quaternion(Vector3.RIGHT, x1)
	rig.pose.head = Quaternion(Vector3.UP, side * .35) * Quaternion(Vector3.RIGHT, x2 - body * .3) * Quaternion(Vector3.BACK, sin(t * .7) * .03 * (1.0 - w))
	_ear_t -= dt
	if _ear_t < 0.0:
		_ear_t = randf_range(.5, 3.0)
		_ear[randi() % 2] = randf_range(-.9, .7)
	for i in 2:
		var n: String = ["earL", "earR"][i]
		var e := 1.0 if i == 0 else -1.0
		rig.pose[n] = Quaternion(Vector3.UP, e * _ear[i] * (1.0 - run)) * Quaternion(Vector3.RIGHT, lerpf(-.05, .75, run))
		rig.sk.set_bone_pose_rotation(rig.id[n], rig.sk.get_bone_pose_rotation(rig.id[n]).slerp(rig.pose[n], k))
		rig.pose[n] = rig.sk.get_bone_pose_rotation(rig.id[n])
	var sw := sin(t * 1.1) * .20 * (1.0 - w) + sin(TAU * ph) * .07 * w - clampf(turn * .15, -.3, .3)
	var fl := -.10 * w - .52 * run - _wave("up") * 2.2 * w - .95 * smoothstep(0, 1, rear)
	rig.pose.tail0 = Quaternion(Vector3.UP, sw) * Quaternion(Vector3.RIGHT, fl)
	rig.pose.tail1 = Quaternion(Vector3.UP, sw * 1.3) * Quaternion(Vector3.RIGHT, fl * .55 + sin(t * 1.1 - .8) * .05)
