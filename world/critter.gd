class_name WCritter extends WBeast
## Жерде жүретін аң не құбыжық. Денелерін tools/world/zoo.py жасайды.
## walk, run: жылдамдығы (м/с); shy: осынша метрден қашады; look: осынша метрден бұрылып қарайды;
## bold: осынша метрге дейін қуып келіп, қорқытып тоқтайды; leg: аяғының ұзындығы; body: дененің тең жартысы
const KIND := {
	sheep = {walk = .7, run = 5.0, shy = 6.0, look = 0.0, bold = 0.0, leg = .62, body = .45, far = 320.0},
	deer = {walk = 1.1, run = 13.0, shy = 34.0, look = 60.0, bold = 0.0, leg = 1.0, body = .6, far = 420.0},
	stag = {walk = 1.1, run = 13.0, shy = 26.0, look = 60.0, bold = 0.0, leg = 1.0, body = .6, far = 420.0},
	fox = {walk = 1.3, run = 9.0, shy = 18.0, look = 34.0, bold = 0.0, leg = .38, body = .3, far = 260.0},
	wolf = {walk = 1.6, run = 9.5, shy = 0.0, look = 48.0, bold = 13.0, leg = .78, body = .5, far = 380.0},
	owlbear = {walk = 1.3, run = 7.5, shy = 0.0, look = 32.0, bold = 7.5, leg = 1.3, body = .9, far = 520.0},
	basilisk = {walk = .9, run = 3.6, shy = 0.0, look = 26.0, bold = 8.0, leg = .7, body = 1.6, far = 420.0},
	hydra = {walk = .6, run = 2.4, shy = 0.0, look = 70.0, bold = 15.0, leg = 1.75, body = 1.8, far = 800.0},
	manticore = {walk = 1.4, run = 9.0, shy = 0.0, look = 40.0, bold = 9.0, leg = 1.1, body = .8, far = 520.0},
}
var k: Dictionary
var herd := Vector3.ZERO                 # үйірдің ортасы
var foe := Vector3(1e6, 0, 0)            # ойыншы не оның айдаһары
var high := false                        # төнген айдаһар ма
var sp := 0.0
var fear := 0.0
var gaze := 0.0                          # 0 жайбарақат, 1 ойыншыға қарап тұр
var rear := 0.0
var turn_ := 0.0
var calm := 0.0
var ang := 0.0                           # ойыншы қай жақта (өз бағытына қарағанда)
var ftilt := 0.0
var awe := Vector3(1e6, 0, 0)            # қасиетті айдаһар: соған қарап иіледі
var bend := 0.0

func setup(ground_: WGround, name_: String, _look := "", s := 1.0) -> void:
	g = ground_
	kind = name_
	k = KIND[name_]
	size = s
	ground = true
	add_child(rig)
	rig.build("zoo", name_, WLook.critter(name_))
	rig.mesh.visibility_range_end = float(k.far) * 1.15
	if rig.id.has("faL"):
		var w := {}
		for q in ["L", "R"]:
			var e := 1.0 if q == "L" else -1.0
			w["arm" + q] = [Vector3(e * .22, .30, .92), Vector3(e, .3, 0)]
			w["fore" + q] = [Vector3(e * .10, .30, -.95), Vector3(e, .2, 0)]
			w["fa" + q] = [Vector3(e * .10, -.02, 1.0), Vector3(e, 0, 0)]
			w["fb" + q] = [Vector3(e * .06, -.16, .98), Vector3(e, 0, 0)]
			w["fc" + q] = [Vector3(e * .03, -.32, .94), Vector3(e, 0, 0)]
		fold = rig.aim(w)
	rig.scale = Vector3.ONE * s
	t = randf() * 60.0
	pause = randf_range(.5, 9.0)

func see(p: Vector3, dragon: bool) -> void:
	foe = p
	high = dragon

