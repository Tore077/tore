class_name WSpeech extends RefCounted
## Сөйлеп тұрған адам тірі көрінсін: аузы мәтінге сай қимылдайды, көңіл күйі бетінен көрінеді, басын изейді, қолын қозғайды.
## Тыңдаған адам сөйлегенге қарайды, көңіл күйіне қосылады. Айдаһардың да жағы сөзге сай ашылады.
## Кім сөйлеп тұрғанын экраннан біледі: WTalk.voice = [кім, не, көңіл күйі].
## Көңіл күйі мәтіннің үшінші бөлігінде: ["Ұлан", "Мен қорқамын.", "қорқу"]. Жазылмаса, тыныс белгісінен шығарады.

# Экрандағы ат -> денесі (people.json)
const BODY := {"Ерен": ["eren", "kid"], "Гүлімай": ["qyrau", "gulbala"], "Түйме": ["tuime"], "Қайсар": ["qaisar"], "Бала": ["qaisar"],
	"Тоқпақ": ["toqpaq", "gob1"], "Албасты": ["albasty"], "Бота": ["bota"], "Гоблин": ["gob0", "gob2", "gob1"],
	"Нәрін": ["narin"], "Күзетші": ["elf"], "Қарт": ["qart0", "qart1"], "Сәуле": ["saule0", "saule1", "saule2"]}
const SLOW := {"Ұлан": 1.25, "Албасты": 1.3, "Тоқпақ": 1.12}          # байсалды сөйлейді
## x күлкі, y мұң, z қабағы (+ түюлі, - таңданған)
const MOOD := {
	"күлкі": Vector3(.95, 0, -.25), "жылы": Vector3(.45, .10, -.10), "қулық": Vector3(.55, 0, .35), "мұң": Vector3(0, .85, 0), "мұңды күлкі": Vector3(.45, .50, 0),
	"ашу": Vector3(0, .15, 1.0), "таң": Vector3(.05, 0, -1.1), "қорқу": Vector3(0, .50, -.80), "ойлы": Vector3(0, .20, .40), "сыбыр": Vector3(0, 0, -.45), "жай": Vector3.ZERO}
## Тыңдаған адамның беті: сөйлегеннің көңіліне қарай
const ECHO := {"күлкі": Vector3(.55, 0, 0), "жылы": Vector3(.35, 0, 0), "қулық": Vector3(.35, 0, 0), "мұң": Vector3(0, .50, 0), "мұңды күлкі": Vector3(.20, .35, 0),
	"ашу": Vector3(0, .25, -.30), "таң": Vector3(0, 0, -.50), "қорқу": Vector3(0, .30, -.45)}
# Дауысты дыбыс: x жақтың ашылуы, y еріннің дөңгелеуі
const VOWEL := {"а": Vector2(.44, 0), "ә": Vector2(.42, 0), "о": Vector2(.32, .55), "ө": Vector2(.28, .60), "ұ": Vector2(.16, .75), "ү": Vector2(.14, .75), "у": Vector2(.10, .90),
	"е": Vector2(.26, 0), "э": Vector2(.28, 0), "ы": Vector2(.20, 0), "і": Vector2(.15, 0), "и": Vector2(.12, 0), "я": Vector2(.40, 0), "ю": Vector2(.12, .75), "ё": Vector2(.28, .50)}
# Сөзге сай қол қимылы: сөйлемде осы бөлік кездессе
const SIGN := [["both", ["білмеймін", "білейін", "не істе", "не айтайын", "керегі жоқ", "жасайсың"]],
	["heart", ["кешір", "рақмет", "уәде", "менің ", "мен ", "маған", "анам", "қарындасым", "сеніп"]],
	["point", ["қара!", "қара,", "әне", "анау", "мына", "ол жақта", "жолаққа", "сол жағыңда", "төмен"]],
	["stop", ["тоқта", "жақындама", "тиме", "қозғалма", "қорықпа", "жоқ!"]]]
const EYE := .012                    # көз алмасының радиусы, метр

var t: WTale
var who: Node3D = null               # қазір сөйлеп тұрған
var whom: Node3D = null              # оның алдында сөйлеген: сөйлеп тұрған соған қарайды
var mouth := Vector2.ZERO            # x жақ, y ерін
var env := 0.0                       # дауыстың күші: басы мен қолы осымен бірге қозғалады
var tag := ""
var asks := false
var people := []
var _id := -1
var _key := []                       # [уақыты, жақ, ерін]
var _beats := []                     # [басталатын уақыты, сөйлем]
var _i := 0
var _b := 0
var _t := 0.0
var _end := 0.0
var _rest := 0.0                     # соңғы сөзден бергі уақыт

