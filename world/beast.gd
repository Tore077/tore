class_name WBeast extends Node3D
## Бір жаратылыс: грифон, пырақ, алып құс, виверн не жабайы айдаһар. Өз аумағында айналып ұшады не жерде жайылады.
var g: WGround
var rig := WRig.new()
var kind := "griffin"
var home := Vector3.ZERO
var rad := 160.0
var up := 90.0
var v := 24.0
var t := 0.0
var ph := 0.0
var flap := 1.0
var ground := false
var size := 1.0
var bank := 0.0
var fold := {}
var last := Vector3.ZERO
var wyrm := false
var step := 0.0
var ang_ := -1.0
var goal := Vector3.ZERO
var pause := 0.0
var sleep := false
var lie := -1.0                      # 1: жатыр, бірақ басы көтерілген (doze-дан бөлек)
var foot := 2.82                    # денесінің ортасынан жерге дейін
var neck_up := -1.0                     # жатқанда да мойнын көтеріп отыру (0..1), теріс болса тұрысына ереді
var perch := false                   # иықта не қолда отыр: қанатын жияды, қолына тіремейді
var doze := -1.0                    # 0 ояу, 1 ұйқыда (сюжет өзі береді)

func setup(ground_: WGround, k: String, look := "", s := 1.0) -> void:
	g = ground_
	kind = k
	size = s
	add_child(rig)
	wyrm = k in ["wyrm", "drake", "bala"]
	if k == "bala":                      # балапан: look түсі ғана (hero: біздікі, ulan: Ұланның бала кезі)
		rig.build("drake", "bala_0", WLook.bala(look), "bala_1", 25.0)
		foot = WMesh.info("drake").bala_0.foot
		belly = WMesh.info("drake").bala_0.belly
		fold = WDragon.folded(rig)
		_plan(look, true)
	elif k == "drake":                     # бес түрдің әрқайсысының өз денесі
		rig.build("drake", look + "_0", WLook.drake(look), look + "_1", clampf(60.0 * s, 60.0, 220.0))          # толық денесі 200 мыңнан аса үшбұрыш: тек жақыннан
		foot = WMesh.info("drake")[look + "_0"].foot
		belly = WMesh.info("drake")[look + "_0"].belly
		fold = WDragon.folded(rig)
		_plan(look)
	elif wyrm:
		rig.build("wyrm", "wyrm_0", WLook.wyrm(look), "wyrm_1")
		fold = WDragon.folded(rig)
		_plan("")
	else:
		rig.build("beings", k, WLook.beast(k))
		var w := {}
		for q in ["L", "R"]:
			var e := 1.0 if q == "L" else -1.0
			w["arm" + q] = [Vector3(e * .14, -.80, .30), Vector3(e, .1, 0)]          # қауырсындар әрқашан артқа қарап қалады
			w["fore" + q] = [Vector3(e * .06, .96, .12), Vector3(-e, 0, 0)]
			w["hand" + q] = [Vector3(e * -.03, -.93, .34), Vector3(e, 0, 0)]
		fold = rig.aim(w)
	rig.scale = Vector3.ONE * s
	t = randf() * 60.0
	ang_ = t * v / rad

#  ---------------------------------------------------------------- айдаһардың тұрысы
#  Кеудесі көтеріңкі, салмағы қанатының буынына түседі, мойны жоғары шығып, басы тура қарайды.
#            денесі, кеудесі, мойнының бес буыны, басы: көкжиектен градус; қолы (бүйіріне, алдына, метр)
const STAND := {
	"": [15, 21, [46, 60, 62, 46, 24], -4, Vector2(2.0, 2.5)],
	"fire": [17, 23, [50, 66, 68, 50, 24], -6, Vector2(2.5, 2.9)],
	"ice": [14, 21, [52, 70, 74, 58, 26], -8, Vector2(2.0, 2.8)],
	"ulan": [17, 24, [52, 68, 70, 50, 20], -6, Vector2(2.0, 2.6)],
	"wood": [18, 26, [58, 74, 78, 62, 30], -8, Vector2(1.6, 2.2)],
	"steppe": [14, 22, [50, 66, 68, 52, 26], -8, Vector2(2.3, 2.6)],
	"stone": [6, 11, [34, 44, 42, 28, 12], -6, Vector2.ZERO],
	"bala": [16, 23, [48, 64, 66, 44, 18], 0, Vector2(1.7, 2.1)]}
