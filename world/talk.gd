class_name WTalk extends Control
## Сюжеттің экраны: диалог, таңдау, өлшеуіш, жан, қараңғылану.
signal done(i: int)
var ui: WUi
var who: Label
var line: Label
var more: Label
var goal: Label
var box := HBoxContainer.new()
var veil := ColorRect.new()
var art := Control.new()
var hint: Label
var base := ""                      # көріністің өз жазуы
var extra := ""                     # қасындағы заттың жазуы: басымырақ
var chat: Label                     # ойын тоқтамай айтылатын сөз
var queue := []
var voice := ["", "", ""]          # қазір айтылып тұрған сөз: кім, не, көңіл күйі (world/speech.gd оқиды)
var voice_id := 0
var _chat_t := 0.0
var _said := []                     # қазір жазулы тұрған қысқа сөз бен оның ұзақтығы
var talking := false
var asking := false
var auto := false                   # бот: сөзді өзі айналдырады
var hearts := -1
var full := 5
var hurt := 0.0
var meter := {}                     # t жазуы, k мәні 0..1, band жақсы аралық, bad
var cross := -1.0                   # садақтың тартылуы 0..1
var lock := false                   # көздегіш жаудың үстінде
var hit := 0.0                      # оқ тигенін білдіретін белгі
var marks := []                     # жаудың өмір сызығы: {p, k, g, a, w, n, s} (world/fight.gd)
var flame := -1.0                   # балапанның оты: 1 дайын, -1 көрінбейді
var word := ""                      # «Қайтардың!» сияқты қысқа мақтау
var word_t := 0.0
var bars := 0.0
var want_bars := 0.0
var tip := ""                       # көмек пен хабар: экранның жоғарғы жағында
var tip_t := 0.0
var title := ""                     # «Мың жыл бұрын» сияқты үлкен жазу
var title_t := 0.0
var title_n := 1.0
var title_y := .5                    # экранның қай тұсында: .5 ортасы
var lids := 0.0                     # қабақ: 0 көзі ашық, 1 жұмулы
var _shown := 0.0
var _dark := 0.0

func _init(u: WUi) -> void:
	ui = u
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	art.set_anchors_preset(PRESET_FULL_RECT)
	art.mouse_filter = MOUSE_FILTER_IGNORE
	art.draw.connect(_paint)
	veil.set_anchors_preset(PRESET_FULL_RECT)
	veil.mouse_filter = MOUSE_FILTER_IGNORE
	veil.color = Color(.015, .018, .024, 0)
	add_child(veil)
	add_child(art)
	who = ui.label(self, 24, WUi.GOLD, ui.big)
	ui._place(who, .5, 1, .5, 1, -420, -196, 420, -160)
	line = ui.label(self, 28)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ui._place(line, .5, 1, .5, 1, -420, -160, 420, -60)
	more = ui.label(self, 18, WUi.DIM)
	more.text = "E"
	ui._place(more, .5, 1, .5, 1, 430, -160, 470, -130)
	hint = ui.label(self, 23)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui._place(hint, 0, 1, 1, 1, 0, -112, 0, -76)
	goal = ui.label(self, 22, WUi.GOLD)
	ui._place(goal, 0, 0, 0, 0, 50, 68, 700, 100)
	chat = ui.label(self, 25)
	chat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui._place(chat, 0, 1, 1, 1, 0, -166, 0, -130)
	ui._place(box, 0, 1, 1, 1, 0, -150, 0, -90)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 34)
	add_child(box)
	for l in [who, line, more]:
		l.hide()

func _voice(name_: String, text: String, mood: String) -> void:
	voice = [name_, text, mood]
	voice_id += 1

func say(name_: String, text: String, mood := "") -> void:
	_voice(name_, text, mood)
	who.text = name_
	line.text = text
	line.visible_characters = 0
	_shown = 0.0
	talking = true
	for l in [who, line]:
		l.show()

## Адам осы сөзді шамамен қанша секунд оқиды
func time_of(text: String) -> float:
	return .6 + text.length() * .05

func flash(text: String) -> void:
	word = text
	word_t = 1.1

