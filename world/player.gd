class_name WPlayer extends Node3D
## Басқару мен камера. Тышқан қарайды, айдаһар сол жаққа бұрылады.
signal note(text: String)
var g: WGround
var dragon: WDragon = WDragon.new() if "--old-dragon" in OS.get_cmdline_user_args() else WMount.new()      # екіншісі физикамен ұшады
var eren := WEren.new()
var cam: Camera3D
var look := Vector2(0, -0.08)       # yaw, pitch
var on := "fly"                     # fly, ride (жерде айдаһар үстінде), foot
var free := true                    # false: мәзір не карта ашық
var sens := 1.0
var flip := false
var shake := 0.0
var water := 0.0
var auto := Vector4.ZERO            # сынақ боты: x бұрылыс, y алға, z жоғары, w жылдамдату
var _cam := Vector3.ZERO
var _dist := 18.0
var _e := false
var _q := false
var _idle := 0.0
var lake := Callable()
var slow := 1.0
var alone := false                  # сюжет: айдаһары әлі жоқ
var eye_h := 1.62
var reach := 4.0
var jumps := true
var runs := true                    # false: жүгіре алмайды (тұман, түс)
var aim := 0.0                      # садақ нысанаға алынды: камера оң иыққа жақындайды (world/fight.gd)
var melee := 0.0                    # қылыш ұрысы: камера жақынырақ, төменірек (world/fight.gd)
var bow_t := 0.0                    # бас иіп тұрған уақыты
var shrine := Callable()            # E басылғанда ата айдаһарға бас ию керек пе
var can_bow := Callable()
var bound := false                   # сюжетте шабыс бітпейінше аттан түсуге болмайды
var steed: WSteed                    # мініп жүрген не шақырса келетін Пырағы
var wild := Callable()               # қасында тұрған жабайы пырақ (WBeast не null)
var tame := Callable()               # соны мінетін Пыраққа айналдырады
var _mount := 1.0
var _mount_at := Transform3D()
var _coming := false
var _sp := false
var _r := false
var _soft := 0.0
signal hoof(p: Vector3, k: float)
signal voice(n: String)

func setup(ground: WGround, camera: Camera3D) -> void:
	g = ground
	cam = camera
	add_child(dragon)
	dragon.setup(g)
	add_child(eren)
	eren.setup(g)

func place(x: float, z: float, up: float, yaw: float) -> void:
	on = "fly"
	dragon.put(Vector3(x, maxf(g.height(x, z), 0.0) + up, z), yaw, 40.0)
	look = Vector2(yaw, -.08)
	_cam = Vector3.ZERO

## Жаяу бастау: Ерен осы жерде, айдаһар қасында тұр
func walk_at(p: Vector3, yaw: float) -> void:
	on = "foot"
	eren.global_position = Vector3(p.x, g.height(p.x, p.z), p.z)
	eren.vel = Vector3.ZERO
	eren.yaw = yaw
	eren.grounded = true
	var q := p + Vector3(cos(yaw), 0, -sin(yaw)) * 17.0 + Vector3(sin(yaw), 0, cos(yaw)) * 7.0
	dragon.put(Vector3(q.x, g.height(q.x, q.z), q.z), yaw + 2.4, 0.0, true)
	look = Vector2(yaw, -.06)
	_cam = Vector3.ZERO
	_dist = 4.0

## Пыраққа мініп бастау
func ride_at(p: Vector3, yaw: float) -> void:
	walk_at(p, yaw)
	if steed == null:
		bring(p, yaw)
	else:
		steed.position = Vector3(p.x, g.height(p.x, p.z), p.z)
		steed.rotation = Vector3(0, yaw, 0)
		steed.sp = 0.0
		steed.hoof.plant()
	on = "steed"
	_mount = 1.0
	look = Vector2(yaw, -.10)
	_cam = Vector3.ZERO
	_soft = 0.0

func bring(p: Vector3, yaw: float, size := 1.02) -> void:
	if steed:
		steed.queue_free()
	steed = WSteed.new()
	add_child(steed)
	steed.start(g, p, yaw, size)
	steed.thud.connect(func(a: Vector3, k: float): hoof.emit(a, k))
	steed.voice.connect(func(n: String): voice.emit(n))

func _unhandled_input(e: InputEvent) -> void:
	if not free:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var k := .0021 * sens * (1.0 - .45 * aim)
		look.x = wrapf(look.x - e.relative.x * k, -PI, PI)
		look.y = clampf(look.y - e.relative.y * k * (-1.0 if flip else 1.0), -1.35, 1.15)
		_idle = 0.0

func key(c: Key) -> bool:
	return free and Input.is_physical_key_pressed(c)

func pad(a: JoyAxis) -> float:
	var v := Input.get_joy_axis(0, a) if free else 0.0
	return v if absf(v) > .16 else 0.0