const CUTE := 1.5                   # балапанның басы қанша есе үлкен
const NECKS := ["neck0", "neck1", "neck2", "neck3", "neck4", "head"]
var up_ := {}                        # тұрғандағы қалпы: сүйек -> жатық қалпынан қанша көтерілген (радиан)
var _par := {}                       # сол сүйектің алдындағы сүйек қанша көтерілген
var base := {}                       # осы сәттегі қалпы: басын бұратын код соның үстіне қосады (nod)
var hand := Vector2.ZERO
var lean_ := 0.0
var belly := 1.24                    # ортасынан бауырына дейін: жатқанда жерге осы тиеді
var _tor := Transform3D()            # тұрған кездегі кеудесі (rig ішінде)

func _plan(look: String, baby := false) -> void:
	var p: Array = STAND["bala" if baby else look]
	hand = p[4]
	var lean := deg_to_rad(p[0])
	lean_ = lean
	var ch := deg_to_rad(p[1])
	up_ = {"root": lean, "chest": ch}
	for i in 6:
		var n: String = NECKS[i]
		var d: Vector3 = rig.tip[n] - rig.rest[n]
		up_[n] = deg_to_rad(p[2][i] if i < 5 else p[3]) - atan2(d.y, -d.z)
	_tor = Transform3D(Basis(Vector3.RIGHT, lean), rig.rest.root)
	_tor = _tor * Transform3D(Basis(), rig.rest.chest - rig.rest.root) * Transform3D(Basis(Vector3.RIGHT, ch - lean), Vector3.ZERO)

## Қанатының буынын жерге қояды: at білезіктің орны (rig ішінде). Саусақтары артқа, сәл жоғары жатады.
func _lean_on(k: String, at: Vector3, w: float) -> void:
	var e := 1.0 if k == "L" else -1.0
	var sh: Vector3 = _tor * (rig.rest["arm" + k] - rig.rest.chest)
	var la: float = (rig.rest["fore" + k] - rig.rest["arm" + k]).length()
	var wr: Vector3 = rig.rest["fa" + k]
	var lb: float = (wr - rig.rest["fore" + k]).length()
	var q := Wyrm.ik(sh, at, la, lb, Vector3(e * .80, .70, .62))
	var out := Vector3(e, .3, -.2)
	var g0 := {"chest": _tor.basis.get_rotation_quaternion()}
	var want := {"arm": [q[0] - sh, out], "fore": [q[1] - q[0], out], "thumb": [Vector3(e * .25, -.10, -1), out]}
	for i in 4:
		var n: String = ["fa", "fb", "fc", "fd"][i]
		want[n] = [Vector3(e * (.36 - i * .07), .66 - i * .17, .84), out]
		want[n + "2"] = [Vector3(e * (.18 - i * .07), .44 - i * .15, .96), out]
	for b in ["arm", "fore", "thumb", "fa", "fa2", "fb", "fb2", "fc", "fc2", "fd", "fd2"]:
		var n: String = b + k
		var par: Quaternion = g0[rig.mom[n]]
		var turn := (WRig._frame(want[b][0], want[b][1]) * WRig._frame(rig.tip[n] - rig.rest[n], Vector3.UP).inverse()).get_rotation_quaternion()
		g0[n] = turn
		rig.pose[n] = (fold[n] as Quaternion).slerp((par.inverse() * turn).normalized(), w)

## Мойны мен басын қазіргі қалпының үстіне бұрады. y: жанына бұрылу, мойны тік тұрса да тік осьпен бұрылады
func nod(b: String, x := 0.0, y := 0.0, z := 0.0) -> void:
	rig.pose[b] = bent(b, x, y, z)

func bent(b: String, x := 0.0, y := 0.0, z := 0.0) -> Quaternion:
	var p := Quaternion(Vector3.RIGHT, float(_par.get(b, 0.0)))
	return p.inverse() * Quaternion(Vector3.UP, y) * p * (base.get(b, Quaternion.IDENTITY) as Quaternion) * Quaternion.from_euler(Vector3(x, 0, z))