func tick(dt: float, detail: bool) -> void:
	t += dt
	var to := foe - position
	to.y = 0
	var l := to.length()
	var want := 0.0
	var dir := Vector3.ZERO
	calm -= dt
	# айдаһардан бәрі қорқады, гидрадан басқасы
	var shy := float(k.shy) if not high else (90.0 if k.shy > 0.0 else 45.0 if kind != "hydra" else 0.0)
	if shy > 0.0 and l < shy * (1.5 if fear > 0.0 else 1.0):
		if fear <= 0.0:
			fear = randf_range(2.5, 4.5)
	fear = maxf(0.0, fear - dt)
	var bold := float(k.bold) if not high or kind == "hydra" else 0.0
	var seen := l < float(k.look) and fear <= 0.0
	gaze = move_toward(gaze, 1.0 if seen else 0.0, dt * 1.6)
	if fear > 0.0:
		dir = -to.normalized() if l > .01 else Vector3.FORWARD
		dir = (dir + (herd - position).limit_length(1.0) * Vector3(.25, 0, .25)).normalized()
		want = float(k.run) * (1.0 if kind != "sheep" else .9 + .2 * sin(home.x))
		goal = Vector3.ZERO
		pause = randf_range(3.0, 8.0)
	elif seen and bold > 0.0:
		dir = to.normalized()
		var gap := bold * (1.0 + .25 * sin(home.x * 3.0)) + float(k.body) * size
		if position.distance_to(home) > rad * 1.7 + 30.0:
			calm = 9.0                                  # өз жерінен алысқа қумайды
		if calm > 0.0:
			dir = (home - position).normalized()
			want = float(k.walk) * 1.4
		elif l > gap + 3.0:
			want = lerpf(float(k.walk), float(k.run), smoothstep(gap + 3.0, gap + 9.0, l)) if l < float(k.look) * .7 else 0.0
		elif l < gap * .62:
			want = -float(k.walk) * 1.2                  # тым жақындасаң, шегінеді
		elif kind == "wolf":                             # қасқырлар айнала торуылдайды
			dir = to.normalized().cross(Vector3.UP) * (1.0 if fmod(absf(home.x), 2.0) > 1.0 else -1.0)
			want = float(k.walk)
	elif seen:
		pass                                             # басын көтеріп, қарап тұр
	else:
		pause -= dt
		var d := goal - position
		d.y = 0
		if goal == Vector3.ZERO or d.length() < 1.5 * size + 1.0:
			if pause < 0.0:
				pause = randf_range(4.0, 15.0)
				goal = _pick()
			elif goal != Vector3.ZERO:
				goal = Vector3.ZERO
				pause = randf_range(4.0, 15.0)
		else:
			dir = d.normalized()
			want = float(k.walk) * sqrt(size) * (2.4 if d.length() > 40.0 else 1.0)
	var bow := awe.x < 9e5 and kind != "hydra"
	bend = move_toward(bend, 1.0 if bow and absf(sp) < .6 else 0.0, dt * .8)
	if bow:
		want = 0.0
		fear = 0.0
		gaze = 0.0
		dir = Vector3(awe.x - position.x, 0, awe.z - position.z).normalized()
	sp = move_toward(sp, want, dt * (float(k.run) * (1.6 if fear > 0.0 else .8)))
	var yaw0 := rotation.y
	if dir != Vector3.ZERO:
		var face := to.normalized() if want < 0.0 else dir
		rotation.y = lerp_angle(rotation.y, atan2(-face.x, -face.z), 1.0 - exp(-dt * (4.0 if fear > 0.0 else 2.2)))
	elif seen and bold > 0.0:
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-dt * 1.8))
	turn_ = lerpf(turn_, clampf(wrapf(rotation.y - yaw0, -PI, PI) / maxf(dt, .001), -1.5, 1.5), 1.0 - exp(-dt * 5.0))
	var f := Vector3(-sin(rotation.y), 0, -cos(rotation.y))
	var nx := position + f * sp * dt
	var ok := _dry(nx)
	if ok or not _dry(position):
		position = nx if ok else position + (home - position).normalized() * dt * 2.0
	else:                                                    # суға не жарға түспейді
		sp = 0.0
		goal = Vector3.ZERO
		if fear > 0.0:
			rotation.y += dt * 3.0
	var h := g.height(position.x, position.z)
	var b := float(k.body) * size
	var tilt := atan2(g.height(position.x + f.x * b, position.z + f.z * b) - g.height(position.x - f.x * b, position.z - f.z * b), 2.0 * b)
	ftilt = lerpf(ftilt, clampf(tilt, -.6, .6), 1.0 - exp(-dt * 8.0))
	rotation.x = ftilt
	position.y = h
	ang = wrapf(atan2(-to.x, -to.z) - rotation.y, -PI, PI) if l < 200.0 else 0.0
	step += sp * dt / (float(k.leg) * size) * lerpf(2.3, 1.15, _fast())
	var close := bold > 0.0 and seen and l < bold * 1.7 + b and calm <= 0.0
	rear = move_toward(rear, 1.0 if close and absf(sp) < 1.0 and kind in ["owlbear", "manticore"] and sin(t * .8) > -.2 else 0.0, dt * 1.5)
	if detail:
		_pose_all(close and not bow)
		if bend > 0.0 and rig.id.has("fleg" + "L") and kind != "hydra":
			_kneel(smoothstep(0.0, 1.0, bend))
		rig.flush(1.0 - exp(-dt * 12.0))

