class_name WDragon extends Node3D
## Ереннің айдаһары: ұшады, қонады, жүреді, от шашады.
enum {FLY, GROUND}
var g: WGround
var rig: WRig
var body: Node3D                    # дененің қисаюы осында
var mode := FLY
var speed := 38.0
var yaw := 0.0
var pitch := 0.0
var bank := 0.0
var rate := Vector2.ZERO            # бұрылу жылдамдығы (yaw, pitch)
var phase := 0.0
var flap := 1.0
var fold := 0.0
var walk := 0.0
var step := 0.0
var jaw := 0.0
var fire := false
var mounted := true
var rider: WEren
var _t := 0.0
var flames: GPUParticles3D
var lamp: OmniLight3D
var hot := 0.0
var limit := 1500.0
var bump := 0.0                     # бірдеңеге соғылды
var shut := {}                       # жиналған қанаттың қалпы

func setup(ground: WGround, kind := "hero") -> void:
	g = ground
	rig = WRig.new()
	body = Node3D.new()
	add_child(body)
	body.add_child(rig)
	rig.build("wyrm", "wyrm_0", WLook.wyrm(kind), "wyrm_1")
	shut = folded(rig)
	_flames()

## Қанатты жинау: иық артқа, білек алға, саусақтар дене бойымен артқа қарайды
static func folded(r: WRig, high := true) -> Dictionary:
	var w := {}
	for k in ["L", "R"]:
		var e := 1.0 if k == "L" else -1.0
		var out := Vector3(e, .25, 0)
		if r.id.has("h_arm" + k):                # дала айдаһарының артқы қанаты
			w["h_arm" + k] = [Vector3(e * .30, .34, .88), out]
			w["h_fore" + k] = [Vector3(e * .08, .14, -.98), out]
			w["h_thumb" + k] = [Vector3(e * .2, -.5, -.8), out]
			for i in 4:
				var h: String = "h_" + ["fa", "fb", "fc", "fd"][i]
				w[h + k] = [Vector3(e * (.08 - i * .03), -.12 - i * .10, .98 - i * .03), out]
				w[h + "2" + k] = [Vector3(e * (.01 - i * .04), -.18 - i * .13, .97 - i * .06), out]
		w["arm" + k] = [Vector3(e * .42, .50, .76), out]
		w["fore" + k] = [Vector3(e * .10, .26, -.96), out]
		w["thumb" + k] = [Vector3(e * .2, -.5, -.8), out]
		for i in 4:
			var n: String = ["fa", "fb", "fc", "fd"][i]
			w[n + k] = [Vector3(e * (.10 - i * .03), -.20 - i * .10, .97 - i * .03), out]
			w[n + "2" + k] = [Vector3(e * (.02 - i * .04), -.26 - i * .13, .96 - i * .06), out]
		if r.id.has("f_thigh" + k):              # төрт аяқты: қанаты қол емес, арқасында биік жиылады
			w["arm" + k] = [Vector3(e * .46, .62, .64), out]
			w["fore" + k] = [Vector3(e * .12, .30, -.95), out]
			if high:                             # ересегі: білезігі жотасынан биік, саусақтары желпуіштей артқа, төмен түседі
				w["arm" + k] = [Vector3(e * .58, .72, .38), out]
				w["fore" + k] = [Vector3(e * .30, .62, -.72), out]
			for i in 4:
				var n: String = ["fa", "fb", "fc", "fd"][i]
				w[n + k] = [Vector3(e * (.12 - i * .04), -.02 - i * .13, .98 - i * .02), out]
				w[n + "2" + k] = [Vector3(e * (.02 - i * .05), -.10 - i * .15, .98 - i * .05), out]
				if high:
					w[n + k] = [Vector3(e * (.34 - i * .09), -.20 - i * .17, .92 - i * .09), out]
					w[n + "2" + k] = [Vector3(e * (.10 - i * .07), -.46 - i * .15, .86 - i * .10), out]
	return r.aim(w)

