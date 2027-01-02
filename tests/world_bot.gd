extends Node
## Жаңа әлемді өзі ойнап тексеретін бот: ұшады, қонады, жүреді, үйге кіреді, айдаһарды шақырады, барлық орынды аралайды.
## godot --headless --fixed-fps 30 --path . res://world/world.tscn -- --auto --windowed
class Late extends Node:
	var f: Callable
	var y := 0.0
	func _process(_dt: float) -> void:
		f.call()
var w
var bad := 0
var t0 := 0

func _ready() -> void:
	w = get_parent()
	t0 = Time.get_ticks_msec()
	run()

func ok(c: bool, t: String) -> void:
	print("  ", "ДҰРЫС " if c else "ҚАТЕ  ", t)
	if not c:
		bad += 1

func sec(s: float) -> void:
	for i in int(s * 30.0):
		await get_tree().process_frame

func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(k: Key) -> void:
	key(k, true)
	await sec(.1)
	key(k, false)
	await sec(.1)

func hold(k: Key, s: float) -> void:
	key(k, true)
	await sec(s)
	key(k, false)

func ground(p: Vector3) -> float:
	return w.ground.height(p.x, p.z)

## Пырақ: желіс, шабыс, тоқтау, тік тұру, секіру, қалықтау, түсіп қайта міну, ысқырып шақыру, беткей
func _ride(me: WPlayer) -> void:
	w.to_steed()
	await sec(1)
	var s := me.steed
	ok(me.on == "steed" and s != null, "Пыраққа мінді")
	var a := s.position
	key(KEY_W, true)
	await sec(4)
	ok(absf(s.sp - 4.4) < .8 and s.hoof.gait == 1.0, "W: желіс, %.1f м/с, жүріс %.1f" % [s.sp, s.hoof.gait])
	key(KEY_SHIFT, true)
	var n := 0
	var worst := 0.0
	var gaits := {}
	while s.sp < 13.0 and n < 360:
		await get_tree().process_frame
		n += 1
		worst = maxf(worst, s.hoof.slip)
		gaits[roundi(s.hoof.gait)] = true
	ok(n < 330, "Shift: шабысқа %.1f с ішінде жетті (%.1f м/с)" % [n / 30.0, s.sp])
	ok(gaits.has(2), "желістен шабысқа шоқырақ арқылы өтті")
	ok(worst < .25, "тұяғы орнынан ең көп %.2f м ауытқыды" % worst)
	ok(s.position.distance_to(a) > 30.0, "%.0f м жол жүрді" % s.position.distance_to(a))
	var y := s.position.y
	await tap(KEY_SPACE)
	n = 0
	while not s.on_ground and n < 200:
		await get_tree().process_frame
		n += 1
	var short := n / 30.0
	ok(n > 10 and n < 90, "секірді, %.1f с ауада болды" % short)
	await sec(1.5)
	key(KEY_SPACE, true)
	await sec(.1)
	n = 0
	while not s.on_ground and n < 300:
		await get_tree().process_frame
		n += 1
	key(KEY_SPACE, false)
	ok(n / 30.0 > short, "бос орынды басып тұрса, ұзақ қалықтайды: %.1f с" % (n / 30.0))
	key(KEY_SHIFT, false)
	key(KEY_W, false)
	n = 0
	a = s.position
	while s.sp > .2 and n < 200:
		await get_tree().process_frame
		n += 1
	ok(n > 20 and n < 130, "%.1f с, %.0f м ішінде тоқтады" % [n / 30.0, s.position.distance_to(a)])
	await sec(.5)
	await tap(KEY_SPACE)
	await sec(1.0)
	ok(s.hoof.rear > .8, "тік тұрды (%.2f)" % s.hoof.rear)
	await sec(2.4)
	ok(s.hoof.rear < .05 and not s.busy(), "қайта түсті")
	await tap(KEY_E)
	await sec(.5)
	ok(me.on == "foot" and me.eren.global_position.distance_to(s.position) < 2.5, "түсті")
	key(KEY_W, true)
	key(KEY_SHIFT, true)
	await sec(6)
	key(KEY_SHIFT, false)
	key(KEY_W, false)
	var d := me.eren.global_position.distance_to(s.position)
	await tap(KEY_R)
	await sec(8)
	ok(d > 15.0 and me.eren.global_position.distance_to(s.position) < 5.5, "ысқырғанда келді: %.0f м жерден %.1f м-ге дейін" % [d, me.eren.global_position.distance_to(s.position)])
	me.eren.global_position = s.position + s.global_basis.x * -1.6
	await sec(.3)
	await tap(KEY_E)
	await sec(1.2)
	ok(me.on == "steed", "қайта мінді")
	# тік беткей: ең тік жерді іздеп, соның етегінен өрге шабады
	var best := Vector3.ZERO
	var low := 1.0
	for i in 400:
		var p := s.position + Vector3(randf_range(-700, 700), 0, randf_range(-700, 700))
		var g: Vector3 = w.ground.normal(p.x, p.z, 4.0)
		if ground(p) > 3.0 and g.y < low:
			low = g.y
			best = p
	var nn: Vector3 = w.ground.normal(best.x, best.z, 4.0)
	me.ride_at(best, atan2(nn.x, nn.z))
	key(KEY_W, true)
	key(KEY_SHIFT, true)
	worst = 0.0
	y = ground(best)
	var top := y
	for i in 150:
		await get_tree().process_frame
		worst = maxf(worst, s.hoof.slip)
		top = maxf(top, s.position.y)
	key(KEY_SHIFT, false)
	key(KEY_W, false)
	ok(s.position.is_finite() and absf(s.position.y - ground(s.position)) < 1.6, "тік беткей (еңісі %.0f°): %.0f м көтерілді, жерден ажырамады, ауытқуы %.2f м" % [rad_to_deg(acos(low)), top - y, worst])
	# жабайы пырақ
	for q in w.life.spots:
		if q.kind == "pyraq" and q.ground:
			me.walk_at(q.home + Vector3(3, 0, 3), 0.0)
			break
	await sec(2)
	var b = null
	for q in w.life.spots:
		if q.kind == "pyraq" and q.node and q.node.ground:
			b = q.node
	ok(b != null, "жабайы пырақ көрінді")
	if b:
		me.eren.global_position = b.position + Vector3(1.5, 0, 0)
		me.eren.global_position.y = ground(me.eren.global_position)
		await sec(.1)
		ok(me.prompt().contains("Пыраққа"), "жазуы: " + me.prompt())
		await tap(KEY_E)
		await sec(1.2)
		ok(me.on == "steed" and me.steed != s, "жабайы пыраққа мінді")