func _init(tale: WTale) -> void:
	t = tale

# ---------------------------------------------------------------- мәтіннен ауыздың қимылы
static func _ends(c: String) -> bool:
	return c in [".", "!", "?", "…"]

func _start(v: Array) -> void:
	var text: String = v[1]
	var last := who
	who = find(v[0], _id)
	if is_instance_valid(last) and last != who:
		whom = last
	tag = v[2]
	asks = text.ends_with("?")
	if tag == "":
		tag = "таң" if asks and text.contains("!") else "ойлы" if text.contains("...") else ""
	var n := text.length()
	var loud := PackedFloat32Array()          # әр сөйлемнің күші
	loud.resize(n)
	var s := 0
	_beats = []
	var starts := {}
	for i in n:
		if _ends(text[i]) and (i == n - 1 or not _ends(text[i + 1])) or i == n - 1:
			var k := 1.3 if text[i] == "!" else .8 if i > 1 and text.substr(i - 2, 3) == "..." else 1.0
			for j in range(s, i + 1):
				loud[j] = k * (.5 if tag == "сыбыр" else 1.0)
			starts[s] = text.substr(s, i + 1 - s).strip_edges()
			s = i + 1
	var slow: float = SLOW.get(v[0], 1.0)
	_key = [Vector3.ZERO]
	var at := .10
	for i in n:
		if starts.has(i):
			_beats.append([at, starts[i]])
		var c := text[i].to_lower()
		var k := loud[i] * (1.5 if text[i] != c and i > 0 and text[i - 1] != text[i - 1].to_lower() else 1.0)          # БАС ӘРІП: айқай
		if VOWEL.has(c):
			var q: Vector2 = VOWEL[c]
			_key.append(Vector3(at + .045 * slow, minf(q.x * k, .85), q.y))
			at += .098 * slow
		elif c in ["м", "б", "п"]:          # ерні жабылады
			_key.append(Vector3(at + .030 * slow, 0, .10))
			at += .068 * slow
		elif c in ["в", "ф"]:
			_key.append(Vector3(at + .030 * slow, .05, .10))
			at += .066 * slow
		elif _ends(c):
			_key.append(Vector3(at + .05, 0, 0))
			at += (.18 if i < n - 1 and _ends(text[i + 1]) or i > 0 and _ends(text[i - 1]) else .34) * slow
		elif c in [",", ":", "-"]:
			_key.append(Vector3(at + .05, .04, 0))
			at += .19 * slow
		elif c == " ":
			at += .035 * slow
		elif c != c.to_upper():
			_key.append(Vector3(at + .025 * slow, .11 * k, 0))
			at += .056 * slow
	_key.append(Vector3(at + .05, 0, 0))
	_end = at + .05
	_t = 0.0
	_i = 0
	_b = 0

## Экрандағы ат бойынша денесін табады. Гоблиндер көп: сөз ауысқан сайын екіншісі сөйлейді
func find(name_: String, n: int) -> Node3D:
	if is_instance_valid(t.kid) and name_ == t.name2:
		return t.kid
	if is_instance_valid(t.baby) and name_ == t.name_:
		return t.baby
	if name_ == "Ұлан":
		return t.ulan if is_instance_valid(t.ulan) else t.baby if t.scene == "past" and is_instance_valid(t.baby) else null
	var cam: Vector3 = t.w.cam.global_position
	var fits := people.filter(func(m): return m.body in BODY.get(name_, []) and m.is_visible_in_tree() and m.rig.nap < .9)
	if name_ == "Тоқпақ" and is_instance_valid(t.deep.toq):
		return t.deep.toq
	fits = fits.filter(func(m): return (m != t.deep.toq or name_ != "Гоблин") and m.global_position.distance_to(cam) < 30.0)
	if fits.is_empty():
		return null
	fits.sort_custom(func(a, b): return a.global_position.distance_to(cam) < b.global_position.distance_to(cam))
	return fits[n % mini(fits.size(), 2)] if name_ == "Гоблин" else fits[0]

