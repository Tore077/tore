class_name WPlayer extends Node3D
## Басқару мен камера. Тышқан қарайды, айдаһар сол жаққа бұрылады.
signal note(text: String)
var g: WGround
var dragon := WDragon.new()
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

func setup(ground: WGround, camera: Camera3D) -> void:
	g = ground
	cam = camera
	add_child(dragon)
	dragon.setup(g)
	add_child(eren)
	eren.setup(g)

func place(x: float, z: float, up: float, yaw: float) -> void:
	on = "fly"
	dragon.mode = WDragon.FLY
	dragon.global_position = Vector3(x, maxf(g.height(x, z), 0.0) + up, z)
	dragon.yaw = yaw
	dragon.pitch = 0.0
	dragon.speed = 40.0
	dragon.rate = Vector2.ZERO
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
	dragon.mode = WDragon.GROUND
	dragon.global_position = Vector3(q.x, g.height(q.x, q.z) + 2.42, q.z)
	dragon.yaw = yaw + 2.4
	dragon.speed = 0.0
	dragon.pitch = 0.0
	dragon.bank = 0.0
	look = Vector2(yaw, -.06)
	_cam = Vector3.ZERO
	_dist = 4.0

func _unhandled_input(e: InputEvent) -> void:
	if not free:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var k := .0021 * sens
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
	return eren.global_position if on == "foot" else dragon.global_position

func heading() -> float:
	return eren.yaw if on == "foot" else dragon.yaw

func prompt() -> String:
	if on == "fly" and up_of(dragon.global_position) < 26.0 and g.height(dragon.global_position.x, dragon.global_position.z) > -1.0 and dragon.speed < 62.0:
		return "E   қону"
	if on == "ride":
		return "Бос орын   ұшу          E   түсу" if dragon.speed < 3.0 else ""
	if on == "foot":
		var d := dragon.global_position.distance_to(eren.global_position)
		return "E   айдаһарға міну" if d < 7.5 and dragon.mode == WDragon.GROUND else "Q   айдаһарды шақыру" if d > 60.0 and dragon.mode == WDragon.GROUND else ""
	return ""

func up_of(p: Vector3) -> float:
	return p.y - maxf(g.height(p.x, p.z), 0.0)

func tick(dt: float) -> void:
	dt = minf(dt, .05)
	var mv := Vector2(float(key(KEY_D)) - float(key(KEY_A)), float(key(KEY_W)) - float(key(KEY_S))) + Vector2(pad(JOY_AXIS_LEFT_X), -pad(JOY_AXIS_LEFT_Y)) + Vector2(auto.x, auto.y)
	mv = mv.limit_length(1.0)
	var up := float(key(KEY_SPACE) or (free and Input.is_joy_button_pressed(0, JOY_BUTTON_A))) - float(key(KEY_C) or key(KEY_CTRL) or (free and Input.is_joy_button_pressed(0, JOY_BUTTON_B))) + auto.z
	var run := key(KEY_SHIFT) or pad(JOY_AXIS_TRIGGER_RIGHT) > .3 or auto.w > .5
	var act := key(KEY_E) or (free and Input.is_joy_button_pressed(0, JOY_BUTTON_Y))
	var call_ := key(KEY_Q) or (free and Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_UP))
	var j := Vector2(pad(JOY_AXIS_RIGHT_X), pad(JOY_AXIS_RIGHT_Y)) * dt * 2.4 * sens
	look = Vector2(wrapf(look.x - j.x, -PI, PI), clampf(look.y - j.y * (-1.0 if flip else 1.0), -1.35, 1.15))
	dragon.fire = on != "foot" and free and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or key(KEY_F) or pad(JOY_AXIS_TRIGGER_LEFT) > .4)
	var press_e := act and not _e
	var press_q := call_ and not _q
	_e = act
	_q = call_
	var fwd := Vector3(-sin(look.x), 0, -cos(look.x))
	var dir := (fwd * mv.y + fwd.cross(Vector3.UP) * mv.x).limit_length(1.0)
	match on:
		"fly":
			if auto.x != 0.0:
				look.x = wrapf(look.x - auto.x * dt * .8, -PI, PI)
			dragon.fly(dt, look, Vector3(mv.x, mv.y, up), run)
			eren.ride(dt, dragon)
			shake = maxf(shake, dragon.bump * 1.4)
			if press_e:
				if up_of(dragon.global_position) < 26.0 and g.height(dragon.global_position.x, dragon.global_position.z) > -1.0:
					on = "land"
				else:
					note.emit("Қону үшін жерге жақында")
		"land":
			var p := dragon.global_position
			var h := maxf(g.height(p.x, p.z), -1.0) + 2.42
			dragon.speed = lerpf(dragon.speed, 0.0, 1.0 - exp(-dt * 1.7))
			dragon.flap = lerpf(dragon.flap, 1.0, 1.0 - exp(-dt * 3.0))
			dragon.fold = lerpf(dragon.fold, 0.0, 1.0 - exp(-dt * 3.0))
			dragon.pitch = lerpf(dragon.pitch, .42 if p.y > h + 2.0 else .1, 1.0 - exp(-dt * 2.5))
			dragon.bank = lerpf(dragon.bank, 0.0, 1.0 - exp(-dt * 3.0))
			dragon.rate = dragon.rate.lerp(Vector2.ZERO, 1.0 - exp(-dt * 3.0))
			p += Vector3(-sin(dragon.yaw), 0, -cos(dragon.yaw)) * dragon.speed * dt
			p.y = move_toward(p.y, h, dt * clampf((p.y - h) * 1.1 + 1.2, 1.2, 11.0))
			dragon.global_position = p
			dragon.rotation = Vector3(0, dragon.yaw, 0)
			dragon.body.rotation = Vector3(dragon.pitch, 0, dragon.bank)
			dragon._pose_fly(dt)
			eren.ride(dt, dragon)
			if p.y < h + .15:
				on = "ride"
				dragon.mode = WDragon.GROUND
				dragon.speed = 2.0
				shake = .5
		"ride":
			dragon.ground_step(dt, dir, run)
			eren.ride(dt, dragon)
			if up > .5:
				_take_off()
			elif press_e:
				on = "foot"
				var s := Vector3(cos(dragon.yaw), 0, -sin(dragon.yaw)) * -2.6
				var q := dragon.global_position + s
				eren.global_position = Vector3(q.x, g.height(q.x, q.z), q.z)
				eren.vel = Vector3.ZERO
				eren.yaw = dragon.yaw
				eren.grounded = true
		"foot":
			water = lake.call(eren.global_position) if lake.is_valid() else 0.0
			eren.foot(dt, dir, run, up > .5, water)
			var d := dragon.global_position - eren.global_position
			var far := Vector2(d.x, d.z).length()
			if press_q and far > 9.0:
				_come(far)
			if dragon.mode == WDragon.FLY:
				_fetch(dt)
			else:
				dragon.ground_step(dt, Vector3.ZERO, false)
				if press_e and far < 7.5:
					on = "ride"
	_camera(dt, run)

