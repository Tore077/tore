class_name WRig extends Node3D
## Сүйегі бар модель. Барлық сүйектің бастапқы бұрышы нөл, сондықтан бұрылыстар әлем осьтерімен оңай беріледі.
var sk := Skeleton3D.new()
var id := {}
var mesh: MeshInstance3D
var far: MeshInstance3D               # алыстан көрінетін жеңіл көшірмесі (болса)
var pose := {}                      # сүйек -> Vector3 (радиан, x еңіс, y бұрылыс, z қисаю)
var rest := {}
var tip := {}
var mom := {}
var mats := {}
var nap := 0.0                       # 1: көзі жұмулы (ұйықтап жатыр)
var jaw := 0.0                       # сөйлегенде ауызының ашылуы 0..1 (world/speech.gd)
var purse := 0.0                     # ернін дөңгелетуі: о, ө, ұ, ү
var mood := Vector3.ZERO             # x күлкі, y мұң, z қабағы түюлі (кері болса таңданған)
var look := Vector2.ZERO             # көзінің қарашығы қанша жылжиды, метр
var calm := Vector3.ZERO             # үндемей тұрғандағы түрі (mood сияқты)
var ease := .07                      # қабағының тыныш қалпы: мүлде ашық көз қатып қарағандай көрінеді
var _look := Vector2.ZERO
var _dart := Vector2.ZERO            # көз бір нүктеде тұрмайды: секунд сайын сәл ауысады
var _hop := .8
var _lid := 0.0
var _face := Vector4.ZERO
var _purse := 0.0
var _wink := 1.5                     # келесі жыпылықтауға дейінгі уақыт

func build(pack: String, name_: String, materials: Dictionary, lod_name := "", near := 130.0) -> void:
	mats = materials
	var d: Dictionary = WMesh.info(pack)[name_]
	add_child(sk)
	for b in d.bones:
		var i := sk.add_bone(b.n)
		id[b.n] = i
		var p := Vector3(b.a[0], b.a[1], b.a[2])
		rest[b.n] = p
		tip[b.n] = Vector3(b.b[0], b.b[1], b.b[2])
		mom[b.n] = b.p
		if b.p != null:
			sk.set_bone_parent(i, id[b.p])
			p -= rest[b.p]
		sk.set_bone_rest(i, Transform3D(Basis(), p))
		sk.set_bone_pose_position(i, p)
	mesh = _part(pack, name_, materials)
	if lod_name != "":
		mesh.visibility_range_end = near
		far = _part(pack, lod_name, materials)
		far.visibility_range_begin = near

func _part(pack: String, n: String, m: Dictionary) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = WMesh.make(pack, n, m)
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.skin = sk.create_skin_from_rest_transforms()
	mi.extra_cull_margin = 6.0
	return mi

static func quat(v) -> Quaternion:
	return v if v is Quaternion else Quaternion.from_euler(v)

func turn(b: String, x := 0.0, y := 0.0, z := 0.0) -> void:
	pose[b] = Vector3(x, y, z)

static func _frame(d: Vector3, up: Vector3) -> Basis:
	var z := d.normalized()
	var x := up.cross(z).normalized()
	return Basis(x, z.cross(x), z)

## Сүйектер қай жаққа қарауы керек екенін бағытпен береміз: {аты: [бағыт, үсті]}. Бұрылыстарын өзі есептейді.
func aim(want: Dictionary) -> Dictionary:
	var glob := {}
	var o := {}
	for b in rest:                       # ата-анасы әрқашан бұрын тұрады
		var up: Quaternion = glob.get(mom[b], Quaternion.IDENTITY) if mom[b] != null else Quaternion.IDENTITY
		if want.has(b):
			var q := (_frame(want[b][0], want[b][1]) * _frame(tip[b] - rest[b], Vector3.UP).inverse()).get_rotation_quaternion()
			o[b] = (up.inverse() * q).normalized()
			glob[b] = q
		else:
			glob[b] = up
	return o

## Қолын нүктеге жеткізеді: иық пен шынтақтың бұрышын өзі есептейді.
## to: дененің өз осі бойынша (метр, алды -Z, L жағы +X). roll: алақанын бұрады, L үшін 1.6 алақаны жоғары, -1.6 төмен (R керісінше)
func reach(side: String, to: Vector3, roll := 0.0, pole := Vector3(.45, -1, .30)) -> void:          # pole: L жағының шынтағы қай жаққа қарайды
	var a: Vector3 = rest["arm" + side]
	var e0: Vector3 = rest["fore" + side]
	var h0: Vector3 = rest["hand" + side]
	var la := (e0 - a).length()
	var lb := (h0 - e0).length() + .06          # алақанның ортасына дейін
	var u := (to - a).normalized()
	var l := clampf((to - a).length(), .14, la + lb - .004)
	var x := (la * la + l * l - lb * lb) / (2.0 * l)
	if side == "R":
		pole.x = -pole.x
	var e := a + u * x + (pole - u * pole.dot(u)).normalized() * sqrt(maxf(la * la - x * x, 0.0))
	var q := Quaternion((e0 - a).normalized(), (e - a).normalized())
	pose["arm" + side] = q
	var ax := (h0 - e0).normalized()
	var half := Quaternion(ax, roll * .5)          # бұралу білек пен қолдың басына тең бөлінеді
	pose["fore" + side] = q.inverse() * Quaternion(ax, (a + u * l - e).normalized()) * half
	pose["hand" + side] = half

