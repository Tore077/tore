class_name WLens extends RefCounted
## Әңгіменің камерасы. Көріністің өз кадрында сөйлегендердің беті тым ұсақ не артынан көрініп тұрса,
## сөйлеген адамға өзі жақындайды, сөз біткенде бұрынғы кадрға қайтады. Қолмен қойылған жақын кадрға тимейді.
## Әдейі алыстан көрсетілетін кадр: t.say(сөздер, true). Көріністің кадры біреуге арналса: t.cine.keep = сол.
const BIG := .115                    # беттің биіктігі кадрдың осынша бөлігінен кіші болса, тым алыс
const DEEP := .17                    # әңгіме ұзарса, камера жақындай түседі: үшінші сөзден кейін осы керек
const FRESH := 1.5                   # жаңа кадрды осынша секунд көрсетіп алмай ауыспайды
var t: WTale
var home = null                      # көріністің өз кадры
var side := Vector3.ZERO             # камера екі адамның бір жағында ғана жүреді: көрермен кім қайда тұрғанын шатастырмасын
var last: Node3D = null
var _mine = null                     # өзіміз қойған кадр, сол кезде сөйлеген адамның орны
var _at := Vector3.ZERO
var _late := []                      # [қашан, кім, сөздің нөмірі]: кадр ауысуы кейінге қалды
var wide := false                     # әдейі алыс кадр: бетке жақындамайды
var press := Vector4.ZERO
var _faces := {}                     # зат -> үшбұрыштары

func _init(tale: WTale) -> void:
	t = tale

func begin(wide_ := false) -> void:
	wide = wide_
	home = t.cine
	last = null
	press = t.press
	if home != null:
		side = home.pos

func done() -> void:
	_late = []
	if last != null:          # өзіміз қойған кадр ғана қайтарылады
		_back()
	home = null

## Көріністің өз кадрына сырғымай, бірден қайтады
func _back() -> void:
	last = null
	t.cine = home
	t.press = press
	t._cin = {p = home.pos, d = (home.look - home.pos).normalized(), f = home.fov}

## Сөз айтылар алдында: i сөздің реті
func line(name_: String, i: int, text := "") -> void:
	_late = []
	if home == null:
		return
	t.speech.people = t.people()
	var m: Node3D = t.speech.find(name_, t.ui.voice_id + 1)
	if m == null:
		return
	if is_same(home.get("keep"), m) or _seen(home, m, BIG if i < 3 else DEEP):          # сөйлегеннің беті көріністің өз кадрында анық көрінеді
		if last != null:
			_back()
		return
	if m == last:
		return
	if last == null and i == 0 and t.time - t.shot_t < FRESH:
		if t.ui.time_of(text) > FRESH - (t.time - t.shot_t) + 1.0:          # жаңа кадрды көрсетіп алып, сөздің ортасында ауысады
			_late = [t.shot_t + FRESH, m, t.ui.voice_id + 1]
		return
	_cut(m)

## Кадр сайын: кейінге қалған ауысу
func tick() -> void:
	if _late and t.time >= _late[0]:
		var q := _late
		_late = []
		if home != null and is_same(t.cine, home) and t.ui.voice_id == q[2] and is_instance_valid(q[1]):
			_cut(q[1])
	if last is WEren and is_same(t.cine, _mine):          # жүріп келе жатып сөйлесе, камера да қатар жүреді
		var v := WTale.flat(last.global_position - _at)
		_at = last.global_position
		t.cine.pos += v
		t.cine.look += v
		if t._cin:
			t._cin.p += v

func _cut(m: Node3D) -> void:
	_turn(m)
	var c = _close(m)
	if c == null:
		return
	last = m
	_mine = c
	_at = m.global_position
	t.cine = c
	t._cin = {p = c.pos + (c.pos - c.look) * .09, d = (c.look - c.pos).normalized(), f = c.fov}          # сөйлеп болғанша білінбей жақындай береді
	if not t.w.inside:          # жақын кадрда шөп бетті жаппасын
		t.press = Vector4(c.look.x, t.g.height(c.look.x, c.look.z), c.look.z, 4.5)

