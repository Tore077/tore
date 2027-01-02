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
var hoof: WHoof                      # пырақтың жүрісі (world/hoof.gd)
var lean_x := 0.0                    # денесінің қосымша еңісі (секіргенде)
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
		paw = WMesh.info("drake").bala_0.paw
		belly = WMesh.info("drake").bala_0.belly
		fold = WDragon.folded(rig, false)
		_plan(look, true)
	elif k == "drake":                     # бес түрдің әрқайсысының өз денесі
		var d: String = BODY.get(look, look)
		rig.build("drake", d + "_0", WLook.drake(look), d + "_1", clampf(60.0 * s, 60.0, 220.0))          # толық денесі 200 мыңнан аса үшбұрыш: тек жақыннан
		foot = WMesh.info("drake")[d + "_0"].foot
		paw = WMesh.info("drake")[d + "_0"].paw
		belly = WMesh.info("drake")[d + "_0"].belly
		fold = WDragon.folded(rig)
		_plan(look)
	elif look in ["wyvern", "boss"]:       # жау виверн: екі аяқты (tools/world/jau.py)
		rig.build("jau", "jau_0", WLook.jau(look == "boss"), "jau_1", clampf(70.0 * s, 24.0, 80.0))
		foot = WMesh.info("jau").jau_0.foot
		belly = WMesh.info("jau").jau_0.belly
		fold = WDragon.folded(rig)
		_plan("")
	elif wyrm:
		rig.build("wyrm", "wyrm_0", WLook.wyrm(look), "wyrm_1")
		fold = WDragon.folded(rig)
		_plan("")
	else:
		rig.build("beings", k, WLook.beast(k), "pyraq_far" if k == "pyraq" else "", 42.0)
		var w := {}
		for q in ["L", "R"]:
			var e := 1.0 if q == "L" else -1.0
			w["arm" + q] = [Vector3(e * .14, -.80, .30), Vector3(e, .1, 0)]          # қауырсындар әрқашан артқа қарап қалады
			w["fore" + q] = [Vector3(e * .06, .96, .12), Vector3(-e, 0, 0)]
			w["hand" + q] = [Vector3(e * -.03, -.93, .34), Vector3(e, 0, 0)]
		fold = rig.aim(w)
	rig.scale = Vector3.ONE * s
	if kind == "pyraq":
		hoof = WHoof.new()
		hoof.setup(self)
	t = randf() * 60.0
	ang_ = t * v / rad

#  ---------------------------------------------------------------- айдаһардың тұрысы
#  Айдаһар: төрт аяғымен тұрады, қанаты арқасында жиылады. Жау виверн (kind "wyrm"): қолы жоқ, қанатының буынына тіреледі.
#            денесі, кеудесі, мойнының бес буыны, басы: көкжиектен градус; виверннің қолы (бүйіріне, алдына, метр)
const STAND := {
	"": [15, 21, [46, 60, 62, 46, 24], -4, Vector2(2.0, 2.5)],
	"fire": [9, 15, [44, 62, 64, 42, 10], -12],
	"ice": [9, 14, [46, 66, 66, 42, 8], -14],
	"night": [8, 14, [42, 62, 66, 46, 14], -12],
	"ulan": [8, 14, [46, 64, 66, 44, 12], -10],
	"wood": [8, 14, [50, 68, 72, 52, 18], -12],
	"steppe": [8, 14, [44, 62, 64, 44, 14], -12],
	"stone": [4, 7, [30, 42, 40, 24, 6], -8],
	"bala": [6, 12, [46, 64, 66, 44, 18], 0]}
