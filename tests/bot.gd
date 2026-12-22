extends RefCounted
## Ойынды өзі ойнап шығатын тексергіш: --bot=kill немесе --bot=free
## Қосымша --shots=ҚАЛТА берсе, маңызды сәттерді суретке түсіреді.

var g
var kind := ""
var move := Vector3.ZERO
var aim := false
var hold := 0.0
var beat := 0.0
var shots := ""
var seen := []
var only := []
var still := 0.0
var last := Vector3.ZERO
var started := Time.get_ticks_msec()
var lose := false
var deaths_at := []
var ended := false
var dodge_t := 0.0
var dodge_a := 0.0
var chatted := {}
var visited := {}

func _init(game, k: String) -> void:
	g = game
	kind = k
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.trim_prefix("--shots=")
			RenderingServer.render_loop_enabled = false
		if a == "--lose":
			lose = true
		if a == "--lite":
			g.opts.high = false
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
		if a.begins_with("--from="):
			g.save = {at = a.trim_prefix("--from="), name = "Шоқ", truth = kind == "free", gift = 0, met = true}
			if g.save.at in ["arena", "choice"]:
				g.save.wolf = kind == "free"
				g.save.done = ["camp", "lake", "wolf", "giant"]

func mark(n: String) -> void:
	print("BOT ", n, " t=%.1f hp=%d" % [g.time, g.hero.hp])
	seen.append(n)
	if n == "lost":
		deaths_at.append(g.save.at)
	if n == "end":
		ended = true
		print("BOT DONE ", kind, " end=", g.save.end, " sec=", (Time.get_ticks_msec() - started) / 1000.0)
	if shots != "" and (only.is_empty() or n in only):
		_shot(n)

func _shot(n: String) -> void:
	await g.wait(1.0 if not n in ["goblins", "help"] else 1.6)
	RenderingServer.render_loop_enabled = true
	for i in 7:
		await RenderingServer.frame_post_draw
	g.get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [shots, kind, n])
	RenderingServer.render_loop_enabled = false
	if ended:
		g.get_tree().quit()

func tick(dt: float) -> void:
	beat += dt
	if int(g.time / 15.0) != int((g.time - dt) / 15.0):
		print("ms/frame=%.2f " % (Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0))
		print("BOT .. t=%.0f hp=%d pos=%s fight=%s foes=%s goal=%s talk=%s" % [g.time, g.hero.hp, g.hero.global_position.round(), g.fighting, g.living().map(func(f): return [f.state, snappedf(f.hp, 0.1), f.global_position.round()]), g.ui.goal_l.text, g.ui.talking])
	if g.time > 700:
		print("BOT TIMEOUT")
		g.get_tree().quit(1)
	move = Vector3.ZERO
	aim = false
	if ended:
		if shots == "" or not (only.is_empty() or "end" in only):
			g.get_tree().quit()
		return
	var slow := 1.6 if shots != "" else 0.12
	if g.ui.talking or g.ui.options > 0:
		still = 0
		if beat > slow:
			beat = 0
			if g.ui.talking:
				g.ui.advance()
			else:
				_pick()
		return
	if not g.control:
		return
	var foes: Array = g.living()
	if g.fighting and foes.size():
		still = 0
		_fight(dt, foes)
		return
	var to = g.target
	if to == null and g.roaming:
		to = _errand()
	if to != null:
		var d := Kit.flat(to - g.hero.global_position)
		if dodge_t > 0:
			dodge_t -= dt
			d = d.rotated(Vector3.UP, dodge_a)
		g.yaw = atan2(-d.x, -d.z)
		move = d.normalized()
		if g.ui.hint_l.text != "" and (not chatted.has(g.ui.hint_l.text) or not ("сөйлесу" in g.ui.hint_l.text or "демалу" in g.ui.hint_l.text)):
			chatted[g.ui.hint_l.text] = true
			g.used = true
			move = Vector3.ZERO
	if still > 0.25 and dodge_t <= 0:
		dodge_t = randf_range(0.5, 1.4)
		dodge_a = randf_range(0.7, 2.0) * (1 if randf() < 0.5 else -1)
	still = still + dt if g.hero.global_position.distance_to(last) < 0.02 else 0.0
	last = g.hero.global_position
	if still > 12:
		print("BOT STUCK at ", last, " goal=", g.ui.goal_l.text, " target=", g.target)
		g.get_tree().quit(1)

func _pick() -> void:
	var list: Array = g.ui.pick_box.get_children().filter(func(c): return not c.is_queued_for_deletion()).map(func(c): return c.text)
	var bad := kind == "kill"
	if g.in_menu:
		g.ui.choose(0)
	elif list.size() == 3:
		g.ui.choose(1)
	else:
		g.ui.choose(1 if bad != ("Өлтіру" in list[0]) else 0)

func _fight(dt: float, foes: Array) -> void:
	var h = g.hero
	foes.sort_custom(func(a, b): return a.global_position.distance_to(h.global_position) < b.global_position.distance_to(h.global_position))
	var e = foes[0]
	var c: Vector3 = e.center()
	var o: Vector3 = g.cam.global_position
	var d := c - o
	g.yaw = atan2(-d.x, -d.z)
	g.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	var to := Kit.flat(c - h.global_position)
	var side := to.normalized().cross(Vector3.UP)
	move = (side * (1 if fmod(g.time, 6.0) < 3.0 else -1) - to.normalized() * (0.8 if to.length() < 6 else -0.3)).normalized()
	if e.winding() and g.dragon.cool <= 0:
		g.breathe()
	var danger: bool = e.winding() and e.t > 0.42 and to.length() < 9
	if e is Boss:
		danger = danger or e.state == "lunge"
		for s in e.shards:
			danger = danger or s.node.global_position.distance_to(h.global_position) < 2.6
		for r in e.rings:
			danger = danger or absf(Kit.flat(h.global_position - r.node.global_position).length() - r.r) < 1.6
	if g.time < 400 and lose and not deaths_at.has(g.save.at):
		move = to.normalized() if to.length() > 1.2 else Vector3.ZERO
		return
	if danger:
		h.dodge(side if g.world.clear_at(h.global_position + side * 4) else -side)
		hold = 0
		return
	hold += dt
	aim = hold < 0.75
	if hold > 0.95:
		hold = 0

## Ашық әлемде келесі баратын жер.
func _errand():
	for id in ["auyl", "lake", "giant", "camp", "wolf", "smith", "grove"]:
		var p: Vector3 = Valley.PLACES[id]
		if id in ["auyl", "smith", "grove"]:
			if not visited.has(id) and Kit.flat(g.hero.global_position - p).length() < 9.0:
				visited[id] = true
				g.mark(id)
			if visited.has(id):
				continue
		elif g.done(id):
			continue
		return p
	return Valley.GATE + Vector3(0, 0, -7)