func _dry(p: Vector3) -> bool:
	var h := g.height(p.x, p.z)
	return h > (.7 if kind != "hydra" else -1.2) and g.normal(p.x, p.z, 3.0).y > .74 and (water_of.is_null() or h > float(water_of.call(p)) - (.0 if kind != "hydra" else 1.2))
var water_of := Callable()               # көлдің деңгейі

func _pick() -> Vector3:
	for i in 6:
		var a := randf() * TAU
		var q := home + Vector3(cos(a), 0, sin(a)) * rad * sqrt(randf())
		if _dry(q) and g.normal(q.x, q.z, 6.0).y > .84:
			return Vector3(q.x, 0, q.z)
	return Vector3.ZERO

## Алдыңғы тізесін бүгіп, басын жерге салады
func _kneel(q: float) -> void:
	var h := float(k.leg) * size
	rig.position.y -= .16 * h * q
	rig.turn("hips", -.36 * q)
	for s in ["L", "R"]:
		rig.turn("thigh" + s, .36 * q)
		rig.turn("shin" + s, -.30 * q)
		rig.turn("paw" + s, .30 * q)
		rig.turn("fleg" + s, 1.05 * q)
		rig.turn("claw" + s, -2.05 * q)
	rig.turn("neck", -.75 * q)
	rig.turn("head", .45 * q)

func _fast() -> float:
	return smoothstep(float(k.walk) * 1.6, float(k.run) * .8, absf(sp))

func _pose_all(close: bool) -> void:
	for b in fold:
		rig.pose[b] = fold[b]
	var m := clampf(absf(sp) / (float(k.walk) * .8), 0, 1)
	var r := _fast()
	var br := sin(t * 1.7 + home.x)
	var see_ := clampf(ang, -1.1, 1.1) * gaze
	rig.position.y = br * .006 * size
	match kind:
		"basilisk":
			_basilisk(m, see_, close)
			return
		"hydra":
			_hydra(m, r, close)
			return
	# жүргенде аяқ кезектеседі, шапқанда алдыңғы екеуі мен артқы екеуі бірге қозғалады
	rig.position.y += r * absf(sin(step)) * .10 * float(k.leg) * size
	var pitch := r * sin(step + .6) * .10 + rear * .42
	rig.turn("hips", pitch)
	rig.position.y += rear * .10 * size
	for q in ["L", "R"]:
		var e := 0.0 if q == "L" else PI
		var back := step + lerpf(e, e * .12, r)
		var fore := step + lerpf(e + PI * .5, e * .14 + PI * .85, r)
		var amp := lerpf(.34, .72, r) * m
		rig.turn("thigh" + q, sin(back) * amp - rear * .40)
		rig.turn("shin" + q, -maxf(0.0, cos(back)) * lerpf(.45, .9, r) * m)
		rig.turn("paw" + q, maxf(0.0, cos(back)) * lerpf(.45, .8, r) * m)
		rig.turn("fleg" + q, sin(fore) * amp + rear * (.55 + .35 * sin(t * 5.0 + e)))
		rig.turn("claw" + q, -maxf(0.0, cos(fore)) * lerpf(.65, 1.2, r) * m - rear * .7)
	var graze := kind in ["sheep", "deer", "stag"]
	var eat := smoothstep(-.35, .05, sin(t * .23 + home.z)) * (1.0 - m) * (1.0 - gaze) if graze else 0.0
	var low := {"sheep": -1.0, "deer": -1.55, "stag": -1.6}.get(kind, 0.0) as float
	var up_ := .16 * gaze if graze or kind == "fox" else -.20 * gaze if kind == "wolf" else 0.0
	rig.turn("neck", lerpf(.02 + up_ + sin(step * 2.0) * .04 * m, low, eat) - r * .18 - pitch * .6, see_ * .5 * (1.0 - eat) + turn_ * .10)
	var idle := sin(t * .31) * .30 * (1.0 - gaze) * (1.0 - eat)
	var hy := see_ * .5 + idle
	if kind == "owlbear":                        # басын үкідей бұрады
		hy = clampf(ang, -2.3, 2.3) * gaze * .8 + smoothstep(.4, .7, sin(t * .37)) * 1.5 * (1.0 - gaze) * (1.0 - m) * signf(sin(t * .185))
	rig.turn("head", lerpf(-.04 - up_ * .6, low * .10 + sin(t * 4.0) * .06, eat) - rear * .25, hy, (sin(t * .9) * .28 * gaze if kind == "owlbear" else 0.0))
	match kind:
		"sheep", "deer", "stag":
			rig.turn("tail0", (.9 if kind != "sheep" else .1) * minf(fear, 1.0), sin(t * 7.0) * .3 * smoothstep(.75, .95, sin(t * .9)))
			rig.turn("tail1", 0)
		"manticore":
			var o := maxf(rear, gaze * .35)
			rig.turn("tail0", .15 * br + .10, sin(t * .9) * .16)
			rig.turn("tail1", .10 * o, sin(t * .9 - .5) * .16)
			rig.turn("tail2", -.12 * o + sin(t * 1.3) * .06, sin(t * .9 - 1.0) * .14)
			rig.turn("tail3", -.35 * o, 0)
			rig.turn("jaw", -.35 * rear)
			if o > .02:                          # қанатын жайып қорқытады
				for q in ["L", "R"]:
					var e := 1.0 if q == "L" else -1.0
					for n in ["arm", "fore", "fa", "fb", "fc"]:
						var a: Quaternion = fold[n + q]
						var op := Quaternion.from_euler(Vector3(0, 0, e * (.25 + .10 * sin(t * 4.0)) if n == "arm" else 0.0))
						rig.pose[n + q] = a.slerp(op, smoothstep(0.0, 1.0, rear))
		"wolf":
			rig.turn("tail0", .25 * r - .12 * gaze, sin(t * 1.1) * .12)
			rig.turn("tail1", .25 * r, sin(t * 1.1 - .6) * .14)
		"fox":
			rig.turn("tail0", .55 * r + .05, sin(t * 1.4) * .15)
			rig.turn("tail1", .25 * r, sin(t * 1.4 - .6) * .2)
		_:
			rig.turn("tail0", 0, sin(t * 2.0) * .1)

