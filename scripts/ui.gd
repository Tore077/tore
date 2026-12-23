class_name Ui extends CanvasLayer
## Экрандағы барлық мәтін, таңдау, жан белгілері, көздеуіш, мәзірлер.

signal next
signal picked(i: int)
const Orn := preload("res://ui/ornament.gd")
const INK := Color("f6ead8")
const DIM := Color("c3b6ac")
const EMBER := Color("ff8a3c")
const BRASS := Color("d9a24e")
const NIGHT := Color("0d1020")

var g
var root: Control
var hud: Control
var goal_l: Label
var hint_l: Label
var toast_l: Label
var talk: Control
var who_l: Label
var text_l: Label
var pick_box: HBoxContainer
var pick_shade: Control
var veil: ColorRect
var vignette: ColorRect
var bars := []
var boss_box: Control
var pause_box: Control
var title_font: Font = preload("res://fonts/Philosopher-Bold.ttf")
var body_font: Font = preload("res://fonts/AlegreyaSans-Medium.ttf")
var talking := false
var options := 0
var pain := 0.0
var boss_on := false
var boss_k := 1.0
var boss_trail := 1.0
var boss_wait := 0.0
var clock := 0.0
var talk_hidden := -1
var hint_key := false
var more: Control

func _init(game) -> void:
	g = game
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = _full(Control.new())
	add_child(root)
	vignette = _full(ColorRect.new())
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://ui/vignette.gdshader")
	vignette.material = mat
	vignette.hide()
	root.add_child(vignette)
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
	_build_lines()
	_build_boss()
	_build_talk()
	_build_pick()
	veil = _full(ColorRect.new())
	veil.color = Color("05060d")
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(veil)
	quiet()