func big(text: String, sec: float, y := .5) -> void:
	title = text
	title_y = y
	title_t = sec
	title_n = sec

## Қысқа сөз: кезекке тұрады, ойынды тоқтатпайды
func bark(list: Array) -> void:
	queue.append_array(list)

func quiet() -> void:
	talking = false
	voice[1] = ""
	for l in [who, line, more]:
		l.hide()

func ask(list: Array) -> void:
	asking = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for i in list.size():
		var b := ui.button(box, list[i], pick.bind(i), 30)
		if i == 0:
			b.grab_focus.call_deferred()

func pick(i: int) -> void:
	if not asking:
		return
	asking = false
	for b in box.get_children():
		b.queue_free()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	done.emit(i)

func next() -> void:
	if not talking:
		return
	if line.visible_characters >= 0 and _shown < line.text.length():
		_shown = 1e6
	else:
		talking = false
		done.emit(0)

func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree() or ui.state != "play" or not talking or not e.is_pressed() or e.is_echo():
		return
	if e is InputEventKey and e.physical_keycode in [KEY_E, KEY_SPACE, KEY_ENTER] or e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT or e is InputEventJoypadButton and e.button_index in [JOY_BUTTON_A, JOY_BUTTON_Y]:
		next()

func tick(dt: float) -> void:
	if talking:
		_shown += dt * 42.0
		line.visible_characters = int(minf(_shown, line.text.length()))
		more.visible = _shown > line.text.length()
		if auto and _shown > line.text.length() + 10:
			next()
	if asking and auto:
		pick(0)
	hint.text = extra if extra != "" else base
	hint.visible = not talking and not asking
	goal.visible = not talking and not asking and want_bars < .5
	if not talking:
		_chat_t -= dt
	if chat.text != "" and not talking and want_bars >= .5:          # кино кадры сөзді бөліп кетті: оқылып үлгермесе, кейін қайта айтылады
		if _chat_t > _said[1] * .5:
			queue.push_front(_said[0])
		_chat_t = 0.0
	if _chat_t <= 0.0:
		if chat.text != "" and not talking:
			voice[1] = ""
		chat.text = ""
		if queue and not talking and not asking and want_bars < .5:          # кино кадрында жазу көрінбейді: сөз соның соңын күтеді
			var q: Array = queue.pop_front()
			chat.text = "%s: %s" % q.slice(0, 2)
			_voice(q[0], q[1], q[2] if q.size() > 2 else "")
			_chat_t = 1.7 + chat.text.length() * .055
			_said = [q, _chat_t]
	chat.visible = not talking and not asking and want_bars < .5
	title_t = maxf(title_t - dt, 0.0)
	if tip_t > 0.0 and want_bars < .5 and not talking:
		tip_t -= dt
	bars = lerpf(bars, want_bars, 1.0 - exp(-dt * 5.0))
	hurt = maxf(hurt - dt * 1.6, 0.0)
	hit = maxf(hit - dt * 4.5, 0.0)
	word_t = maxf(word_t - dt, 0.0)
	art.queue_redraw()

