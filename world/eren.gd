class_name WEren extends Node3D
## Ерен: айдаһар үстінде отырады, жерде жүреді, секіреді, жүзеді.
const CALM := {qyrau = Vector3(.16, 0, 0), tuime = Vector3(.12, 0, 0), kid = Vector3(.10, 0, 0)}          # үндемей тұрғандағы түрі: жымиған, мұңды, қабағы түюлі
var g: WGround
var rig := WRig.new()
var vel := Vector3.ZERO
var yaw := 0.0
var riding := true
var grounded := true
var swim := false
var ph := 0.0
var run_k := 0.0
var sink := 0.0                      # жүргенде дененің көтеріліп түсуі
var leg := Vector2(.42, .42)         # сан мен балтырдың ұзындығы
var _t := 0.0
var extra := Callable()              # сюжет: садақ, қол созу, жату сияқты қосымша қалып
var quick := false                  # қалып бірден ауысады: балға лезде түседі
var talk := Callable()               # сюжет: сөйлеу мен тыңдау (world/speech.gd)
var face = null                      # осы бұрышқа қарап тұрып жүреді (нысанаға алғанда): артқа, жанына қадам
var _side := 0.0
var mind := {}                       # сол сөйлеудің есте сақтағаны
var body := ""                       # people.json ішіндегі аты

func setup(ground: WGround, who := "eren") -> void:
	g = ground
	add_to_group("adam")
	wear(who)

## Денесін ауыстыру: бала Ерен, гоблин, серіктері (people.json ішіндегі аттар)
func wear(who: String) -> void:
	body = who
	if rig.get_child_count():
		rig.queue_free()
		rig = WRig.new()
	add_child(rig)
	rig.calm = CALM.get(who, Vector3.ZERO)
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
		top = cloak.get("top", top)          # Гүлімайдың шапаны белінен басталады
		m.cape = WLook.other("cape", {tone = c.call("tone"), lining = c.call("lining"), trim = c.call("trim"), top = top, line = float(cloak.get("line", 0))})
		for k in ["braid", "tuft", "tie"]:
			if m.has(k):
				(m[k] as ShaderMaterial).set_shader_parameter("sway", 1.0)
				(m[k] as ShaderMaterial).set_shader_parameter("top", top)
	if info.mats.get("tail", {}).has("sway"):          # ұзын құйрықты шаш желмен қозғалады
		(m.tail as ShaderMaterial).set_shader_parameter("sway", 1.0)
		(m.tail as ShaderMaterial).set_shader_parameter("top", info.mats.tail.sway)
	rig.build("people", who, m)
	rig.mesh.layers = 9                  # 8: камерадан түсетін әлсіз жарық тек адамдарға түседі (WWorld._back)
	leg = Vector2(rig.rest.thighL.distance_to(rig.rest.shinL), rig.rest.shinL.distance_to(rig.rest.footL))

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
	finish(dt, 12.0)
	_blow(gust)

