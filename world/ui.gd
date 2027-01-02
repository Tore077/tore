class_name WUi extends CanvasLayer
## Экрандағы бәрі: жүктеу, мәзір, компас, орын аттары, карта, баптаулар.
signal play
signal go(x: float, z: float, id: String)
signal changed
const INK := Color("f1eadc")
const DIM := Color("b4ab9b")
const GOLD := Color("cfa668")
const DARK := Color("0a0d12")
const KIND := {capital = "Астана", city = "Қала", village = "Ауыл", port = "Айлақ", fortress = "Қамал", ruin = "Қалдық", wonder = "Ғажайып", nest = "Ұя"}
const RANK := {capital = 0, city = 1, fortress = 2, wonder = 3, port = 4, nest = 5, ruin = 6, village = 7}
var big: Font = preload("res://fonts/Philosopher-Bold.ttf")
var txt: Font = preload("res://fonts/AlegreyaSans-Medium.ttf")
var w                               # әлем (world.gd)
var state := "load"
var root := Control.new()
var hud := Control.new()
var menu := Control.new()
var map := Control.new()
var opts := Control.new()
var load_box := Control.new()
var bar := 0.0
var bar_text := ""
var reg_name: Label
var reg_text: Label
var card_name: Label
var card_kind: Label
var card_text: Label
var prompt: Label
var toast: Label
var hints: Label
var fps: Label
var _reg_t := 0.0
var _card_t := 0.0
var _toast_t := 0.0
var _hint_t := 0.0
var back := "menu"
var set_ := {q = 2, sens = 1.0, flip = false, vol = 0.8, full = true, time = 1, fps = false, auto = true, rays = true, dust = true, film = true}
# карта
var tex: Texture2D
var zoom := 1.0
var mid := Vector2(1650, 800)
var hover := {}
var pick := {}
var _drag := false
var _moved := 0.0
var side: VBoxContainer
var s_name: Label
var s_kind: Label
var s_text: Label
var s_go: Button

func _init(world) -> void:
	w = world
	layer = 10
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	for c in [hud, map, menu, opts, load_box]:
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.add_child(c)
		c.hide()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_draw_hud)
	load_box.draw.connect(_draw_load)
	_load_set()
	_hud()
	_menu()
	_options()
	load_box.show()

func label(p: Control, size: int, c := INK, f: Font = null, shadow := true) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", f if f else txt)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	if shadow:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .55))
		l.add_theme_constant_override("shadow_offset_y", 1)
		l.add_theme_constant_override("shadow_outline_size", 7)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return l

