extends Node3D
## Пырақтың жүрісі: әлемсіз. Сандары: godot --headless --path . res://tests/steed.tscn
## Суреті: godot --path . res://tests/steed.tscn -- --out=/tmp/at --v=4.2 [--rate=.5] [--tilt=.2]: бір адымның сегіз сәті, бүйірінен
class Flat extends WGround:
	var k := 0.0
	func height(x: float, z: float) -> float: return 5.0 - z * k + (sin(x * .9) * .05 + sin(z * 1.1) * .06 if k != 0.0 else 0.0)
	func normal(x: float, z: float, d := 4.0) -> Vector3: return Vector3(height(x - d, z) - height(x + d, z), 2.0 * d, height(x, z - d) - height(x, z + d)).normalized()
var g := Flat.new()
var b: WBeast

func make(v: float, secs: float, rate := 0.0) -> Dictionary:
	b.position = Vector3(0, g.height(0, 0), 0); b.rotation = Vector3.ZERO
	for q in b.fold: b.rig.pose[q] = b.fold[q]
	b.rig.flush(1.0); b._shut()
	b.hoof.plant(); b.hoof.gait = 0.0
	var m := {slip = 0.0, slip_n = 0, pop = 0.0, who = "", fly = 0.0, n = 0, low = 9.0}
	var last := {}
	var sp := 0.0
	var dt := 1.0 / 60.0
	for i in int(secs * 60):
		sp = move_toward(sp, v, dt * 4.0)
		var settled := i > int((v / 4.0 + 1.0) * 60)
		b.rotation.y += rate * dt * smoothstep(0, 2, sp)
		b.position += Vector3(-sin(b.rotation.y), 0, -cos(b.rotation.y)) * sp * dt
		b.position.y = g.height(b.position.x, b.position.z)
		var n := g.normal(b.position.x, b.position.z, 1.2)
		b.rotation.x = asin(clampf(-n.dot(-b.basis.z), -1, 1)) * .8
		b.hoof.go(dt, sp, rate * smoothstep(0, 2, sp))
		b.rig.flush(1.0)
		if "--trace" in OS.get_cmdline_user_args() and v == 4.2 and rate != 0.0 and i > 150 and i < 178: print(i, " ph %.2f " % b.hoof.ph, b.hoof.feet.map(func(f): return "%s k%.2f u0 %.2f load %.2f" % ["fly" if f.fly else "on ", f.k, f.u0, f.load]))
		if not settled: last.clear()
		m.n += 1
		if settled:
			if "--why" in OS.get_cmdline_user_args() and b.hoof.slip > .05: print("   ", i, " ", b.hoof.worst)
			m.slip = maxf(m.slip, b.hoof.slip); m.slip_n += int(b.hoof.slip > .03)
			var up := 0
			for f in b.hoof.feet: up += int(f.fly)
			m.fly += float(up == 4)
		for k in b.rig.id:
			var q: Quaternion = b.rig.sk.get_bone_pose_rotation(b.rig.id[k])
			if last.has(k) and q.angle_to(last[k]) > m.pop: m.pop = q.angle_to(last[k]); m.who = k
			last[k] = q
	return m

