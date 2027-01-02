extends "res://tests/bot.gd"
## Бірінші бөлікті ойнайтын тексергіш. --bot=part1: таза өту. --bot=loud: әр жерде бір рет қателеседі.

var pet := false
var clumsy := false
var part
var was_hp := 0
var anchor := Vector3.ZERO
var pacing := 0.0

func _init(game, k: String) -> void:
	super(game, k)
	part = g.part
	clumsy = k == "loud"
	run = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			g.save = {at = a.trim_prefix("--from="), name = "Шоқ"}
		if a.begins_with("--thin="):
			Land.thin = float(a.trim_prefix("--thin="))

func mark(n: String) -> void:
	print("BOT ", n, " t=%.1f hp=%d" % [g.time, g.hero.hp])
	seen.append(n)
	if n == "lost":
		deaths_at.append(part.scene)
	if n == "end":
		ended = true
		print("BOT DONE ", kind, " game=%.0f real=%.1f" % [g.time, (Time.get_ticks_msec() - started) / 1000.0])
	if shots != "" and (only.is_empty() or n in only) and kind != "yard":
		_shot(n)

func _pick() -> void:
	g.ui.choose(0)

func wrong() -> bool:
	return clumsy and not deaths_at.has(part.scene)

func tick(dt: float) -> void:
	beat += dt
	if g.hero.hp < was_hp and "--watch" in OS.get_cmdline_user_args():
		print("HURT t=%.1f hp=%d draw=%.1f rest=%.1f %s" % [g.time, g.hero.hp, g.hero.draw, g.hero.rest, g.living().map(func(v): return "%s %s d=%.1f t=%.2f h=%.1f" % [v.state, "E" if v.prey == g.hero else "Q", Kit.flat(v.global_position - g.hero.global_position).length(), v.t, v.high])])
	was_hp = g.hero.hp
	move = Vector3.ZERO
	aim = false
	pet = false
	run = false
	if int(g.time / 20.0) != int((g.time - dt) / 20.0):
		print("BOT .. t=%.0f %s hp=%d pos=%s way=%s viv=%s meter=%s %.2f" % [g.time, part.scene, g.hero.hp, g.hero.global_position.round(), part.way, part.viverns.filter(func(v): return is_instance_valid(v)).map(func(v): return v.state), g.ui.meter_text, g.ui.meter_k])
	if part.scene == "gorge" and not seen.has("posts") and part.viverns.size():
		seen.append("posts")
		print("BOT posts ", part.viverns.map(func(v): return "%s up=%.1f" % [v.global_position.round(), v.global_position.y - g.world.ground(Jaylau.trail_at(v.global_position.z).x, v.global_position.z)]))
	if "--watch" in OS.get_cmdline_user_args() and part.scene == "gorge" and int(g.time * 2.0) != int((g.time - dt) * 2.0):
		print("W t=%.1f hp=%d z=%.0f sp=%.1f loud=%.2f run=%s %s" % [g.time, g.hero.hp, g.hero.global_position.z, Kit.flat(g.hero.vel).length(), part.loud, g.hero.slow, part.viverns.map(func(v): return "%s d=%.0f h=%.1f" % [v.state, Kit.flat(v.global_position - g.hero.global_position).length(), v.high + v.drop])])
	if g.time > 1100:
		print("BOT TIMEOUT")
		g.get_tree().quit(1)
	if ended:
		if shots == "" or not (only.is_empty() or "end" in only):
			g.get_tree().quit()
		return
	if g.ui.talking or g.ui.options > 0:
		still = 0
		if beat > (1.6 if shots != "" else 0.12):
			beat = 0
			if g.ui.talking: g.ui.advance()
			else: _pick()
		return
	if not part.flight.is_empty():
		_steer()
		return
	if not g.control:
		still = 0
		return
	if g.fighting and g.living().size():
		if shots != "":
			for v in g.living():
				v.damage(99.0)
			return
		if wrong():
			return
		_duel(dt)
		return
	if g.ui.hint_l.text != "" and g.ui.hint_key:
		var h: String = g.ui.hint_l.text
		if h != "Тұру" and not (h == "Шөпке жату" and Kit.flat(g.hero.global_position - part.way).length() > 3.0):
			g.used = true
	var to = part.way
	if part.scene == "hatch" and to == null:
		# Жылуды аралықта ұстау
		var w: float = part.warmth
		var d := Kit.flat(Den.FIRE - g.hero.global_position)
		if w < 0.55: move = d.normalized() * 0.6
		elif w > 0.72: move = -d.normalized() * 0.6
		g.yaw = atan2(-d.x, -d.z)
		return
	if to == null or g.hero.down:
		return
	var d := Kit.flat(to - g.hero.global_position)
	if part.scene == "gorge":
		pet = part.fuss > 0.65 or (g.hero.hush > 0.5 and part.fuss > 0.15)
		run = wrong()
		if run:
			g.hero.hp = mini(g.hero.hp, 2)     # өлім мен қайта тұруды тексеру
	elif part.scene == "home":
		run = true
		if g.world.clear_at(g.hero.global_position):
			d = Kit.flat(_path(to) - g.hero.global_position)
	elif part.scene == "pyraq" and wrong() and not "chase" in seen:
		run = true
		if Kit.flat(to - g.hero.global_position).length() < 6.0:
			seen.append("chase")
	if dodge_t > 0:
		dodge_t -= dt
		d = d.rotated(Vector3.UP, dodge_a)
	if d.length() < 0.35:
		still = 0
		return
	g.yaw = atan2(-d.x, -d.z)
	move = d.normalized()
	# Бір жерде тапталып қалса, кездейсоқ бағытқа шығады
	if g.hero.global_position.distance_to(anchor) > 2.5:
		anchor = g.hero.global_position
		pacing = 0.0
	pacing += dt
	if pacing > 5.0:
		pacing = 0.0
		dodge_t = 1.6
		dodge_a = randf_range(1.5, 4.7)
	if still > 0.3 and dodge_t <= 0:
		dodge_t = randf_range(0.4, 1.2)
		dodge_a = randf_range(0.7, 1.9) * (1 if randf() < 0.5 else -1)
	still = still + dt if g.hero.global_position.distance_to(last) < 0.012 else 0.0
	last = g.hero.global_position
	if still > 10:
		print("BOT STUCK ", part.scene, " at ", last, " way=", part.way)
		g.get_tree().quit(1)

