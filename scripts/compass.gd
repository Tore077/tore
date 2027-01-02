class_name Compass extends CanvasLayer
## Жоғарыдағы бағдар мен M пернесімен ашылатын карта.

const NAMES := {"camp": "Гоблин лагері", "lake": "Кракен көлі", "wolf": "Көкбөрі тасы", "giant": "Ұйықтаған алып", "gate": "Элф қақпасы", "auyl": "Ауыл", "grove": "Элф тоғайы", "smith": "Гном ұстаханасы", "ice": "Мұз айдаһарының ұясы", "stone": "Тас айдаһарының ұясы", "wood": "Орман айдаһарының ұясы"}
var g
var bar := Control.new()
var map := Control.new()
var title: Font = preload("res://fonts/Philosopher-Bold.ttf")
var text: Font = preload("res://fonts/AlegreyaSans-Medium.ttf")

func _init(game) -> void:
	g = game
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	for c: Control in [bar, map]:
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	bar.draw.connect(_draw_bar)
	map.draw.connect(_draw_map)
	map.hide()

func open() -> bool:
	return map.visible

func toggle() -> void:
	if map.visible:
		map.hide()
		get_tree().paused = false
	elif g.control and g.world.kind == "valley" and not g.fighting:
		map.show()
		get_tree().paused = true

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_M or (map.visible and e.physical_keycode == KEY_ESCAPE):
			toggle()
			get_viewport().set_input_as_handled()

func _process(_dt: float) -> void:
	bar.visible = g.control and not g.in_menu and not g.fighting and g.world and g.world.kind == "valley" and not map.visible
	bar.queue_redraw()
	if map.visible:
		map.queue_redraw()

func _color(id: String) -> Color:
	if g.done(id): return Color("8f8a88")
	if id in ["camp", "lake", "wolf"]: return Color("6ff0d8")
	if id == "gate": return Color("ff8a3c")
	if id in ["ice", "stone", "wood"]: return Color("d8503a")
	return Color("d9a24e")

func _gem(c: Control, p: Vector2, r: float, col: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r - 2), p + Vector2(r + 2, 0), p + Vector2(0, r + 2), p + Vector2(-r - 2, 0)]), Color("0d1020"))
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), col)

func _draw_bar() -> void:
	var w := 460.0
	var m := Vector2(bar.size.x / 2, 34)
	for i in 23:
		var u := absf(i - 11) / 11.0
		bar.draw_line(m + Vector2((i - 11.5) * w / 23, 16), m + Vector2((i - 10.5) * w / 23, 16), Color(0.85, 0.64, 0.3, 0.85 * (1.0 - u)), 1.5, true)
	bar.draw_colored_polygon(PackedVector2Array([m + Vector2(-5, 21), m + Vector2(5, 21), m + Vector2(0, 14)]), Color("ff8a3c"))
	for it in [["С", PI], ["Ш", PI / 2], ["О", 0.0], ["Б", -PI / 2]]:
		var d := wrapf(it[1] - (g.yaw + PI), -PI, PI)
		if absf(d) < 1.05:
			_word(bar, title, m + Vector2(-d / 1.05 * w / 2, 7), it[0], 19, Color(0.96, 0.92, 0.85, 1.0 - absf(d) / 1.1))
	var best := ""
	var near := 0.16
	for id in Valley.PLACES:
		var to: Vector3 = Kit.flat(Valley.PLACES[id] - g.hero.global_position)
		var d := wrapf(atan2(to.x, to.z) - (g.yaw + PI), -PI, PI)
		if absf(d) < 1.05 and (not g.done(id) or absf(d) < 0.1):
			var c := _color(id)
			c.a = 1.0 - absf(d) / 1.15
			_gem(bar, m + Vector2(-d / 1.05 * w / 2, 16), 6.0, c)
			if absf(d) < near:
				near = absf(d)
				best = id
	if best != "":
		var dist := Kit.flat(Valley.PLACES[best] - g.hero.global_position).length()
		_word(bar, text, m + Vector2(0, 46), "%s, %d м" % [NAMES[best], int(dist)], 18, Color("f6ead8"))

func _word(c: Control, f: Font, p: Vector2, s: String, px: int, col: Color) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	c.draw_string_outline(f, p - Vector2(w / 2, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 6, Color(0.03, 0.04, 0.08, 0.75 * col.a))
	c.draw_string(f, p - Vector2(w / 2, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)

func _draw_map() -> void:
	var sz := map.size
	map.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.03, 0.035, 0.07, 0.86))
	var h := sz.y - 120.0
	var r := Rect2(Vector2(sz.x / 2 - h * 0.425, 76), Vector2(h * 0.85, h))
	map.draw_rect(r.grow(12), Color("2a1c12"))
	map.draw_rect(r.grow(12), Color("d9a24e"), false, 2)
	map.draw_texture_rect(g.world.chart, r, false)
	map.draw_rect(r, Color(0.16, 0.09, 0.04, 0.8), false, 3)
	_word(map, title, Vector2(sz.x / 2, 46), "Ұмытылған аңғар", 34, Color("f6ead8"))
	for f in Valley.FIRES:
		map.draw_circle(r.position + Valley.on_chart(f) * r.size, 4, Color("e8541c"))
	for id in Valley.PLACES:
		var p: Vector2 = r.position + Valley.on_chart(Valley.PLACES[id]) * r.size
		_gem(map, p, 8, _color(id))
		_word(map, text, p + Vector2(0, 27), NAMES[id], 18, Color("fff4dd"))
	var me: Vector2 = r.position + Valley.on_chart(g.hero.global_position) * r.size
	var dir := Vector2(sin(g.yaw), cos(g.yaw)) * -1.0
	map.draw_colored_polygon(PackedVector2Array([me + dir * 15, me + dir.orthogonal() * 8 - dir * 8, me - dir * 3, me - dir.orthogonal() * 8 - dir * 8]), Color("c8221a"))
	_word(map, text, Vector2(sz.x / 2, sz.y - 14), "M: жабу     Жасыл: руна     Қызыл: айдаһар ұясы     Сұр: аяқталған     Нүкте: от", 18, Color("b9aeb0"))