# ---------------------------------------------------------------- кадр сайын
## Адамдар қимылдамай тұрып шақырылады: кім сөйлеп тұр, аузы қаншалық ашық
func tick(dt: float) -> void:
	people = t.people()
	for m in people:
		if not m.talk.is_valid():
			m.talk = act.bind(m)
	if not is_instance_valid(who):
		who = null
	if not is_instance_valid(whom):
		whom = null
	var ui: WTalk = t.ui
	if ui.voice_id != _id:
		_id = ui.voice_id
		_start(ui.voice)
	_t += dt
	mouth = Vector2.ZERO
	if ui.voice[1] == "":
		_t = maxf(_t, _end)
	_rest = _rest + dt if _t >= _end and ui.voice[1] == "" else 0.0
	if _t < _end:
		while _i < _key.size() - 2 and _key[_i + 1].x <= _t:
			_i += 1
		var a: Vector3 = _key[_i]
		var b: Vector3 = _key[_i + 1]
		var k := clampf((_t - a.x) / maxf(b.x - a.x, .001), 0, 1)
		mouth = Vector2(lerpf(a.y, b.y, k), lerpf(a.z, b.z, k))
		while _b < _beats.size() and _beats[_b][0] <= _t:
			_beat(_beats[_b][1], _b)
			_b += 1
	env = lerpf(env, mouth.x + mouth.y * .3, 1.0 - exp(-dt * 7.0))
	if _rest > 1.6:
		who = null
		whom = null

## Жаңа сөйлем басталды: сөйлеген қолын қозғайды, тыңдаған кейде басын изейді
func _beat(line: String, i: int) -> void:
	if who is WEren:
		var low := line.to_lower()
		var kind := ""
		for q in SIGN:
			if kind == "" and q[1].any(func(w): return low.contains(w)):
				kind = q[0]
		if kind == "" and randf() < .45:
			kind = "open"
		if kind == "heart" and randf() < .35:
			kind = "open"
		if kind != "" and (i == 0 or who.mind.get("gk", 0.0) <= 0.0) and _free(who):
			who.mind.sign = kind
			who.mind.gt = 0.0
			who.mind.glen = clampf(line.length() * .075, 1.1, 2.4)
			who.mind.side = "L" if randf() < .3 else "R"
	if i > 0:
		for m in people:
			if m != who and randf() < .4:
				m.mind.nod = 1.0

# ---------------------------------------------------------------- бір адам
static func _head(n: Node3D) -> Vector3:
	return n.rig.at("head") * Vector3(0, .08, -.06) if n is WEren else n.rig.at("head").origin

func _near(m: Node3D) -> Node3D:
	var best: Node3D = null
	var all := people.duplicate()
	for n in [t.baby, t.kid, t.ulan]:
		if is_instance_valid(n):
			all.append(n)
	for n in all:
		if n != m and n.is_visible_in_tree() and not (n is WEren and n.rig.nap > .5) and m.global_position.distance_to(n.global_position) < 8.0:
			if best == null or m.global_position.distance_to(n.global_position) < m.global_position.distance_to(best.global_position):
				best = n
	return best

## Басын бұруға болмайтын кез: ұйықтап жатыр, құлағын басып тұр, садақ тартып тұр
func _still(m: WEren) -> bool:
	if m.rig.nap > .3 or not m.grounded or m.swim:
		return true
	if m == t.hero:
		return t.pose in ["lie", "strike", "egg"] or t.touch != null or t.armed and t.pull > .02 or t.roll > 0.0 or t.hush > .3
	if m == t.qyrau:
		return m.get_meta("mode") in ["guard", "fight"]
	return m.has_meta("run") or m.has_meta("patrol") or m.extra.is_valid() and m.body.begins_with("gob") and t.deep.ring > .1

func _free(m: WEren) -> bool:
	if _still(m) or m.riding and m == t.hero and t.scene == "storm" or Vector2(m.vel.x, m.vel.z).length() > .5:
		return false
	if m == t.hero:
		return t.pose == "" and not t.armed and t.hush < .05 and not t.lamp.visible and not t.egg.visible
	if m == t.qyrau:
		return m.get_meta("mode") == "stand"
	return not m.extra.is_valid() and not m.has_meta("hands")

