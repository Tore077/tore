class_name WEren extends Node3D
## Ерен: айдаһар үстінде отырады, жерде жүреді, секіреді, жүзеді.
var g: WGround
var rig := WRig.new()
var vel := Vector3.ZERO
var yaw := 0.0
var riding := true
var grounded := true
var swim := false
var ph := 0.0
var run_k := 0.0
var _t := 0.0
var extra := Callable()              # сюжет: садақ, қол созу, жату сияқты қосымша қалып

func setup(ground: WGround, who := "eren") -> void:
	g = ground
	wear(who)

## Денесін ауыстыру: бала Ерен, гоблин, серіктері (people.json ішіндегі аттар)
func wear(who: String) -> void:
	if rig.get_child_count():
		rig.queue_free()
		rig = WRig.new()
	add_child(rig)
	var m := WLook.person(who)
	var info: Dictionary = WMesh.info("people")[who]
	var cloak: Dictionary = info.get("cloak", {})
	if not cloak.is_empty():
		var c := func(k: String) -> Color:
			var v: Array = cloak.get(k, cloak.tone)
			return Color(v[0], v[1], v[2])
		var top := 1.46
		for b in info.bones:
			if b.n == "neck":
				top = b.a[1] - .033
		m.cape = WLook.other("cape", {tone = c.call("tone"), lining = c.call("lining"), trim = c.call("trim"), top = top})
		for k in ["braid", "tuft", "tie"]:
			if m.has(k):
				(m[k] as ShaderMaterial).set_shader_parameter("sway", 1.0)
				(m[k] as ShaderMaterial).set_shader_parameter("top", top)
	rig.build("people", who, m)

func ride(dt: float, d: WDragon) -> void:
	var air := d.mode == WDragon.FLY
	astride(dt, d.saddle(), clampf(d.speed / 80.0, 0, 1) if air else 0.0, sin(d.phase - .8) * d.flap * .06, d.bank, d.rate.x, clampf(d.speed / 55.0, .08, 1.0) if air else .10)

## Үстінде отыру: айдаһар не пырақ
func astride(dt: float, at: Transform3D, v: float, bob: float, bank: float, turn: float, gust: float) -> void:
	_t += dt
	global_transform = at
	rig.turn("hips", -.10 - v * .30 + bob)
	rig.turn("spine", -.06 - v * .18 - bob * .5, 0, -bank * .10)
	rig.turn("chest", -.04 - v * .08)
	rig.turn("neck", .10 + v * .20)
	rig.turn("head", .10 + v * .24 + sin(_t * .4) * .03, turn * .35 + sin(_t * .31) * .08)
	for k in ["L", "R"]:
		var e := 1.0 if k == "L" else -1.0
		rig.turn("thigh" + k, 1.02 + v * .25, e * .25, e * .62)
		rig.turn("shin" + k, -1.35 - v * .25)
		rig.turn("foot" + k, .30)
		rig.turn("arm" + k, .72 + v * .35 + bob, e * -.10, e * -.05)
		rig.turn("fore" + k, .55 + sin(_t * 1.7 + e) * .03, 0, e * -.12)
		rig.turn("hand" + k, .1)
	rig.flush(1.0 - exp(-dt * 12.0))
	_blow(gust)

func _blow(k: float) -> void:
	for n in ["cape", "braid", "tuft", "tie"]:
		if rig.mats.has(n):
			(rig.mats[n] as ShaderMaterial).set_shader_parameter("gust", k)

func floor_at(p: Vector3) -> float:
	var h := g.height(p.x, p.z)
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.1, 0), p - Vector3(0, 3.0, 0), 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return maxf(h, r.position.y) if r else h

func wall(p: Vector3, m: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, .9, 0), p + Vector3(0, .9, 0) + m.normalized() * (m.length() + .38), 1)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()