func _steer() -> void:
	var f: Dictionary = part.flight
	if wrong() and f.s < 500.0:
		move = Vector3(1, 0, 0)
		return
	var to: Vector2 = Storm.drift(f.s + 14.0)
	for b in f.warn:
		if b.s - f.s < 55.0 and b.s > f.s - 6.0 and to.distance_to(b.o) < 6.0:
			var away: Vector2 = f.off - b.o
			to = b.o + (away.normalized() if away.length() > 0.2 else Vector2.RIGHT) * 6.2
	var d: Vector2 = (to - f.off) * 0.55
	d = d.limit_length()
	move = Vector3(d.x, 0, -d.y)

## Жайлауда жол іздеу.
var grid1: AStarGrid2D
var path := PackedVector2Array()
var path_to := Vector3.INF
func _path(to: Vector3) -> Vector3:
	var me := Vector2(g.hero.global_position.x, g.hero.global_position.z)
	if grid1 == null:
		grid1 = AStarGrid2D.new()
		grid1.region = Rect2i(-50, -40, 100, 90)
		grid1.cell_size = Vector2(2, 2)
		grid1.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid1.update()
		for x in range(-50, 50):
			for z in range(-40, 50):
				if not g.world.clear_at(Vector3(x * 2, 0, z * 2)):
					grid1.set_point_solid(Vector2i(x, z))
	if path_to != to or still > 1.0:
		path_to = to
		var a := Vector2i((me / 2.0).round())
		var b := Vector2i((Vector2(to.x, to.z) / 2.0).round())
		grid1.set_point_solid(a, false)
		path = grid1.get_point_path(a, b, true)
		if path.is_empty() or path[-1].distance_to(Vector2(to.x, to.z)) > 6.0:
			print("BOT NOWAY to ", to, " from ", me.round(), " end ", path[-1] if path.size() else "none")
	while path.size() > 1 and path[0].distance_to(me) < 1.5:
		path.remove_at(0)
	return to if path.size() < 2 else Vector3(path[0].x, 0, path[0].y)

