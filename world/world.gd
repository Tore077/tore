extends Node3D
## Соңғы айдаһар: картадағы әлем. Осы файл бәрін жинап, іске қосады.
#             тұман, сұрлық, түсі, жел, ауадағы (0 қар, 1 күл, 3 шаң, 5 тозаң), мөлшері
const AIR := {tuman = [6.5, .50, Color(.60, .66, .64), .04, 5, .25], kuldi = [3.0, .34, Color(.42, .34, .30), .30, 1, .55], shol = [1.9, .08, Color(.86, .74, .56), .42, 3, .16], muztan = [1.7, .20, Color(.74, .80, .88), .42, 0, .50],
	shamshyraq = [1.9, .22, Color(.58, .64, .70), .50, 5, 0.0], dala = [1.2, .03, Color(.80, .74, .62), .75, 3, .07], terentau = [1.2, .08, Color(.60, .66, .74), .28, 5, .05], sybyr = [1.5, .08, Color(.60, .70, .56), .10, 5, .28], ajdar = [1.5, .14, Color(.50, .52, .58), .34, 1, .06],
	taj = [1.0, 0.0, Color(.62, .70, .80), .18, 5, .12], tylsym = [1.0, 0.0, Color(.62, .72, .80), .18, 5, .22], pyraq = [1.0, 0.0, Color(.70, .70, .80), .26, 5, .22], qus = [1.7, .05, Color(.62, .70, .62), .10, 5, .30], wyvern = [1.3, .04, Color(.80, .66, .54), .26, 3, .06]}
const SEA_AIR := [1.1, .05, Color(.60, .68, .76), .45, 5, 0.0]
## Үңгірдің аузы: [фотоскан, x, z (есіктен), бұрышы, биіктігі, жерге батқан бөлігі, еңкеюі]
const MOUTH := [["rock_face_01", -14.5, 20.5, 24, 9.0, .22], ["rock_face_02", 15.5, 19.5, -28, 10.0, .22], ["namaqualand_cliff_01", -26.0, 19.0, 8, 13.0, .20], ["namaqualand_cliff_02", 31.0, 15.0, -14, 12.0, .20],
	["mountainside", -40.0, 9.0, -28, 19.0, .18], ["mountainside", 45.0, 3.0, 32, 17.0, .18],
	["namaqualand_boulder_03", -9.5, 27.0, 40, 2.5, .24], ["namaqualand_boulder_04", 9.6, 23.0, 110, 2.0, .22], ["namaqualand_boulder_04", -15.0, 24.5, 20, 3.0, .25], ["namaqualand_boulder_03", -18.0, 29.0, 200, 3.5, .25], ["namaqualand_boulder_02", -12.0, 33.0, 75, 1.1, .2], ["boulder_01", 8.4, 32.0, 10, 1.0, .2], ["boulder_01", -7.6, 21.5, 130, .9, .2], ["namaqualand_boulder_02", 9.0, 37.0, 300, .8, .2], ["boulder_01", -21.5, 33.5, 250, 1.5, .25]]
var ground := WGround.new()
var water := WWater.new()
var day := WDay.new()
var flora := WFlora.new()
var cover := WCover.new()
var scan := WScan.new()
var places := WPlaces.new()
var life := WLife.new()
var wild := WWild.new()
var sacred := WSacred.new()
var storm := WStorm.new()
var folk := WFolk.new()
var fx := WFx.new()
var tale: WTale                     # сюжет жүріп жатса
var sound := WSound.new()
var me := WPlayer.new()
var ui: WUi
var cam := Camera3D.new()
var data: Dictionary
var args := {}
var places_list := []
var land := ""
var ready_ := false
var fall: MultiMeshInstance3D
var shots := false
var _land_t := 0.0
var _seen := {}
var _met := {}
var _t := 0.0
var pace := WPace.new()
var _air := [1.0, 0.0, Color(.62, .70, .80), .2]
var _hide := false

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	shots = args.has("shots")
	cam.near = 0.3
	cam.far = 42000.0
	cam.fov = 62.0
	add_child(cam)
	cam.make_current()
	if not shots:
		ui = WUi.new(self)
		add_child(ui)
		ui.show_state("load")
	get_viewport().disable_3d = args.has("at") or shots          # сынақ суреті (--at, --shots): жүктеліп жатқанда 3D салынбайды, тез шығады
	await _build()
	ready_ = true
	if shots:
		_shots()
		return
	ui.play.connect(_play)
	ui.go.connect(_go)
	ui.changed.connect(_settings)
	me.note.connect(ui.say)
	_settings()
	var c := ConfigFile.new()
	if c.load("user://saqtau.cfg") == OK:
		var p: Vector3 = c.get_value("a", "at", Vector3(9920, 200, -620))
		me.place(p.x, p.z, 130.0, c.get_value("a", "yaw", .6))
		day.hour = c.get_value("a", "hour", 9.0)
		_seen = c.get_value("a", "seen", {})
		sacred.known = c.get_value("a", "known", {})
		(ui.menu.get_meta("first") as Button).text = "Ұшуды жалғастыру"
	else:
		me.place(9400.0, -200.0, 150.0, -.7)
	_tale_label()
	ui.show_state("menu")
	if args.has("auto"):
		add_child(load("res://tests/world_bot.gd").new())

