extends Node3D
## Ойынның жүрегі: басқару, камера, шайқас және 1-тараудың барысы.

signal frame
var FIRE_WAIT := 6.0      # әр қабыршақ осы уақытты қысқартады
const ORDER := ["cave", "valley", "open", "arena", "choice"]
const SAVE := "user://part1.cfg"

var part: Part1            # жаңа сюжеттің бірінші бөлігі
var idle := false          # тек суретке түсіру: мәзір де, тарау да басталмайды
var old := false           # ескі тарау (--old): қысқы аңғар
var chase = null           # ұшу кезіндегі камера: {pos, look, fov}

var time := 0.0
var world
var hero: Hero
var dragon: Dragon
var wolf: Wolf
var boss: Boss
var ui: Ui
var cam: Camera3D
var env: Environment
var moon: DirectionalLight3D
var foes := []
var stones := []
var arrows := []
var turn := 0.0
var fighting := false
var control := false
var in_menu := true
var speaking: Node3D
var cut := false
var cine = null         # {pos, look, fov}
var yaw := 0.0
var boom := 1.0
var pitch := -0.12
var shake := 0.0
var beam: Node3D
var key_light: OmniLight3D       # диалогта бетті көрсететін жұмсақ жарық
var life: Life
var compass: Compass
var clock := 6.4          # тәулік сағаты
var clock_run := false
var sky: ShaderMaterial
var steps := []
var step_i := 0
var roaming := false
var target = null
var power := 1.0
var save := {}
var opts := {sense = 1.0, volume = 0.8, high = true}
var sounds := {}
var voices := []
var music: AudioStreamPlayer
var wind: AudioStreamPlayer
var used := false
var bot = null
var was_draw := false

func _ready() -> void:
	randomize()
	Engine.time_scale = 1.0
	old = "--old" in OS.get_cmdline_user_args() or "--bot=kill" in OS.get_cmdline_user_args() or "--bot=free" in OS.get_cmdline_user_args()
	Rig.fine = not old
	part = Part1.new(self)
	add_child(part)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bot=") and ResourceLoader.exists("res://tests/bot.gd"):
			bot = load("res://tests/bot.gd" if old else "res://tests/bot1.gd").new(self, a.trim_prefix("--bot="))
	for n in ["wind", "calm", "battle", "draw", "shoot", "hit", "hurt", "dodge", "fire", "metal", "scream", "chirp", "roar", "howl", "step", "ice", "tick", "rain", "thunder", "whisper", "pebble", "stone", "beat", "purr", "neigh", "slash", "dawn", "gust", "thud", "crack", "crumble"]:
		sounds[n] = load("res://sounds/%s.wav" % n)
	for n in ["wind", "calm", "battle", "rain", "dawn"]:
		sounds[n].loop_mode = AudioStreamWAV.LOOP_FORWARD
		sounds[n].loop_end = int(sounds[n].get_length() * sounds[n].mix_rate)
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		voices.append(p)
	music = AudioStreamPlayer.new()
	wind = AudioStreamPlayer.new()
	add_child(music)
	add_child(wind)
	var c := ConfigFile.new()
	if not bot and c.load(SAVE) == OK:
		save = c.get_value("game", "save", {})
		opts.merge(c.get_value("game", "opts", {}), true)
	var we := WorldEnvironment.new()
	env = Environment.new()
	we.environment = env
	add_child(we)
	moon = DirectionalLight3D.new()
	add_child(moon)
	cam = Camera3D.new()
	cam.far = 420
	cam.near = 0.08
	add_child(cam)
	key_light = Kit.lamp(cam, Color("ffe6cf"), 0.0, 6.5, Vector3(-0.8, 0.45, 0.1))
	key_light.light_specular = 0.2
	hero = Hero.new(self)
	dragon = Dragon.new(self)
	wolf = Wolf.new(self)
	boss = Boss.new(self)
	for n in [hero, dragon, wolf, boss]:
		add_child(n)
	wolf.hide()
	boss.hide()
	beam = Kit.pivot(self)
	Kit.sparks(beam, Color(1.0, 0.72, 0.35), 36, 1.6, 0.045, {speed = 1.6, radius = 0.45})
	Kit.lamp(beam, Color("ffb060"), 1.6, 4, Vector3(0, 0.8, 0))
	beam.hide()
	ui = Ui.new(self)
	add_child(ui)
	compass = Compass.new(self)
	add_child(compass)
	var eye := CameraAttributesPractical.new()
	eye.dof_blur_amount = 0.09
	cam.attributes = eye
	apply_opts()
	play()

func store() -> void:
	if bot:
		return
	var c := ConfigFile.new()
	c.set_value("game", "save", save)
	c.set_value("game", "opts", opts)
	c.save(SAVE)

func apply_opts() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(opts.volume, 0.0001)))
	if world and world.has_method("quality"):
		world.quality(opts.high)
	env.ssr_enabled = opts.high and world is Land
	env.ssr_max_steps = 48
	var full: bool = not world or world.kind == "valley"
	env.ssao_enabled = opts.high
	env.ssao_intensity = 2.0
	env.ssil_enabled = opts.high
	env.volumetric_fog_enabled = opts.high
	env.volumetric_fog_density = 0.004 if full else 0.028
	env.volumetric_fog_albedo = Color("b4c2e6") if full else Color("a48a90")
	env.volumetric_fog_anisotropy = 0.6
	env.volumetric_fog_length = 80
	if world and "murk" in world:
		env.volumetric_fog_density = world.murk
		env.volumetric_fog_albedo = Color("c9ccd0")
		env.volumetric_fog_length = 110
	env.volumetric_fog_sky_affect = 0.0
	get_viewport().msaa_3d = Viewport.MSAA_4X if old and opts.high else Viewport.MSAA_DISABLED          # MSAA мен фонның бұлдырауы бірге тұрса, адам да бұлдырайды
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if old else Viewport.SCREEN_SPACE_AA_FXAA
	get_viewport().scaling_3d_scale = 1.0 if opts.high else 0.75

## Күн мен түн: жарықтың бағыты, түсі, тұман мен аспан сағатқа қарай өзгереді.
func daylight() -> void:
	var h := clock
	var day := smoothstep(6.0, 8.5, h) * (1.0 - smoothstep(17.0, 19.5, h))
	var dusk := maxf(1.0 - absf(h - 6.7) / 1.7, 1.0 - absf(h - 18.4) / 1.7)
	dusk = clampf(dusk, 0.0, 1.0)
	var u := clampf((h - 5.6) / 13.6, 0.0, 1.0)
	var sun := Vector3(cos(u * PI) * 0.95, sin(u * PI) * 0.5 + 0.1, 0.45).normalized()
	var night_dir := Vector3(0.45, 0.6, -0.62).normalized()
	var up := h > 5.6 and h < 19.2
	var dir := sun if up else night_dir
	moon.look_at_from_position(dir * 10.0, Vector3.ZERO)
	var edge := clampf(minf(absf(h - 5.6), absf(h - 19.2)) / 0.7, 0.0, 1.0)
	moon.light_color = Color("ffdfb8").lerp(Color("ff9a5a"), dusk) if up else Color("b9ccf5")
	moon.light_energy = (lerpf(1.0, 1.15, day) if up else 0.95) * edge
	env.ambient_light_color = Color("6d80b4").lerp(Color("8fa0c8"), day).lerp(Color("b08fb0"), dusk * 0.7)
	env.ambient_light_energy = lerpf(0.36, 0.36, day)
	env.fog_light_color = Color("1f2c50").lerp(Color("8b9fc4"), day).lerp(Color("c98a72"), dusk * 0.75)
	env.fog_density = lerpf(0.0042, 0.0028, day)
	sky.set_shader_parameter("day", day)
	sky.set_shader_parameter("dusk", dusk)
	sky.set_shader_parameter("sun_dir", sun)