func _paint() -> void:
	var s := art.size
	if lids > .01:
		_lids(s)
	if chat.visible and chat.text != "":
		_plate(chat.text, 25, chat.position.y + 17.0, 1.0)
	if tip_t > 0.0 and want_bars < .5 and not talking and not asking:
		var a := clampf(tip_t * 2.0, 0.0, 1.0)
		_plate(tip, 25, 134.0, a)
		art.draw_string(ui.txt, Vector2(0, 143), tip, HORIZONTAL_ALIGNMENT_CENTER, s.x, 25, Color(WUi.GOLD, a))
	if title_t > 0.0:
		var a := clampf(minf(title_t, title_n - title_t) * 1.4, 0.0, 1.0)
		art.draw_string_outline(ui.big, Vector2(0, s.y * title_y), title, HORIZONTAL_ALIGNMENT_CENTER, s.x, 58, 12, Color(0, 0, 0, .45 * a))
		art.draw_string(ui.big, Vector2(0, s.y * title_y), title, HORIZONTAL_ALIGNMENT_CENTER, s.x, 58, Color(WUi.INK, a))
	if hurt > 0.0:
		art.draw_rect(Rect2(Vector2.ZERO, s), Color(.45, .02, .01, hurt * .35))
	if bars > .01:
		var h := s.y * .085 * bars
		art.draw_rect(Rect2(0, 0, s.x, h), Color(0, 0, 0))
		art.draw_rect(Rect2(0, s.y - h, s.x, h), Color(0, 0, 0))
	for i in maxi(hearts, 0) if want_bars < .5 else 0:
		_heart(Vector2(60 + i * 30, 52), WUi.INK)
	for i in range(maxi(hearts, 0), full) if hearts >= 0 and want_bars < .5 else []:
		_heart(Vector2(60 + i * 30, 52), Color(WUi.INK, .22))
	if meter and not talking:
		var c := Vector2(s.x * .5, 74)
		var w := 300.0
		art.draw_string_outline(ui.txt, c + Vector2(-300, -14), meter.t, HORIZONTAL_ALIGNMENT_CENTER, 600, 21, 6, Color(0, 0, 0, .5))
		art.draw_string(ui.txt, c + Vector2(-300, -14), meter.t, HORIZONTAL_ALIGNMENT_CENTER, 600, 21, Color("f0a27c") if meter.bad else WUi.INK)
		art.draw_rect(Rect2(c.x - w / 2, c.y, w, 5), Color(0, 0, 0, .55))
		if meter.has("band"):
			art.draw_rect(Rect2(c.x - w / 2 + w * meter.band.x, c.y - 3, w * (meter.band.y - meter.band.x), 11), Color(WUi.GOLD, .40))
		art.draw_rect(Rect2(c.x - w / 2, c.y, w * clampf(meter.k, 0, 1), 5), Color("d9653f") if meter.bad else WUi.GOLD)
	if want_bars < .5 and not talking:
		_fight(s)

## Ұрыстың белгілері: жаудың сызығы, дөңгелек көздегіш, балапанның оты
func _fight(s: Vector2) -> void:
	for m in marks:
		var w: float = m.w
		var p: Vector2 = m.p - Vector2(w * .5, 0)
		art.draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(w + 3.0, 7.0)), Color(0, 0, 0, .55 * m.a))
		art.draw_rect(Rect2(p, Vector2(w * m.g, 4.0)), Color(1, .93, .78, .75 * m.a))
		art.draw_rect(Rect2(p, Vector2(w * m.k, 4.0)), Color(WUi.GOLD if m.s else Color("c8432e"), m.a))
		if m.n != "":
			art.draw_string_outline(ui.txt, m.p + Vector2(-150, -10), m.n, HORIZONTAL_ALIGNMENT_CENTER, 300, 19, 5, Color(0, 0, 0, .5))
			art.draw_string(ui.txt, m.p + Vector2(-150, -10), m.n, HORIZONTAL_ALIGNMENT_CENTER, 300, 19, WUi.INK)
	var c := s * .5
	if cross > 0.0:
		var r := lerpf(26.0, 9.0, smoothstep(0.0, 1.0, cross))
		var col := WUi.GOLD if lock else WUi.INK
		art.draw_arc(c, r, 0, TAU, 40, Color(0, 0, 0, .35), 4.0, true)
		art.draw_arc(c, r, 0, TAU, 40, Color(col, .45 + .5 * cross), 1.8, true)
		art.draw_circle(c, 1.9, col)
		if cross >= 1.0:
			for k in 4:
				var d := Vector2.RIGHT.rotated(k * PI / 2)
				art.draw_line(c + d * (r + 3.0), c + d * (r + 7.0), Color(col, .9), 1.8, true)
	if hit > 0.0:
		for k in 4:
			var d := Vector2.RIGHT.rotated(k * PI / 2 + PI / 4)
			art.draw_line(c + d * (15.0 - 4.0 * hit), c + d * (24.0 - 4.0 * hit), Color(1, 1, 1, hit), 2.4, true)
	if word_t > 0.0:
		var a := clampf(word_t * 3.0, 0, 1)
		art.draw_string_outline(ui.big, Vector2(0, s.y * .36), word, HORIZONTAL_ALIGNMENT_CENTER, s.x, 30, 8, Color(0, 0, 0, .45 * a))
		art.draw_string(ui.big, Vector2(0, s.y * .36), word, HORIZONTAL_ALIGNMENT_CENTER, s.x, 30, Color(WUi.GOLD, a))
	if flame >= 0.0:
		var o := Vector2(s.x - 74.0, s.y - 74.0)
		var ready := flame >= 1.0
		art.draw_circle(o, 29.0, Color(.02, .02, .03, .50))
		art.draw_arc(o, 29.0, 0, TAU, 48, Color(WUi.INK, .22), 2.0, true)
		art.draw_arc(o, 29.0, -PI / 2, -PI / 2 + TAU * clampf(flame, 0, 1), 48, Color("ff9a3c") if ready else Color(WUi.INK, .65), 3.0, true)
		var f := Color("ffb04a") if ready else Color(WUi.INK, .35)
		var q := 1.0 + (sin(Time.get_ticks_msec() * .006) * .05 if ready else 0.0)
		var pts := PackedVector2Array()
		for v in [[0, -17], [6, -8], [9, 0], [9, 7], [5, 13], [0, 15], [-5, 13], [-9, 7], [-8, 1], [-4, -3], [-3, -10]]:
			pts.append(o + Vector2(v[0], v[1]) * q)
		art.draw_colored_polygon(pts, f)
		art.draw_string_outline(ui.txt, o + Vector2(-20, 47), "F", HORIZONTAL_ALIGNMENT_CENTER, 40, 18, 5, Color(0, 0, 0, .5))
		art.draw_string(ui.txt, o + Vector2(-20, 47), "F", HORIZONTAL_ALIGNMENT_CENTER, 40, 18, WUi.INK)