func _say(k: float, t: String) -> void:
	if ui:
		ui.progress(k, t)
		await get_tree().process_frame
		await get_tree().process_frame

func _build() -> void:
	await _say(.03, "Карта ашылып жатыр")
	data = JSON.parse_string(FileAccess.get_file_as_string("res://world/data/world.json"))
	for p in data.places:
		if p.id == "argyold":
			continue
		p.mx = p.at[0]
		p.my = p.at[1]
		p.wx = p.at[0] * 10.0 - 16500.0
		p.wz = p.at[1] * 10.0 - 8000.0
		places_list.append(p)
	for k in WSacred.ELDERS:                 # бес атаның ғибадат орны картада да тұрады
		var e: Dictionary = WSacred.ELDERS[k]
		places_list.append({id = "ata_" + k, n = e.name, t = "nest", x = "Ғибадат орны. Бұрын адамдар осында келіп, айдаһардың атасына сый қоятын. Жанына жаяу барып, бас и.", k = null, wx = e.at.x, wz = e.at.y, mx = (e.at.x + 16500.0) / 10.0, my = (e.at.y + 8000.0) / 10.0, at = [(e.at.x + 16500.0) / 10.0, (e.at.y + 8000.0) / 10.0], dir = rad_to_deg(e.yaw + PI)})
	places_list.sort_custom(func(a, b): return WUi.RANK[a.t] < WUi.RANK[b.t])
	WTex.begin()
	await _say(.10, "Таулар көтеріліп жатыр")
	add_child(ground)
	ground.setup()
	await _say(.35, "Теңіз құйылып жатыр")
	add_child(water)
	water.setup(ground, data)
	await _say(.42, "Аспан ашылып жатыр")
	add_child(day)
	day.setup()
	add_child(storm)
	storm.setup(data, day.sky.get_shader_parameter("shape_map"))
	await _say(.52, "Орман өсіп жатыр")
	add_child(flora)
	flora.setup(ground)
	add_child(cover)
	cover.setup(ground)
	for p in places_list:
		if p.id == "qoishy":
			cover.room(Vector2(p.wx, p.wz), deg_to_rad(float(p.dir)), Vector2(3.9, 2.9))
		if p.id == "ungir":                  # үңгірдің ішінде шөп өспейді, жері топырақ
			var a := deg_to_rad(float(p.dir))
			var b := Vector4(p.wx - 14.0 * sin(a), p.wz - 14.0 * cos(a), 40.0, 1.0)
			for m in cover.mats + cover.stones + [ground.mat]:
				m.set_shader_parameter("bare", b)
			places.cave = Vector4(p.wx - 17.0 * sin(a), ground.height(p.wx, p.wz) + 4.0, p.wz - 17.0 * cos(a), 23.0)
	await _say(.70, "Қалалар салынып жатыр")
	add_child(places)
	places.setup(ground)
	for p in places_list:
		if p.id == "ungir":
			places.cave_light(Vector3(p.wx, ground.height(p.wx, p.wz), p.wz), deg_to_rad(float(p.dir)))
			_mouth(p, deg_to_rad(float(p.dir)))
			flora.open.append([Vector2(p.wx, p.wz) - Vector2(sin(deg_to_rad(float(p.dir))), cos(deg_to_rad(float(p.dir)))) * 4.0, 36.0])
	add_child(scan)
	scan.setup(ground, places_list, data.roads.map(func(r): return r.get("p", r.get("line", [])) if r is Dictionary else r), [[WTale.GORGE, 260.0], [WTale.MEADOW, 130.0], [WTale.SHORE, 190.0]])
	await _say(.88, "Жаратылыстар оянып жатыр")
	add_child(life)
	life.setup(ground, data, flora)
	add_child(wild)
	wild.setup(ground, data, places, _lake)
	if ui:
		wild.met.connect(ui.say.bind(6.0))
	add_child(sacred)
	sacred.setup(self, ground)
	for e in sacred.old:                    # әр атаның қасында оған үйренген аңдар жайылады
		var r := RandomNumberGenerator.new()
		r.seed = hash(e.k)
		for i in 30:
			var v: Vector2 = Vector2(e.altar.x, e.altar.z) + Vector2.from_angle(r.randf() * TAU) * r.randf_range(26.0, 70.0)
			if Vector2(e.pos.x, e.pos.z).distance_to(v) > 13.0 * e.size and wild._flat(v.x, v.y, 6.0):
				wild._herd("deer", v, 5, r)
				break
	wild.lord = sacred.lord
	life.heard = sacred._voice
	if ui:
		sacred.met.connect(ui.say.bind(7.0))
	add_child(folk)
	folk.setup(ground, places)
	_fall()
	add_child(me)
	me.setup(ground, cam)
	add_child(fx)
	fx.setup(self)
	me.lake = _lake
	me.shrine = sacred.bow
	me.can_bow = sacred.can_bow
	me.wild = _wild_horse
	me.tame = _tame
	me.hoof.connect(func(at: Vector3, k: float):
		sound.hoof(at, k, ground.height(at.x, at.z))
		if k > .7 and fx.on.dust:
			fx.puff(at, .5 * k))
	me.voice.connect(func(n: String):
		if n == "flap":
			sound.hit("res://world/data/flap.wav", -6.0, 1.25)
		else:
			sound.hit("res://sounds/neigh.wav", -6.0, randf_range(.9, 1.05)))
	add_child(sound)
	if not shots:
		sound.setup()
	me.place(10630.0, 700.0, 160.0, 0.6)
	await _say(1.0, "")