const BODY := {"night": "fire"}      # денесі басқа түрдікі, тек түсі мен мінезі бөлек
const CROUCH := .36                  # тұрғанда аяғын осынша бүгеді (бастапқы өлшемде)
const DROOP := [.42, .62, .62, .40, .12, .0, .0]          # құйрығы қанша төмен қарайды: түбінен жерге түсіп, ұшы жер бойымен жатады
const CUTE := 1.5                   # балапанның басы қанша есе үлкен
const NECKS := ["neck0", "neck1", "neck2", "neck3", "neck4", "head"]
const STRIDE := .74                  # қадамының жартысы, метр: step осымен бөлінеді, сондықтан табаны жерде сырғымайды
const FORE_B := ["f_thigh", "f_shin", "f_foot", "f_toe"]
const HIND_B := ["thigh", "shin", "foot", "toe"]
var up_ := {}                        # тұрғандағы қалпы: сүйек -> жатық қалпынан қанша көтерілген (радиан)
var _par := {}                       # сол сүйектің алдындағы сүйек қанша көтерілген
var base := {}                       # осы сәттегі қалпы: басын бұратын код соның үстіне қосады (nod)
var hand := Vector2.ZERO
var legs4 := false                   # алдыңғы аяғы бар
var paw := 2.82                      # алдыңғы табаны ортасынан қанша төмен (бастапқы қалпында)
var nap_ := {}                       # ұйықтағанда қанатының қалпы
var lean_ := 0.0
var sink_ := 0.0                     # тізесін бүгіп тұрғанда денесі осынша төмен
var droop_ := 0.0                    # құйрығы жерге дәл жететіндей, DROOP осыған көбейтіледі
var belly := 1.24                    # ортасынан бауырына дейін: жатқанда жерге осы тиеді
var _tor := Transform3D()            # тұрған кездегі кеудесі (rig ішінде)

func _plan(look: String, baby := false) -> void:
	var p: Array = STAND["bala" if baby else look]
	hand = p[4] if p.size() > 4 else Vector2.ZERO
	legs4 = rig.id.has("f_thighL")
	var lean := deg_to_rad(p[0])
	lean_ = lean
	var ch := deg_to_rad(p[1])
	up_ = {"root": lean, "chest": ch}
	for i in 6:
		var n: String = NECKS[i]
		var d: Vector3 = rig.tip[n] - rig.rest[n]
		up_[n] = deg_to_rad(p[2][i] if i < 5 else p[3]) - atan2(d.y, -d.z)
	_tor = _chest(lean, ch)
	if legs4 and wyrm:
		sink_ = CROUCH * (.45 if baby else 1.0)
		var need: float = foot - sink_ - .26 - sin(lean) * (rig.rest.tail0 - rig.rest.root).z
		var lo := 0.0
		var hi := 1.35
		for n in 14:                         # неше есе бүксе, ұшы жерге жетеді
			droop_ = (lo + hi) * .5
			var y := 0.0
			for i in 7:
				y += sin(DROOP[i] * droop_) * (rig.tip["tail%d" % i] - rig.rest["tail%d" % i]).length()
			if y < need:
				lo = droop_
			else:
				hi = droop_
	if legs4:                                # ұйықтағанда қанаты арқасына жатады
		var w := {}
		for k in ["L", "R"]:
			var e := 1.0 if k == "L" else -1.0
			var out := Vector3(e, .5, 0)
			for h in (["", "h_"] if rig.id.has("h_arm" + k) else [""]):
				w[h + "arm" + k] = [Vector3(e * .50, .30, .80), out]
				w[h + "fore" + k] = [Vector3(e * .06, .02, -1), out]
				w[h + "thumb" + k] = [Vector3(e * .2, -.5, -.8), out]
				for i in 4:
					var n: String = h + ["fa", "fb", "fc", "fd"][i]
					w[n + k] = [Vector3(e * (.06 - i * .03), .02 - i * .07, .99), out]
					w[n + "2" + k] = [Vector3(e * (.0 - i * .04), -.04 - i * .09, .99), out]
		nap_ = rig.aim(w)

func _chest(lean: float, ch: float) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, lean), rig.rest.root) * Transform3D(Basis(Vector3.RIGHT, ch - lean), rig.rest.chest - rig.rest.root)

## Төрт буынды аяқ. b: сүйектерінің аты; d0, d1: алғашқы екі буыны қай жаққа қарайды; bend: табаны мен саусағы қанша бүгіледі;
## par: осы аяқ шыққан сүйектің қазіргі бұрылысы
func _limb(b: Array, k: String, d0: Vector3, d1: Vector3, bend: Vector2, par: Quaternion) -> void:
	var n := []
	for q in b: n.append(q + k)
	var u := Quaternion((rig.rest[n[1]] - rig.rest[n[0]]).normalized(), d0.normalized())
	var v := Quaternion((rig.rest[n[2]] - rig.rest[n[1]]).normalized(), d1.normalized())
	rig.pose[n[0]] = par.inverse() * u
	rig.pose[n[1]] = u.inverse() * v
	rig.pose[n[2]] = v.inverse() * Quaternion(Vector3.RIGHT, bend.x)          # табаны жерге жалпақ тиеді
	rig.pose[n[3]] = Quaternion(Vector3.RIGHT, bend.y)

