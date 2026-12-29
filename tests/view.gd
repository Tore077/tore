extends Node
## Жаңа әлемдердің кез келген нүктесін суретке түсіреді.
## godot --path . res://tests/view.tscn -- --out=ҚАЛТА "--v=аты|әлем|x,y,z|x,y,z|fov" ...
var m
var lite := false
var t0 := Time.get_ticks_msec()
func say(x: String) -> void: printerr("VIEW %s %.1f" % [x, (Time.get_ticks_msec() - t0) / 1000.0])
func v3(s: String) -> Vector3:
	var a := s.split_floats(",")
	return Vector3(a[0], a[1], a[2])
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var out := ""
	var views := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
		if a == "--lite": lite = true
		if a.begins_with("--thin="): Land.thin = float(a.trim_prefix("--thin="))
		if a.begins_with("--v="): views.append(a.trim_prefix("--v=").split("|"))
	m = load("res://main.tscn").instantiate()
	m.idle = true
	add_child(m)
	if lite: m.opts.high = false
	m.ui.veil.hide(); m.wolf.hide(); m.boss.hide()
	for i in 2: await get_tree().process_frame
	say("ready")
	m.in_menu = false
	for c in m.ui.root.get_children(): c.hide()
	for v in views:
		m.part.clear()
		m.place(v[1])
		if v.size() == 3:
			# Дайын сахна: "аты|әлем|meet:120" (сахна мен оның кадр саны)
			await _stage(v[2].get_slice(":", 0), int(v[2].get_slice(":", 1)))
			RenderingServer.render_loop_enabled = true
			for i in 2: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, v[0]])
			say(v[0])
			RenderingServer.render_loop_enabled = false
			continue
		var p := v3(v[2])
		var q := v3(v[3])
		if v[1] == "den":
			m.world.stoke(0.9 if "night" in v[0] else 0.0)
			m.world.light("night" in v[0])
		if v[1] == "coast" and "night" in v[0]:
			m.world.evening(1.0); m.world.fire.show()
		if v[1] == "storm":
			m.world.calm = 1.0 if "eye" in v[0] else 0.0
		var who: String = v[5] if v.size() > 5 else ""
		var at := q
		var d := Kit.flat(p - q).normalized()
		m.hero.global_position = Vector3(0, -400, 0)
		m.hero.hide()
		if "posts" in who:
			m.part._posts()
			for x in m.part.viverns: x.turn = 0.0
		if "ulan" in who:
			var u: Ulan = m.part.add(Ulan.new(m), "Ұлан", Den.BED, Den.BED + Vector3(0, 0, 5))
			if not "asleep" in who:
				u.want_awake = 1.0; u.awake = 1.0; u.wake()
			if "talk" in who:
				m.put(m.hero, Den.BED + Vector3(1.6, 0, 7.6), Den.BED); m.hero.show()
				for i in 30: await get_tree().process_frame
				m.shot_of(u); p = m.cine.pos; q = m.cine.look; v[4] = "42"
			if "egg" in who: u.want_lift = 1.0; u.lift = 1.0
		if "hero" in who: m.hero.show(); m.put(m.hero, at, p)
		if "qyrau" in who: m.part.add(Qyrau.new(m), "Гүлімай", at + d.rotated(Vector3.UP, 1.57) * 1.1, p)
		if "pyraq" in who:
			var x = m.part.add(Pyraq.new(m), "Пырақ", at + d.rotated(Vector3.UP, -1.57) * 2.6, p + d.rotated(Vector3.UP, -1.57) * 14.0)
			if "wings" in who: x.spread = 1.0
		if "closebaby" in who:
			m.part.baby("ground"); m.put(m.dragon, at, p); m.dragon.look = m.cam
		if "ruin" in who:
			# Мұнараны бүйірден соғып, құлап жатқан сәтін түсіреміз
			var k: Vector3 = m.world.on(Yard.KEEP)
			m.world.fort.smash(k + Vector3(2.6, 4.0, 1.5), 2.6, Vector3(-9, 1, -9), 4.0)
			m.world.fort.smash(k + Vector3(2.8, 1.5, 0.5), 2.2, Vector3(-7, 1, -6), 4.0)
			for x in m.world.fort.pieces:
				if x.wood and x.group == 7: m.world.fort.warm(x, 1.0 if randf() < 0.4 else 0.1)
			for i in 40: await get_tree().physics_frame
		if "wyrm" in who:
			# wyrm-fly, wyrm-up, wyrm-stand, wyrm-fire: айдаһар қатқан қалпында
			var y := Wyrm.new(m)
			y.freeze = true
			y.position = at if not "stand" in who else Vector3(at.x, m.world.height(at) + Wyrm.STAND, at.z)
			y.rotation = Vector3(-0.06, 0.0, 0.10 if not "stand" in who else 0.0)
			m.world.add_child(y)
			m.part.cast["Айдаһар"] = y
			y.grounded = "stand" in who
			y.on_ground = 1.0 if y.grounded else 0.0
			y.spread = 0.0 if y.grounded else 1.0
			y.effort = 0.0 if y.grounded or "glide" in who else 0.9
			y.phase = 0.4 if "up" in who else (3.0 if "down" in who else 1.5)
			y.load_g = 0.0 if y.grounded else 1.2
			y.look = Vector3(0.25, -0.02, 1).normalized()
			y.fire = "fire" in who
			y.reset_pose()
			m.hero.show()
			m.hero.mount = y.seat
			m.hero.set_process(true)
			if not y.grounded:
				y.arm_a = [0.5, 0.55, 0.6] if "up" in who else ([-0.35, -0.25, -0.1] if "down" in who else [0.14, 0.18, 0.24])
		if "viv" in who:
			var x = m.part.add(Vivern.new(m, at, 0.0), "Виверн", at - d.rotated(Vector3.UP, -1.57) * 2.6, p)
		if "baby" in who: m.part.baby("ground"); m.put(m.dragon, at + d * 0.6 - d.rotated(Vector3.UP, 1.57) * 0.5, p); m.dragon.look = m.cam
		m.cine = {pos = p, look = q, fov = float(v[4])}
		m.cam.global_position = p + Vector3(0, 200, 0)
		m.hero.set_process(false)
		for i in (30 if "fire" in who else 8): await get_tree().process_frame
		say("sim")
		RenderingServer.render_loop_enabled = true
		for i in (40 if "long" in who else 2):
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, v[0]])
		say(v[0])
		RenderingServer.render_loop_enabled = false
	get_tree().quit()

func _stage(n: String, frames: int) -> void:
	m.hero.show()
	m.hero.set_process(true)
	match n:
		"meet", "camp":
			var q = m.part.add(Qyrau.new(m), "Гүлімай", Coast.FIGHT)
			var p = m.part.add(Pyraq.new(m), "Пырақ", Coast.LAND_AT)
			if n == "meet": m.part._meet(q)
			else: m.part._camp(m.world, q, p)
		"mount":
			m.put(m.hero, Jaylau.MEADOW + Vector3(3, 0, 6), Jaylau.MEADOW)
			m.part.baby("shoulder")
			m.part._mount(m.part.add(Pyraq.new(m), "Пырақ", Jaylau.MEADOW + Vector3(2, 0, 3.6), m.hero.global_position))
		_: m.part.call("do_" + n)
	for i in frames: await get_tree().process_frame
	m.ui.veil.hide()
