extends Node3D
## Ойынның жүрегі: басқару, камера, шайқас және 1-тараудың барысы.

signal frame
const FIRE_WAIT := 6.0
const ORDER := ["cave", "valley", "camp", "wolf", "arena", "choice"]
const SAVE := "user://save.cfg"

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
var pitch := -0.12
var shake := 0.0
var beam: Node3D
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
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bot=") and ResourceLoader.exists("res://tests/bot.gd"):
			bot = load("res://tests/bot.gd").new(self, a.trim_prefix("--bot="))
	for n in ["wind", "calm", "battle", "draw", "shoot", "hit", "hurt", "dodge", "fire", "metal", "scream", "chirp", "roar", "howl", "step", "ice", "tick"]:
		sounds[n] = load("res://sounds/%s.wav" % n)
	for n in ["wind", "calm", "battle"]:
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
	var full: bool = not world or world.kind == "valley"
	env.ssao_enabled = opts.high
	env.ssao_intensity = 2.4
	env.volumetric_fog_enabled = opts.high
	env.volumetric_fog_density = 0.012 if full else 0.03
	env.volumetric_fog_albedo = Color("8ea3d8") if full else Color("a48a90")
	env.volumetric_fog_length = 70
	get_viewport().msaa_3d = Viewport.MSAA_4X if opts.high else Viewport.MSAA_DISABLED
	get_viewport().scaling_3d_scale = 1.0 if opts.high else 0.75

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
	var cave := kind == "cave"
	world = Cave.new(self) if cave else Valley.new(self)
	add_child(world)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.15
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
		var sky := Sky.new()
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/sky.gdshader")
		sky.sky_material = m
		sky.radiance_size = Sky.RADIANCE_SIZE_64
		env.sky = sky
		env.background_mode = Environment.BG_SKY
		env.ambient_light_color = Color("7f97d8")
		env.ambient_light_energy = 0.42
		env.fog_light_color = Color("2c3c68")
		env.fog_density = 0.0075
	moon.visible = not cave
	moon.light_color = Color("a9c4ff")
	moon.light_energy = 1.0
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 60
	moon.look_at_from_position(Vector3(0.55, 0.62, -0.55), Vector3.ZERO)
	wind.stream = sounds.wind
	wind.volume_db = -24.0 if cave else -12.0
	if not wind.playing:
		wind.play()
	apply_opts()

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

func focus(n: Node3D) -> Vector3:
	var y := 1.55
	if n is Dragon: y = 1.35 * n.scale.y
	elif n is Boss: y = 1.75 if n.state in ["down", "stun"] else 2.35
	elif n is Wolf: y = 1.35
	elif n is Folk.Gnome or n is Goblin: y = 1.0
	return n.global_position + Vector3(0, y, 0)

func shot_of(n: Node3D) -> void:
	var f := focus(n)
	var other: Node3D = hero if n != hero else (dragon if not (boss.visible and boss.state == "down") else boss)
	var d := Kit.flat(other.global_position - n.global_position)
	if d.length() < 0.2:
		d = n.global_basis.z
	var reach := 2.5
	if n is Dragon: reach = 1.5 + 1.5 * n.scale.y
	elif n is Boss: reach = 3.6
	elif n is Wolf: reach = 4.4
	elif n is Folk.Gnome or n is Goblin: reach = 2.3
	# Камера мен сөйлеушінің арасында ешкім тұрмайтын бұрышты таңдаймыз
	var p := f
	var room := -1.0
	for side: float in [-0.5, 0.62, -0.95, 1.05, -1.4, 1.5]:
		var c: Vector3 = world.camera(f + d.normalized().rotated(Vector3.UP, side) * reach + Vector3(0, 0.12, 0))
		var gap := 0.95
		for o: Node3D in [hero, dragon, boss, wolf]:
			if o != n and o.visible:
				var near := Geometry3D.get_closest_point_to_segment(o.global_position, Kit.flat(c) + Vector3(0, o.global_position.y, 0), Kit.flat(f) + Vector3(0, o.global_position.y, 0))
				gap = minf(gap, near.distance_to(o.global_position) - (0.0 if o != dragon else 0.25 * dragon.scale.x))
		if gap > room + 0.05:
			room = gap
			p = c
	shot(p, f - Vector3(0, 0.18, 0), 44)