func _basilisk(m: float, see_: float, close: bool) -> void:
	for i in 4:
		for q in ["L", "R"]:
			var e := 1.0 if q == "L" else -1.0
			var ph_ := step * 1.4 + i * PI * .5 + (0.0 if q == "L" else PI)
			rig.turn("u%d%s" % [i, q], 0, sin(ph_) * .42 * m * e * -e, e * maxf(0.0, cos(ph_)) * .32 * m)
			rig.turn("l%d%s" % [i, q], 0, 0, -e * maxf(0.0, cos(ph_)) * .25 * m)
	var s := sin(step * 1.4)
	rig.turn("hips", 0, s * .07 * m)
	rig.turn("chest", 0, -s * .12 * m + see_ * .12)
	rig.turn("neck", .16 * gaze + sin(t * .9) * .03, see_ * .45 + s * .06 * m + sin(t * .33) * .2 * (1.0 - gaze))
	rig.turn("head", -.05 * gaze, see_ * .5 + sin(t * .33 - .4) * .2 * (1.0 - gaze))
	rig.turn("jaw", (-.45 - .1 * sin(t * 6.0)) if close else -.03)
	for i in 3:
		rig.turn("tail%d" % i, 0, sin(t * .8 - i * .8) * .14 + sin(step * 1.4 - i) * .16 * m)

func _hydra(m: float, _r: float, close: bool) -> void:
	for q in ["L", "R"]:
		var a := step + (0.0 if q == "L" else PI)
		rig.turn("thigh" + q, sin(a) * .30 * m)
		rig.turn("shin" + q, -maxf(0.0, cos(a)) * .40 * m)
		rig.turn("paw" + q, maxf(0.0, cos(a)) * .30 * m)
		rig.turn("fleg" + q, sin(a + PI * .5) * .30 * m)
		rig.turn("claw" + q, -maxf(0.0, cos(a + PI * .5)) * .45 * m)
	for i in 5:                                  # әр бас өз бетінше қозғалады
		var w := t * (.55 + .07 * i) + i * 1.9
		var out := (i - 2) * .5236
		var y := clampf(ang + out, -1.0, 1.0) * gaze
		var hit := pow(maxf(0.0, sin(t * 1.3 + i * 2.1)), 10.0) if close else 0.0
		rig.turn("n%da" % i, sin(w) * .10 - hit * .5, sin(w * .8) * .12 + y * .25, sin(w * .7 + 1.0) * .08)
		rig.turn("n%db" % i, sin(w - .7) * .13 - hit * .5, sin(w * .8 - .6) * .14 + y * .25)
		rig.turn("n%dc" % i, sin(w - 1.4) * .15 + hit * .2, sin(w * .8 - 1.2) * .15 + y * .25)
		rig.turn("h%d" % i, -sin(w - 1.4) * .15 + hit * .5, y * .25 + sin(w * .5) * .15)
		rig.turn("j%d" % i, -.08 - maxf(0.0, sin(w * 1.1)) * .22 * gaze - hit * .5)
	for i in 4:
		rig.turn("tail%d" % i, 0, sin(t * .6 - i * .7) * .16)