func sfx(n: String, tone := 1.0) -> void:
	for p: AudioStreamPlayer in voices:
		if not p.playing:
			p.stream = sounds[n]
			p.pitch_scale = tone
			p.volume_db = -7.0 if n == "step" else -3.0
			p.play()
			return

func tune(n: String) -> void:
	if music.stream == sounds.get(n) and music.playing:
		return
	music.stream = sounds[n]
	music.volume_db = -13.0 if n == "calm" else -9.0
	music.play()

func mouse(captured: bool) -> void:
	if not bot:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE

func mark(n: String) -> void:
	if bot:
		bot.mark(n)

# ---------------------------------------------------------------- Орын
func place(kind: String) -> void:
	if world and world.kind == kind:
		return
	if world:
		world.queue_free()
	if life:
		life.queue_free()
		life = null
	steps.clear()
	chase = null
	if kind in Part1.WORLDS:
		world = part.make(kind)
		randomize()     # әлем әрдайым бірдей құрылады, ал ойын барысы кездейсоқ
		add_child(world)
		env.glow_enabled = true
		env.adjustment_enabled = true
		moon.shadow_enabled = true
		if not wind.playing:
			wind.stream = sounds.wind
			wind.play()
		apply_opts()
		return
	var cave := kind == "cave"
	world = Cave.new(self) if cave else Valley.new(self)
	add_child(world)
	if not cave:
		life = Life.new(self, world)
		add_child(life)
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25 if not cave else 1.5
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.1
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	if cave:
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color("0a0a16")
		env.ambient_light_color = Color("6a6aa8")
		env.ambient_light_energy = 0.42
		env.fog_light_color = Color("1a1830")
		env.fog_density = 0.012
	else:
		var dome := Sky.new()
		sky = ShaderMaterial.new()
		sky.shader = preload("res://shaders/sky.gdshader")
		dome.sky_material = sky
		dome.radiance_size = Sky.RADIANCE_SIZE_64
		dome.process_mode = Sky.PROCESS_MODE_INCREMENTAL
		env.sky = dome
		env.background_mode = Environment.BG_SKY
	moon.visible = not cave
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 90
	moon.light_angular_distance = 0.6
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.22
	if not cave:
		daylight()
	wind.stream = sounds.wind
	wind.volume_db = -24.0 if cave else -12.0
	if not wind.playing:
		wind.play()
	apply_opts()

## Орынды жүктеу: алдымен жазу шығады, сосын әлем құрылады.
func enter(kind: String) -> void:
	if world and world.kind == kind:
		return
	var l := CanvasLayer.new()
	l.layer = 20
	var t := Label.new()
	t.text = "Аңғар жүктеліп жатыр..." if kind == "valley" else "Жүктеліп жатыр..."
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.add_theme_font_override("font", preload("res://fonts/Philosopher-Bold.ttf"))
	t.add_theme_font_size_override("font_size", 30)
	t.add_theme_color_override("font_color", Color("d9a24e"))
	l.add_child(t)
	add_child(l)
	for i in 3:
		await frame
	place(kind)
	await frame
	l.queue_free()

func put(n: Node3D, at: Vector3, face_to = null) -> void:
	n.global_position = Vector3(at.x, world.height(at), at.z)
	if face_to != null:
		n.rotation.y = atan2(face_to.x - at.x, face_to.z - at.z)

func behind_hero() -> void:
	yaw = hero.rotation.y + PI
	pitch = -0.1

func arrive(at: Vector3, look: Vector3) -> void:
	put(hero, at, look)
	hero.vel = Vector3.ZERO
	put(dragon, at + Vector3(-1.4, 0, 0.6), look)
	behind_hero()

# ---------------------------------------------------------------- Камера
func shot(pos: Vector3, look: Vector3, fov := 46.0) -> void:
	cine = {pos = world.camera(pos), look = look, fov = fov}

## Кейіпкердің беті: сүйектің нақты орны, сондықтан ұшса да, тізерлесе де дәл.
func focus(n: Node3D) -> Vector3:
	if n.has_method("face_at"):
		return n.face_at()
	if n is Folk.Giant:
		return n.head.global_position
	var r: Rig = n.rig
	var up := 0.09 * n.scale.y
	if n is Drake: up = 0.1
	elif n is Dragon: up = 0.12 * n.size * n.big
	elif n is Wolf: up = 0.0
	elif n is Goblin: up = 0.1
	return r.tip("Head") + Vector3(0, up, 0)

## Камера мен бет арасында тас, ағаш, үй немесе төбе бар ма (0 болса, ашық).
func blocked(from: Vector3, to: Vector3) -> int:
	var n := 0
	for i in 6:
		var p := from.lerp(to, i / 7.0)
		if p.y < world.height(p) + 0.15:
			n += 2
		if not world.clear_at(p):
			n += 1
	return n

func shot_of(n: Node3D) -> void:
	var f := focus(n)
	var other: Node3D = hero if n != hero else (dragon if not (boss.visible and boss.state == "down") else boss)
	var d := Kit.flat(other.global_position - n.global_position)
	if d.length() < 0.2:
		d = n.global_basis.z
	var reach := 2.0
	if n is Dragon: reach = 0.75 + 1.15 * n.height()
	elif n is Boss: reach = 3.0
	elif n is Drake: reach = 3.4 + 1.4 * n.height()
	elif n is Folk.Giant: reach = 38.0
	elif n is Life.Soul: reach = 2.1
	elif n is Wolf: reach = 3.4
	elif n is Folk.Gnome or n is Goblin: reach = 2.3
	if n.has_method("reach"): reach = n.reach()
	# Камера мен сөйлеушінің арасында ешкім тұрмайтын бұрышты таңдаймыз
	var p := f
	var room := -99.0
	for side: float in [-0.5, 0.62, -0.95, 1.05, -1.4, 1.5]:
		var c: Vector3 = world.camera(f + d.normalized().rotated(Vector3.UP, side) * reach + Vector3(0, 0.12, 0))
		var gap := 1.0
		var crowd: Array = [hero, dragon, boss, wolf]
		if life:
			crowd += life.souls
		crowd += part.cast.values()
		for o: Node3D in crowd:
			if o != n and o.visible:
				var near := Geometry3D.get_closest_point_to_segment(o.global_position, Kit.flat(c) + Vector3(0, o.global_position.y, 0), Kit.flat(f) + Vector3(0, o.global_position.y, 0))
				gap = minf(gap, near.distance_to(o.global_position) - (0.0 if o != dragon else 0.4 * dragon.size))
		gap -= blocked(c, f) * 0.3 + absf(side) * 0.3
		if gap > room + 0.05:
			room = gap
			p = c
	var drop := reach * 0.13 if not n is Ulan else -0.15      # Ұланның басы үлкен: кадрға толық сияды
	shot(p - Vector3(0, 0.3, 0) if n == boss and boss.state == "down" else p, f - Vector3(0, drop, 0), 42)