## Жұмылып бара жатқан қабақ: үстінен де, астынан да иілген қараңғы шет түседі
func _lids(s: Vector2) -> void:
	var o := (1.0 - lids) * 1.9
	var ink := Color(.012, .010, .014)
	var soft := s.y * lerpf(.16, .05, lids)
	for i in 28:
		var a := i / 28.0
		var b := (i + 1) / 28.0
		var ya := s.y * (.505 - o * .5 * (1.25 - .55 * pow(a * 2.0 - 1.0, 2.0)))
		var yb := s.y * (.505 - o * .5 * (1.25 - .55 * pow(b * 2.0 - 1.0, 2.0)))
		for f in [false, true]:                      # f: астыңғы қабақ
			var q := [Vector2(a * s.x, -2.0), Vector2(b * s.x, -2.0), Vector2(b * s.x, yb), Vector2(a * s.x, ya), Vector2(b * s.x, yb + soft), Vector2(a * s.x, ya + soft)]
			if f:
				q = q.map(func(v): return Vector2(v.x, s.y - v.y))
			if maxf(ya, yb) > -2.0:
				art.draw_colored_polygon(PackedVector2Array([q[0], q[1], Vector2(q[2].x, maxf(q[2].y, .0) if not f else minf(q[2].y, s.y)), Vector2(q[3].x, maxf(q[3].y, .0) if not f else minf(q[3].y, s.y))]), ink)
			if maxf(ya, yb) + soft > 0.0:
				art.draw_polygon(PackedVector2Array([q[3], q[2], q[4], q[5]]), PackedColorArray([ink, ink, Color(ink, 0), Color(ink, 0)]))

## Жазудың астындағы күңгірт жолақ: жарық аспанда да анық оқылады
func _plate(t: String, size_: int, y: float, a: float) -> void:
	var n := ui.txt.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x + 44.0
	art.draw_rect(Rect2((art.size.x - n) * .5, y - 20.0, n, 40.0), Color(.02, .025, .035, .55 * a))

func _heart(p: Vector2, c: Color) -> void:
	art.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -9), p + Vector2(7, 0), p + Vector2(0, 11), p + Vector2(-7, 0)]), c)