func button(p: Control, text: String, f: Callable, size := 27) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", txt)
	b.add_theme_font_size_override("font_size", size)
	for k in ["font_color", "font_pressed_color"]:
		b.add_theme_color_override(k, INK)
	for k in ["font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, GOLD)
	b.add_theme_color_override("font_disabled_color", Color(DIM, .5))
	for k in ["normal", "hover", "pressed", "focus", "disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0, 0, 0, 0)
		s.border_color = GOLD
		s.border_width_left = 2 if k in ["hover", "focus", "pressed"] else 0
		s.content_margin_left = 16
		s.content_margin_right = 16
		s.content_margin_top = 5
		s.content_margin_bottom = 5
		b.add_theme_stylebox_override(k, s)
	b.pressed.connect(f)
	b.mouse_entered.connect(b.grab_focus)
	p.add_child(b)
	return b

func _place(c: Control, l: float, t: float, r: float, b: float, ox := 0.0, oy := 0.0, ex := 0.0, ey := 0.0) -> void:
	c.anchor_left = l
	c.anchor_top = t
	c.anchor_right = r
	c.anchor_bottom = b
	c.offset_left = ox
	c.offset_top = oy
	c.offset_right = ex
	c.offset_bottom = ey

func _hud() -> void:
	reg_name = label(hud, 50, INK, big)
	reg_name.add_theme_constant_override("shadow_outline_size", 22)
	reg_name.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .34))
	reg_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(reg_name, 0, .16, 1, .16, 0, 0, 0, 60)
	reg_text = label(hud, 22, INK)
	reg_text.add_theme_constant_override("shadow_outline_size", 14)
	reg_text.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .50))
	reg_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place(reg_text, .25, .16, .75, .16, 0, 66, 0, 130)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_END
	v.add_theme_constant_override("separation", 2)
	_place(v, 0, 1, 0, 1, 54, -330, 560, -54)
	hud.add_child(v)
	card_kind = label(v, 17, GOLD)
	card_name = label(v, 34, INK, big)
	card_text = label(v, 20, INK)
	card_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_text.custom_minimum_size.x = 500
	prompt = label(hud, 22)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(prompt, 0, 1, 1, 1, 0, -96, 0, -60)
	toast = label(hud, 22, GOLD)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(toast, 0, .72, 1, .72, 0, 0, 0, 34)
	hints = label(hud, 19, INK)
	hints.text = "Тышқан: бағыт      W S: жылдам, баяу      A D: бұрылу      Shift: екпін, төмен қарасаң шүйілу      Бос орын, C: жоғары, төмен\nСол жақ батырма: от      E: қону, түсу, міну      Q: айдаһарды шақыру      M: карта      T: уақыт      H: пернелер      Esc: мәзір"
	hints.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(hints, 0, 1, 1, 1, 0, -176, 0, -110)
	hints.modulate.a = 0
	fps = label(hud, 17, DIM)
	_place(fps, 1, 0, 1, 0, -150, 18, -20, 44)
	fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for l in [reg_name, reg_text, card_name, card_kind, card_text, toast]:
		l.modulate.a = 0