func _build_lines() -> void:
	goal_l = _label(23, INK, true)
	goal_l.position = Vector2(58, 72)
	goal_l.draw.connect(func():
		if goal_l.text == "":
			return
		var p := Vector2(-19, goal_l.size.y / 2 + 1)
		Orn.diamond(goal_l, p, 7.0, Color(NIGHT, 0.7))
		Orn.diamond(goal_l, p, 6.0, EMBER, false, 1.6)
		Orn.diamond(goal_l, p, 2.4, EMBER)
		var w := goal_l.get_minimum_size().x
		Orn.fade_line(goal_l, Vector2(0, goal_l.size.y + 3), Vector2(maxf(w, 180) + 40, goal_l.size.y + 3), Color(BRASS, 0.75)))
	root.add_child(goal_l)
	hint_l = _label(25, INK, true)
	_place(hint_l, 0, 1, 1, 1, 0, -112, 0, -72)
	hint_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_l.draw.connect(func():
		if hint_l.text == "" or not hint_key:
			return
		var w := body_font.get_string_size(hint_l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
		_keycap(hint_l, Vector2(hint_l.size.x / 2 - w / 2 - 44, hint_l.size.y / 2 - 16), "E", 32, EMBER))
	root.add_child(hint_l)
	toast_l = _label(26, INK, true)
	_place(toast_l, 0, 0.22, 1, 0.22, 0, 0, 0, 40)
	toast_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_l.draw.connect(func():
		if toast_l.text == "":
			return
		Orn.divider(toast_l, Vector2(toast_l.size.x / 2, toast_l.size.y + 17), 230, BRASS, 15))
	root.add_child(toast_l)

func _build_boss() -> void:
	boss_box = Control.new()
	boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(boss_box, 0.5, 0, 0.5, 0, -320, 22, 320, 92)
	var bn := _label(28, INK, true, title_font)
	bn.text = "Жезтырнақ"
	_place(bn, 0, 0, 1, 0, 0, 0, 0, 36)
	bn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_box.add_child(bn)
	boss_box.draw.connect(_draw_boss)
	root.add_child(boss_box)

func _draw_boss() -> void:
	var w := boss_box.size.x
	var y := 48.0
	var x0 := 44.0
	var len := w - x0 * 2
	boss_box.draw_rect(Rect2(x0 - 4, y - 8, len + 8, 16), Color(NIGHT, 0.82))
	boss_box.draw_rect(Rect2(x0, y - 4, len * boss_trail, 8), Color("f3d9b0"))
	if boss_k > 0:
		var a := Vector2(x0, y - 4)
		var fx := x0 + len * boss_k
		boss_box.draw_polygon(PackedVector2Array([a, Vector2(fx, y - 4), Vector2(fx, y + 4), Vector2(x0, y + 4)]),
			PackedColorArray([Color("d4562a"), EMBER, Color("b8431d"), Color("7e2414")]))
	for dy in [-8.0, 8.0]:
		boss_box.draw_line(Vector2(x0 - 4, y + dy), Vector2(w - x0 + 4, y + dy), BRASS, 1.4, true)
	for i in range(1, 4):
		var tx := x0 + len * i / 4.0
		boss_box.draw_line(Vector2(tx, y - 7), Vector2(tx, y + 7), Color(NIGHT, 0.7), 1.5)
	for s in [-1.0, 1.0]:
		var p := Vector2(w / 2 + s * (len / 2 + 26), y)
		Orn.horn(boss_box, p, 19.0, Color(NIGHT, 0.75), 4.0, s * PI / 2)
		Orn.horn(boss_box, p, 19.0, BRASS, 1.8, s * PI / 2)
		Orn.diamond(boss_box, Vector2(w / 2 + s * (len / 2 + 4), y), 5.0, BRASS)
	var nw := title_font.get_string_size("Жезтырнақ", HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	for s in [-1.0, 1.0]:
		var p := Vector2(w / 2 + s * (nw / 2 + 18), 20)
		Orn.diamond(boss_box, p, 3.5, BRASS)
		Orn.fade_line(boss_box, p + Vector2(s * 9, 0), p + Vector2(s * 110, 0), BRASS)

# --- Дыбыс, жылу, күш көрсеткіші ---
var meter_text := ""
var meter_k := 0.0
var meter_seen := 0.0
var meter_band := Vector2(-1, -1)    # дұрыс аралық
var meter_bad := false

func meter(text: String, k := 0.0, band := Vector2(-1, -1), bad := false) -> void:
	meter_text = text
	meter_k = clampf(k, 0, 1)
	meter_band = band
	meter_bad = bad

func _draw_meter() -> void:
	if meter_text == "":
		meter_seen = 0.0
		return
	meter_seen = lerpf(meter_seen, meter_k, 0.2)
	var sz := hud.size
	var w := 300.0
	var o := Vector2(sz.x / 2 - w / 2, sz.y - 46)
	hud.draw_rect(Rect2(o - Vector2(4, 5), Vector2(w + 8, 14)), Color(NIGHT, 0.7))
	if meter_band.x >= 0:
		hud.draw_rect(Rect2(o + Vector2(w * meter_band.x, 0), Vector2(w * (meter_band.y - meter_band.x), 4)), Color(BRASS, 0.55))
	hud.draw_rect(Rect2(o, Vector2(w * meter_seen, 4)), Color("d2452a") if meter_bad else Color(INK, 0.95))
	var tw := body_font.get_string_size(meter_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	hud.draw_string_outline(body_font, Vector2(sz.x / 2 - tw / 2, o.y - 12), meter_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 6, Color(NIGHT, 0.6))
	hud.draw_string(body_font, Vector2(sz.x / 2 - tw / 2, o.y - 12), meter_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, INK)

func _build_talk() -> void:
	talk = Control.new()
	_place(talk, 0, 1, 1, 1, 0, -330, 0, 0)
	talk.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: advance())
	talk.add_child(_grad([0.0, 0.42, 0.7, 1.0], [0.0, 0.58, 0.82, 0.94], Vector2.ZERO, Vector2(0, 1)))
	who_l = _label(29, EMBER, true, title_font)
	_place(who_l, 0, 1, 1, 1, 0, -216, 0, -176)
	who_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	who_l.draw.connect(func():
		Orn.divider(who_l, Vector2(who_l.size.x / 2, -16), 260, BRASS, 20))
	talk.add_child(who_l)
	text_l = _label(29, INK, true)
	_place(text_l, 0.5, 1, 0.5, 1, -480, -170, 480, -64)
	text_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_l.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	text_l.add_theme_constant_override("line_spacing", 4)
	talk.add_child(text_l)
	more = Control.new()
	more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(more, 0.5, 1, 0.5, 1, -60, -48, 60, -14)
	more.draw.connect(func():
		var bob := sin(clock * 3.2) * 2.0
		var c := Vector2(more.size.x / 2, more.size.y / 2)
		Orn.diamond(more, c + Vector2(0, bob), 6.0, EMBER)
		Orn.diamond(more, c + Vector2(0, bob), 10.0, Color(BRASS, 0.8), false, 1.3)
		_keycap(more, c + Vector2(24, -11), "E", 22, Color(DIM, 0.8)))
	talk.add_child(more)
	root.add_child(talk)

func _build_pick() -> void:
	pick_shade = Control.new()
	_place(pick_shade, 0, 1, 1, 1, 0, -300, 0, 0)
	pick_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pick_shade.add_child(_grad([0.0, 0.55, 1.0], [0.0, 0.6, 0.88], Vector2.ZERO, Vector2(0, 1)))
	var orn := _full(Control.new())
	orn.draw.connect(func():
		Orn.divider(orn, Vector2(orn.size.x / 2, orn.size.y - 218), 320, BRASS, 22))
	pick_shade.add_child(orn)
	pick_shade.hide()
	root.add_child(pick_shade)
	pick_box = HBoxContainer.new()
	pick_box.add_theme_constant_override("separation", 26)
	_place(pick_box, 0.5, 1, 0.5, 1, -500, -178, 500, -78)
	root.add_child(pick_box)

func quiet() -> void:
	talk.hide()
	boss_box.hide()
	boss_on = false
	goal("")
	hint("")
	toast_l.text = ""

# --- Көмекшілер ---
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
		l.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.07, 0.55))
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_shadow_color", Color(0.01, 0.01, 0.04, 0.75))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