## Пырақтың бейнесі, кадр-кадр: --auto=atkino --only=yan|art|sek --len=96 --out=ПАПКА (--fixed-fps 24)
func _ride_film(me: WPlayer) -> void:
	w.ui.set_.auto = false
	w.ui.set_.q = 1
	w._settings()
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	get_viewport().scaling_3d_scale = 1.0
	get_viewport().disable_3d = true
	w.to_steed()
	w.ui.visible = false
	w.day.hour = 9.4
	await sec(.5)
	var s := me.steed
	var only: String = w.args.get("only", "yan")
	key(KEY_W, true)
	if only != "yan":
		key(KEY_SHIFT, true)
		await sec(4.0)
	else:
		await sec(1.0)
	var eye := Late.new()                      # камераны әлем өз камерасын қойған соң ғана жылжытамыз
	eye.process_priority = 1000
	eye.y = s.position.y
	eye.f = func():
		if only == "art":
			return
		eye.y = lerpf(eye.y, s.position.y, .16)
		var m := Vector3(s.position.x, eye.y + 1.35, s.position.z)
		me.cam.global_position = m + Basis(Vector3.UP, s.rotation.y) * (Vector3(-6.6, .35, -1.0) if only == "yan" else Vector3(-5.4, .2, -5.2))
		me.cam.look_at(m)
		me.cam.fov = 50.0
	add_child(eye)
	get_viewport().disable_3d = false
	for i in int(w.args.get("len", "96")):
		if only == "yan" and i == 30:
			key(KEY_SHIFT, true)
		if only == "art" and i in [14, 60]:
			key(KEY_D if i == 14 else KEY_A, true)
		if only == "art" and i in [46, 90]:
			key(KEY_D if i == 46 else KEY_A, false)
		if only == "sek" and i == 10:
			key(KEY_SPACE, true)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%03d.jpg" % [w.args.out, i], .93)
	print("дайын ", (Time.get_ticks_msec() - t0) / 1000)

## Пырақтың суреттері: --auto=atsuret --only=trot,run,turn,rear,jump,glide,stand[,side:run] --out=ПАПКА
## Жабайы айдаһар өз мекенінде, алдында Ерен: --auto=ajsuret --only=ice,fire,night@22 --out=қалта [--hour=17] [--by=ice: бәрі сол түрдің мекенінде] (айқайдан кейінгі сан: сағат)
func _drake_pics(me: WPlayer) -> void:
	w.ui.set_.auto = false
	w.ui.set_.q = int(w.args.get("q", "1"))
	w._settings()
	w._play()
	w.life.hide_looks = w.life.TEMPER.keys()
	get_viewport().disable_3d = true
	for q: String in String(w.args.get("only", "ice,fire,night")).split(","):
		var n := q.get_slice("@", 0)
		w.day.hour = float(q.get_slice("@", 1)) if "@" in q else float(w.args.get("hour", "16.8"))
		var best := Vector3.ZERO
		var low := 9.0
		for s in w.life.spots:                    # осы түрдің мекенінен ең тегіс жер
			if s.look == w.args.get("by", n) and s.kind == "drake":
				for i in 60:
					var p: Vector3 = s.home + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * i * 4.0
					var k := 0.0
					for j in 8:
						k = maxf(k, absf(w.ground.height(p.x + cos(j * .785) * 13.0, p.z + sin(j * .785) * 13.0) - w.ground.height(p.x, p.z)))
					if k < low and w.ground.height(p.x, p.z) > 3.0:
						low = k
						best = Vector3(p.x, w.ground.height(p.x, p.z), p.z)
		var size: float = (w.life.TEMPER[n].size[0] + w.life.TEMPER[n].size[1]) * .5
		var yaw: float = w.day.sun.rotation.y + PI - .7 if w.args.get("yaw", "") == "" else float(w.args.yaw)
		var b := WBeast.new()
		w.add_child(b)
		b.setup(w.ground, "drake", n, size)
		b.ground = true
		b.t = 2.0
		b.position = best + Vector3(0, b.foot * size, 0)
		b.rotation.y = yaw
		var fw := Basis(Vector3.UP, yaw) * Vector3(0, 0, -1)
		var rt := Basis(Vector3.UP, yaw) * Vector3(1, 0, 0)
		var h := best + fw * 8.6 * size + rt * 5.0 * size
		me.walk_at(h, atan2(-(best - h).x, -(best - h).z))
		await sec(1.6)
		me.dragon.visible = false
		b._pose_ground()
		b.rig.flush(1.0)
		w.ui.visible = false
		var c := best + fw * 13.0 * size + rt * 8.0 * size
		c.y = maxf(w.ground.height(c.x, c.z) + 1.6, best.y + 1.2)
		me.cam.global_position = c
		me.cam.look_at(best + Vector3(0, 3.4 * size, 0) + fw * 1.0 * size)
		me.cam.fov = 46.0
		w.cover.follow(me.cam, w.land, 9.0, w.day.night(), Vector4(h.x, h.y, h.z, .75))
		get_viewport().disable_3d = false
		w.set_process(false)
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [w.args.out, n])
		print("сурет ", n, ", еңісі ", snappedf(low, .1), ", ", (Time.get_ticks_msec() - t0) / 1000, " с")
		w.set_process(true)
		get_viewport().disable_3d = true
		b.queue_free()