func _camera(dt: float) -> void:
	var pos: Vector3
	var look: Vector3
	var fov := 64.0
	var rate := 14.0
	if cine != null:
		pos = cine.pos
		look = cine.look
		fov = cine.fov
		rate = cine.get("rate", 3.2)
	elif chase != null:
		pos = chase.pos
		look = chase.look
		fov = chase.fov
		rate = chase.get("rate", 7.0)
	else:
		var aim := hero.draw > 0
		var b := Basis.from_euler(Vector3(pitch, yaw, 0))
		var piv := hero.global_position + Vector3(0, 1.72, 0)
		var duel: bool = fighting and boss.visible
		var back := 2.6 if aim else (5.4 if duel else (4.9 if fighting else 4.1))
		pos = piv + b * Vector3(0.95 if duel else 0.62, 0.12, back)
		var room: float = world.boom(piv, pos)
		boom = lerpf(boom, room, 1.0 - exp(-(20.0 if room < boom else 4.0) * dt))
		pos = world.camera(piv.lerp(pos, boom))
		look = piv + b * Vector3(0.62, 0.12, -20)
		fov = 52.0 if aim else 66.0
	var far := cam.global_position.distance_to(pos) > (7.0 if cine != null else (40.0 if chase != null else 14.0))
	var k := 1.0 if far else 1.0 - exp(-rate * dt)
	var q := Transform3D(Basis(), pos).looking_at(look).basis if pos.distance_to(look) > 0.05 else cam.global_basis
	cam.global_position = cam.global_position.lerp(pos, k)
	cam.global_basis = Basis(cam.global_basis.orthonormalized().get_rotation_quaternion().slerp(q.get_rotation_quaternion(), 1.0 if cine == null and (chase == null or chase.get("snap", false)) else k))
	var eye := cam.attributes as CameraAttributesPractical
	eye.dof_blur_far_enabled = opts.high and cine != null and pos.distance_to(look) < 14.0
	eye.dof_blur_far_distance = pos.distance_to(look) + 2.2
	eye.dof_blur_far_transition = 7.0
	cam.fov = lerpf(cam.fov, fov, 1.0 if far else 1.0 - exp(-8.0 * dt))
	var night := 1.0 - smoothstep(6.5, 9.0, clock) * (1.0 - smoothstep(16.0, 18.5, clock))
	key_light.light_energy = lerpf(key_light.light_energy, (0.35 if world.kind != "valley" else 0.4 + night * 2.0) if cine != null and speaking else 0.0, k if cine != null else 1.0)
	shake = maxf(shake - dt, 0)
	cam.h_offset = sin(time * 71.0) * shake * 0.16
	cam.v_offset = sin(time * 83.0) * shake * 0.16

# ---------------------------------------------------------------- Енгізу
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and cine == null:
		var s: float = 0.0024 * opts.sense * (0.6 if hero.draw > 0 else 1.0)
		yaw -= e.relative.x * s
		pitch = clampf(pitch - e.relative.y * s, -1.0 if part.scene != "yard" else -1.35, 0.6 if part.scene != "yard" else 1.25)
	elif e is InputEventMouseButton and e.pressed:
		if ui.talking:
			ui.advance()
		elif e.button_index == MOUSE_BUTTON_RIGHT and control:
			if not part.throw():
				breathe()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_F11:
				var w := get_window()
				w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			KEY_E, KEY_ENTER:
				if ui.talking: ui.advance()
				else: used = true
			KEY_SPACE:
				if ui.talking: ui.advance()
				elif control: hero.dodge(wish())
			KEY_F:
				if control and not part.active: breathe()
			KEY_1, KEY_2, KEY_3:
				if not in_menu: ui.choose(e.physical_keycode - KEY_1)

## Ойыншы қай бағытқа жүргісі келеді (камераға қатысты).
func wish() -> Vector3:
	if bot:
		return bot.move
	var v := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))).limit_length()
	return Basis(Vector3.UP, yaw) * Vector3(v.x, 0, v.y)