## Адамша шайқасу: шүйілген сәтте ғана жалтарады, қалған уақытта садақ тартады.
func _duel(dt: float) -> void:
	var h: Hero = g.hero
	var foes: Array = g.living()
	for e in foes:
		var to := Kit.flat(e.global_position - h.global_position)
		if (e.state == "dive" and to.length() < 5.0 and e.prey == h) or (e.state == "wind2" and e.t > 0.5 and to.length() < 3.0 and e.prey == h):
			var side := to.normalized().cross(Vector3.UP)
			h.dodge(side if g.world.clear_at(h.global_position + side * 4) else -side)
			hold = 0
			return
	_fight(dt, foes)
	# Жақындап қалғаннан шегінеді
	var close: Vector3 = Kit.flat(foes[0].global_position - h.global_position)
	if close.length() < 4.0 and foes[0].high < 1.5:
		move = -close.normalized()

# ---------------------------------------------------------------- Сынақ алаңының автопилоты
var legs := []
var ride_t := 0.0
var worst := 0.0
var cost := []
var was_tick := 0
var view := Vector3.ZERO
const SHOTS := [["y1_climb", 6.2, Vector3(13, 3, 5)], ["y2_glide", 11.6, Vector3(-9, 6, 11)], ["y3_back", 12.5, Vector3.ZERO]]
var shot_i := 0
func snap(n: String, from: Vector3) -> void:
	view = from
	await g.frame
	await g.frame
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await RenderingServer.frame_post_draw
	g.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots, n])
	RenderingServer.render_loop_enabled = false
	print("SNAP ", n, " t=%.1f" % ride_t)
	view = Vector3.ZERO
func ride(w: Wyrm, yard: Yard, dt: float) -> void:
	ride_t += dt
	var p := w.global_position
	worst = maxf(worst, w.angular_velocity.length())
	var tick := Time.get_ticks_usec()
	if was_tick > 0:
		cost.append((tick - was_tick) / 1000.0)
		if cost[-1] > 25.0 and "--watch" in OS.get_cmdline_user_args():
			print("SLOW t=%.2f %.1f мс broken=%d burn=%d" % [ride_t, cost[-1], yard.fort.broken, yard.fort.burning.size()])
	was_tick = tick
	if is_nan(p.x) or p.y < -20.0 or p.y > 400.0:
		print("FAIL айдаһар жоғалды ", p)
		g.get_tree().quit(1)
	if int(ride_t * 2.0) != int((ride_t - dt) * 2.0) and "--watch" in OS.get_cmdline_user_args():
		if "--tail" in OS.get_cmdline_user_args():
			print("T ", w.tail_p.map(func(q): return (w.vis.affine_inverse() * q).snapped(Vector3.ONE * 0.1)))
		print("R t=%.1f pos=%s v=%.1f vy=%.1f alt=%.1f g=%.2f eff=%.2f spread=%.2f ground=%s up=%.2f broken=%d trees=%d burn=%d" % [ride_t, p.round(), w.linear_velocity.length(), w.linear_velocity.y, w.alt, w.load_g, w.effort, w.spread, w.grounded, w.global_basis.y.y, yard.fort.broken, yard.fallen, yard.fort.burning.size()])
	var aim := func(to: Vector3) -> void:
		var d := (to - p).normalized()
		g.yaw = atan2(-d.x, -d.z)
		g.pitch = asin(clampf(d.y, -1, 1))
	if shots != "":
		if shot_i < SHOTS.size() and ride_t > SHOTS[shot_i][1]:
			snap(SHOTS[shot_i][0], SHOTS[shot_i][2])
			shot_i += 1
	w.thrust = 0; w.brake = 0; w.tuck = 0; w.climb = 0; w.fire = false
	if ride_t < 2.0:
		return
	elif ride_t < 5.0:
		w.climb = 1.0; w.thrust = 1.0
		aim.call(p + Vector3(0, 9, -30))
	elif ride_t < 12.0:                      # шеңбер жасап көтеріледі
		w.thrust = 1.0
		if ride_t < 7.0: w.climb = 1.0
		var a := (ride_t - 5.0) * 0.55
		aim.call(p + Vector3(sin(a) * 30, 5, -cos(a) * 30))
	elif ride_t < 13.0:
		legs = [w.alt, yard.fort.broken]
		aim.call(p + Vector3(0, 0, -30))
		w.thrust = 1.0
	elif not seen.has("ram"):                # мұнараны жарып өту
		var to := yard.on(Yard.KEEP) + Vector3(0, 5.5, 0)
		aim.call(to)
		w.thrust = 1.0
		w.tuck = 1.0 if Kit.flat(to - p).length() < 60.0 and p.y > to.y + 8.0 else 0.0
		if yard.fort.broken > legs[1] + 5 or ride_t > 45.0:
			mark("ram")
			if shots != "":
				_late("y4_ram", 0.30, Vector3(12, 5, -9))
				_late("y5_fall", 1.6, Vector3.ZERO)
			legs.append(ride_t)
	elif ride_t < legs[2] + 9.0:
		w.thrust = 1.0
		if ride_t < legs[2] + 3.0: w.climb = 1.0
		aim.call(p + Vector3(25, 8, 25) if ride_t < legs[2] + 5.0 else yard.on(Vector3(14, 0, 6)) + Vector3(0, 14, 0))
	elif ride_t < legs[2] + 17.0 or (ride_t < legs[2] + 45.0 and yard.fort.burning.is_empty() and not seen.has("fire")):            # үйді өртеу
		# Ең жақын ағаш бөлікті көздейді
		var to := yard.on(Vector3(14, 0, 6)) + Vector3(0, 2.5, 0)
		var near_d := 1e9
		for x in yard.fort.pieces:
			if x.wood and not x.free and x.group >= 0:
				var dd: float = x.box.get_center().distance_to(p + w.global_basis.z * 14.0)
				if dd < near_d:
					near_d = dd
					to = x.box.get_center()
		aim.call(to)
		w.fire = true
		w.thrust = 0.6
		if shots != "" and not seen.has("f1") and w.gape > 0.5 and ride_t > legs[2] + 10.2:
			seen.append("f1")
			_late("y6_fire", 0.0, Vector3(8, 2.5, 7))
			_late("y7_burn", 5.5, Vector3.ZERO)
		if Kit.flat(to - p).length() < 14.0:
			aim.call(p + w.global_basis.z * 20 + Vector3(0, 6, 0))
	elif not seen.has("landed"):             # қону
		if not seen.has("fire"): mark("fire")
		var to := yard.on(Vector3(6, 0, 60))
		var d := Kit.flat(to - p).length()
		aim.call(to + Vector3(0, clampf(d * 0.25, 2.0, 16.0), 0))
		w.thrust = 0.7 if d > 30 else 0.0
		w.brake = 1.0 if d < 34 else 0.0
		if d < 16: aim.call(p + Kit.flat(w.global_basis.z) * 20 + Vector3(0, -4, 0))
		if w.grounded and w.land_t > 1.2:
			mark("landed")
			if shots != "":
				_late("y8_stand", 0.6, Vector3(7, 1.2, 6.5))
				_late("y9_walk", 3.6, Vector3(9, 1.5, 2))
			legs.append(ride_t)
			last = p
		elif ride_t > legs[2] + 70.0:
			mark("nolanding")
			_verdict(w, yard, false)
	elif ride_t < legs[3] + 6.0:             # жаяу жүру
		w.thrust = 1.0
		aim.call(p + Kit.flat(Vector3(6, 0, 95) - p).normalized() * 30.0)
	else:
		_verdict(w, yard, true)