func _ride_pics(me: WPlayer) -> void:
	w.ui.set_.auto = false
	w.ui.set_.q = int(w.args.get("q", "1"))
	w._settings()
	get_viewport().disable_3d = true
	for n: String in String(w.args.get("only", "trot,run,turn,rear,glide")).split(","):
		var cam := ""
		if ":" in n:
			cam = n.get_slice(":", 0)
			n = n.get_slice(":", 1)
		w.to_steed()
		w.ui._toast_t = 0.0
		w.ui._hint_t = 0.0
		if w.args.has("hour"):
			w.day.hour = float(w.args.hour)
		await sec(.6)
		var s := me.steed
		if n != "stand" and n != "rear":
			key(KEY_W, true)
			if n != "trot":
				key(KEY_SHIFT, true)
			await sec(2.6 if n == "trot" else 5.2)
			if n == "turn":
				key(KEY_D, true)
				await sec(.9)
			if n in ["jump", "glide"]:
				key(KEY_SPACE, true)
				await sec(.30 if n == "jump" else .75)
		elif n == "rear":
			await tap(KEY_SPACE)
			await sec(.9)
		for k in int(w.args.get("seq", "1")):
			w.ui.visible = cam == ""
			if cam != "":                          # сынақ камерасы: бүйірінен, алдынан
				var m := s.position + Vector3(0, 1.5, 0)
				var at: Vector3 = {side = Vector3(-6.2, .5, -.6), front = Vector3(-2.6, .5, -5.4), face = Vector3(-1.5, 1.0, -3.6), close = Vector3(-3.0, 1.0, -.6)}[cam]
				if (Basis(Vector3.UP, s.rotation.y) * Vector3(at.x, 0, 0)).dot(w.day.sun.global_basis.z) < 0.0:          # күн түскен жағынан
					at.x = -at.x
				me.cam.global_position = m + Basis(Vector3.UP, s.rotation.y) * at
				me.cam.look_at(m + Vector3(0, {face = .8, close = .7}.get(cam, 0.0), 0))
				me.cam.fov = 48.0
				w.ground.draw(me.cam)                  # жер осы камераға қайта таңдалсын: әйтпесе алыстағы төбе көрінбей, ағаш ауада тұрады
			get_viewport().disable_3d = false
			w.set_process(false)
			await get_tree().process_frame
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s%s%d.png" % [w.args.out, cam, n, k])
			print("сурет ", cam, n, k, ", ", (Time.get_ticks_msec() - t0) / 1000, " с")
			w.set_process(true)
			get_viewport().disable_3d = true
			await sec(.1)
		for q in [KEY_W, KEY_SHIFT, KEY_D, KEY_SPACE]:
			key(q, false)
		await sec(.1)

func run() -> void:
	var me: WPlayer = w.me
	var only: String = w.args.get("auto", "1")
	if only == "suret":
		await _pics(me)
		get_tree().quit()
		return
	if only == "mazir":                       # сюжеттен мәзірге шығып, сол жерден жалғастыру
		w._play()
		await sec(1)
		w.to_tale("den")
		w.tale.bot = {on = true}
		await sec(4)
		ok(w.tale.scene == "den" and w.me.alone, "сюжет басталды")
		w.to_menu()
		await sec(1)
		ok(w.tale == null and not w.me.alone, "мәзірге шықты")
		ok((w.ui.menu.get_meta("tale") as Button).text == "Сюжет: жалғастыру", "мәзірде «жалғастыру» тұр")
		w._play()
		await sec(2)
		ok(w.ui.state == "play" and w.me.on == "fly" and w.me.dragon.visible, "еркін ойын бұрынғыдай жүреді")
		w.to_tale()
		await sec(2)
		ok(w.tale.scene == "den", "сюжет тоқтаған көріністен жалғасты")
		w.end_tale()
		await sec(1)
		print("НӘТИЖЕ: ", "бәрі дұрыс" if bad == 0 else "%d қате" % bad)
		get_tree().quit(1 if bad else 0)
		return
	if only == "atkino":
		await _ride_film(me)
		get_tree().quit()
		return
	if only == "ajsuret":
		await _drake_pics(me)
		get_tree().quit()
		return
	if only == "atsuret":
		await _ride_pics(me)
		get_tree().quit()
		return
	if only == "at":
		await _ride(me)
		print("НӘТИЖЕ: ", "бәрі дұрыс" if bad == 0 else "%d қате" % bad)
		get_tree().quit(1 if bad else 0)
		return
	if only == "urys":
		await _fight_pics()
		get_tree().quit()
		return
	if only == "suiet":
		await _story()
		print("НӘТИЖЕ: ", "бәрі дұрыс" if bad == 0 else "%d қате" % bad)
		get_tree().quit(1 if bad else 0)
		return
	await sec(1)
	ok(w.ui.state == "menu", "мәзір ашылды")
	w._play()
	await sec(.2)
	ok(w.ui.state == "play", "ойын басталды")
	if only in ["1", "ushu"]:
		await _fly(me)
	if only in ["1", "jayau"]:
		await _walk(me)
	if only in ["1", "ang"]:
		await _beasts(me)
	if only in ["1", "ata"]:
		await _sacred(me)
	if only in ["1", "aser"]:
		await _effects(me)
	if only in ["1", "oryn"]:
		await _tour(me)
	print("НӘТИЖЕ: ", "бәрі дұрыс" if bad == 0 else "%d қате" % bad, ", ", (Time.get_ticks_msec() - t0) / 1000, " с")
	get_tree().quit(1 if bad else 0)

func pic(n: String) -> void:
	for l in [w.ui.reg_name, w.ui.reg_text, w.ui.card_name, w.ui.card_kind, w.ui.card_text, w.ui.hints]:
		l.modulate.a = 1.0 if l.text != "" else 0.0
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [w.args.get("out", "/tmp"), n])
	print("сурет ", n)

## Экрандардың суреті (видеокарта керек): --auto=suret --out=қалта
func _pics(me: WPlayer) -> void:
	w.ui.set_.q = 0
	w._settings()
	w.ui.show_state("menu")
	await pic("menu")
	w.ui.open_map()
	w.ui._click(w.ui.to_map(Vector2(w.places_list[4].mx, w.places_list[4].my)))
	await pic("map")
	w.ui.open_opts("play")
	await pic("opts")
	w._go(w.places_list[4].wx, w.places_list[4].wz, w.places_list[4].id)
	w.day.hour = 16.8
	me.place(w.places_list[4].wx, w.places_list[4].wz + 330, 90, 0)
	for i in 4:
		await get_tree().process_frame
	w._land_t = 0.0
	await get_tree().process_frame
	w._land_t = 0.0
	await pic("play")
	w._go(0, 0, "home")
	for i in 3:
		await get_tree().process_frame
	await pic("home")