func _take_off() -> void:
	on = "fly"
	dragon.mode = WDragon.FLY
	dragon.speed = 16.0
	dragon.flap = 1.0
	dragon.global_position.y += .6
	look.y = maxf(look.y, .28)
	shake = .35

func _come(far: float) -> void:
	note.emit("Айдаһар ысқырығыңды естіді")
	if dragon.mode == WDragon.GROUND:
		dragon.mode = WDragon.FLY
		dragon.speed = 14.0
	if far > 420.0:
		var a := look.x + PI + .5
		var p := eren.global_position + Vector3(-sin(a), 0, -cos(a)) * 260.0
		dragon.global_position = Vector3(p.x, maxf(g.height(p.x, p.z), 0.0) + 90.0, p.z)

func _fetch(dt: float) -> void:
	var t := eren.global_position + Vector3(cos(eren.yaw), 0, -sin(eren.yaw)) * 5.5
	var d := t - dragon.global_position
	var f := Vector2(d.x, d.z).length()
	if f > 26.0:
		dragon.fly(dt, Vector2(atan2(-d.x, -d.z), clampf((d.y + 12.0 + f * .16) / maxf(f, 1.0), -.7, .6)), Vector3(0, -.2 if f < 90.0 else .6, 0), f > 150.0)
	else:
		var h := g.height(t.x, t.z) + 2.42
		var p := dragon.global_position.move_toward(Vector3(t.x, h if f < 2.0 else maxf(dragon.global_position.y - dt * 3.0, h + f * .35), t.z), dt * clampf(f * .7 + 3.0, 3.0, 15.0))
		dragon.global_position = p
		dragon.speed = lerpf(dragon.speed, 6.0, dt)
		dragon.flap = 1.0
		dragon.fold = 0.0
		dragon.pitch = lerpf(dragon.pitch, .35, dt * 2.0)
		dragon.bank = lerpf(dragon.bank, 0.0, dt * 2.0)
		dragon.rotation = Vector3(0, dragon.yaw, 0)
		dragon.body.rotation = Vector3(dragon.pitch, 0, dragon.bank)
		dragon._pose_fly(dt)
		if f < 1.0 and p.y < h + .2:
			dragon.mode = WDragon.GROUND

func _camera(dt: float, run: bool) -> void:
	var tgt: Vector3
	var dist: float
	var hi: float
	var side := 0.0
	var fov := 62.0
	if on == "foot":
		tgt = eren.global_position + Vector3(0, 1.62, 0)
		dist = 4.0
		hi = .12
		side = .62
		fov = 60.0 + eren.run_k * 5.0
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
	var want := tgt + b * Vector3(side, hi, _dist)
	if _cam == Vector3.ZERO:
		_cam = want - tgt
	_cam = _cam.lerp(want - tgt, 1.0 - exp(-dt * (16.0 if on == "foot" else 6.5)))
	var p := tgt + _cam
	var lo := maxf(g.height(p.x, p.z), water if on == "foot" else 0.0) + (.35 if on == "foot" else 1.6)
	if on == "foot":
		var q := PhysicsRayQueryParameters3D.create(tgt, p, 1)
		var r := get_world_3d().direct_space_state.intersect_ray(q)
		if r:
			p = r.position + r.normal * .15
	p.y = maxf(p.y, lo)
	shake = lerpf(shake, 0.0, 1.0 - exp(-dt * 3.0))
	var s := shake + (.05 if on == "fly" and run else 0.0) + clampf((dragon.speed - 80.0) / 200.0, 0, .2) * float(on == "fly")
	var t := Time.get_ticks_msec() * .001
	p += Vector3(sin(t * 31.0), sin(t * 37.0 + 1.0), sin(t * 29.0 + 2.0)) * s * .12
	cam.global_position = p
	cam.global_basis = b * Basis(Vector3.BACK, -dragon.bank * .14 if on == "fly" else 0.0)
	cam.fov = lerpf(cam.fov, fov, 1.0 - exp(-dt * 2.0))