func _verdict(w: Wyrm, yard: Yard, landed: bool) -> void:
	var walked := Kit.flat(w.global_position - last).length()
	var list := [["көтерілді, м %.1f" % legs[0], legs[0] > 14.0], ["мұнара бөлшегі қирады: %d" % (yard.fort.broken - legs[1]), yard.fort.broken > legs[1] + 25],
		["ең жоғары жылдамдық %.1f м/с" % w.stats.top, w.stats.top > 18.0 and w.stats.top < 75.0], ["қанат қағу саны %d" % w.stats.flaps, w.stats.flaps > 8],
		["от тұтанды", yard.fort.pieces.any(func(p): return p.burn >= 0.0 or p.life <= 0.0)], ["қонды", landed], ["тік тұр %.2f" % w.global_basis.y.y, w.global_basis.y.y > 0.85], ["жаяу жүрді, м %.1f" % walked, walked > 8.0], ["айналуы шектен шықпады %.1f" % worst, worst < 9.0]]
	var bad := 0
	for it in list:
		print("PASS " if it[1] else "FAIL ", it[0])
		bad += 0 if it[1] else 1
	cost.sort()
	print("CPU мс: орташа %.1f, 95%% кадр %.1f, ең көбі %.1f" % [cost.reduce(func(a, b): return a + b, 0.0) / cost.size(), cost[int(cost.size() * 0.95)], cost[-1]])
	print("BOT DONE yard game=%.0f bad=%d" % [ride_t, bad])
	g.get_tree().quit(1 if bad else 0)

func _late(n: String, sec: float, from: Vector3) -> void:
	if sec > 0:
		await g.wait(sec)
	snap(n, from)