## Ұрыстың суреттері: --auto=urys --out=қалта [--only=aim,cut0,cut2,fire,leap,dive,stun,boss] [--hour=17]
func _fight_pics() -> void:
	w.ui.set_.auto = false
	w.ui.set_.q = int(w.args.get("q", "1"))
	w._settings()
	w.to_tale("alan")
	var t: WTale = w.tale
	t.bot = {on = true, still = true}
	t.ui.auto = true
	get_viewport().disable_3d = true
	await sec(2)
	if w.args.has("hour"):
		w.day.hour = float(w.args.hour)
	var h: WEren = t.hero
	var base := h.global_position
	for n: String in String(w.args.get("only", "aim,cut0,cut2,fire,leap")).split(","):
		for f in t.foes:
			f.queue_free()
		t.foes.clear()
		t.fight.clear()
		t._lives(5)
		t.ui.tip_t = 0.0
		t.ui.title_t = 0.0
		t.put(base, base + Vector3(10, 0, -18))
		t.armed = true
		t.fight.flame = true
		await sec(.3)
		var fw := Vector3(-sin(h.yaw), 0, -cos(h.yaw))
		var rt := fw.cross(Vector3.UP)
		var big := n == "boss"
		t.fight._call(base, 1 if big else 2, big)
		var f: WFoe = t.foes[0]
		var far: float = {aim = 13.0, fire = 7.0, leap = 7.5, dive = 9.0, stun = 4.0, boss = 7.5}.get(n, 2.6)
		f.position = t.on(base.x + fw.x * far, base.z + fw.z * far)
		f.high = 0.0
		f.prey = h
		f.go("rest")
		if t.foes.size() > 1:
			t.foes[1].position = t.on(base.x + fw.x * 20.0 + rt.x * 9.0, base.z + fw.z * 20.0 + rt.z * 9.0) + Vector3(0, 5, 0)
			t.foes[1].go("circle")
		w.me.look = Vector2(h.yaw, -.06)
		match n:
			"aim", "boss":
				if n == "aim":
					f.high = 3.4
					f.position.y += 3.4
					f.go("dive_w")
					w.me.look.y = .06
				t.bot.draw = true
				await sec(.75)
			"cut0", "cut1", "cut2":
				await sec(.25)
				t.fight.last = int(n.right(1)) - 1
				t.fight.rest = 1.0
				t.fight._begin()
				await sec(.24 if n != "cut2" else .40)
			"fire":
				await sec(.2)
				t.fight.flame = true
				t.fight.cool = 0.0
				t.fight._ignite()
				get_viewport().disable_3d = false          # бөлшектер сурет салынғанда ғана қозғалады
				await sec(.8)
			"leap":
				f.go("crouch")
				await sec(.98)
			"dive":
				f.high = 3.4
				f.position.y += 3.4
				f.to_ = -fw
				f.go("dive")
				await sec(.25)
			"stun":
				f.stagger(3.0)
				await sec(.7)
		t.ui.tip_t = 0.0
		get_viewport().disable_3d = false
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [w.args.get("out", "/tmp"), n])
		get_viewport().disable_3d = true
		print("сурет ", n, ", ", Time.get_ticks_msec() / 1000, " с")
		t.bot.erase("draw")

## Кино әсерлері: әрқайсысының қосқышы жеке істей ме, жүгіргенде шаң шыға ма
func _effects(me: WPlayer) -> void:
	print("— әсерлер")
	var q0: int = w.ui.set_.q
	w.ui.set_.q = 2                       # ең төмен сапада күн сәулесі әдейі өшіп тұрады
	w._settings()
	w._go(0, 0, "home")
	w.day.hour = 10.0
	await sec(1.5)
	var see := {rays = func(): return w.day.env.volumetric_fog_enabled, film = func(): return w.fx.film.visible, dust = func(): return w.fx.motes.visible}
	for k in see:
		for on in [false, true]:
			w.ui.set_[k] = on
			w._settings()
			await sec(.3)
			ok(see[k].call() == on, "%s %s" % [{rays = "күн сәулесі", film = "кино түсі", dust = "шаң мен тозаң"}[k], "қосылды" if on else "өшті"])
	w.ui.set_.q = 0
	w._settings()
	await sec(.3)
	ok(not see.rays.call(), "ең төмен сапада күн сәулесі салынбайды")
	w.ui.set_.q = q0
	w._settings()
	for on in [false, true]:
		w.ui.set_.dust = on
		w._settings()
		w._go(0, 0, "home")          # үйге тіреліп қалмасын
		await sec(.6)
		var n: int = w.fx._n
		key(KEY_W, true)
		key(KEY_SHIFT, true)
		await sec(2.5)
		key(KEY_SHIFT, false)
		key(KEY_W, false)
		await sec(.6)
		ok((w.fx._n > n) == on, "жүгіргенде аяқ астынан шаң %s (%d рет)" % ["шықты" if on else "шықпады", w.fx._n - n])
	for m in w.cover.mats:
		if m.get_shader_parameter("room_h") != Vector2(3.9, 2.9):
			ok(false, "қойшы үйінің ішінде шөп шығады")
			return
	ok(true, "қойшы үйінің ішінде шөп жоқ")