## Пырақтың үстінде: желісте үзеңгісіз-ақ бір көтеріліп, бір отырады; шапқанда жалға еңкейіп, жамбасын көтереді; қолы жалда
func horse(dt: float, s: WBeast, v: float, mount := 1.0, from := Transform3D()) -> void:
	_t += dt
	var h := s.hoof
	var k := clampf(v / WSteed.TOP, 0, 1)
	var run := clampf(h.gait - 1.0, 0, 2) * .5 * h.w
	var post := clampf(1.0 - absf(h.gait - 1.0), 0, 1) * h.w * maxf(0.0, sin(TAU * h.ph)) * .055
	var at := s.seat()
	var up := at.basis.y
	var air := h.air
	var lift := post + run * .055 + air * .05 - h.dip * .5
	var rear := smoothstep(0.0, 1.0, h.rear)
	at.basis = at.basis * Basis(Vector3.RIGHT, -rear * .30)
	at.origin += up * (lift + .115) - at.basis.y * rig.rest.hips.y
	if mount < 1.0:
		var e := smoothstep(0.0, 1.0, mount)
		at = from.interpolate_with(at, e)
		at.origin.y += sin(PI * e) * .30
	global_transform = at
	rig.sk.position = Vector3.ZERO
	var back: float = h._body.x + h._body.z * .5                     # дененің тербелісін белімен жұтады
	var bow := .10 + run * .44 + k * .10 + air * .12 + rear * .30
	rig.turn("hips", -bow * .45 - back * .5)
	rig.turn("spine", -bow * .35 - back * .25, h.turn * .05, -s.rotation.z * .25)
	rig.turn("chest", -bow * .30 - back * .15 + sin(_t * 1.5) * .010, h.turn * .06, -s.rotation.z * .20)
	rig.turn("neck", bow * .55 + back * .4, h.turn * .06)
	rig.turn("head", bow * .42 + back * .3 + sin(_t * .4) * .03, h.turn * .12 + sin(_t * .31) * .10 * (1.0 - k))
	for q in ["L", "R"]:
		var e := 1.0 if q == "L" else -1.0
		rig.turn("thigh" + q, .98 + bow * .45 - lift * 1.6 + back * .5, e * -.30, e * .52)
		rig.turn("shin" + q, -1.10 - run * .22 + lift * 2.4, 0, e * -.20)
		rig.turn("foot" + q, .16 - lift * .8)
		var nk: Transform3D = s.rig.at("neck")
		var crest: Vector3 = nk * (Vector3(e * .075, 2.02, -.62) - s.rig.rest.neck)
		var ch: Transform3D = rig.sk.global_transform * rig.sk.get_bone_global_pose(rig.id.chest) * Transform3D(Basis(), rig.rest.chest).affine_inverse()
		rig.reach(q, ch.affine_inverse() * crest, 0.0, Vector3(.55, -1, .55))
		rig.curl(q, .9)
	finish(dt, 34.0)
	_blow(clampf(.05 + k * .9 + air * .2, .05, 1.0))

## Қалып дайын болған соң: сөйлеуі, көзі, беті
func finish(dt: float, rate: float) -> void:
	if talk.is_valid():
		talk.call(dt)
	rig.ease_hands()
	rig.flush(1.0 - exp(-dt * rate))
	rig.blink(dt)

func _blow(k: float) -> void:
	for n in ["cape", "braid", "tuft", "tie", "tail"]:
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
	if face != null:
		yaw = lerp_angle(yaw, float(face), 1.0 - exp(-dt * 20.0))
	elif dir.length() > .05:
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
	var w := clampf(v / 1.45, 0, 1.25)
	var back := 1.0
	var side := 0.0
	if face != null and v > .3:
		side = wrapf(atan2(-vel.x, -vel.z) - yaw, -PI, PI)
		if absf(side) > PI * .58:
			back = -1.0
			side = wrapf(side + PI, -PI, PI)
	_side = lerp_angle(_side, side, 1.0 - exp(-dt * 10.0))
	if v > .1:
		ph += back * dt * TAU * v / (WRig.stride(leg.x, leg.y, run_k) * w)
	var br := sin(_t * 1.5)
	var go := WRig.step(ph / TAU, run_k, w)
	for b in go:
		rig.pose[b] = go[b]
	w = minf(w, 1.0)
	for s in ["L", "R"]:
		var e := 1.0 if s == "L" else -1.0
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
			rig.pose["arm" + s].z += e * br * .008
	rig.pose.spine.x += br * .008
	rig.pose.chest.x += br * .012
	rig.pose.head.y += sin(_t * .43) * .16 * (1.0 - w)
	var lift := WRig.pin(go, rig.rest, rig.tip) if grounded and not swim else 0.0
	if run_k > 0.0:                        # жүгіргенде екі аяғы да жерден үзілетін сәт бар
		lift = lerpf(lift, maxf(lift, -.005 - cos(2.0 * ph - 1.5) * .045), run_k)
	sink = lerpf(sink, lift, 1.0 - exp(-dt * 30.0))
	rig.sk.position.y = sink
	if absf(_side) > .01:                  # жамбасы жүрген жағына, кеудесі қараған жағына
		rig.pose.hips.y += _side * .75
		rig.pose.spine.y -= _side * .75
	if extra.is_valid():
		extra.call(dt)
	finish(dt, 70.0 if quick else lerpf(16.0, 30.0, w))
	quick = false
	_blow(clampf(v / 14.0 + (0.35 if not grounded else 0.0), 0.02, .6))