## Аяғын жерге қояды. go: қадамының қай жерінде (-1 артта, 1 алда), lift: жерден қанша көтерілген 0..1, m: жүріп барады, z: 1 болса жатыр
func _paw(front: bool, k: String, go: float, lift: float, m: float, z: float) -> void:
	var e := 1.0 if k == "L" else -1.0
	var b: Array = FORE_B if front else HIND_B
	var up: String = "chest" if front else "root"
	var tor: Transform3D = _chest(base.root.get_angle(), _par.neck0) if front else Transform3D(Basis(base.root), rig.rest.root)
	var sh: Vector3 = tor * (rig.rest[b[0] + k] - rig.rest[up])
	var wr: Vector3 = rig.rest[b[2] + k]
	var la: float = (rig.rest[b[1] + k] - rig.rest[b[0] + k]).length()
	var lb: float = (wr - rig.rest[b[1] + k]).length()
	var low := lerpf(-foot + sink_, -belly * .82, z)
	var heel := maxf(0.0, -go) ** 2 * (1.0 - lift) * m          # қадамның соңында өкшесі көтеріледі, саусағы жерде қалады
	var at := Vector3(wr.x, low + (paw if front else foot) + wr.y + lift * (.62 if front else .75) * m + heel * .14, wr.z - go * STRIDE * m)
	var rest_at := Vector3(wr.x * 1.12, low + .24, sh.z - (la + lb) * .62) if front else Vector3(wr.x * 1.22, low + .26, sh.z + .25)
	var pole := Vector3(e * .18, -.1, 1).lerp(Vector3(e * .75, .30, 1), z) if front else Vector3(e * .20, .1, -1).lerp(Vector3(e * .55, .55, -1), z)
	var q := Wyrm.ik(sh, at.lerp(rest_at, z), la, lb, pole)
	var flat := 1.0 if front else .85
	_limb(b, k, q[0] - sh, q[1] - q[0], Vector2(lerpf((-lift * (.45 if front else .30) - heel * .35) * m, flat, z), lerpf((heel * .35 - lift * .2) * m, -flat, z)), tor.basis.get_rotation_quaternion())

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

## Пырақтың бір кадры: аяғы (world/hoof.gd), қанаты. sp: м/с, rate: бұрылуы, рад/с
func gait(dt: float, sp: float, rate := 0.0) -> void:
	hoof.air = move_toward(hoof.air, 0.0, dt * 5.0)
	hoof.go(dt, sp, rate)
	_wings(dt)
	rig.flush(1.0)

## Ердің орны: белінің үсті. Шабандоз дененің тербелісін толық емес, жартылай сезеді
func seat() -> Transform3D:
	var b_ := global_basis.orthonormalized()
	var q := b_.get_rotation_quaternion().slerp(rig.global_basis.orthonormalized().get_rotation_quaternion(), .65)
	return Transform3D(Basis(q), rig.global_transform * Vector3(0, 1.79, -.02))

## Қанаты: hoof.open 0 бүйірінде жиюлы, 1 жайылған. flap: қағысы
func _wings(dt: float) -> void:
	var a := maxf(flap, .06)
	var s := sin(ph)
	var c := cos(ph)
	var o := smoothstep(0.0, 1.0, hoof.open)
	for k in ["L", "R"]:
		var e := 1.0 if k == "L" else -1.0
		var w := {arm = Vector3(a * .16 * c, e * a * .14 * c, e * (a * .58 * s + .10)), fore = Vector3(0, e * -a * .22 * maxf(0.0, c), e * (a * .40 * sin(ph - .7) - .04)), hand = Vector3(0, 0, e * a * .36 * sin(ph - 1.35))}
		for b in w:
			rig.pose[b + k] = (fold[b + k] as Quaternion).slerp(Quaternion.from_euler(w[b]), o)
	_shut()