func _flames() -> void:
	flames = GPUParticles3D.new()
	flames.amount = 220
	flames.lifetime = 0.85
	flames.emitting = false
	flames.local_coords = false
	flames.visibility_aabb = AABB(Vector3(-60, -60, -60), Vector3(120, 120, 120))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, -.12, -1)
	pm.spread = 7.0
	pm.initial_velocity_min = 42.0
	pm.initial_velocity_max = 60.0
	pm.gravity = Vector3(0, 5, 0)
	pm.damping_min = 14.0
	pm.damping_max = 26.0
	pm.scale_min = 0.7
	pm.scale_max = 1.3
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	var sc := Curve.new()
	sc.add_point(Vector2(0, .12))
	sc.add_point(Vector2(.4, .75))
	sc.add_point(Vector2(1, 1))
	var ct := CurveTexture.new()
	ct.curve = sc
	pm.scale_curve = ct
	flames.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(4.2, 4.2)
	var m := ShaderMaterial.new()
	m.shader = load("res://world/flame.gdshader")
	q.material = m
	flames.draw_pass_1 = q
	add_child(flames)
	lamp = OmniLight3D.new()
	lamp.light_color = Color(1, .5, .2)
	lamp.light_energy = 0.0
	lamp.omni_range = 60.0
	add_child(lamp)

## Айдаһарды бір орынға қою. ground: жерде тұр
func put(p: Vector3, dir: float, v: float, ground := false) -> void:
	mode = GROUND if ground else FLY
	global_position = p + Vector3(0, 2.42, 0) if ground else p
	yaw = dir
	pitch = 0.0
	bank = 0.0
	speed = v
	rate = Vector2.ZERO

## Ерен отыратын жер
func saddle() -> Transform3D:
	var t := rig.at("chest")
	var b := t.basis.orthonormalized()
	return Transform3D(b, t * Vector3(0, .80, -.32) - b.y * 0.90)

func burning() -> bool:
	return flames.emitting

## Мәзір ашылғанда қатып тұру (физикалық айдаһарға керек)
func hold(_on: bool) -> void:
	pass

## Осы кадрда шыққан дыбыстар: [аты, жиілігі]
func heard() -> Array:
	return []

func take_off() -> void:
	mode = FLY
	speed = 16.0
	flap = 1.0
	global_position.y += .6

## Қону: жерге тигенде true
func land_step(dt: float) -> bool:
	var p := global_position
	var h := maxf(g.height(p.x, p.z), -1.0) + 2.42
	speed = lerpf(speed, 0.0, 1.0 - exp(-dt * 1.7))
	flap = lerpf(flap, 1.0, 1.0 - exp(-dt * 3.0))
	fold = lerpf(fold, 0.0, 1.0 - exp(-dt * 3.0))
	pitch = lerpf(pitch, .42 if p.y > h + 2.0 else .1, 1.0 - exp(-dt * 2.5))
	bank = lerpf(bank, 0.0, 1.0 - exp(-dt * 3.0))
	rate = rate.lerp(Vector2.ZERO, 1.0 - exp(-dt * 3.0))
	p += Vector3(-sin(yaw), 0, -cos(yaw)) * speed * dt
	p.y = move_toward(p.y, h, dt * clampf((p.y - h) * 1.1 + 1.2, 1.2, 11.0))
	global_position = p
	rotation = Vector3(0, yaw, 0)
	body.rotation = Vector3(pitch, 0, bank)
	_pose_fly(dt)
	if p.y < h + .15:
		mode = GROUND
		speed = 2.0
		return true
	return false

## Ысқырыққа ұшып келу: t қонатын жері
func fetch_step(dt: float, t: Vector3) -> void:
	var d := t - global_position
	var f := Vector2(d.x, d.z).length()
	if f > 26.0:
		fly(dt, Vector2(atan2(-d.x, -d.z), clampf((d.y + 12.0 + f * .16) / maxf(f, 1.0), -.7, .6)), Vector3(0, -.2 if f < 90.0 else .6, 0), f > 150.0)
		return
	var h := g.height(t.x, t.z) + 2.42
	var p := global_position.move_toward(Vector3(t.x, h if f < 2.0 else maxf(global_position.y - dt * 3.0, h + f * .35), t.z), dt * clampf(f * .7 + 3.0, 3.0, 15.0))
	global_position = p
	speed = lerpf(speed, 6.0, dt)
	flap = 1.0
	fold = 0.0
	pitch = lerpf(pitch, .35, dt * 2.0)
	bank = lerpf(bank, 0.0, dt * 2.0)
	rotation = Vector3(0, yaw, 0)
	body.rotation = Vector3(pitch, 0, bank)
	_pose_fly(dt)
	if f < 1.0 and p.y < h + .2:
		mode = GROUND