func _fall() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = 5000
	for i in 5000:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(randf(), randf(), randf()) * 46.0))
	fall = MultiMeshInstance3D.new()
	fall.multimesh = mm
	fall.custom_aabb = AABB(Vector3(-20000, -200, -10000), Vector3(40000, 3000, 20000))
	fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = load("res://world/fall.gdshader")
	m.set_shader_parameter("roof", places.cave)
	fall.material_override = m
	add_child(fall)

## Үңгірдің аузындағы нағыз жартас пен құлаған тас. Ортасындағы жол бос қалады: есіктің осінен 5 метр
func _mouth(p: Dictionary, a: float) -> void:
	var b := Basis(Vector3.UP, a)
	for q in MOUTH:
		var v := Vector3(p.wx, 0, p.wz) + b * Vector3(q[1], 0, q[2])
		v.y = ground.height(v.x, v.z) - float(q[4]) * float(q[5])
		scan.fix.append([q[0], v, a + deg_to_rad(q[3]), q[4], q[6] if q.size() > 6 else 0.0])

## Таудың ішінде сырттағы әлем көрінбейді: оны мүлде салмаймыз. at: ішкі жердің ортасы
var inside := false
func indoors(on_: bool, at := Vector3.ZERO) -> void:
	if inside == on_:
		return
	inside = on_
	for k in places.mats:                    # ішінде қар да, мүк те жатпайды
		(places.mats[k].solid as ShaderMaterial).set_shader_parameter("cave", Vector4(at.x, at.y, at.z, 190.0) if on_ else places.cave)
	for n in [water, flora, cover, scan, folk, life, wild, sacred, storm]:
		n.visible = not on_
	for n in places.get_children():
		if n is MultiMeshInstance3D:
			var b: AABB = n.custom_aabb
			n.visible = not on_ or b.size.length() < 2000.0 and b.get_center().distance_to(at) < b.size.length() * .5 + 130.0

func _lake(p: Vector3) -> float:
	for l in data.lakes:
		if p.y < l.level + 3.0 and ground.height(p.x, p.z) < l.level and absf(p.x - (float(l.at[0]) * 10.0 - 16500.0) - 700.0) < 900.0 and absf(p.z - (float(l.at[1]) * 10.0 - 8000.0) - 700.0) < 900.0:
			return l.level
	return 0.0

func _settings() -> void:
	var s := ui.set_
	WQuality.apply(self, level())
	for k in ["rays", "dust", "film"]:
		fx.on[k] = s[k] and not k in args.get("no", "").split(",")
	me.sens = s.sens
	me.flip = s.flip
	sound.master(s.vol)
	day.speed = [0.0, 24.0 / 2400.0, 24.0 / 600.0][s.time]
	if not args.has("windowed"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if s.full else DisplayServer.WINDOW_MODE_WINDOWED)

func _play() -> void:
	ui.show_state("play")
	ui.teach()

## Сюжеттің бірінші бөлігі бөлек сахнада (main.tscn). Әлемнің графика баптауын қайтарып кетеміз.
func to_story() -> void:
	_save()
	WQuality.reset(self)
	get_tree().change_scene_to_file.call_deferred("res://main.tscn")

