class_name WFoe extends WBeast
## Жау виверн. Шатқалда дыбыс аңдиды (hunt), жағада шайқасады.
signal bite(prey)
var tale
var hp := 26.0
var hunt := true
var post := Vector3.ZERO
var state := "roost"
var c := 0.0
var at := Vector3.ZERO
var to_ := Vector3.ZERO
var prey: Node3D
var high := 0.0                     # жерден биіктігі
var turn := 0.0
var bites := 0
var flash := 0.0
var spin := 0.0
var big := 1.0                      # басшысы үлкен: соғу қашықтығы да ұзын
var full := 24.0
var ghost := 24.0                   # экрандағы сызықта кешігіп кемитін бөлігі
var sore := 0.0                     # жаңа ғана тиді
var poise := 0.0                    # жиналған соққы: толса, есеңгірейді
var daze := 1.6                     # қанша уақыт есеңгіреп жатады
var push := Vector3.ZERO            # соққыдан ысырылуы
var from := Vector3.ZERO
var going := Vector3.ZERO           # қазіргі жылдамдығы: оқ соның алдын ала ұшады
var eyes: MeshInstance3D            # шабуылдар алдында көзі жарқ етеді
var floor_hp := 0.0                 # сюжет сәті келгенше жаны осыдан төмен түспейді

func begin(story, p: Vector3, up_: float, hunter: bool, big_ := 1.0) -> void:
	tale = story
	big = big_
	setup(story.g, "wyrm", "wyvern" if big < 1.2 else "boss", .40 * big)
	post = p
	high = up_
	up = up_
	hunt = hunter
	hp = 26.0 if hunter else 24.0
	full = hp
	ghost = hp
	eyes = tale.halo(self, Vector3.ZERO, .55 * big)
	eyes.visible = false
	turn = randf() * TAU
	position = p + Vector3(0, up_, 0)
	if not hunter:
		state = "circle"

func alive() -> bool:
	return not state in ["dead", "gone"]

func center() -> Vector3:
	return global_position + Vector3(0, .1, 0)

func go(s: String) -> void:
	state = s
	c = 0.0

func hear(p: Vector3, loud: float) -> void:
	if not hunt or state in ["dead", "gone", "wind", "lunge"]:
		return
	var d := WTale.flat(p - position).length()
	if d > loud * (1.25 if state == "search" else 1.0):
		return
	at = p + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * clampf(d * .06, .2, 1.4)
	if state in ["roost", "back"]:
		go("wake")
		tale.sfx("chirp", .42)
	elif state == "search":
		c = minf(c, 1.0)
		if d > 5.0:
			go("fly")

func life(n: float) -> void:
	hp = n
	full = maxf(full, n)
	ghost = n

## Есеңгірейді: ауада болса құлайды
func stagger(sec := 2.2) -> void:
	if not alive() or state == "held":
		return
	poise = 0.0
	daze = sec
	if high > .9:
		tale.fight.score.fall += 1
	go("fall" if high > .9 else "stun")

## how: arrow, cut, heavy, fire, ally. dir: соққының бағыты
func damage(n: float, dir := Vector3.ZERO, how := "arrow") -> void:
	if not alive():
		return
	hp = maxf(hp - n, floor_hp)
	flash = 1.0
	sore = .5
	poise += n
	push += dir * ({cut = 3.2, heavy = 7.0, fire = .8}.get(how, 1.2) as float) / big
	if how != "fire":
		tale.sfx("hit", .9 if how != "heavy" else .7, -4.0 if how != "heavy" else 1.0)
	if hp > 0.0:
		if state == "held" or state == "burn" and how != "heavy":
			return
		var small := big < 1.2
		if not hunt and (small and how == "arrow" and n > 13.0 and high > 1.2 or poise > (19.0 if small else 46.0) and state != "stun"):
			stagger(2.3 if small else 2.8)          # толық тартылған оқ ұшып жүрген виверннді құлатады
		elif not hunt and how == "heavy" and small:
			go("hurt")
		elif state in ["dive_w", "wind", "wind2", "crouch"] and small:
			go("hurt")
		elif hunt and state != "lunge":
			at = tale.hero.global_position
			go("fly")
		return
	tale.sfx("roar", 1.5)
	if not hunt:
		tale.fell(self)
	go("gone" if hunt else "dead")

func turn_to(d: Vector3, dt: float, k: float) -> void:
	if d.length() > .05:
		rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-dt * k))