func _camera(dt: float) -> void:
	var pos: Vector3
	var look: Vector3
	var fov := 64.0
	var rate := 14.0
	if cine != null:
		pos = cine.pos
		look = cine.look
		fov = cine.fov
		rate = 3.2
	else:
		var aim := hero.draw > 0
		var b := Basis.from_euler(Vector3(pitch, yaw, 0))
		var piv := hero.global_position + Vector3(0, 1.72, 0)
		var back := 2.5 if aim else (4.9 if fighting else 4.1)
		pos = world.camera(piv + b * Vector3(0.62, 0.12, back))
		look = piv + b * Vector3(0.62, 0.12, -20)
		fov = 52.0 if aim else 66.0
	var far := cam.global_position.distance_to(pos) > (7.0 if cine != null else 14.0)
	var k := 1.0 if far else 1.0 - exp(-rate * dt)
	var q := Transform3D(Basis(), pos).looking_at(look).basis if pos.distance_to(look) > 0.05 else cam.global_basis
	cam.global_position = cam.global_position.lerp(pos, k)
	cam.global_basis = Basis(cam.global_basis.orthonormalized().get_rotation_quaternion().slerp(q.get_rotation_quaternion(), 1.0 if cine == null else k))
	cam.fov = lerpf(cam.fov, fov, 1.0 if far else 1.0 - exp(-8.0 * dt))
	shake = maxf(shake - dt, 0)
	cam.h_offset = sin(time * 71.0) * shake * 0.16
	cam.v_offset = sin(time * 83.0) * shake * 0.16

# ---------------------------------------------------------------- Енгізу
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and cine == null:
		var s: float = 0.0024 * opts.sense * (0.6 if hero.draw > 0 else 1.0)
		yaw -= e.relative.x * s
		pitch = clampf(pitch - e.relative.y * s, -1.0, 0.6)
	elif e is InputEventMouseButton and e.pressed:
		if ui.talking:
			ui.advance()
		elif e.button_index == MOUSE_BUTTON_RIGHT and control:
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
				if control: breathe()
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
	var run: bool = bot != null or Input.is_physical_key_pressed(KEY_SHIFT)
	hero.tick(dt, wish() if control else Vector3.ZERO, run, aim, Kit.flat(fwd))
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
	var from := hero.global_position + Vector3(0, 1.42, 0) + hero.global_basis.z * 0.5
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
	dragon.spot = near.global_position + to.rotated(Vector3.UP, 0.5) * 2.6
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
		if f is Goblin and is_instance_valid(f):
			f.queue_free()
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
	match n:
		"Ерен": return hero
		"Балапан", "{ат}": return dragon
		"Жезтырнақ": return boss
		"Гном": return world.gnome if world.kind == "valley" else null
		"Гоблин":
			var l := living()
			return l[0] if l.size() else null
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
	var r := await ui.pick(Story.T[key] if key is String else key)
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
	power = 1.35 if save.get("gift") == 0 else 1.0
	hero.max_hp = 6 if save.get("gift") == 1 else 5
	hero.hp = hero.max_hp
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

func do_valley() -> void:
	place("valley")
	dragon.follow = true
	dragon.look = hero
	wolf.hide()
	boss.hide()
	var won := false
	while not won:
		arrive(world.at(2), world.at(-10))
		release()
		ui.fade(0.0, 1.2)
		mark("valley")
		await reach(world.at(-17), 4.0, "Аңғармен жүр")
		goblins([[world.at(-27, -3), false], [world.at(-28, 2.5), false], [world.at(-33, 0), true]])
		sfx("chirp", 0.6)
		if not save.get("met", false):
			await say("ambush")
			save.met = true
		ui.goal("Гоблиндерді тойтар")
		ui.toast("Сол жақ батырманы ұстап садақ тарт. Бос орын: жалтару. F: айдаһардың оты", 6.0)
		mark("goblins")
		won = await battle(func(): return living().is_empty())
	hero.hp = hero.max_hp
	await wait(0.8)
	calm()
	await say("ambush_won")

func do_camp() -> void:
	place("valley")
	dragon.follow = true
	if hero.global_position.z < -40 or hero.global_position.z > -10 or ui.veil.visible:
		arrive(world.at(-27), world.at(-40))
	var won := false
	while not won:
		release()
		ui.fade(0.0, 0.8)
		goblins([[world.at(-43, -3.5), false], [world.at(-49, 3), false], [world.at(-50, -5), true], [world.at(-52, 0), false]])
		await reach(world.at(-37), 5.0, "Соқпақпен әрі қарай жүр")
		mark("camp")
		if not save.get("camp", false):
			await say("camp")
			save.camp = true
		ui.goal("Гномды тұтқыннан босат")
		won = await battle(func(): return living().is_empty())
		if not won:
			arrive(world.at(-27), world.at(-40))
	hero.hp = hero.max_hp
	target = world.cage.position
	ui.goal("Торды аш")
	await use(world.cage.position, 3.0, "Торды ашу")
	target = null
	ui.goal("")
	calm()
	world.uncage()
	await wait(0.5)
	cut = true
	mark("gnome")
	await say("gnome")
	save.gift = await ask("gnome_pick")
	await say("gnome_bow" if save.gift == 0 else "gnome_coat")
	power = 1.35 if save.gift == 0 else 1.0
	hero.max_hp = 6 if save.gift == 1 else 5
	hero.hp = hero.max_hp
	release()