func tick(dt: float, detail: bool) -> void:
	t += dt
	if ground:
		_walk(dt)
	else:
		_soar(dt)
	if detail:
		if ground:
			_pose_ground()
		else:
			_pose_air()
		rig.flush(1.0 - exp(-dt * 10.0))

func _soar(dt: float) -> void:
	ang_ += dt * v / rad
	var a := ang_
	var r := rad * (1.0 + .28 * sin(a * .5 + 1.0) + .12 * sin(a * 1.7))
	var p := home + Vector3(cos(a) * r, 0, sin(a) * r)
	var low := maxf(g.height(p.x, p.z), 0.0)
	var y := maxf(home.y + up + sin(a * .8) * up * .3, low + 22.0 * size)
	p.y = lerpf(position.y, y, 1.0 - exp(-dt * .8)) if last != Vector3.ZERO else y
	var d := p - (last if last != Vector3.ZERO else p - Vector3(-sin(a), 0, cos(a)))
	last = p
	position = p
	if d.length() > .001:
		var yw := atan2(-d.x, -d.z)
		bank = lerpf(bank, clampf(wrapf(yw - rotation.y, -PI, PI) / maxf(dt, .001) * 1.6, -.7, .7), 1.0 - exp(-dt * 2.0))
		rotation = Vector3(clampf(asin(clampf(d.normalized().y, -1, 1)), -.5, .5), yw, bank)
	flap = lerpf(flap, smoothstep(.1, .5, sin(t * .43 + home.x)), 1.0 - exp(-dt * 1.5))
	ph += dt * TAU * (1.35 if not wyrm else .62) / sqrt(size) * lerpf(.6, 1.0, flap)

## Пырақ пен грифон қанатын жиғанда жайылған қауырсыны жасырылып, бүйірін жапқан қауырсыны көрінеді. Қолы да денеге кіреді.
func _shut() -> void:
	if not rig.mats.has("folded"):
		return
	var on := rig.sk.get_bone_pose_rotation(rig.id.armL).angle_to(fold.armL) < .45
	rig.mesh.set_instance_shader_parameter("closed", float(on))
	for k in ["L", "R"]:
		rig.sk.set_bone_pose_scale(rig.id["arm" + k], Vector3.ONE * (.22 if on else 1.0))

func _pose_air() -> void:
	_shut()
	var a := maxf(flap, .06)
	var s := sin(ph)
	var c := cos(ph)
	rig.position.y = -a * .12 * sin(ph - .3) * (4.0 if wyrm else 1.0)
	if wyrm:                                     # ұшқанда денесі түзеледі
		rig.turn("root")
		rig.turn("chest")
	for k in ["L", "R"]:
		var e := 1.0 if k == "L" else -1.0
		rig.turn("arm" + k, a * .16 * c, e * a * .14 * c, e * (a * .58 * s + .10))
		rig.turn("fore" + k, 0, e * -a * .22 * maxf(0.0, c), e * (a * .40 * sin(ph - .7) - .04))
		if wyrm:
			for i in 4:
				var n: String = ["fa", "fb", "fc", "fd"][i]
				rig.turn(n + k, 0, e * a * .10 * c * i, e * a * .28 * sin(ph - 1.2 - i * .1))
				rig.turn(n + "2" + k, 0, 0, e * a * .24 * sin(ph - 1.7 - i * .1))
			rig.turn("thumb" + k)
			if rig.id.has("h_arm" + k):              # артқы қанаты сәл кешігіп соғады
				var h := ph - 1.1
				rig.turn("h_arm" + k, a * .14 * cos(h), e * a * .12 * cos(h), e * (a * .50 * sin(h) - .02))
				rig.turn("h_fore" + k, 0, e * -a * .2 * maxf(0.0, cos(h)), e * (a * .34 * sin(h - .7) - .04))
				for i in 4:
					rig.turn("h_" + ["fa", "fb", "fc", "fd"][i] + k, 0, 0, e * a * .26 * sin(h - 1.2 - i * .1))
			if rig.id.has("f_thigh" + k):            # тас айдаһарының алдыңғы аяғы
				rig.turn("f_thigh" + k, .75)
				rig.turn("f_shin" + k, -.55)
				rig.turn("f_foot" + k, .8)
				rig.turn("f_toe" + k, .7)
			rig.turn("thigh" + k, .95)
			rig.turn("shin" + k, -.30)
			rig.turn("foot" + k, 1.05)
			rig.turn("toe" + k, .75)
		else:
			rig.turn("hand" + k, 0, 0, e * a * .36 * sin(ph - 1.35))
			if kind == "bird":
				rig.turn("thigh" + k, -.9)
				rig.turn("shin" + k, -.7)
			elif kind == "griffin":
				rig.turn("thigh" + k, -.75)
				rig.turn("shin" + k, -.45)
				rig.turn("paw" + k, -.5)
				rig.turn("fleg" + k, 1.05)
				rig.turn("claw" + k, -1.5)
			else:
				var q := t * 5.0 + (0.0 if k == "L" else 1.1)
				rig.turn("thigh" + k, -.35 + sin(q) * .45)
				rig.turn("shin" + k, -.35 - maxf(0.0, cos(q)) * .5)
				rig.turn("paw" + k, -.2)
				rig.turn("fleg" + k, .45 + sin(q + 2.4) * .5)
				rig.turn("claw" + k, -.8 - maxf(0.0, cos(q + 2.4)) * .7)
	if wyrm:
		for i in 5:
			rig.turn("neck%d" % i, [.18, .10, -.04, -.10, -.10][i] - a * .02 * sin(ph - i * .3), -bank * .10 + sin(t * .37 + i * .3) * .03)
		for i in 7:
			rig.turn("tail%d" % i, .02 + a * .03 * sin(ph - i * .5), bank * .06 + sin(t * .9 - i * .5) * .05)
		rig.turn("jaw", maxf(0.0, sin(t * .37) - .9) * 5.0)
	else:
		rig.turn("neck", -.25 + a * .05 * s, sin(t * .3) * .10)
		rig.turn("head", .12, sin(t * .43) * .16)
		rig.turn("tail0", -.05 + .08 * sin(t * 1.3), sin(t * .8) * .10)
		if rig.id.has("tail1"):
			rig.turn("tail1", .15 * sin(t * 1.3 - .6), sin(t * .8 - .6) * .20)