static func size(m: Node3D) -> float:
	return m.rig.global_basis.get_scale().y * m.rig.rest.head.y / 1.55 if m is WEren else m.size * 5.0

static func face(m: Node3D) -> Vector3:
	if m is WEren:
		return m.rig.at("head") * Vector3(0, .07, -.05)
	return m.rig.at("head").origin - m.global_basis.z.normalized() * m.size * .5

static func front(m: Node3D) -> Vector3:
	var d: Vector3 = -m.rig.at("head").basis.z
	return Vector3(d.x, 0, d.z).normalized()

## Осы кадрда сөйлеген адамның беті анық көріне ме
func _seen(c: Dictionary, m: Node3D, big: float, side_ := .10) -> bool:
	if _duo(m):          # екеуі бір кадрда: Ерен де бетімен тұрсын, балапанның басы оны жаппасын
		var v: Vector3 = (c.pos - face(t.hero)).normalized()
		if front(t.hero).dot(v) < side_ or _edge(m, v) > .50:
			return false
	var f := face(m)
	var d: Vector3 = f - c.pos
	var h := tan(deg_to_rad(c.fov) * .5)
	var tall: float = .24 * size(m) / (2.0 * d.length() * h)
	var wide := rad_to_deg(atan(1.70 * h))
	return tall > big and rad_to_deg(d.angle_to(c.look - c.pos)) < wide and front(m).dot(-d.normalized()) > (side_ if m is WEren else -.35)          # айдаһар қырынан да әдемі

## Тексеру үшін (бот): сөйлеген адамның беті дәл қазір кадрда көрініп тұр ма
func shown(m: Node3D) -> bool:
	var c: Camera3D = t.w.cam
	return _seen({pos = c.global_position, look = c.global_position - c.global_basis.z, fov = c.fov}, m, .035, -.15) and _block(m, face(m), c.global_position, _others(m), false) < 5.0

## Көрінбесе, неге көрінбей тұр
func why(m: Node3D) -> String:
	var c: Camera3D = t.w.cam
	var f := face(m)
	var d: Vector3 = f - c.global_position
	return "%s: биіктігі %.3f, шеттен %d°, бетінің қарауы %.2f, жабуы %.0f, өз кадры %s, қашықтығы %.1f" % ["бетке жақындады" if last == m else "жақындамады", .24 * size(m) / (2.0 * d.length() * tan(deg_to_rad(c.fov) * .5)),
		rad_to_deg(d.angle_to(-c.global_basis.z)), front(m).dot(-d.normalized()), _block(m, f, c.global_position, _others(m)), "көрінеді" if home != null and _seen(home, m, BIG) else "көрінбейді", d.length()]

func _others(m: Node3D) -> Array:
	var o: Array = t.people().filter(func(q): return q != m and q.is_visible_in_tree())
	for b in [t.baby, t.kid, t.ulan, t.pyraq]:
		if is_instance_valid(b) and b != m and b.is_visible_in_tree():
			o.append(b)
	return o

## m кімге қарап сөйлейді
func _to(m: Node3D) -> Node3D:
	for q in [t.speech.who, t.speech.whom, t.speech._near(m)]:
		if is_instance_valid(q) and q != m and not (_duo(m) and _duo(q)):          # иықтағы балапанға бұрылса, камера Ереннің құлағын түсіреді
			return q
	return null

func _perched() -> bool:
	return t.baby != null and t.baby_at == "shoulder" and not t.baby_hold.is_valid() or _left()

func _duo(m: Node3D) -> bool:          # Ерен не дәл қазір оның иығында отырған балапан: екеуі бір кадрға түседі
	return m == t.hero and _perched() or m == t.kid and _left() or m == t.baby and t.baby_at == "shoulder" and not t.baby_hold.is_valid()

func _left() -> bool:          # екінші балапан сол иығында
	return t.kid != null and t.kid_at == "shoulder" and not t.kid_hold.is_valid()