## Суретке түсіру үшін қатып тұрған қалпы
func still(p: Vector3, dir: float, air: bool, ph := 0.0) -> void:
	put(p, dir, 45.0 if air else 0.0, not air)
	if air:
		phase = ph
		flap = 1.0
		bank = .35
		body.rotation = Vector3(.05, 0, .35)
		rotation = Vector3(0, yaw, 0)
		for i in 3:
			_pose_fly(1.0 if i == 0 else 0.0)
		phase = ph
		_pose_fly(0.0)
		rig.flush(1.0)
	else:
		for i in 60:
			ground_step(.1, Vector3.ZERO, false)

func mouth() -> Vector3:
	return rig.at("head") * Vector3(0, -.25, -1.35)

## Ұшу. want: қарайтын бағыт (yaw, pitch); inp: x бүйір, y алға/артқа, z жоғары/төмен
func fly(dt: float, want: Vector2, inp: Vector3, boost: bool) -> void:
	var dy := wrapf(want.x - yaw + inp.x * -1.1, -PI, PI)
	var dp := clampf(want.y + inp.z * 0.75, -1.25, 1.05) - pitch
	var agile := lerpf(1.5, 0.85, clampf(speed / 90.0, 0, 1))
	rate.x = lerpf(rate.x, clampf(dy * 1.9, -1.0, 1.0) * agile, 1.0 - exp(-dt * 3.2))
	rate.y = lerpf(rate.y, clampf(dp * 2.2, -1.0, 1.0) * agile * .8, 1.0 - exp(-dt * 3.5))
	yaw = wrapf(yaw + rate.x * dt, -PI, PI)
	pitch = clampf(pitch + rate.y * dt, -1.25, 1.05)
	var cruise := 40.0 + (34.0 if boost else 0.0) + (inp.y * 14.0 if inp.y > 0 else inp.y * 26.0)
	var want_v := maxf(cruise - sin(pitch) * 34.0, 9.0)
	speed = lerpf(speed, want_v, 1.0 - exp(-dt * (0.9 if want_v > speed else 0.5)))
	bank = lerpf(bank, clampf(rate.x * 1.05, -1.05, 1.05), 1.0 - exp(-dt * 3.0))
	var d := Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
	var p := global_position + d * speed * dt
	bump = lerpf(bump, 0.0, 1.0 - exp(-dt * 4.0))
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, p + d * 6.5, 1))
	if hit:                                     # қабырға, мұнара, жартас бағана: бойымен сырғып өтеді
		var n: Vector3 = hit.normal
		if n.dot(d) > 0.0:
			n = -n
		p = global_position + (d - n * d.dot(n)) * speed * dt * .7 + n * dt * 9.0
		if speed > 24.0:
			bump = 1.0
		speed = lerpf(speed, 13.0, 1.0 - exp(-dt * 3.0))
		pitch = lerpf(pitch, .55, 1.0 - exp(-dt * 2.0))
	var lo := maxf(g.height(p.x, p.z), 0.0)
	var ahead := p + d * speed * 0.5
	lo = maxf(lo, maxf(g.height(ahead.x, ahead.z), 0.0) - 6.0)
	if p.y < lo + 4.2:                          # жерге соғылмай, сырғып өтеді
		p.y = lerpf(p.y, lo + 4.2, 1.0 - exp(-dt * 9.0))
		p.y = maxf(p.y, maxf(g.height(p.x, p.z), 0.0) + 2.7)
		pitch = lerpf(pitch, maxf(pitch, 0.12), 1.0 - exp(-dt * 4.0))
	if p.y > limit:
		p.y = lerpf(p.y, limit, 1.0 - exp(-dt * 2.0))
		pitch = lerpf(pitch, minf(pitch, 0.0), 1.0 - exp(-dt * 2.0))
	p.x = clampf(p.x, -17200.0, 17200.0)
	p.z = clampf(p.z, -8700.0, 8700.0)
	global_position = p
	var climb := clampf(pitch * 1.6 + 0.12, 0.0, 1.0)
	var need := clampf(climb + (0.75 if boost else 0.0) + clampf((want_v - speed) / 22.0, 0, 1) + clampf((24.0 - speed) / 14.0, 0, 1), 0.0, 1.0)
	var pulse := smoothstep(0.55, 0.8, sin(_t * 0.52) * .5 + .5) * 0.6
	flap = lerpf(flap, maxf(need, pulse), 1.0 - exp(-dt * 1.8))
	fold = lerpf(fold, clampf((-pitch - .35) * 1.3, 0.0, 0.72), 1.0 - exp(-dt * 2.4))
	body.rotation = Vector3(pitch, 0, 0)
	rotation = Vector3(0, yaw, 0)
	body.rotation.z = bank
	_pose_fly(dt)