## Пыраққа мініп, көгалда шабу
func to_steed() -> void:
	end_tale()
	var p := WTale.MEADOW
	me.ride_at(Vector3(p.x - 30.0, 0, p.y + 26.0), -.9)
	day.hour = 9.4
	land = "?"
	_play()
	ui.say("W: желіс, Shift: шабыс, бос орын: секіру (басып тұрсаң қалықтайды). Тұрғанда бос орын: тік тұру")

## Қасындағы жабайы пырақ
func _wild_horse() -> WBeast:
	if tale:
		return null
	for s in life.spots:
		if s.kind == "pyraq" and s.node and s.node.ground and (s.node as WBeast).position.distance_to(me.eren.global_position) < 3.4:
			return s.node
	return null

func _tame(b: WBeast) -> void:
	for s in life.spots:
		if s.node == b:
			s.node = null
			life.spots.erase(s)
			break
	me.bring(b.position, b.rotation.y, b.size)
	b.queue_free()
	sound.hit("res://sounds/neigh.wav", -6.0)
	ui.say("Пырақ енді сенікі. Түссең, R басып шақыр")

## Сюжет: ашық әлемнің өзінде өтеді
func to_tale(from := "") -> void:
	end_tale()
	_save()
	tale = WTale.new(self)
	add_child(tale)
	ui.show_state("play")
	tale.start(from)

func end_tale() -> void:
	if tale:
		tale.close()
		tale.queue_free()
		tale = null

func to_menu() -> void:
	if tale:
		end_tale()
	else:
		_save()
	_tale_label()
	ui.show_state("menu")

func _tale_label() -> void:
	(ui.menu.get_meta("tale") as Button).text = "Сюжет: жалғастыру" if WTale.saved() else "Сюжет: бірінші бөлік"
	(ui.menu.get_meta("again") as Button).visible = WTale.saved()

func _go(x: float, z: float, id: String) -> void:
	if id == "home":                          # қойшы үйінің алдында жаяу
		for p in places_list:
			if p.id == "qoishy":
				var a := deg_to_rad(float(p.dir))
				var at := Vector3(p.wx + sin(a) * 15.0 + cos(a) * 2.0, 0, p.wz + cos(a) * 15.0 - sin(a) * 2.0)
				me.walk_at(at, a)
				day.hour = 8.2
	else:
		var a := 0.0
		var d := 420.0
		for p in places_list:
			if p.id == id:
				a = deg_to_rad(float(p.dir)) if p.dir else 0.0
				d = maxf(float(p.get("r", 8)) * 10.0 * 2.0 + 130.0, 260.0)
				_met.erase(id)
		var at := Vector3(x + sin(a) * d, 0, z + cos(a) * d)
		me.place(at.x, at.z, maxf(80.0, d * .30 + maxf(ground.height(x, z) - maxf(ground.height(at.x, at.z), 0.0), 0.0)), a)
	land = "?"
	_play()

func _save() -> void:
	if tale:
		return
	var c := ConfigFile.new()
	c.set_value("a", "at", me.focus())
	c.set_value("a", "yaw", me.heading())
	c.set_value("a", "hour", day.hour)
	c.set_value("a", "seen", _seen)
	c.set_value("a", "known", sacred.known)
	c.save("user://saqtau.cfg")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and ready_ and not shots and not args.has("auto") and ui.state == "play":
		ui.open_opts("play")
	if what == NOTIFICATION_WM_CLOSE_REQUEST and ready_ and not shots:
		_save()

func _unhandled_input(e: InputEvent) -> void:
	if not ready_ or shots or not e is InputEventKey and not e is InputEventJoypadButton or not e.is_pressed() or e.is_echo():
		return
	var k: int = e.physical_keycode if e is InputEventKey else 0
	var b: int = e.button_index if e is InputEventJoypadButton else -1
	if tale and (k == KEY_M or k == KEY_TAB or b == JOY_BUTTON_BACK):
		return
	if k == KEY_ESCAPE or b == JOY_BUTTON_START:
		match ui.state:
			"play": ui.open_opts("play")
			"map": ui.close_map()
			"opts": ui.close_opts()
	elif k == KEY_M or k == KEY_TAB or b == JOY_BUTTON_BACK:
		if ui.state == "play":
			ui.open_map()
		elif ui.state == "map":
			ui.close_map()
	elif k == KEY_F1:
		_hide = not _hide
		ui.visible = not _hide
	elif k == KEY_H and ui.state == "play":
		ui.teach()
	elif k == KEY_F12:
		var d := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
		var f := "%s/aidahar_%s.png" % [d if d else OS.get_user_data_dir(), Time.get_datetime_string_from_system().replace(":", "-")]
		get_viewport().get_texture().get_image().save_png(f)
		ui.say("Сурет сақталды: " + f)