## Түнгі түстің мөлдірлігі біртіндеп өзгеретін төсеніш.
func _grad(alphas_at: Array, alphas: Array, from: Vector2, to: Vector2) -> TextureRect:
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array(alphas_at)
	var cols := PackedColorArray()
	for a in alphas:
		cols.append(Color(NIGHT, a))
	gr.colors = cols
	var tx := GradientTexture2D.new()
	tx.gradient = gr
	tx.fill_from = from
	tx.fill_to = to
	var r := _full(TextureRect.new()) as TextureRect
	r.texture = tx
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	return r

func _keycap(c: CanvasItem, p: Vector2, key: String, h: float, col: Color, w := 0.0) -> float:
	var px := int(h * 0.64)
	var tw := body_font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	w = maxf(w, maxf(h, tw + h * 0.6))
	var s := StyleBoxFlat.new()
	s.bg_color = Color(NIGHT, 0.82 * col.a)
	s.set_corner_radius_all(4)
	s.set_border_width_all(1)
	s.border_width_bottom = 3
	s.border_color = col
	s.anti_aliasing = true
	c.draw_style_box(s, Rect2(p, Vector2(w, h)))
	var y := p.y + (h - 2) / 2 + (body_font.get_ascent(px) - body_font.get_descent(px)) / 2
	c.draw_string(body_font, Vector2(p.x + (w - tw) / 2, y), key, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(INK, col.a))
	return w

func _bare(b: Button, px: int, font: Font = null) -> void:
	var e := StyleBoxEmpty.new()
	for k in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(k, e)
	b.add_theme_font_size_override("font_size", px)
	if font:
		b.add_theme_font_override("font", font)
	for k in ["font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, Color("fff6e8"))
	b.add_theme_color_override("font_color", DIM)
	b.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.07, 0.6))
	b.add_theme_constant_override("outline_size", 5)

func _lit(b: Button) -> bool:
	return b.has_focus() or b.is_hovered()