func _pose_fly(dt: float) -> void:
	_t += dt
	phase += dt * TAU * lerpf(0.55, 0.92 + clampf((26.0 - speed) / 40.0, 0, .5), flap)
	var a := maxf(flap, 0.05) * (1.0 - fold * .8)
	var s := sin(phase)
	var c := cos(phase)
	body.position.y = -a * 0.55 * sin(phase - 0.25)
	for k in ["L", "R"]:
		var e := 1.0 if k == "L" else -1.0
		var gust := sin(_t * 2.3 + e) * .02 + sin(_t * 5.1 + e * 2.0) * .010
		rig.turn("arm" + k, a * .22 * c, e * (a * .16 * c - fold * .85), e * (a * .60 * s + .10 + gust - fold * .10 + bank * e * .10))
		rig.turn("fore" + k, 0, e * (-a * .30 * maxf(0.0, c) + fold * 1.15), e * (a * .42 * sin(phase - .75) - .04 + gust))
		for i in 4:
			var n: String = ["fa", "fb", "fc", "fd"][i]
			rig.turn(n + k, 0, e * (a * .10 * c * i - fold * (.55 + i * .30)), e * (a * .30 * sin(phase - 1.25 - i * .12) + .02))
			rig.turn(n + "2" + k, 0, e * -fold * .25, e * (a * .26 * sin(phase - 1.75 - i * .12) - .05))
		rig.turn("thumb" + k)
		rig.turn("thigh" + k, 0.95 + .05 * s, 0, e * -.08)
		rig.turn("shin" + k, -.30)
		rig.turn("foot" + k, 1.05)
		rig.turn("toe" + k, .75)
	rig.turn("spine", a * .035 * s)
	rig.turn("chest", a * -.05 * s)
	_neck(-pitch * .45, a)
	for i in 7:
		rig.turn("tail%d" % i, .02 - rate.y * .07 + sin(_t * 1.25 - i * .55) * .035 + a * .03 * sin(phase - i * .5), rate.x * -.11 + sin(_t * .8 - i * .5) * .03, 0)
	_mouth(dt)
	rig.flush(1.0 - exp(-dt * 14.0))
	(rig.mats.web as ShaderMaterial).set_shader_parameter("flutter", clampf((speed - 40.0) / 50.0, .15, 1.0))

func _neck(lift: float, a: float) -> void:
	for i in 5:
		rig.turn("neck%d" % i, lift * .20 + rate.y * .06 - a * .02 * sin(phase - i * .3) + (.10 if i < 2 else -.08), rate.x * .13 + sin(_t * .37 + i * .3) * .012, 0)
	rig.turn("head", lift * .15 - .02 + rate.y * .08, rate.x * .16, -bank * .35)

func _mouth(dt: float) -> void:
	hot = lerpf(hot, 1.0 if fire else 0.0, 1.0 - exp(-dt * 10.0))
	jaw = lerpf(jaw, .62 if fire else maxf(0.0, sin(_t * .21) - .93) * 4.0, 1.0 - exp(-dt * 9.0))
	rig.turn("jaw", jaw)
	flames.emitting = fire
	var h := rig.at("head")
	flames.global_transform = Transform3D(h.basis.orthonormalized(), mouth())
	lamp.global_position = mouth() + h.basis * Vector3(0, 0, -9)
	lamp.light_energy = hot * (9.0 + sin(_t * 47.0) * 1.6)