func _process(dt: float) -> void:
	time += dt
	if world and world.kind == "valley" and clock_run and not in_menu:
		clock += dt / 32.0
		if clock >= 24.0:
			clock -= 24.0
			life.day += 1
		daylight()
	if not world:
		return
	if bot:
		bot.tick(dt)
	var aim: bool = control and (bot.aim if bot else Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	var fwd := -Basis.from_euler(Vector3(pitch, yaw, 0)).z
	var strength := hero.draw
	if was_draw and not aim and strength > 0.18 and control:
		loose(strength)
	if aim and not was_draw:
		sfx("draw")
	was_draw = aim
	var run: bool = bot.run if bot else Input.is_physical_key_pressed(KEY_SHIFT)
	if part.busy_hands():
		aim = false
		was_draw = false
	hero.tick(dt, wish() if control else part.auto, run, aim, (cam.global_position + fwd * 30.0 - hero.global_position - Vector3(0, 1.42, 0)) if aim else fwd)
	_missiles(dt)
	beam.visible = target != null
	if target != null:
		beam.global_position = Vector3(target.x, world.height(target) + 0.2, target.z)
	_camera(dt)
	frame.emit()
	used = false

# ---------------------------------------------------------------- Шайқас
func living() -> Array:
	return foes.filter(func(f): return f.alive())

func loose(k: float) -> void:
	hero.rest = 0.22
	sfx("shoot", 0.85 + k * 0.25)
	if part.scene == "gorge":
		part.noise(hero.global_position, 13.0)
	var o := cam.global_position
	var f := -cam.global_basis.z
	var hit := o + f * 42.0
	# Нысанаға сәл көмектесу: көздеуіш жауға жақын болса, жебе соған бұрылады
	var best := 1.1
	for e in living():
		var c: Vector3 = e.center()
		var along := (c - o).dot(f)
		if along > 1.5:
			var gap := (o + f * along).distance_to(c)
			if gap < best:
				best = gap
				hit = (o + f * along).lerp(c, 0.55)
	var from: Vector3 = hero.bow.global_position
	var v := (hit - from).normalized() * lerpf(22, 46, k)
	var n := Kit.pivot(self, from)
	Kit.part(n, Kit.cone(0.018, 0.018, 0.8, 5), Kit.mat(Color("d9b98a"), 0.4), Vector3.ZERO, Vector3(90, 0, 0))
	Kit.part(n, Kit.ball(0.05, 6, 4), Kit.mat(Color("ffc27a"), 3.0, 0.0), Vector3(0, 0, 0.42))
	Kit.sparks(n, Color(1, 0.75, 0.4, 0.7), 26, 0.35, 0.03, {speed = 0.2, radius = 0.02})
	arrows.append({node = n, vel = v, dmg = lerpf(2.0, 9.0, k) * power, age = 0.0})

func breathe() -> void:
	if dragon.cool > 0 or not dragon.follow or dragon.breath > 0:
		return
	var near = null
	var best := 13.0
	for e in living():
		var d: float = e.global_position.distance_to(hero.global_position) - (6.0 if e.winding() else 0.0)
		if d < best:
			best = d
			near = e
	if near == null:
		return
	dragon.cool = FIRE_WAIT
	var to: Vector3 = Kit.flat(hero.global_position - near.global_position).normalized()
	dragon.spot = near.global_position + to.rotated(Vector3.UP, 0.5) * 2.4
	dragon.fire(near.center())
	await wait(0.28)
	for e in living():
		if e == near or e.global_position.distance_to(near.global_position) < 2.2:
			var open: bool = e.winding()
			e.damage(6.0)
			Kit.burst(world, e.center(), Color("ff9a3c"), 20, 4.0)
			if e.alive() and (open or e is Goblin):
				e.stun(2.6)
				if e is Boss:
					ui.toast("Жезтырнақ есеңгіреді!", 1.4)
	await wait(0.5)
	dragon.spot = null

func _missiles(dt: float) -> void:
	for a in arrows.duplicate():
		a.age += dt
		a.vel.y -= 5.0 * dt
		var gone: bool = a.age > 3.0
		for s in 4:
			if gone:
				break
			a.node.global_position += a.vel * dt / 4.0
			var p: Vector3 = a.node.global_position
			for e in living():
				var z: Vector2 = e.size()
				if Kit.flat(p - e.global_position).length() < z.x and p.y > e.global_position.y - 0.1 and p.y < e.global_position.y + z.y:
					e.damage(a.dmg)
					Kit.burst(world, p, Color("ffd9a0"), 12, 4.0, 0.05)
					gone = true
					break
			if not gone and p.y < world.height(p):
				Kit.burst(world, p, Color("cfe0ff"), 8, 2.5, 0.05)
				gone = true
		if gone:
			a.node.queue_free()
			arrows.erase(a)
		else:
			a.node.look_at(a.node.global_position - a.vel)
	for s in stones.duplicate():
		s.vel.y -= 14.0 * dt
		s.node.position += s.vel * dt
		var hit: bool = s.node.global_position.distance_to(hero.global_position + Vector3(0, 0.9, 0)) < 0.75
		if hit:
			hero.hurt(s.from)
		if hit or s.node.global_position.y < world.height(s.node.global_position):
			Kit.burst(world, s.node.global_position, Color("b9c4dc"), 10, 3.0, 0.05)
			s.node.queue_free()
			stones.erase(s)

func calm() -> void:
	for l in [arrows, stones]:
		for a in l:
			if is_instance_valid(a.node):
				a.node.queue_free()
		l.clear()
	for f in foes:
		if is_instance_valid(f) and (f is Goblin or f is Vivern):
			f.queue_free()
	if life:
		life.raid.clear()
	foes.clear()
	fighting = false

# ---------------------------------------------------------------- Сахна құралдары
func wait(sec: float) -> void:
	var end := time + sec
	while time < end:
		await frame

func fill(s: String) -> String:
	return s.replace("{ат}", save.get("name", "Балапан"))

func actor(n: String) -> Node3D:
	if n == "":
		return null
	match n:
		"Ерен": return hero
		"Балапан", "{ат}": return dragon
		"Жезтырнақ": return boss
		"Гном": return world.gnome if world.kind == "valley" else null
		"Алып": return world.giant
		"Гоблин":
			var l := living()
			return l[0] if l.size() else null
	if part.cast.has(n):
		return part.cast[n]
	if life:
		for q in life.souls:
			if q.called == n:
				return q
	return null

func say(lines, shots := true) -> void:
	if lines is String:
		lines = Story.T[lines]
	control = false
	ui.toast_l.text = ""
	for l in lines:
		speaking = actor(l[0])
		if speaking and shots:
			shot_of(speaking)
		if speaking == dragon:
			if dragon.grown: sfx("roar", 0.8)
			else: sfx("chirp", 0.9 + randf() * 0.3)
		elif speaking is Goblin:
			sfx("chirp", 0.7)
		await ui.say(fill(l[0]), fill(l[1]))
	speaking = null
	if not cut:
		release()

func release() -> void:
	cut = false
	cine = null
	control = true
	behind_hero()
	mouse(true)

func ask(key) -> int:
	control = false
	var list: Array = Story.T[key] if key is String else key
	var r := await ui.pick(list.map(func(x): return fill(x)))
	if not cut:
		release()
	return r

func reach(at: Vector3, r: float, text: String) -> void:
	target = at
	ui.goal(text)
	while Kit.flat(hero.global_position - at).length() > r:
		await frame
	target = null
	ui.goal("")

func use(at: Vector3, r: float, text: String) -> void:
	while true:
		var near := Kit.flat(hero.global_position - at).length() < r
		ui.hint("E  " + text if near else "")
		if near and used:
			break
		await frame
	ui.hint("")

func checkpoint(n: String) -> void:
	save.at = n
	store()

func battle(over: Callable) -> bool:
	fighting = true
	turn = time + 1.0
	tune("battle")
	while hero.hp > 0 and not over.call():
		await frame
	fighting = false
	tune("calm")
	if hero.hp > 0:
		return true
	control = false
	mark("lost")
	Engine.time_scale = 0.35
	await ui.fade(1.0, 0.5)
	Engine.time_scale = 1.0
	calm()
	boss.clear()
	hero.hp = hero.max_hp
	return false

func goblins(at: Array) -> void:
	for i in at.size():
		var n := Goblin.new(self, at[i][1])
		add_child(n)
		put(n, at[i][0], hero.global_position)
		foes.append(n)

# ---------------------------------------------------------------- Тарау
func play() -> void:
	if idle:
		part.active = true
		part.props()
		return
	if not old:
		part.play()
		return
	while true:
		in_menu = true
		control = false
		cut = true
		calm()
		dragon.reset()
		dragon.follow = false
		wolf.hide()
		boss.hide()
		place("cave")
		put(dragon, Cave.NEST + Vector3(0, 0, 0.1), Vector3(0, 0, 9))
		put(hero, Vector3(0.4, 0, 10.6), Vector3.ZERO)
		dragon.look = hero
		shot(Vector3(-1.5, 1.35, 3.0), Cave.NEST + Vector3(-0.3, 1.25, 0), 50)
		tune("calm")
		ui.fade(0.0, 1.2)
		mark("menu")
		var r := await ui.menu(save.get("at", "") in ORDER)
		if r == 2:
			get_tree().quit()
			return
		if r == 1:
			save = {}
		await ui.fade(1.0, 0.5)
		in_menu = false
		var from: String = save.get("at", "cave")
		while true:
			var other := await run(from)
			if other == 0:
				from = "choice"
			elif other == 1:
				save = {}
				from = "cave"
			else:
				get_tree().quit()
				return

func run(from: String) -> int:
	in_menu = false
	strengthen()
	clock_run = false
	dragon.reset()
	for i in range(ORDER.find(from), ORDER.size()):
		checkpoint(ORDER[i])
		await call("do_" + ORDER[i])
	in_menu = true
	control = false
	var e: Array = Story.END["kill" if save.end == 0 else "free"]
	mark("end")
	var r := await ui.finish(e[0], fill(e[1]))
	await ui.fade(1.0, 0.6)
	return r

func do_cave() -> void:
	if world:
		world.kind = "old"
	place("cave")
	dragon.follow = false
	dragon.look = hero
	put(dragon, Cave.NEST + Vector3(0, 0, 0.1), Vector3(0, 0, 9))
	put(hero, Vector3(0.4, 0, 10.6), Vector3.ZERO)
	behind_hero()
	cut = true
	shot(Vector3(-5.5, 3.2, 8.5), Vector3(1.5, 1.2, -3), 58)
	ui.fade(0.0, 1.6)
	await say("intro", false)
	release()
	mark("cave")
	ui.toast("Тышқанмен қара, WASD пернелерімен жүр", 4.0)
	await reach(Cave.NEST, 3.2, "Күлдің ішіндегі жарыққа жақында")
	cut = true
	put(dragon, Cave.NEST + Vector3(0, 0, 0.1), hero.global_position)
	mark("wake")
	await say("wake")
	var r := await ask("wake_pick")
	await say("bread" if r == 0 else "bow")
	sfx("scream", 0.8)
	shake = 0.7
	await wait(0.7)
	dragon.spot = hero.global_position - hero.global_basis.z * 0.2 + hero.global_basis.x * 0.75
	await wait(0.8)
	await say("scream")
	var i := await ask(Story.NAMES.map(func(n): return n[0]))
	save.name = Story.NAMES[i][0]
	await say([["{ат}", Story.NAMES[i][1]]])
	cut = false
	await say("torch_intro")
	dragon.spot = null
	dragon.follow = true
	var lit := 0
	while lit < 3:
		ui.goal("Ошақтарды тұтат: %d / 3" % lit)
		var near := -1
		for k in 3:
			var t: Dictionary = world.torches[k]
			if not t.lit and Kit.flat(hero.global_position - t.node.position).length() < 2.6:
				near = k
		var best = null
		for t in world.torches:
			if not t.lit and (best == null or hero.global_position.distance_to(t.node.position) < hero.global_position.distance_to(best)):
				best = t.node.position
		target = best
		ui.hint("E  Тұтандыру" if near >= 0 else "")
		if near >= 0 and used:
			ui.hint("")
			target = null
			var p: Vector3 = world.torches[near].node.position
			var side := Kit.flat(hero.global_position - p).normalized().rotated(Vector3.UP, 0.8)
			dragon.spot = p + side * 1.5
			await wait(0.55)
			dragon.fire(p)
			await wait(0.35)
			world.light(near)
			await wait(0.6)
			lit += 1
			dragon.look = hero
			if lit == 3:
				cut = true
			mark("torch%d" % lit)
			await say("torch%d" % lit)
			dragon.spot = null
		await frame
	target = null
	save.truth = await ask("mother_pick") == 0
	await say("truth" if save.truth else "silence")
	shot(Vector3(2.2, 1.9, -6.5), Vector3(0, 1.4, -14), 56)
	await wait(0.7)
	world.melt()
	await wait(1.9)
	release()
	await reach(Vector3(0, 0, -15.5), 1.6, "Үңгірден шық")
	control = false
	await ui.fade(1.0, 0.8)

func done(id: String) -> bool:
	return id in save.get("done", [])

func finish(id: String) -> void:
	if not done(id):
		save.done = save.get("done", []) + [id]
	save.clock = clock
	store()

func rune_count() -> int:
	return ["camp", "lake", "wolf"].filter(func(x): return done(x)).size()

func strengthen(heal := true) -> void:
	hero.max_hp = 5 + (1 if save.get("gift") == 1 else 0) + (1 if save.get("warm", false) else 0)
	power = 1.35 if save.get("gift") == 0 else 1.0
	FIRE_WAIT = 6.0 - 0.8 * ["ice", "stone", "wood"].filter(func(x): return done(x)).size()
	if heal:
		hero.hp = hero.max_hp

func footprint(p: Vector3, turn: float) -> void:
	if not world or world.kind != "valley":
		return
	if steps.size() < 70:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.16, 0.2, 0.34, 0.42)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		steps.append(Kit.part(world, Kit.ball(0.5, 12, 3), Kit.cache.get_or_add("step", m)))
		steps[-1].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	step_i = (step_i + 1) % 70
	var n: MeshInstance3D = steps[mini(step_i, steps.size() - 1)]
	var side := Vector3(cos(turn), 0, -sin(turn)) * (0.11 if step_i % 2 else -0.11)
	n.global_position = world.on(p + side) + Vector3(0, 0.02, 0)
	n.rotation = Vector3(0, turn, 0)
	n.scale = Vector3(0.24, 0.03, 0.42)