## Қараңғыда (түн, үңгір, тау іші) кейіпкердің арқасы қап-қара дақ болып қалмайды: камера жақтан тек адамға түсетін әлсіз жарық
var _fill: OmniLight3D
func _back() -> void:
	if _fill == null:
		_fill = OmniLight3D.new()
		_fill.light_cull_mask = 8
		_fill.light_specular = .25
		_fill.light_color = Color(.74, .84, 1.0)
		add_child(_fill)
	var p := me.eren.global_position + Vector3(0, 1.2, 0)
	var c := Vector3(places.cave.x, places.cave.y, places.cave.z)
	var dark := maxf(maxf(day.night(), day.grim * .6), 1.0 if inside else 1.0 - smoothstep(places.cave.w * .9, places.cave.w * 1.3, p.distance_to(c)))
	_fill.global_position = cam.global_position + cam.global_basis.x * 1.3 + Vector3(0, .9, 0)
	var d := _fill.global_position.distance_to(p)
	_fill.omni_range = d * 2.4
	_fill.light_energy = .0 if tale and tale.cine and not tale.cine.has("play") or d > 9.0 else .55 * dark * d
	_fill.visible = _fill.light_energy > .01

func _process(dt: float) -> void:
	if not ready_:
		return
	_t += dt
	var playing := not shots and ui.state == "play"
	if not shots:
		me.free = playing
		if playing:
			if tale:
				me.free = tale.control
			elif Input.is_physical_key_pressed(KEY_T):
				day.hour = fposmod(day.hour + dt * 2.4, 24.0)
			if tale:
				tale.tick(minf(dt, .05))
			else:
				me.tick(dt)
				ui.prompt.text = me.prompt()
		elif not tale:
			_drift(dt)
		ui.tick(dt)
	if not shots:
		me.dragon.hold(tale != null or not playing and me.on != "fly")
	day.apply(dt if ready_ else 0.0)
	var p := cam.global_position
	_weather(p, 99.0 if shots else dt)
	fx.tick(9.0 if shots else dt)
	ground.draw(cam)
	if not inside:
		water.follow(cam)
		flora.follow(p, 400 if shots else 5)
		if shots:
			if p.distance_to(scan._at) > 1.0:
				scan._at = p
				scan.follow(p, true)
		else:
			scan.follow(p)
			scan.solid(me.focus() if playing else p)
	places.follow(me.focus() if playing else p, dt, day.night())
	for m in places.glows:
		m.set_shader_parameter("murk", day.murk)
	_back()
	if not inside:
		cover.follow(cam, land, 9.0 if shots else dt, day.night(), tale.press if tale and tale.press.w > 0.0 else Vector4(me.eren.global_position.x, me.eren.global_position.y, me.eren.global_position.z, .75) if me.on == "foot" else Vector4(me.steed.position.x, me.steed.position.y, me.steed.position.z, 1.3) if me.on == "steed" else Vector4(me.dragon.global_position.x, me.dragon.global_position.y - 2.4, me.dragon.global_position.z, 4.5), flora.around)
		folk.lord = me.dragon.global_position if args.has("lord") or not shots and tale == null and not me.low() and me.up_of(me.dragon.global_position) < 170.0 else Vector3(1e6, 0, 0)
		folk.follow(p, dt, day.night())
	if not shots:
		if not inside:
			life.mates = {} if tale or me.on != "fly" else sacred.known
			life.follow(p, dt, me.focus(), day.night())
			sacred.off = tale != null
			sacred.follow(p, dt, me.focus(), me.on == "foot")
			wild.tame = tale != null
			wild.follow(p, dt, me.focus(), not me.low())
		sound.tick(self, dt)
		_where(dt)
		_pace(dt)

## Мәзір тұрғанда айдаһар өзі ұшып жүреді, камера оны баяу айналып өтеді
func _drift(dt: float) -> void:
	if me.on == "fly":
		var d := me.dragon
		var turn := sin(_t * .07) * .5 + .25
		var hi := maxf(ground.height(d.global_position.x, d.global_position.z), 0.0)
		d.fire = false
		d.fly(minf(dt, .05), Vector2(d.yaw + turn * .35, clampf((hi + 130.0 - d.global_position.y) / 260.0, -.3, .35)), Vector3.ZERO, false)
		me.eren.ride(minf(dt, .05), d)
		var a := _t * .045 + 2.2
		var c := d.global_position + Vector3(cos(a) * 27.0, 5.0 + sin(_t * .11) * 5.0, sin(a) * 27.0)
		c.y = maxf(c.y, maxf(ground.height(c.x, c.z), 0.0) + 3.0)
		cam.global_position = c
		cam.look_at(d.global_position + Vector3(0, 1.5, 0))
		cam.rotate_object_local(Vector3.UP, .30)
		cam.fov = 55.0
		me.look = Vector2(d.yaw, -.08)
		me._cam = Vector3.ZERO