## Жерде: want_dir қай жаққа жүреді (нөл болса тұрады)
func ground_step(dt: float, dir: Vector3, run: bool) -> void:
	_t += dt
	var v := dir.length()
	if v > .05:
		var ty := atan2(-dir.x, -dir.z)
		rate.x = lerpf(rate.x, clampf(wrapf(ty - yaw, -PI, PI) * 2.0, -1.3, 1.3), 1.0 - exp(-dt * 5.0))
	else:
		rate.x = lerpf(rate.x, 0.0, 1.0 - exp(-dt * 6.0))
	yaw = wrapf(yaw + rate.x * dt, -PI, PI)
	speed = lerpf(speed, (9.5 if run else 4.2) * minf(v, 1.0), 1.0 - exp(-dt * 3.0))
	var p := global_position + Vector3(-sin(yaw), 0, -cos(yaw)) * speed * dt
	var h := g.height(p.x, p.z)
	if h < -1.2:
		p = global_position
		h = g.height(p.x, p.z)
	p.y = lerpf(global_position.y, maxf(h, -1.0) + 2.42, 1.0 - exp(-dt * 12.0))
	global_position = p
	var n := g.normal(p.x, p.z, 5.0)
	var f := Vector3(-sin(yaw), 0, -cos(yaw))
	var r := f.cross(Vector3.UP)
	rotation = Vector3(0, yaw, 0)
	pitch = lerpf(pitch, asin(clampf(-n.dot(f), -1, 1)) * .8 + .04, 1.0 - exp(-dt * 5.0))
	bank = lerpf(bank, asin(clampf(n.dot(r), -1, 1)) * -.8, 1.0 - exp(-dt * 5.0))
	body.rotation = Vector3(pitch, 0, bank)
	fold = lerpf(fold, 1.0, 1.0 - exp(-dt * 2.2))
	flap = lerpf(flap, 0.0, 1.0 - exp(-dt * 3.0))
	walk = lerpf(walk, clampf(speed / 4.0, 0, 1), 1.0 - exp(-dt * 6.0))
	step += dt * (1.6 + speed * .62)
	_pose_ground(dt)

func _pose_ground(dt: float) -> void:
	var br := sin(_t * 1.15)
	body.position.y = lerpf(body.position.y, .05 * br + absf(sin(step)) * .12 * walk, 1.0 - exp(-dt * 10.0))
	for k in ["L", "R"]:
		var e := 1.0 if k == "L" else -1.0
		var st := step + (0.0 if k == "L" else PI)
		rig.turn("thigh" + k, sin(st) * .42 * walk, 0, 0)
		rig.turn("shin" + k, (-.10 - maxf(0.0, cos(st)) * .75) * walk, 0, 0)
		rig.turn("foot" + k, (sin(st + .6) * -.25 + maxf(0.0, cos(st)) * .6) * walk, 0, 0)
		rig.turn("toe" + k, maxf(0.0, -sin(st)) * .4 * walk, 0, 0)
	for b in shut:
		rig.pose[b] = shut[b] * Quaternion(Vector3.BACK, br * .012 * (1.0 if b.ends_with("L") else -1.0)) if b.begins_with("arm") else shut[b]
	rig.turn("spine", .02 * br, sin(step) * .05 * walk, 0)
	rig.turn("chest", -.03 * br, 0, 0)
	for i in 5:
		rig.turn("neck%d" % i, .11 - i * .055 + br * .012 + sin(step * 2.0 - i * .5) * .02 * walk, rate.x * .10 + sin(_t * .23) * .10 + sin(_t * .11 + 2.0) * .06, 0)
	rig.turn("head", -.18 + br * .02, rate.x * .12 + sin(_t * .23 + .4) * .18, sin(_t * .17) * .06)
	for i in 7:
		rig.turn("tail%d" % i, .02 + sin(_t * .7 - i * .5) * .02 - (.05 if i > 2 else -.03), sin(_t * .55 - i * .45) * .10 + rate.x * -.12, 0)
	_mouth(dt)
	rig.flush(1.0 - exp(-dt * 7.0))