## Камера иықтағы балапан жаққа қанша ауып кетті: бетті жауып қалмасын. Екі иығында екеуі отырса, екі жағы да жабық
func _edge(m: Node3D, v: Vector3) -> float:
	var x: float = t.hero.global_basis.x.normalized().dot(v)
	return -x if m == t.kid else maxf(x, -x) if _left() and m == t.hero and t.baby_at == "shoulder" else x

## Ойыншы әңгімеге теріс қарап келіп қалса, Ерен кадр ауысқан сәтте сөйлескен адамына бұрылып тұрады
func _turn(m: Node3D) -> void:
	var to := _to(m)
	if m != t.hero or to == null or t.control or t.pose != "" or t.touch != null or t.w.me.on != "foot" or t.speech._still(m):
		return
	var l := WTale.flat(to.global_position - m.global_position)
	var a := WTale.flat(-m.global_basis.z).signed_angle_to(l, Vector3.UP)
	if l.length() > .6 and absf(a) > .7:
		m.yaw += a - signf(a) * .30
		m.rotation.y = m.yaw
		m.force_update_transform()

## Адамдар тұрған жер жылжып бара жатса (көтергіш), кадр да бірге жылжиды
func lift(v: Vector3) -> void:
	for c in [t.cine] if home == null or is_same(home, t.cine) else [t.cine, home]:
		c.pos += v
		c.look += v
	if t._cin:
		t._cin.p += v

## Адамның беті қазір қайда қарайтын болады: басы сөйлескен адамына бұрылып үлгермесе де, камера соны күтіп тұрады
func _gaze(m: Node3D, l: Vector3) -> Vector3:
	if not m is WEren or t.speech._still(m) or l.length() < .5:
		return front(m)
	var b := WTale.flat(-m.global_basis.z).normalized()
	var a := b.signed_angle_to(l, Vector3.UP)
	return b.rotated(Vector3.UP, clampf(a, -1.15, 1.15) * .8 if absf(a) < 2.0 else 0.0)

func _close(m: Node3D) -> Variant:
	var f := face(m)
	var k := size(m)
	var to := _to(m)
	var d: Vector3 = front(m)
	var dip := 0.0                   # төмен қараған адамды сәл төменнен түсіреді: бетін шашы жаппасын
	if to != null:
		var l3: Vector3 = (face(to) - f).normalized()
		var l := WTale.flat(l3).normalized()
		dip = clampf(l3.y * .40, -.20, .12) if m is WEren else 0.0
		d = _gaze(m, l)
		if l.dot(d) > -.35 and l.length() > .5:
			d = (d * .35 + l * .65).normalized()
	var pair := m == t.baby and t.baby_at == "shoulder" and _perched() or m == t.kid and _left()
	if pair:          # балапан Ереннің иығында сөйлейді: екеуінің беті қатар тұрсын
		d = front(t.hero)
		f = f.lerp(face(t.hero), .45)
	var r := Vector3(-d.z, 0, d.x)
	if r.dot(side - f) < 0.0:
		r = -r
	var o := _others(m)
	var far: float = (1.26 if m is WEren else 2.1) * maxf(k, .30)
	var all := []
	for s in [1.0, -1.0]:
		for a in [.42, .60, .25, .80, 1.0, 1.3]:
			for l in ([1.0, .84, 1.15, 1.38, .72] if m is WEren else [1.0, .84, 1.2, .62]):          # адамға 90 см-ден жақын келмейді: әйтпесе камера тыңдап тұрғанның ішіне кіріп кетеді
				var u: Vector3 = (d * cos(a) + r * s * sin(a)).normalized()
				var p: Vector3 = f + u * far * l + Vector3(0, .03 * k + dip * far * l, 0)
				var c := absf(a - (.25 if pair else .45)) * 1.2 + (0.0 if s > 0.0 else .75) + absf(l - 1.0) * .8
				var low: float = t.g.height(p.x, p.z) + .35
				if low < f.y + .3:
					p.y = maxf(p.y, low)
				elif not t.w.inside:          # жартастың іші; ал үңгірде төбедегі тау кедергі емес
					continue
				c += _block(m, f, p, o) + _block(m, f, p + (p - f) * .10, o)          # кадр сәл алыстан басталып жақындайды (_cut): сол жерінде де ешкімнің ішінде тұрмасын
				if _duo(m):          # иығындағы балапан бетін жаппасын
					c += maxf(_edge(m, u) - (.10 if pair else 0.0), 0.0) * 4.0
				if c < 3.0:
					all.append([c, p])
	all.sort_custom(func(x, y): return x[0] < y[0])
	for q in all:
		if not _veiled(m, f, q[1]) and not _veiled(m, f - Vector3(0, .15 * k, 0), q[1]):
			return {pos = q[1], look = f - Vector3(0, .105 * k, 0), fov = 36.0 if q[1].distance_to(f) > .75 * far else 48.0, rate = .30}
	return null