## Жақын оттың басында қайта тұру.
func respawn() -> void:
	var f: Vector3 = Valley.FIRES[save.get("fire", 0)]
	arrive(f, f + Vector3(-3, 0, 1))
	hero.hp = hero.max_hp
	release()
	ui.fade(0.0, 0.8)

func skirmish(at: Array, center: Vector3) -> bool:
	goblins(at.map(func(x): return [center + x[0], x[1]]))
	var won := await battle(func(): return living().is_empty())
	if won:
		await wait(0.7)
		calm()
	return won

func do_valley() -> void:
	await enter("valley")
	clock = 7.0
	clock_run = false
	daylight()
	dragon.follow = true
	dragon.look = hero
	wolf.hide()
	boss.hide()
	arrive(Valley.START, Valley.AMBUSH)
	cut = true
	shot(world.on(Valley.START) + Vector3(-5.5, 6.5, 9.5), Vector3(8, 5, 0), 62)
	ui.fade(0.0, 1.6)
	await wait(1.2)
	mark("valley")
	if not save.get("met", false):
		await say("valley", false)
	release()
	var won := false
	while not won:
		await reach(Valley.AMBUSH + Vector3(0, 0, 10), 5.0, "Соқпақпен төмен түс")
		sfx("chirp", 0.6)
		goblins([[Valley.AMBUSH + Vector3(-3, 0, -3), false], [Valley.AMBUSH + Vector3(3.5, 0, -4), false], [Valley.AMBUSH + Vector3(0, 0, -8), true]])
		if not save.get("met", false):
			await say("ambush")
			save.met = true
		ui.goal("Гоблиндерді тойтар")
		ui.toast("Тышқанның сол жағын ұстап садақ тарт. Бос орын: жалтару. F: айдаһардың оты", 6.0)
		mark("goblins")
		won = await battle(func(): return living().is_empty())
		if not won:
			arrive(Valley.START, Valley.AMBUSH)
			release()
			ui.fade(0.0, 0.8)
	hero.hp = hero.max_hp
	await wait(0.8)
	calm()
	await say("ambush_won")