var _yaw0 := 0.0
func tick(dt: float, detail: bool) -> void:
	t += dt
	_yaw0 = rotation.y
	if ground:
		_walk(dt)
	else:
		_soar(dt)
	if detail:
		if hoof and ground:
			hoof.graze = lerpf(hoof.graze, smoothstep(.0, .4, sin(t * .21 + home.z)) * float(bank < .3), 1.0 - exp(-dt * 2.0))
			hoof.gaze = Vector2(sin(t * .31) * .30 + sin(t * .13) * .25, 0) * (1.0 - hoof.graze)
			gait(dt, bank, wrapf(rotation.y - _yaw0, -PI, PI) / maxf(dt, .001))
			return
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
	if rig.far:
		rig.far.set_instance_shader_parameter("closed", float(on))
	for k in ["L", "R"]:
		rig.sk.set_bone_pose_scale(rig.id["arm" + k], Vector3.ONE * (.05 if on and hoof else .22 if on else 1.0))

func _pose_air() -> void:
	if hoof:                                     # пырақ ауада да аяғын қозғап, шауып бара жатқандай ұшады
		hoof.air = 1.0
		hoof.open = move_toward(hoof.open, 1.0, .06)
		hoof.go(1.0 / 60.0, 9.0, bank * .6)
		rig.position.y += -maxf(flap, .06) * .12 * sin(ph - .3)
		_wings(0.0)
		return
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
			if legs4:                                # алдыңғы аяғын кеудесіне жинап ұшады
				_limb(FORE_B, k, Vector3(e * .30, -.30, .90), Vector3(e * -.04, -.34, -.94), Vector2(-.55, -.45), Quaternion.IDENTITY)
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

## Тұяқ басатын жер
func floor_y(p: Vector3) -> float:
	return g.height(p.x, p.z)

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
	position += f * (bank if hoof else sp) * dt          # пырақ бірден емес, біртіндеп қозғалады
	step += sp * dt * (1.0 / STRIDE if wyrm else 2.1) / size
	bank = lerpf(bank, sp, 1.0 - exp(-dt * 4.0))
	position.y = g.height(position.x, position.z) + (foot * size if wyrm else 0.0)
	var n := g.normal(position.x, position.z, 3.0)
	rotation.x = lerpf(rotation.x, asin(clampf(-n.dot(f), -1, 1)) * .7, 1.0 - exp(-dt * 3.0))

func _pose_ground() -> void:
	if hoof:
		hoof.open = 0.0
		gait(1.0 / 60.0, bank)
		return
	_shut()
	var z := doze if doze >= 0.0 else float(sleep)
	var m := clampf(bank / 1.4, 0, 1)
	var low := z
	z = maxf(z, lie)
	var br := sin(t * 1.2 + home.x)
	for b in fold:
		rig.pose[b] = fold[b] if nap_.is_empty() else (fold[b] as Quaternion).slerp(nap_[b], low)
	rig.position.y = br * .012 * size - lerpf(sink_, foot - belly * .82, z) * size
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
			_paw(false, k, sin(q), maxf(0.0, cos(q)), m, z)
			if legs4:                                 # алдыңғысы сол жақтағы артқысынан ширек айналым кейін басады
				_paw(true, k, sin(q - PI * .5), maxf(0.0, cos(q - PI * .5)), m, z)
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
			var down := droop_ * st * (1.0 - .7 * m)
			var dip: float = DROOP[i] * down - (DROOP[i - 1] * down if i > 0 else lean_ * st)
			rig.turn("tail%d" % i, dip if legs4 else -.03 - lean_ * [.42, .34, .22, .08, 0, 0, 0][i] * st, lerpf(sin(t * .5 - i * .45) * .09 + (signf(home.x + .01) * [0, 0, .06, .16, .24, .28, .30][i] * (1.0 - m) if legs4 else 0.0), .30, low))
		rig.turn("jaw", 0)
	else:
		var eat := smoothstep(.0, .4, sin(t * .21 + home.z)) * (1.0 - m)
		rig.turn("neck", lerpf(.02, -1.25, eat) + m * sin(step * 2.0) * .05, sin(t * .31) * .18 * (1.0 - eat))
		rig.turn("head", lerpf(-.05, -.35 + sin(t * 3.1) * .05, eat), sin(t * .43) * .2 * (1.0 - eat))
		rig.turn("tail0", .02 + br * .05, sin(t * 1.1) * .22)
		if rig.id.has("tail1"):
			rig.turn("tail1", .05, sin(t * 1.1 - .8) * .3)
