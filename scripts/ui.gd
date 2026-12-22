class_name Ui extends CanvasLayer
## Экрандағы барлық мәтін, батырма, жүрек, көздеуіш.

signal next
signal picked(i: int)
const INK := Color("f6ead8")
const DIM := Color("b9aeb0")
const EMBER := Color("ff8a3c")
const NIGHT := Color("0d1020")

var g
var root: Control
var hud: Control
var goal_l: Label
var hint_l: Label
var toast_l: Label
var talk: PanelContainer
var who_l: Label
var text_l: Label
var pick_box: HBoxContainer
var veil: ColorRect
var bars := []
var boss_box: Control
var boss_fill: ColorRect
var pause_box: Control
var title_font: Font = preload("res://fonts/Philosopher-Bold.ttf")
var talking := false
var options := 0
var pain := 0.0
var boss_on := false

func _init(game) -> void:
	g = game
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = _full(Control.new())
	add_child(root)
	hud = _full(Control.new())
	hud.draw.connect(_draw_hud)
	root.add_child(hud)
	for i in 2:
		var b := ColorRect.new()
		b.color = Color("05060d")
		b.anchor_right = 1
		b.anchor_top = i
		b.anchor_bottom = i
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(b)
		bars.append(b)
	goal_l = _label(22, INK, true)
	goal_l.position = Vector2(32, 66)
	root.add_child(goal_l)
	hint_l = _label(24, INK, true)
	_place(hint_l, 0, 1, 1, 1, 0, -120, 0, -80)
	hint_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(hint_l)
	toast_l = _label(26, EMBER, true)
	_place(toast_l, 0, 0.24, 1, 0.24, 0, 0, 0, 40)
	toast_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(toast_l)
	boss_box = Control.new()
	_place(boss_box, 0.5, 0, 0.5, 0, -300, 26, 300, 80)
	var bn := _label(24, INK, true, title_font)
	bn.text = "Жезтырнақ"
	_place(bn, 0, 0, 1, 0, 0, 0, 0, 30)
	bn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_box.add_child(bn)
	for i in 2:
		var r := ColorRect.new()
		r.color = [Color("23263fd0"), Color("d9804a")][i]
		_place(r, 0, 0, 1, 0, 0, 36, 0, 46)
		boss_box.add_child(r)
		boss_fill = r
	root.add_child(boss_box)
	talk = PanelContainer.new()
	talk.add_theme_stylebox_override("panel", _style(Color(NIGHT, 0.92), 8, 26, 18))
	_place(talk, 0.5, 1, 0.5, 1, -430, -214, 430, -64)
	talk.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: advance())
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	who_l = _label(24, EMBER, false, title_font)
	text_l = _label(25, INK)
	text_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var tip := _label(17, DIM)
	tip.text = "Әрі қарай: E немесе тышқан"
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for n in [who_l, text_l, tip]:
		v.add_child(n)
	talk.add_child(v)
	root.add_child(talk)
	pick_box = HBoxContainer.new()
	pick_box.add_theme_constant_override("separation", 16)
	_place(pick_box, 0.5, 1, 0.5, 1, -430, -160, 430, -76)
	root.add_child(pick_box)
	veil = _full(ColorRect.new())
	veil.color = Color("05060d")
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(veil)
	quiet()

func quiet() -> void:
	talk.hide()
	boss_box.hide()
	boss_on = false
	goal("")
	hint("")
	toast_l.text = ""

func _full(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func _place(c: Control, al: float, at: float, ar: float, ab: float, l: float, t: float, r: float, b: float) -> void:
	c.anchor_left = al
	c.anchor_top = at
	c.anchor_right = ar
	c.anchor_bottom = ab
	c.offset_left = l
	c.offset_top = t
	c.offset_right = r
	c.offset_bottom = b

func _label(px: int, c: Color, shade := false, font: Font = null) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	if font:
		l.add_theme_font_override("font", font)
	if shade:
		l.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.07, 0.8))
		l.add_theme_constant_override("outline_size", 7)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _style(c: Color, r := 6, mx := 24, my := 13) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.content_margin_left = mx
	s.content_margin_right = mx
	s.content_margin_top = my
	s.content_margin_bottom = my
	return s

func button(text: String, main := false) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 23)
	var base := EMBER if main else Color("1c2140f0")
	b.add_theme_stylebox_override("normal", _style(base))
	b.add_theme_stylebox_override("hover", _style(Color("ffa663") if main else Color("38407a")))
	b.add_theme_stylebox_override("pressed", _style(Color("c96a28") if main else Color("121630")))
	var f := _style(Color.TRANSPARENT)
	f.set_border_width_all(3)
	f.border_color = Color.WHITE
	b.add_theme_stylebox_override("focus", f)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, Color("2a0f04") if main else INK)
	return b