## Жаяу. dir: көлденең бағыт (0..1), run: жүгіру, jump: секіру
func foot(dt: float, dir: Vector3, run: bool, jump: bool, water := 0.0) -> void:
	_t += dt
	var want := dir * (6.2 if run else 2.1)
	var p := global_position
	swim = water - g.height(p.x, p.z) > 1.35 and p.y < water - 1.0
	if swim:
		want = dir * (2.6 if run else 1.7)
	var k := 1.0 - exp(-dt * (9.0 if grounded else 1.6))
	vel.x = lerpf(vel.x, want.x, k)
	vel.z = lerpf(vel.z, want.z, k)
	if dir.length() > .05:
		yaw = lerp_angle(yaw, atan2(-dir.x, -dir.z), 1.0 - exp(-dt * 10.0))
	var n := g.normal(p.x, p.z, 1.5)
	if grounded and p.y - g.height(p.x, p.z) < .4 and n.y < .62 and Vector2(vel.x, vel.z).dot(Vector2(n.x, n.z)) < 0:      # тым тік беткейге шыға алмайды (баспалдақ пен көпірге қатысы жоқ)
		vel.x *= .25
		vel.z *= .25
	var mv := Vector3(vel.x, 0, vel.z) * dt
	if mv.length() > .001 and wall(p, mv):
		mv = Vector3.ZERO
		vel.x = 0
		vel.z = 0
	p += mv
	if swim:
		p.y = lerpf(p.y, water - 1.42 + sin(_t * 1.6) * .05, 1.0 - exp(-dt * 4.0))
		vel.y = 0
		grounded = true
	else:
		var f := floor_at(p)
		if grounded and jump:
			vel.y = 5.4
			grounded = false
		if grounded:
			if f < p.y - .75:
				grounded = false
				vel.y = 0
			else:
				p.y = lerpf(p.y, f, 1.0 - exp(-dt * 18.0))
		else:
			vel.y -= 14.0 * dt
			p.y += vel.y * dt
			if p.y <= f:
				p.y = f
				grounded = true
				vel.y = 0
	global_position = p
	rotation = Vector3(0, yaw, 0)
	var v := Vector2(vel.x, vel.z).length()
	run_k = lerpf(run_k, smoothstep(2.4, 5.4, v), 1.0 - exp(-dt * 8.0))
	ph += dt * (v * lerpf(2.55, 1.62, run_k) if v > .1 else 0.0)
	var w := clampf(v / 1.6, 0, 1)
	var br := sin(_t * 1.5)
	var a := lerpf(.52, .92, run_k) * w
	for s in ["L", "R"]:
		var e := 1.0 if s == "L" else -1.0
		var q := ph + (0.0 if s == "L" else PI)
		if swim:
			rig.turn("thigh" + s, .35 + sin(_t * 4.0 + e * 1.57) * .35)
			rig.turn("shin" + s, -.45)
			rig.turn("arm" + s, .9, 0, e * (.9 + sin(_t * 2.2) * .5))
			rig.turn("fore" + s, .5)
		elif not grounded:
			rig.turn("thigh" + s, .55 if s == "L" else -.15)
			rig.turn("shin" + s, -.75 if s == "L" else -.35)
			rig.turn("arm" + s, .3, 0, e * .55)
			rig.turn("fore" + s, .6)
		else:
			rig.turn("thigh" + s, sin(q) * a + run_k * .12, 0, e * .02)
			rig.turn("shin" + s, -(maxf(0.0, -sin(q + .95)) * lerpf(.75, 1.75, run_k) + .06) * w - .02)
			rig.turn("foot" + s, (sin(q + .3) * .22 - .05) * w)
			rig.turn("arm" + s, -sin(q) * a * .72 + .04, 0, e * (-.21 + run_k * .10 + br * .008))
			rig.turn("fore" + s, .16 + run_k * 1.05 + maxf(0.0, -sin(q)) * .25 * w)
	rig.turn("hips", -.02 - run_k * .10, sin(ph) * .08 * w, cos(ph) * .025 * w)
	rig.turn("spine", -.02 - run_k * .10 + br * .008, -sin(ph) * .06 * w)
	rig.turn("chest", br * .012 - .02, -sin(ph) * .06 * w)
	rig.turn("neck", .06 + run_k * .06)
	rig.turn("head", .04 + run_k * .08, sin(_t * .43) * .16 * (1.0 - w))
	rig.sk.position.y = absf(sin(ph)) * .045 * w * (1.0 + run_k) - .015 * w
	if extra.is_valid():
		extra.call(dt)
	rig.flush(1.0 - exp(-dt * 16.0))
	_blow(clampf(v / 14.0 + (0.35 if not grounded else 0.0), 0.02, .6))