func _ready() -> void:
	var o := {out = "", v = 4.2, rate = 0.0, tilt = 0.0, cam = "side", open = 0.0}
	for a in OS.get_cmdline_user_args():
		var s := a.trim_prefix("--").split("=")
		if s.size() == 2 and o.has(s[0]): o[s[0]] = float(s[1]) if o[s[0]] is float else s[1]
	b = WBeast.new(); add_child(b); b.setup(g, "pyraq", "", 1.0)
	if o.out == "":
		for q in [[0.0, 0, 0], [1.6, 0, 0], [1.6, .6, 0], [4.2, 0, 0], [4.2, .8, 0], [7.5, 0, 0], [7.5, -.7, 0], [13.0, 0, 0], [13.0, .45, 0], [16.0, 0, 0], [1.6, 0, .30], [4.2, 0, .25], [4.2, 0, -.30], [9.0, 0, .2], [13.0, 0, -.2]]:
			g.k = q[2]
			var m := make(q[0], 9.0, q[1])
			print("%5.1f м/с бұрылу %4.1f еңіс %5.2f: ауытқуы %.3f м (%d/%d кадр), секіруі %.2f рад %s, ауада %.0f%%" % [q[0], q[1], q[2], m.slip, m.slip_n, m.n, m.pop, m.who, 100.0 * m.fly / m.n])
		get_tree().quit(); return
	DirAccess.make_dir_recursive_absolute(o.out)
	g.k = o.tilt
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(.55, .66, .78); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(.62, .70, .80); e.environment.ambient_light_energy = .7; e.environment.tonemap_mode = Environment.TONE_MAPPER_ACES; add_child(e)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-42, 125, 0); s.light_energy = 1.7; s.shadow_enabled = true; add_child(s)
	var f := MeshInstance3D.new(); f.mesh = PlaneMesh.new(); f.mesh.size = Vector2(400, 400); f.position.y = 5; f.rotation.x = atan(o.tilt); var fm := StandardMaterial3D.new(); fm.albedo_color = Color(.30, .36, .18); f.material_override = fm; add_child(f)
	if "--studio" in OS.get_cmdline_user_args(): load("res://tests/people.gd")._studio(e.environment, s, fm, self); f.position.y = 4.995          # үш шам, қараңғы фон: терісін осында бағала
	var c := Camera3D.new(); c.fov = 30; add_child(c)
	make(o.v, maxf(4.0, o.v / 4.0 + 2.0), o.rate)
	var T := b.hoof.stride()
	for i in (8 if o.cam in ["side", "front", "back"] else 1):
		var left := T / 8.0
		while left > .0001 and i > 0:
			var dt := minf(left, 1.0 / 60.0); left -= dt
			b.rotation.y += o.rate * dt
			b.position += Vector3(-sin(b.rotation.y), 0, -cos(b.rotation.y)) * o.v * dt
			b.position.y = g.height(b.position.x, b.position.z)
			b.hoof.go(dt, o.v, o.rate); b.rig.flush(1.0)
		var m := b.position + Vector3(0, 1.15, 0)
		var at: Vector3 = {side = Vector3(-7.4, .5, 0), front = Vector3(-3.2, .6, -6.6), back = Vector3(2.2, 1.6, 7.2), head = Vector3(-2.3, 1.1, -3.6), rump = Vector3(-2.4, 1.3, 4.4), face = Vector3(-1.5, .15, -1.5), hoof = Vector3(-2.2, .2, -1.6), eye = Vector3(-1.1, .12, -.75), wing = Vector3(-2.3, .7, -2.0), hero = Vector3(4.4, -.1, -4.6), low = Vector3(3.6, -.35, -6.4), legs = Vector3(3.0, .1, -2.6), hind = Vector3(3.0, .15, 2.0), muz = Vector3(1.05, .05, -1.05), three = Vector3(6.6, .2, -6.2), flank = Vector3(4.6, .3, 1.2), root = Vector3(1.9, .5, -1.2)}[o.cam]
		if o.cam in ["head", "face"]: m += b.basis * Vector3(0, .75, -1.1)
		if o.open > 0.0: b.hoof.open = o.open; b.flap = .5; b.ph = 1.2; b._wings(.016); b.rig.flush(1.0); b._shut()
		if o.cam == "wing": m += b.basis * Vector3(0, .15, -.3)
		if o.cam == "legs": m += b.basis * Vector3(0, -.62, -.5)
		if o.cam == "hind": m += b.basis * Vector3(0, -.55, .8)
		if o.cam == "muz": m += b.basis * Vector3(0, .95, -1.35)
		if o.cam == "flank": m += b.basis * Vector3(0, .25, .2)
		if o.cam == "root": m += b.basis * Vector3(.2, .65, -.3)
		if o.cam == "eye": m += b.basis * Vector3(0, 1.08, -1.22)
		if o.cam == "hoof": m += b.basis * Vector3(0, -.95, -.4)
		c.position = m + b.basis * at; c.look_at(m)
		for n in 2: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%d.png" % [o.out, i])
	get_tree().quit()