# --- Диалог ---
func say(who: String, text: String) -> void:
	who_l.text = who
	who_l.visible = who != ""
	text_l.text = text
	text_l.visible_characters = 0
	talking = true
	talk.show()
	await next
	talking = false
	talk.hide()

func advance() -> void:
	if not talking or get_tree().paused:
		return
	if text_l.visible_characters >= 0 and text_l.visible_characters < text_l.text.length():
		text_l.visible_characters = -1
	else:
		g.sfx("tick")
		next.emit()

func pick(list: Array) -> int:
	options = list.size()
	for i in list.size():
		var b := button("%d.  %s" % [i + 1, list[i]])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.y = 84
		b.pressed.connect(choose.bind(i))
		pick_box.add_child(b)
	g.mouse(false)
	var r: int = await picked
	options = 0
	for c in pick_box.get_children():
		c.queue_free()
	g.sfx("tick")
	return r

func choose(i: int) -> void:
	if i < options:
		picked.emit(i)

# --- Жағдай ---
func goal(t: String) -> void:
	goal_l.text = t

func hint(t: String) -> void:
	hint_l.text = t

func toast(t: String, sec := 3.0) -> void:
	toast_l.text = t
	toast_l.modulate.a = 1
	var tw := create_tween()
	tw.tween_interval(sec)
	tw.tween_property(toast_l, "modulate:a", 0.0, 0.6)

func boss(k: float) -> void:
	boss_on = true
	boss_box.show()
	boss_fill.anchor_right = clampf(k, 0, 1)

func hurt(_hp: int) -> void:
	pain = 1.0

func fade(to: float, sec := 0.7) -> void:
	if to > 0:
		veil.show()
	var tw := create_tween()
	tw.tween_property(veil, "modulate:a", to, sec)
	await tw.finished
	veil.visible = to > 0

func _process(dt: float) -> void:
	pain = maxf(pain - dt * 1.6, 0)
	if talking and text_l.visible_characters >= 0:
		text_l.visible_characters += maxi(1, int(dt * 62))
		if text_l.visible_characters >= text_l.text.length():
			text_l.visible_characters = -1
	var h: float = 58.0 if g.cine != null and not g.in_menu else 0.0
	for i in 2:
		bars[i].offset_bottom = lerpf(bars[i].offset_bottom, h, 0.12) if i == 0 else 0.0
		bars[i].offset_top = lerpf(bars[i].offset_top, -h, 0.12) if i == 1 else 0.0
	hud.queue_redraw()

func _draw_hud() -> void:
	if g.in_menu or not g.hero:
		return
	var h: Hero = g.hero
	var sz := hud.size
	if pain > 0:
		for i in 14:
			hud.draw_rect(Rect2(Vector2.ONE * i * 7, sz - Vector2.ONE * i * 14), Color(0.8, 0.1, 0.06, pain * 0.24 * (1.0 - i / 14.0)), false, 8)
	if g.cine != null:
		return
	for i in h.max_hp:
		_heart(Vector2(46 + i * 36, 42), 13.0, Color("e8543c") if i < h.hp else Color("30344fd0"))
	if not g.control:
		return
	# От дайындығы
	var c := Vector2(sz.x - 104, sz.y - 84)
	var ready: float = 1.0 - g.dragon.cool / g.FIRE_WAIT
	hud.draw_circle(c, 36, Color("1c2140c0"))
	hud.draw_arc(c, 36, -PI / 2, -PI / 2 + TAU * ready, 40, EMBER if ready >= 1 else Color("a5705a"), 6, true)
	hud.draw_string(title_font, c + Vector2(-30, 8), "От", HORIZONTAL_ALIGNMENT_CENTER, 60, 24, INK if ready >= 1 else DIM)
	hud.draw_string(goal_l.get_theme_font("font"), c + Vector2(-90, 60), "F немесе оң жақ", HORIZONTAL_ALIGNMENT_CENTER, 180, 16, DIM)
	var m := sz / 2
	var k: float = lerpf(22.0, 6.0, h.draw)
	var col := EMBER if h.draw >= 1 else INK
	hud.draw_circle(m, 2.4, col)
	if h.draw > 0:
		for i in 4:
			var d := Vector2.RIGHT.rotated(i * PI / 2 + PI / 4)
			hud.draw_line(m + d * k, m + d * (k + 10), col, 3, true)