## Қай жерде жүргеніміз: жаяу болса Ерен, әйтпесе айдаһар
func focus() -> Vector3:
	return eren.global_position if on == "foot" else steed.global_position if on == "steed" else dragon.global_position

## Жерде, айдаһарсыз жүр ме
func low() -> bool:
	return on == "foot" or on == "steed"

func heading() -> float:
	return eren.yaw if on == "foot" else steed.rotation.y if on == "steed" else dragon.yaw

func prompt() -> String:
	if alone:
		return ""
	if on == "fly" and up_of(dragon.global_position) < 26.0 and g.height(dragon.global_position.x, dragon.global_position.z) > -1.0 and dragon.speed < 62.0:
		return "E   қону"
	if on == "ride":
		return "Бос орын   ұшу          E   түсу" if dragon.speed < 3.0 else ""
	if on == "steed":
		return "E   түсу          Бос орын   тік тұру" if steed.sp < 1.5 and steed.on_ground else ""
	if on == "foot" and bow_t <= 0.0 and _horse() != null:
		return "E   Пыраққа міну"
	if on == "foot":
		var d := dragon.global_position.distance_to(eren.global_position)
		if bow_t > 0.0:
			return ""
		if d >= 7.5 and can_bow.is_valid() and can_bow.call():
			return "E   бас ию"
		return "E   айдаһарға міну" if d < 7.5 and dragon.mode == WDragon.GROUND else "Q   айдаһарды шақыру" if d > 60.0 and dragon.mode == WDragon.GROUND else ""
	return ""

## Қол жетер жердегі пырақ: өзінікі не жабайысы
func _horse() -> WBeast:
	if steed and eren.global_position.distance_to(steed.global_position) < 3.4 and steed.sp < 2.0:
		return steed
	return wild.call() if wild.is_valid() else null

func up_of(p: Vector3) -> float:
	return p.y - maxf(g.height(p.x, p.z), 0.0)

