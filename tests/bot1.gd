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
	if shots != "" and (only.is_empty() or n in only):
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