## Алақанын жұмады: k 0 ашық, 1 зат ұстап тұр (сүйектері: tools/world/qol.py)
var grip := {}                       # {"L": 1.0}: осы қолында зат бар, жұмулы тұрады
var _fist := {}                      # осы кадрда қалпы өзі жұмған қолдар
func curl(side: String, k: float, thumb := 1.0) -> void:
	if not id.has("kn" + side):
		return
	_fist[side] = true
	var e := -1.0 if side == "L" else 1.0
	turn("kn" + side, 0, 0, e * .95 * k)
	for i in 4:
		turn("f%d%s" % [i, side], 0, 0, e * (.80 + .07 * i) * k)
	turn("th" + side, -.25 * k * thumb, 0, e * .55 * k * thumb)

## Қалып айтпаса, қолы зат ұстап тұр не бос: бос қолдың саусағы сәл бүгулі тұрады, тақтайдай түзу емес
func ease_hands() -> void:
	for s in ["L", "R"]:
		if not _fist.has(s):
			curl(s, grip.get(s, .24), 1.0 if grip.has(s) else .5)
	_fist.clear()

## k: қаншалық тез жаңа қалыпқа келеді (0..1)
func flush(k := 1.0) -> void:
	for b in pose:
		var q: Quaternion = pose[b] if pose[b] is Quaternion else Quaternion.from_euler(pose[b])
		var i: int = id[b]
		sk.set_bone_pose_rotation(i, q if k >= 1.0 else sk.get_bone_pose_rotation(i).slerp(q, k))

## Беті: көзін жыпылықтатады (адам 3-6 секундта бір рет, кейде екі рет қатар), аузы мен көңіл күйін біртіндеп ауыстырады
func blink(dt: float) -> void:
	if not mats.has("skin"):
		return
	_hop -= dt
	if _hop < 0.0:
		_hop = randf_range(.4, 2.4)
		_dart = Vector2(randf_range(-1, 1) * .0009, randf_range(-1, 1) * .0004)
	var to := look + _dart
	if mats.has("eye") and _look.distance_to(to) > .00004:          # көз баққа қарағанда лезде секіреді
		_look = _look.lerp(to, 1.0 - exp(-dt * 34.0))
		mats.eye.set_shader_parameter("look", _look)
	_wink -= dt
	if _wink < -.16:
		_wink = .22 if randf() < .16 else randf_range(2.2, 6.0)
	var m := calm if mood == Vector3.ZERO and nap < .5 else mood
	var k := maxf(nap, lerpf(ease * clampf(1.0 + m.z * 1.6, 0.0, 1.0), 1.0, 1.0 - absf(_wink + .08) / .08 if _wink < 0.0 else 0.0))          # таңданса, көзі толық ашылады
	var fast := 1.0 - exp(-dt * 22.0)
	var slow := 1.0 - exp(-dt * 5.0)
	var was := _face
	_face = Vector4(lerpf(_face.x, jaw, fast), lerpf(_face.y, m.x, slow), lerpf(_face.z, m.y, slow), lerpf(_face.w, m.z, slow))
	_purse = lerpf(_purse, purse, fast)
	if jaw + purse == 0.0 and m == Vector3.ZERO and _face.length() + _purse < .004:          # беті тыныш: шейдерге есеп керек емес
		_face = Vector4.ZERO
		_purse = 0.0
	if absf(k - _lid) < .0005 and _face == Vector4.ZERO and was == Vector4.ZERO:
		return
	_lid = k
	show_face()

func show_face() -> void:
	var b := sk.get_bone_global_pose(id.head).basis
	for m in ["skin", "brow", "lash", "beard", "teeth", "tongue"]:
		if mats.has(m):
			mats[m].set_shader_parameter("lids", _lid)
			mats[m].set_shader_parameter("face", _face)
			mats[m].set_shader_parameter("purse", _purse)
			mats[m].set_shader_parameter("skull", b)

func at(b: String) -> Transform3D:
	return sk.global_transform * sk.get_bone_global_pose(id[b])