func _weather(p: Vector3, dt: float) -> void:
	var l := ground.land(p.x, p.z)
	var id: String = data.rid[l - 1] if l else ""
	var a: Array = AIR.get(id, SEA_AIR if l == 0 else AIR.taj)
	var high := clampf((p.y - ground.height(p.x, p.z) - 250.0) / 700.0, 0, 1)
	var s := storm.near(p) * (1.0 - (tale.calm if tale else 0.0))
	var k := 1.0 - exp(-dt * .7)
	_air[0] = lerpf(_air[0], lerpf(a[0], 1.0, high * .7), k)
	_air[1] = lerpf(_air[1], a[1] * (1.0 - high * .6), k)
	_air[2] = _air[2].lerp(a[2], k)
	_air[3] = lerpf(_air[3], 0.0 if _quiet(p) else a[3] * (1.0 - .9 * sacred.hush), k)
	day.haze = lerpf(_air[0], 26.0, s * s)
	day.gloom = lerpf(_air[1], .97, s)
	day.haze_col = _air[2].lerp(Color(.33, .37, .43), s)
	day.storm = lerpf(_air[3], 1.6, s)
	var g := front(id)
	day.grim = lerpf(day.grim, g.x * (1.0 - .6 * s), 1.0 if shots else 1.0 - exp(-dt * .35))
	_rain = lerpf(_rain, g.y, 1.0 if shots else 1.0 - exp(-dt * .5))
	day.wet = lerpf(day.wet, clampf(maxf(_rain * 2.2, s * 1.5), 0.0, 1.0), 1.0 if shots else 1.0 - exp(-dt * .25))
	var m := fall.material_override as ShaderMaterial
	var kind: int = 2 if s > .12 else a[4]
	var amount: float = s if s > .12 else a[5] * (1.0 - high)
	if s <= .12 and _rain > .02 and a[4] != 0:          # жай жаңбыр; қарлы жерде қар жиілейді
		kind = 2
		amount = _rain * (1.0 - high)
	elif s <= .12 and a[4] == 0:
		amount = minf(amount + day.grim * .25, 1.0)
	if s <= .12 and _rain <= .02 and day.night() > .5 and id in ["tylsym", "sybyr", "pyraq", "qus"]:
		kind = 4
		amount = .16 * (1.0 - high)
	fall.visible = amount > .01 and not inside and day.murk < .002          # қою тұманда ұшқан тозаң көрінбейді
	m.set_shader_parameter("kind", float(kind))
	m.set_shader_parameter("amount", amount)
	m.set_shader_parameter("day", 1.0 - day.night())
	if not shots and s > .3 and me.on == "fly":
		me.shake = maxf(me.shake, s * .75)

## Ауа райы. Иесі 2027-01-02 видео жіберді: «осындай аура беріп тұрсын». Суық бұлтты күн басым, арасында күн ашылады: жылы сәт содан әсерлі.
## x: бұлттың қалыңдығы, y: жаңбыр. Сюжетте көріністің өз ауа райы бар (WTale.SKY), еркін ойында баяу ауысып тұрады.
const DRY := {pyraq = .30, tylsym = .25, shol = .15, taj = .62, sybyr = .12, dala = .55, qus = .55, muztan = .8, terentau = .85, shamshyraq = .9, kuldi = .95, tuman = 1.0}          # тыныш жер жарық, қауіпті жер суық (екі видеоның екі көңіл күйі)
var _rain := 0.0
func front(id: String) -> Vector2:
	if args.has("grim"):
		var v: PackedFloat64Array = (args.grim as String).split_floats(",")
		return Vector2(v[0], v[1] if v.size() > 1 else 0.0)
	if tale:
		return WTale.SKY.get(tale.scene, Vector2(.5, 0))
	var t := 0.0 if shots or ui == null or ui.state != "play" else Time.get_ticks_msec() / 1000.0
	var n := .5 + .5 * sin(t / 97.0 + 1.1) * .7 + .15 * sin(t / 41.0 + .4)          # басында бұлтты, бірнеше минут сайын күн ашылады
	var k: float = DRY.get(id, 1.0)
	return Vector2(smoothstep(.22, .72, n) * k, smoothstep(.80, .98, n) * .30 * (1.0 if k > .8 else 0.0))