func step_foe(dt: float) -> void:
	c += dt
	t += dt
	flash = maxf(flash - dt * 5.0, 0.0)
	sore = maxf(sore - dt, 0.0)
	poise = maxf(poise - dt * 2.5, 0.0)
	var hero: WEren = tale.hero
	var to := WTale.flat(hero.global_position - position)
	var near := to.length()
	var fast := WTale.flat(hero.vel).length()
	var goal := 0.0
	var mv := Vector3.ZERO
	var arc := -1.0                     # секірген кездегі биіктігі
	match state:
		"roost":
			goal = up
			var h := WTale.flat(post - position)
			mv = h.limit_length(8.0 * dt)
			rotation.y += sin(t * .35 + turn) * dt * .12
		"wake":
			goal = up
			turn_to(at - position, dt, 6)
			if c > .75:
				go("fly")
				tale.sfx("beat", .9)
		"fly":
			var d := WTale.flat(at - position)
			goal = 1.8 if d.length() > 4.0 else 0.0
			mv = d.normalized() * minf(12.0, d.length() * 3.0 + 3.0) * dt
			turn_to(d, dt, 6)
			if tale.edible() and near < 6.0 and high < 4.0 and fast > 3.6:
				go("wind")
				tale.sfx("roar", 1.7)
			elif d.length() < .8 or c > 6.0:
				go("search")
				bites = 0
		"search":
			rotation.y += sin(t * 1.3) * dt * 1.4
			if tale.edible() and (near < 2.6 or near < 5.5 and fast > 2.4):
				go("wind")
				tale.sfx("roar", 1.7)
			elif c > 4.6:
				go("back")
				tale.sfx("beat", .8)
		"wind":
			turn_to(to, dt, 8)
			if c > .85:
				go("lunge")
				to_ = (to + WTale.flat(hero.vel) * .4).normalized()
		"lunge":
			mv = to_ * 13.5 * dt
			if c < .5 and near < 1.7:
				bite.emit(hero)
				bites = 9
			if c > .5:
				bites += 1
				if near < 9.0 and bites < 3 and tale.edible():
					at = hero.global_position
					go("search")
					c = 2.4
				else:
					go("back")
		"back":
			var d := WTale.flat(post - position)
			goal = up + 1.0
			if high > up * .5:
				mv = d.limit_length(7.5 * dt)
			turn_to(d, dt, 4)
			if d.length() < .4 and high > up * .8:
				go("roost")
		"gone":
			goal = 40.0
			mv = Vector3(-sin(rotation.y), 0, -cos(rotation.y)) * 9.0 * dt
			if c > 24.0:
				hp = 26.0
				go("back")
		"hurt":
			goal = 0.0
			if c > .7:
				go("search" if hunt else "circle" if randf() < .5 else "ground")
		"fall":                              # атып түсірілді
			goal = -.4
			mv = to_ * 5.0 * dt
			if high < .35:
				tale.slam(position, .8 * big, false)
				go("stun")
		"stun":
			if c > daze:
				poise = 0.0
				go("ground")
		"crouch":                            # жерге жабысып, секіруге дайындалады
			turn_to(prey.global_position - position, dt, 9)
			if c > .62:
				from = position
				to_ = WTale.flat(prey.global_position - position)
				if prey is WEren:
					to_ += WTale.flat(prey.vel) * .30
				to_ = to_.limit_length(10.5)
				go("leap")
				tale.fight.score.leap += 1
				tale.sfx("beat", .7, 0.0)
		"leap":
			var u := minf(c / .62, 1.0)
			arc = 4.0 * u * (1.0 - u) * (1.5 + to_.length() * .12)
			mv = to_ * (dt / .62)
			if u >= 1.0:
				tale.slam(position, big, WTale.flat(prey.global_position - position).length() < 2.1 * big)
				if WTale.flat(prey.global_position - position).length() < 2.1 * big:
					bite.emit(prey)
				go("rest")
		"dead":
			rig.rotation.z = lerpf(rig.rotation.z, 1.5, 1.0 - exp(-dt * 3.0))
			if c > 5.0:
				visible = false
		"circle":
			if prey == null or c < dt * 1.5:
				prey = tale.choose(self)
			spin += dt * .75
			var w := WTale.flat(prey.global_position) + Vector3(cos(spin + turn), 0, sin(spin + turn)) * (8.5 + 2.0 * (big - 1.0)) - WTale.flat(position)
			mv = w.limit_length(8.0 * dt)
			turn_to(w if w.length() > 1.0 else prey.global_position - position, dt, 5)
			goal = 4.2 + sin(t * 1.3 + turn) * .6
			if c > 1.9 and tale.my_turn(1.9):
				go("dive_w")
				tale.sfx("roar", 1.6)
		"dive_w":
			turn_to(prey.global_position - position, dt, 9)
			goal = 3.4
			if c > .8:
				go("dive")
				to_ = WTale.flat(prey.global_position - position).normalized()
		"dive":
			mv = to_ * 15.0 * dt
			if WTale.flat(prey.global_position - position).length() < 1.7 * big and high < 2.4 * big:
				bite.emit(prey)
				go("ground")
			elif c > 1.0:
				go("ground")
		"ground":
			var d := WTale.flat(prey.global_position - position)
			turn_to(d, dt, 5)
			if d.length() > 4.2 * big and d.length() < 11.0 and c > .8 and tale.my_turn(1.7):
				go("crouch")
				tale.sfx("roar", 1.9, -6.0)
			elif d.length() > 2.6 * big:
				mv = d.normalized() * 2.6 * dt
			elif c > .9 and tale.my_turn(1.3):
				go("wind2")
			if c > 4.2:
				go("circle")
				tale.sfx("beat", .8)
		"wind2":
			var d := WTale.flat(prey.global_position - position)
			turn_to(d, dt, 8)
			if c > .8:
				if d.length() < 2.9 * big:
					bite.emit(prey)
				go("rest")
		"held":                              # Гүлімайдың төбесінде тұр: сюжет сәті
			turn_to(prey.global_position - position, dt, 8)
		"burn":                              # балапанның отынан есеңгіреп қалды
			rotation.y += sin(t * 9.0) * dt * 1.6
			if c > 6.5:
				go("circle")
		"rest":
			if c > 1.5:
				go("circle" if randf() < .6 else "ground")
	position += mv + push * dt
	going = going.lerp(mv / maxf(dt, .001), 1.0 - exp(-dt * 8.0))
	push = push.lerp(Vector3.ZERO, 1.0 - exp(-dt * 7.0))
	var gy := g.height(position.x, position.z)
	var was := position.y
	high = lerpf(high, goal, 1.0 - exp(-dt * (2.6 if state in ["fly", "dive"] else 7.0 if state in ["dead", "fall"] else 1.9)))
	if arc >= 0.0:
		high = arc
	position.y = lerpf(was, gy + high + foot * size, 1.0 - exp(-dt * 14.0))
	bank = mv.length() / maxf(dt, .001)
	step += mv.length() * 2.1 / size
	var fly := (high > .7 or state == "fall") and not (state in ["roost", "wake"] and absf(high - up) < .8)
	ph += dt * TAU * 1.25
	flap = 1.0
	if state != "dead":
		if fly:
			_pose_air()
			rotation.x = lerpf(rotation.x, {dive = -.55, fall = -.9, leap = -.25}.get(state, .1), 1.0 - exp(-dt * (5.0 if state != "fall" else 9.0)))
		else:
			lie = move_toward(maxf(lie, 0.0), {stun = .85, crouch = .55}.get(state, 0.0), dt * 3.2)
			_pose_ground()
			rotation.x = lerpf(rotation.x, 0.0, 1.0 - exp(-dt * 5.0))
			var mad := 1.0 if state in ["wind", "wind2", "lunge", "wake", "held", "burn", "crouch"] else 0.0
			for i in 3:
				nod("neck%d" % i, (-.10 if mad > 0 else (-.35 if state == "search" else 0.0)), sin(t * (2.3 if state != "stun" else 5.0) + i * .3) * (.22 if state == "search" else .16 if state == "stun" else .05))
			rig.turn("jaw", mad * .7)
	rig.flush(1.0 - exp(-dt * 10.0))
	rig.position.x = sin(t * 60.0) * flash * .05
	var glare: bool = not hunt and state in ["dive_w", "crouch", "wind2"]          # «қазір шабуылдайды»: көзі жарқ етеді
	eyes.visible = glare
	if glare:
		eyes.global_position = rig.at("head") * Vector3(0, .12, -.25)
		eyes.scale = Vector3.ONE * (.35 + .65 * sin(minf(c / .6, 1.0) * PI * .8))