## Соғылмайтын ұсақ зат (бөрене, бағана, жәшік) бетті жауып тұр ма. Тек кадр ауысқанда есептеледі
func _veiled(m: Node3D, f: Vector3, p: Vector3) -> bool:
	var e := p + (p - f).normalized() * .15
	for i in RenderingServer.instances_cull_ray(f, e, t.get_world_3d().scenario):
		var n := instance_from_id(i)
		if n is MeshInstance3D and n.mesh and n.skin == null and n.is_visible_in_tree() and not m.is_ancestor_of(n):
			if _cuts(n.mesh, n.global_transform, f, e):
				return true
		elif n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh and n.multimesh.instance_count <= 64 and n.is_visible_in_tree():
			for j in n.multimesh.instance_count:
				if _cuts(n.multimesh.mesh, n.global_transform * n.multimesh.get_instance_transform(j), f, e):
					return true
	return false

func _cuts(mesh: Mesh, at: Transform3D, f: Vector3, e: Vector3) -> bool:
	if absf(at.basis.determinant()) < 1e-9:
		return false
	var inv := at.affine_inverse()
	var a := inv * f
	var b := inv * e
	if mesh.get_aabb().intersects_segment(a, b) == null and not mesh.get_aabb().has_point(a):
		return false
	if not _faces.has(mesh):
		_faces[mesh] = mesh.get_faces()
	var v: PackedVector3Array = _faces[mesh]
	if v.size() > 90000:
		return false
	for i in range(0, v.size(), 3):
		if Geometry3D.segment_intersects_triangle(a, b, v[i], v[i + 1], v[i + 2]) != null:
			return true
	return false

## Камера мен беттің арасында біреу не бір нәрсе тұр ма
func _block(m: Node3D, f: Vector3, p: Vector3, o: Array, strict := true) -> float:
	var c := 0.0
	for q in o:
		var at: Vector3 = q.global_position
		var big: float = .50 if q is WEren else maxf(q.size * 3.0, .12)
		var top: float = at.y + (q.rig.rest.head.y * q.rig.scale.y + .28 if q is WEren else q.size * 3.0)
		if q is WEren and q.rig.nap > .5:          # жатқан адам камераға кедергі емес
			top = at.y + .5
		var v := WTale.flat(p - f)
		var h := clampf(WTale.flat(at - f).dot(v) / maxf(v.length_squared(), .001), 0.0, 1.0)
		var n := f.lerp(p, h)
		if q == t.baby and t.baby_at == "shoulder" or q == t.kid and t.kid_at == "shoulder":
			continue
		if h > .12 and n.y < top and WTale.flat(n - at).length() < big * (.72 if h < .98 else 1.15):
			c += 5.0
	if not strict:          # тексергенде: бетінің ортасы не екі жағының бірі көрінсе жетеді (жіңішке бағана бетті түгел жаппайды)
		var side: Vector3 = (p - f).cross(Vector3.UP).normalized() * .07
		for q in [Vector3.ZERO, side, -side]:
			var r: Dictionary = t.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(f + q, p, 1))
			if r.is_empty() or (f + q).distance_to(r.position) < .12:
				return c
		return c + 5.0
	var hit: Dictionary = t.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(f, p + (p - f).normalized() * .25, 1))
	if hit and f.distance_to(hit.position) > .12:
		c += 5.0
	return c
