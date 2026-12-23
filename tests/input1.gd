extends "res://tests/input.gd"
## Бірінші бөлікті нақты пернелермен тексереді (бот оларды айналып өтеді).
## xvfb-run godot --path . res://tests/input1.tscn
func upto(cond: Callable, s: float) -> bool:
	var end := Time.get_ticks_msec() + int(s * 1000)
	while not cond.call():
		if Time.get_ticks_msec() > end: return false
		await get_tree().process_frame
	return true
func start(at: String) -> void:
	m.save = {at = at, name = "Шоқ"}
	await upto(func(): return m.in_menu and m.ui.options >= 2, 30)
	m.save = {at = at, name = "Шоқ"}
	m.ui.picked.emit(0)
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	process_mode = PROCESS_MODE_ALWAYS
	var at := "gorge"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="): at = a.trim_prefix("--at=")
	m = load("res://main.tscn").instantiate()
	m.save = {at = at, name = "Шоқ"}
	add_child(m)
	m.opts.high = false
	if at == "yard":
		await _yard()
		return
	await start(at)
	if at == "storm":
		check("дауыл басталды", await upto(func(): return not m.part.flight.is_empty(), 40))
		for it in [[KEY_D, "оңға", Vector2(1, 0)], [KEY_A, "солға", Vector2(-1, 0)], [KEY_W, "жоғары", Vector2(0, 1)], [KEY_S, "төмен", Vector2(0, -1)]]:
			var o: Vector2 = m.part.flight.off
			key(it[0], true)
			await sec(0.7)
			key(it[0], false)
			check("ұшу " + it[1], (m.part.flight.off - o).dot(it[2]) > 1.0)
	else:
		check("басқару берілді", await upto(func(): return m.control and m.cine == null, 40))
		check("тышқан ұсталды", Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
		var p: Vector3 = m.hero.global_position
		key(KEY_W, true)
		await sec(0.8)
		var walked: float = p.distance_to(m.hero.global_position)
		key(KEY_SHIFT, true)
		p = m.hero.global_position
		await sec(0.8)
		var ran: float = p.distance_to(m.hero.global_position)
		key(KEY_SHIFT, false)
		key(KEY_W, false)
		check("W жүргізеді, Shift жүгіртеді (%.1f, %.1f м)" % [walked, ran], walked > 0.8 and ran > walked * 1.4)
		if at == "gorge":
			key(KEY_F, true)
			await sec(0.6)
			check("F балапанды сипайды", m.hero.hush > 0.5)
			key(KEY_F, false)
			await sec(0.6)
			m.part.loud = 0.0
			click(true, MOUSE_BUTTON_RIGHT)
			await sec(0.05)
			click(false, MOUSE_BUTTON_RIGHT)
			check("тышқанның оң жағы тас лақтырады, ол дыбыс шығарады", await upto(func(): return m.part.loud > 0.6, 5))
			click(true)
			await sec(0.9)
			var drawn: float = m.hero.draw
			click(false)
			await sec(0.1)
			check("тышқанның сол жағы садақ тартып атады", drawn > 0.9 and m.arrows.size() == 1)
		elif at == "pyraq":
			m.put(m.hero, Jaylau.MEADOW + Vector3(3, 0, 20), Jaylau.MEADOW)
			await upto(func(): return m.ui.hint_l.text != "", 5)
			await tap(KEY_E)
			await sec(0.5)
			check("E жатқызады", m.hero.down)
			await tap(KEY_E)
			await sec(0.3)
			check("E қайта тұрғызады", not m.hero.down)
		elif at == "home":
			m.put(m.hero, Jaylau.DOOR + Vector3(-1.0, 0, 0), Jaylau.DOOR)
			check("есік алдында нұсқау шығады", await upto(func(): return "қол" in m.ui.hint_l.text, 5))
			await tap(KEY_E)
			check("E: жақтауға қол тигізу", await upto(func(): return m.hero.touch != null, 3))
	await tap(KEY_ESCAPE)
	await sec(0.3)
	if at != "storm":
		pass
	check("Esc үзіліс ашады", get_tree().paused)
	print("НӘТИЖЕ %s: %d дұрыс, %d қате" % [at, ok, bad])
	get_tree().quit(0 if bad == 0 else 1)

func _yard() -> void:
	m.save = {}
	await upto(func(): return m.in_menu and m.ui.options >= 3, 30)
	check("мәзірде алаң таңдауы бар (%d жол)" % m.ui.options, m.ui.options in [3, 4])
	m.ui.picked.emit(m.ui.options - 2)
	check("сынақ алаңы ашылды", await upto(func(): return m.part.scene == "yard" and is_instance_valid(m.part.wyrm) and m.chase != null, 40))
	var w: Wyrm = m.part.wyrm
	check("тышқан ұсталды", Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	await sec(1.2)
	check("айдаһар жерде тұр", w.grounded)
	var yaw: float = m.yaw
	var e := InputEventMouseMotion.new()
	e.relative = Vector2(-120, -40)
	Input.parse_input_event(e)
	await sec(0.1)
	check("тышқан бағытты өзгертеді", absf(m.yaw - yaw) > 0.1)
	key(KEY_SPACE, true)
	key(KEY_W, true)
	await sec(2.5)
	key(KEY_SPACE, false)
	check("бос орын: көтерілді (%.1f м)" % w.alt, not w.grounded and w.alt > 5.0)
	await sec(1.5)
	key(KEY_W, false)
	var fast := w.linear_velocity.length()
	check("W: жылдамдады (%.1f м/с)" % fast, fast > 11.0)
	click(true)
	await sec(0.7)
	check("тышқанның сол жағы: от", w.fire and w.flame.emitting)
	click(false)
	key(KEY_SHIFT, true)
	await sec(0.7)
	check("Shift: қанатын жияды", w.spread < 0.6)
	key(KEY_SHIFT, false)
	key(KEY_S, true)
	await sec(1.6)
	check("S: тежейді (%.1f м/с)" % w.linear_velocity.length(), w.brake > 0.9 and w.linear_velocity.length() < fast + 4.0)
	key(KEY_S, false)
	await tap(KEY_ESCAPE)
	await sec(0.2)
	check("Esc: үзіліс", get_tree().paused)
	await tap(KEY_ESCAPE)
	await sec(0.2)
	check("қайта оралғанда тышқан ұсталады", not get_tree().paused and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	print("НӘТИЖЕ yard: %d дұрыс, %d қате" % [ok, bad])
	get_tree().quit(0 if bad == 0 else 1)