func do_wolf() -> void:
	place("valley")
	dragon.follow = true
	if world.cage:
		world.uncage()
	if ui.veil.visible or hero.global_position.z > -30:
		arrive(world.at(-56), world.at(-70))
	release()
	ui.fade(0.0, 0.8)
	wolf.show()
	put(wolf, world.at(-84, -1), hero.global_position)
	wolf.goal = wolf.global_position
	await reach(world.at(-66), 4.0, "Соқпақпен әрі қарай жүр")
	cut = true
	shot(world.at(-58, 3.5) + Vector3(0, 1.5, 0), world.giant.position + Vector3(4, 14, 2), 56)
	await wait(1.6)
	sfx("roar", 0.4)
	shake = 1.2
	world.giant.wake()
	await wait(2.2)
	mark("giant")
	await say("giant", false)
	release()
	await reach(world.at(-75), 3.5, "Ақырын өт")
	sfx("howl")
	cut = true
	shot_of(wolf)
	mark("wolf")
	await say(Story.T.wolf.slice(0, 1), false)
	await say(Story.T.wolf.slice(1))
	shot_of(wolf)
	save.wolf = await ask("wolf_pick") == 0
	if save.wolf:
		wolf.goal = world.at(-97)
		await say("wolf_friend", false)
	else:
		wolf.goal = world.at(-90, 22)
		sfx("howl", 0.8)
		await say("wolf_foe", false)
		wolf.hide()
		env.fog_density = 0.045
	release()
	var said := false
	for z in [-97, -113, -128]:
		if save.wolf:
			wolf.goal = world.at(z - 7)
		while hero.global_position.z > z + 1.5:
			ui.goal("Көкбөріге ер" if save.wolf else "Боранның ішінен жол тап")
			target = world.at(z) if save.wolf else null
			await frame
		target = null
		if z == -97 and not said:
			said = true
			ui.goal("")
			cut = true
			shot(world.at(-98, 2.0) + Vector3(0, 1.7, 0), Vector3(Valley.POND.x, 4.0, Valley.POND.y), 54)
			mark("kraken")
			await wait(0.8)
			await say("kraken", false)
			release()
	if not save.wolf:
		await say("cold")
		hero.hp = maxi(hero.hp - 1, 1)
	env.fog_density = 0.0075
	wolf.goal = world.at(-141, 4) if save.wolf else wolf.goal

func do_arena() -> void:
	place("valley")
	dragon.follow = true
	if ui.veil.visible or hero.global_position.z > -100:
		arrive(world.at(-129), world.at(-137))
	var chill: bool = not save.get("wolf", false)
	boss.show()
	boss.state = "sleep"
	put(boss, Valley.ARENA + Vector3(0, 0, -6), hero.global_position)
	release()
	ui.fade(0.0, 0.8)
	mark("gate")
	if not save.get("gate", false):
		save.gate = true
		await say("gate", false)
	await reach(Valley.ARENA + Vector3(0, 0, 9), 3.5, "Элфтердің қақпасынан өт")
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
		hero.hp = hero.max_hp - (1 if chill else 0)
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
	if boss.state != "down":
		boss.damage(14)
		if boss.state != "down":
			boss.stun(4.0)
	Kit.burst(world, boss.center(), Color("9fd0ff"), 40, 7.0)
	await wait(0.6)
	wolf.goal = Valley.ARENA + Vector3(-12, 0, 7)

func do_choice() -> void:
	place("valley")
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
		shot(dragon.global_position + ahead * 7.0 + Vector3(-1.5, 1.6, 0), dragon.global_position + Vector3(0, 1.8, 0), 54)
		var tw := create_tween()
		tw.tween_property(soul, "global_position", dragon.global_position + Vector3(0, 0.7, 0), 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await wait(1.3)
		soul.queue_free()
		dragon.look = hero
		dragon.grow()
		sfx("roar")
		shake = 1.0
		Kit.burst(world, dragon.global_position + Vector3(0, 1.5, 0), Color("ff8a3c"), 90, 10.0)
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