## Ашық әлем: ойыншы қайда барса, сол оқиға басталады.
func do_open() -> void:
	await enter("valley")
	clock = save.get("clock", 7.5)
	clock_run = true
	daylight()
	dragon.follow = true
	dragon.look = hero
	boss.hide()
	strengthen()
	if done("camp"):
		world.uncage(true)
		world.gnome.hide()
	for id in ["lake", "wolf"]:
		if done(id):
			world.rune(id).node.hide()
	if save.get("wolf", false):
		wolf.show()
		put(wolf, Valley.CROSS)
	if done("giant"):
		world.giant.eyes.set_shader_parameter("glow", 5.0)
		world.giant.ice.visible = not save.get("warm", false)
	world.show_runes(rune_count())
	if rune_count() == 3:
		world.open_gate(true)
	if ui.veil.visible or hero.global_position.distance_to(world.on(Valley.AMBUSH)) > 40:
		var f: Vector3 = Valley.FIRES[save.get("fire", 0)]
		arrive(f, f + Vector3(0, 0, -4))
	release()
	ui.fade(0.0, 0.8)
	if not save.get("told", false):
		save.told = true
		ui.toast("M: карта. Қайда барарыңды өзің таңда", 6.0)
	mark("open")
	var beaten := {}
	var spared := {}
	roaming = true
	while true:
		var p := hero.global_position
		var n := rune_count()
		ui.goal("Элф қақпасынан өт" if world.gate_open else "Рунаны тап: %d / 3" % n)
		if save.get("wolf", false):
			var beside := hero.global_position + hero.global_basis.x * 2.6 - hero.global_basis.z * 1.8
			if Kit.flat(wolf.global_position - p).length() > 5.0:
				wolf.goal = beside
		if world.gate_open and p.z < Valley.GATE.z - 5.0 and absf(p.x) < 10.0:
			break
		if n == 3 and not world.gate_open and Kit.flat(p - Valley.GATE).length() < 17.0:
			cut = true
			shot(Valley.GATE + Vector3(3.5, 8.0, 19), Valley.GATE + Vector3(0, 8.0, 0), 56)
			await wait(1.0)
			world.open_gate()
			await wait(2.0)
			mark("gate")
			await say("gate", false)
			release()
		if not done("camp") and Kit.flat(p - Valley.CAMP).length() < 19.0:
			await _camp()
		elif not done("lake") and Kit.flat(p - Valley.LAKE).length() < 20.5:
			await _kraken()
		elif not done("wolf") and Kit.flat(p - Valley.WOLF).length() < 12.0:
			await _wolf()
		elif not done("giant") and Kit.flat(p - Valley.HAND).length() < 11.0:
			await _giant()
		for d: Drake in life.drakes:
			var far := Kit.flat(p - d.nest).length()
			if far > 22.0:
				spared.erase(d.kind)
			elif far < 9.5 and d.resting() and not d.guest and d.kind != "sand" and not done(d.kind) and not spared.has(d.kind):
				spared[d.kind] = true
				await _drake(d)
		for i in Valley.PATROLS.size():
			if not beaten.has(i) and not done("camp") and Kit.flat(p - Valley.PATROLS[i]).length() < 13.0:
				if await skirmish([[Vector3(-2, 0, -3), false], [Vector3(2, 0, -4), i == 1]], Valley.PATROLS[i]):
					beaten[i] = true
				else:
					respawn()
		# Шапқыншыларға тап болса, ауылмен бірге шайқасады
		if life.nearest_goblin(hero.global_position, 12.0):
			foes = life.raid.duplicate()
			ui.toast("Гоблиндердің түнгі шапқыны!", 2.4)
			if await battle(func(): return living().is_empty()):
				await wait(0.6)
				calm()
				ui.toast("Ауыл тыныш ұйықтайды", 2.4)
			else:
				respawn()
		await _nearby()
		await frame
	roaming = false
	ui.goal("")
	clock_run = false

## Қасындағы от немесе сөйлесетін адам.
func _nearby() -> void:
	var soul: Life.Soul = life.named_near(hero.global_position)
	var fire := -1
	for i in Valley.FIRES.size():
		if Kit.flat(hero.global_position - Valley.FIRES[i] - Vector3(3.2, 0, 0)).length() < 2.4:
			fire = i
	ui.hint("E  %s: сөйлесу" % soul.called if soul else ("E  От басында демалу" if fire >= 0 else ""))
	if not used:
		return
	if soul:
		ui.hint("")
		life.partner = soul
		var all: Array = Story.TALK[soul.lines]
		var k: int = save.get("talk", {}).get(soul.lines, 0)
		var said: Dictionary = save.get("talk", {})
		said[soul.lines] = k + 1
		save.talk = said
		mark("talk")
		await say(all[k % all.size()])
		life.partner = null
	elif fire >= 0:
		ui.hint("")
		cut = true
		save.fire = fire
		var f: Vector3 = world.on(Valley.FIRES[fire] + Vector3(3.2, 0, 0))
		await ui.fade(1.0, 0.5)
		put(hero, f + Vector3(-1.5, 0, 0.6), f)
		put(dragon, f + Vector3(-0.8, 0, -1.4), f)
		shot(f + Vector3(2.2, 1.0, 2.6), f + Vector3(-0.9, 0.95, -0.3), 48)
		hero.hp = hero.max_hp
		var k: int = save.get("chats", 0)
		save.chats = k + 1
		save.clock = clock
		store()
		ui.fade(0.0, 0.7)
		mark("fire")
		await say(Story.FIRE[k % Story.FIRE.size()], false)
		var r := await ask(["Таңға дейін ұйықтау", "Кешке дейін күту", "Жолға шығу"])
		if r < 2:
			await ui.fade(1.0, 0.6)
			if r == 0 and clock > 6.5:
				life.day += 1
			clock = 6.6 if r == 0 else 18.2
			daylight()
			for q in life.souls:
				q.global_position = world.on(q.task(clock)[1])
			await wait(0.3)
			ui.fade(0.0, 0.8)
		release()

## Жабайы айдаһардың ұясы: сөйлесу, соғысу немесе шегіну.
func _drake(d: Drake) -> void:
	cut = true
	d.state = "perch"
	d.t = 0
	d.rotation.y = atan2(hero.global_position.x - d.global_position.x, hero.global_position.z - d.global_position.z)
	sfx("roar", 0.7 if d.kind == "stone" else 1.0)
	shake = 0.6
	shot_of(d)
	mark("drake_" + d.kind)
	await say(Story.DRAKE[d.kind].meet, false)
	var r := await ask("drake_pick")
	if r == 0:
		put(dragon, d.nest + Kit.flat(hero.global_position - d.nest).normalized() * 3.4, d.global_position)
		dragon.spot = dragon.global_position
		dragon.look = d
		shot(world.on(d.nest) + Kit.flat(hero.global_position - d.nest).normalized().rotated(Vector3.UP, 1.1) * 7.0 + Vector3(0, 1.5, 0), world.on(d.nest) + Vector3(0, 1.3, 0), 50)
		await wait(0.5)
		await say(Story.DRAKE[d.kind].talk, false)
		dragon.spot = null
		dragon.look = hero
		_scale(d.kind)
	elif r == 1:
		release()
		ui.goal(d.info.name)
		foes = [d]
		d.begin()
		var won := await battle(func(): return d.hp <= 0)
		if not won:
			d.calm_down()
			respawn()
			return
		await wait(1.6)
		foes.clear()
		await say("drake_beaten")
		_scale(d.kind)
	else:
		await say("drake_leave", false)
	release()