## Мәзір жолы: мәтін және белсенді кезде жанатын от белгісі.
func button(text: String, centered := false) -> Button:
	var b := Button.new()
	b.text = text
	_bare(b, 28)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(380, 46)
	var back := _full(Control.new())
	back.show_behind_parent = true
	b.add_child(back)
	if not centered:
		var e := StyleBoxEmpty.new()
		e.content_margin_left = 46
		for k in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			b.add_theme_stylebox_override(k, e)
	back.draw.connect(func():
		if not _lit(b):
			return
		var s := back.size
		var mid := s.y / 2
		if centered:
			var tw := body_font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
			for d in [-1.0, 1.0]:
				var p := Vector2(s.x / 2 + d * (tw / 2 + 30), mid)
				Orn.diamond(back, p, 6.5, EMBER, false, 1.5)
				Orn.diamond(back, p, 2.8, EMBER)
				Orn.fade_line(back, p + Vector2(d * 14, 0), p + Vector2(d * 120, 0), Color(EMBER, 0.8))
		else:
			back.draw_polygon(PackedVector2Array([Vector2(0, 3), Vector2(s.x, 3), Vector2(s.x, s.y - 3), Vector2(0, s.y - 3)]),
				PackedColorArray([Color(EMBER, 0.24), Color(EMBER, 0), Color(EMBER, 0), Color(EMBER, 0.24)]))
			Orn.diamond(back, Vector2(22, mid), 9.0, EMBER, false, 1.6)
			Orn.diamond(back, Vector2(22, mid), 4.0, EMBER)
			Orn.fade_line(back, Vector2(46, s.y - 3), Vector2(s.x, s.y - 3), Color(BRASS, 0.8)))
	b.mouse_entered.connect(b.grab_focus)
	for sig in [b.focus_entered, b.focus_exited]:
		sig.connect(back.queue_redraw)
	return b

## Таңдау тақтасы: перне нөмірі, мүйіз бұрыштар, от жиегі.
func _choice(i: int, text: String) -> Button:
	var b := Button.new()
	b.text = text
	_bare(b, 29)
	b.add_theme_color_override("font_color", INK)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size.y = 100
	var back := _full(Control.new())
	back.show_behind_parent = true
	b.add_child(back)
	back.draw.connect(func():
		var s := back.size
		var on := _lit(b)
		back.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]),
			PackedColorArray([Color("141936e8"), Color("141936e8"), Color("090b18f2"), Color("090b18f2")]))
		if on:
			back.draw_polygon(PackedVector2Array([Vector2(0, s.y * 0.35), Vector2(s.x, s.y * 0.35), s, Vector2(0, s.y)]),
				PackedColorArray([Color(EMBER, 0), Color(EMBER, 0), Color(EMBER, 0.34), Color(EMBER, 0.34)]))
		var col := EMBER if on else Color(BRASS, 0.75)
		back.draw_rect(Rect2(Vector2.ZERO, s), col, false, 2.0 if on else 1.2)
		if on:
			back.draw_rect(Rect2(Vector2.ONE * -5, s + Vector2.ONE * 10), Color(EMBER, 0.28), false, 1.0)
		# Мүйіз бұрыштар тек таңдалып тұрған тақтада жанады.
		for k in 4 if on else 0:
			var corner := Vector2(s.x if k % 2 else 0.0, s.y if k > 1 else 0.0)
			var inward := (s / 2 - corner).sign()
			Orn.horn(back, corner + inward * 17, 12.0, col, 1.6, Vector2(-inward.x, -inward.y).angle() + PI / 2)
		var p := Vector2(s.x / 2, 0)
		Orn.diamond(back, p, 17.0, Color("0d1020"))
		Orn.diamond(back, p, 17.0, col, false, 1.6)
		back.draw_string(title_font, p + Vector2(-15, 7), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 30, 20, INK if on else BRASS))
	for sig in [b.focus_entered, b.focus_exited, b.mouse_entered, b.mouse_exited]:
		sig.connect(back.queue_redraw)
	b.pressed.connect(choose.bind(i))
	b.modulate.a = 0
	b.ready.connect(func():
		var tw := b.create_tween()
		tw.tween_interval(0.07 * i)
		tw.tween_property(b, "modulate:a", 1.0, 0.25))
	return b

# --- Диалог ---
func say(who: String, text: String) -> void:
	who_l.text = who
	who_l.visible = who != ""
	text_l.add_theme_color_override("font_color", INK if who != "" else Color("e2d6cc"))
	text_l.text = text
	text_l.visible_characters = 0
	talking = true
	if talk_hidden != Engine.get_process_frames():
		talk.modulate.a = 0
		create_tween().tween_property(talk, "modulate:a", 1.0, 0.2)
	talk.show()
	await next
	talking = false
	talk.hide()
	talk_hidden = Engine.get_process_frames()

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
		pick_box.add_child(_choice(i, list[i]))
	pick_shade.show()
	g.mouse(false)
	var r: int = await picked
	options = 0
	for c in pick_box.get_children():
		c.queue_free()
	pick_shade.hide()
	g.sfx("tick")
	return r