func _quiet(p: Vector3) -> bool:                # Желсіз ой: мұнда жел соқпайды
	return Vector2(p.x - 2600.0, p.z - 250.0).length() < 190.0

func _where(dt: float) -> void:
	_land_t -= dt
	if _land_t > 0.0:
		return
	_land_t = .4
	var p := me.focus()
	var l := ground.land(p.x, p.z)
	var id: String = data.rid[l - 1] if l else ""
	if id != land and (id != "" or ground.height(p.x, p.z) < -8.0):
		if id != "" and ui.state == "play" and not tale:
			ui.region(data.regions[id].n, data.regions[id].trait)
		land = id
	if ui.state != "play" or tale:
		return
	for q in places_list:
		var d := Vector2(q.wx - p.x, q.wz - p.z).length()
		var r := maxf(float(q.get("r", 9)) * 10.0, 60.0) + 90.0
		if d < r and me.up_of(p) < 330.0:
			if not _met.has(q.id):
				_met[q.id] = true
				ui.card(q, true)
				_seen[q.id] = true
		elif d > r + 260.0:
			_met.erase(q.id)

## Кадр саны аз болса, графика уақытша бір саты түседі, жеңілдесе, қайтады
func _pace(dt: float) -> void:
	if not ui.set_.auto or ui.state != "play":
		pace.reset()
		return
	var c := pace.feed(dt, ui.set_.q)
	if c == 0:
		return
	WQuality.apply(self, level())
	var t := ("Ойын баяулаған соң графика уақытша «%s» болды" if c < 0 else "Графика қайтадан «%s»") % WQuality.NAMES[level()]
	if tale:
		tale.toast(t)
	else:
		ui.say(t)

## Графиканың дәл қазіргі деңгейі
func level() -> int:
	return clampi(ui.set_.q - (pace.drop if ui.set_.auto else 0), 0, 3)

## Сынақ: --shots=аты:x,z,биіктік,бағыт,еңіс,сағат;... --out=қалта (x,z карта бірлігімен, биіктік жерден, м)
func _shots() -> void:
	get_viewport().disable_3d = false
	day.env.sky.process_mode = Sky.PROCESS_MODE_REALTIME
	day.murk = float(args.get("murk", "0"))                   # сынақ: --murk=.05 қою тұман, --dream түстің аспаны
	day.dream = 1.0 if args.has("dream") else 0.0
	for n in args.get("hide", "").split(",", false):          # сынақ: --hide=storm,fall
		get(n).visible = false
	var out: String = args.get("out", "/tmp/shots")
	DirAccess.make_dir_recursive_absolute(out)
	for s in args.shots.split(";"):
		var nm: String = s.get_slice(":", 0)
		var v: PackedFloat64Array = s.get_slice(":", 1).split_floats(",")
		var x := v[0] * 10.0 - 16500.0
		var z := v[1] * 10.0 - 8000.0
		cam.global_position = Vector3(x, maxf(ground.height(x, z), 0.0) + v[2], z)
		cam.rotation_degrees = Vector3(v[4], -v[3], 0)
		day.hour = v[5]
		var l := ground.land(x, z)
		land = data.rid[l - 1] if l else ""
		if v.size() < 7:                    # жасырсақ, қайта көрсеткенде денесі сызылмай қалады: алысқа қоямыз
			me.dragon.put(Vector3(x, 1400, z + 3000), 0.0, 0.0)
			me.eren.visible = false
		else:                    # 7-сан: не көрсету керек (1 ұшу, 2 жерде, 3 жаяу Ерен, 4.. жаратылыстар)
			_pose(int(v[6]), v[7] if v.size() > 7 else 0.0, deg_to_rad(v[8]) if v.size() > 8 else 0.0)
		if args.has("life"):
			for i in 40:
				life.follow(cam.global_position, .25, cam.global_position, day.night())
				sacred.follow(cam.global_position, .4, cam.global_position, args.has("foot"))
				if args.has("bow") and i > 14 and sacred.near:
					sacred.near.bent = true
				wild.follow(cam.global_position, .05, Vector3(1e6, 0, 0) if not args.has("near") else cam.global_position, false)
		if args.has("lord") or args.has("folk"):          # қала халқы: бас иіп тұр (lord), әңгімелесіп тұр (folk)
			if args.has("lord"):
				me.dragon.put(cam.global_position - cam.global_basis.z * 30.0 + Vector3(0, 40, 0), cam.rotation.y, 30.0)
				folk.lord = me.dragon.global_position
			for i in 40:
				folk.follow(cam.global_position, .1, 0.0)
			var best := {}                    # ең жақын адамның алдына барамыз
			var far := 1e6
			for m in folk.men:
				var d := Vector2(float(m.x) - cam.global_position.x, float(m.z) - cam.global_position.z).length() if m.has("x") and (args.has("lord") or m.has("pal")) else 1e6
				if d < far:
					far = d
					best = m
			if best:
				var at := Vector3(best.x, ground.height(best.x, best.z) + 1.0, best.z)
				var t: float = best.yaw + float(args.get("turn", ".9"))
				cam.global_position = at + Vector3(-sin(t), .16, -cos(t)) * float(args.get("dist", "4.2"))
				cam.global_position.y = maxf(cam.global_position.y, ground.height(cam.global_position.x, cam.global_position.z) + 1.2)
				cam.look_at(at)
		if args.has("hero") and sacred.near:  # Ерен атаның алдында тізерлеп тұр
			var e: Dictionary = sacred.near
			var q: Vector3 = e.altar + e.f * 5.0
			me.eren.visible = true
			me.eren.global_position = Vector3(q.x, ground.height(q.x, q.z), q.z)
			me.eren.vel = Vector3.ZERO
			me.kneel(e.yaw + PI)
			me.bow_t = 2.3
			for i in 30:
				me.eren.foot(.05, Vector3.ZERO, false, false, -99.0)
		if args.has("over"):                  # төбеден өтіп барады
			sacred.send(args.over, cam.global_position)
			sacred._way[1] = -cam.global_basis.z * Vector3(1, 0, 1)
			sacred._way[0] = cam.global_position - sacred._way[1] * 640.0
			for i in 212:
				sacred._pass(.1, cam.global_position, true)
		var t := Time.get_ticks_msec()
		for i in int(args.get("frames", "6")):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, nm])
		if args.has("load"):
			print(flora.load_of())
		print("сурет ", nm, "  үшбұрыш %.1f млн, салу %d, жад %d МБ, %d мс" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, Time.get_ticks_msec() - t], "  ", scan.count())
	get_tree().quit()