var _foe := Vector3(1e6, 0, 0)
var _shy := 0.0
func scare(p: Vector3, r: float) -> void:
	_foe = p
	_shy = r

func _walk(dt: float) -> void:
	var run := Vector2(position.x - _foe.x, position.z - _foe.z)
	if run.length() < _shy:                                  # қорқақ түрі қашады
		var q := position + Vector3(run.x, 0, run.y).normalized() * 45.0
		if g.height(q.x, q.z) > 1.5:
			goal = Vector3(q.x, 0, q.z)
			pause = 999.0
	var fast := 5.0 if run.length() < _shy * 2.2 else 1.0
	pause -= dt
	var d := goal - position
	d.y = 0
	var sp := 0.0
	if not sleep:
		if goal == Vector3.ZERO or d.length() < 3.0:
			if pause < -0.5:
				pause = randf_range(5.0, 16.0)
			elif pause < 0.0:
				for i in 6:
					var a := randf() * TAU
					var q := home + Vector3(cos(a), 0, sin(a)) * rad * sqrt(randf())
					if g.height(q.x, q.z) > 1.5 and g.normal(q.x, q.z, 6.0).y > .86:
						goal = Vector3(q.x, 0, q.z)
						break
				pause = 999.0
		elif pause > 100.0 or pause < 0.0:
			sp = 1.6 * sqrt(size) * fast
			rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-dt * 1.6))
	var f := Vector3(-sin(rotation.y), 0, -cos(rotation.y))
	position += f * sp * dt
	step += sp * dt * 2.1 / size
	bank = lerpf(bank, sp, 1.0 - exp(-dt * 4.0))
	position.y = g.height(position.x, position.z) + (foot * size if wyrm else 0.0)
	var n := g.normal(position.x, position.z, 3.0)
	rotation.x = lerpf(rotation.x, asin(clampf(-n.dot(f), -1, 1)) * .7, 1.0 - exp(-dt * 3.0))