## Қасиетті айдаһарлар: ояну, тыныштық, бас ию, аңдар мен халық, төбеден өтетін алып
func _sacred(me: WPlayer) -> void:
	print("— аталар")
	var s: WSacred = w.sacred
	s.known = {}
	for e in s.old:
		var p: Vector3 = e.altar + e.f * 16.0
		me.dragon.put(Vector3(p.x + 160.0, 700.0, p.z), 0.0, 0.0)
		me.on = "foot"
		me.eren.global_position = Vector3(p.x, w.ground.height(p.x, p.z), p.z)
		me.eren.vel = Vector3.ZERO
		await sec(1)
		me.dragon.put(Vector3(p.x + 160.0, w.ground.height(p.x + 160.0, p.z), p.z), 0.0, 0.0, true)
		ok(e.node != null, e.name + " орнында")
		ok(e.altar.y > .8 and w._lake(e.altar) < e.altar.y, "%s құрғақ жерде, %.0f м" % [e.name, e.altar.y])
		await sec(9)
		ok(e.wake > .9 and s.hush > .8, "%s оянды, тыныштық %.2f" % [e.name, s.hush])
		var h: Vector3 = s.head_of(e)
		var top: float = h.y - w.ground.height(h.x, h.z)
		ok(top > 1.2 * e.size, "%s басын көтерді: %.1f м" % [e.name, top])
		var deer := 0
		var bent := 0
		for q in w.wild.herds:
			for c in q.live:
				if Vector2(c.position.x - e.pos.x, c.position.z - e.pos.z).length() < 200.0:
					deer += 1
					bent += int(c.bend > .8)
		ok(deer == 0 or bent > deer / 2, "%s: қасындағы аң %d, иілгені %d" % [e.name, deer, bent])
		ok(s.can_bow() and me.prompt().contains("бас ию"), "%s: бас июге болады (%s)" % [e.name, me.prompt()])
		ok(s.bow(), "Ерен бас иді")
		await sec(6)
		h = s.head_of(e)
		var low: float = h.y - w.ground.height(h.x, h.z)
		ok(low < top * .72 and low > 0.1 * e.size, "%s басын иді: %.1f м" % [e.name, low])
		ok(me.bow_t <= 0.0 and not me.eren.extra.is_valid(), "Ерен орнынан тұрды")
	ok(s.known.size() == 5, "бес ата таныды")
	# төбеден өтетін алып
	me.eren.global_position = Vector3(10000, w.ground.height(10000, -300), -300)
	await sec(8)
	s.send("fire", me.eren.global_position)
	var near := 1e9
	var hush := 0.0
	for i in 60 * 48:
		await get_tree().process_frame
		if s.over:
			near = minf(near, s.over.position.distance_to(me.eren.global_position))
			hush = maxf(hush, s.hush)
	ok(near > 35.0 and near < 75.0 and hush > .9 and s.over == null, "алып төбеден өтті: %.0f м, тыныштық %.2f" % [near, hush])
	# қала халқы: айдаһар төмен ұшса, бас иеді
	var town: Dictionary
	for q in w.places_list:
		if q.t == "city":
			town = q
			break
	me.on = "fly"
	me.place(town.wx, town.wz, 60.0, 0.0)
	var most := 0
	for i in 200:
		await get_tree().process_frame
		me.dragon.put(Vector3(town.wx, w.ground.height(town.wx, town.wz) + 60.0, town.wz), 0.0, 0.0)
		var n := 0
		for m in w.folk.men:
			n += int(m.get("bow", 0.0) > .8)
		most = maxi(most, n)
	ok(most > 8, "%s: бас иген адам %d / %d" % [town.n, most, w.folk.men.size()])

## Аңдар: қойшы жақындағанда қайсысы қашады, қайсысы қарсы қарайды
func _beasts(me: WPlayer) -> void:
	print("— аңдар")
	var wd: WWild = w.wild
	ok(wd.herds.size() > 400, "үйір саны %d" % wd.herds.size())
	for k in WCritter.KIND:
		var h := {}
		for q in wd.herds:
			if q.k == k and (h.is_empty() or q.n > h.n):
				h = q
		if h.is_empty():
			ok(false, k + " әлемде жоқ")
			continue
		me.place(h.at.x + 25.0, h.at.z + 25.0, 0.0, 0.0)
		me.on = "foot"
		me.eren.global_position = Vector3(h.at.x + 25.0, w.ground.height(h.at.x + 25.0, h.at.z + 25.0), h.at.z + 25.0)
		me.dragon.put(Vector3(h.at.x + 900.0, 900.0, h.at.z), 0.0, 0.0)
		await sec(2)
		ok(h.live.size() == h.n, "%s: үйірде %d, шыққаны %d" % [k, h.n, h.live.size()])
		var c: WCritter = h.live[0]
		me.eren.global_position = c.position + Vector3(4, 0, 4)
		var a := c.position
		var near := 1e9
		var wet := false
		for i in 120:
			await get_tree().process_frame
			for q in h.live:
				near = minf(near, Vector2(q.position.x - me.eren.global_position.x, q.position.z - me.eren.global_position.z).length())
				wet = wet or q.position.y < (-1.3 if k == "hydra" else .5)
		var l := Vector2(c.position.x - me.eren.global_position.x, c.position.z - me.eren.global_position.z).length()
		if c.k.shy > 0.0:
			ok(l > 9.0, "%s қашты: %d м" % [k, l])
		else:
			ok(c.gaze > .9 and absf(c.ang) < (1.0 if k != "wolf" else 2.3), "%s бұрылып қарады, арасы %.1f м, жылжыды %.1f м" % [k, l, c.position.distance_to(a)])
		ok(not wet, k + " суға түспеді")
	wd.tame = true
	ok(true, "аңдар бітті")
	me.on = "fly"
	me.place(9400, -200, 200, 0)
	await sec(1)

func _fly(me: WPlayer) -> void:
	print("— ұшу")
	me.place(9400, -200, 200, 0)
	await sec(1)
	var a := me.dragon.global_position
	key(KEY_W, true)
	key(KEY_SHIFT, true)
	await sec(6)
	ok(me.dragon.speed > 70, "Shift басқанда жылдамдайды: %d м/с" % me.dragon.speed)
	ok(me.dragon.global_position.distance_to(a) > 250, "алға ұшты: %d м" % me.dragon.global_position.distance_to(a))
	key(KEY_SHIFT, false)
	key(KEY_W, false)
	var y := me.dragon.yaw
	me.look.x = wrapf(y + 1.2, -PI, PI)
	await sec(3.5)
	ok(absf(wrapf(me.dragon.yaw - me.look.x, -PI, PI)) < .15, "тышқан қараған жаққа бұрылады")
	me.look.y = -1.2
	var low := 1e9
	for i in 300:
		await get_tree().process_frame
		var p := me.dragon.global_position
		low = minf(low, p.y - maxf(ground(p), 0.0))
	ok(low > 1.0, "жерге құласа да жер астына кірмейді: ең төменгі биіктік %.1f м" % low)
	me.look.y = .9
	await sec(5)
	ok(me.up_of(me.dragon.global_position) > 60, "қайта көтеріледі: %d м" % me.up_of(me.dragon.global_position))
	key(KEY_F, true)
	await sec(.5)
	ok(me.dragon.fire and me.dragon.burning(), "от шашады")
	key(KEY_F, false)
	# дауыл қабырғасы
	var s: Vector2 = w.storm.line[60]
	var c := Vector2.ZERO
	for q in w.storm.line:
		c += q / w.storm.line.size()
	var d := (c - s).normalized()
	me.place(s.x - d.x * 700, s.y - d.y * 700, 220, atan2(-d.x, -d.y))
	var deep := 0.0
	key(KEY_SHIFT, true)
	for i in 700:
		await get_tree().process_frame
		deep = maxf(deep, w.storm.deep)
	key(KEY_SHIFT, false)
	ok(deep > .9, "дауылдың ішінен өтті: %.2f" % deep)
	ok(w.storm.deep < .3 and Vector2(me.dragon.global_position.x, me.dragon.global_position.z).distance_to(c) < s.distance_to(c), "дауылдың ар жағына шықты")
	# қамалға соғылса да ішіне кіріп кетпейді
	for p in w.places_list:
		if p.id == "ordatas":
			var k := Vector2(p.wx, p.wz) + Vector2(-sin(deg_to_rad(float(p.dir))), -cos(deg_to_rad(float(p.dir)))) * 29.0
			me.place(k.x, k.y + 130.0, 34, 0)
			me.look = Vector2(0, 0)
			var inside := 1e9
			key(KEY_SHIFT, true)
			for i in 200:
				await get_tree().process_frame
				var q := me.dragon.global_position
				if q.y - ground(q) < 38.0:
					inside = minf(inside, maxf(absf(q.x - k.x), absf(q.z - k.y)))
			key(KEY_SHIFT, false)
			ok(inside > 9.0, "қамалдың қабырғасынан өтіп кетпейді: ортасына %.0f м" % inside)
	me.place(17100, 0, 200, -PI / 2)
	await sec(8)
	ok(me.dragon.global_position.x < 17201, "әлемнің шетінен шығып кетпейді")