func act(dt: float, m: WEren) -> void:
	var r := m.rig
	var s: Dictionary = m.mind
	if s.is_empty():
		s.merge({k = 0.0, yaw = 0.0, pitch = 0.0, at = null, next = null, wait = 0.0, sac = Vector2.ZERO, sac_t = randf(), nod = 0.0, sign = "", gt = 0.0, glen = 1.0, gk = 0.0, side = "R", seed = randf() * 9.0})
	var mine := who == m
	var speaks := mine and _t < _end
	r.jaw = mouth.x if mine else 0.0
	r.purse = mouth.y if mine else 0.0
	var still := _still(m)
	var close: bool = who != null and m.global_position.distance_to(who.global_position) < 12.0
	if mine:
		r.mood = MOOD.get(tag, Vector3.ZERO) + (Vector3(0, 0, -.35) if asks and not tag in ["ашу", "мұң"] else Vector3.ZERO)
	else:
		r.mood = ECHO.get(tag, Vector3.ZERO) if close and not still else Vector3.ZERO
	# 1. Кімге қарайды
	var want: Node3D = null
	if close and not still:
		want = who
		if mine:
			want = whom if whom != null and whom != m and m.global_position.distance_to(whom.global_position) < 14.0 else _near(m)
	if want != s.next:
		s.next = want
		s.wait = 0.0 if mine else randf_range(.10, .50)          # бәрі бір сәтте бұрылмайды
	s.wait -= dt
	if s.wait <= 0.0 and s.at != s.next:
		s.at = s.next
		if s.at != null and r._wink > 0.0 and randf() < .6:          # көзін басқа жаққа аударғанда адам жыпылықтайды
			r._wink = 0.0
	if s.at != null and not is_instance_valid(s.at):
		s.at = null
	# Басы кеудеден санағанда қайда қарауы керек
	var up := Quaternion.IDENTITY
	for b in ["hips", "spine", "chest"]:
		up *= WRig.quat(r.pose.get(b, Vector3.ZERO))
	var d := Vector3.FORWARD
	var w := 0.0
	if s.at != null:
		d = up.inverse() * (r.global_basis.orthonormalized().inverse() * (_head(s.at) - _head(m)).normalized())
		w = 1.0 if absf(atan2(-d.x, -d.z)) < 2.0 else 0.0          # артында тұрғанға мойны жетпейді
	if w > 0.0:
		var y := clampf(atan2(-d.x, -d.z), -1.15, 1.15)
		var p := clampf(asin(clampf(d.y, -1.0, 1.0)), -.55, .45)
		var q := 1.0 - exp(-dt * 5.0) if s.k > .02 else 1.0
		s.yaw = lerpf(s.yaw, y, q)
		s.pitch = lerpf(s.pitch, p, q)
	s.k = move_toward(s.k, w, dt * (2.2 if w > 0.0 else 1.4))
	var k := smoothstep(0.0, 1.0, s.k)
	# 2. Басы: жартысын көзі бұрады. Сөйлегенде дауысына қарай қозғалады, тыңдағанда изейді
	s.nod = maxf(s.nod - dt * 1.7, 0.0)
	var tm: float = m._t + s.seed
	var e := env if speaks else 0.0
	var px := -.13 * e - .10 * sin(PI * s.nod) * k
	var py := sin(tm * 1.9) * .05 * minf(e * 3.0, 1.0)
	var pz := sin(tm * 1.1) * .05 * minf(e * 3.0, 1.0) + (.07 if speaks and asks else 0.0)
	if not still:
		if k > .001:
			r.pose.neck = WRig.quat(r.pose.get("neck", Vector3.ZERO)).slerp(Quaternion.from_euler(Vector3(s.pitch * .28, s.yaw * .32, 0)), k)
			r.pose.head = WRig.quat(r.pose.get("head", Vector3.ZERO)).slerp(Quaternion.from_euler(Vector3(s.pitch * .47, s.yaw * .48, 0)), k)
		if e > .001 or s.nod > 0.0:
			r.pose.head = WRig.quat(r.pose.get("head", Vector3.ZERO)) * Quaternion.from_euler(Vector3(px, py, pz))
	# 3. Көзі: қалған бұрышын толтырады, әрі ешқашан қатып қалмайды
	s.sac_t -= dt
	if s.sac_t <= 0.0:
		var far := k < .5
		s.sac_t = randf_range(.8, 2.8) if far else randf_range(.5, 1.7)
		s.sac = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (Vector2(.17, .06) if far else Vector2(.05, .03))
		if speaks and randf() < .22:          # сөз іздегенде басқа жаққа қарап алады
			s.sac = Vector2(.24 * signf(randf() - .5), randf_range(-.10, .12))
			s.sac_t = randf_range(.4, .8)
	var eye: Vector2 = s.sac
	if w > 0.0 and not still:
		var h := (WRig.quat(r.pose.get("neck", Vector3.ZERO)) * WRig.quat(r.pose.get("head", Vector3.ZERO))).inverse() * d
		eye += Vector2(clampf(atan2(-h.x, -h.z), -.40, .40), clampf(asin(clampf(h.y, -1.0, 1.0)), -.22, .22))
	r.look = Vector2(-sin(eye.x), sin(eye.y)) * EYE if r.nap < .3 else Vector2.ZERO
	# 4. Қолы
	_hands(dt, m, s, speaks)