func _scale(id: String) -> void:
	finish(id)
	strengthen(false)
	Kit.burst(world, world.on(Valley.NESTS[id]) + Vector3(0, 1, 0), Color(Drake.KINDS[id].shot), 40, 5.0, 0.05)
	sfx("metal", 1.4)
	ui.toast("Айдаһар қабыршағы: от тезірек қайта жанады", 3.2)

func _camp() -> void:
	if not save.get("camp", false):
		await say("camp")
		save.camp = true
	ui.goal("Гномды тұтқыннан босат")
	mark("camp")
	if not await skirmish([[Vector3(2, 0, -3), false], [Vector3(-3, 0, 2), false], [Vector3(-5, 0, -5), true], [Vector3(4, 0, 3), false]], Valley.CAMP):
		respawn()
		return
	hero.hp = hero.max_hp
	target = world.cage.position
	ui.goal("Торды аш")
	await use(world.cage.position, 3.0, "Торды ашу")
	target = null
	ui.goal("")
	world.uncage()
	await wait(0.5)
	cut = true
	mark("gnome")
	await say("gnome")
	save.gift = await ask("gnome_pick")
	await say("gnome_bow" if save.gift == 0 else "gnome_coat")
	strengthen()
	await say("camp_done")
	finish("camp")
	_got_rune()
	await ui.fade(1.0, 0.4)
	world.gnome.hide()
	ui.fade(0.0, 0.5)
	release()

func _got_rune() -> void:
	sfx("metal", 0.8)
	world.show_runes(rune_count())
	ui.toast("Руна табылды: %d / 3" % rune_count(), 3.0)

func _take(id: String) -> void:
	var r: Dictionary = world.rune(id)
	Kit.burst(world, r.at + Vector3(0, 1.3, 0), Color("8ff5e2"), 50, 5.0, 0.04)
	r.node.hide()
	finish(id)
	_got_rune()

func _kraken() -> void:
	if not save.get("seen", false):
		save.seen = true
		cut = true
		var side := Kit.flat(hero.global_position - Valley.LAKE).normalized()
		shot(Valley.LAKE + side * 21.0 + side.rotated(Vector3.UP, PI / 2) * 3.0 + Vector3(0, 2.4, 0), Valley.LAKE + Vector3(0, 3.0, 0), 58)
		mark("kraken")
		await wait(0.7)
		await say("kraken", false)
		release()
	ui.goal("Мұздағы рунаны ал")
	var r: Dictionary = world.rune("lake")
	var got := false
	var next := time + 0.8
	target = r.at
	tune("battle")
	while hero.hp > 0:
		var d := Kit.flat(hero.global_position - Valley.LAKE).length()
		var near := not got and Kit.flat(hero.global_position - r.at).length() < 2.6
		ui.hint("E  Рунаны алу" if near else "")
		if near and used:
			got = true
			target = null
			ui.hint("")
			_take("lake")
			sfx("roar", 0.55)
			shake = 1.0
			ui.goal("Мұздан қаш!")
			mark("slam")
		if d > 21.5:
			break
		if time > next and d < 20.0:
			next = time + (0.95 if got else 1.5)
			_slam(hero.global_position + Kit.flat(hero.vel) * 0.55)
		await frame
	target = null
	ui.hint("")
	tune("calm")
	if hero.hp <= 0:
		control = false
		mark("lost")
		await ui.fade(1.0, 0.6)
		respawn()
	elif got:
		await wait(0.8)
		await say("kraken_done")

## Кракеннің соққысы: көлеңке түседі, сосын қармалауыш құлайды.
func _slam(at: Vector3) -> void:
	at = Vector3(at.x, 0.04, at.z)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.03, 0.0, 0.08, 0.0)
	var mark_n := Kit.part(world, Kit.cone(2.1, 2.1, 0.02, 32), m, at)
	create_tween().tween_property(m, "albedo_color:a", 0.62, 0.8)
	var side := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	var arm := Folk.tentacle(world, at + side * 7.0, 8.5, 0.0)
	arm.scale = Vector3(1, 0.05, 1)
	arm.rotation = Vector3(0, atan2(side.x, side.z), 0)
	var tw := create_tween()
	tw.tween_property(arm, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.15)
	tw.tween_property(arm, "rotation:x", -1.45, 0.16).set_ease(Tween.EASE_IN)
	await wait(0.93)
	if not is_instance_valid(mark_n):
		return
	sfx("ice", 0.7)
	shake = maxf(shake, 0.6)
	Kit.burst(world, at, Color("cfeaff"), 50, 8.0, 0.08)
	if Kit.flat(hero.global_position - at).length() < 2.1:
		hero.hurt(at + side)
	mark_n.queue_free()
	await wait(0.5)
	if is_instance_valid(arm):
		var back := create_tween()
		back.tween_property(arm, "scale", Vector3(1, 0.02, 1), 0.5)
		back.tween_callback(arm.queue_free)

func _wolf() -> void:
	var r: Dictionary = world.rune("wolf")
	if not save.has("wolf"):
		wolf.show()
		var d := Kit.flat(hero.global_position - Valley.WOLF).normalized()
		put(wolf, Valley.WOLF - d * 2.2, hero.global_position)
		wolf.goal = wolf.global_position
		sfx("howl")
		cut = true
		shot_of(wolf)
		mark("wolf")
		await say(Story.T.wolf.slice(0, 1), false)
		await say(Story.T.wolf.slice(1))
		shot_of(wolf)
		save.wolf = await ask("wolf_pick") == 0
		if save.wolf:
			await say("wolf_friend", false)
		else:
			wolf.goal = Valley.WOLF - d * 26.0
			sfx("howl", 0.8)
			await say("wolf_foe", false)
			wolf.hide()
		release()
	if not save.wolf and not save.get("pack", false):
		if not await skirmish([[Vector3(-4, 0, -4), false], [Vector3(4, 0, -4), false], [Vector3(-5, 0, 4), false], [Vector3(5, 0, 5), true]], Valley.WOLF):
			respawn()
			return
		save.pack = true
	target = r.at
	ui.goal("Рунаны ал")
	await use(r.at, 2.6, "Рунаны алу")
	target = null
	_take("wolf")

func _giant() -> void:
	cut = true
	shot(world.on(Valley.HAND) + Vector3(13, 5.5, 7), world.giant.position + Vector3(3, 17, 1), 62)
	await wait(1.4)
	sfx("roar", 0.4)
	shake = 1.2
	world.giant.wake()
	await wait(2.0)
	mark("giant")
	await say("giant", false)
	save.warm = await ask("giant_pick") == 0
	if save.warm:
		var at: Vector3 = world.giant.hand.global_position
		put(hero, Valley.HAND + Vector3(3, 0, 1), at)
		dragon.spot = Valley.HAND + Vector3(-3.5, 0, -1)
		shot(world.on(Valley.HAND) + Vector3(8, 3.0, 8), at + Vector3(0, 1.0, 0), 54)
		await wait(1.0)
		dragon.fire(at + Vector3(0, 1, 0))
		await wait(0.7)
		world.giant.thaw()
		sfx("ice")
		await wait(1.1)
		dragon.spot = null
		await say("giant_warm")
		strengthen()
		ui.toast("Алыптың алғысы: өмірің көбейді", 3.0)
	else:
		await say("giant_cold")
	finish("giant")
	release()