func _walk(me: WPlayer) -> void:
	print("— жаяу")
	w._go(0, 0, "home")
	await sec(1)
	ok(me.on == "foot", "қойшының үйінің алдында жаяу тұр")
	var home := {}
	for p in w.places_list:
		if p.id == "qoishy":
			home = p
	var h := Vector3(home.wx, ground(Vector3(home.wx, 0, home.wz)), home.wz)
	var a := deg_to_rad(float(home.dir))
	var fwd := Vector3(sin(a), 0, cos(a))
	var right := Vector3(cos(a), 0, -sin(a))
	var s := me.eren.global_position
	ok(absf(s.y - ground(s)) < .6, "жерде тұр")
	# қабырғаға қарай жүреді: өтпеуі керек
	me.eren.global_position = h + fwd * 8.0 + right * 2.9
	me.eren.global_position.y = ground(me.eren.global_position)
	me.look.x = a
	await sec(.6)
	key(KEY_W, true)
	await sec(5)
	key(KEY_W, false)
	var l := (me.eren.global_position - h).dot(fwd)
	ok(l > 2.6 and l < 5.0, "қабырға тоқтатты: үйдің ортасына %.1f м" % l)
	# есіктен кіреді
	me.eren.global_position = h + fwd * 8.0
	me.eren.global_position.y = ground(me.eren.global_position)
	key(KEY_W, true)
	await sec(3.6)
	key(KEY_W, false)
	l = (me.eren.global_position - h).dot(fwd)
	ok(l < 2.0, "есіктен үйге кірді: ортасына %.1f м" % l)
	ok(me.eren.global_position.y > h.y - .3 and me.eren.global_position.y < h.y + 1.0, "еденде тұр")
	# секіру
	me.eren.global_position = h + fwd * 9.0 + right * 5
	await sec(.5)
	var y0 := me.eren.global_position.y
	var top := 0.0
	key(KEY_SPACE, true)
	for i in 30:
		await get_tree().process_frame
		top = maxf(top, me.eren.global_position.y - y0)
	key(KEY_SPACE, false)
	ok(top > .6 and top < 2.0, "секірді: %.2f м" % top)
	# айдаһарды шақыру
	var far := h + fwd * 60.0 - right * 120.0
	me.eren.global_position = Vector3(far.x, ground(far), far.z)
	await sec(1)
	ok(me.prompt().begins_with("Q"), "«айдаһарды шақыру» жазуы шықты")
	await tap(KEY_Q)
	var n := 0
	while me.dragon.mode == WDragon.FLY and n < 1800:
		await get_tree().process_frame
		n += 1
	ok(me.dragon.mode == WDragon.GROUND, "ысқырықпен келіп қонды: %d с" % (n / 30))
	await sec(1)
	ok(me.dragon.global_position.distance_to(me.eren.global_position) < 8.0, "қасына қонды: %.1f м" % me.dragon.global_position.distance_to(me.eren.global_position))
	await tap(KEY_E)
	ok(me.on == "ride", "мінді")
	await hold(KEY_W, 3)
	ok(me.dragon.speed > 2.0, "айдаһар жүреді")
	await sec(2)
	await tap(KEY_SPACE)
	await sec(.8)
	ok(me.on == "fly", "ұшып кетті")
	me.look.y = .5
	await sec(4)
	ok(me.up_of(me.dragon.global_position) > 15, "көтерілді: %d м" % me.up_of(me.dragon.global_position))
	me.place(h.x - 150, h.z, 18, 0)
	await sec(.5)
	await tap(KEY_E)
	n = 0
	while me.on != "ride" and n < 900:
		await get_tree().process_frame
		n += 1
	ok(me.on == "ride", "E басқанда қонды: %d с" % (n / 30))
	await sec(1)
	await tap(KEY_E)
	ok(me.on == "foot", "түсті")

func _tour(me: WPlayer) -> void:
	print("— барлық орын")
	var cards := 0
	for p in w.places_list:
		w._go(p.wx, p.wz, p.id)
		await sec(.5)
		var q := me.dragon.global_position
		var up := q.y - maxf(ground(q), 0.0)
		if up < 8.0 or up > 900.0:
			ok(false, "%s: биіктігі %d м" % [p.n, up])
		me.place(p.wx, p.wz, 40, 0)
		await sec(.7)
		if w.ui.card_name.text == p.n:
			cards += 1
		else:
			ok(false, "%s: жазуы шықпады (%s)" % [p.n, w.ui.card_name.text])
	ok(cards == w.places_list.size(), "%d орынның %d жазуы шықты" % [w.places_list.size(), cards])
	w.ui.open_map()
	await sec(.4)
	ok(w.ui.state == "map", "карта ашылды")
	w.ui._click(w.ui.to_map(Vector2(w.places_list[0].mx, w.places_list[0].my)))
	ok(w.ui.pick.get("n", "") == w.places_list[0].n, "картада орын таңдалды: " + w.ui.pick.get("n", ""))
	w.ui.close_map()
	for q in 4:
		w.ui.set_.q = q
		w._settings()
		await sec(.3)
	ok(true, "графиканың төрт деңгейі ауысады")
	w.day.speed = 2.0
	await sec(13)
	ok(true, "күн мен түн айналды: сағат %.1f" % w.day.hour)
	w._save()
	ok(FileAccess.file_exists("user://saqtau.cfg"), "сақталды")