func _hands(dt: float, m: WEren, s: Dictionary, speaks: bool) -> void:
	if s.sign == "":
		return
	s.gt += dt
	var go: bool = s.gt < s.glen and speaks and _free(m)
	s.gk = move_toward(s.gk, 1.0 if go else 0.0, dt * (2.6 if go else 1.9))
	if s.gk <= 0.0:
		if not go:
			s.sign = ""
		return
	if not _free(m) and Vector2(m.vel.x, m.vel.z).length() <= .5:          # қолы босамады: бірден жібереді
		s.sign = ""
		s.gk = 0.0
		return
	var r := m.rig
	var k := smoothstep(0.0, 1.0, s.gk) * .96
	for side in ["L", "R"] if s.sign == "both" else [s.side]:
		var x := 1.0 if side == "L" else -1.0
		var a: Vector3 = r.rest["arm" + side]
		var l: float = a.distance_to(r.rest["fore" + side]) + r.rest["fore" + side].distance_to(r.rest["hand" + side]) + .06
		var o := Vector3(.14, -.50, -.58)          # ашық алақан: түсіндіріп тұр
		var roll := 1.25
		match s.sign:
			"both":
				o = Vector3(.30, -.52, -.48)
				roll = 1.35
			"heart":
				o = Vector3(-absf(a.x) / l + .04, -.37, -.32)
				roll = 0.0
			"point":
				o = Vector3(.10, -.16, -.86)
				roll = -.9
			"stop":
				o = Vector3(.02, -.26, -.70)
				roll = -.5
		o.y += env * .10 * (0.0 if s.sign == "heart" else 1.0)          # сөздің екпінімен
		o.x *= x
		var was := {}
		for b in ["arm", "fore", "hand"]:
			was[b] = WRig.quat(r.pose.get(b + side, Vector3.ZERO))
		r.reach(side, a + o * l, roll * x)
		if s.sign == "stop":          # алақанын алға қаратады
			r.pose["hand" + side] = WRig.quat(r.pose["hand" + side]) * Quaternion(Vector3.RIGHT, .9)
		for b in was:
			r.pose[b + side] = was[b].slerp(WRig.quat(r.pose[b + side]), k)

## Айдаһар сөйлегенде: жағы ашылады, басын изейді; тыңдағанда сөйлегенге мойнын бұрады
func beast(b: WBeast, dt: float) -> void:
	var mine := who == b
	b.rig.turn("jaw", (.04 + mouth.x * .75) if mine and _t < _end else 0.0)
	var s: float = b.get_meta("say_k", 0.0)
	var y: float = b.get_meta("say_y", 0.0)
	var x: float = b.get_meta("say_x", 0.0)
	var to: Node3D = (whom if whom != null else _near(b)) if mine else who
	var w := 0.0
	if to != null and to != b and b.doze < .3 and b.position.distance_to(to.global_position) < 14.0:
		var d := b.global_basis.orthonormalized().inverse() * (_head(to) - _head(b))
		var a := atan2(-d.x, -d.z)
		if absf(a) < 2.2:
			w = 1.0
			var by := t.baby_at == "shoulder" and b == t.baby or t.kid_at == "shoulder" and b == t.kid          # иықта отыр: басын шалқайтпайды, беті көрініп тұрсын
			var far := .10 if to == t.hero and by else 1.4          # иықта отырғанда тұмсығы Ереннің бетін жаппасын
			y = lerpf(y, clampf(a, -far, far), 1.0 - exp(-dt * 5.0))
			x = lerpf(x, clampf(atan2(d.y, Vector2(d.x, d.z).length()), -.60, .45 if not by else -.10), 1.0 - exp(-dt * 5.0))          # биік тұрса, басын төмен иіп қарайды
	s = move_toward(s, w, dt * 2.0)
	b.set_meta("say_k", s)
	b.set_meta("say_y", y)
	b.set_meta("say_x", x)
	if s > .001 and b.wyrm:
		for i in 5:
			var n := "neck%d" % i
			b.rig.pose[n] = WRig.quat(b.rig.pose.get(n, Vector3.ZERO)).slerp(b.bent(n, 0, y * .13), s)
		b.rig.pose.head = WRig.quat(b.rig.pose.get("head", Vector3.ZERO)).slerp(b.bent("head", .04 + x, y * .30), s)
	if mine and env > .01:
		b.rig.pose.head = WRig.quat(b.rig.pose.get("head", Vector3.ZERO)) * Quaternion.from_euler(Vector3(env * .35, 0, sin(t.time * 2.3) * .10 * env))