func choose(i: int) -> void:
	if i < options:
		picked.emit(i)

# --- Жағдай ---
func goal(t: String) -> void:
	goal_l.text = t
	goal_l.reset_size()
	goal_l.queue_redraw()

func hint(t: String) -> void:
	hint_key = t.begins_with("E  ")
	hint_l.text = t.trim_prefix("E  ")
	hint_l.queue_redraw()

func toast(t: String, sec := 3.0) -> void:
	toast_l.text = t
	toast_l.queue_redraw()
	toast_l.modulate.a = 1
	var tw := create_tween()
	tw.tween_interval(sec)
	tw.tween_property(toast_l, "modulate:a", 0.0, 0.6)

func boss(k: float) -> void:
	k = clampf(k, 0, 1)
	if not boss_on or not boss_box.visible:
		boss_trail = k
	elif k < boss_k:
		boss_wait = 0.45
	boss_k = k
	boss_trail = maxf(boss_trail, k)
	boss_on = true
	boss_box.show()
	boss_box.queue_redraw()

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
	clock += dt
	pain = maxf(pain - dt * 1.4, 0)
	if talking and text_l.visible_characters >= 0:
		text_l.visible_characters += maxi(1, int(dt * 62))
		if text_l.visible_characters >= text_l.text.length():
			text_l.visible_characters = -1
	more.visible = text_l.visible_characters < 0
	if talk.visible:
		more.queue_redraw()
	if boss_box.visible:
		if boss_wait > 0:
			boss_wait -= dt
		elif boss_trail > boss_k:
			boss_trail = maxf(boss_trail - dt * 0.35, boss_k)
		boss_box.queue_redraw()
	var h: float = 58.0 if g.cine != null and not g.in_menu else 0.0
	for i in 2:
		bars[i].offset_bottom = lerpf(bars[i].offset_bottom, h, 0.12) if i == 0 else 0.0
		bars[i].offset_top = lerpf(bars[i].offset_top, -h, 0.12) if i == 1 else 0.0
	var v := pain
	if not g.in_menu and g.hero and g.cine == null and g.hero.hp == 1:
		v = maxf(v, 0.5 + 0.14 * sin(clock * 4.0))
	vignette.visible = v > 0.001 and not g.in_menu
	vignette.material.set_shader_parameter("amount", v)
	hud.queue_redraw()

func _draw_hud() -> void:
	if g.in_menu or not g.hero or g.cine != null:
		return
	_draw_meter()
	if g.part.active and not g.part.hearts:
		return
	var h: Hero = g.hero
	var sz := hud.size
	for i in h.max_hp:
		_life(Vector2(46 + i * 37, 44), i < h.hp)
	Orn.fade_line(hud, Vector2(46 + h.max_hp * 37 - 14, 44), Vector2(46 + h.max_hp * 37 + 70, 44), Color(BRASS, 0.7))
	if not g.control:
		return
	if not g.part.active:
		_dial(Vector2(sz.x - 92, sz.y - 100), 1.0 - g.dragon.cool / g.FIRE_WAIT)
	if not g.part.busy_hands():
		_aim(sz / 2, h.draw)

## Жан: жез тұмар ішіндегі жалын. Сөнгені бос қалады.
func _life(p: Vector2, alive: bool) -> void:
	Orn.diamond(hud, p, 19.0, Color(NIGHT, 0.72))
	Orn.diamond(hud, p, 18.0, BRASS if alive else Color(BRASS, 0.4), false, 1.6)
	if alive:
		hud.draw_colored_polygon(Orn.flame(p + Vector2(0, 0.5), 11.0), EMBER)
		hud.draw_colored_polygon(Orn.flame(p + Vector2(0, 4.5), 5.5), Color("ffe0a3"))
	else:
		var pts := Orn.flame(p + Vector2(0, 0.5), 10.0)
		pts.append(pts[0])
		hud.draw_polyline(pts, Color(DIM, 0.35), 1.2, true)