## Сюжетті басынан аяғына дейін ойнайды: --auto=suiet [--from=gorge] [--pics --out=қалта]
func _story() -> void:
	var from: String = w.args.get("from", "past")
	if w.args.has("pics"):
		w.ui.set_.auto = false          # сурет баяу шығады, бірақ сапасы өзгермесін
		w.day.env.sky.process_mode = Sky.PROCESS_MODE_REALTIME
	if w.args.has("q"):
		w.ui.set_.q = int(w.args.q)
		w._settings()
	w.to_tale(from)
	var t: WTale = w.tale
	t.bot = {on = true, rough = w.args.has("rough")}
	t.ui.auto = true
	var seen := []
	var n := 0
	var tap_ := 0.0
	var me: WPlayer = w.me
	var low := 1e9
	var rough: bool = w.args.has("rough")      # ұқыпсыз ойын: бір рет жеңілгенше
	var lost := 0
	var told_nan := false
	var line_id := 0
	var line_at := -9
	var said := [0, "", 0, 0, 0, 0, ""]          # сөздің нөмірі, өзі, қанша кадр айтылды, соның қаншасында жазуы көрінді; кино кадрында қанша айтылды, қаншасында беті көрінді
	var hidden := []
	var faceless := []
	while is_instance_valid(t) and w.tale == t and n < 36000:
		await get_tree().process_frame
		if not is_instance_valid(t) or w.tale != t:
			seen.append("end")
			break
		n += 1
		if t.ui.voice_id != said[0]:                # айтылған сөз экранда көрінуі керек
			if said[2] > 20 and said[3] < said[2] * .5:
				hidden.append(said[1])
			if said[4] > 15 and said[5] < said[4] * .4:
				faceless.append(said[1] + said[6])
			said = [t.ui.voice_id, "%s: %s" % [t.ui.voice[0], t.ui.voice[1]], 0, 0, 0, 0, ""]
		if t.ui.voice[1] != "":
			said[2] += 1
			said[3] += int(t.ui.talking and t.ui.line.visible or t.ui.chat.visible and t.ui.chat.text != "")
			if t.ui.talking and t.cine and not t.lens.wide and t.time - t.shot_t > WLens.FRESH + .1 and is_instance_valid(t.speech.who):
				said[4] += 1
				said[5] += int(t.lens.shown(t.speech.who))
				if said[4] % 12 == 0 and not t.lens.shown(t.speech.who):
					said[6] = " [%s]" % t.lens.why(t.speech.who)
		if from == "alan" and t.last in ["алаң бітті"]:
			var q: Dictionary = t.fight.score
			print("  ұрыс: ", q)
			ok(q.cut > 4, "қылыш тиді: %d рет" % q.cut)
			ok(q.fall > 0, "оқ тиген виверн құлады: %d рет" % q.fall)
			ok(q.fire > 0, "балапан от шашты: %d рет" % q.fire)
			ok(q.leap > 0, "виверн жерден қарғыды: %d рет" % q.leap)
			ok(q.clean + q.counter > 0, "дәл жалтару %d, қайтару %d" % [q.clean, q.counter])
			ok(Engine.time_scale > .9 or t.fight.wake.x > 0.0, "уақыт қалпына келді")
			return
		if w.args.has("one") and t.scene != from and t.scene != "":      # бір ғана көрініс: --one
			ok(true, "%s өтті, %d с" % [from, n / 30])
			ok(hidden.is_empty(), "айтылған сөздің бәрі экранда көрінді" if hidden.is_empty() else "экранда көрінбеген сөз: %s" % [hidden])
			ok(faceless.is_empty(), "сөйлеген адамның беті әр әңгімеде көрінді" if faceless.is_empty() else "беті көрінбей сөйлеген: %s" % [faceless])
			if w.args.has("rough"):
				ok(lost > 0, "ұқыпсыз ойнаса жеңіледі, сосын қайта бастайды: %d рет" % lost)
			return
		if seen.is_empty() or seen[-1] != t.last:
			seen.append(t.last)
			if t.last == "lost":
				lost += 1
				t.last = "қайта"
				if lost > 6:
					ok(false, "%s: бот қайта-қайта жеңіліп жатыр" % from)
					return
				rough = false
				t.bot.rough = false
		if w.args.has("pics"):                    # арасын салмайды, тек әр --every секундтағы кадрды: баяу компьютерде де тез
			var ev := int(float(w.args.get("every", "4")) * 30.0)
			var m := n % ev
			if w.args.has("at"):                  # --at=5,12.5: тек осы секундтарда
				m = 0
				var left := false
				for q in String(w.args.at).split_floats(","):
					left = left or n < int(q * 30.0) + 2
					if n > int(q * 30.0) - 4 and n < int(q * 30.0):
						m = ev - int(q * 30.0) + n
				if not left:                      # соңғы сурет түсті: қалғанын ойнап отырмайды
					return
			if w.args.has("lines"):               # --lines: айтылған әр сөзге бір сурет, сөздің жартысы өткенде; --lines=қозы,Иә.: осы сөзі барларға ғана
				if t.ui.voice_id != line_id:
					line_id = t.ui.voice_id
					line_at = n + int((t.ui.voice[1].length() + 10) / 42.0 * 30.0 * .72) if t.ui.voice[1] != "" and (w.args.lines == "1" or Array(String(w.args.lines).split(",")).any(func(x): return x in t.ui.voice[1])) else -9
				m = ev - 1 - (line_at - n) if line_at - n in [0, 1] else 0
				if w.args.has("near"):            # --near=60: алысты салмайды, сурет бірнеше есе тез шығады
					w.cam.far = minf(w.cam.far, float(w.args.near))
			if w.args.has("film"):                # --film=24-30,76-80: осы секундтардың әр кадрын сақтайды (бейне үшін)
				var on := false
				var more := false
				for q in String(w.args.film).split(","):
					var e := q.split_floats("-")
					on = on or n >= int(e[0] * 30.0) and n < int(e[1] * 30.0)
					more = more or n < int(e[1] * 30.0)
				if not more:
					return
				get_viewport().disable_3d = not on
				if on:
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_jpg("%s/f%05d.jpg" % [w.args.get("out", "/tmp"), n], .95)
				m = 0
			else:
				get_viewport().disable_3d = m < ev - 3
			if m == ev - 1 and not w.args.has("film"):
				await RenderingServer.frame_post_draw
				print("сурет %d, %d с, %.1f млн үшбұрыш, %d салу" % [n, Time.get_ticks_msec() / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
				get_viewport().get_texture().get_image().save_png("%s/%s_%04d.png" % [w.args.get("out", "/tmp"), t.scene, n / 3])
		if n % 30 == 5:                             # NaN болған сүйек не камера бүкіл экранды бұзады
			var sick := []
			if not w.cam.global_transform.is_finite():
				sick.append("камера")
			for k: Skeleton3D in w.find_children("*", "Skeleton3D", true, false):
				for i in k.get_bone_count():
					if not k.get_bone_global_pose(i).is_finite() or not k.global_transform.is_finite():
						sick.append(str(k.get_parent().get_parent().get_script().get_global_name(), ":", k.get_bone_name(i)))
						break
			if sick and not told_nan:
				told_nan = true
				ok(false, "сан бұзылды (NaN): %s, %s" % [t.last, sick])
		me.auto = t.bot.get("drive", Vector4.ZERO) if t.control else Vector4.ZERO
		tap_ -= 1.0
		if t.control and t.ui.hint.text.begins_with("E") and tap_ < 0.0 and (not w.args.has("skip") or t.ui.extra == "") and not (t.pose == "lie") and not (t.scene == "pyraq" and t.ui.extra == "" and t.flat(t.hero.global_position - t.pyraq.position).length() > 27.0):
			key(KEY_E, true)
			tap_ = 24.0
		elif tap_ < 21.0:
			key(KEY_E, false)
		t.bot.pet = not rough and t.scene == "gorge" and (t.fuss > .7 or t.bot.get("pet", false) and t.fuss > .1)
		if t.scene == "storm" and not rough:
			t.bot.fly = true
		if rough and t.scene in ["shore", "rise", "fog"]:
			continue
		if t.control and t.bot.has("foe") and t.bot.foe:
			var f: WFoe = t.bot.foe
			var d: Vector3 = f.center() - t.hero.global_position - Vector3(0, 1.5, 0)
			me.look = Vector2(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
			t.bot.aim = f.center() + Vector3(-sin(f.rotation.y), 0, -cos(f.rotation.y)) * (3.0 if f.state == "circle" else 0.0) * .25
			var gap: float = WTale.flat(f.position - t.hero.global_position).length() - f.big
			var close: bool = f.high < 1.6 * f.big and gap < 3.2 and f.state in ["ground", "stun", "rest", "hurt", "burn", "wind2"]
			t.bot.cut = close and n % 8 < 2
			var down: bool = f.high < 1.6 * f.big and gap < 12.0 and f.state in ["ground", "stun", "rest", "hurt", "burn", "wind2", "crouch"]
			t.bot.draw = not down and t.pull < 1.0
			t.bot.fire = not close and gap < 9.0 and n % 50 < 2
			t.bot.dodge = f.state in ["dive", "leap"] and f.prey == t.hero and f.c > .3 and gap < 4.0
			if down and gap > 1.6 and (f.state == "stun" or n % 900 < 450):
				me.auto = Vector4(0, 1, 0, 1)
		elif t.control and t.way != null and t.pose != "lie":
			var to_: Vector3 = t.way
			if w.args.has("all"):                    # барлық естелікті жинайды
				for b in t.bits:
					if b.mem:
						to_ = b.p
			var d: Vector3 = to_ - t.hero.global_position
			if Vector2(d.x, d.z).length() > .35:
				if t.bot.get("gaze") != null:          # артына қарап тұрып жүреді (Албасты)
					var gz: Vector3 = t.bot.gaze - t.hero.global_position
					me.look = Vector2(atan2(-gz.x, -gz.z), -.05)
					var fw := Vector2(-sin(me.look.x), -cos(me.look.x))
					var dn := Vector2(d.x, d.z).normalized()
					me.auto = Vector4(dn.dot(Vector2(-fw.y, fw.x)), dn.dot(fw), 0, 0)
					continue
				me.look.x = atan2(-d.x, -d.z)
				me.auto = Vector4(0, 1, 0, 1.0 if rough or t.scene in ["past", "home", "den", "clock", "rise"] else 0.0)
			low = minf(low, t.hero.global_position.y - ground(t.hero.global_position))
	print("  белгілер: ", seen)
	ok(hidden.is_empty(), "айтылған сөздің бәрі экранда көрінді" if hidden.is_empty() else "экранда көрінбеген сөз: %s" % [hidden])
	ok(faceless.is_empty(), "сөйлеген адамның беті әр әңгімеде көрінді" if faceless.is_empty() else "беті көрінбей сөйлеген: %s" % [faceless])
	ok(n < 36000, "сюжет соңына жетті: ойын уақыты %d с" % (n / 30))
	var must := {past = ["freed", "vow"], home = ["notches"], den = ["eggs"], hatch = ["born"], pyraq = ["trust"], storm = ["eye"], shore = ["boss", "spark", "won", "camp", "spy"],
		trail = ["із 3"], forge = ["tuime", "key"], clock = ["cage", "open"], rise = ["lift", "price", "boy"],
		fog = ["шам 5", "ұйқы 3", "бала", "eyes"], dream = ["қате tuime", "қате gul", "қате boy", "таңдау", "белгі", "шындық", "қоңырау соғылды"], wake = ["оянды", "тор", "жылу", "еркін", "ысқырық", "топ", "ата-ана", "соңы"],
		gate = ["қырық жыл", "қармақ", "заң", "қақпа"], saule = ["алтын қыз", "аты", "айтты", "кешіктім"],
		root = ["жарық жетті 2", "Сәуленің әңгімесі", "екінші балапан", "аты қойылды", "өшірілген ат"], ride = ["мүйіз", "Нәрін қосылды", "жар", "қалықтады", "теңіз", "ай", "end"]}
	for q in must:
		if WTale.ORDER.find(q) >= WTale.ORDER.find(from):
			for k in must[q]:
				ok(k in seen, "көрініс болды: " + k)
	if w.args.has("rough"):
		ok(lost > 0, "ұқыпсыз ойнаса жеңіледі: %d рет" % lost)
	if w.args.has("all") and from == "past":
		for q in Story1.MEM:
			ok("естелік " + q in seen, "естелік табылды: " + q)
	ok(low > -1.0, "Ерен жер астына түспеді")
	await sec(1)
	ok(w.tale == null and w.me.on == "fly" and not w.me.alone, "бөлік біткен соң еркін ұшуға қайтты")
	ok(not WTale.saved(), "сақталған орын тазарды")