func tick(dt: float) -> void:
	dt = minf(dt, .05)
	var mv := Vector2(float(key(KEY_D)) - float(key(KEY_A)), float(key(KEY_W)) - float(key(KEY_S))) + Vector2(pad(JOY_AXIS_LEFT_X), -pad(JOY_AXIS_LEFT_Y)) + Vector2(auto.x, auto.y)
	mv = mv.limit_length(1.0)
	var up := float(key(KEY_SPACE) or (free and Input.is_joy_button_pressed(0, JOY_BUTTON_A))) - float(key(KEY_C) or key(KEY_CTRL) or (free and Input.is_joy_button_pressed(0, JOY_BUTTON_B))) + auto.z
	var run := (key(KEY_SHIFT) or pad(JOY_AXIS_TRIGGER_RIGHT) > .3 or auto.w > .5) and (runs or on != "foot")
	var act := key(KEY_E) or (free and Input.is_joy_button_pressed(0, JOY_BUTTON_Y))
	var call_ := key(KEY_Q) or (free and Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_UP))
	var j := Vector2(pad(JOY_AXIS_RIGHT_X), pad(JOY_AXIS_RIGHT_Y)) * dt * 2.4 * sens
	look = Vector2(wrapf(look.x - j.x, -PI, PI), clampf(look.y - j.y * (-1.0 if flip else 1.0), -1.35, 1.15))
	dragon.fire = on != "foot" and free and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or key(KEY_F) or pad(JOY_AXIS_TRIGGER_LEFT) > .4)
	var press_e := act and not _e
	var press_q := call_ and not _q
	_e = act
	_q = call_
	var spc := up > .5
	var hop := spc and not _sp
	_sp = spc
	var whistle := key(KEY_R) or (free and Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_DOWN))
	var press_r := whistle and not _r
	_r = whistle
	var fwd := Vector3(-sin(look.x), 0, -cos(look.x))
	var dir := (fwd * mv.y + fwd.cross(Vector3.UP) * mv.x).limit_length(1.0)
	match on:
		"fly":
			if auto.x != 0.0:
				look.x = wrapf(look.x - auto.x * dt * .8, -PI, PI)
			dragon.fly(dt, look, Vector3(mv.x, mv.y, up), run)
			eren.ride(dt, dragon)
			shake = maxf(shake, dragon.bump * 1.4)
			if dragon.mode == WDragon.GROUND:          # өзі жерге тиді
				on = "ride"
			elif press_e:
				if up_of(dragon.global_position) < 26.0 and g.height(dragon.global_position.x, dragon.global_position.z) > -1.0:
					on = "land"
				else:
					note.emit("Қону үшін жерге жақында")
		"land":
			var down := dragon.land_step(dt)
			eren.ride(dt, dragon)
			if down:
				on = "ride"
				shake = .5
		"ride":
			dragon.ground_step(dt, dir, run)
			eren.ride(dt, dragon)
			shake = maxf(shake, dragon.bump * 1.4)
			if dragon.mode == WDragon.FLY:             # жардан секірді не серпіліп көтерілді
				on = "fly"
				look.y = maxf(look.y, .16)
			elif up > .5:
				dragon.take_off()
			elif press_e:
				on = "foot"
				var s := Vector3(cos(dragon.yaw), 0, -sin(dragon.yaw)) * -2.6
				var q := dragon.global_position + s
				eren.global_position = Vector3(q.x, g.height(q.x, q.z), q.z)
				eren.vel = Vector3.ZERO
				eren.yaw = dragon.yaw
				eren.grounded = true
		"steed":
			steed.water = lake.call(steed.position) if lake.is_valid() else 0.0
			_mount = minf(_mount + dt / .75, 1.0)
			steed.drive(dt, dir if _mount >= 1.0 else Vector3.ZERO, run, hop and _mount >= 1.0, spc)
			eren.horse(dt, steed, steed.sp, _mount, _mount_at)
			shake = maxf(shake, steed.hit * .8)
			if not alone:
				dragon.ground_step(dt, Vector3.ZERO, false)
			if press_e and not bound and steed.sp < 3.0 and steed.on_ground and not steed.busy():
				on = "foot"
				var q := steed.global_position + steed.global_basis.x * -1.15
				eren.global_position = Vector3(q.x, eren.floor_at(q), q.z)
				eren.vel = Vector3.ZERO
				eren.yaw = steed.rotation.y
				eren.grounded = true
				_coming = false
		"foot":
			water = lake.call(eren.global_position) if lake.is_valid() else 0.0
			if bow_t > 0.0:
				bow_t -= dt
				dir = Vector3.ZERO
				up = 0.0
				if bow_t <= 0.0:
					eren.extra = Callable()
			eren.foot(dt, dir * slow, run and slow > .9, up > .5 and jumps, water)
			if steed:
				_steed_free(dt, press_r)
			if press_e and bow_t <= 0.0:
				var h := _horse()
				if h:
					if h != steed:
						tame.call(h)
					_mount_at = eren.global_transform
					_mount = 0.0
					on = "steed"
					look.y = minf(look.y, -.06)
					_camera(dt, run)
					return
			if alone:
				_camera(dt, run)
				return
			var d := dragon.global_position - eren.global_position
			var far := Vector2(d.x, d.z).length()
			if press_q and far > 9.0:
				_come(far)
			if dragon.mode == WDragon.FLY:
				dragon.fetch_step(dt, eren.global_position + Vector3(cos(eren.yaw), 0, -sin(eren.yaw)) * 5.5)
			else:
				dragon.ground_step(dt, Vector3.ZERO, false)
				if press_e and far < 7.5 and bow_t <= 0.0:
					on = "ride"
				elif press_e and bow_t <= 0.0 and shrine.is_valid():
					shrine.call()
	_camera(dt, run)

## Иесі түскен соң: тұрады, ысқырса (R) шауып келеді
func _steed_free(dt: float, press_r: bool) -> void:
	var to := eren.global_position - steed.global_position
	to.y = 0.0
	var far := to.length()
	if press_r and far > 5.0:
		_coming = true
		voice.emit("neigh")
		note.emit("Пырақ ысқырығыңды естіді")
		if far > 260.0:
			var a := look.x + PI + .4
			var p := eren.global_position + Vector3(-sin(a), 0, -cos(a)) * 90.0
			if g.height(p.x, p.z) > .5:
				steed.position = Vector3(p.x, g.height(p.x, p.z), p.z)
				steed.rotation.y = a + PI
				steed.hoof.plant()
	if _coming and far < 4.6:
		_coming = false
	steed.water = lake.call(steed.position) if lake.is_valid() else 0.0
	steed.drive(dt, to.normalized() * (.7 if far < 9.0 else 1.0) if _coming else Vector3.ZERO, _coming and far > 24.0)

## Бір тізерлеп, басын иеді
func kneel(yaw: float) -> void:
	bow_t = 4.6
	eren.vel = Vector3.ZERO
	eren.extra = func(dt: float):
		eren.yaw = lerp_angle(eren.yaw, yaw, 1.0 - exp(-dt * 6.0))
		var k := smoothstep(0.0, .8, 4.6 - bow_t) * smoothstep(0.0, .8, bow_t)
		eren.rig.sk.position.y -= .40 * k
		eren.rig.turn("thighL", 1.45 * k)
		eren.rig.turn("shinL", -1.50 * k)
		eren.rig.turn("thighR", -.10 * k)
		eren.rig.turn("shinR", -1.45 * k)
		eren.rig.turn("footR", -.5 * k)
		eren.rig.turn("spine", -.22 * k)
		eren.rig.turn("chest", -.26 * k)
		eren.rig.turn("neck", -.25 * k)
		eren.rig.turn("head", -.35 * k)
		eren.rig.turn("armL", .75 * k, 0, -.15)
		eren.rig.turn("foreL", .9 * k)