func do_arena() -> void:
	await enter("valley")
	dragon.follow = true
	clock = 22.0
	daylight()
	world.uncage(true)
	world.gnome.hide()
	world.open_gate(true)
	strengthen()
	if ui.veil.visible or hero.global_position.z > -88:
		arrive(Valley.GATE + Vector3(0, 0, -3), Valley.ARENA)
	boss.show()
	boss.state = "sleep"
	put(boss, Valley.ARENA + Vector3(0, 0, -6), hero.global_position)
	release()
	ui.fade(0.0, 0.8)
	await reach(Valley.ARENA + Vector3(0, 0, 9), 3.5, "Алаңға шық")
	if not save.get("duel", false):
		save.duel = true
		await say("fight_truth" if save.get("truth") else "fight_silence")
		cut = true
		sfx("scream")
		mark("boss")
		await say("meet")
		cut = false
	var won := false
	while not won:
		hero.hp = hero.max_hp
		boss.begin()
		foes = [boss]
		ui.boss(1.0)
		release()
		ui.goal("")
		ui.toast("Тырнағы жарқыраған сәтте F бас: айдаһардың оты оны есеңгіретеді", 6.0)
		won = await battle(func():
			if save.get("wolf") and boss.hp < Boss.MAX_HP * 0.5 and not boss.helped:
				boss.helped = true
				_wolf_help()
			return boss.state == "down")
		if not won:
			ui.boss_box.hide()
			arrive(Valley.ARENA + Vector3(0, 0, 10), Valley.ARENA)
			put(boss, Valley.ARENA + Vector3(0, 0, -6), hero.global_position)
			ui.fade(0.0, 0.8)
	ui.boss_box.hide()

func _wolf_help() -> void:
	wolf.show()
	put(wolf, Valley.ARENA + Vector3(-15, 0, 4))
	sfx("howl")
	ui.toast("Көкбөрі көмекке келді!", 2.4)
	mark("help")
	var end := time + 3.0
	while time < end and wolf.global_position.distance_to(boss.global_position) > 2.4:
		wolf.goal = boss.global_position
		await frame
	wolf.bite()
	if boss.state != "down":
		boss.damage(14)
		if boss.state != "down":
			boss.stun(4.0)
	Kit.burst(world, boss.center(), Color("9fd0ff"), 40, 7.0)
	await wait(0.6)
	wolf.goal = Valley.ARENA + Vector3(-12, 0, 7)

func do_choice() -> void:
	await enter("valley")
	clock = 22.0
	daylight()
	world.uncage(true)
	world.gnome.hide()
	world.open_gate(true)
	calm()
	dragon.reset()
	dragon.follow = false
	dragon.look = boss
	boss.show()
	boss.clear()
	boss.scale = Vector3.ONE
	boss.go("down")
	cut = true
	control = false
	if ui.veil.visible or hero.global_position.distance_to(boss.global_position) > 30:
		put(boss, Valley.ARENA + Vector3(0, 0, -2), Valley.ARENA + Vector3(0, 0, 5))
		put(hero, Valley.ARENA + Vector3(0, 0, 3.4), boss.global_position)
	else:
		await wait(0.9)
		await ui.fade(1.0, 0.4)
		var d := Kit.flat(hero.global_position - boss.global_position).normalized()
		if d.length() < 0.5:
			d = Vector3(0, 0, 1)
		var p := boss.global_position + d * 4.2
		if world.in_arena(p):
			put(hero, p, boss.global_position)
	var ahead := Kit.flat(boss.global_position - hero.global_position).normalized()
	hero.rotation.y = atan2(ahead.x, ahead.z)
	hero.vel = Vector3.ZERO
	put(dragon, hero.global_position + ahead.rotated(Vector3.UP, PI / 2) * 1.5 + ahead * 0.5, boss.global_position)
	if save.get("wolf"):
		wolf.show()
		put(wolf, hero.global_position - ahead * 2.5 - ahead.rotated(Vector3.UP, PI / 2) * 3.0, boss.global_position)
		wolf.goal = wolf.global_position
	shot_of(boss)
	ui.fade(0.0, 0.7)
	await wait(0.5)
	mark("kneel")
	await say("kneel")
	await say("kneel_truth" if save.get("truth") else "kneel_silence")
	var mid := (hero.global_position + boss.global_position) / 2.0
	shot(mid + ahead.rotated(Vector3.UP, PI / 2) * -5.5 + Vector3(0, 1.7, 0), mid + Vector3(0, 1.1, 0), 50)
	save.end = await ask("final_pick")
	if save.end == 0:
		sfx("shoot")
		await wait(0.25)
		sfx("scream", 0.6)
		Kit.burst(world, boss.center(), Color("ffb070"), 90, 9.0)
		var soul := Kit.pivot(world, boss.center())
		Kit.sparks(soul, Color(1.0, 0.7, 0.4), 160, 0.9, 0.09, {speed = 1.5, radius = 0.5})
		Kit.lamp(soul, Color("ff9a50"), 6, 12)
		create_tween().tween_property(boss, "scale", Vector3.ONE * 0.01, 1.2)
		await say("kill", false)
		boss.hide()
		shot(dragon.global_position + ahead * 8.5 + Vector3(-1.5, 1.5, 0), dragon.global_position + Vector3(0, 2.1, 0), 54)
		var tw := create_tween()
		tw.tween_property(soul, "global_position", dragon.global_position + Vector3(0, 0.7, 0), 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await wait(1.3)
		soul.queue_free()
		dragon.look = hero
		dragon.grow()
		sfx("roar")
		shake = 1.0
		Kit.burst(world, dragon.global_position + Vector3(0, 2.0, 0), Color("ff8a3c"), 90, 10.0)
		put(hero, dragon.global_position + ahead.rotated(Vector3.UP, -PI / 2) * 4.0, dragon.global_position)
		await wait(2.4)
		mark("grown")
		await say("kill_after")
	else:
		await say("free")
		Kit.burst(world, boss.center(), Color("cfe0ff"), 90, 7.0)
		create_tween().tween_property(boss, "scale", Vector3(0.01, 1.6, 0.01), 0.9)
		sfx("howl", 1.4)
		await wait(1.0)
		boss.hide()
		dragon.look = hero
		dragon.spot = hero.global_position + hero.global_basis.x * 0.95
		await wait(0.8)
		var fm := (hero.global_position + dragon.global_position) / 2.0
		shot(fm + ahead.rotated(Vector3.UP, 0.35) * 4.2 + Vector3(0, 1.3, 0), fm + Vector3(0, 0.75, 0), 46)
		mark("freed")
		await say("free_after")
	var c := (hero.global_position + dragon.global_position) / 2.0
	shot(c - ahead * 6.0 + Vector3(0, 1.3, 0), c + ahead * 4.0 + Vector3(0, 2.6, 0), 58)
	await wait(1.6)