func _pose_ground() -> void:
	_shut()
	var z := doze if doze >= 0.0 else float(sleep)
	var m := clampf(bank / 1.4, 0, 1)
	var low := z
	z = maxf(z, lie)
	var br := sin(t * 1.2 + home.x)
	for b in fold:
		rig.pose[b] = fold[b]
	rig.position.y = br * .012 * size - (foot - belly * .82) * size * z
	var st := smoothstep(0.0, 1.0, 1.0 - z)          # 1: тік тұр, 0: жатыр
	if wyrm:
		var was := 0.0
		for b in up_:                                 # әр сүйек алдындағысына қарап бұрылады
			var at: float = up_[b] * (st if b == "root" or b == "chest" or neck_up < 0.0 else neck_up)
			base[b] = Quaternion(Vector3.RIGHT, at - was)
			_par[b] = was
			was = at
		rig.pose.root = base.root
		rig.pose.chest = base.chest * Quaternion(Vector3.RIGHT, br * .012 * st)
	for k in ["L", "R"]:
		var q := step + (0.0 if k == "L" else PI)
		if wyrm:
			var e := 1.0 if k == "L" else -1.0
			if hand != Vector2.ZERO and st > .001 and not perch:
				var c := q + PI * .5          # қолы сол жақтағы аяғынан ширек айналым кейін басады
				var x: float = rig.rest["arm" + k].x + e * (hand.x - .62)
				_lean_on(k, Vector3(x, .20 - foot + maxf(0.0, cos(c)) * .45 * m, rig.rest["arm" + k].z + 1.4 - hand.y - sin(c) * .75 * m), st)
			rig.turn("thigh" + k, sin(q) * .4 * m + 1.05 * z)
			rig.turn("shin" + k, -maxf(0.0, cos(q)) * .7 * m - .55 * z)
			rig.turn("foot" + k, maxf(0.0, cos(q)) * .5 * m + .5 * z)
			rig.turn("toe" + k, .6 * z)
			if rig.id.has("f_thigh" + k):
				var f := q + PI * .55
				rig.turn("f_thigh" + k, sin(f) * .34 * m + .9 * z)
				rig.turn("f_shin" + k, -maxf(0.0, cos(f)) * .6 * m - .5 * z)
				rig.turn("f_foot" + k, maxf(0.0, cos(f)) * .5 * m + .5 * z)
				rig.turn("f_toe" + k, .6 * z)
				rig.pose["f_thigh" + k] = (base.root * base.chest).inverse() * Quaternion.from_euler(rig.pose["f_thigh" + k])
			rig.pose["thigh" + k] = base.root.inverse() * Quaternion.from_euler(rig.pose["thigh" + k])          # денесі көтерілсе де, аяғы тік тұрады
		elif rig.id.has("fleg" + k):
			rig.turn("thigh" + k, sin(q) * .42 * m)
			rig.turn("shin" + k, -maxf(0.0, cos(q)) * .55 * m)
			rig.turn("paw" + k, maxf(0.0, cos(q)) * .4 * m)
			rig.turn("fleg" + k, sin(q + PI * .5) * .42 * m)
			rig.turn("claw" + k, -maxf(0.0, cos(q + PI * .5)) * .7 * m)
	if wyrm:
		for i in 5:
			nod("neck%d" % i, lerpf(lerpf(.10 - i * .05, 0.0, st) + br * .012, [-.55, -.30, -.12, .05, .10][i] + br * .02, low), lerpf(sin(t * .21 + i * .2) * .07, .26, low))
		nod("head", lerpf(lerpf(-.15, 0.0, st), .32, low), lerpf(sin(t * .23) * .2, .1, low))
		for i in 7:
			rig.turn("tail%d" % i, -.03 - lean_ * [.42, .34, .22, .08, 0, 0, 0][i] * st, lerpf(sin(t * .5 - i * .45) * .09, .30, low))
		rig.turn("jaw", 0)
	else:
		var eat := smoothstep(.0, .4, sin(t * .21 + home.z)) * (1.0 - m)
		rig.turn("neck", lerpf(.02, -1.25, eat) + m * sin(step * 2.0) * .05, sin(t * .31) * .18 * (1.0 - eat))
		rig.turn("head", lerpf(-.05, -.35 + sin(t * 3.1) * .05, eat), sin(t * .43) * .2 * (1.0 - eat))
		rig.turn("tail0", .02 + br * .05, sin(t * 1.1) * .22)
		if rig.id.has("tail1"):
			rig.turn("tail1", .05, sin(t * 1.1 - .8) * .3)