#  Адамның жүрісі: бір айналым он қалыптан тұрады (жамбас, тізе, табан, градус). 0: өкше жерге тиді, 6: башпай жерден үзілді
const WALK := [[26, 5, 0], [22, 17, -5], [12, 18, 6], [2, 11, 9], [-8, 7, 14], [-17, 9, 8], [-13, 36, -16], [5, 62, -10], [21, 56, 0], [28, 25, 2]]
const RUN := [[38, 20, -8], [22, 38, 16], [-3, 27, 24], [-23, 18, -14], [-27, 40, -26], [-14, 82, -14], [10, 108, -4], [38, 104, 2], [54, 74, 4], [50, 36, 0]]

## u: айналымның қай жері (0..1), run: 0 жүру, 1 жүгіру. Сан, балтыр, табан бұрышы (радиан)
static func gait(u: float, run: float) -> Vector3:
	var x := fposmod(u, 1.0) * 10.0
	var i := int(x)
	var o := Vector3.ZERO
	for k in 3:
		var a := cubic_interpolate(WALK[i % 10][k], WALK[(i + 1) % 10][k], WALK[(i + 9) % 10][k], WALK[(i + 2) % 10][k], x - i)
		var b := cubic_interpolate(RUN[i % 10][k], RUN[(i + 1) % 10][k], RUN[(i + 9) % 10][k], RUN[(i + 2) % 10][k], x - i) if run > 0.0 else 0.0
		o[k] = deg_to_rad(lerpf(a, b, run)) * (-1.0 if k == 1 else 1.0)
	return o

## Бір айналымда неше метр жүреді: табан жерде тұрғанда сырғымауы керек. a, b: сан мен балтырдың ұзындығы
static func stride(a: float, b: float, run: float) -> float:
	var t := lerpf(.10, .0, run)
	var u := lerpf(.50, .25, run)
	var p := gait(t, run)
	var q := gait(u, run)
	return (a * (sin(p.x) - sin(q.x)) + b * (sin(p.x + p.y) - sin(q.x + q.y))) / (u - t) * lerpf(1.0, 1.12, run)

## Бүкіл дененің жүрістегі қалпы: сүйек -> бұрыш. w: 0 тұр, 1 толық адым
static func step(u: float, run: float, w := 1.0) -> Dictionary:
	var o := {}
	for s in ["L", "R"]:
		var e := 1.0 if s == "L" else -1.0
		var t := u if s == "L" else u + .5
		var g := gait(t, run) * Vector3(w, minf(w, 1.0), minf(w, 1.0))
		var c := cos(TAU * (t + .02)) * minf(w, 1.1)      # аяғы алда болса, сол жақтың қолы артта
		o["thigh" + s] = Vector3(g.x, 0, e * .02)
		o["shin" + s] = Vector3(g.y - .02 * (1.0 - w), 0, 0)
		o["foot" + s] = Vector3(g.z, 0, 0)
		o["arm" + s] = Vector3(-c * lerpf(.34, .72, run) + lerpf(.05, -.10, run), 0, e * lerpf(-.21, -.11, run))
		o["fore" + s] = Vector3(lerpf(.18, 1.32, run) + lerpf(.12, .24, run) * (w - c), 0, 0)
	w = minf(w, 1.0)
	var p := TAU * u
	o.hips = Vector3(-.02 - run * .10, cos(p) * .085 * w, -sin(p) * .04 * w)
	o.spine = Vector3(-.02 - run * .10, -cos(p) * .07 * w, sin(p) * .025 * w)
	o.chest = Vector3(-.02, -cos(p) * .09 * w, sin(p) * .015 * w)
	o.neck = Vector3(.06 + run * .06, cos(p) * .04 * w, 0)
	o.head = Vector3(.04 + run * .08, cos(p) * .035 * w, 0)
	return o

## Осы қалыпта табан жерге тиіп тұруы үшін денені қанша көтеру керек
static func pin(o: Dictionary, a: Dictionary, b: Dictionary) -> float:
	var low := 1e6
	for s in ["L", "R"]:
		var t := Transform3D(Basis.from_euler(o.hips), a.hips)
		var up: Vector3 = a.hips
		for k in ["thigh", "shin", "foot"]:
			t *= Transform3D(Basis.from_euler(o[k + s]), a[k + s] - up)
			up = a[k + s]
			if k == "shin":                  # тізе бүккенде жерге тізесі тиеді
				low = minf(low, t.origin.y - .062)
		var d: Vector3 = b["foot" + s] - up
		low = minf(low, minf((t * Vector3(0, -up.y, .055)).y, (t * Vector3(d.x, -up.y, d.z * 1.15)).y))
	return -low
