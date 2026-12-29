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
var floor_hp := 0.0                 # сюжет сәті келгенше жаны осыдан төмен түспейді

func begin(story, p: Vector3, up_: float, hunter: bool, big_ := 1.0) -> void:
	tale = story
	big = big_
	setup(story.g, "wyrm", "wyvern" if big < 1.2 else "fire", .40 * big)
	post = p
	high = up_
	up = up_
	hunt = hunter
	hp = 26.0 if hunter else 24.0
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

func damage(n: float) -> void:
	if not alive():
		return
	hp = maxf(hp - n, floor_hp)
	flash = 1.0
	tale.sfx("hit", .9)
	if hp > 0.0:
		if state in ["dive_w", "wind", "wind2"] and big < 1.2:
			go("hurt")
		elif hunt and state != "lunge":
			at = tale.hero.global_position
			go("fly")
		return
	tale.sfx("roar", 1.5)
	go("gone" if hunt else "dead")

func turn_to(d: Vector3, dt: float, k: float) -> void:
	if d.length() > .05:
		rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-dt * k))

func step_foe(dt: float) -> void:
	c += dt
	t += dt
	flash = maxf(flash - dt * 5.0, 0.0)
	var hero: WEren = tale.hero
	var to := WTale.flat(hero.global_position - position)
	var near := to.length()
	var fast := WTale.flat(hero.vel).length()
	var goal := 0.0
	var mv := Vector3.ZERO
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
				go("search" if hunt else "circle")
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
			if d.length() > 2.6 * big:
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
	position += mv
	var gy := g.height(position.x, position.z)
	var was := position.y
	high = lerpf(high, goal, 1.0 - exp(-dt * (2.6 if state in ["fly", "dive"] else 7.0 if state == "dead" else 1.9)))
	position.y = lerpf(was, gy + high + 2.42 * size, 1.0 - exp(-dt * 14.0))
	bank = mv.length() / maxf(dt, .001)
	step += mv.length() * 2.1 / size
	var fly := high > .7 and not (state in ["roost", "wake"] and absf(high - up) < .8)
	ph += dt * TAU * 1.25
	flap = 1.0
	if state != "dead":
		if fly:
			_pose_air()
			rotation.x = lerpf(rotation.x, -.55 if state == "dive" else .1, 1.0 - exp(-dt * 5.0))
		else:
			_pose_ground()
			rotation.x = lerpf(rotation.x, 0.0, 1.0 - exp(-dt * 5.0))
			var mad := 1.0 if state in ["wind", "wind2", "lunge", "wake", "held", "burn"] else 0.0
			for i in 3:
				rig.turn("neck%d" % i, (.16 if mad > 0 else (-.35 if state == "search" else 0.0)) , sin(t * 2.3 + i * .3) * (.22 if state == "search" else .05))
			rig.turn("jaw", mad * .7)
	rig.flush(1.0 - exp(-dt * 10.0))
	rig.position.x = sin(t * 60.0) * flash * .05
