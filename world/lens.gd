class_name WLens extends RefCounted
## Әңгіменің камерасы. Көріністің өз кадрында сөйлегендердің беті тым ұсақ не артынан көрініп тұрса,
## сөйлеген адамға өзі жақындайды, сөз біткенде бұрынғы кадрға қайтады. Қолмен қойылған жақын кадрға тимейді.
## Әдейі алыстан көрсетілетін кадр: t.say(сөздер, true).
const BIG := .115                    # беттің биіктігі кадрдың осынша бөлігінен кіші болса, тым алыс
const FRESH := 1.5                   # жаңа кадрды осынша секунд көрсетіп алмай ауыспайды
var t: WTale
var home = null                      # көріністің өз кадры
var side := Vector3.ZERO             # камера екі адамның бір жағында ғана жүреді: көрермен кім қайда тұрғанын шатастырмасын
var last: Node3D = null
var press := Vector4.ZERO

func _init(tale: WTale) -> void:
	t = tale

func begin() -> void:
	home = t.cine
	last = null
	press = t.press
	if home != null:
		side = home.pos

func done() -> void:
	if last != null:          # өзіміз қойған кадр ғана қайтарылады
		t.cine = home
		t.press = press
	last = null
	home = null

## Сөз айтылар алдында: i сөздің реті
func line(name_: String, i: int) -> void:
	if home == null:
		return
	t.speech.people = t.people()
	var m: Node3D = t.speech.find(name_, t.ui.voice_id + 1)
	if m == null or m == last:
		return
	if last == null and (_seen(home, m) or i == 0 and t.time - t.shot_t < FRESH):
		return
	var c = _close(m)
	if c == null:
		return
	last = m
	t.cine = c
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

## Осы кадрда сөйлеген не тыңдаған адамның беті анық көріне ме
func _seen(c: Dictionary, m: Node3D) -> bool:
	for q in [m, t.speech.who, t.speech.whom]:
		if not is_instance_valid(q):
			continue
		var f := face(q)
		var d: Vector3 = f - c.pos
		var tall: float = .24 * size(q) / (2.0 * d.length() * tan(deg_to_rad(c.fov) * .5))
		var wide := rad_to_deg(atan(1.70 * tan(deg_to_rad(c.fov) * .5)))
		if tall > BIG and rad_to_deg(d.angle_to(c.look - c.pos)) < wide and front(q).dot(-d.normalized()) > .10:
			return true
	return false

func _others(m: Node3D) -> Array:
	var o: Array = t.people().filter(func(q): return q != m and q.is_visible_in_tree())
	for b in [t.baby, t.ulan, t.pyraq]:
		if is_instance_valid(b) and b != m and b.is_visible_in_tree():
			o.append(b)
	return o

func _close(m: Node3D) -> Variant:
	var f := face(m)
	var k := size(m)
	var to: Node3D = t.speech.who if is_instance_valid(t.speech.who) and t.speech.who != m else t.speech.whom if is_instance_valid(t.speech.whom) and t.speech.whom != m else t.speech._near(m)
	var d: Vector3 = front(m)
	var dip := 0.0                   # төмен қараған адамды сәл төменнен түсіреді: бетін шашы жаппасын
	if to != null:
		var l3: Vector3 = (face(to) - f).normalized()
		var l := WTale.flat(l3).normalized()
		dip = clampf(l3.y * .75, -.42, .15) if m is WEren else 0.0
		if l.dot(d) > -.35 and l.length() > .5:
			d = (d * .35 + l * .65).normalized()
	var r := Vector3(-d.z, 0, d.x)
	if r.dot(side - f) < 0.0:
		r = -r
	var o := _others(m)
	var far: float = (1.45 if m is WEren else 2.1) * maxf(k, .30)
	var best = null
	var cost := 1e9
	for s in [1.0, -1.0]:
		for a in [.42, .60, .25, .80, 1.0]:
			for l in [1.0, .84, 1.2]:
				var u: Vector3 = (d * cos(a) + r * s * sin(a)).normalized()
				var p: Vector3 = f + u * far * l + Vector3(0, .03 * k + dip * far * l, 0)
				var c := absf(a - .45) * 1.2 + (0.0 if s > 0.0 else .75) + absf(l - 1.0) * .8
				p.y = maxf(p.y, t.g.height(p.x, p.z) + .35)
				c += _block(m, f, p, o)
				if m == t.hero and t.baby != null and t.baby_at == "shoulder":          # иығындағы балапан бетін жаппасын
					c += maxf(m.global_basis.x.dot(u), 0.0) * 2.0
				if c < cost:
					cost = c
					best = p
	if cost > 3.0:
		return null
	return {pos = best, look = f - Vector3(0, .13 * k, 0), fov = 36.0, rate = 99.0}

## Камера мен беттің арасында біреу не бір нәрсе тұр ма
func _block(m: Node3D, f: Vector3, p: Vector3, o: Array) -> float:
	var c := 0.0
	for q in o:
		var at: Vector3 = q.global_position
		var big: float = .50 if q is WEren else maxf(q.size * 3.0, .12)
		var top: float = at.y + (q.rig.rest.head.y * q.rig.scale.y + .28 if q is WEren else q.size * 3.0)
		var v := WTale.flat(p - f)
		var h := clampf(WTale.flat(at - f).dot(v) / maxf(v.length_squared(), .001), 0.0, 1.0)
		var n := f.lerp(p, h)
		if q == t.baby and t.baby_at == "shoulder":
			continue
		if h > .12 and n.y < top and WTale.flat(n - at).length() < big * (.72 if h < .98 else 1.15):
			c += 5.0
	var hit: Dictionary = t.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(f, p + (p - f).normalized() * .25, 1))
	if hit and f.distance_to(hit.position) > .12:
		c += 5.0
	return c