func _menu() -> void:
	var sh := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(DARK, .82))
	g.set_color(1, Color(DARK, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(1, 0)
	sh.texture = gt
	sh.stretch_mode = TextureRect.STRETCH_SCALE
	sh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(sh, 0, 0, .62, 1)
	menu.add_child(sh)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_place(v, 0, 0, 0, 1, 84, 0, 720, 0)
	menu.add_child(v)
	var t := label(v, 82, INK, big)
	t.text = "Соңғы айдаһар"
	var u := label(v, 24, DIM)
	u.text = "Екеуден басқа бәрі ұмытқан әлем"
	var gap := Control.new()
	gap.custom_minimum_size.y = 38
	v.add_child(gap)
	menu.set_meta("tale", button(v, "Сюжет: бірінші бөлік", w.to_tale))
	menu.set_meta("again", button(v, "Сюжет: басынан бастау", w.to_tale.bind("past"), 24))
	button(v, "Сюжет: Терең Таудан бастау", w.to_tale.bind("trail"), 24)
	button(v, "Сюжет: Тұманнан бастау", w.to_tale.bind("fog"), 24)
	button(v, "Сюжет: Мәңгі ағаштан бастау", w.to_tale.bind("gate"), 24)
	button(v, "Ұрыс алаңы", w.to_tale.bind("alan"), 24)
	button(v, "Пырақпен шабу", w.to_steed, 24)
	menu.set_meta("first", button(v, "Ұшу", func(): play.emit(), 24))
	menu.set_meta("more", button(v, "Қойшының үйінен бастау", func(): go.emit(9920.0, -550.0, "home"), 24))
	button(v, "Әлем картасы", open_map, 24)
	button(v, "Баптаулар", func(): open_opts("menu"), 24)
	button(v, "Қамал қирату (сынақ алаңы)", w.to_story, 24)
	button(v, "Шығу", func(): w.get_tree().quit(), 24)

func _row(p: Control, name_: String, get_: Callable, step: Callable) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	var b := button(h, name_, func(): pass, 24)
	b.custom_minimum_size.x = 440
	var l := button(h, "‹", func(): pass, 26)
	var t := label(h, 24, INK)
	t.custom_minimum_size.x = 190
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.text = get_.call()
	var r := button(h, "›", func(): pass, 26)
	var f := func(d: int):
		step.call(d)
		t.text = get_.call()
		_save_set()
		changed.emit()
	l.pressed.connect(f.bind(-1))
	r.pressed.connect(f.bind(1))
	b.pressed.connect(f.bind(1))

func _options() -> void:
	var bg := ColorRect.new()
	bg.color = Color(DARK, .80)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	opts.add_child(bg)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_place(v, .5, 0, .5, 1, -380, 0, 380, 0)
	opts.add_child(v)
	label(v, 46, INK, big).text = "Баптаулар"
	_row(v, "Графика", func(): return WQuality.NAMES[set_.q] if w.ui == null or w.level() == set_.q else "%s (қазір %s)" % [WQuality.NAMES[set_.q], WQuality.NAMES[w.level()]], func(d): set_.q = clampi(set_.q + d, 0, 3); w.pace.drop = 0)
	_row(v, "Ойын баяуласа, графиканы өзі уақытша түсіреді", func(): return "Иә" if set_.auto else "Жоқ", func(_d): set_.auto = not set_.auto)
	_row(v, "Ауадағы күн сәулесі", func(): return "Иә" if set_.rays else "Жоқ", func(_d): set_.rays = not set_.rays)
	_row(v, "Шаң, тозаң, түскен жапырақ", func(): return "Иә" if set_.dust else "Жоқ", func(_d): set_.dust = not set_.dust)
	_row(v, "Кино түсі", func(): return "Иә" if set_.film else "Жоқ", func(_d): set_.film = not set_.film)
	_row(v, "Тәулік", func(): return ["Тоқтап тұр", "Баяу", "Жылдам"][set_.time], func(d): set_.time = posmod(set_.time + d, 3))
	_row(v, "Тышқанның сезімталдығы", func(): return "%d%%" % roundi(set_.sens * 100), func(d): set_.sens = clampf(set_.sens + d * .1, .2, 3.0))
	_row(v, "Тышқанның тік осі", func(): return "Кері" if set_.flip else "Қалыпты", func(_d): set_.flip = not set_.flip)
	_row(v, "Дыбыс", func(): return "%d%%" % roundi(set_.vol * 100), func(d): set_.vol = clampf(set_.vol + d * .1, 0.0, 1.0))
	_row(v, "Толық экран", func(): return "Иә" if set_.full else "Жоқ", func(_d): set_.full = not set_.full)
	_row(v, "Кадр санын көрсету", func(): return "Иә" if set_.fps else "Жоқ", func(_d): set_.fps = not set_.fps)
	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	v.add_child(gap)
	opts.set_meta("res", button(v, "Жалғастыру", close_opts))
	opts.set_meta("quit", button(v, "Басты мәзір", func(): w.to_menu(), 24))

func _load_set() -> void:
	var c := ConfigFile.new()
	if c.load("user://bapta.cfg") == OK:
		for k in set_:
			set_[k] = c.get_value("a", k, set_[k])
		if int(c.get_value("a", "v", 0)) < 1 and set_.auto:      # 2027-01-02 дейін ойын графиканы өзі түсіріп, файлға мәңгі жазып қоятын
			set_.q = maxi(set_.q, 2)

func _save_set() -> void:
	var c := ConfigFile.new()
	for k in set_:
		c.set_value("a", k, set_[k])
	c.set_value("a", "v", 1)
	c.save("user://bapta.cfg")

func show_state(s: String) -> void:
	state = s
	load_box.visible = s == "load"
	menu.visible = s == "menu"
	hud.visible = s == "play"
	map.visible = s == "map"
	opts.visible = s == "opts"
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if s == "play" else Input.MOUSE_MODE_VISIBLE
	if s == "menu":
		(menu.get_meta("tale") as Button).grab_focus.call_deferred()
	if s == "opts":
		(opts.get_meta("res") as Button).grab_focus.call_deferred()

func open_opts(from: String) -> void:
	back = from
	(opts.get_meta("res") as Button).text = "Артқа" if from == "menu" else "Жалғастыру"
	(opts.get_meta("quit") as Button).visible = from != "menu"
	show_state("opts")

func close_opts() -> void:
	show_state(back)

func progress(k: float, text: String) -> void:
	bar = k
	bar_text = text
	load_box.queue_redraw()

func _draw_load() -> void:
	var s := load_box.size
	load_box.draw_rect(Rect2(Vector2.ZERO, s), DARK)
	load_box.draw_string(big, Vector2(0, s.y * .46), "Соңғы айдаһар", HORIZONTAL_ALIGNMENT_CENTER, s.x, 64, INK)
	var a := Vector2(s.x * .5 - 190, s.y * .54)
	load_box.draw_rect(Rect2(a, Vector2(380, 2)), Color(INK, .18))
	load_box.draw_rect(Rect2(a, Vector2(380 * bar, 2)), GOLD)
	load_box.draw_string(txt, Vector2(0, s.y * .54 + 38), bar_text, HORIZONTAL_ALIGNMENT_CENTER, s.x, 21, DIM)

# ------------------------------------------------ ойын кезіндегі жазулар
func region(n: String, t: String) -> void:
	reg_name.text = n
	reg_text.text = t
	_reg_t = 7.0

func card(p: Dictionary, full: bool) -> void:
	card_name.text = p.n
	card_kind.text = KIND.get(p.t, "")
	card_text.text = p.x if full else ""
	card_text.visible = full
	_card_t = 13.0 if full else 5.0

func say(t: String, sec := 3.0) -> void:
	toast.text = t
	_toast_t = sec

func teach() -> void:
	_hint_t = 16.0

func tick(dt: float) -> void:
	for q in [[reg_name, _reg_t, 7.0], [reg_text, _reg_t - .5, 6.5], [card_name, _card_t, 99.0], [card_kind, _card_t, 99.0], [card_text, _card_t, 99.0], [toast, _toast_t, 99.0], [hints, _hint_t, 99.0]]:
		var l: Label = q[0]
		l.modulate.a = move_toward(l.modulate.a, 1.0 if q[1] > 1.0 else 0.0, dt * 1.4)
	_reg_t -= dt
	_card_t -= dt
	_toast_t -= dt
	_hint_t -= dt
	fps.visible = set_.fps
	if set_.fps:
		fps.text = "%d кадр" % Engine.get_frames_per_second()
	if state == "play":
		hud.queue_redraw()
	elif state == "map":
		map.queue_redraw()

func _draw_hud() -> void:
	var s := hud.size
	var c := Vector2(s.x * .5, 44)
	var half := 270.0
	var yaw: float = -rad_to_deg(w.me.look.x)
	if w.tale:
		return
	for i in 26:                         # жарық аспанда да оқылуы үшін жұмсақ көлеңке
		hud.draw_rect(Rect2(0, i * 5.0, s.x, 5.0), Color(0.02, .03, .05, .34 * pow(1.0 - i / 26.0, 1.6)))
	hud.draw_line(c - Vector2(half, 0), c + Vector2(half, 0), Color(INK, .45), 1.0)
	for k in 24:
		var d := wrapf(k * 15.0 - yaw, -180, 180)
		if absf(d) > 62:
			continue
		var x := c.x + d / 62.0 * half
		var a := smoothstep(62.0, 40.0, absf(d))
		if k % 6 == 0:
			var n: String = ["С", "Ш", "О", "Б"][k / 6]
			hud.draw_string_outline(txt, Vector2(x - 20, c.y - 8), n, HORIZONTAL_ALIGNMENT_CENTER, 40, 22, 5, Color(0, 0, 0, .35 * a))
			hud.draw_string(txt, Vector2(x - 20, c.y - 8), n, HORIZONTAL_ALIGNMENT_CENTER, 40, 22, Color(INK, a))
		hud.draw_line(Vector2(x, c.y - (0 if k % 6 == 0 else 5 if k % 3 == 0 else 3)), Vector2(x, c.y), Color(INK, .55 * a), 1.0)
	var p: Vector3 = w.me.focus()
	var best := {}
	var bd := 9.0
	for q in w.places_list:
		var v := Vector2(q.wx - p.x, q.wz - p.z)
		var l := v.length()
		if l > 5200.0 or l < 60.0:
			continue
		var d := wrapf(rad_to_deg(atan2(v.x, -v.y)) - yaw, -180, 180)
		if absf(d) > 60:
			continue
		var x := c.x + d / 62.0 * half
		var a := smoothstep(5200.0, 1500.0, l) * smoothstep(60.0, 45.0, absf(d))
		var r := 4.0
		hud.draw_colored_polygon(PackedVector2Array([Vector2(x, c.y + 5 - r + 4), Vector2(x + r, c.y + 9), Vector2(x, c.y + 9 + r), Vector2(x - r, c.y + 9)]), Color(GOLD, .35 + .65 * a))
		if absf(d) < bd:
			bd = absf(d)
			best = {n = q.n, l = l, x = x}
	if best:
		var t: String = "%s  %s" % [best.n, ("%.1f км" % (best.l / 1000.0)).replace(".", ",") if best.l > 950 else "%d м" % int(best.l / 10) + "0"]
		t = t.replace("  0м", " 0 м")
		if best.l <= 950:
			t = "%s  %d м" % [best.n, int(best.l / 10) * 10]
		hud.draw_string_outline(txt, Vector2(c.x - 300, c.y + 36), t, HORIZONTAL_ALIGNMENT_CENTER, 600, 19, 5, Color(0, 0, 0, .4))
		hud.draw_string(txt, Vector2(c.x - 300, c.y + 36), t, HORIZONTAL_ALIGNMENT_CENTER, 600, 19, INK)
	if w.me.on == "steed" and w.me.steed.sp > .5:
		var v := "%s   %d км/сағ" % [["адым", "желіс", "шоқырақ", "шабыс"][roundi(w.me.steed.hoof.gait)], int(w.me.steed.sp * 3.6)]
		hud.draw_string_outline(txt, Vector2(s.x - 320, s.y - 40), v, HORIZONTAL_ALIGNMENT_RIGHT, 266, 22, 5, Color(0, 0, 0, .4))
		hud.draw_string(txt, Vector2(s.x - 320, s.y - 40), v, HORIZONTAL_ALIGNMENT_RIGHT, 266, 22, INK)
	if w.me.on == "fly" or w.me.on == "land":
		var t := "%d км/сағ" % int(w.me.dragon.speed * 3.6)
		var h := "%d м" % int(maxf(w.me.up_of(w.me.dragon.global_position), 0.0))
		var at := Vector2(s.x - 260, s.y - 62)
		for q in [[t, 24, 0], [h, 24, 28]]:
			hud.draw_string_outline(txt, at + Vector2(0, q[2]), q[0], HORIZONTAL_ALIGNMENT_RIGHT, 206, q[1], 5, Color(0, 0, 0, .4))
			hud.draw_string(txt, at + Vector2(0, q[2]), q[0], HORIZONTAL_ALIGNMENT_RIGHT, 206, q[1], INK if q[2] == 0 else DIM)

# ------------------------------------------------ карта
func build_map() -> void:
	tex = load("res://atlas/map.webp")
	map.draw.connect(_draw_map)
	map.gui_input.connect(_map_input)
	map.clip_contents = true
	var sh := ColorRect.new()
	sh.color = Color(DARK, .86)
	sh.mouse_filter = Control.MOUSE_FILTER_STOP
	_place(sh, 1, 0, 1, 1, -400, 0, 0, 0)
	map.add_child(sh)
	side = VBoxContainer.new()
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 8)
	_place(side, 0, 0, 1, 1, 34, 30, -34, -30)
	sh.add_child(side)
	s_kind = label(side, 18, GOLD, null, false)
	s_name = label(side, 38, INK, big, false)
	s_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s_text = label(side, 21, INK, null, false)
	s_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var gap := Control.new()
	gap.custom_minimum_size.y = 16
	side.add_child(gap)
	s_go = button(side, "Осы жерге ұшып бару", func(): go.emit(pick.wx, pick.wz, pick.get("id", "")))
	button(side, "Картаны жабу", close_map, 23)

func open_map() -> void:
	if side == null:
		build_map()
	back = "play" if state == "play" else "menu"
	var p: Vector3 = w.me.focus()
	mid = Vector2((p.x + 16500.0) / 10.0, (p.z + 8000.0) / 10.0) if back == "play" else Vector2(1650, 800)
	zoom = 2.2 if back == "play" else 1.0
	pick = {}
	_side()
	show_state("map")

func close_map() -> void:
	show_state(back)

func _side() -> void:
	if pick:
		s_name.text = pick.n
		s_kind.text = pick.k
		s_text.text = pick.x
	else:
		s_name.text = "Әлем картасы"
		s_kind.text = ""
		s_text.text = "Орынды таңдасаң, ол туралы жазу шығады. Тінтуірдің дөңгелегі үлкейтеді, басып тұрып сүйресең карта жылжиды."
	s_go.visible = not pick.is_empty()

func _scale() -> float:
	return maxf((map.size.x - 400.0) / 3300.0, map.size.y / 1600.0) * zoom

func to_map(p: Vector2) -> Vector2:
	return (p - mid) * _scale() + Vector2((map.size.x - 400.0) * .5, map.size.y * .5)

func from_map(p: Vector2) -> Vector2:
	return (p - Vector2((map.size.x - 400.0) * .5, map.size.y * .5)) / _scale() + mid

func _clamp_map() -> void:
	var h := Vector2((map.size.x - 400.0) * .5, map.size.y * .5) / _scale()
	mid.x = clampf(mid.x, minf(h.x, 1650), maxf(3300 - h.x, 1650))
	mid.y = clampf(mid.y, minf(h.y, 800), maxf(1600 - h.y, 800))

func _map_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and e.pressed:
			var a := from_map(e.position)
			zoom = clampf(zoom * (1.18 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.18), 1.0, 9.0)
			mid += a - from_map(e.position)
			_clamp_map()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_drag = true
				_moved = 0.0
			else:
				_drag = false
				if _moved < 6.0:
					_click(e.position)
	elif e is InputEventMouseMotion:
		if _drag:
			mid -= e.relative / _scale()
			_moved += e.relative.length()
			_clamp_map()
		hover = _near(e.position)

func _near(p: Vector2) -> Dictionary:
	var best := {}
	var d := 17.0
	for q in w.places_list:
		var l := to_map(Vector2(q.mx, q.my)).distance_to(p)
		if l < d:
			d = l
			best = q
	return best

func _click(p: Vector2) -> void:
	var q := _near(p)
	if q:
		pick = {n = q.n, k = "%s, %s" % [KIND.get(q.t, ""), w.data.regions[q.land].n], x = q.x, wx = q.wx, wz = q.wz, id = q.id, mx = q.mx, my = q.my}
	else:
		var m := from_map(p)
		var x := m.x * 10.0 - 16500.0
		var z := m.y * 10.0 - 8000.0
		var l: int = w.ground.land(x, z)
		var r: Dictionary = w.data.regions[w.data.rid[l - 1]] if l else {}
		pick = {n = r.n if r else "Ашық теңіз", k = "Белгіленген нүкте", x = (r.trait + "\n\n" + r.text) if r else "Мұнда тек толқын мен жел.", wx = x, wz = z, mx = m.x, my = m.y}
	_side()

func _draw_map() -> void:
	map.draw_rect(Rect2(Vector2.ZERO, map.size), Color("1b2a33"))
	var a := to_map(Vector2.ZERO)
	map.draw_texture_rect(tex, Rect2(a, Vector2(3300, 1600) * _scale()), false)
	var used: Array[Rect2] = []
	for q in w.places_list:
		var p := to_map(Vector2(q.mx, q.my))
		if p.x < -40 or p.y < -40 or p.x > map.size.x - 360 or p.y > map.size.y + 40:
			continue
		var hot: bool = hover == q or pick.get("id", "") == q.id
		_mark(p, q.t, hot)
		var fs := 20 if q.t == "capital" else 17
		if RANK[q.t] < 1 + zoom * 1.7 or hot:
			var ws := big.get_string_size(q.n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var r := Rect2(p + Vector2(-ws * .5 - 4, 9), Vector2(ws + 8, fs + 4))
			var ok := true
			for u in used:
				if u.intersects(r):
					ok = false
			if ok or hot:
				used.append(r)
				map.draw_string_outline(big, p + Vector2(-ws * .5, 8 + fs), q.n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color("1a1a16", .78))
				map.draw_string(big, p + Vector2(-ws * .5, 8 + fs), q.n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, GOLD if hot else INK)
	if pick and not pick.has("id"):
		var c := to_map(Vector2(pick.mx, pick.my))
		map.draw_arc(c, 9, 0, TAU, 28, GOLD, 2.0, true)
		map.draw_circle(c, 2.5, GOLD)
	if back == "play":
		var f: Vector3 = w.me.focus()
		var c := to_map(Vector2((f.x + 16500.0) / 10.0, (f.z + 8000.0) / 10.0))
		var y: float = -w.me.heading()
		var d := Vector2(sin(y), -cos(y))
		var n := Vector2(-d.y, d.x)
		var t := PackedVector2Array([c + d * 15, c - d * 10 + n * 9, c - d * 5, c - d * 10 - n * 9])
		map.draw_colored_polygon(t, Color("c8402c"))
		t.append(t[0])
		map.draw_polyline(t, INK, 1.6, true)

func _mark(p: Vector2, t: String, hot: bool) -> void:
	var c := GOLD if hot else INK
	var k := 1.35 if hot else 1.0
	map.draw_circle(p, 8.5 * k, Color("14161a", .72))
	match t:
		"capital":
			map.draw_arc(p, 6.2 * k, 0, TAU, 24, c, 1.6, true)
			map.draw_circle(p, 2.9 * k, c)
		"city":
			map.draw_arc(p, 5.0 * k, 0, TAU, 20, c, 1.6, true)
		"village":
			map.draw_circle(p, 2.8 * k, c)
		"port":
			map.draw_arc(p, 4.4 * k, .2, PI - .2, 14, c, 1.6, true)
			map.draw_line(p + Vector2(0, -5) * k, p + Vector2(0, 4) * k, c, 1.6, true)
		"fortress":
			map.draw_rect(Rect2(p - Vector2(4, 4) * k, Vector2(8, 8) * k), c, false, 1.6)
		"ruin":
			for i in 3:
				map.draw_line(p + Vector2(-4 + i * 4, 4) * k, p + Vector2(-4 + i * 4, [-3, -5, 0][i]) * k, c, 1.6, true)
		"nest":
			map.draw_arc(p + Vector2(0, -2) * k, 5 * k, .1, PI - .1, 14, c, 1.6, true)
		_:
			for i in 4:
				var a := i * PI / 4.0
				var v := Vector2(cos(a), sin(a)) * (6.0 if i % 2 == 0 else 3.6) * k
				map.draw_line(p - v, p + v, c, 1.4, true)