## Айдаһардың оты.
func _dial(c: Vector2, ready: float) -> void:
	var full := ready >= 1.0
	if full:
		var pulse := 0.5 + 0.5 * sin(clock * 2.6)
		for i in 4:
			hud.draw_circle(c, 44 + i * 4, Color(EMBER, (0.07 + 0.04 * pulse) * (1.0 - i / 4.0)))
	hud.draw_circle(c, 42, Color(NIGHT, 0.82), true, -1.0, true)
	hud.draw_arc(c, 42, 0, TAU, 64, Color(BRASS, 0.9), 1.4, true)
	hud.draw_arc(c, 34, 0, TAU, 48, Color(DIM, 0.22), 4, true)
	if ready > 0:
		hud.draw_arc(c, 34, -PI / 2, -PI / 2 + TAU * clampf(ready, 0, 1), 48, EMBER if full else Color("a8704f"), 4, true)
	hud.draw_colored_polygon(Orn.flame(c + Vector2(0, -1), 21.0), EMBER if full else Color("6c5460"))
	hud.draw_colored_polygon(Orn.flame(c + Vector2(0, 7), 11.0), Color("ffe0a3") if full else Color("8d7880"))
	for i in 4:
		Orn.diamond(hud, c + Vector2.UP.rotated(i * PI / 2) * 42, 3.6, BRASS)
	var tag := StyleBoxFlat.new()
	tag.bg_color = Color(NIGHT, 0.7)
	tag.set_corner_radius_all(6)
	hud.draw_style_box(tag, Rect2(c + Vector2(-64, 49), Vector2(142, 32)))
	var w := _keycap(hud, c + Vector2(-58, 52), "F", 26, BRASS)
	hud.draw_string(body_font, c + Vector2(-58 + w + 8, 71), "Айдаһар оты", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK if full else DIM)

## Көздеуіш: садақ тартылған сайын қос доға жиналады.
func _aim(m: Vector2, draw: float) -> void:
	var full := draw >= 1.0
	var col := EMBER if full else Color(INK, lerpf(0.55, 1.0, draw))
	var k := lerpf(22.0, 9.0, draw)
	var dark := Color(0.02, 0.03, 0.07, 0.45)
	hud.draw_circle(m, 3.6, dark, true, -1.0, true)
	hud.draw_circle(m, 2.2, col, true, -1.0, true)
	for a in [0.0, PI]:
		hud.draw_arc(m, k, a - 0.62, a + 0.62, 16, dark, 4.0, true)
		hud.draw_arc(m, k, a - 0.6, a + 0.6, 16, col, 1.8, true)
	if full:
		for a in [-PI / 2, PI / 2]:
			var d := Vector2.RIGHT.rotated(a)
			Orn.diamond(hud, m + d * (k + 2), 3.4, EMBER)

# --- Мәзірлер ---
func _cover(title: String, lead: String, centered := false) -> VBoxContainer:
	var c := _full(Control.new())
	if centered:
		c.add_child(_grad([0.0, 1.0], [0.6, 0.6], Vector2.ZERO, Vector2(0, 1)))
		c.add_child(_grad([0.0, 0.5, 1.0], [0.1, 0.5, 0.92], Vector2.ZERO, Vector2(0, 1)))
	else:
		c.add_child(_grad([0.0, 0.3, 0.68], [0.94, 0.78, 0.0], Vector2.ZERO, Vector2(1, 0)))
		c.add_child(_grad([0.0, 1.0], [0.0, 0.85], Vector2(0, 0.6), Vector2(0, 1)))
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 2)
	if centered:
		_place(v, 0, 0, 1, 1, 80, 20, -80, -20)
	else:
		_place(v, 0, 0, 0, 1, 84, 20, 624, -20)
	var al := HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	if centered:
		var top := _gap(56)
		top.draw.connect(func(): Orn.horn(top, Vector2(top.size.x / 2, 24), 34, BRASS, 2.2))
		v.add_child(top)
		var t := _label(68, INK, true, title_font)
		t.text = title
		t.horizontal_alignment = al
		v.add_child(t)
	else:
		# Екі қатарлы атау: сөздердің арасын тығыз ұстаймыз.
		var lock := _gap(172)
		lock.draw.connect(func():
			var top := title.get_slice(" ", 0)
			var main := title.get_slice(" ", 1)
			for it in [[top, Vector2(5, 50), 50, BRASS], [main, Vector2(0, 150), 122, INK]]:
				lock.draw_string_outline(title_font, it[1] + Vector2(0, 3), it[0], HORIZONTAL_ALIGNMENT_LEFT, -1, it[2], 10, Color(0.02, 0.03, 0.07, 0.6))
				lock.draw_string(title_font, it[1], it[0], HORIZONTAL_ALIGNMENT_LEFT, -1, it[2], it[3]))
		v.add_child(lock)
	var line := _gap(48)
	line.draw.connect(func():
		var y := 17.0
		if centered:
			Orn.divider(line, Vector2(line.size.x / 2, y), 340, BRASS, 15)
		else:
			Orn.horn(line, Vector2(27, y), 26, BRASS, 2.0)
			Orn.diamond(line, Vector2(64, y + 5), 3.2, BRASS)
			Orn.fade_line(line, Vector2(76, y + 5), Vector2(490, y + 5), BRASS))
	v.add_child(line)
	var l := _label(25 if centered else 23, INK, true)
	l.text = lead
	l.horizontal_alignment = al
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	c.add_child(v)
	root.add_child(c)
	root.move_child(c, veil.get_index())
	v.set_meta("cover", c)
	c.modulate.a = 0
	create_tween().tween_property(c, "modulate:a", 1.0, 0.45)
	return v