func _come(far: float) -> void:
	note.emit("Айдаһар ысқырығыңды естіді")
	if far > 420.0:
		var a := look.x + PI + .5
		var p := eren.global_position + Vector3(-sin(a), 0, -cos(a)) * 260.0
		dragon.put(Vector3(p.x, maxf(g.height(p.x, p.z), 0.0) + 90.0, p.z), a + PI, 30.0)
	elif dragon.mode == WDragon.GROUND:
		dragon.take_off()
		dragon.mode = WDragon.FLY

func _camera(dt: float, run: bool) -> void:
	var tgt: Vector3
	var dist: float
	var hi: float
	var side := 0.0
	var fov := 62.0
	if on == "foot":
		tgt = eren.global_position + Vector3(0, eye_h, 0)
		dist = reach
		hi = .12
		side = .62
		fov = 60.0 + eren.run_k * 5.0
		dist = lerpf(dist, minf(3.15, dist), melee)
		hi = lerpf(hi, -.10, melee)
		side = lerpf(side, .92, melee)
	elif on == "steed":
		var k := clampf(steed.sp / WSteed.TOP, 0, 1)
		_soft = lerpf(_soft, steed.position.y, 1.0 - exp(-dt * (7.0 if steed.on_ground else 12.0))) if _soft != 0.0 else steed.position.y          # тұяқтың соққысы камераны селкілдетпейді
		tgt = Vector3(steed.position.x, _soft + 1.85, steed.position.z) + steed.fwd() * .35
		dist = 5.3 + k * .7
		hi = .42
		side = .50
		fov = 60.0 + smoothstep(.45, 1.0, k) * 11.0
		_idle += dt
		if _idle > 1.1 and steed.sp > 2.0 and free:          # тышқан тыныш тұрса, камера ат бұрылған жаққа кешігіп ереді
			look.x = lerp_angle(look.x, steed.rotation.y, 1.0 - exp(-dt * 1.1 * smoothstep(1.1, 2.4, _idle)))
			look.y = lerpf(look.y, -.10 + steed.rotation.x * .35, 1.0 - exp(-dt * .9))
	elif on == "ride":
		tgt = dragon.global_position + Vector3(0, 1.6, 0)
		dist = 14.5
		hi = 2.2
	else:
		tgt = dragon.global_position + Vector3(0, 1.4, 0)
		dist = 16.5 + dragon.speed * .055
		hi = 3.4
		fov = 60.0 + clampf((dragon.speed - 36.0) / 70.0, 0, 1) * 22.0
	_dist = lerpf(_dist, dist, 1.0 - exp(-dt * 2.6))
	var b := Basis.from_euler(Vector3(look.y, look.x, 0))
	var z := smoothstep(0.0, 1.0, aim) if on == "foot" else 0.0
	var want := tgt + b * Vector3(lerpf(side, .56, z), lerpf(hi, .06, z), lerpf(_dist, 1.55, z))
	if _cam == Vector3.ZERO:
		_cam = want - tgt
	_cam = _cam.lerp(want - tgt, 1.0 - exp(-dt * (16.0 if on == "foot" else 9.0 if on == "steed" else 6.5)))
	var p := tgt + _cam
	var lo := maxf(g.height(p.x, p.z), water if on == "foot" else 0.0) + (.35 if on == "foot" else .5 if on == "steed" else 1.6)
	if low():
		var q := PhysicsRayQueryParameters3D.create(tgt, p, 1)
		var r := get_world_3d().direct_space_state.intersect_ray(q)
		if r:
			p = r.position + r.normal * .15
	p.y = maxf(p.y, lo)
	shake = lerpf(shake, 0.0, 1.0 - exp(-dt * 3.0))
	var s := shake + (.05 if on == "fly" and run else 0.0) + clampf((dragon.speed - 80.0) / 200.0, 0, .2) * float(on == "fly")
	if on == "steed":                      # шапқанда жер дірілі
		s += .035 * smoothstep(8.0, 15.0, steed.sp) * float(steed.on_ground)
	var t := Time.get_ticks_msec() * .001
	p += Vector3(sin(t * 31.0), sin(t * 37.0 + 1.0), sin(t * 29.0 + 2.0)) * s * .12
	cam.global_position = p
	cam.global_basis = b * Basis(Vector3.BACK, -dragon.bank * .14 if on == "fly" else 0.0)
	cam.fov = lerpf(cam.fov, lerpf(fov, 44.0, z), 1.0 - exp(-dt * (2.0 if z <= 0.0 else 12.0)))
