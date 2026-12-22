extends Node
## Нақты пернелер мен тышқанды тексереді (бот оларды айналып өтеді).
## godot --path . res://tests/input.tscn
var m
var ok := 0
var bad := 0
func check(n: String, v: bool) -> void:
	print("PASS " if v else "FAIL ", n)
	if v: ok += 1
	else: bad += 1
func key(k: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)
func click(down: bool, b := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.pressed = down
	e.position = Vector2(500, 200)
	Input.parse_input_event(e)
func sec(s: float) -> void:
	await get_tree().create_timer(s, true).timeout
func tap(k: int) -> void:
	key(k, true)
	await sec(0.08)
	key(k, false)
	await sec(0.08)
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	m = load("res://main.tscn").instantiate()
	m.save = {at = "valley", name = "Шоқ", met = true}
	add_child(m)
	m.opts.high = false
	m.apply_opts()
	await sec(1.5)
	check("мәзір ашылды", m.in_menu and m.ui.options >= 2)
	m.save = {at = "valley", name = "Шоқ", met = true}  # дискідегі сақтаудың орнына
	m.ui.picked.emit(0)
	var t0 := Time.get_ticks_msec()
	while not m.control and Time.get_ticks_msec() - t0 < 25000:
		await get_tree().process_frame
	print("жүктелу, мс: ", Time.get_ticks_msec() - t0)
	await sec(1.5)
	check("ойын басталды", m.control and not m.in_menu)
	check("тышқан ұсталды", Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	var p: Vector3 = m.hero.global_position
	key(KEY_W, true)
	await sec(0.8)
	key(KEY_W, false)
	check("W алға жүргізеді", m.hero.global_position.z < p.z - 1.0)
	var y: float = m.yaw
	var mv := InputEventMouseMotion.new()
	mv.relative = Vector2(120, 0)
	Input.parse_input_event(mv)
	await sec(0.1)
	check("тышқан камераны бұрады", m.yaw < y - 0.1)
	click(true)
	await sec(1.0)
	check("садақ тартылады", m.hero.draw > 0.9)
	click(false)
	await sec(0.06)
	check("жебе ұшады", m.arrows.size() == 1)
	await sec(0.4)
	await tap(KEY_SPACE)
	check("бос орын жалтарады", m.hero.roll > 0)
	await sec(0.6)
	await tap(KEY_ESCAPE)
	check("Esc тоқтатады", get_tree().paused and m.ui.pause_box != null)
	await tap(KEY_ESCAPE)
	check("Esc қайтарады", not get_tree().paused and m.ui.pause_box == null)
	m.say("camp", false)
	await sec(0.3)
	await tap(KEY_E)
	check("E мәтінді толық ашады", m.ui.talking and m.ui.text_l.visible_characters == -1)
	await tap(KEY_E)
	check("E келесі сөзге өтеді", not m.ui.talking)
	m.ask("wolf_pick")
	await sec(0.2)
	check("таңдауда тышқан босайды", Input.mouse_mode == Input.MOUSE_MODE_VISIBLE)
	await tap(KEY_2)
	check("2 пернесі таңдайды", m.ui.options == 0 and m.control)
	print("INPUT ok=%d bad=%d" % [ok, bad])
	get_tree().quit(1 if bad else 0)