func _heart(p: Vector2, r: float, c: Color) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		var t := TAU * i / 28.0
		pts.append(p + Vector2(16 * pow(sin(t), 3), -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))) * r / 16.0)
	hud.draw_colored_polygon(pts, c)

# --- Мәзірлер ---
func _cover(title: String, lead: String, size := 92) -> VBoxContainer:
	var c := _full(Control.new())
	var shade := _full(TextureRect.new()) as TextureRect
	var gr := Gradient.new()
	gr.set_color(0, Color(NIGHT, 0.0))
	gr.set_color(1, Color(NIGHT, 0.93))
	var tx := GradientTexture2D.new()
	tx.gradient = gr
	tx.fill_from = Vector2(0, 0.3)
	tx.fill_to = Vector2(0, 0.95)
	shade.texture = tx
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	c.add_child(shade)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_END
	v.add_theme_constant_override("separation", 14)
	_place(v, 0, 0, 1, 1, 80, 40, -80, -56)
	var t := _label(size, INK, false, title_font)
	t.text = title
	var l := _label(26, INK)
	l.text = lead
	v.add_child(t)
	v.add_child(l)
	c.add_child(v)
	root.add_child(c)
	root.move_child(c, veil.get_index())
	v.set_meta("cover", c)
	return v

func _ask(v: VBoxContainer, list: Array) -> int:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	options = list.size()
	for i in list.size():
		var b := button(list[i], i == 0)
		b.pressed.connect(choose.bind(i))
		row.add_child(b)
		if i == 0:
			b.ready.connect(b.grab_focus)
	v.add_child(row)
	g.mouse(false)
	return await picked

func menu(can_continue: bool) -> int:
	var v := _cover("Соңғы айдаһар", "Ол өскен сайын күшейеді. Күшейген сайын сені ұмытады.", 104)
	var keys := _label(19, DIM)
	keys.text = "WASD: жүру    Shift: жүгіру    Сол жақ батырма: садақ тарту    Бос орын: жалтару    F: айдаһардың оты    Esc: үзіліс"
	keys.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var list := ["Жалғастыру", "Басынан бастау", "Шығу"] if can_continue else ["Бастау", "Шығу"]
	v.add_child(keys)
	v.move_child(keys, 2)
	var r := await _ask(v, list)
	options = 0
	v.get_meta("cover").queue_free()
	return r if can_continue else r + 1

func finish(title: String, text: String) -> int:
	var v := _cover(title, text, 66)
	var s := _label(19, DIM)
	s.text = "Бірінші тарау аяқталды."
	v.add_child(s)
	var r := await _ask(v, ["Басқа таңдау жасау", "Басынан ойнау", "Шығу"])
	options = 0
	v.get_meta("cover").queue_free()
	return r

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE:
		toggle_pause()
		get_viewport().set_input_as_handled()

func toggle_pause() -> void:
	if g.in_menu:
		return
	if pause_box:
		pause_box.queue_free()
		pause_box = null
		get_tree().paused = false
		g.mouse(g.control)
		g.store()
		return
	get_tree().paused = true
	g.mouse(false)
	pause_box = _full(ColorRect.new())
	pause_box.color = Color(NIGHT, 0.82)
	pause_box.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(pause_box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_place(v, 0.5, 0, 0.5, 1, -230, 0, 230, 0)
	pause_box.add_child(v)
	var t := _label(54, INK, false, title_font)
	t.text = "Үзіліс"
	v.add_child(t)
	var go := button("Ойынға оралу", true)
	go.pressed.connect(toggle_pause)
	v.add_child(go)
	for it in [["Тышқан сезімталдығы", "sense", 0.3, 2.5], ["Дыбыс", "volume", 0.0, 1.0]]:
		var l := _label(20, INK)
		l.text = it[0]
		var s := HSlider.new()
		s.min_value = it[2]
		s.max_value = it[3]
		s.step = 0.05
		s.value = g.opts[it[1]]
		s.custom_minimum_size.y = 28
		s.value_changed.connect(func(x): g.opts[it[1]] = x; g.apply_opts())
		v.add_child(l)
		v.add_child(s)
	var q := button("")
	var name_q := func(): q.text = "Графика: " + ("жоғары" if g.opts.high else "жеңіл")
	name_q.call()
	q.pressed.connect(func(): g.opts.high = not g.opts.high; g.apply_opts(); name_q.call())
	v.add_child(q)
	var back := button("Басты мәзір")
	back.pressed.connect(func(): get_tree().paused = false; g.store(); get_tree().reload_current_scene())
	v.add_child(back)