func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func _ask(v: VBoxContainer, list: Array, centered := false) -> int:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if centered else Control.SIZE_SHRINK_BEGIN
	options = list.size()
	for i in list.size():
		var b := button(list[i], centered)
		b.pressed.connect(choose.bind(i))
		col.add_child(b)
		if i == 0:
			b.ready.connect(b.grab_focus)
	v.add_child(col)
	g.mouse(false)
	return await picked

## Басқару пернелері: екі баған.
func _controls() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(c, 1, 1, 1, 1, -520, -164, -36, -26)
	var keys := [["WASD", "жүру"], ["Shift", "жүгіру"], ["Бос орын", "жалтару"],
		["Сол жақ батырма", "садақ тарту"], ["F", "айдаһардың оты"], ["Esc", "үзіліс"]] if g.old else [["WASD", "жүру, ұшу"], ["Shift", "жүгіру"], ["E", "әрекет"],
		["Сол жақ батырма", "садақ тарту"], ["Тышқан оң", "тас лақтыру"], ["F", "балапанды сипау"]]
	c.draw.connect(func():
		c.draw_string(title_font, Vector2(0, 16), "Басқару", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, BRASS)
		Orn.fade_line(c, Vector2(90, 10), Vector2(c.size.x, 10), Color(BRASS, 0.7))
		for i in keys.size():
			var p := Vector2(0 if i < 3 else 220, 32 + (i % 3) * 36)
			var kw := 100.0 if i < 3 else 104.0
			var key: String = keys[i][0]
			if key == "Сол жақ батырма":
				key = "Тышқан сол"
			_keycap(c, p, key, 26, Color(BRASS, 0.9), kw)
			c.draw_string_outline(body_font, p + Vector2(kw + 12, 19), keys[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 5, Color(0.02, 0.03, 0.07, 0.7))
			c.draw_string(body_font, p + Vector2(kw + 12, 19), keys[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, INK))
	return c

func menu(can_continue: bool) -> int:
	var v := _cover("Соңғы айдаһар", "Ол өскен сайын күшейеді.\nКүшейген сайын сені ұмытады." if g.old else "«Мен сендерді ешқашан\nтастамаймын.»")
	v.get_meta("cover").add_child(_controls())
	v.add_child(_gap(22))
	var list := ["Жалғастыру", "Басынан бастау", "Шығу"] if can_continue else ["Бастау", "Шығу"]
	if not g.old:
		list.insert(list.size() - 1, "Айдаһармен ұшу (сынақ)")
		list.insert(list.size() - 1, "Ашық әлемге қайту")
	var r := await _ask(v, list)
	options = 0
	v.get_meta("cover").queue_free()
	r = r if can_continue else r + 1
	# Жаңа ойында: 2 сынақ алаңы, 3 ашық әлем, 4 шығу. Сыртқа 3, 4 және 2 болып қайтады
	return r if g.old or r < 2 else [3, 4, 2][r - 2]

func finish(title: String, text: String, done := "Бірінші тарау аяқталды.", list := ["Басқа таңдау жасау", "Басынан ойнау", "Шығу"]) -> int:
	var v := _cover(title, text, true)
	var s := _label(21, BRASS, true, title_font)
	s.text = done
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_gap(14))
	v.add_child(s)
	v.add_child(_gap(36))
	var r := await _ask(v, list, true)
	options = 0
	v.get_meta("cover").queue_free()
	return r

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE:
		toggle_pause()
		get_viewport().set_input_as_handled()

func _svg(body: String) -> ImageTexture:
	var img := Image.new()
	img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="22" height="22">%s</svg>' % body)
	return ImageTexture.create_from_image(img)

func _slider(lo: float, hi: float, key: String) -> HSlider:
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.value = g.opts[key]
	s.custom_minimum_size = Vector2(380, 26)
	for k in [["slider", Color(DIM, 0.3)], ["grabber_area", Color("b9703f")], ["grabber_area_highlight", EMBER]]:
		var b := StyleBoxFlat.new()
		b.bg_color = k[1]
		b.content_margin_top = 1.5
		b.content_margin_bottom = 1.5
		s.add_theme_stylebox_override(k[0], b)
	var dia := '<path d="M11 1L21 11L11 21L1 11Z" fill="#0d1020" stroke="%s" stroke-width="1.6"/><path d="M11 6L16 11L11 16L6 11Z" fill="%s"/>'
	s.add_theme_icon_override("grabber", _svg(dia % ["#d9a24e", "#d9a24e"]))
	s.add_theme_icon_override("grabber_highlight", _svg(dia % ["#ff8a3c", "#ff8a3c"]))
	s.value_changed.connect(func(x): g.opts[key] = x; g.apply_opts())
	return s

func toggle_pause() -> void:
	if g.in_menu:
		return
	if pause_box:
		pause_box.queue_free()
		pause_box = null
		get_tree().paused = false
		g.mouse(g.control or g.chase != null)
		g.store()
		return
	get_tree().paused = true
	g.mouse(false)
	pause_box = _full(ColorRect.new())
	pause_box.color = Color(NIGHT, 0.8)
	pause_box.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(pause_box)
	var frame := Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(frame, 0.5, 0.5, 0.5, 0.5, -260, -262, 260, 262)
	frame.draw.connect(func():
		var s := frame.size
		frame.draw_rect(Rect2(Vector2.ZERO, s), Color(NIGHT, 0.88))
		frame.draw_rect(Rect2(Vector2.ZERO, s), Color(BRASS, 0.55), false, 1.2)
		frame.draw_rect(Rect2(Vector2.ONE * 7, s - Vector2.ONE * 14), Color(BRASS, 0.22), false, 1.0)
		for k in 4:
			var corner := Vector2(s.x if k % 2 else 0.0, s.y if k > 1 else 0.0)
			var inward := (s / 2 - corner).sign()
			Orn.horn(frame, corner + inward * 30, 20.0, BRASS, 1.8, Vector2(-inward.x, -inward.y).angle() + PI / 2)
		Orn.divider(frame, Vector2(s.x / 2, 108), 190, BRASS, 15))
	pause_box.add_child(frame)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_place(v, 0, 0, 1, 1, 70, 24, -70, -24)
	frame.add_child(v)
	var t := _label(52, INK, false, title_font)
	t.text = "Үзіліс"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	v.add_child(_gap(52))
	var go := button("Ойынға оралу")
	go.pressed.connect(toggle_pause)
	go.ready.connect(go.grab_focus)
	v.add_child(go)
	v.add_child(_gap(8))
	for it in [["Тышқан сезімталдығы", "sense", 0.3, 2.5], ["Дыбыс", "volume", 0.0, 1.0]]:
		var l := _label(20, DIM)
		l.text = it[0]
		v.add_child(l)
		v.add_child(_slider(it[2], it[3], it[1]))
		v.add_child(_gap(8))
	var q := button("")
	var name_q := func(): q.text = "Графика: " + ("жоғары" if g.opts.high else "жеңіл")
	name_q.call()
	q.pressed.connect(func(): g.opts.high = not g.opts.high; g.apply_opts(); name_q.call())
	v.add_child(q)
	var back := button("Басты мәзір")
	back.pressed.connect(func(): get_tree().paused = false; g.store(); get_tree().reload_current_scene())
	v.add_child(back)