var _zoo: WBeast
func _pose(kind: int, ph: float, side := 0.0) -> void:
	var f := -cam.global_basis.z
	var p := cam.global_position + f * (19.0 if kind == 1 else 13.0 if kind == 2 else float(args.get("dist", "4.2")))
	var d := me.dragon
	d.yaw = cam.rotation.y + (deg_to_rad(ph) if kind > 1 else side)
	d.phase = ph
	me.eren.visible = true
	d.visible = kind < 4
	if kind > 3:
		me.eren.visible = false
		if _zoo:
			_zoo.free()
		_zoo = WBeast.new()
		me.add_child(_zoo)
		var q: Array = [["griffin", "", 1.6, 9], ["griffin", "", 1.6, 9], ["pyraq", "", 1.0, 6], ["pyraq", "", 1.0, 7], ["bird", "", 5.0, 26], ["wyrm", "ice", 1.2, 20], ["wyrm", "ulan", 2.1, 26]][kind - 4]
		_zoo.setup(ground, q[0], q[1], q[2])
		_zoo.ground = kind in [5, 6, 10]
		_zoo.sleep = kind == 10
		p = cam.global_position + f * q[3]
		_zoo.home = Vector3(p.x, 0, p.z)
		_zoo.position = Vector3(p.x, ground.height(p.x, p.z), p.z) if _zoo.ground else p
		_zoo.rotation.y = cam.rotation.y + deg_to_rad(ph)
		_zoo.t = 2.0
		if _zoo.ground:
			_zoo.position.y += _zoo.foot * _zoo.size if _zoo.wyrm else 0.0
			_zoo._pose_ground()
		else:
			_zoo.ph = 1.2
			_zoo._pose_air()
		_zoo.rig.flush(1.0)
	elif kind == 1:
		d.still(p - Vector3(0, 3.5, 0), d.yaw, true, ph)
		me.eren.ride(1.0, d)
		me.eren.rig.flush(1.0)
	elif kind == 2:
		d.still(Vector3(p.x, ground.height(p.x, p.z), p.z), d.yaw, false)
		me.eren.ride(1.0, d)
		me.eren.rig.flush(1.0)
	else:
		var turn := d.yaw                     # put() айдаһардың бұрышын нөлге қояды
		d.put(Vector3(p.x + 300, 500, p.z), 0.0, 0.0)
		me.eren.global_position = Vector3(p.x, ground.height(p.x, p.z), p.z)
		me.eren.yaw = turn
		var still := args.has("still")        # --still: жүгірмей, тұрады
		me.eren.vel = Vector3.ZERO if still else Vector3(-sin(turn), 0, -cos(turn)) * 5.8
		for i in 9:
			me.eren.foot(.03, me.eren.vel.normalized(), not still, false, -99.0)
		me.eren.rig.flush(1.0)
